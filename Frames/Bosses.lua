-- Arcane UI: boss and mini-boss (guardian) health bars.
-- They sit under the boss timer, so they never cover its next-boss line, and show the real
-- health numbers, with the debuffs on each (your DoTs and the rest) in a row of icons just under
-- its bar, each with the time it has left. While this part is on, the game's own boss bars (the
-- "bosses" HUD part) are hidden; they come back when it's turned off.

local C = Arcane
local DEFAULTS = { enabled = true, scale = 1, width = 380, guardians = true }
local MAX_ROWS = 6
local BAR_H = 12          -- the trough, as the timer's
local ROW_H = 38          -- name line + bar
local ROW_GAP = 6         -- solid sockets/rims and the next row must not touch
local TIMER_GAP = 20      -- timer-relative units, including its move-mode hint
local GUARD_PAIR_MIN = 340 -- below this width, use one readable guardian per line
local SLIDE_SPEED, FADE_IN = 20, 14 -- about a quarter-second to near-settled
local ENTRANCE_SLIDE = 8
local NAME_PAD, NAME_STEP, NAME_MIN = 2, 0.5, 1 -- fit measured text, including its outline
local DB_SIZE, DB_GAP, DB_MAX, DB_ROW = 18, 4, 10, 22 -- the debuff icons under a bar
-- Guardians keep the compact paired grid at readable widths. Their name sits ABOVE
-- the bar and health/percent sit ON the bar instead of fighting for the same line.
-- Narrow user widths switch to one guardian per line, never a squeezed pair.
local LOOKS = {
	boss = { w = 1, row = ROW_H, bar = BAR_H, font = 12, gem = 24, db = DB_SIZE, dbRow = DB_ROW, gap = ROW_GAP },
	guardian = { half = true, row = 36, bar = 12, font = 11, valueFont = 10, gem = 18, db = 13, dbRow = 16, gap = 4, side = 24, dbMax = 8 },
	guardianSingle = { w = 1, row = 36, bar = 12, font = 11, valueFont = 10, gem = 18, db = 13, dbRow = 16, gap = 4, dbMax = 10 },
}
local DISPEL = { Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0.2, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 } }

local db
local root, rows, byKey = nil, {}, {}
local S = { alpha = 0, dataDirty = true, events = {}, reads = 0, takeClock = 0, list = {}, n = 0, stamp = -1, shown = false, asleep = {} }

-- fills: every enemy bar is red. Bosses run crimson to scarlet, mini-bosses a deeper blood red
-- (their amber gem tells them apart), and an enraged boss burns hotter
local FILLS = {
	boss = { { 0.30, 0.02, 0.02 }, { 0.74, 0.06, 0.04 }, { 1.00, 0.32, 0.16 } },
	guardian = { { 0.24, 0.01, 0.03 }, { 0.62, 0.04, 0.07 }, { 0.96, 0.26, 0.22 } },
	enraged = { { 0.46, 0.04, 0.00 }, { 0.98, 0.16, 0.03 }, { 1.00, 0.56, 0.22 } },
}

local GEM_GUARD, GEM_BOSS = { 1.00, 0.70, 0.22 }, { 1.00, 0.24, 0.16 }

local function Mix(a, b, t, out)
	out[1] = a[1] + (b[1] - a[1]) * t
	out[2] = a[2] + (b[2] - a[2]) * t
	out[3] = a[3] + (b[3] - a[3]) * t
	return out
end

------------------------------------------------------------------------ a row
local function NewRow()
	local w = db.width
	local r = { key = nil, alpha = 0, rage = 0, hp = 1, hpm = 1, frac = 1, gone = false,
		colA = { 0, 0, 0 }, colM = { 0, 0, 0 }, colB = { 0, 0, 0 } }
	local f = CreateFrame("Frame", nil, root)
	r.frame = f
	f:SetWidth(w)
	f:SetHeight(ROW_H)
	r.bar = C.NewBar(f, w, BAR_H, true, true)
	r.bar.frame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(ROW_H - 6 - BAR_H))
	r.debuffs, r.dh = {}, 0
	r.name = C.Text(r.bar.top, C.FONT, 12, "OUTLINE", "LEFT", w - 130)
	r.name:SetPoint("BOTTOMLEFT", r.bar.frame, "TOPLEFT", 16, 4)
	r.value = C.Text(r.bar.top, C.FONT, 12, "OUTLINE", "RIGHT", 220)
	r.value:SetPoint("BOTTOMRIGHT", r.bar.frame, "TOPRIGHT", 0, 4)
	-- a gem on the bar's left end, in the timer's style
	r.mark = CreateFrame("Frame", nil, f)
	r.mark:SetWidth(24)
	r.mark:SetHeight(24)
	r.mark:SetPoint("CENTER", r.bar.frame, "LEFT", -2, 0)
	r.glow = C.Tex(r.mark, "BACKGROUND", C.ART .. "Glow", "ADD")
	r.glow:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
	r.socket = C.Tex(r.mark, "BORDER", C.ART .. "Socket")
	r.socket:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
	r.gem = C.Tex(r.mark, "ARTWORK", C.ART .. "Gem")
	r.gem:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
	r.shine = C.Tex(r.mark, "OVERLAY", C.ART .. "GemShine", "ADD")
	r.shine:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
	f:Hide()
	return r
end

local function RowLevels(r, base)
	r.frame:SetFrameLevel(base)
	C.BarLevels(r.bar, base + 1)
	r.mark:SetFrameLevel(base + 5)
	r.level = base
	for i = 1, table.getn(r.debuffs) do r.debuffs[i].frame:SetFrameLevel(base + 5) end
end

------------------------------------------------------------------------ debuffs under a bar
local function DebuffTip()
	local d = this.data
	if not (d and GameTooltip) then return end
	GameTooltip:SetOwner(this, "ANCHOR_BOTTOM")
	GameTooltip:SetText(d.name or C.L("Debuff"), 0.98, 0.85, 0.52)
	if (tonumber(d.stacks) or 1) > 1 then GameTooltip:AddLine(C.F("{1} stacks", d.stacks), 1, 1, 1) end
	if d.permanent then
		GameTooltip:AddLine(C.L("Lasts while it lives"), 0.8, 0.8, 0.8)
	elseif tonumber(d.remaining) then
		GameTooltip:AddLine(C.F("{1} seconds left", string.format("%.1f", math.max(0, d.shownLeft or d.remaining))), 0.8, 0.8, 0.8)
	end
	if d.dispelType then GameTooltip:AddLine(d.dispelType, 0.6, 0.6, 0.6) end
	C.ShowTip()
end

local function NewDebuff(r)
	local d = {}
	local f = CreateFrame("Frame", nil, r.frame)
	d.frame = f
	f:SetWidth(DB_SIZE)
	f:SetHeight(DB_SIZE)
	f:SetFrameLevel((r.level or r.frame:GetFrameLevel()) + 5)
	f:EnableMouse(true)
	f:SetScript("OnEnter", DebuffTip)
	f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	d.border = C.Tex(f, "BACKGROUND", C.FLAT)
	d.border:SetPoint("TOPLEFT", f, "TOPLEFT", -1, 1)
	d.border:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 1, -1)
	d.icon = f:CreateTexture(nil, "BORDER")
	d.icon:SetAllPoints(f)
	d.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- the time gone darkens it from the top, as a cooldown
	d.shade = C.Tex(f, "ARTWORK", C.FLAT)
	d.shade:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	d.shade:SetVertexColor(0, 0, 0, 0.6)
	d.time = C.Text(f, C.FONT, 10, "OUTLINE", "CENTER", 40)
	d.time:SetPoint("CENTER", f, "BOTTOM", 0, 2)
	d.stacks = C.Text(f, C.FONT, 9, "OUTLINE", "RIGHT", 20)
	d.stacks:SetPoint("TOPRIGHT", f, "TOPRIGHT", 2, 2)
	C.Vis(f, false)
	table.insert(r.debuffs, d)
	return d
end

local function DebuffCap(r)
	local cap = r.look.dbMax or DB_MAX
	-- A narrow full-width boss or guardian can also run out of room.
	-- Reserve the initial inset and never draw icons across a neighboring row.
	local width = r.frame:GetWidth()
	cap = math.min(cap, math.max(0, math.floor((width - 16 + DB_GAP) / (r.look.db + DB_GAP))))
	return cap
end

local function HasDebuffs(r, list)
	if type(list) ~= "table" or DebuffCap(r) < 1 then return false end
	for i = 1, table.getn(list) do
		local data = list[i]
		if type(data) == "table" and type(data.icon) == "string" then return true end
	end
	return false
end

-- the row's debuffs, read with its unit; `since` seconds of run clock have passed since
local function StepDebuffs(r, list, since)
	local n, cap = 0, DebuffCap(r)
	if type(list) == "table" then
		for i = 1, table.getn(list) do
			local data = list[i]
			if n < cap and type(data) == "table" and type(data.icon) == "string" then
				n = n + 1
				local d = r.debuffs[n] or NewDebuff(r)
				d.frame.data = data
				local size = r.look.db
				C.Size(d.frame, size, size)
				C.Place(d.frame, "TOPLEFT", r.bar.frame, "BOTTOMLEFT", 16 + (n - 1) * (size + DB_GAP), -5)
				if d.tex ~= data.icon then
					d.tex = data.icon
					d.icon:SetTexture(data.icon)
				end
				local c = DISPEL[data.dispelType or ""] or { 0, 0, 0 }
				C.Color(d.border, c[1], c[2], c[3], 0.9)
				local left = tonumber(data.remaining)
				local dur = tonumber(data.duration)
				local text, shade = "", 0
				if left and not data.permanent then
					left = math.max(0, left - since)
					data.shownLeft = left
					if left >= 60 then
						text = math.floor(left / 60 + 0.5) .. "m"
					elseif left > 3 then
						text = tostring(math.floor(left + 0.5))
					else
						text = string.format("%.1f", left)
					end
					if dur and dur > 0 then shade = C.Clamp(1 - left / dur, 0, 1) end
				end
				C.SetText(d.time, text)
				if left and left <= 3 and not data.permanent then C.TextColor(d.time, 1, 0.45, 0.25) else C.TextColor(d.time, 1, 0.95, 0.8) end
				local stacks = tonumber(data.stacks) or 1
				C.SetText(d.stacks, stacks > 1 and tostring(stacks) or "")
				local sh = math.floor(size * shade + 0.5)
				C.Size(d.shade, size, math.max(1, sh))
				C.Vis(d.shade, sh >= 1)
				C.Vis(d.frame, true)
			end
		end
	end
	for i = n + 1, table.getn(r.debuffs) do C.Vis(r.debuffs[i].frame, false) end
	return n
end

-- a row takes a boss's look or a guardian's (rows are reused, so this runs when its unit's kind changes)
local function Look(r, guardian)
	local L = guardian and (db.width < GUARD_PAIR_MIN and LOOKS.guardianSingle or LOOKS.guardian) or LOOKS.boss
	if r.look == L and r.layoutWidth == db.width then return end
	r.look, r.layoutWidth = L, db.width
	-- Paired guardians leave room for the gems at the inner edge.
	local w = L.half and math.floor((db.width - L.side) / 2) or math.floor(db.width * L.w + 0.5)
	r.frame:SetWidth(w)
	r.frame:SetHeight(L.row)
	C.BarLayout(r.bar, w, L.bar)
	r.bar.frame:ClearAllPoints()
	r.bar.frame:SetPoint("TOPLEFT", r.frame, "TOPLEFT", 0, -(L.row - 6 - L.bar))
	if guardian then
		-- A name has nearly the entire bar width now. Health/percent have their own
		-- line inside the bar, so long guardian names remain readable.
		r.nameWidth = w - 22
		r.value:SetWidth(w - 16)
		r.value:ClearAllPoints()
		r.value:SetPoint("CENTER", r.bar.frame, "CENTER", 0, 0)
	else
		-- Preserve the original full-width boss name + health placement.
		-- Reserve separate, non-overlapping text lanes. At narrow saved
		-- widths, fit the health numbers rather than laying two strings
		-- across each other.
		local valueWidth = math.min(220, math.floor(w * 0.48 + 0.5))
		r.nameWidth = w - 16 - 8 - valueWidth
		r.value:SetWidth(valueWidth)
		r.value:ClearAllPoints()
		r.value:SetPoint("BOTTOMRIGHT", r.bar.frame, "TOPRIGHT", 0, 4)
	end
	r.name:SetWidth(r.nameWidth)
	r.name:SetHeight(L.font + 4) -- one line; no text wrapping into the bar
	r.value:SetHeight((L.valueFont or L.font) + 3)
	r.nameFitWidth = nil -- the new look must be measured again
	C.SetFace(r.value, C.FONT, L.valueFont or L.font, "OUTLINE")
	r.mark:SetWidth(L.gem)
	r.mark:SetHeight(L.gem)
	r.valueText = nil
end

-- The native FontString getter returns the natural, unwrapped width, not
-- the bounded layout width. Keep the largest fitting half-point size and
-- never insert ellipses or move a neighboring row. Measure only when
-- identity, enrage, lane, language, or effective scale actually changes.
local function FitName(r, name, scale)
	local fs, base, width = r.name, r.look.font, r.nameWidth
	if r.nameFitRaw ~= name or r.nameFitEnraged ~= r.enraged or r.nameFitWidth ~= width
			or r.nameFitBase ~= base or r.nameFitLanguage ~= C.langStamp or r.nameFitScale ~= scale then
		r.nameFitRaw, r.nameFitEnraged = name, r.enraged
		r.nameFitWidth, r.nameFitBase = width, base
		r.nameFitLanguage, r.nameFitScale = C.langStamp, scale
		r.nameFitPending = true
		C.SetText(fs, r.enraged and (name .. "  |cffff7a2aENRAGED|r") or name)
		if fs.csize ~= base then C.SetFace(fs, C.FONT, base, "OUTLINE") end
	end
	if not r.nameFitPending then return end

	local limit = width - NAME_PAD
	local measured = fs:GetStringWidth() or 0
	while measured > limit and fs.csize > NAME_MIN do
		C.SetFace(fs, C.FONT, math.max(NAME_MIN, fs.csize - NAME_STEP), "OUTLINE")
		measured = fs:GetStringWidth() or 0
	end
	-- A zero width can mean the renderer has not measured the new face yet.
	-- Resume at the current size next frame instead of caching a false fit
	-- or resetting the font and invalidating its pending measurement.
	if measured > 0 or name == "" then r.nameFitPending = false end
end

------------------------------------------------------------------------ reading the run
local SHOWN = { playing = true, choosing = true, paused = true }

local Call = C.Call -- no stray nil arguments (see Core)

-- These are the game's published change channels. AZSRUN is itself a
-- server snapshot (at most five times per second), not the interpolated
-- clock returned by AZS_GetRunTime. Some encounter changes are reflected in
-- the native accessors by this publication without an AZSUNITS notification.
-- Do not gate the guardian roster on a separate unit-list publication.
local ROSTER_EVENTS = {
	AZSRUN = true, AZSUNITS = true, AZSLAIRS = true, AZSBOSSES = true,
	AZSDEBUFFS = true, AZSZONE = true,
}
local function Flag(value)
	return value == true or value == 1
end

-- the units to show, in order: bosses (the final one first), then awake guardians
local function Read(list)
	local n = 0
	for key in pairs(S.asleep) do S.asleep[key] = nil end
	local bosses = Call(AZS_GetBosses)
	if type(bosses) == "table" then
		for pass = 1, 2 do
			for i = 1, table.getn(bosses) do
				local b = bosses[i]
				if type(b) == "table" and ((pass == 1) == Flag(b.final)) and n < MAX_ROWS then
					n = n + 1
					local e = list[n] or {}
					list[n] = e
					e.key = "b" .. tostring(b.id or b.name)
					e.name = b.name or C.L("Boss")
					e.hp, e.hpm = tonumber(b.hp) or 0, tonumber(b.hpm) or 0
					e.kind = Flag(b.final) and "final" or "boss"
					e.enraged = Flag(b.enraged)
					e.debuffs = b.debuffs
				end
			end
		end
	end
	if db.guardians then
		local guards = Call(AZS_GetGuardians)
		if type(guards) == "table" then
			for i = 1, table.getn(guards) do
				local g = guards[i]
				if type(g) == "table" and not Flag(g.awake) then
					S.asleep["g" .. tostring(g.id or g.name)] = true -- back home asleep: not dead
				elseif type(g) == "table" and n < MAX_ROWS then
					n = n + 1
					local e = list[n] or {}
					list[n] = e
					e.key = "g" .. tostring(g.id or g.name)
					e.name = g.name or C.L("Guardian")
					e.hp, e.hpm = tonumber(g.hp) or 0, tonumber(g.hpm) or 0
					e.kind = "guardian"
					e.enraged = false
					e.debuffs = g.debuffs
				end
			end
		end
	end
	return n
end

-- placing the bars while unlocked shows two made-up ones
local SAMPLE = {
	{ key = "sample1", name = "Edwin VanCleef", hp = 41250, hpm = 88000, kind = "final", enraged = false,
		debuffs = { { name = "Corruption", icon = "Interface\\Icons\\Spell_Shadow_AbominationExplosion", remaining = 11, duration = 18, stacks = 1, dispelType = "Magic" },
			{ name = "Rupture", icon = "Interface\\Icons\\Ability_Rogue_Rupture", remaining = 2.4, duration = 16, stacks = 3 } } },
	{ key = "sample2", name = "Sir Zeliek", hp = 9400, hpm = 36000, kind = "guardian", enraged = false },
}

------------------------------------------------------------------------ drawing
local function StepRow(r, e, slotX, slotY, dt, now, pal, since, nameScale)
	Look(r, r.kind == "guardian")
	-- Reserve target geometry immediately, but keep an arriving row hidden
	-- until the existing rows have made room for its fade-and-slide.
	r.slotX, r.slotY = slotX, slotY
	if r.entering then
		r.x, r.y, r.xv, r.yv = slotX, slotY, 0, 0
	else
		r.y, r.yv = C.Spring(r.y, r.yv, slotY, SLIDE_SPEED, dt)
		if math.abs(r.y - slotY) < 0.05 and math.abs(r.yv) < 0.05 then r.y, r.yv = slotY, 0 end
		r.x, r.xv = C.Spring(r.x, r.xv, slotX, SLIDE_SPEED, dt)
		if math.abs(r.x - slotX) < 0.05 and math.abs(r.xv) < 0.05 then r.x, r.xv = slotX, 0 end
	end

	local frac = (r.hpm > 0) and C.Clamp(r.hp / r.hpm, 0, 1) or 0
	if r.gone and r.drain then frac = 0 end
	C.BarStep(r.bar, frac, dt, now)
	-- Keep a fading row's reserved height. For new debuffs, reserve the
	-- full destination height now and reveal icons only after clearance.
	r.debuffData = not r.gone and e.debuffs or nil
	if not r.gone then r.dh = HasDebuffs(r, r.debuffData) and r.look.dbRow or 0 end
	if r.gone or r.dh == 0 then r.visibleDh = 0 end

	-- colors: an enraged boss shifts toward orange and pulses
	r.rage = C.Toward(r.rage, r.enraged and 1 or 0, 4, dt)
	local base = FILLS[r.kind == "guardian" and "guardian" or "boss"]
	local hot = FILLS.enraged
	local t = r.rage * (0.85 + 0.15 * math.sin(now * 6))
	if r.rage > 0.002 or r.colorsFor ~= r.kind then
		r.colorsFor = r.kind
		C.BarColors(r.bar, Mix(base[1], hot[1], t, r.colA), Mix(base[2], hot[2], t, r.colM), Mix(base[3], hot[3], t, r.colB))
	end
	if r.palStamp ~= C.palStamp then
		r.palStamp = C.palStamp
		C.BarTheme(r.bar, pal)
		local rim = pal.rim
		r.socket:SetVertexColor(rim[1], rim[2], rim[3])
		r.socketFinal = nil
	end

	-- the gem: the final boss gets the star socket; a guardian's gem is amber
	local final = r.kind == "final"
	if r.socketFinal ~= final then
		r.socketFinal = final
		r.socket:SetTexture(C.ART .. (final and "SocketFinal" or "Socket"))
	end
	local s = final and 30 or r.look.gem
	C.Size(r.socket, s, s)
	C.Size(r.gem, s * 0.92, s * 0.92)
	C.Size(r.shine, s * 0.92, s * 0.92)
	local gem = r.kind == "guardian" and GEM_GUARD or GEM_BOSS
	local pulse = 0.5 + 0.5 * math.sin(now * (r.enraged and 9 or 2.4))
	C.Color(r.gem, gem[1], gem[2] + 0.12 * r.rage * pulse, gem[3], 1)
	local glowA = (final and 0.28 or 0.16) + 0.1 * pulse + r.rage * (0.25 + 0.25 * pulse)
	C.Size(r.glow, s * 2.4, s * 2.4)
	C.Color(r.glow, 1, 0.3 + 0.25 * r.rage, 0.12, glowA)

	-- text: the name (and ENRAGED), then current / max and the percent
	local name = r.unitName or e.name
	FitName(r, name, nameScale)
	if r.kind == "guardian" then
		C.TextColor(r.name, 1, 0.80, 0.42)
	else
		C.TextColor(r.name, 1, 0.92, 0.82)
	end
	local pct = math.floor(frac * 100 + 0.5)
	if frac > 0 and pct == 0 then pct = 1 end
	local draining = r.gone and r.drain
	if not r.valueText or r.valueHP ~= r.hp or r.valueMax ~= r.hpm
			or r.valuePct ~= pct or r.valueKind ~= r.kind or r.valueDrain ~= draining then
		r.valueHP, r.valueMax, r.valuePct, r.valueKind, r.valueDrain = r.hp, r.hpm, pct, r.kind, draining
		local v
		if draining then v = "|cffffd27a0%|r"
		elseif r.kind == "guardian" then v = C.Short(r.hp) .. "  |cffffd27a" .. pct .. "%|r"
		else v = C.Short(r.hp) .. " / " .. C.Short(r.hpm) .. "   |cffffd27a" .. pct .. "%|r" end
		if r.valueText ~= v then
			r.valueText = v
			C.SetText(r.value, v)
			local size = r.look.valueFont or r.look.font
			if r.value.csize ~= size then C.SetFace(r.value, C.FONT, size, "OUTLINE") end
			while r.value:GetStringWidth() > r.value:GetWidth() and size > 8 do
				size = size - 0.5
				C.SetFace(r.value, C.FONT, size, "OUTLINE")
			end
		end
	end
end

-- Collision checks use actual visible bounds; pending entries/debuffs
-- reserve target space without pushing already-visible rows abruptly.
local function HorizontalOverlap(r, x, other)
	return math.abs(x - other.drawX) < (r.frame:GetWidth() + other.frame:GetWidth()) / 2 + 16
end

local function RowHeight(r, extra)
	return r.look.row + (extra or 0) + r.look.gap
end

local function EntranceLimit()
	if C.timerRoot then
		return math.min(ENTRANCE_SLIDE, TIMER_GAP * C.timerRoot:GetEffectiveScale() / root:GetEffectiveScale() / 2)
	end
	return ENTRANCE_SLIDE
end

local function ClearAt(r, x, y, extra, placed)
	local bottom = y + RowHeight(r, extra)
	for i = 1, table.getn(placed) do
		local other = placed[i]
		if other ~= r and HorizontalOverlap(r, x, other) and y < other.drawBottom - 0.001 and bottom > other.drawY + 0.001 then
			return false
		end
	end
	return true
end

local function DrawAt(r, x, y, placed)
	r.drawX, r.drawY = x, y
	r.drawBottom = y + RowHeight(r, r.visibleDh)
	C.Place(r.frame, "TOP", root, "TOP", x, -y)
	table.insert(placed, r)
end

-- Incumbent rows glide toward their reserved destination. The safety
-- constraint is only engaged if visible geometry would intersect.
local function PlaceRow(r, placed)
	local x = math.floor(r.x + 0.5)
	local y = math.max(r.y, -EntranceLimit())
	for j = 1, table.getn(placed) do
		local prev = placed[j]
		if HorizontalOverlap(r, x, prev) then y = math.max(y, prev.drawBottom) end
	end
	if y > r.y then r.y, r.yv = y, 0 end
	DrawAt(r, x, y, placed)
end

local function EnterRow(r, placed)
	local x, y = math.floor(r.slotX + 0.5), r.slotY
	-- The entire destination must be free. Prefer the old upward-offset
	-- entrance, or slide from below if there is only space on that side.
	if not ClearAt(r, x, y, r.dh, placed) then return false end
	local offset = EntranceLimit()
	-- Paired newcomers glide inward from their own side of the stack.
	local side = x < 0 and -ENTRANCE_SLIDE or ENTRANCE_SLIDE
	if x ~= 0 and ClearAt(r, x + side, y, r.dh, placed) then x = x + side
	elseif ClearAt(r, x, y - offset, r.dh, placed) then y = y - offset
	elseif ClearAt(r, x, y + offset, r.dh, placed) then y = y + offset end
	r.entering, r.y, r.yv = false, y, 0
	r.x, r.xv = x, 0
	DrawAt(r, x, y, placed)
	return true
end

local function PaintRow(r, placed, dt, since)
	if r.entering then
		C.Alpha(r.frame, 0)
		C.Vis(r.frame, false)
		return
	end
	if not r.gone and r.dh > 0 and r.visibleDh == 0 and ClearAt(r, r.drawX, r.drawY, r.dh, placed) then
		r.visibleDh = r.dh
		r.drawBottom = r.drawY + RowHeight(r, r.visibleDh)
	end
	StepDebuffs(r, r.visibleDh > 0 and r.debuffData or nil, since)
	local want = r.gone and 0 or 1
	-- Original death fade and health-drain timing; faster entrance fade
	-- runs alongside the short slide after the destination is clear.
	r.alpha = C.Toward(r.alpha, want, want > r.alpha and FADE_IN or 5, dt)
	if want == 1 and r.alpha > 0.997 then r.alpha = 1 end
	C.Alpha(r.frame, C.Smooth(r.alpha))
	C.Vis(r.frame, true)
end

-- Preserve a departing row's ordinal inside its group until it is fully
-- faded, even when the data immediately renumbers the surviving units.
local order, fading, placed = {}, {}, {}
-- Lua 5.0 remembers sizes set by table.insert; assigning nil does not
-- shrink them. Pop from the end so reused sort/collision lists stay dense.
local function ClearRows(list)
	for i = table.getn(list), 1, -1 do table.remove(list, i) end
end
local function OrderedRows()
	ClearRows(order)
	ClearRows(fading)
	for _, r in pairs(byKey) do
		table.insert(r.gone and fading or order, r)
	end
	table.sort(order, function(a, b)
		local ga, gb = a.kind == "guardian", b.kind == "guardian"
		if ga ~= gb then return gb end
		return (a.order or 99) < (b.order or 99)
	end)
	table.sort(fading, function(a, b)
		local ga, gb = a.kind == "guardian", b.kind == "guardian"
		if ga ~= gb then return gb end
		if a.slotOrder == b.slotOrder then return a.key < b.key end
		return (a.slotOrder or 99) < (b.slotOrder or 99)
	end)
	for i = 1, table.getn(fading) do
		local r, at, groupIndex = fading[i], 1, 1
		local guardian = r.kind == "guardian"
		while at <= table.getn(order) do
			local other = order[at].kind == "guardian"
			if other == guardian then
				if groupIndex >= (r.slotOrder or 99) then break end
				groupIndex = groupIndex + 1
			elseif not guardian then break end
			at = at + 1
		end
		table.insert(order, at, r)
	end
	local bosses, guards = 0, 0
	for i = 1, table.getn(order) do
		local r = order[i]
		if r.kind == "guardian" then guards = guards + 1; r.slotOrder = guards
		else bosses = bosses + 1; r.slotOrder = bosses end
	end
	return order, guards
end

local function SetLevels()
	local base = root:GetFrameLevel()
	for i = 1, table.getn(rows) do RowLevels(rows[i], base + 1 + (i - 1) * 6) end
end

local function Step(dt)
	local now = GetTime()
	local phase = type(AZS_GetPhase) == "function" and Call(AZS_GetPhase) or nil
	local inRun = phase and SHOWN[phase]
	local runTime = Call(AZS_GetRunTime)
	-- Phase is the game's contract for whether its run data is live. Avoid
	-- a second lifecycle latch: guardians and bosses use independent sources,
	-- and the run pulse itself is a documented live publication.
	local run = AZS_RUN
	local runT = type(run) == "table" and run.t or nil
	local zone = AZS_ZONE_UPDATED
	local active = inRun and db.enabled and true or false
	if S.dataDirty or S.runSeen ~= AZS_RUN_UPDATED or S.runTable ~= run or S.runT ~= runT
			or S.unitsSeen ~= AZS_UNITS_UPDATED or S.unitsTable ~= AZS_UNITS
			or S.lairsSeen ~= AZS_LAIRS_UPDATED or S.lairsTable ~= AZS_LAIRS
			or S.schedSeen ~= AZS_SCHEDULE_UPDATED or S.schedTable ~= AZS_SCHEDULE
			or S.debuffsSeen ~= AZS_DEBUFFS_UPDATED or S.debuffsTable ~= AZS_DEBUFFS
			or S.zoneSeen ~= zone or S.active ~= active or S.guardiansSeen ~= db.guardians then
		S.dataDirty, S.active, S.guardiansSeen = false, active, db.guardians
		S.runSeen, S.runTable, S.runT, S.zoneSeen = AZS_RUN_UPDATED, run, runT, zone
		S.unitsSeen, S.unitsTable = AZS_UNITS_UPDATED, AZS_UNITS
		S.lairsSeen, S.lairsTable = AZS_LAIRS_UPDATED, AZS_LAIRS
		S.schedSeen, S.schedTable = AZS_SCHEDULE_UPDATED, AZS_SCHEDULE
		S.debuffsSeen, S.debuffsTable = AZS_DEBUFFS_UPDATED, AZS_DEBUFFS
		if active then
			-- Do not mutate entries owned by departing/fading rows.
			S.list = {}
			S.n = Read(S.list)
			S.readAt, S.reads = runTime, S.reads + 1
		else
			S.n = 0
			for key in pairs(S.asleep) do S.asleep[key] = nil end
		end
	end
	local list, n = S.list, S.n
	local sample = false
	if n == 0 and C.unlocked and db.enabled then
		list, n, sample = SAMPLE, 2, true
	end

	-- match units to rows: a row keeps its unit; one that died drains and fades out
	for key, r in pairs(byKey) do r.seen = false end
	for i = 1, n do
		local e = list[i]
		local r = byKey[e.key]
		if not r then
			for j = 1, table.getn(rows) do
				if not rows[j].key then
					r = rows[j]
					break
				end
			end
			if not r and table.getn(rows) < MAX_ROWS + 3 then
				r = NewRow()
				table.insert(rows, r)
				SetLevels()
			end
			if r then
				r.key, r.y, r.yv, r.alpha, r.gone, r.drain, r.dh = e.key, nil, 0, 0, false, false, 0
				r.x, r.xv = nil, 0
				r.entering, r.visibleDh, r.slotOrder = true, 0, nil
				r.bar.snap = true
				C.Alpha(r.frame, 0)
				C.Vis(r.frame, false)
				r.rage, r.colorsFor, r.palStamp, r.valueText = 0, nil, nil, nil
				byKey[e.key] = r
			end
		end
		if r then
			r.seen, r.gone, r.order = true, false, i
			r.hp, r.hpm, r.kind, r.enraged = e.hp, e.hpm, e.kind, e.enraged
			r.entry, r.unitName, r.readAt = e, e.name, S.readAt
			if sample then r.hp = e.hp * (0.98 + 0.02 * math.sin(now)) end
		end
	end
	for key, r in pairs(byKey) do
		if not r.seen and not r.gone then
			r.gone, r.goneAt = true, now
			-- one that died drains to empty; one gone back to sleep, or a run that ended, just fades
			r.drain = (active and not S.asleep[key] and not sample) and true or false
		end
	end

	-- a row faded out is let go
	for key, r in pairs(byKey) do
		if r.gone and (r.entering or (r.alpha < 0.01 and now - (r.goneAt or now) > 0.4)) then
			byKey[key] = nil
			r.key = nil
			C.Vis(r.frame, false)
		end
	end
	-- the stack: the bosses in order, then the guardians two by two (a lone last one in the
	-- middle); a fading one keeps its place until it's gone
	local order, guards = OrderedRows()
	local y, any, animatedBottom = 0, false, 0
	local col, lineH, k = 0, 0, 0
	local paired = db.width >= GUARD_PAIR_MIN
	local half = (math.floor((db.width - LOOKS.guardian.side) / 2) + LOOKS.guardian.side) / 2
	local pal = C.Pal()
	local nameScale = root:GetEffectiveScale()
	-- the run's clock (and the debuffs' with it) runs only while playing
	local since = (type(runTime) == "number" and type(S.readAt) == "number" and not sample) and math.max(0, runTime - S.readAt) or 0
	for i = 1, table.getn(order) do
		local r = order[i]
		if r.kind == "guardian" then
			k = k + 1
			local x = 0
			if paired and not (k == guards and col == 0) then x = (col == 0) and -half or half end
			StepRow(r, r.entry or SAMPLE[1], x, y, dt, now, pal, since, nameScale)
			local L = r.look
			lineH = math.max(lineH, L.row + (r.dh or 0) + L.gap)
			col = col + 1
			if not paired or col == 2 or k == guards then
				y, col, lineH = y + lineH, 0, 0
			end
		else
			StepRow(r, r.entry or SAMPLE[1], 0, y, dt, now, pal, since, nameScale)
			local L = r.look or LOOKS.boss
			y = y + L.row + (r.dh or 0) + L.gap
		end
		any = true
	end
	-- First place incumbents at their animated positions. Only then offer
	-- space to arrivals. Pending arrivals cannot displace visible bars.
	ClearRows(placed)
	for i = 1, table.getn(order) do
		local r = order[i]
		if not r.entering then PlaceRow(r, placed) end
	end
	for i = 1, table.getn(order) do
		local r = order[i]
		if r.entering then EnterRow(r, placed) end
	end
	-- Icons are revealed against the actual final positions of all rows,
	-- not their future targets. Each newly visible icon row becomes an obstacle.
	for i = 1, table.getn(order) do
		local r = order[i]
		local elapsed = (r.gone and type(runTime) == "number" and type(r.readAt) == "number") and math.max(0, runTime - r.readAt) or since
		PaintRow(r, placed, dt, elapsed)
	end
	for i = 1, table.getn(placed) do animatedBottom = math.max(animatedBottom, placed[i].drawBottom) end

	-- The root is the actual stack bounds, including complete debuff rows.
	-- Keep full slots for fading rows until they are released, so a visible
	-- departing boss cannot collapse into the one below it.
	C.Size(root, db.width + 48, any and math.max(y, animatedBottom) or 2 * (ROW_H + ROW_GAP))
	local want = (any and db.enabled and not C.cardsUp) and 1 or 0 -- away while the cards are up
	S.alpha = C.Toward(S.alpha, want, want > S.alpha and 6 or 4, dt)
	if want == 1 and S.alpha > 0.997 then S.alpha = 1 end
	if S.alpha < 0.005 and want == 0 then
		C.Vis(root, false)
	else
		C.Vis(root, true)
		C.Alpha(root, C.Smooth(S.alpha))
	end

	-- keep the game's own boss bars hidden while these replace them
	S.takeClock = S.takeClock - dt
	if S.takeClock <= 0 then
		S.takeClock = 2
		if db.enabled then C.TakeHud("bosses") end
	end
end

------------------------------------------------------------------------ setup
local function Anchor(f)
	f:ClearAllPoints()
	if C.timerRoot then
		-- The anchor offsets use the boss frame's units, but clearance
		-- belongs to the timer (its next-boss line and move-mode hint).
		-- Both roots are direct UIParent children with independent scales.
		local timerScale = C.timerRoot:GetEffectiveScale()
		local bossScale = f:GetEffectiveScale()
		f:SetPoint("TOP", C.timerRoot, "BOTTOM", 0, -TIMER_GAP * timerScale / bossScale)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -88)
	end
end

-- The timer has its own scale slider. Recompute only the dependent
-- anchor when it changes, preserving any separately saved boss position.
function C.RefreshBossAnchor()
	if not root then return end
	for i = 1, table.getn(C.movers) do
		if C.movers[i].frame == root then C.ApplyPos(C.movers[i]); return end
	end
end

local function ApplyScale()
	C.SetPartScale(root, db.scale)
	C.RefreshBossAnchor()
end

local function SetEnabled(on)
	db.enabled = on and true or false
	if db.enabled then
		C.TakeHud("bosses")
	else
		C.ReleaseHud("bosses")
	end
end

C.OnInit(function()
	db = C.DB("bosses", DEFAULTS)
	db.width = C.Clamp(tonumber(db.width) or 380, 240, 700)
	root = CreateFrame("Frame", "ArcaneBosses", UIParent)
	root:SetFrameStrata("MEDIUM")
	root:SetWidth(db.width + 48)
	root:SetHeight(2 * (ROW_H + ROW_GAP))
	C.SetPartScale(root, db.scale)
	root:Hide()
	C.Movable(root, "bosses", "Boss and mini-boss bars", Anchor)
	if type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
	local driver = CreateFrame("Frame", "ArcaneBossesDriver")
	driver:RegisterEvent("CHAT_MSG_ADDON")
	driver:SetScript("OnEvent", function()
		if ROSTER_EVENTS[arg1] then
			S.dataDirty = true
			S.events[arg1] = (S.events[arg1] or 0) + 1
		end
	end)
	local broken = false
	driver:SetScript("OnUpdate", function()
		if broken then return end
		local dt = arg1 or 0
		if dt > 0.1 then dt = 0.1 end
		local ok, err = pcall(Step, dt)
		if not ok then
			broken = true
			S.broken = tostring(err)
			C.ReleaseHud("bosses")
			if root then root:Hide() end
			C.Print(C.L("boss bars stopped after an error, so the game's own are back: ") .. tostring(err))
		end
	end)
end)

C.OnWorld(function()
	if not db then return end
	S.dataDirty = true
	if db.enabled then C.TakeHud("bosses") end
	-- the timer is built now, so the bars can sit under it
	C.RefreshBossAnchor()
	if type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
	if root:IsShown() then SetLevels() end
end)

C.OnLogout(function()
	if db then C.ReleaseHud("bosses") end
end)

-- One-shot diagnostic for live client contract questions. No position, hero
-- identity or combat logging is stored or transmitted.
function C.BossProbe()
	local function Count(list) return type(list) == "table" and table.getn(list) or 0 end
	local run = type(AZS_RUN) == "table" and AZS_RUN or {}
	local phase = Call(AZS_GetPhase)
	C.Print("Boss probe: phase=" .. tostring(phase) .. " enabled=" .. tostring(db and db.enabled)
		.. " guardians=" .. tostring(db and db.guardians) .. " rows=" .. tostring(S.n)
		.. " visible=" .. tostring(root and root:IsShown()) .. " reads=" .. tostring(S.reads))
	if S.broken then C.Print("Boss driver error: " .. S.broken) end
	C.Print("Run t=" .. tostring(run.t) .. " bu=" .. tostring(run.bu) .. " ga=" .. tostring(run.ga)
		.. " units=" .. Count(AZS_UNITS) .. " lairs=" .. Count(AZS_LAIRS))
	local events = {}
	for _, key in ipairs({"AZSRUN", "AZSUNITS", "AZSLAIRS", "AZSBOSSES", "AZSDEBUFFS", "AZSZONE"}) do
		table.insert(events, key .. "=" .. tostring(S.events[key] or 0))
	end
	C.Print(table.concat(events, " "))
	local function Report(label, getter)
		if type(getter) ~= "function" then C.Print(label .. ": unavailable"); return end
		local ok, list = pcall(getter)
		if not ok then C.Print(label .. ": " .. tostring(list)); return end
		C.Print(label .. ": " .. Count(list))
		for i = 1, math.min(Count(list), MAX_ROWS) do
			local b = list[i]
			if type(b) == "table" then
				C.Print(tostring(b.name) .. " #" .. tostring(b.id) .. " " .. tostring(b.hp) .. "/" .. tostring(b.hpm)
					.. " awake=" .. tostring(b.awake) .. " final=" .. tostring(b.final))
			end
		end
	end
	Report("Native bosses", AZS_GetBosses)
	Report("Native guardians", AZS_GetGuardians)
end

C.RegisterPart({
	key = "bosses", name = "Boss and mini-boss bars",
	note = "Health bars under the boss timer with the real numbers. Replaces the game's boss bars.",
	get = function() return db and db.enabled end,
	set = function(on) if db then SetEnabled(on) end end,
	getScale = function() return db and db.scale or 1 end,
	setScale = function(v)
		if db then
			db.scale = v
			ApplyScale()
		end
	end,
})
