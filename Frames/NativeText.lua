-- Arcane UI: theme positive floating status text while preserving the game's message behavior.
-- Zone and subzone announcements are intentionally left completely to Blizzard.
local C = Arcane

local AURA_TYPES = { "SPELL_CAST", "AURA_START", "AURA_END" }
local HEAL_TYPES = { "HEAL", "HEAL_CRIT", "PERIODIC_HEAL" }

local themedCombatFonts = false
local lastPalette = {}

-- Benilla's stock ZoneText.xml seats the territory FontString below the
-- zone FontString and the subzone below that. The strings can extend beyond
-- their parent frames, and the subzone can have a different anchor when shown
-- by itself. Read the actual region edges, in UIParent coordinates.
local function RelativeScale(region)
	-- FontStrings share their owner's effective scale; unlike Frames they do
	-- not expose GetEffectiveScale in the 1.12 region API.
	local owner = region
	if not owner.GetEffectiveScale then owner = region:GetParent() end
	return owner:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

local function Depth(region, edge)
	if not region or not region[edge] then return nil end
	local value = region[edge](region)
	if type(value) == "number" then
		return UIParent:GetHeight() - value * RelativeScale(region)
	end
end

local function LineHeight(region)
	if not region then return 0 end
	local _, size = region:GetFont()
	local top, bottom = Depth(region, "GetTop"), Depth(region, "GetBottom")
	local measured = top and bottom and math.max(0, bottom - top) or 0
	return math.max(measured, (tonumber(size) or 0) * RelativeScale(region))
end

local locationLines = { "ZoneTextString", "PVPInfoTextString", "SubZoneTextString", "PVPArenaTextString" }
local locationFrames = { "ZoneTextFrame", "SubZoneTextFrame" }
local GAP = 16

-- Reserve the full normal three-line splash even when it has not appeared
-- yet, or the subzone is currently positioned on its own. This avoids a
-- first-entry collision and keeps later announcements from jumping up or down
-- simply because the location text fades. A fourth arena line is included
-- when it actually contains text.
function C.ZoneAnnouncementDepth()
	local depth = UIParent:GetHeight() * .32
	local zone = getglobal(locationLines[1])
	local pvp = getglobal(locationLines[2])
	local sub = getglobal(locationLines[3])
	local arena = getglobal(locationLines[4])
	local zoneTop, zoneBottom = Depth(zone, "GetTop"), Depth(zone, "GetBottom")
	if zoneTop or zoneBottom then
		-- Empty FontStrings can resolve to a one-unit text box before first
		-- entry. Reserve the zone font's normal height as well.
		local lineBottom = math.max(zoneBottom or 0, zoneTop and zoneTop + LineHeight(zone) or 0)
		local full = lineBottom + LineHeight(pvp) + LineHeight(sub)
		if arena and arena:GetText() and arena:GetText() ~= "" then
			full = full + LineHeight(arena)
		end
		depth = math.max(depth, full)
	end
	for i = 1, table.getn(locationLines) do
		local line = getglobal(locationLines[i])
		if i ~= 4 or (line and line:GetText() and line:GetText() ~= "") then
			depth = math.max(depth, Depth(line, "GetBottom") or 0)
		end
	end
	-- Also account for the original frame bounds (including before font
	-- regions have resolved). No writes to any of the location widgets.
	for i = 1, table.getn(locationFrames) do
		depth = math.max(depth, Depth(getglobal(locationFrames[i]), "GetBottom") or 0)
	end
	return depth
end

-- The legacy cream warning feeds used to sit across the location splash.
-- Keep them native and seat each below the entire reserved location block.
local function PositionWarnings()
	local y = C.ZoneAnnouncementDepth() + GAP
	local warning = getglobal("RaidWarningFrame")
	if warning and type(warning.ClearAllPoints) == "function" then
		warning:ClearAllPoints()
		warning:SetPoint("TOP", UIParent, "TOP", 0, -y / RelativeScale(warning))
	end
	local emote = getglobal("RaidBossEmoteFrame")
	if emote and type(emote.ClearAllPoints) == "function" then
		emote:ClearAllPoints()
		if warning then
			emote:SetPoint("TOP", warning, "BOTTOM", 0, -12 / RelativeScale(emote))
		else
			emote:SetPoint("TOP", UIParent, "TOP", 0, -y / RelativeScale(emote))
		end
	end
	if C.RefreshDefaultRunBannerPosition then C.RefreshDefaultRunBannerPosition() end
end

-- RunBanners uses the same lane geometry, including both native warnings.
function C.NativeAnnouncementDepth()
	local depth = C.ZoneAnnouncementDepth()
	depth = math.max(depth, Depth(getglobal("RaidWarningFrame"), "GetBottom") or 0)
	depth = math.max(depth, Depth(getglobal("RaidBossEmoteFrame"), "GetBottom") or 0)
	return depth
end

local function SetFont(fs, face)
	if not fs or type(fs.GetFont) ~= "function" then return end
	local _, size = fs:GetFont()
	if type(size) ~= "number" or size <= 0 then size = 20 end
	if fs.cface ~= face or fs.csize ~= size or fs.cflags ~= "OUTLINE" then
		C.SetFace(fs, face, size, "OUTLINE")
	end
	if type(fs.SetShadowColor) == "function" then fs:SetShadowColor(0, 0, 0, 1) end
	if type(fs.SetShadowOffset) == "function" then fs:SetShadowOffset(1, -1) end
end

local function SetCombatColor(info, name, color)
	local entry = info[name]
	if type(entry) == "table" then
		entry.r, entry.g, entry.b = color[1], color[2], color[3]
	end
end

local function ApplyCombatText(pal)
	local info = COMBAT_TEXT_TYPE_INFO
	if type(info) ~= "table" then return false end

	-- Preserve the client's message types, show/filter flags, event handling and animation.
	-- Only retint the positive aura/cast and healing categories that Blizzard paints green.
	for i = 1, table.getn(AURA_TYPES) do
		SetCombatColor(info, AURA_TYPES[i], pal.title)
	end
	for i = 1, table.getn(HEAL_TYPES) do
		SetCombatColor(info, HEAL_TYPES[i], pal.mc)
	end

	if not themedCombatFonts then
		local found = 0
		for i = 1, 20 do
			local fs = getglobal("CombatText" .. i)
			if fs then
				SetFont(fs, C.FONT)
				found = found + 1
			end
		end
		themedCombatFonts = found == 20
	end
	return true
end

local function ApplyTheme()
	local pal = C.Pal()
	local changed = pal.title[1] ~= lastPalette.titleR
		or pal.title[2] ~= lastPalette.titleG
		or pal.title[3] ~= lastPalette.titleB
		or pal.mc[1] ~= lastPalette.mcR
		or pal.mc[2] ~= lastPalette.mcG
		or pal.mc[3] ~= lastPalette.mcB
	if not changed then return end

	lastPalette.titleR, lastPalette.titleG, lastPalette.titleB = pal.title[1], pal.title[2], pal.title[3]
	lastPalette.mcR, lastPalette.mcG, lastPalette.mcB = pal.mc[1], pal.mc[2], pal.mc[3]
	ApplyCombatText(pal)
end

C.OnInit(function()
	PositionWarnings()
	local watch = CreateFrame("Frame", "ArcaneNativeTextTheme")
	watch:RegisterEvent("ADDON_LOADED")
	watch:RegisterEvent("PLAYER_ENTERING_WORLD")
	watch:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	watch:RegisterEvent("ZONE_CHANGED")
	watch:RegisterEvent("ZONE_CHANGED_INDOORS")
	watch:RegisterEvent("DISPLAY_SIZE_CHANGED")
	watch:SetScript("OnEvent", function()
		if event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED"
			or event == "ZONE_CHANGED_INDOORS" or event == "DISPLAY_SIZE_CHANGED" then
			PositionWarnings()
			return
		end
		if event == "ADDON_LOADED" then
			ApplyCombatText(C.Pal())
		end
		ApplyTheme()
		if not themedCombatFonts then ApplyCombatText(C.Pal()) end
	end)
	-- Check native palette/font readiness on the common polling heartbeat.
	-- Event updates remain immediate; never hook the game's own text flow.
	C.Poll.Add("native_text.theme", 0.20, function()
		ApplyTheme()
		if not themedCombatFonts then ApplyCombatText(C.Pal()) end
	end, true)

	ApplyTheme()
	ApplyCombatText(C.Pal())
end)

-- The native frame roots can be reset on entering a world; re-anchor once
-- per transition or actual location/viewport change, never per frame.
C.OnWorld(PositionWarnings)
