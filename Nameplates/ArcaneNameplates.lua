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
local activePlates = {}
local checkedWorldChildren = {}
local OVERLAY_INTERVAL = 0.10
local DEBUFF_INTERVAL = 0.25
local refreshPending = true
local specialDirty = false
local worldChildCount = -1
local nextPoolProbe = 0
local retryUnreadyChildren = false
local styleRevision = 0
local scanFrame

local reportedErrors = {}

local function ReportError(scope, err)
	local message = tostring(err)
	if reportedErrors[scope] == message then return end
	reportedErrors[scope] = message
	C.Print(C.L("Arcane Nameplates encountered an error in ") .. scope .. ": " .. message)
end

local function SafeCall(scope, callback, first, second)
	local ok, result, extra, fourth = pcall(callback, first, second)
	if not ok then
		ReportError(scope, result)
		return false
	end
	reportedErrors[scope] = nil
	return true, result, extra, fourth
end

local function RegisterPlate(frame)
	return P.State.RegisterPlate(frame, knownPlates, orderedPlates)
end

local function PlateUpdateError(frame, err)
	SafeCall("native fallback", P.State.FallbackNative, frame)
	ReportError("individual plate health update", err)
end

local function SyncOverlayValues()
	SafeCall("health-bar update", P.Visuals.SyncOverlayValues, activePlates, PlateUpdateError)
end

local function AnimatePlates(now)
	SafeCall("health-bar animation", P.Visuals.AnimationTick, now or GetTime(), PlateUpdateError)
end

local function ApplyKnownPlate(frame)
	if not frame or not frame.GetObjectType or frame:GetObjectType() ~= "Button" then return false end
	if not frame.IsVisible or not frame:IsVisible() then return false end

	local special = P.Special.IsBossOrGuardianPlate(frame)
	local category = special and "boss" or "regular"
	if not P.Visuals.Apply(frame) then return false end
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
	if SafeCall("boss and guardian index", P.Special.RefreshNames, specialDirty, orderedPlates) then
		specialDirty = false
	end
	for i = 1, table.getn(activePlates) do
		local frame = activePlates[i]
		if frame.arcaneNameplatesAppliedCategory == "boss" and frame:IsVisible() then
			if P.Option("showDebuffs") then
				SafeCall("boss debuff update", P.Special.UpdateDebuffs, frame)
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
		retryUnreadyChildren = DiscoverNativePool(children)
		worldChildCount = childCount
		nextPoolProbe = now + ((childCount == nil or retryUnreadyChildren) and 0.10 or 2)
	end

	-- The native pool can keep hundreds of hidden entries after a swarm.
	-- Check their visibility once, and do identity, styling and health work
	-- only for live entries. The active list is reused instead of allocated.
	local count = 0
	for i = 1, table.getn(orderedPlates) do
		local frame = orderedPlates[i]
		if frame:IsVisible() then
			local ok, registered = SafeCall("plate lifecycle", P.State.RefreshIdentity, frame)
			if ok and registered then
				count = count + 1
				activePlates[count] = frame
			else
				SafeCall("native fallback", P.State.FallbackNative, frame)
			end
		else
			frame.arcaneNameplatesWasShown = false
		end
	end
	for i = count + 1, table.getn(activePlates) do activePlates[i] = nil end

	-- World transitions refresh immediately. Ordinary enemy spawn/name churn
	-- and frequent AZSUNITS broadcasts do not rebuild the entire boss index;
	-- the debuff poll coalesces those events at most four times a second.
	if refreshPending then
		if SafeCall("boss and guardian index", P.Special.RefreshNames, true, orderedPlates) then
			refreshPending, specialDirty = false, false
		end
	end

	for i = 1, count do
		local frame = activePlates[i]
		local special = P.Special.IsBossOrGuardianPlate(frame)
		local category = special and "boss" or "regular"
		if frame.arcaneNameplatesNeedsStyle
				or frame.arcaneNameplatesNameChangedPending
				or frame.arcaneNameplatesAppliedCategory ~= category
				or frame.arcaneNameplatesStyleRevision ~= styleRevision then
				if not frame.arcaneNameplatesRetryAt or now >= frame.arcaneNameplatesRetryAt then
					local ok, applied = SafeCall("plate style", ApplyKnownPlate, frame)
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
		-- The native game updates level/skull/raid/hover regions after creating the pooled plate.
		-- Re-hide only the cached native presentation after those writes each UI update.
		if frame.arcaneNameplatesAppliedCategory and frame.arcaneNameplatesOverlay
				and frame.arcaneNameplatesOverlay:IsVisible() then
			P.State.HideNativePresentation(frame)
		elseif frame.arcaneNameplatesAppliedCategory then
			SafeCall("native fallback", P.State.FallbackNative, frame)
		end
	end
end

local function RefreshAll()
	refreshPending = true
end

local function RestoreAll()
	for i = 1, table.getn(orderedPlates) do
		local frame = orderedPlates[i]
		if frame then
			SafeCall("native plate restoration", P.State.RestoreNativeState, frame)
			if frame.arcaneNameplatesOverlay then frame.arcaneNameplatesOverlay:Hide() end
			P.Special.HideDebuffs(frame)
			if frame.arcaneNameplatesBossGuardianLabel then frame.arcaneNameplatesBossGuardianLabel:Hide() end
			if frame.arcaneNameplatesBossGuardianLabelHolder then frame.arcaneNameplatesBossGuardianLabelHolder:Hide() end
			frame.arcaneNameplatesNativeRestored = true
		end
	end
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
		showLevelBadges = true, animateRegularHealth = true,
	})
	-- Arcane Nameplates is always active while Arcane is loaded; remove its retired global toggle.
	d["enabled"] = nil
	d["hideShrunkPlates"] = nil
	scanFrame = CreateFrame("Frame", "ArcaneNameplatesDriver")
	scanFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	scanFrame:RegisterEvent("CHAT_MSG_ADDON")
	scanFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	scanFrame:SetScript("OnEvent", function()
		if event == "CHAT_MSG_ADDON" then
			if arg1 == "AZSUNITS" then specialDirty = true end
			return
		end
		RefreshAll()
	end)
	-- Keep native health/debuff reads on their existing shared intervals.
	-- Animation is a separate cached-value job, with no work at rest.
	C.Poll.Add("nameplates.overlay", OVERLAY_INTERVAL, SyncOverlayValues, true)
	C.Poll.Add("nameplates.debuffs", DEBUFF_INTERVAL, RefreshDebuffs, true)
	C.Poll.Add("nameplates.animation", 0.05, AnimatePlates, true)
	scanFrame:SetScript("OnUpdate", function()
		-- Native nameplate reuse can occur between any two frames; keep this
		-- inexpensive identity check immediate, never delay it behind a poll.
		ScanNameplates()
	end)
end)

C.OnWorld(function()
	if scanFrame then
		RefreshAll()
		worldChildCount, nextPoolProbe = -1, 0
		scanFrame:Show()
		C.Poll.Kick("nameplates.overlay")
		C.Poll.Kick("nameplates.debuffs")
	end
end)

C.OnLogout(function() RestoreAll() end)
