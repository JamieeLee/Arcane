-- Nameplate visuals: overlay creation, health display and labels.
local C = Arcane
C.Nameplates = C.Nameplates or {}
local P = C.Nameplates
P.Visuals = {}

-- The native plate and its source use the game's projected coordinate space.
-- Resize our visual in that space; changing an anchored child's frame scale
-- can displace its anchor in the legacy client. At 100% keep the original
-- native-relative plate dimensions. (The game already scales the source.)
local function PlateScale()
	return C.GetUIScale and C.GetUIScale() or 1
end

local function IsDrawable(frame)
	local overlay, source = frame.arcaneNameplatesOverlay, frame.arcaneNameplatesSourceBar
	if not overlay or not source or not overlay:IsVisible() then return false end
	-- IsVisible alone says nothing about whether the anchor has been resolved.
	-- Check screen-space proximity to the live native health bar, when the
	-- legacy client supplies GetCenter. An unresolved/offscreen replacement
	-- must never be allowed to suppress the native presentation.
	if overlay:GetWidth() <= 0 or overlay:GetHeight() <= 0 then return false end
	if overlay.GetCenter and source.GetCenter then
		local x, y = overlay:GetCenter()
		local sx, sy = source:GetCenter()
		if type(x) ~= "number" or type(y) ~= "number" or type(sx) ~= "number" or type(sy) ~= "number" then return false end
		local scale = overlay.GetEffectiveScale and overlay:GetEffectiveScale() or 1
		local sourceScale = source.GetEffectiveScale and source:GetEffectiveScale() or scale
		if not scale or scale <= 0 or not sourceScale or sourceScale <= 0 then return false end
		if math.abs(x * scale - sx * sourceScale) > (source:GetWidth() + 40) * sourceScale
				or math.abs(y * scale - sy * sourceScale) > (source:GetHeight() + 40) * sourceScale then return false end
	end
	return true
end

local function HideShrunkNameLabel(frame)
	local text = frame.arcaneNameplatesShrunkLabel
	if text then C.Vis(text, false) end
end

local function UpdateShrunkNameLabel(frame)
	local name = frame.arcaneNameplatesPlateName
	if not P.Option("showShrunkName") or frame.arcaneNameplatesBossGuardian
			or not name or name == "" then
		HideShrunkNameLabel(frame)
		return
	end
	-- A regular enemy name is just one FontString on the bar. It does not
	-- need a second full-size frame above every native projection.
	local text = frame.arcaneNameplatesShrunkLabel
	local anchor = frame.arcaneNameplatesOverlay
	local scale = PlateScale()
	if not text then
		text = C.Text(anchor, C.FONT, 10 * scale, "OUTLINE", "CENTER")
		text:SetTextColor(1, 0.86, 0.78)
		frame.arcaneNameplatesShrunkLabel = text
	end
	C.Place(text, "BOTTOM", anchor, "TOP", 0, 2 * scale)
	if text.csize ~= 10 * scale then C.SetFace(text, C.FONT, 10 * scale, "OUTLINE") end
	C.Size(text, 160 * scale, 12 * scale)
	C.SetText(text, name)
	C.Vis(text, true)
end

local function UpdateNamePlaceholder(frame)
	local label = frame.arcaneNameplatesBossGuardianLabel
	if not frame.arcaneNameplatesBossGuardian then
		if label then label:Hide() end
		if frame.arcaneNameplatesBossGuardianLabelHolder then
			frame.arcaneNameplatesBossGuardianLabelHolder:Hide()
		end
		UpdateShrunkNameLabel(frame)
		return
	end
	HideShrunkNameLabel(frame)
	if frame.arcaneNameplatesBossGuardian and P.Option("hideBossName") then
		if label then label:Hide() end
		if frame.arcaneNameplatesBossGuardianLabelHolder then
			frame.arcaneNameplatesBossGuardianLabelHolder:Hide()
		end
		return
	end
	P.Special.UpdateBossGuardianLabel(frame)
	P.Special.ApplyBossGuardianLabelFont(frame)
end

local PLATE_ENEMY_COLORS = {
	{ 0.30, 0.02, 0.02 }, { 0.72, 0.05, 0.04 }, { 1.00, 0.30, 0.14 },
}

local function BarColor(category)
	if type(C.ArcaneNameplatesBarColor) == "function" then return C.ArcaneNameplatesBarColor(category) end
	return nil
end

local colorStops = {}
local function PlateColorStops(category)
	local color = BarColor(category)
	if not color then return PLATE_ENEMY_COLORS end
	local cached = colorStops[category]
	if cached and cached.r == color[1] and cached.g == color[2] and cached.b == color[3] then
		return cached
	end
	local stops = { r = color[1], g = color[2], b = color[3],
		{ color[1] * 0.32, color[2] * 0.32, color[3] * 0.32 },
		{ color[1] * 0.86, color[2] * 0.86, color[3] * 0.86 },
		{ C.Clamp(color[1] * 1.08, 0, 1), C.Clamp(color[2] * 1.08, 0, 1), C.Clamp(color[3] * 1.08, 0, 1) },
	}
	colorStops[category] = stops
	return stops
end

local function PlateHealthText(value, maximum)
	local hp = math.floor((value or 0) + 0.5)
	local hpm = math.floor((maximum or 0) + 0.5)
	-- No spaces around the separator: a FontString may wrap at spaces, which made the
	-- health pair appear as two stacked rows when a large health value crossed the width limit.
	if hpm >= 100000 then return C.Short(hp) .. "/" .. C.Short(hpm) end
	return C.Commas(hp) .. "/" .. C.Commas(hpm)
end

local function FitHealthText(frame, width, baseSize)
	local text = frame.arcaneNameplatesHealthText
	if not text then return end
	if frame.arcaneNameplatesHealthTextWidth ~= width then
		text:SetWidth(width)
		frame.arcaneNameplatesHealthTextWidth = width
	end
	if frame.arcaneNameplatesHealthTextBaseSize == baseSize
			and frame.arcaneNameplatesHealthTextFitWidth == width
			and frame.arcaneNameplatesHealthTextFitText == text.mt then
		return
	end

	local size = baseSize
	if text.csize ~= size then C.SetFace(text, C.FONT, size, "OUTLINE") end
	local measured = text:GetStringWidth() or 0
	while measured > width and size > 6 do
		size = size - 0.5
		C.SetFace(text, C.FONT, size, "OUTLINE")
		measured = text:GetStringWidth() or 0
	end
	if frame.arcaneNameplatesHealthTextSize ~= size then
		text:SetHeight(size * 1.6)
		frame.arcaneNameplatesHealthTextSize = size
	end
	frame.arcaneNameplatesHealthTextBaseSize = baseSize
	frame.arcaneNameplatesHealthTextFitWidth = width
	frame.arcaneNameplatesHealthTextFitText = text.mt
end

local function UpdatePlateHealthText(frame, value, maximum)
	if not P.Option("showHealthText") then
		if frame.arcaneNameplatesHealthText and frame.arcaneNameplatesHealthText:IsShown() then
			frame.arcaneNameplatesHealthText:Hide()
		end
		return
	end
	local scale = PlateScale()
	local baseSize = (frame.arcaneNameplatesBossGuardian and 10 or 8) * scale
	local width = math.max(36 * scale, frame.arcaneNameplatesOverlayWidth - 8 * scale)
	if not frame.arcaneNameplatesHealthText then
		local text = C.Text(frame.arcaneNameplatesHealthBar.top, C.FONT, baseSize, "OUTLINE",
			"CENTER", width)
		text:SetPoint("CENTER", frame.arcaneNameplatesOverlay, "CENTER", 0, 0)
		frame.arcaneNameplatesHealthText = text
		frame.arcaneNameplatesHealthTextWidth = width
	end

	if frame.arcaneNameplatesHealthTextValue ~= value
			or frame.arcaneNameplatesHealthTextMaximum ~= maximum then
		C.SetText(frame.arcaneNameplatesHealthText, PlateHealthText(value, maximum))
		frame.arcaneNameplatesHealthTextValue = value
		frame.arcaneNameplatesHealthTextMaximum = maximum
	end
	FitHealthText(frame, width, baseSize)
	if not frame.arcaneNameplatesHealthText:IsShown() then frame.arcaneNameplatesHealthText:Show() end
end

local function EnsureLevelBadge(frame)
	if frame.arcaneNameplatesLevelBadge then return frame.arcaneNameplatesLevelBadge end
	local overlay = frame.arcaneNameplatesOverlay
	if not overlay then return nil end

	local scale = PlateScale()
	local size = math.max(16 * scale, math.min(20 * scale, frame.arcaneNameplatesOverlayHeight + 9 * scale))
	local badge = CreateFrame("Frame", nil, overlay)
	badge:SetWidth(size)
	badge:SetHeight(size)
	badge:SetPoint("LEFT", overlay, "RIGHT", -1, 0)
	local badgeLevel = overlay:GetFrameLevel() + 5
	badge:SetFrameLevel(badgeLevel)
	frame.arcaneNameplatesLevelBadgeFrameLevel = badgeLevel

	badge.edge = C.Tex(badge, "BACKGROUND", C.FLAT)
	badge.edge:SetAllPoints(badge)
	badge.fill = C.Tex(badge, "BORDER", C.FLAT)
	badge.fill:SetPoint("TOPLEFT", badge, "TOPLEFT", 1, -1)
	badge.fill:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -1, 1)
	-- Let the level FontString measure its natural width/height. A fixed
	-- rectangle can make the legacy font renderer substitute "..." even
	-- for a one-digit level at a fractional UI scale.
	badge.text = C.Text(badge, C.FONT, 8 * scale, "OUTLINE", "CENTER")
	badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
	badge.text:SetText("")

	frame.arcaneNameplatesLevelBadge = badge
	frame.arcaneNameplatesLevelBadgeSize = size
	return badge
end

local function UpdatePlateLevelBadge(frame)
	-- The badge is a separate child of the health bar. Hide an existing one before
	-- allocating or updating anything; on a new plate, disabling it creates nothing.
	if not P.Option("showLevelBadges") then
		local badge = frame.arcaneNameplatesLevelBadge
		if badge and badge:IsShown() then badge:Hide() end
		return
	end
	local level = frame.arcaneNameplatesPlateLevel
	if type(level) ~= "number" or level < 1 then
		local badge = frame.arcaneNameplatesLevelBadge
		if badge and badge:IsShown() then badge:Hide() end
		return
	end
	local badge = EnsureLevelBadge(frame)
	if not badge then return end
	local scale = PlateScale()
	local size = math.max(16 * scale, math.min(20 * scale, frame.arcaneNameplatesOverlayHeight + 9 * scale))
	if frame.arcaneNameplatesLevelBadgeSize ~= size then
		badge:SetWidth(size)
		badge:SetHeight(size)
		frame.arcaneNameplatesLevelBadgeSize = size
	end
	local badgeLevel = frame.arcaneNameplatesOverlay:GetFrameLevel() + 5
	if frame.arcaneNameplatesLevelBadgeFrameLevel ~= badgeLevel then
		badge:SetFrameLevel(badgeLevel)
		frame.arcaneNameplatesLevelBadgeFrameLevel = badgeLevel
	end
	local levelText = tostring(math.floor(level))
	if frame.arcaneNameplatesLevelBadgeText ~= levelText then
		C.SetText(badge.text, levelText)
		frame.arcaneNameplatesLevelBadgeText = levelText
	end
	if badge.fitText ~= levelText or badge.fitSize ~= size or badge.fitScale ~= scale then
		local fontSize = 8 * scale
		C.SetFace(badge.text, C.FONT, fontSize, "OUTLINE")
		local measured = badge.text:GetStringWidth() or 0
		while measured > size - 2 * scale and fontSize > 5 * scale do
			fontSize = fontSize - 0.5 * scale
			C.SetFace(badge.text, C.FONT, fontSize, "OUTLINE")
			measured = badge.text:GetStringWidth() or 0
		end
		badge.fitText, badge.fitSize, badge.fitScale = levelText, size, scale
	end

	if frame.arcaneNameplatesLevelBadgeThemeStamp ~= C.palStamp then
		local pal = C.Pal()
		badge.edge:SetVertexColor(pal.rim[1], pal.rim[2], pal.rim[3], 1)
		badge.fill:SetVertexColor(pal.trough[1], pal.trough[2], pal.trough[3], 0.98)
		badge.text:SetTextColor(pal.title[1], pal.title[2], pal.title[3])
		frame.arcaneNameplatesLevelBadgeThemeStamp = C.palStamp
	end
	if not badge:IsShown() then badge:Show() end
end

-- Dense, reused list of changing special plates only. A pooled hide, style
-- reset or native fallback removes the entry in O(1); no idle plate scan.
-- Explicit length for the directly maintained dense list (Lua 5.0).
local animating = { n = 0 }
local animationIndex = {}
local animationNext = 0

local function StopAnimation(frame)
	local index = animationIndex[frame]
	if not index then return end
	local last = animating.n
	local tail = animating[last]
	animating[index] = tail
	animating[last] = nil
	animating.n = last - 1
	animationIndex[frame] = nil
	if index ~= last then animationIndex[tail] = index end
end

local function StartAnimation(frame)
	if animationIndex[frame] then return end
	local index = animating.n + 1
	animating.n = index
	animating[index], animationIndex[frame] = frame, index
end

-- Bound the aggregate work in a swarm and spread it across render
-- frames. Do not accumulate a backlog after a hitch. Initial/new/reused
-- plates still draw synchronously; settled small groups keep their cadence.
local GEOMETRY_SWARM, ANIMATION_SWARM = 64, 40
local SWARM_RATE, SWARM_FRAME_CAP = 1200, 48
local geometrySlice = { cursor = 1, credit = 0 }
local animationSlice = { cursor = 1, credit = 0 }

local function SliceBudget(slice, count, now, perPlate)
	local dt = slice.at and math.max(0, math.min(0.05, now - slice.at)) or 0
	slice.at = now
	local rate = math.min(count * (perPlate or 10), SWARM_RATE)
	slice.credit = math.min(SWARM_FRAME_CAP, slice.credit + dt * rate)
	local budget = math.min(count, math.floor(slice.credit + 0.00001))
	slice.credit = math.max(0, slice.credit - budget)
	return budget
end

local function ResetSlice(slice)
	slice.at, slice.credit, slice.cursor = nil, 0, 1
end

local function AnimateOne(frame, now, calm, onError)
	if frame.arcaneNameplatesAppliedCategory ~= "boss" or not frame:IsVisible()
			or not frame.arcaneNameplatesOverlay:IsShown() then
		StopAnimation(frame)
		return false
	end
	local bar = frame.arcaneNameplatesHealthBar
	local ok, active = pcall(C.PlateBarAnimate, bar, now, calm)
	if not ok then
		StopAnimation(frame)
		onError(frame, active)
		return false
	elseif not active then
		StopAnimation(frame)
		return false
	end
	return true
end

local function AnimationTick(now, onError)
	local count = animating.n
	if count == 0 then return end
	if count >= ANIMATION_SWARM or now < animationNext then return end
	animationNext = now + 0.05 - 0.00001
	local calm = ArcaneDB and ArcaneDB.calm
	local i = 1
	while i <= animating.n do
		if AnimateOne(animating[i], now, calm, onError) then i = i + 1 end
	end
end

local function SwarmAnimationTick(now, onError)
	local count = animating.n
	if count < ANIMATION_SWARM then ResetSlice(animationSlice); return end
	local budget = SliceBudget(animationSlice, count, now)
	local calm = ArcaneDB and ArcaneDB.calm
	for i = 1, budget do
		local n = animating.n
		if n == 0 then break end
		if animationSlice.cursor > n then animationSlice.cursor = 1 end
		local frame = animating[animationSlice.cursor]
		if AnimateOne(frame, now, calm, onError) then
			animationSlice.cursor = animationSlice.cursor + 1
		end
	end
end

-- Experimental native-health event queue. A callback only marks its pooled
-- frame; the controller drains after identity/style updates have completed.
-- No polling substitute: this development build must expose missing events.
local queued, nextDirty = {}, {}
local dirtyHead, dirtyTail, dirtyCount = nil, nil, 0
local dirtyAt, dirtyCredit = nil, SWARM_FRAME_CAP
local healthEvents = { hooked = 0, rejected = 0, callbacks = 0, samples = 0, changes = 0 }

local function QueueHealth(frame)
	if P.nativeComparison then return end
	healthEvents.callbacks = healthEvents.callbacks + 1
	if not frame.arcaneNameplatesAppliedCategory or not frame.arcaneNameplatesWasShown then return end
	if queued[frame] == nil then
		if dirtyTail then nextDirty[dirtyTail] = frame else dirtyHead = frame end
		dirtyTail, dirtyCount = frame, dirtyCount + 1
	end
	queued[frame] = true
end

local function CancelHealth(frame)
	if queued[frame] ~= nil then queued[frame] = false end
end

local function ClearHealthQueue()
	while dirtyHead do
		local frame = dirtyHead
		dirtyHead = nextDirty[frame]
		nextDirty[frame], queued[frame] = nil, nil
	end
	dirtyTail, dirtyCount = nil, 0
	dirtyAt, dirtyCredit = nil, SWARM_FRAME_CAP
end

local function InstallHealthHook(frame)
	if frame.arcaneNameplatesHealthHook then return end
	local source = frame.arcaneNameplatesNativeBar
	local hook = {}
	frame.arcaneNameplatesHealthHook = hook
	if not source or type(source.GetScript) ~= "function" or type(source.SetScript) ~= "function" then
		healthEvents.rejected = healthEvents.rejected + 1
		return
	end
	if type(source.HasScript) == "function" then
		local ok, supported = pcall(source.HasScript, source, "OnValueChanged")
		if not ok or not supported or supported == 0 then
			healthEvents.rejected = healthEvents.rejected + 1
			return
		end
	end
	local ok, previous = pcall(source.GetScript, source, "OnValueChanged")
	if not ok then
		healthEvents.rejected = healthEvents.rejected + 1
		return
	end
	-- Keep any native/addon callback, including the legacy this/arg globals.
	local function Changed(first, second, third)
		if type(previous) == "function" then previous(first, second, third) end
		QueueHealth(frame)
	end
	ok = pcall(source.SetScript, source, "OnValueChanged", Changed)
	if not ok then
		healthEvents.rejected = healthEvents.rejected + 1
		return
	end
	hook.source, hook.previous, hook.callback = source, previous, Changed
	healthEvents.hooked = healthEvents.hooked + 1
end

local function DetachHealthHook(frame)
	local hook = frame.arcaneNameplatesHealthHook
	if not hook or not hook.source then return end
	local ok, current = pcall(hook.source.GetScript, hook.source, "OnValueChanged")
	-- Don't overwrite a third party's later wrapper.
	if not ok or current ~= hook.callback then return end
	ok = pcall(hook.source.SetScript, hook.source, "OnValueChanged", hook.previous)
	if ok then
		frame.arcaneNameplatesHealthHook = nil
		healthEvents.hooked = healthEvents.hooked - 1
	end
end

local function HealthEventReport()
	return healthEvents.hooked, healthEvents.rejected, healthEvents.callbacks,
		healthEvents.samples, healthEvents.changes, dirtyCount
end

local function ApplyPlateStyle(frame, special)
	CancelHealth(frame)
	StopAnimation(frame)
	frame.arcaneNameplatesNativeRestored = nil
	if not special then
		if frame.arcaneNameplatesBossGuardianLabel then frame.arcaneNameplatesBossGuardianLabel:Hide() end
		if frame.arcaneNameplatesDebuffRow then frame.arcaneNameplatesDebuffRow:Hide() end
	end
	local overlay = frame.arcaneNameplatesOverlay
	local bar = frame.arcaneNameplatesHealthBar
	local source = frame.arcaneNameplatesSourceBar
	if not overlay or not bar or not source then return false end
	local width = frame.arcaneNameplatesOverlayWidth
	local height = frame.arcaneNameplatesOverlayHeight
	if bar.w ~= width or bar.h ~= height then C.BarLayout(bar, width, height) end
	local level = math.max(frame:GetFrameLevel() + 2, source:GetFrameLevel() + 1)
	if overlay:GetFrameLevel() ~= level then overlay:SetFrameLevel(level) end
	UpdatePlateLevelBadge(frame)
	if frame.arcaneNameplatesBarThemeStamp ~= C.palStamp then
		C.BarTheme(bar, C.Pal())
		frame.arcaneNameplatesBarThemeStamp = C.palStamp
	end
	local stops = PlateColorStops(special and "boss" or "regular")
	C.BarColors(bar, stops[1], stops[2], stops[3])
	-- Draw the initial health before transferring ownership to the replacement.
	local minimum, maximum = source:GetMinMaxValues()
	local value = source:GetValue()
	local range = (maximum or 0) - (minimum or 0)
	if type(value) ~= "number" or range <= 0 then return false end
	C.PlateBarStep(bar, (value - minimum) / range)
	UpdatePlateHealthText(frame, value, maximum)
	frame.arcaneNameplatesLastValue = value
	frame.arcaneNameplatesLastMaximum = maximum
	frame.arcaneNameplatesLastMinimum = minimum
	UpdateNamePlaceholder(frame)
	if not overlay:IsShown() then overlay:Show() end
	return IsDrawable(frame)
end

local function CreatePlateOverlay(frame, special)
	-- The native StatusBar is the one direct StatusBar child of the exact WorldFrame plate.
	-- Center the replacement on that bar; do not reuse its BOTTOMLEFT point with a center offset.
	local source = frame.arcaneNameplatesSourceBar or frame.arcaneNameplatesNativeBar
	if not source or not P.State.IsHealthStatusBar(source) then return false end
	frame.arcaneNameplatesSourceBar = source

	local originalWidth, originalHeight = source:GetWidth(), source:GetHeight()
	if not originalWidth or not originalHeight or originalWidth < 20 or originalWidth > 512
			or originalHeight < 3 or originalHeight > 128 then return false end
	frame.arcaneNameplatesSourceOriginalWidth = originalWidth
	frame.arcaneNameplatesSourceOriginalHeight = originalHeight

	local visualScale = special and 1 or 0.75
	local scale = PlateScale()
	local width, height = originalWidth * visualScale * scale, originalHeight * visualScale * scale
	local offsetX, offsetY = 10 * scale, 14 * scale
	if visualScale == 1 then offsetX, offsetY = 0, 0 end

	if not frame.arcaneNameplatesHealthBar then
		local bar = C.NewPlateBar(frame, width, height)
		frame.arcaneNameplatesHealthBar = bar
		frame.arcaneNameplatesOverlay = bar.frame
		bar.frame:Hide()
	else
		local bar = frame.arcaneNameplatesHealthBar
		if bar.w ~= width or bar.h ~= height then C.BarLayout(bar, width, height) end
	end

	frame.arcaneNameplatesOverlayWidth, frame.arcaneNameplatesOverlayHeight = width, height
	local overlay = frame.arcaneNameplatesOverlay
	C.Place(overlay, "CENTER", source, "CENTER", offsetX, offsetY)
	return true
end

local function Apply(frame, special)
	-- V remains the game's native visibility control. The Arcane bar is parented to
	-- this same pooled plate, so the game hides and shows the replacement with it.
	if special == nil then special = P.Special.IsBossOrGuardianPlate(frame) end
	if not CreatePlateOverlay(frame, special) then return false end
	return ApplyPlateStyle(frame, special)
end

-- Geometry, palette and visibility are independent from HP. This function
-- never samples health on a settled plate, unless its actual size changed
-- and the overlay needs to be recreated/reinitialized.
local function CheckGeometry(frame)
	local source = frame.arcaneNameplatesSourceBar
	if not (source and frame.arcaneNameplatesHealthBar and frame.arcaneNameplatesOverlay) then return end
	if not IsDrawable(frame) then error("nameplate anchor unavailable") end
	local sourceWidth, sourceHeight = source:GetWidth(), source:GetHeight()
	if math.abs(sourceWidth - (frame.arcaneNameplatesSourceOriginalWidth or 0)) > 0.5
			or math.abs(sourceHeight - (frame.arcaneNameplatesSourceOriginalHeight or 0)) > 0.5 then
		if not Apply(frame) then error("nameplate geometry unavailable") end
		return
	end
	if frame.arcaneNameplatesBarThemeStamp ~= C.palStamp then
		C.BarTheme(frame.arcaneNameplatesHealthBar, C.Pal())
		frame.arcaneNameplatesBarThemeStamp = C.palStamp
		UpdatePlateLevelBadge(frame)
	end
end

local function SyncOne(frame, now)
	local bar = frame.arcaneNameplatesHealthBar
	local source = frame.arcaneNameplatesSourceBar
	if not (bar and source and frame.arcaneNameplatesOverlay) then return end
	healthEvents.samples = healthEvents.samples + 1
	local minimum, maximum = source:GetMinMaxValues()
	local range = (maximum or 0) - (minimum or 0)
	local value = source:GetValue()
	if type(value) ~= "number" or range <= 0 then error("nameplate health unavailable") end
	if value ~= frame.arcaneNameplatesLastValue
			or maximum ~= frame.arcaneNameplatesLastMaximum
			or minimum ~= frame.arcaneNameplatesLastMinimum then
		healthEvents.changes = healthEvents.changes + 1
		local target = (value - minimum) / range
		if frame.arcaneNameplatesAppliedCategory == "boss" and P.Option("animateSpecialHealth")
				and maximum == frame.arcaneNameplatesLastMaximum and minimum == frame.arcaneNameplatesLastMinimum then
			if C.PlateBarTarget(bar, target, now) then
				StartAnimation(frame)
			else
				StopAnimation(frame)
			end
		else
			StopAnimation(frame)
			C.PlateBarStep(bar, target)
		end
		UpdatePlateHealthText(frame, value, maximum)
		frame.arcaneNameplatesLastValue = value
		frame.arcaneNameplatesLastMaximum = maximum
		frame.arcaneNameplatesLastMinimum = minimum
	end
end

local function DrainHealth(now, onError)
	-- FIFO, one pending entry per native bar, bounded per render. Multiple
	-- hits on the same enemy before its turn sample only the latest value.
	local dt = dirtyAt and math.max(0, math.min(0.05, now - dirtyAt)) or 0
	dirtyAt = now
	dirtyCredit = math.min(SWARM_FRAME_CAP, dirtyCredit + dt * SWARM_RATE)
	local budget = math.min(dirtyCount, math.floor(dirtyCredit + 0.00001))
	dirtyCredit = math.max(0, dirtyCredit - budget)
	for i = 1, budget do
		local frame = dirtyHead
		if not frame then break end
		local pending = queued[frame]
		dirtyHead = nextDirty[frame]
		nextDirty[frame], queued[frame] = nil, nil
		dirtyCount = dirtyCount - 1
		if not dirtyHead then dirtyTail = nil end
		if pending and frame.arcaneNameplatesAppliedCategory and frame.arcaneNameplatesWasShown
				and frame:IsVisible() then
			local ok, err = pcall(SyncOne, frame, now)
			if not ok then onError(frame, err) end
		end
	end
end

local function GeometryOne(frame, onError)
	if frame.arcaneNameplatesAppliedCategory and frame:IsVisible() then
		local ok, err = pcall(CheckGeometry, frame)
		if not ok then onError(frame, err) end
	end
end

local function SyncGeometry(activePlates, onError)
	if activePlates.n >= GEOMETRY_SWARM then return end
	for i = 1, activePlates.n do GeometryOne(activePlates[i], onError) end
end

local function SwarmTick(activePlates, now, onError)
	DrainHealth(now, onError)
	local count = activePlates.n
	if count < GEOMETRY_SWARM then
		ResetSlice(geometrySlice)
	else
		local budget = SliceBudget(geometrySlice, count, now, 3)
		for i = 1, budget do
			if geometrySlice.cursor > count then geometrySlice.cursor = 1 end
			GeometryOne(activePlates[geometrySlice.cursor], onError)
			geometrySlice.cursor = geometrySlice.cursor + 1
		end
	end
	SwarmAnimationTick(now, onError)
end

P.Visuals.StopAnimation = StopAnimation
P.Visuals.AnimationTick = AnimationTick
P.Visuals.UpdateLevelBadge = UpdatePlateLevelBadge
P.Visuals.IsDrawable = IsDrawable
P.Visuals.Apply = Apply
P.Visuals.SyncGeometry = SyncGeometry
P.Visuals.InstallHealthHook = InstallHealthHook
P.Visuals.DetachHealthHook = DetachHealthHook
P.Visuals.CancelHealth = CancelHealth
P.Visuals.ClearHealthQueue = ClearHealthQueue
P.Visuals.HealthEventReport = HealthEventReport
P.Visuals.SwarmTick = SwarmTick
