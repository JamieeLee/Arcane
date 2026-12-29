-- Native nameplate discovery and reversible state management.
-- Azeroth Survivors 1.12 plates have a fixed, documented shape:
-- anonymous WorldFrame Button; six root regions (4 textures, name + level FontStrings);
-- one direct StatusBar child. Identify that exact object once, then cache its regions.
local C = Arcane
C.Nameplates = C.Nameplates or {}
local P = C.Nameplates
P.State = {}
-- Isolated beta experiment; session-only, never saved.
P.layerMaskExperiment = true

local function NormalizeName(text)
	if not text then return nil end
	text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|r", "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then return nil end
	return text
end

local function IsOwnObject(frame, object)
	return object == frame.arcaneNameplatesOverlay
		or object == frame.arcaneNameplatesDebuffRow
		or object == frame.arcaneNameplatesBossGuardianLabelHolder
		or object == frame.arcaneNameplatesBossGuardianLabel
end

local function IsHealthStatusBar(bar)
	if not bar or bar:GetObjectType() ~= "StatusBar" then return false end
	local width, height = bar:GetWidth(), bar:GetHeight()
	-- Native plate bars are bounded horizontal strips. The upper bounds reject unrelated
	-- world-space widgets whose very wide StatusBars could otherwise create screen-sized overlays.
	return width and height and width >= 20 and width <= 512
		and height >= 3 and height <= 128 and width >= height * 2
end

local function CacheNativeParts(frame)
	if frame.arcaneNameplatesNativeRegions and frame.arcaneNameplatesNativeBar then return true end
	local regions = { frame:GetRegions() }
	if table.getn(regions) ~= 6 then return false end
	local children = { frame:GetChildren() }
	if table.getn(children) ~= 1 or not IsHealthStatusBar(children[1]) then return false end

	-- Exact order from CGNamePlateFrame: border, glow, name, level, skull, raid mark.
	if regions[1]:GetObjectType() ~= "Texture"
			or regions[2]:GetObjectType() ~= "Texture"
			or regions[3]:GetObjectType() ~= "FontString"
			or regions[4]:GetObjectType() ~= "FontString"
			or regions[5]:GetObjectType() ~= "Texture"
			or regions[6]:GetObjectType() ~= "Texture" then
		return false
	end
	frame.arcaneNameplatesNativeRegions = regions
	frame.arcaneNameplatesNameRegion = regions[3]
	frame.arcaneNameplatesLevelRegion = regions[4]
	frame.arcaneNameplatesNativeBar = children[1]
	return true
end

local function IdentifyNameplate(frame)
	if not frame or not frame.GetObjectType or frame:GetObjectType() ~= "Button" then return false end
	-- The native constructor explicitly creates an anonymous Button under WorldFrame.
	if type(frame.GetName) == "function" and frame:GetName() ~= nil then return false end
	local width, height = frame:GetWidth(), frame:GetHeight()
	if not width or not height or width <= 0 or width > 640 or height <= 0 or height > 192 then
		return false
	end
	return CacheNativeParts(frame)
end

local function GetPlateName(frame)
	local region = frame.arcaneNameplatesNameRegion
	if not region then
		if not CacheNativeParts(frame) then return nil end
		region = frame.arcaneNameplatesNameRegion
	end
	local raw = region:GetText()
	if frame.arcaneNameplatesRawName ~= raw then
		frame.arcaneNameplatesRawName = raw
		frame.arcaneNameplatesCachedName = NormalizeName(raw)
	end
	return frame.arcaneNameplatesCachedName
end

local function GetPlateLevel(frame)
	local region = frame.arcaneNameplatesLevelRegion
	if not region then
		if not CacheNativeParts(frame) then return nil end
		region = frame.arcaneNameplatesLevelRegion
	end
	local raw = region:GetText()
	if frame.arcaneNameplatesRawLevel ~= raw then
		frame.arcaneNameplatesRawLevel = raw
		frame.arcaneNameplatesCachedLevel = raw and string.find(raw, "^%d+$") and tonumber(raw) or nil
	end
	return frame.arcaneNameplatesCachedLevel
end

local function SaveObjectState(object, states, plate)
	plate = plate or object
	-- The root plate's visibility belongs to the game. Never restore it from our snapshot.
	if object ~= plate then
		if IsOwnObject(plate, object) then return end
		local state = { object = object, shown = object:IsShown() }
		if object.GetAlpha then state.alpha = object:GetAlpha() end
		table.insert(states, state)
	end
	local kind = object:GetObjectType()
	if kind ~= "Texture" and kind ~= "FontString" then
		local regions = { object:GetRegions() }
		for i = 1, table.getn(regions) do SaveObjectState(regions[i], states, plate) end
		local children = { object:GetChildren() }
		for i = 1, table.getn(children) do SaveObjectState(children[i], states, plate) end
	end
end

local function CaptureNativeState(frame)
	if frame.arcaneNameplatesNativeCaptured then return end
	if not CacheNativeParts(frame) then return end
	local states = {}
	-- Discovery already verified and cached the native root regions and bar.
	-- Capture their original state without enumerating the root a second time.
	for i = 1, 6 do SaveObjectState(frame.arcaneNameplatesNativeRegions[i], states, frame) end
	SaveObjectState(frame.arcaneNameplatesNativeBar, states, frame)
	frame.arcaneNameplatesNativeState = states
	frame.arcaneNameplatesNativeCaptured = true
	-- Nothing has changed yet; the first identity read need not restore
	-- the snapshot we just took.
	frame.arcaneNameplatesNativeRestored = true
end

-- The native renderer has independent per-frame draw-layer bits. A layer
-- mask does not hide a frame or a region, change its alpha, remove texture
-- objects or alter its health/geometry. The Arcane visuals are child frames.
-- The native Button can turn HIGHLIGHT back on during mouseover: keep the
-- existing same-frame glow guard rather than guessing about hover timing.
local layerNames = { "ARTWORK", "OVERLAY", "ARTWORK" }

local function ValidateLayerMask(frame)
	local regions, bar = frame.arcaneNameplatesNativeRegions, frame.arcaneNameplatesNativeBar
	if type(frame.DisableDrawLayer) ~= "function" or type(frame.EnableDrawLayer) ~= "function"
			or type(bar.DisableDrawLayer) ~= "function" or type(bar.EnableDrawLayer) ~= "function" then
		return false
	end
	-- Only opt in on the public Benilla/1.12 layout. Do not guess at a
	-- different client layout or apply a blanket mask to unrelated layers.
	if regions[1]:GetDrawLayer() ~= "ARTWORK" or regions[2]:GetDrawLayer() ~= "HIGHLIGHT"
			or regions[3]:GetDrawLayer() ~= "OVERLAY" or regions[4]:GetDrawLayer() ~= "OVERLAY"
			or regions[5]:GetDrawLayer() ~= "OVERLAY" or regions[6]:GetDrawLayer() ~= "ARTWORK" then
		return false
	end
	local fill = { bar:GetRegions() }
	return table.getn(fill) == 1 and fill[1]:GetObjectType() == "Texture"
		and fill[1]:GetDrawLayer() == "ARTWORK"
end

local function RestoreLayerMask(frame)
	local count = frame.arcaneNameplatesLayerMask
	if not count then return false end
	local bar = frame.arcaneNameplatesNativeBar
	local failed
	for i = count, 1, -1 do
		local owner = i == 3 and bar or frame
		if not pcall(owner.EnableDrawLayer, owner, layerNames[i]) then failed = true end
	end
	frame.arcaneNameplatesLayerMask = nil
	if failed then
		frame.arcaneNameplatesLayerMaskSupported = false
		if not P.layerMaskRestoreWarning then
			P.layerMaskRestoreWarning = true
			C.Print("Nameplate layer restore failed. /reload restores the native client frames.")
		end
	end
	return true
end

local function TryLayerMask(frame)
	if frame.arcaneNameplatesLayerMaskSupported == nil then
		local ok, supported = pcall(ValidateLayerMask, frame)
		frame.arcaneNameplatesLayerMaskSupported = ok and supported and true or false
	end
	if not frame.arcaneNameplatesLayerMaskSupported then return false end
	local bar = frame.arcaneNameplatesNativeBar
	for i = 1, 3 do
		local owner = i == 3 and bar or frame
		-- Record each attempted bit first, so even an exception after a write
		-- is reversible. Unsupported plates use the unchanged beta.2 mask.
		frame.arcaneNameplatesLayerMask = i
		if not pcall(owner.DisableDrawLayer, owner, layerNames[i]) then
			RestoreLayerMask(frame)
			frame.arcaneNameplatesLayerMaskSupported = false
			return false
		end
	end
	return true
end

local function RestoreNativeState(frame)
	if P.Visuals and P.Visuals.StopAnimation then P.Visuals.StopAnimation(frame) end
	if frame.arcaneNameplatesOverlay then frame.arcaneNameplatesOverlay:Hide() end
	local layered = RestoreLayerMask(frame)
	if type(frame.arcaneNameplatesNativeState) == "table" then
		for i = 1, table.getn(frame.arcaneNameplatesNativeState) do
			local state = frame.arcaneNameplatesNativeState[i]
			local object = state.object
			if object and not IsOwnObject(frame, object)
					and (not layered or object == frame.arcaneNameplatesNativeRegions[2]) then
				if object.SetAlpha and state.alpha ~= nil and object:GetAlpha() ~= state.alpha then
					object:SetAlpha(state.alpha)
				end
				if state.shown then
					if not object:IsShown() then object:Show() end
				elseif object:IsShown() then object:Hide() end
			end
		end
	end
	-- Root position, scale, size and visibility remain entirely game-owned.
	if frame.arcaneNameplatesBossGuardianLabel then frame.arcaneNameplatesBossGuardianLabel:Hide() end
	if frame.arcaneNameplatesBossGuardianLabelHolder then frame.arcaneNameplatesBossGuardianLabelHolder:Hide() end
	if frame.arcaneNameplatesDebuffRow then frame.arcaneNameplatesDebuffRow:Hide() end
	frame.arcaneNameplatesNativeRestored = true
	return layered
end

local function FallbackNative(frame, delay)
	local layered = RestoreNativeState(frame)
	-- An initially hidden pooled plate may have been captured with its bar hidden.
	-- The game owns the parent visibility (including V); only restore its health child.
	local source = frame.arcaneNameplatesNativeBar
	if source and frame:IsVisible() and not layered then
		source:Show()
		-- Some pooled entries were first observed while hidden. Restore a
		-- drawable native bar and current name/level, not its empty snapshot.
		if source:GetAlpha() == 0 then source:SetAlpha(1) end
		local name = frame.arcaneNameplatesNameRegion
		local level = frame.arcaneNameplatesLevelRegion
		if name and name:GetText() and name:GetText() ~= "" then name:Show(); name:SetAlpha(1) end
		if level and level:GetText() and level:GetText() ~= "" then level:Show(); level:SetAlpha(1) end
	end
	frame.arcaneNameplatesAppliedCategory = nil
	frame.arcaneNameplatesStyleRevision = -1
	frame.arcaneNameplatesRetryAt = GetTime() + (delay or 0.5)
end

local function HideArcanePresentation(frame)
	if P.Visuals and P.Visuals.StopAnimation then P.Visuals.StopAnimation(frame) end
	if frame.arcaneNameplatesOverlay then frame.arcaneNameplatesOverlay:Hide() end
	if frame.arcaneNameplatesDebuffRow then frame.arcaneNameplatesDebuffRow:Hide() end
	if frame.arcaneNameplatesBossGuardianLabelHolder then frame.arcaneNameplatesBossGuardianLabelHolder:Hide() end
	if frame.arcaneNameplatesBossGuardianLabel then frame.arcaneNameplatesBossGuardianLabel:Hide() end
end

local function HideNativePresentation(frame)
	local regions = frame.arcaneNameplatesNativeRegions
	-- Once the draw bits are set there is no repeated layer/API work. The
	-- native name and level remain readable; only the hover glow needs the
	-- old guard because the Button owns its HIGHLIGHT layer.
	if P.layerMaskExperiment and (frame.arcaneNameplatesLayerMask or TryLayerMask(frame)) then
		local glow = regions[2]
		if glow:IsShown() then glow:Hide() end
		return
	end
	if regions then
		for index = 1, 6 do
			local region = regions[index]
			if region and region:IsShown() then region:Hide() end
		end
	end
	-- Keep the native health source shown and its projected geometry alive.
	-- Only hide its pixels after the replacement was validated.
	local bar = frame.arcaneNameplatesNativeBar
	if bar and bar:GetAlpha() ~= 0 then bar:SetAlpha(0) end
end

local function InstallLifecycleHooks(frame)
	if frame.arcaneNameplatesLifecycleHooks then return end
	local oldOnShow = frame:GetScript("OnShow")
	local oldOnHide = frame:GetScript("OnHide")
	frame:SetScript("OnShow", function()
		if oldOnShow then oldOnShow() end
		if P.nativeComparison then return end
		if P.OnPlateVisibilityChanged then P.OnPlateVisibilityChanged(frame, true) end
		-- The game reuses hidden pool entries. Suppress the stale Arcane overlay,
		-- but leave the native presentation available until the replacement succeeds.
		frame.arcaneNameplatesPendingReuse = true
		frame.arcaneNameplatesWasShown = false
		FallbackNative(frame)
		frame.arcaneNameplatesRetryAt = nil
	end)
	frame:SetScript("OnHide", function()
		if oldOnHide then oldOnHide() end
		if P.nativeComparison then return end
		if P.OnPlateVisibilityChanged then P.OnPlateVisibilityChanged(frame, false) end
		frame.arcaneNameplatesPendingReuse = true
		frame.arcaneNameplatesWasShown = false
		HideArcanePresentation(frame)
	end)
	frame.arcaneNameplatesLifecycleHooks = true
end

local function RefreshIdentity(frame)
	local currentName = GetPlateName(frame)
	local currentLevel = GetPlateLevel(frame)
	local oldName = frame.arcaneNameplatesPlateName
	local oldLevel = frame.arcaneNameplatesPlateLevel
	local reactivated = frame.arcaneNameplatesPendingReuse or not frame.arcaneNameplatesWasShown
	frame.arcaneNameplatesPendingReuse = nil
	-- A reused plate may have no name for its first frame. Clearing the
	-- previous unit name avoids showing a stale boss-style overlay.
	local nameChanged = currentName ~= oldName
	local changed = nameChanged or reactivated
	if not changed and currentLevel == oldLevel then return true, false, false end

	if changed and not frame.arcaneNameplatesNativeRestored then
		-- Restore the one original snapshot before reapplying Arcane's child visuals.
		-- The native pool keeps the same six regions and StatusBar for the frame's lifetime.
		RestoreNativeState(frame)
	end
	frame.arcaneNameplatesPlateName = currentName
	if currentLevel then
		frame.arcaneNameplatesPlateLevel = currentLevel
	elseif changed then
		frame.arcaneNameplatesPlateLevel = nil
	end
	frame.arcaneNameplatesWasShown = true
	if frame.arcaneNameplatesPlateLevel ~= oldLevel then
		frame.arcaneNameplatesLevelChangedPending = true
	end

	if changed then
		-- A newly activated/reassigned native plate must not inherit the
		-- retry cooldown from its previous occupant.
		frame.arcaneNameplatesRetryAt = nil
		frame.arcaneNameplatesReadyRetries = nil
		frame.arcaneNameplatesDebuffUnitID = nil
		frame.arcaneNameplatesDebuffSignature = nil
		frame.arcaneNameplatesAppliedCategory = nil
		frame.arcaneNameplatesStyleRevision = -1
		frame.arcaneNameplatesNativeRestored = false
		frame.arcaneNameplatesNeedsStyle = true
		if nameChanged then frame.arcaneNameplatesNameChangedPending = true end
	end
	return true, changed, nameChanged and true or false
end

local function RegisterPlate(frame, knownPlates, orderedPlates)
	if not frame or not frame.GetObjectType or frame:GetObjectType() ~= "Button" then
		return false, false, false
	end

	local known = knownPlates[frame] and true or false
	if not known then
		if not IdentifyNameplate(frame) then return false, false, false end
		-- Register only after capturing a valid reversible snapshot. A failed
		-- discovery must never enter the fast identity path without it.
		CaptureNativeState(frame)
		if not frame.arcaneNameplatesNativeCaptured then return false, false, false end
		InstallLifecycleHooks(frame)
		knownPlates[frame] = true
		table.insert(orderedPlates, frame)
		frame.arcaneNameplatesSourceBar = frame.arcaneNameplatesNativeBar
		frame.arcaneNameplatesAppliedCategory = nil
		frame.arcaneNameplatesStyleRevision = -1
	end
	if not frame.arcaneNameplatesNativeCaptured then CaptureNativeState(frame) end
	if not frame.arcaneNameplatesNativeCaptured then return false, false, false end

	local visible = frame.IsVisible and frame:IsVisible()
	if not visible then
		frame.arcaneNameplatesWasShown = false
		return true, false, false
	end

	return RefreshIdentity(frame)
end

P.State.NormalizeName = NormalizeName
P.State.IsOwnObject = IsOwnObject
P.State.GetPlateName = GetPlateName
P.State.GetPlateLevel = GetPlateLevel
P.State.IsHealthStatusBar = IsHealthStatusBar
P.State.IdentifyNameplate = IdentifyNameplate
P.State.CacheNativeParts = CacheNativeParts
P.State.CaptureNativeState = CaptureNativeState
P.State.RestoreNativeState = RestoreNativeState
P.State.FallbackNative = FallbackNative
P.State.HideNativePresentation = HideNativePresentation
P.State.RegisterPlate = RegisterPlate
P.State.RefreshIdentity = RefreshIdentity
