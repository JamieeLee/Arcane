-- Single class-art HUD: original paintings, normalized visible rings, bronze metal.
local C = Arcane
local THEMES = C.BarStyleData
local EMBLEM_U = 76 / 110 * 0.85
local RING_L, RING_R, RING_D = 36, -24, 140
local EDGE_L, EDGE_R = 44, 24
local RAIL_H, BASE_RAIL_H = 16 * 76 / 110, C.PANEL_RAIL
local state = { palette = {}, palettePalStamp = -1 }
local M = {}
C.BarStyles = M

local function DB()
	if not state.db then state.db = C.DB("bar") end
	return state.db
end

local function ClassKey(value)
	if type(value) ~= "string" then return nil end
	local _, _, key = string.find(string.lower(value), "(%a+)$")
	if key and THEMES[key] then return key end
	return nil
end

local function CurrentTheme()
	-- Prefer this character's actual class over the last class saved by another character.
	-- A live run's loadout remains authoritative when it has supplied one.
	local key = state.class
	if not key and type(UnitClass) == "function" then
		local _, class = UnitClass("player")
		key = ClassKey(class)
	end
	key = key or ClassKey(DB().heroClass) or "warrior"
	return THEMES[key], key
end

function M.BookClassSuffix()
	local theme = CurrentTheme()
	return theme.emblem
end

function M.Jewel()
	local theme = CurrentTheme()
	return theme.jewel or theme.gem
end

local function RefreshClass()
	if type(AZS_GetMeterContext) == "function" and type(AZS_GetMeterLoadout) == "function" then
		local context = C.Call(AZS_GetMeterContext)
		if type(context) == "table" and context.runId and context.runId ~= state.runId then
			local loadout = C.Call(AZS_GetMeterLoadout, { apiVersion = 1, runId = context.runId })
			local actors = type(loadout) == "table" and type(loadout.actors) == "table" and loadout.actors
			local me = actors and actors[context.localOwnerId or loadout.ownerId or ""]
			local key = type(me) == "table" and ClassKey(me.classKey)
			if key then
				state.runId, state.class = context.runId, key
				DB().heroClass = key
			end
		end
	end
	local _, key = CurrentTheme()
	if state.confirmed ~= key then
		state.confirmed = key
		C.palStamp = C.palStamp + 1
	end
end

function M.Palette()
	-- Class accents are layered over the shared bronze palette.
	local base = C.BasePal()
	local theme, key = CurrentTheme()
	if state.paletteBase ~= base or state.palettePalStamp ~= C.palStamp
			or state.paletteClass ~= key then
		for k, v in pairs(base) do state.palette[k] = v end
		state.palette.title = theme.title
		state.palette.rim = theme.rim
		state.palette.gem = theme.gem
		state.palette.glow = theme.glow
		state.palette.trough = theme.trough
		state.palette.mc = theme.mc
		state.palette.fillA = { theme.fill[1] * 0.55, theme.fill[2] * 0.55, theme.fill[3] * 0.55 }
		state.palette.fillM = theme.fill
		state.palette.fillB = theme.gem
		state.paletteBase = base
		state.palettePalStamp = C.palStamp
		state.paletteClass = key
	end
	return state.palette
end

local function PlaceEmblem(texture, frame, side, emblem)
	local left = side == "LEFT"
	local bounds = THEMES[string.lower(emblem)].emblemBounds[left and 1 or 2]
	local u = EMBLEM_U * RING_D / bounds[3]
	texture:SetTexture(C.ART .. "PanelEmblem" .. emblem .. (left and "L" or "R"))
	texture:SetWidth(512 * u)
	texture:SetHeight(256 * u)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", frame, side, (left and RING_L or RING_R) - bounds[1] * u, bounds[2] * u)
	C.Vis(texture, true)
end

local function ApplyArtwork(panel, theme, key)
	if panel.barStyleClass == key then return end
	panel.barStyleClass = key
	local frame = panel.frame
	if not panel.classEmblems then
		panel.classEmblems = { C.Tex(frame, "OVERLAY", C.ART .. "Glow"), C.Tex(frame, "OVERLAY", C.ART .. "Glow") }
	end
	PlaceEmblem(panel.classEmblems[1], frame, "LEFT", theme.emblem)
	PlaceEmblem(panel.classEmblems[2], frame, "RIGHT", theme.emblem)
	local y = (RAIL_H - BASE_RAIL_H) / 2
	panel.railT:SetTexture(C.ART .. "PanelRail" .. theme.emblem .. "T")
	panel.railB:SetTexture(C.ART .. "PanelRail" .. theme.emblem .. "B")
	panel.railT:SetHeight(RAIL_H)
	panel.railB:SetHeight(RAIL_H)
	panel.railT:ClearAllPoints()
	panel.railT:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE_L, y)
	panel.railT:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -EDGE_R, y)
	panel.railB:ClearAllPoints()
	panel.railB:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", EDGE_L, -y)
	panel.railB:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -EDGE_R, -y)
	panel.fill:ClearAllPoints()
	panel.fill:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE_L, -2)
	panel.fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -EDGE_R, 2)
end

function M.Theme(panel, pal)
	local theme, key = CurrentTheme()
	ApplyArtwork(panel, theme, key)
	local fill = theme.fill
	panel.fill:SetVertexColor(0.035 + fill[1] * 0.24, 0.045 + fill[2] * 0.24, 0.035 + fill[3] * 0.24, 0.97)
	panel.railT:SetVertexColor(1, 1, 1, 1)
	panel.railB:SetVertexColor(1, 1, 1, 1)
	local jewel = theme.jewel or theme.gem
	for i = 1, table.getn(panel.classGems) do
		panel.classGems[i]:SetVertexColor(jewel[1], jewel[2], jewel[3], 1)
	end
	for i = 1, 2 do panel.classEmblems[i]:SetVertexColor(1, 1, 1, 1) end
end

C.OnInit(function()
	local db = DB()
	db.style, db.medallionSide = nil, nil -- only retired layout settings
	RefreshClass()
	C.Poll.Add("class.theme", 1, RefreshClass, false)
end)
C.OnWorld(function()
	state.runId, state.class = nil, nil
	RefreshClass()
end)
