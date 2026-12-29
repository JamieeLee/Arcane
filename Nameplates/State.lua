-- Native nameplate discovery and reversible state management.
-- Azeroth Survivors 1.12 plates have a fixed, documented shape:
-- anonymous WorldFrame Button; six root regions (4 textures, name + level FontStrings);
-- one direct StatusBar child. Identify that exact object once, then cache its regions.
local C = Arcane
C.Nameplates = C.Nameplates or {}
local P = C.Nameplates
P.State = {}

local function NormalizeName(text)
	if not text then return nil end
	text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|r", "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then return nil end
	return text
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

local function CaptureNativeState(frame)
	if frame.arcaneNameplatesNativeCaptured then return end
	if not CacheNativeParts(frame) then return end
	-- Only the hover glow is hidden directly. All other native presentation
	-- state (including alpha and visibility) is exclusively game-owned.
	frame.arcaneNameplatesNativeGlowShown = frame.arcaneNameplatesNativeRegions[2]:IsShown()
	frame.arcaneNameplatesNativeCaptured = true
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
		return false, "draw-layer API unavailable"
	end
	-- Only opt in on the public Benilla/1.12 layout. Do not guess at a
	-- different client layout or apply a blanket mask to unrelated layers.
	local expected = { "ARTWORK", "HIGHLIGHT", "OVERLAY", "OVERLAY", "OVERLAY", "ARTWORK" }
	for i = 1, 6 do
		local actual = regions[i]:GetDrawLayer()
		if actual ~= expected[i] then
			return false, "root region " .. i .. ": " .. tostring(actual) .. " (expected " .. expected[i] .. ")"
		end
	end
	local fill = { bar:GetRegions() }
	if table.getn(fill) ~= 1 or fill[1]:GetObjectType() ~= "Texture" then
		return false, "native health fill structure differs"
	end
	local actual = fill[1]:GetDrawLayer()
	if actual ~= "ARTWORK" then return false, "native health fill layer: " .. tostring(actual) end
	return true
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
		frame.arcaneNameplatesLayerFailure = "native draw-layer restore failed"
		if not P.layerMaskRestoreWarning then
			P.layerMaskRestoreWarning = true
			C.Print("Nameplate layer restore failed. /reload restores the native client frames.")
		end
	end
	return true
end

local function TryLayerMask(frame)
	if frame.arcaneNameplatesLayerMaskSupported == nil then
		local ok, supported, reason = pcall(ValidateLayerMask, frame)
		frame.arcaneNameplatesLayerMaskSupported = ok and supported and true or false
		if not frame.arcaneNameplatesLayerMaskSupported then
			frame.arcaneNameplatesLayerFailure = ok and reason or tostring(supported)
		end
	end
	if not frame.arcaneNameplatesLayerMaskSupported then return false end
	local bar = frame.arcaneNameplatesNativeBar
	for i = 1, 3 do
		local owner = i == 3 and bar or frame
		-- Record each attempted bit first, so even an exception after a write
		-- is reversible. Unsupported plates are left unstyled.
		frame.arcaneNameplatesLayerMask = i
		local ok, err = pcall(owner.DisableDrawLayer, owner, layerNames[i])
		if not ok then
			RestoreLayerMask(frame)
			frame.arcaneNameplatesLayerMaskSupported = false
			frame.arcaneNameplatesLayerFailure = "DisableDrawLayer(" .. layerNames[i] .. "): " .. tostring(err)
			return false
		end
	end
	return true
end

local function RestoreNativeState(frame)
	if P.Visuals and P.Visuals.StopAnimation then P.Visuals.StopAnimation(frame) end
	if frame.arcaneNameplatesOverlay then frame.arcaneNameplatesOverlay:Hide() end
	local layered = RestoreLayerMask(frame)
	if layered then
		local glow = frame.arcaneNameplatesNativeRegions[2]
		if frame.arcaneNameplatesNativeGlowShown then
			if not glow:IsShown() then glow:Show() end
		elseif glow:IsShown() then
			glow:Hide()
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
	-- Return ownership to the unmodified game renderer when geometry is
	-- unavailable. There is no alternate Arcane masking implementation.
	RestoreNativeState(frame)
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
	-- There is exactly one Arcane mask: the native draw-layer bits.
	-- Only the native Button's dynamic HIGHLIGHT glow needs its existing
	-- same-frame guard; do not alter the original health bar's alpha.
	if not frame.arcaneNameplatesLayerMask and not TryLayerMask(frame) then return false end
	local glow = frame.arcaneNameplatesNativeRegions[2]
	if glow:IsShown() then glow:Hide() end
	return true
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
		-- Restore native draw layers before reapplying Arcane's child visuals.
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
