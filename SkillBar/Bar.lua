-- Arcane UI: the skill bar. Your six run abilities and your racial, each with a cooldown that
-- drains off its icon; the jewelry you picked from the cards (neck, two rings, two trinkets) in sockets
-- rimmed with their rarity; your run's experience; and docked beside them your kills, gold and
-- the next cache's price (Tally.lua), all on a gold-framed panel with an Arcane A medallion on each end. Hover anything for the game's own tooltip: an ability's, or what a piece of
-- jewelry gives you. While it's on, the game's bar and build rows are tucked away; turning it
-- off brings them back. Each ability wears its rank in a little gold-rimmed box on its bottom
-- right corner, which flashes when a card ranks it up.

local C = Arcane
local Styles = C.BarStyles
local DEFAULTS = { enabled = true, scale = 1 }
local SLOT, GAP, RACIAL, JEWEL, SEP = 36, 4, 40, 32, 12
local INSET, FOOT = 14, 10 -- room for the panel's rail: at the sides, under the slots
local ROW_Y = FOOT + RACIAL * 0.5 -- the slots' middle, from the bottom
local DOCK_GAP = 14 -- between the jewelry and the kills, gold and cache docked in the panel
local ABILITY_SLOTS = { 1, 2, 3, 4, 5, 6 }
local RACIAL_SLOT = 12
local JEWEL_SLOTS = {
	{ name = "NeckSlot", id = 2 }, { name = "Finger0Slot", id = 11 }, { name = "Finger1Slot", id = 12 },
	{ name = "Trinket0Slot", id = 13 }, { name = "Trinket1Slot", id = 14 },
}
local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 0.92, 0.92, 0.92 }, [2] = { 0.12, 1.00, 0.00 },
	[3] = { 0.00, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1.00, 0.50, 0.00 },
}

local db
local root, slots, jewels, xp = nil, {}, {}, nil
local S = { xpDirty = true, abilitiesDirty = true, actionDirty = {}, jewelryDirty = true, spellsDirty = true, spellKeys = {}, dataClock = 0, takeClock = 0, width = 0, lvl = nil, wrap = false, flashLevel = 0 }

local Call = C.Call -- no stray nil arguments (see Core)
local RANK_EVERY, RANK_SOONEST = 1, 0.25 -- the ranks are read a second apart, and soon after a spell changes
local RANK_FLASH = 0.9

------------------------------------------------------------------------ a slot
local function ShowTip(s)
	if not GameTooltip or C.unlocked then return end
	GameTooltip:SetOwner(s.button, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("BOTTOM", s.button, "TOP", 0, 10)
	local shown = false
	if s.kind == "jewel" then
		if s.has and type(GameTooltip.SetInventoryItem) == "function" then
			shown = pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", s.inv)
		end
		if not s.has then
			GameTooltip:AddLine(C.L(s.label), 0.98, 0.85, 0.52)
			GameTooltip:AddLine(C.L("Empty: pick one from the cards."), 0.8, 0.8, 0.8)
			shown = true
		end
	elseif s.has and type(GameTooltip.SetAction) == "function" then
		shown = pcall(GameTooltip.SetAction, GameTooltip, s.action)
	elseif not s.has then
		GameTooltip:AddLine(C.L(s.kind == "racial" and "Racial ability" or "Empty ability slot"), 0.98, 0.85, 0.52)
		GameTooltip:AddLine(C.L("A new ability from the cards goes here."), 0.8, 0.8, 0.8)
		shown = true
	end
	if shown then if s.has then GameTooltip:Show() else C.ShowTip() end end -- the game's own lines in its own face
end

local function NewSlot(kind, size, label)
	local s = { kind = kind, size = size, label = label, hot = 0, flash = 0, wasCooling = false, cdStart = 0, cdDur = 0 }
	local b = CreateFrame("Button", nil, root)
	s.button = b
	b:SetWidth(size)
	b:SetHeight(size)
	b:EnableMouse(true)
	local inset = kind == "jewel" and size * 0.16 or 3
	s.inner = size - inset * 2
	s.bg = C.Tex(b, "BACKGROUND", C.FLAT)
	s.bg:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
	s.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
	s.bg:SetVertexColor(0.03, 0.03, 0.04, 0.92)
	s.icon = b:CreateTexture(nil, "BORDER")
	s.icon:SetPoint("TOPLEFT", b, "TOPLEFT", inset, -inset)
	s.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
	s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	-- the cooldown: a dark veil that drains up off the icon, with a lit edge
	s.shade = C.Tex(b, "ARTWORK", C.FLAT)
	s.shade:SetPoint("TOP", b, "TOP", 0, -inset)
	s.shade:SetWidth(s.inner)
	s.shade:SetVertexColor(0, 0, 0, 0.66)
	s.edge = C.Tex(b, "ARTWORK", C.FLAT, "ADD")
	s.edge:SetWidth(s.inner)
	s.edge:SetHeight(1.5)
	s.bezel = C.Tex(b, "OVERLAY", C.ART .. (kind == "jewel" and "Jewel" or "Slot"))
	s.bezel:SetAllPoints(b)
	s.text = C.Text(b, C.FONT, kind == "jewel" and 11 or 14, "OUTLINE", "CENTER", size + 20)
	s.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	s.top = CreateFrame("Frame", nil, b)
	s.top:SetAllPoints(b)
	s.glow = C.Tex(s.top, "OVERLAY", C.ART .. "Glow", "ADD")
	s.glow:SetPoint("CENTER", b, "CENTER", 0, 0)
	C.Vis(s.glow, false)
	C.Vis(s.shade, false)
	C.Vis(s.edge, false)
	if kind == "spell" then
		-- the rank: a small dark box rimmed in gold, over the slot's bottom right corner
		local r = CreateFrame("Frame", nil, s.top)
		r:SetWidth(14)
		r:SetHeight(13)
		r:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
		r:EnableMouse(false)
		r.rim = C.Tex(r, "BACKGROUND", C.FLAT)
		r.rim:SetAllPoints(r)
		r.back = C.Tex(r, "BORDER", C.FLAT)
		r.back:SetPoint("TOPLEFT", r, "TOPLEFT", 1, -1)
		r.back:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -1, 1)
		r.text = C.Text(r, C.FONT, 10, "OUTLINE", "CENTER", 24)
		r.text:SetPoint("CENTER", r, "CENTER", 1, 0)
		C.Vis(r, false)
		s.rank = r
		-- Active ground effects and totem counts appear in the slot's upper-left corner.
		s.active = C.Text(s.top, C.FONT, 12, "OUTLINE", "LEFT", 30)
		s.active:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -2)
		s.active:SetTextColor(1, 0.86, 0.45)
		s.casts = {}
	end
	b:SetScript("OnEnter", function()
		s.hovering = true
		ShowTip(s)
	end)
	b:SetScript("OnLeave", function()
		s.hovering = false
		if GameTooltip then GameTooltip:Hide() end
	end)
	return s
end

------------------------------------------------------------------------ layout
local function Layout()
	local x = 0
	for i = 1, table.getn(ABILITY_SLOTS) do
		slots[i].x = x + SLOT * 0.5
		x = x + SLOT + GAP
	end
	x = x - GAP + SEP
	slots[7].x = x + RACIAL * 0.5
	x = x + RACIAL + SEP
	for i = 1, table.getn(jewels) do
		local j = jewels[i]
		if j.visible then
			j.x = x + JEWEL * 0.5
			x = x + JEWEL + GAP
		end
	end
	x = x - GAP
	S.width = x
	root:SetWidth(x + INSET * 2)
	local left = INSET
	for i = 1, 7 do
		local s = slots[i]
		C.Place(s.button, "CENTER", root, "BOTTOMLEFT", left + s.x, ROW_Y)
	end
	for i = 1, table.getn(jewels) do
		local j = jewels[i]
		if j.visible then C.Place(j.button, "CENTER", root, "BOTTOMLEFT", left + j.x, ROW_Y) end
		C.Vis(j.button, j.visible)
	end
	C.BarLayout(xp, x - 20, 8)
	xp.frame:ClearAllPoints()
	xp.frame:SetPoint("BOTTOM", root, "BOTTOMLEFT", left + x * 0.5, FOOT + RACIAL + 13)
	xp.text:SetWidth(xp.w)
	-- thin metal bars between the spells, the racial and the jewelry
	local a = left + slots[6].x + SLOT * 0.5 + SEP * 0.5
	local b = left + slots[7].x + RACIAL * 0.5 + SEP * 0.5
	C.Place(root.dividers[1], "CENTER", root, "BOTTOMLEFT", a, ROW_Y)
	C.Place(root.dividers[2], "CENTER", root, "BOTTOMLEFT", b, ROW_Y)
	-- where the kills, gold and cache dock (from the bar's right edge, at its middle), a bar before them
	C.barDockX = DOCK_GAP - INSET
	C.Place(root.dividers[3], "CENTER", root, "RIGHT", DOCK_GAP * 0.5 - INSET, 0)
end

-- the panel spans the bar and, docked in it, the kills, gold and cache. Their room is kept whether
-- they show or not, wide enough for long numbers, so the bar keeps one size as a run starts and goes
-- on (it only grows past that for numbers longer still)
local DOCK_ROOM = 86
local function StepDock(dt)
	local d = C.tallyDock
	local target = 0
	if d and d.on then target = math.max(DOCK_ROOM, d.w or 0) + DOCK_GAP end
	local w = C.Toward(S.dock or 0, target, 10, dt)
	if math.abs(w - target) < 0.3 then w = target end
	if w ~= S.dock then
		S.dock = w
		local room = C.PANEL_ROOM or 0 -- each end's room for its medallion (Core)
		root.panel:ClearAllPoints()
		root.panel:SetPoint("TOPLEFT", root, "TOPLEFT", -room, 0)
		root.panel:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", w + room, 0)
	end
	C.Vis(root.dividers[3], w > 20 and d and d.shown > 0.01)
end

------------------------------------------------------------------------ reading
local LASTS = {
	spell_frost_icestorm = 8, spell_fire_soulburn = 8, spell_shadow_rainoffire = 8,
	spell_holy_innerfire = 8, spell_nature_cyclone = 10, spell_fire_incinerate = 15,
	ability_marksmanship = 6, spell_frost_freezingbreath = 30, spell_fire_flameshock = 15,
}

-- Native action-slot events identify the changed slot. Spell publications
-- also identify learned/ranked abilities, but cooldown-only changes do not
-- invalidate their icons or inventory identities.
local function WatchSpellIdentity()
	local spells, revision = AZS_SPELLS, AZS_SPELLS_UPDATED
	if not S.spellsDirty and S.spellTable == spells and S.spellRevision == revision then return end
	S.spellsDirty, S.spellTable, S.spellRevision = false, spells, revision
	local n = type(spells) == "table" and table.getn(spells) or 0
	if S.spellCount ~= n then S.abilitiesDirty = true end
	for i = 1, n do
		local a = spells[i]
		local key = tostring(a.key) .. ":" .. tostring(a.spell) .. ":" .. tostring(a.rank)
		if S.spellKeys[i] ~= key then S.spellKeys[i], S.abilitiesDirty = key, true end
	end
	for i = n + 1, S.spellCount or 0 do S.spellKeys[i] = nil end
	S.spellCount = n
end

local function ReadAbilities(cds, frozen)
	local all = S.abilitiesDirty
	for i = 1, 7 do
		local s = slots[i]
		local identity = all or S.actionDirty[s.action]
		if identity then
			local tex = Call(GetActionTexture, s.action)
			local action = Call(HasAction, s.action)
			local has = (action == true or action == 1) and type(tex) == "string" and tex ~= ""
			if s.has ~= has or s.tex ~= tex then
				s.has, s.tex = has, tex
				s.cdStart, s.cdDur, s.castAt = 0, 0, nil
				if s.casts then for j = table.getn(s.casts), 1, -1 do table.remove(s.casts, j) end end
				if has then
					s.icon:SetTexture(tex)
					s.iconA, s.iconMax = 0, 1
					C.Alpha(s.icon, 0)
				end
				C.Vis(s.icon, has)
				if s.hovering then ShowTip(s) end
			end
		end
		-- Native start/duration is needed for cast counters and precise sweep
		-- interpolation; the published spell list has only remaining time.
		if cds or (identity and not frozen) then
			local start, duration, enable
			if s.has then start, duration, enable = Call(GetActionCooldown, s.action) end
			if start and duration and duration > 0 and enable ~= 0 then
				if s.casts and start > (s.castAt or 0) + 0.05 then
					s.castAt = start
					table.insert(s.casts, start)
				end
				s.cdStart, s.cdDur = start, duration
			else
				s.cdStart, s.cdDur = 0, 0
			end
		end
	end
	S.abilitiesDirty = false
	for action in pairs(S.actionDirty) do S.actionDirty[action] = nil end
end

local IconKey -- forward declaration: counters run before the loadout helpers

local function TotemCounts()
	local list
	local published = type(AZS_TOTEMS) == "table"
	if published then
		if not S.totemsDirty and S.totemTable == AZS_TOTEMS and S.totemStamp == AZS_TOTEMS_UPDATED then
			return S.totemCounts
		end
		list = AZS_TOTEMS
	else
		list = Call(AZS_GetTotems)
	end
	S.totemsDirty, S.totemTable, S.totemStamp = false, AZS_TOTEMS, AZS_TOTEMS_UPDATED
	if type(list) ~= "table" then S.totemCounts = nil; return nil end
	local out = {}
	for i = 1, table.getn(list) do
		local t = list[i]
		local key = type(t) == "table" and IconKey(t.icon)
		if key then out[key] = (out[key] or 0) + (tonumber(t.count) or 0) end
	end
	S.totemCounts = out
	return out
end

local function StepCounts(now, totems)
	for i = 1, 6 do
		local s = slots[i]
		local key = s.has and IconKey(s.tex)
		local n = 0
		local lasts = key and LASTS[key]
		if totems and key and totems[key] then
			n = totems[key]
		elseif lasts then
			for k = table.getn(s.casts), 1, -1 do
				if now - s.casts[k] >= lasts then table.remove(s.casts, k) end
			end
			n = table.getn(s.casts)
		end
		if not lasts then
			for k = table.getn(s.casts), 1, -1 do table.remove(s.casts, k) end
		end
		if s.activeCount ~= n then
			s.activeCount = n
			C.SetText(s.active, (n > 0) and tostring(n) or "")
		end
	end
end

local function ReadJewelry(cds, frozen)
	local changed = false
	for i = 1, table.getn(jewels) do
		local j = jewels[i]
		if S.jewelryDirty then
			local tex = Call(GetInventoryItemTexture, "player", j.inv)
			local has = (type(tex) == "string" and tex ~= "") and true or false
			local q = has and Call(GetInventoryItemQuality, "player", j.inv) or nil
			if j.has ~= has or j.tex ~= tex or j.q ~= q then
				j.has, j.tex, j.q = has, tex, q
				if has then
					j.icon:SetTexture(tex)
					j.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
					j.iconA, j.iconMax = 0, 1
					C.Alpha(j.icon, 0)
					if j.seenOnce then j.flashAge = 0 end -- a new pick from the cards
				elseif j.empty then
					j.icon:SetTexture(j.empty)
					j.icon:SetTexCoord(0, 1, 0, 1)
					j.iconA, j.iconMax = 0, 0.35
					C.Alpha(j.icon, 0)
				end
				j.seenOnce = true
				C.Vis(j.icon, has or j.empty ~= nil)
				j.palStamp = nil -- recolor the rim
				if j.hovering then ShowTip(j) end
			end
			local visible = has or not j.optional
			if j.visible ~= visible then
				j.visible = visible
				changed = true
			end
		end
		if cds or (S.jewelryDirty and not frozen) then
			local start, duration, enable = nil, nil, nil
			if j.has then start, duration, enable = Call(GetInventoryItemCooldown, "player", j.inv) end
			if start and duration and duration > 0 and enable ~= 0 then
				j.cdStart, j.cdDur = start, duration
			else
				j.cdStart, j.cdDur = 0, 0
			end
		end
	end
	S.jewelryDirty = false
	if changed then Layout() end
end

------------------------------------------------------------------------ the abilities' ranks
-- The game's loadout lists your abilities with their ranks and their icons: each slot finds its
-- own by the icon it shows (or, if the game gives no icons, by its slot number).
IconKey = function(path)
	if type(path) ~= "string" or path == "" then return nil end
	local p = string.lower(string.gsub(path, "/", "\\"))
	p = string.gsub(p, "%.blp$", "")
	local _, _, base = string.find(p, "([^\\]+)$")
	return base
end

-- the higher of a kept rank and a new one
local function Higher(list, key, rank)
	if not list[key] or rank > list[key] then list[key] = rank end
end

-- The ranks by icon, by slot and by both; false out of a run, nil while the game can't say yet.
-- The loadout can list more than one ability with a slot's icon (the same skill twice, or an
-- older entry of it): the one in that very slot wins, else the highest rank, never just whichever
-- came last (it kept a skill's box at 2 while the skill itself was higher).
local function ReadRanks()
	if type(AZS_GetMeterLoadout) ~= "function" or type(AZS_GetMeterContext) ~= "function" then return false end
	local context = Call(AZS_GetMeterContext)
	if type(context) ~= "table" or not context.runId then return false end
	local l = Call(AZS_GetMeterLoadout, { apiVersion = 1, runId = context.runId })
	if type(l) ~= "table" or type(l.abilities) ~= "table" then return nil end
	local byIcon, bySlot, bySlotIcon, icons = {}, {}, {}, false
	local sources = type(l.sources) == "table" and l.sources or {}
	for i = 1, table.getn(l.abilities) do
		local a = l.abilities[i]
		local rank = type(a) == "table" and tonumber(a.rank)
		if rank and a.learned ~= false and not a.passive then
			local src = a.sourceKey and sources[a.sourceKey]
			local icon = type(src) == "table" and type(src.icon) == "table" and src.icon.status == "ready" and IconKey(src.icon.path)
			local slot = tonumber(a.slotId)
			if icon then
				Higher(byIcon, icon, rank)
				if slot then Higher(bySlotIcon, slot .. "|" .. icon, rank) end
				icons = true
			end
			if slot then Higher(bySlot, slot, rank) end
		end
	end
	return byIcon, bySlot, icons, bySlotIcon
end

local function SetRank(s, rank)
	local r = s.rank
	if rank and s.rankN and rank > s.rankN and s.rankTex == s.tex then
		r.flashDue = true -- ranked up by a card: it flashes once the bar is back from the cards
	end
	s.rankN, s.rankTex = rank, s.tex
	if rank then
		local text = tostring(rank)
		C.SetText(r.text, text)
		C.Width(r, 8 + 6 * string.len(text))
	end
	C.Vis(r, rank ~= nil)
end

local function UpdateRanks()
	local byIcon, bySlot, icons, bySlotIcon = ReadRanks()
	if byIcon == nil then return end
	for i = 1, table.getn(ABILITY_SLOTS) do
		local s = slots[i]
		local rank = nil
		if byIcon and s.has then
			if icons then
				local icon = IconKey(s.tex) or ""
				rank = bySlotIcon[s.action .. "|" .. icon] or bySlot[s.action] or byIcon[icon]
			else
				rank = bySlot[s.action]
			end
		end
		SetRank(s, rank)
	end
end

-- the box: dark glass in a gold rim; ranked up, it burns bright gold and cools back
local function StepRank(s, now, pal, shown)
	local r = s.rank
	if not r or not s.rankN then return end
	if r.flashDue and shown then
		r.flashDue = nil
		r.flashAt = now
		s.flashAge = 0
	end
	local f = 0
	if r.flashAt then
		local age = now - r.flashAt
		f = C.Smooth(age / 0.06) * (1 - C.Smooth((age - 0.15) / (RANK_FLASH - 0.15)))
		if age > RANK_FLASH then r.flashAt = nil end
	end
	local g = pal.glow
	C.Color(r.rim, 0.91 + 0.09 * f, 0.70 + 0.22 * f, 0.30 + 0.34 * f, 1)
	C.Color(r.back, 0.05 + (g[1] * 0.7 - 0.05) * f, 0.04 + (g[2] * 0.55 - 0.04) * f, 0.03 + (g[3] * 0.2 - 0.03) * f, 0.92)
	C.TextColor(r.text, 1, 0.88 + 0.12 * f, 0.55 + 0.45 * f)
end

-- /Arcane probe: the game's spells, the loadout's abilities, and the rank each slot found
function C.ProbeRanks()
	local rows = {}
	for i = 1, table.getn(type(AZS_SPELLS) == "table" and AZS_SPELLS or {}) do
		local r = AZS_SPELLS[i]
		table.insert(rows, tostring(r.key) .. ":" .. tostring(r.spell) .. " r" .. tostring(r.rank))
	end
	C.Print("AZS_SPELLS: " .. (table.getn(rows) > 0 and table.concat(rows, ", ") or "-"))
	local context = Call(AZS_GetMeterContext)
	local l, err
	if type(context) == "table" and context.runId and type(AZS_GetMeterLoadout) == "function" then
		local ok
		ok, l, err = pcall(AZS_GetMeterLoadout, { apiVersion = 1, runId = context.runId })
	end
	if type(l) == "table" and type(l.abilities) == "table" then
		rows = {}
		for i = 1, table.getn(l.abilities) do
			local a = l.abilities[i]
			local src = type(l.sources) == "table" and l.sources[a.sourceKey or ""]
			local icon = type(src) == "table" and type(src.icon) == "table" and src.icon.path
			table.insert(rows, tostring(a.sourceKey) .. " r" .. tostring(a.rank) .. " slot" .. tostring(a.slotId)
				.. (a.passive and " passive" or "") .. " " .. tostring(IconKey(icon)))
		end
		C.Print("loadout: " .. (table.getn(rows) > 0 and table.concat(rows, ", ") or "-"))
	else
		C.Print("loadout: " .. (type(err) == "table" and tostring(err.code) or "-"))
	end
	rows = {}
	for i = 1, table.getn(ABILITY_SLOTS) do
		local s = slots[i]
		table.insert(rows, tostring(s.action) .. "=" .. tostring(IconKey(s.tex)) .. " r" .. tostring(s.rankN))
	end
	C.Print("bar: " .. table.concat(rows, ", "))
end

------------------------------------------------------------------------ drawing
local function StepSlot(s, now, dt, pal)
	-- cooldown: the veil drains upward; a lit edge rides on it; the seconds count down
	local left = s.cdStart + s.cdDur - now
	local cooling = s.cdDur > 0 and left > 0
	if cooling then
		local frac = C.Clamp(left / s.cdDur, 0, 1)
		local h = s.inner * frac
		if h < 0.5 then
			C.Vis(s.shade, false)
			C.Vis(s.edge, false)
		else
			if s.shadeHeight ~= h then s.shade:SetHeight(h); s.shadeHeight = h end
			C.Vis(s.shade, true)
			C.Place(s.edge, "CENTER", s.button, "TOP", 0, -(s.size - s.inner) * 0.5 - h)
			local g = pal.glow
			C.Color(s.edge, g[1], g[2], g[3], 0.45)
			C.Vis(s.edge, true)
		end
		-- every cooldown counts: whole seconds, then tenths for the last three (so the fast
		-- skills show theirs too)
		if s.cdDur >= 0.5 then
			if left > 3 then
				local value = math.ceil(left - 0.01)
				if s.textStep ~= value or s.textTenths then
					s.textStep, s.textTenths = value, false
					C.SetText(s.text, tostring(value))
					C.TextColor(s.text, 1, 1, 1)
				end
			else
				local value = math.max(1, math.ceil(left * 10 - 0.01))
				if s.textStep ~= value or not s.textTenths then
					s.textStep, s.textTenths = value, true
					C.SetText(s.text, string.format("%.1f", value / 10))
					C.TextColor(s.text, 0.98, 0.85, 0.52)
				end
			end
			C.Vis(s.text, true)
		else
			C.Vis(s.text, false)
		end
	else
		C.Vis(s.shade, false)
		C.Vis(s.edge, false)
		C.Vis(s.text, false)
		if s.wasCooling and s.lastDur and s.lastDur > 1.6 then
			s.flashAge = 0 -- ready again: a quick bloom
		end
	end
	s.wasCooling = cooling
	if cooling then s.lastDur = s.cdDur end

	-- the bloom when it comes back (or a new item lands), and a gentle lift while hovered
	local bloom = 0
	if s.flashAge then
		s.flashAge = s.flashAge + dt
		local age = s.flashAge
		bloom = C.Smooth(age / 0.08) * (1 - C.Smooth((age - 0.08) / 0.4))
		if age > 0.5 then s.flashAge = nil end
	end
	s.hot = C.Toward(s.hot, s.hovering and 1 or 0, 12, dt)
	if s.hot < 0.002 then s.hot = 0 elseif s.hot > 0.998 then s.hot = 1 end
	-- a new icon fades in
	if s.iconA and s.iconA < 1 then
		s.iconA = C.Toward(s.iconA, 1, 9, dt)
		if s.iconA > 0.995 then s.iconA = 1 end
		C.Alpha(s.icon, s.iconA * (s.iconMax or 1))
	end
	local a = 0.75 * bloom + 0.3 * s.hot
	if a > 0.01 then
		local g = pal.glow
		local size = s.size * (1.5 + 0.5 * C.Clamp((s.flashAge or 0.5) / 0.5, 0, 1))
		C.Size(s.glow, size, size)
		C.Color(s.glow, g[1], g[2], g[3], a)
		C.Vis(s.glow, true)
	else
		C.Vis(s.glow, false)
	end
end

local function Theme(pal)
	local rim = pal.rim
	Styles.Theme(root.deco, pal)
	local mr, mg, mb = C.PanelMetal(pal)
	for i = 1, 3 do root.dividers[i]:SetVertexColor(mr, mg, mb) end
	for i = 1, 7 do slots[i].bezel:SetVertexColor(rim[1], rim[2], rim[3]) end
	C.BarColors(xp, pal.fillA, pal.fillM, pal.fillB)
	C.BarTheme(xp, C.BRONZE)
end

local function JewelRim(j)
	local c = j.has and QUALITY[j.q or 1] or nil
	if c then
		j.bezel:SetVertexColor(0.45 + c[1] * 0.55, 0.45 + c[2] * 0.55, 0.45 + c[3] * 0.55)
	else
		local rim = Styles.Palette().rim
		j.bezel:SetVertexColor(rim[1] * 0.7, rim[2] * 0.7, rim[3] * 0.7)
	end
end

-- XP a second: what the run gained over the last half minute of its clock (which stops for the
-- cards and pauses, so picking doesn't drag it down), a sample a second; nil until 5 s of it
local PACE_WINDOW = 30
local pace = { banked = 0, samples = {} }
local function Pace(cur, need, lvl)
	local t = Call(AZS_GetRunTime)
	local runId = type(AZS_ZONE) == "table" and AZS_ZONE.run or nil
	if not t then return nil end
	if runId ~= pace.run or (pace.lvl and lvl < pace.lvl) or (pace.t and t < pace.t - 1) then
		pace.run, pace.banked, pace.samples, pace.lvl, pace.need = runId, 0, {}, nil, nil -- a new run
	end
	-- a level up banks the level just filled
	if pace.lvl and lvl > pace.lvl and pace.need then pace.banked = pace.banked + pace.need * (lvl - pace.lvl) end
	pace.lvl, pace.need, pace.t = lvl, need, t
	local total = pace.banked + cur
	local s = pace.samples
	local n = table.getn(s)
	if n == 0 or t - s[n].t >= 1 then
		table.insert(s, { t = t, xp = total })
		while t - s[1].t > PACE_WINDOW + 0.5 do table.remove(s, 1) end
	end
	local span = t - s[1].t
	if span < 5 then return nil end
	return math.max(0, (total - s[1].xp) / span)
end

local function Rate(r)
	if r >= 1000 then return string.format("%.1fk", r / 1000) end
	if r >= 10 then return tostring(math.floor(r + 0.5)) end
	return string.format("%.1f", r)
end

local EMPTY_RUN = {}
local function StepXP(dt, now, phase)
	local run = type(AZS_RUN) == "table" and AZS_RUN or EMPTY_RUN
	local inRun = phase and phase ~= "ready"
	local cur, need, lvl
	local zoneStamp = AZS_ZONE_UPDATED
	if S.xpZone ~= zoneStamp or (not inRun and S.xpInRun) then
		S.lastXP, S.lastNeed, S.lastLvl, S.xpDirty = nil, nil, nil, true
		S.wrap = false
	end
	S.xpZone, S.xpInRun = zoneStamp, inRun
	if inRun and tonumber(run.xpn) and run.xpn > 0 then
		cur, need, lvl = tonumber(run.xp) or 0, run.xpn, tonumber(run.lvl) or 1
		S.lastXP, S.lastNeed, S.lastLvl = cur, need, lvl
	elseif inRun and S.lastNeed then
		cur, need, lvl = S.lastXP, S.lastNeed, S.lastLvl -- a moment without the run's numbers: hold
	else
		if S.xpDirty or not S.nativeXP then
			S.nativeXP, S.nativeNeed, S.nativeLvl = Call(UnitXP, "player") or 0, Call(UnitXPMax, "player") or 0, Call(UnitLevel, "player") or 1
			S.xpDirty = false
		end
		cur, need, lvl = S.nativeXP, S.nativeNeed, S.nativeLvl
	end
	if need <= 0 then
		C.Vis(xp.frame, false)
		return
	end
	C.Vis(xp.frame, true)
	local frac = C.Clamp(cur / need, 0, 1)
	-- a level up runs the bar to the end, flashes, and starts the next level from empty
	if S.lvl and lvl > S.lvl then
		S.wrap = true
		S.flashLevel = 1
	elseif S.lvl and lvl < S.lvl then
		xp.snap = true -- a new run
	end
	S.lvl = lvl
	if S.wrap then
		C.BarStep(xp, 1, dt, now)
		if xp.value > 0.995 then
			-- the full bar stays as a pale echo that drains into the new level's start
			S.wrap = false
			xp.value, xp.vel, xp.echo, xp.echoHold = 0, 0, 1, 0.3
		end
	else
		C.BarStep(xp, frac, dt, now)
	end
	S.flashLevel = math.max(0, S.flashLevel - dt * 1.4)
	-- the level and its XP, then the pace: XP a second
	-- Sample the pace clock only on an XP change or every tenth second.
	-- Level banking still sees every observed level change; XP fill and flash
	-- are advanced every frame, independent of this text cache.
	local active = inRun and run.xpn and true or false
	local runId = type(AZS_ZONE) == "table" and AZS_ZONE.run or nil
	if not S.paceAt or S.paceAt <= now or active ~= S.paceActive
			or cur ~= S.paceCur or need ~= S.paceNeed or lvl ~= S.paceLvl or runId ~= S.paceRun then
		S.paceAt = now + 0.1
		S.paceActive, S.paceCur, S.paceNeed, S.paceLvl, S.paceRun = active, cur, need, lvl, runId
		local rate = active and Pace(cur, need, lvl) or nil
		S.rateText = rate and Rate(rate) or nil
	end
	local tc, tn = math.floor(cur + 0.5), math.floor(need + 0.5)
	if S.textLvl ~= lvl or S.textCur ~= tc or S.textNeed ~= tn
			or S.textRate ~= S.rateText or S.textLang ~= C.langStamp then
		S.textLvl, S.textCur, S.textNeed, S.textRate, S.textLang = lvl, tc, tn, S.rateText, C.langStamp
		local text = C.F("Level {1}", lvl) .. "  -  " .. tc .. " / " .. tn
		if S.rateText then text = text .. "  -  " .. C.F("{1} xp/s", S.rateText) end
		C.SetText(xp.text, text)
	end
	local f = C.Smooth(S.flashLevel) -- cream on the gold bar, white as it levels
	C.TextColor(xp.text, 1, 0.95 + 0.05 * f, 0.84 + 0.16 * f)
end

local stamp = -1
-- While the cards are up (or the game is paused) the run stands still, and so do the cooldowns:
-- they hold where they were (the game's own numbers jump about then) and go on from there after.
local FROZEN = { choosing = true, paused = true }

local function Thaw(list, held)
	for i = 1, table.getn(list) do
		local s = list[i]
		if s.cdStart and s.cdStart > 0 then s.cdStart = s.cdStart + held end
	end
end

local function Step(dt)
	local real = GetTime()
	-- away while the cards are up: the panel would lie over their buttons
	local k = 1 - C.cardsFade
	if k ~= S.cardsK then
		S.cardsK = k
		root:SetAlpha(k)
		if k < 0.01 then root:Hide() else root:Show() end
	end
	local phase = C.RunPhase()
	local frozen = phase and FROZEN[phase] and true or false
	if frozen then
		if not S.freezeAt then S.freezeAt = real end
	elseif S.freezeAt then
		local held = real - S.freezeAt
		Thaw(slots, held)
		Thaw(jewels, held)
		S.freezeAt = nil
	end
	local now = S.freezeAt or real
	if S.identityPhase ~= phase or S.identityZone ~= AZS_ZONE_UPDATED then
		S.identityPhase, S.identityZone = phase, AZS_ZONE_UPDATED
		S.abilitiesDirty, S.jewelryDirty = true, true
	end
	WatchSpellIdentity()
	S.dataClock = S.dataClock - dt
	local due = S.dataClock <= 0
	if due then S.dataClock = 0.1 end
	if due or S.abilitiesDirty or next(S.actionDirty) then ReadAbilities(due and not frozen, frozen) end
	S.jewelClock = (S.jewelClock or 0) - dt
	local jewelDue = S.jewelClock <= 0
	if jewelDue then S.jewelClock = 0.5 end
	if jewelDue or S.jewelryDirty then ReadJewelry(jewelDue and not frozen, frozen) end
	local pal = Styles.Palette()
	if stamp ~= C.palStamp then
		stamp = C.palStamp
		Theme(pal)
		for i = 1, table.getn(jewels) do jewels[i].palStamp = nil end
	end
	-- the ranks: a second apart, and soon after the game's spells change (a card ranked one up)
	S.rankClock = (S.rankClock or 0) - dt
	if S.rankClock <= 0 or (AZS_SPELLS_UPDATED ~= S.spellsSeen and S.rankClock <= RANK_EVERY - RANK_SOONEST) then
		S.rankClock = RANK_EVERY
		S.spellsSeen = AZS_SPELLS_UPDATED
		UpdateRanks()
	end
	S.countClock = (S.countClock or 0) - dt
	if S.countClock <= 0 or S.totemsDirty or S.totemTable ~= AZS_TOTEMS or S.totemStamp ~= AZS_TOTEMS_UPDATED then
		S.countClock = 0.2
		StepCounts(now, TotemCounts())
	end
	for i = 1, 7 do
		StepSlot(slots[i], now, dt, pal)
		StepRank(slots[i], real, pal, k > 0.6)
	end
	for i = 1, table.getn(jewels) do
		local j = jewels[i]
		if j.visible then
			if j.palStamp ~= C.palStamp then
				j.palStamp = C.palStamp
				JewelRim(j)
			end
			StepSlot(j, now, dt, pal)
		end
	end
	StepXP(dt, now, phase)
	StepDock(dt)

	S.takeClock = S.takeClock - dt
	if S.takeClock <= 0 then
		S.takeClock = 2
		C.TakeHud("build")
		C.HideStock("MainMenuBar")
	end
end

------------------------------------------------------------------------ setup
local function Levels()
	local base = root:GetFrameLevel()
	for i = 1, 7 do
		slots[i].button:SetFrameLevel(base + 2)
		slots[i].top:SetFrameLevel(base + 3)
		if slots[i].rank then slots[i].rank:SetFrameLevel(base + 4) end
	end
	for i = 1, table.getn(jewels) do
		jewels[i].button:SetFrameLevel(base + 2)
		jewels[i].top:SetFrameLevel(base + 3)
	end
	C.BarLevels(xp, base + 1)
	-- the panel sits under the slots; the medallions are static artwork on its overlay
	root.panel:SetFrameLevel(base)
end

local function Apply()
	C.barOn = db.enabled and true or false -- on, even while it steps aside for the cards (Tally)
	if db.enabled then
		C.TakeHud("build")
		C.HideStock("MainMenuBar")
		root:Show()
		S.xpDirty, S.abilitiesDirty, S.jewelryDirty, S.spellsDirty, S.totemsDirty = true, true, true, true, true
		S.cardsK = nil -- the next step puts it where the cards want it (away, if they're up)
	else
		C.ReleaseHud("build")
		C.RestoreStock("MainMenuBar")
		root:Hide()
		if GameTooltip then GameTooltip:Hide() end
	end
end

C.OnInit(function()
	db = C.DB("bar", DEFAULTS)
	root = CreateFrame("Frame", "ArcaneBar", UIParent)
	root:SetFrameStrata("LOW")
	root:SetHeight(FOOT + RACIAL + 34)
	C.SetPartScale(root, db.scale)
	for i = 1, table.getn(ABILITY_SLOTS) do
		local s = NewSlot("spell", SLOT)
		s.action = ABILITY_SLOTS[i]
		slots[i] = s
	end
	slots[7] = NewSlot("racial", RACIAL)
	slots[7].action = RACIAL_SLOT
	for i = 1, table.getn(JEWEL_SLOTS) do
		local info = JEWEL_SLOTS[i]
		local id, empty = Call(GetInventorySlotInfo, info.name)
		local labels = { NeckSlot = "Neck", Finger0Slot = "Ring", Finger1Slot = "Ring", Trinket0Slot = "Trinket", Trinket1Slot = "Trinket" }
		local j = NewSlot("jewel", JEWEL, labels[info.name])
		j.inv = tonumber(id) or info.id
		j.empty = type(empty) == "string" and empty or nil
		j.optional = info.optional
		j.visible = not info.optional
		jewels[i] = j
	end
	-- the panel: brushed glass in the timer's gold, an Arcane medallion on each end (Core)
	root.panel = CreateFrame("Frame", nil, root)
	root.panel:SetPoint("TOPLEFT", root, "TOPLEFT", -(C.PANEL_ROOM or 0), 0)
	root.panel:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", C.PANEL_ROOM or 0, 0)
	root.deco = C.Panel(root.panel, true)
	root.deco.classGems = {}
	-- Center each ornament on the actual gold rail, not the frame edge. The rail's
	-- visual center is the correct alignment reference in Classic, Hybrid and Full Class.
	local rails = { root.deco.railT, root.deco.railB }
	-- The rail textures have transparent art padding: their rectangle centers do not
	-- exactly match the visible gold stripe. Nudge the ornaments outward onto that stripe.
	local railOffsets = { 2, -2 } -- WoW positive Y moves up: top up, bottom down.
	for i = 1, table.getn(rails) do
		local d = C.Tex(root.panel, "OVERLAY", C.ART .. "Diamond")
		d:SetWidth(20)
		d:SetHeight(20)
		d:SetPoint("CENTER", rails[i], "CENTER", 0, railOffsets[i])
		table.insert(root.deco.metal, d)
		table.insert(root.deco.classGems, d)
	end
	root.dividers = {}
	for i = 1, 3 do
		local d = C.Tex(root.panel, "ARTWORK", C.ART .. "PanelDivider")
		d:SetWidth(8)
		d:SetHeight(i == 3 and 62 or 44)
		root.dividers[i] = d
	end
	C.Vis(root.dividers[3], false)
	xp = C.NewBar(root, 400, 8, true, true)
	xp.text = C.Text(xp.top, C.FONT, 10, "OUTLINE", "CENTER", 400)
	-- Align both axes to the actual XP trough, not a padded rail or a baseline offset.
	xp.text:SetPoint("CENTER", xp.frame, "CENTER", 0, 0)
	Layout()
	Levels()
	Theme(Styles.Palette())
	C.Movable(root, "bar", "Skill bar", function(f)
		f:ClearAllPoints()
		f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 12)
	end)
	if type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
	local driver = CreateFrame("Frame", "ArcaneBarDriver")
	driver:RegisterEvent("PLAYER_XP_UPDATE")
	driver:RegisterEvent("UNIT_LEVEL")
	driver:RegisterEvent("PLAYER_ENTERING_WORLD")
	driver:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	driver:RegisterEvent("SPELLS_CHANGED")
	driver:RegisterEvent("UNIT_INVENTORY_CHANGED")
	driver:RegisterEvent("CHAT_MSG_ADDON")
	driver:SetScript("OnEvent", function()
		if event == "PLAYER_ENTERING_WORLD" then
			S.xpDirty, S.abilitiesDirty, S.jewelryDirty, S.spellsDirty, S.totemsDirty = true, true, true, true, true
		elseif event == "PLAYER_XP_UPDATE" or (event == "UNIT_LEVEL" and arg1 == "player") then
			S.xpDirty = true
		elseif event == "ACTIONBAR_SLOT_CHANGED" then
			local slot = tonumber(arg1)
			if not slot or slot == 0 then S.abilitiesDirty = true
			elseif (slot >= 1 and slot <= 6) or slot == RACIAL_SLOT then S.actionDirty[slot] = true end
		elseif event == "SPELLS_CHANGED" then
			S.abilitiesDirty = true
		elseif event == "UNIT_INVENTORY_CHANGED" and arg1 == "player" then
			S.jewelryDirty = true
		elseif event == "CHAT_MSG_ADDON" and arg1 == "AZSSPELLS" then
			S.spellsDirty = true
		elseif event == "CHAT_MSG_ADDON" and arg1 == "AZSTOTEMS" then
			S.totemsDirty = true
		elseif event == "CHAT_MSG_ADDON" and arg1 == "AZSZONE" then
			S.totemsDirty = true
			S.abilitiesDirty, S.jewelryDirty, S.spellsDirty = true, true, true
		end
	end)
	local broken = false
	driver:SetScript("OnUpdate", function()
		if broken or not db.enabled then return end
		local dt = arg1 or 0
		if dt > 0.1 then dt = 0.1 end
		local ok, err = pcall(Step, dt)
		if not ok then
			broken = true
			db.enabled = false
			Apply()
			db.enabled = true
			C.Print(C.L("the skill bar stopped after an error, so the game's own is back: ") .. tostring(err))
		end
	end)
	Apply()
end)

C.OnWorld(function()
	if not db then return end
	if db.enabled then
		C.TakeHud("build")
		C.HideStock("MainMenuBar")
	end
	if type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
	S.lvl, S.wrap, S.paceAt, S.xpDirty, S.totemsDirty = nil, false, nil, true, true
	S.abilitiesDirty, S.jewelryDirty, S.spellsDirty = true, true, true
	xp.snap = true
	Levels()
end)

C.OnLogout(function()
	if db then C.ReleaseHud("build") end
end)

C.RegisterPart({
	key = "bar", name = "Skill bar", hideScale = true,
	note = "Your abilities with their cooldowns, your neck, rings and trinkets (hover for what they give), and your XP. Replaces the game's bar.",
	get = function() return db and db.enabled end,
	set = function(on)
		if db then
			db.enabled = on and true or false
			Apply()
		end
	end,
	getScale = function() return db and db.scale or 1 end,
	setScale = function(v)
		if db then
			db.scale = v
			C.SetPartScale(root, v)
			for i = 1, table.getn(C.movers) do
				if C.movers[i].frame == root then C.ApplyPos(C.movers[i]) end
			end
		end
	end,
})
