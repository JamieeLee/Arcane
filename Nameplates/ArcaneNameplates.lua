-- Arcane Nameplates controller: cached native-plate pool and immediate lifecycle updates.
local C = Arcane
C.Nameplates = C.Nameplates or {}
local P = C.Nameplates

P.Option = function(key)
	if type(C.ArcaneNameplatesOption) == "function" then return C.ArcaneNameplatesOption(key) end
	return false
end

-- Native plates are pooled WorldFrame children. Identify their fixed 6-region/1-StatusBar
-- signature once, cache those objects, then only read the two identity strings from known frames.
local knownPlates = {}
local orderedPlates = {}
-- Lua 5.0 table.getn scans a directly populated list with no remembered
-- length. Maintain the dense list length on mutation instead of walking it
-- again for every visible plate. Visuals share this same explicit count.
local activePlates = { n = 0 }
local activeIndex = {}
local nextVisibilityProbe = 0
local specialRevision = 0
local function SetActive(frame, shown)
	local index = activeIndex[frame]
	if shown then
		if index then return end
		index = activePlates.n + 1
		activePlates.n = index
		activePlates[index], activeIndex[frame] = frame, index
	elseif index then
		P.Visuals.CancelHealth(frame)
		local last = activePlates.n
		local tail = activePlates[last]
		activePlates[index] = tail
		activePlates[last] = nil
		activePlates.n = last - 1
		activeIndex[frame] = nil
		if index ~= last then activeIndex[tail] = index end
	end
end
-- Native show/hide scripts notify the controller immediately. A periodic
-- reconciliation also covers clients that change visibility without scripts.
P.OnPlateVisibilityChanged = SetActive
local checkedWorldChildren = {}
local GEOMETRY_INTERVAL = 0.25
local DEBUFF_INTERVAL = 0.25
local refreshPending = true
local specialDirty, specialDebuffsDirty = false, false
local worldChildCount = -1
local nextPoolProbe = 0
local styleRevision = 0
local scanFrame

local reportedErrors = {}

local function ReportError(scope, err)
	local message = tostring(err)
	if reportedErrors[scope] == message then return end
	reportedErrors[scope] = message
	C.Print(C.L("Arcane Nameplates encountered an error in ") .. scope .. ": " .. message)
end

local function SafeCall(scope, callback, first, second, third)
	local ok, result, extra, fourth = pcall(callback, first, second, third)
	if not ok then
		ReportError(scope, result)
		return false
	end
	reportedErrors[scope] = nil
	return true, result, extra, fourth
end

local function RegisterPlate(frame)
	local registered = P.State.RegisterPlate(frame, knownPlates, orderedPlates)
	if registered then
		if frame.arcaneNameplatesLayerMaskSupported ~= false then P.Visuals.InstallHealthHook(frame) end
		if frame:IsVisible() then SetActive(frame, true) end
	end
	return registered
end

local function PlateUpdateError(frame, err)
	SafeCall("native fallback", P.State.FallbackNative, frame)
	ReportError("individual plate health update", err)
end

local function SyncGeometry()
	if not P.nativeComparison then SafeCall("plate geometry", P.Visuals.SyncGeometry, activePlates, PlateUpdateError) end
end

local function AnimatePlates(now)
	if not P.nativeComparison then SafeCall("health-bar animation", P.Visuals.AnimationTick, now or GetTime(), PlateUpdateError) end
end

local function ApplyKnownPlate(frame, category)
	if not frame or not frame.GetObjectType or frame:GetObjectType() ~= "Button" then return false end
	if not frame.IsVisible or not frame:IsVisible() then return false end

	local special = category == "boss"
	if not P.Visuals.Apply(frame, special) then return false end
	if not frame.arcaneNameplatesOverlay or not frame.arcaneNameplatesOverlay:IsVisible() then return false end
	frame.arcaneNameplatesAppliedCategory = category
	frame.arcaneNameplatesStyleRevision = styleRevision
	frame.arcaneNameplatesRetryAt = nil
	frame.arcaneNameplatesReadyRetries = nil
	frame.arcaneNameplatesLevelChangedPending = nil
	if not special and frame.arcaneNameplatesDebuffRow then
		P.Special.HideDebuffs(frame)
	end
	return true
end

-- Only debuff metadata needs the slow polling bus; plate identity/reuse
-- remains same-frame to avoid showing the previous enemy on a pooled plate.
local function RefreshDebuffs()
	if P.nativeComparison then return end
	local ok, changed = SafeCall("boss and guardian index", P.Special.RefreshNames, specialDirty, orderedPlates, specialDebuffsDirty)
	if ok then
		specialDirty, specialDebuffsDirty = false, false
		if changed then specialRevision = specialRevision + 1 end
	end
	local runClock = {} -- at most one run-clock read for all visible boss debuffs
	for i = 1, activePlates.n do
		local frame = activePlates[i]
		if frame.arcaneNameplatesAppliedCategory == "boss" and frame:IsVisible() then
			if P.Option("showDebuffs") then
				SafeCall("boss debuff update", P.Special.UpdateDebuffs, frame, runClock)
			else
				P.Special.HideDebuffs(frame)
			end
		end
	end
end

local function DiscoverNativePool(children)
	local retry = false
	for i = 1, table.getn(children) do
		local frame = children[i]
		if frame and not checkedWorldChildren[frame] then
			if frame.GetObjectType and frame:GetObjectType() == "Button" then
				local ok, recognized = SafeCall("plate discovery", P.State.IdentifyNameplate, frame)
				if ok and recognized then
					local registered, success = SafeCall("plate registration", RegisterPlate, frame)
					if registered and success then checkedWorldChildren[frame] = true
					else retry = true end
				else
					-- The native button can be sized before its FontStrings and
					-- StatusBar are constructed. Retry plausible anonymous plates.
					local width = frame.GetWidth and frame:GetWidth()
					local height = frame.GetHeight and frame:GetHeight()
					local anonymous = not frame.GetName or frame:GetName() == nil
					if anonymous and width and height and width > 0 and width <= 640
							and height > 0 and height <= 192 then
						retry = true
					elseif width and height and width > 0 and height > 0 then
						checkedWorldChildren[frame] = true
					else
						retry = true
					end
				end
			else
				checkedWorldChildren[frame] = true
			end
		end
	end
	return retry
end

local function ScanNameplates()
	if type(WorldFrame) ~= "table" or type(WorldFrame.GetChildren) ~= "function" then return end
	local now = GetTime()
	local childCount = type(WorldFrame.GetNumChildren) == "function" and WorldFrame:GetNumChildren() or nil
	-- Direct WorldFrame children are not destroyed in this client. Re-enumerate
	-- when the pool grows; known pooled plates still get their identity checked
	-- every frame. A sparse periodic probe covers incomplete initial frames and
	-- clients lacking GetNumChildren, without allocating an array every frame.
	if childCount ~= worldChildCount or now >= nextPoolProbe then
		local children = { WorldFrame:GetChildren() }
		local retryUnreadyChildren = DiscoverNativePool(children)
		worldChildCount = childCount
		nextPoolProbe = now + ((childCount == nil or retryUnreadyChildren) and 0.10 or 2)
	end

	-- Do not scan the hidden high-water pool each render frame. Show/hide
	-- scripts maintain this dense list; reconcile at 10Hz as a safety net.
	if now >= nextVisibilityProbe then
		nextVisibilityProbe = now + 0.10
		for i = 1, table.getn(orderedPlates) do
			local frame = orderedPlates[i]
			-- The same-frame active scan below already checks every active
			-- slot. Reconcile only missing show notifications here.
			if not activeIndex[frame] and frame:IsVisible() then
				SetActive(frame, true)
			end
		end
	end

	-- World transitions refresh immediately. Ordinary enemy spawn/name churn
	-- and frequent AZSUNITS broadcasts do not rebuild the entire boss index;
	-- the debuff poll coalesces those events at most four times a second.
	if refreshPending then
		local ok = SafeCall("boss and guardian index", P.Special.RefreshNames, true, orderedPlates)
		if ok then
			refreshPending, specialDirty, specialDebuffsDirty = false, false, false
			specialRevision = specialRevision + 1
		end
	end

	-- Refresh the raw native identity, style and native masking in one
	-- pass. The special index above reads publications, not plate identity.
	-- Keep the same-frame identity and masking checks: late native writes
	-- are precisely why the previous glitch fixes must not be relaxed.
	local i = 1
	while i <= activePlates.n do
		local frame = activePlates[i]
		if not frame:IsVisible() then
			frame.arcaneNameplatesWasShown = false
			SetActive(frame, false)
		elseif frame.arcaneNameplatesLayerMaskSupported == false then
			-- A rejected native layer signature/API is never retried or styled
			-- by an alternate renderer. Keep it active only for coverage status.
			i = i + 1
		else
			local ok, registered = SafeCall("plate lifecycle", P.State.RefreshIdentity, frame)
			if not ok or not registered then SafeCall("native fallback", P.State.FallbackNative, frame) end
			local category = frame.arcaneNameplatesAppliedCategory
			if not category or frame.arcaneNameplatesNameChangedPending or frame.arcaneNameplatesSpecialRevision ~= specialRevision then
				category = P.Special.IsBossOrGuardianPlate(frame) and "boss" or "regular"
				frame.arcaneNameplatesSpecialRevision = specialRevision
			end
			if frame.arcaneNameplatesNeedsStyle
					or frame.arcaneNameplatesNameChangedPending
					or frame.arcaneNameplatesAppliedCategory ~= category
					or frame.arcaneNameplatesStyleRevision ~= styleRevision then
					if not frame.arcaneNameplatesRetryAt or now >= frame.arcaneNameplatesRetryAt then
						local ok, applied = SafeCall("plate style", ApplyKnownPlate, frame, category)
						if not ok then
							SafeCall("native fallback", P.State.FallbackNative, frame)
						elseif not applied then
							-- Native frames may be visible one or two updates before
							-- their projected geometry/health is ready. Retry those
							-- short-lived entries immediately, then back off. Errors
							-- still use the ordinary half-second cooldown.
							local attempts = (frame.arcaneNameplatesReadyRetries or 0) + 1
							frame.arcaneNameplatesReadyRetries = attempts
							SafeCall("native fallback", P.State.FallbackNative, frame,
								attempts <= 3 and 0 or 0.10)
						end
						frame.arcaneNameplatesNeedsStyle = nil
						frame.arcaneNameplatesNameChangedPending = nil
					end
			end
			-- A native level can arrive after the name/health. Apply that one
			-- changed badge on this update, not on the slower health poll.
			if frame.arcaneNameplatesLevelChangedPending and frame.arcaneNameplatesAppliedCategory then
				if SafeCall("level badge update", P.Visuals.UpdateLevelBadge, frame) then
					frame.arcaneNameplatesLevelChangedPending = nil
				else
					SafeCall("native fallback", P.State.FallbackNative, frame)
				end
			end
			-- Native layer bits are set only on the relevant lifecycle transition.
			-- On failure restore the original native plate and explicitly report it.
			if frame.arcaneNameplatesAppliedCategory and frame.arcaneNameplatesOverlay
					and frame.arcaneNameplatesOverlay:IsVisible() then
				if P.State.HideNativePresentation(frame) == false then
					SafeCall("native restoration", P.State.FallbackNative, frame)
					P.Visuals.DetachHealthHook(frame)
					if not P.nativeLayerFailureReported then
						P.nativeLayerFailureReported = true
						C.Print("Native plate mask FAILED: " .. tostring(frame.arcaneNameplatesLayerFailure)
							.. ". Affected plates are UNSTYLED; no legacy masking. /arcane platemask for counts.")
					end
				end
			elseif frame.arcaneNameplatesAppliedCategory then
				SafeCall("native fallback", P.State.FallbackNative, frame)
			end
			i = i + 1
		end
	end
	-- Drain changed plates after the lifecycle scan; geometry and animation
	-- remain independently budgeted. There is no periodic health read.
	P.Visuals.SwarmTick(activePlates, now, PlateUpdateError)
end

local function RefreshAll()
	refreshPending = true
end

local function RestoreAll(nativeCompare)
	P.Visuals.ClearHealthQueue()
	for i = 1, table.getn(orderedPlates) do
		local frame = orderedPlates[i]
		P.Visuals.DetachHealthHook(frame)
		if nativeCompare and frame:IsVisible() then
			SafeCall("native plate restoration", P.State.FallbackNative, frame)
		else
			SafeCall("native plate restoration", P.State.RestoreNativeState, frame)
		end
	end
end

local function ResumeArcane()
	for i = 1, table.getn(orderedPlates) do
		local frame = orderedPlates[i]
		frame.arcaneNameplatesWasShown = false
		frame.arcaneNameplatesPendingReuse = true
		frame.arcaneNameplatesRetryAt = nil
		if frame.arcaneNameplatesLayerMaskSupported ~= false then P.Visuals.InstallHealthHook(frame) end
	end
	nextVisibilityProbe, nextPoolProbe = 0, 0
	refreshPending = true
end

-- Test-only, session-local A/B: keep V and all other addons/HUD parts
-- unchanged. The native renderer takes full ownership until restored.
C.ArcaneNameplatesCompareNative = function()
	if not scanFrame then return end
	P.nativeComparison = not P.nativeComparison
	if P.nativeComparison then
		RestoreAll(true)
		C.Print("Nameplate comparison: native plates. /arcane platecompare to restore Arcane.")
	else
		ResumeArcane()
		C.Print("Nameplate comparison: Arcane plates restored.")
	end
end

-- Read-only coverage. No argument parsing, saved setting or renderer switch.
C.ArcaneNameplatesReportMask = function()
	if not scanFrame then return end
	if P.nativeComparison then
		C.Print("Plate mask: native comparison is active (Arcane plates intentionally bypassed).")
		return
	end
	local layered, rejected, pending, reason = 0, 0, 0, nil
	for i = 1, activePlates.n do
		local frame = activePlates[i]
		if frame.arcaneNameplatesLayerMask == 3 then
			layered = layered + 1
		elseif frame.arcaneNameplatesLayerMaskSupported == false then
			rejected = rejected + 1
			reason = reason or frame.arcaneNameplatesLayerFailure
		else
			pending = pending + 1
		end
	end
	C.Print("Plate mask: " .. layered .. "/" .. activePlates.n .. " active plates using native draw layers; "
		.. rejected .. " REJECTED (unstyled), " .. pending .. " pending. No legacy mask."
		.. (reason and (" First rejection: " .. reason) or ""))
end

-- Manual, read-only diagnostics: reveal unsupported/silent native events
-- without switching renderers or doing extra health samples.
C.ArcaneNameplatesReportEvents = function()
	local hooked, rejected, callbacks, samples, changes, pending = P.Visuals.HealthEventReport()
	C.Print("Plate events (session): " .. hooked .. "/" .. table.getn(orderedPlates)
		.. " hooks, " .. rejected .. " rejected; " .. callbacks .. " callbacks, "
		.. samples .. " HP samples, " .. changes .. " changes, " .. pending .. " pending. No HP polling.")
end

C.ArcaneNameplatesRefresh = function()
	styleRevision = styleRevision + 1
	-- The style revision is sufficient for color, scale and label settings.
	-- World/API changes own the special-target refresh separately.
end

if C.OnUIScale then C.OnUIScale(function() C.ArcaneNameplatesRefresh(true) end) end

C.OnInit(function()
	local d = C.DB("nameplates", {
		showDebuffs = true, hideBossName = false,
		showShrunkName = false, showHealthText = true,
		showLevelBadges = true, animateSpecialHealth = false,
	})
	-- Arcane Nameplates is always active while Arcane is loaded; remove its retired global toggle.
	d["enabled"] = nil
	d["hideShrunkPlates"] = nil
	-- The regular-plate experiment is retired; old dev saves must not re-enable it.
	d["animateRegularHealth"] = nil
	scanFrame = CreateFrame("Frame", "ArcaneNameplatesDriver")
	scanFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	scanFrame:RegisterEvent("CHAT_MSG_ADDON")
	scanFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	scanFrame:SetScript("OnEvent", function()
		if event == "CHAT_MSG_ADDON" then
			if arg1 == "AZSUNITS" then specialDirty = true
			elseif arg1 == "AZSDEBUFFS" then specialDebuffsDirty = true end
			return
		end
		RefreshAll()
	end)
	-- Geometry/debuffs use the shared bus. Native HP events alone enqueue health.
	-- Animation is a separate cached-value job, with no work at rest.
	C.Poll.Add("nameplates.geometry", GEOMETRY_INTERVAL, SyncGeometry, true)
	C.Poll.Add("nameplates.debuffs", DEBUFF_INTERVAL, RefreshDebuffs, true)
	C.Poll.Add("nameplates.animation", 0.05, AnimatePlates, true)
	scanFrame:SetScript("OnUpdate", function()
		-- Native nameplate reuse can occur between any two frames; keep this
		-- inexpensive identity check immediate, never delay it behind a poll.
		if not P.nativeComparison then ScanNameplates() end
	end)
end)

C.OnWorld(function()
	if scanFrame then
		RefreshAll()
		worldChildCount, nextPoolProbe, nextVisibilityProbe = -1, 0, 0
		scanFrame:Show()
		C.Poll.Kick("nameplates.geometry")
		C.Poll.Kick("nameplates.debuffs")
	end
end)

C.OnLogout(function() RestoreAll() end)
