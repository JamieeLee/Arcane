-- Arcane UI: the pet bar.
-- A borderless group of round icons that shares one mover and scale setting. When the game gives
-- the pet its own buttons (a hunter's beast, a warlock's demon), they are here: click one to use
-- it, right-click to switch its autocast, point at it for the game's tooltip, a dark veil while it
-- cools down. Otherwise each kind of summon you have out (Spirit Wolves, Treants, an Infernal...)
-- shows its face, how many there are and the seconds the first one has left, followed by the
-- skills it has (what the game says each summon does, and any more the meter sees it use), each
-- with what it hits for under it.
-- Nothing out, nothing shows; it hides behind the level-up cards.

local C = Arcane
local DEFAULTS = { enabled = true, scale = 1 }
-- Pet actions wrap after five icons. Summons stay grouped: each pet's face
-- and skills get their own row, with every second row slightly offset.
local K = { slot = 30, face = 34, skill = 22, gap = 4, pad = 7, under = 9, rowGap = 12,
	columns = 5, actions = 10, skills = 4, groups = 4 }
local ART = C.ART
local READ_EVERY = 0.10 -- data refresh, not animation cadence
local EMPTY = {}
local ROUND_STEPS = 20 -- same slice geometry as Controller's circular pet slots

-- Each summon's own face, by a word in its name: the first that matches wins (the Spirit Wolf
-- before the wolf). One the list doesn't know keeps the game's icon.
local FACES = {
	{ "spirit wolf", "Spell_Nature_SpiritWolf" }, { "wolf", "Ability_Hunter_Pet_Wolf" },
	{ "raptor", "Ability_Hunter_Pet_Raptor" }, { "water elemental", "Spell_Frost_SummonWaterElemental" },
	{ "imp", "Spell_Shadow_SummonImp" }, { "voidwalker", "Spell_Shadow_SummonVoidWalker" },
	{ "succubus", "Spell_Shadow_SummonSuccubus" }, { "felhunter", "Spell_Shadow_SummonFelHunter" },
	{ "infernal", "Spell_Shadow_SummonInfernal" }, { "doomguard", "Spell_Shadow_AntiMagicShell" },
	{ "treant", "Spell_Nature_ProtectionformNature" },
	{ "cat", "Ability_Hunter_Pet_Cat" }, { "lion", "Ability_Hunter_Pet_Cat" }, { "tiger", "Ability_Hunter_Pet_Cat" },
	{ "panther", "Ability_Hunter_Pet_Cat" }, { "bear", "Ability_Hunter_Pet_Bear" }, { "boar", "Ability_Hunter_Pet_Boar" },
	{ "gorilla", "Ability_Hunter_Pet_Gorilla" }, { "spider", "Ability_Hunter_Pet_Spider" },
	{ "scorpid", "Ability_Hunter_Pet_Scorpid" }, { "crab", "Ability_Hunter_Pet_Crab" },
	{ "crocolisk", "Ability_Hunter_Pet_Crocolisk" }, { "owl", "Ability_Hunter_Pet_Owl" }, { "bat", "Ability_Hunter_Pet_Bat" },
	{ "hyena", "Ability_Hunter_Pet_Hyena" }, { "serpent", "Ability_Hunter_Pet_WindSerpent" },
	{ "strider", "Ability_Hunter_Pet_TallStrider" }, { "turtle", "Ability_Hunter_Pet_Turtle" },
	{ "vulture", "Ability_Hunter_Pet_Vulture" }, { "carrion", "Ability_Hunter_Pet_Vulture" },
}

-- What each kind of summon can do, as the game's own words tell it: its skills in the order they
-- show, each with its icon. Found by the same words as its face; a skill the meter sees it use that
-- isn't here comes after them.
local I = "Interface\\Icons\\"
local MELEE = { "Melee", I .. "Ability_MeleeDamage", "Its own swings at the enemy in front of it." }
local BITE = { "Bite", I .. "Ability_Racial_Cannibalize", "Bites the enemy you attack." }
local BEAST = { { "Kill Command", I .. "Ability_Hunter_BeastCall", "Sends each pet charging at its own target, bosses and elites first." },
	{ "Bestial Wrath", I .. "Ability_Druid_FerociousBite", "Its bites strike 5 more enemies for 150% damage each." } }
local KNOWS = {
	{ "spirit wolf", { BITE, MELEE } },
	{ "devilsaur", { BITE, BEAST[1], BEAST[2] } },
	{ "wolf", { BITE, BEAST[1], BEAST[2] } },
	{ "raptor", { { "Raptor Strike", I .. "Ability_MeleeDamage", "Strikes three times in quick succession." }, BEAST[1], BEAST[2] } },
	{ "water elemental", { { "Frostbolt", I .. "Spell_Frost_FrostBolt02", "Hurls Frostbolts at your enemies." } } },
	{ "imp", { { "Firebolt", I .. "Spell_Fire_FireBolt", "Hurls bolts of fire at your enemies." } } },
	{ "voidwalker", { { "Shadow Cleave", I .. "Ability_Warrior_Cleave", "Hits 2 enemies at once." }, MELEE } },
	{ "felguard", { { "Cleave", I .. "Ability_Warrior_Cleave", "Cleaves up to 10 enemies; every third swing deals double damage." }, MELEE } },
	{ "infernal", { { "Hellfire", I .. "Spell_Fire_Incinerate", "Burns the enemies around it." }, MELEE } },
	{ "doomguard", { { "Shadow Bolt", I .. "Spell_Shadow_ShadowBolt", "Hurls Shadow Bolts at your enemies." }, MELEE } },
	{ "treant", { MELEE } },
}

local function Words(grp)
	-- its words, each after a space (Lua 5.0 has no word edges in its patterns)
	return " " .. string.gsub(string.lower(tostring(grp.key or "") .. " " .. tostring(grp.name or "")), "[^%a]+", " ")
end

-- its skills: the known ones, then the ones the meter saw it use; { name, icon, key } each
local function SkillsOf(grp, seen)
	local out, has = {}, {}
	local words = Words(grp)
	for i = 1, table.getn(KNOWS) do
		if string.find(words, " " .. KNOWS[i][1]) then
			local list = KNOWS[i][2]
			for k = 1, table.getn(list) do
				table.insert(out, { name = list[k][1], icon = list[k][2], does = list[k][3] })
				has[list[k][1]] = true
			end
			break
		end
	end
	seen = seen or EMPTY
	for k = 1, table.getn(seen) do
		if not has[seen[k].name or ""] then
			table.insert(out, { name = seen[k].name, icon = seen[k].icon, key = seen[k].key })
			has[seen[k].name or ""] = true
		end
	end
	return out
end

local function Face(grp)
	local words = Words(grp)
	for i = 1, table.getn(FACES) do
		if string.find(words, " " .. FACES[i][1]) then return "Interface\\Icons\\" .. FACES[i][2] end
	end
	return grp.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local db
local root
local S = { slots = {}, alpha = 0, broken = false, n = 0, actions = 0, readAt = 0 }

------------------------------------------------------------------------ what there is
-- the game's pet buttons: { index, name, icon, active, auto, autoAllowed } each, or nil for none
local function Actions()
	if type(GetPetActionInfo) ~= "function" then return nil end
	if type(PetHasActionBar) == "function" and not PetHasActionBar() then return nil end
	local out
	for i = 1, K.actions do
		local name, _, tex, isToken, active, autoAllowed, auto = GetPetActionInfo(i)
		if name then
			out = out or {}
			if isToken and type(tex) == "string" then tex = getglobal(tex) or tex end
			if isToken and type(name) == "string" then name = getglobal(name) or name end
			table.insert(out, { index = i, name = name, icon = tex, active = active, auto = auto, autoAllowed = autoAllowed })
		end
	end
	return out
end

-- your summons by kind, each with the skills the meter saw it use
local function Groups()
	if type(AZS_GetSummonGroups) ~= "function" then return nil end
	local ok, groups = pcall(AZS_GetSummonGroups)
	if not ok or type(groups) ~= "table" or table.getn(groups) == 0 then return nil end
	return groups
end

------------------------------------------------------------------------ a skill's tooltip
-- What it does, then its damage as it is now, read off its own hits: they carry your stats (your
-- pets' damage bonus, gear, buffs) as they stand, so a change shows at its next hit.
local function Num(n) return C.Commas(math.floor(n + 0.5)) end

local function SkillTip(s)
	if s.does then GameTooltip:AddLine(C.L(s.does), 1, 1, 1, 1) end
	local v = s.hv
	if v and (v.last or v.crit) then
		if v.last then
			GameTooltip:AddDoubleLine(C.L("Hits for"), Num(v.last), 0.8, 0.8, 0.8, 1, 1, 1)
			GameTooltip:AddDoubleLine(C.L("Usually"), Num(v.avg), 0.8, 0.8, 0.8, 1, 1, 1)
			if v.high and v.high > v.low then
				GameTooltip:AddDoubleLine(C.L("Range"), Num(v.low) .. " - " .. Num(v.high), 0.8, 0.8, 0.8, 1, 1, 1)
			end
		end
		if v.crit then GameTooltip:AddDoubleLine(C.L("Crits for"), Num(v.crit), 0.8, 0.8, 0.8, 1, 0.82, 0.3) end
		local rate = C.HitRate(v)
		if rate > 0 then GameTooltip:AddDoubleLine(C.L("Hits per second"), string.format("%.1f", rate), 0.8, 0.8, 0.8, 1, 1, 1) end
	else
		GameTooltip:AddLine(C.L("Its value shows once it hits."), 0.7, 0.7, 0.7, 1)
	end
	local bonus = type(AZS_STATS) == "table" and tonumber(AZS_STATS.pet)
	if bonus and bonus ~= 0 then
		GameTooltip:AddDoubleLine(C.L("Pet Damage"), string.format("%+.0f%%", bonus * 100), 0.8, 0.8, 0.8, 0.4, 1, 0.4)
	end
end

-- a value short enough to sit under a small icon: 487, 5.9K, 49K, 1.2M
local function Compact(n)
	n = n or 0
	if n < 1000 then return tostring(math.floor(n + 0.5)) end
	if n < 9950 then return string.format("%.1fK", n / 1000) end
	if n < 999500 then return string.format("%dK", math.floor(n / 1000 + 0.5)) end
	if n < 9950000 then return string.format("%.1fM", n / 1000000) end
	return string.format("%dM", math.floor(n / 1000000 + 0.5))
end

------------------------------------------------------------------------ the slots
-- Rounded backing, icon and cooldown geometry are static once sized.
local function CircleSize(slot, size)
	if slot.circleSize == size then return end
	slot.circleSize = size
	-- Match the visible diameter of the original ring, but use the smooth
	-- bronze portrait bezel. The button and clipped icon retain their geometry.
	C.Size(slot.bezel, size * .91, size * .91)
	local d, margin = size * 44 / 54, size * (1 - 44 / 54) * .5
	local radius, h = d * .5, d / ROUND_STEPS
	for i = 1, ROUND_STEPS do
		local yy = ((i - .5) * h - radius) / radius
		local dx = math.sqrt(math.max(0, 1 - yy * yy)) * radius
		local x, width = margin + radius - dx, math.max(.5, 2 * dx)
		local icon, shade = slot.circleParts[i], slot.coolParts[i]
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", slot.button, "TOPLEFT", x, -(margin + (i - 1) * h))
		icon:SetWidth(width); icon:SetHeight(h + .1)
		icon:SetTexCoord(.06 + .88 * (radius - dx) / d, .06 + .88 * (radius + dx) / d,
			.06 + .88 * (i - 1) / ROUND_STEPS, .06 + .88 * i / ROUND_STEPS)
		shade:ClearAllPoints()
		shade:SetPoint("TOPLEFT", slot.button, "TOPLEFT", x, -(margin + (i - 1) * h))
		shade:SetWidth(width); shade:SetHeight(h + .1)
	end
end

local function CircleTexture(slot, texture)
	if slot.currentIcon == texture then return end
	slot.currentIcon = texture
	for i = 1, ROUND_STEPS do
		local icon = slot.circleParts[i]
		if texture and texture ~= "" then
			icon:SetTexture(texture)
			icon:Show()
		else icon:Hide() end
	end
	slot.bg:SetAlpha(texture and .93 or .46)
	slot.bezel:SetAlpha(texture and 1 or .6)
end

local function CircleCooldown(slot, fraction)
	local cutoff = (1 - C.Clamp(fraction or 0, 0, 1)) * ROUND_STEPS
	local visible = math.floor(cutoff)
	if slot.lastCutoff == visible then return end
	slot.lastCutoff = visible
	for i = 1, ROUND_STEPS do C.Vis(slot.coolParts[i], i > cutoff) end
end

local function NewSlot(i)
	local s = { cool = 0 }
	local b = CreateFrame("Button", nil, root)
	s.button = b
	b:EnableMouse(true)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- Keep the dark circular backing and clipped icon/cooldown strips; reuse
	-- the player portrait metal instead of the thin dotted Controller rim.
	s.bg = C.Tex(b, "BACKGROUND", ART .. "SkillEmpty")
	s.bg:SetAllPoints(b)
	s.circleParts, s.coolParts = {}, {}
	for j = 1, ROUND_STEPS do
		local icon = b:CreateTexture(nil, "BORDER")
		icon:Hide()
		s.circleParts[j] = icon
		local shade = C.Tex(b, "ARTWORK", C.FLAT)
		shade:SetVertexColor(0, 0, 0, .66)
		shade:Hide()
		s.coolParts[j] = shade
	end
	s.bezel = C.Tex(b, "OVERLAY", ART .. "Portrait")
	s.bezel:SetPoint("CENTER", b, "CENTER", 0, 0)
	local rim = C.BRONZE.rim
	s.bezel:SetVertexColor(rim[1], rim[2], rim[3])
	s.top = CreateFrame("Frame", nil, b)
	s.top:SetAllPoints(b)
	s.top:SetFrameLevel(b:GetFrameLevel() + 2)
	-- autocast on, or the pet's stance in use: a gold glow round the slot
	s.glow = C.Tex(s.top, "OVERLAY", C.ART .. "Glow", "ADD")
	s.glow:SetPoint("CENTER", b, "CENTER", 0, 0)
	s.glow:SetVertexColor(1, 0.80, 0.40)
	s.count = C.Text(s.top, C.FONT, 11, "OUTLINE", "RIGHT", 30)
	s.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	s.time = C.Text(s.top, C.FONT, 9, "OUTLINE", "CENTER", 40)
	s.time:SetPoint("TOP", b, "BOTTOM", 0, -1)
	s.time:SetTextColor(1, 0.86, 0.6)
	C.Vis(s.glow, false)
	b:SetScript("OnClick", function()
		if s.kind ~= "action" then return end
		if arg1 == "RightButton" then
			if type(TogglePetAutocast) == "function" then C.Call(TogglePetAutocast, s.index) end
		elseif type(CastPetAction) == "function" then
			C.Call(CastPetAction, s.index)
		end
		S.readAt = 0 -- reflect a clicked action on the next frame
	end)
	b:SetScript("OnEnter", function()
		if not GameTooltip or C.unlocked then return end
		GameTooltip:SetOwner(b, "ANCHOR_TOP")
		if s.kind == "action" and GameTooltip.SetPetAction then
			GameTooltip:SetPetAction(s.index)
			GameTooltip:Show()
			return
		end
		GameTooltip:AddLine(s.name or "?", 0.98, 0.85, 0.52)
		if s.kind == "summon" then
			if (s.n or 1) > 1 then GameTooltip:AddLine(C.F("{1} out", s.n), 1, 1, 1) end
			if s.left then GameTooltip:AddLine(C.F("{1} s left", math.ceil(s.left)), 1, 1, 1) end
			if not s.hasSkills then GameTooltip:AddLine(C.L("Its skills show here once it uses them."), 0.7, 0.7, 0.7, 1) end
		elseif s.kind == "skill" then
			SkillTip(s)
		end
		C.ShowTip()
	end)
	b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	S.slots[i] = s
	return s
end

local function Put(i, x, size, kind, row, rowHeight)
	local s = S.slots[i] or NewSlot(i)
	s.kind = kind
	C.Size(s.button, size, size)
	CircleSize(s, size)
	-- Center smaller skill icons within each row; leave room below for their
	-- damage/time labels, which must not collide with the following row.
	local pitch = rowHeight + K.under + K.rowGap
	local y = K.pad + row * pitch + math.floor((rowHeight - size) / 2)
	C.Place(s.button, "TOPLEFT", root, "TOPLEFT", x, -y)
	C.Size(s.glow, size * 1.9, size * 1.9)
	C.Vis(s.button, true)
	return s
end

local function ReadCooldown(s)
	local start, dur, enable = 0, 0, 1
	if type(GetPetActionCooldown) == "function" then start, dur, enable = GetPetActionCooldown(s.index) end
	s.coolEnd = (enable ~= 0 and (dur or 0) > 1.5) and ((start or 0) + dur) or nil
	s.coolDuration = dur
end

local function Cooldown(s, now)
	if s.coolEnd and s.coolEnd > now then
		CircleCooldown(s, (s.coolEnd - now) / s.coolDuration)
	else
		if s.lastCutoff ~= ROUND_STEPS then CircleCooldown(s, 0) end
		s.coolEnd = nil
	end
end

------------------------------------------------------------------------ each frame
local function EmptySize()
	-- Retain the original one-row reservation when no pets are visible, but
	-- never leave the party anchor stranded below a previous multi-pet group.
	C.Size(root, K.slot + 2 * K.pad, K.slot + 2 * K.pad + K.under)
end

local function ReadPets()
	local actions = Actions()
	local groups = not actions and Groups()
	if not actions and not groups then
		if S.n > 0 then
			for i = 1, S.n do C.Vis(S.slots[i].button, false) end
		end
		S.n, S.actions = 0, 0
		return
	end
	local rowHeight = actions and K.slot or K.face
	local n, col, row = 0, 0, 0
	local stagger = math.floor((K.slot + K.gap) / 2)
	local x, right = K.pad, K.pad + rowHeight
	-- Pet actions wrap after five. Summon groups start a new row, so a
	-- raptor never ends up among the wolf's skill icons.
	local function NewRow()
		row, col = row + 1, 0
		x = K.pad + ((math.mod(row, 2) == 1) and stagger or 0)
	end
	local function NextCell(width)
		if col == K.columns then NewRow() end
		local at, line = x, row
		col = col + 1
		right = math.max(right, at + width)
		x = x + width + K.gap
		return at, line
	end
	if actions then
		for i = 1, table.getn(actions) do
			local a = actions[i]
			n = n + 1
			local at, line = NextCell(K.slot)
			local s = Put(n, at, K.slot, "action", line, rowHeight)
			s.index, s.name = a.index, a.name
			CircleTexture(s, a.icon)
			ReadCooldown(s)
			C.Vis(s.glow, (a.auto or a.active) and true or false)
			C.SetText(s.count, "")
			C.SetText(s.time, "")
		end
	else
		local skills = C.petSkills or EMPTY
		for g = 1, math.min(table.getn(groups), K.groups) do
			-- The next pet begins on the next staggered row, even when the
			-- previous pet used fewer than five icons.
			if g > 1 and col > 0 then NewRow() end
			local grp = groups[g]
			n = n + 1
			local at, line = NextCell(K.face)
			local s = Put(n, at, K.face, "summon", line, rowHeight)
			s.name, s.n, s.left = grp.name, tonumber(grp.count) or 1, tonumber(grp.remaining)
			CircleTexture(s, Face(grp))
			CircleCooldown(s, 0)
			C.Vis(s.glow, false)
			C.SetText(s.count, (s.n > 1) and tostring(s.n) or "")
			C.SetText(s.time, s.left and tostring(math.ceil(s.left)) or "")
			-- only the skills whose hits have been seen: a value we can't read isn't shown (a buff such
			-- as Bestial Wrath deals none of its own; one the game reports apart never shows up here)
			local all = SkillsOf(grp, skills[grp.key] or skills[grp.name])
			local list = {}
			for k = 1, table.getn(all) do
				local hv = C.hitValues and (C.hitValues[all[k].key or ""] or C.hitValues[all[k].name or ""]
					or C.hitValues[C.SkillKey(all[k].name) or ""])
				if hv and hv.last then
					all[k].hv = hv
					table.insert(list, all[k])
				end
			end
			s.hasSkills = table.getn(list) > 0
			for k = 1, math.min(table.getn(list), K.skills) do
				n = n + 1
				local hv = list[k].hv
				-- its value first, to know its room: a slot as wide as its number when that's wider
				local pre = S.slots[n] or NewSlot(n)
				C.SetText(pre.time, Compact(hv.last))
				local cell = math.max(K.skill, math.ceil(C.TextWidth(pre.time) + 3))
				local at, line = NextCell(cell)
				local sk = Put(n, at + math.floor((cell - K.skill) / 2), K.skill, "skill", line, rowHeight)
				sk.name, sk.value, sk.hv, sk.does = C.L(list[k].name), hv.last, hv, list[k].does
				CircleTexture(sk, list[k].icon or "Interface\\Icons\\INV_Misc_QuestionMark")
				CircleCooldown(sk, 0)
				C.Vis(sk.glow, false)
				C.SetText(sk.count, "")
			end
		end
	end
	for i = n + 1, table.getn(S.slots) do C.Vis(S.slots[i].button, false) end
	S.n, S.actions = n, actions and n or 0
	-- The mover guide is SetAllPoints(root), so follow the real occupied rows.
	-- This gives the party's default anchor the correct bottom edge as well.
	if n > 0 then
		C.Size(root, math.max(right + K.pad, rowHeight + 2 * K.pad),
			2 * K.pad + (row + 1) * (rowHeight + K.under) + row * K.rowGap)
	end
end

local function Step(dt, now)
	-- Summon/action reads rebuild the layout and skill lists. Read at 10 Hz
	-- rather than doing that work at render FPS.
	-- Cooldown sweep and card fade still follow every render update.
	if now >= S.readAt then
		S.readAt = now + READ_EVERY
		ReadPets()
	end
	for i = 1, S.actions do Cooldown(S.slots[i], now) end
	local want = (S.n > 0) and (1 - C.cardsFade) or 0
	S.alpha = C.Toward(S.alpha, want, 8, dt)
	if S.alpha < 0.01 then
		if S.n == 0 then EmptySize() end
		C.Vis(root, false)
		return
	end
	C.Alpha(root, S.alpha)
	C.Vis(root, true)
end

local function Apply()
	S.readAt = 0
	if not db.enabled then
		S.n, S.actions = 0, 0
		EmptySize()
		C.Vis(root, false)
		S.alpha = 0
	end
end

C.OnInit(function()
	db = C.DB("pets", DEFAULTS)
	root = CreateFrame("Frame", "ArcanePetBar", UIParent)
	EmptySize()
	root:SetFrameStrata("MEDIUM")
	C.SetPartScale(root, db.scale)
	-- No persistent gold-edged rectangle: the parent remains the one movable,
	-- scalable frame, and C.Movable supplies its usual guide only in move mode.
	C.Vis(root, false)
	C.Movable(root, "pets", "Pet bar", function(f)
		f:ClearAllPoints()
		if ArcanePlayer then
			f:SetPoint("TOPLEFT", ArcanePlayer, "BOTTOMLEFT", 26, -8) -- align pet icons beneath the portrait, independently movable
		elseif ArcaneBar then
			f:SetPoint("BOTTOMLEFT", ArcaneBar, "TOPLEFT", 0, 30)
		else
			f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", -260, 110)
		end
	end)
	-- Party.lua initializes first. Now that the pet anchor exists, reapply only
	-- its default; saved party coordinates must never be reset or moved.
	local saved = C.Root().pos
	if type(saved) ~= "table" or not saved.party then
		for i = 1, table.getn(C.movers) do
			if C.movers[i].key == "party" then
				C.ApplyPos(C.movers[i])
				break
			end
		end
	end
	local driver = CreateFrame("Frame", "ArcanePetBarDriver")
	driver:SetScript("OnUpdate", function()
		if S.broken or not db.enabled then return end
		local dt = arg1 or 0
		if dt > 0.1 then dt = 0.1 end
		local ok, err = pcall(Step, dt, GetTime())
		if not ok then
			S.broken = true
			db.enabled = false
			Apply()
			db.enabled = true
			C.Print(C.L("the pet bar stopped after an error: ") .. tostring(err))
		end
	end)
	Apply()
end)

C.OnWorld(function() S.readAt = 0 end)

C.RegisterPart({
	key = "pets", name = "Pet bar",
	note = "Borderless pet icons grouped by summon in staggered rows beneath your frame. Drag them together in Move frames; pet actions, autocast, counts and skill damage remain unchanged.",
	get = function() return db and db.enabled end,
	set = function(on)
		if db then
			db.enabled = on and true or false
			S.broken = false
			Apply()
		end
	end,
	getScale = function() return db and db.scale or 1 end,
	setScale = function(v)
		if db then
			db.scale = v
			C.SetPartScale(root, v)
		end
	end,
})
