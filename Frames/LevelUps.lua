-- Arcane UI: stored level-ups.
-- With the game's Store Level-Ups setting on, a level gained doesn't stop the fight: it waits.
-- While some wait, a class-accented "Level Up!" button glows over the skill bar with how many there
-- are; a new one makes it pulse. Click it and the game offers them, one after another, as its own
-- button does. While this part is on, the game's button is hidden; off, it comes back.

local C = Arcane
local DEFAULTS = { enabled = true, scale = 1 }
local W, H = 180, 30

local db
local root
local S = { alpha = 0, n = 0, pop = nil, takeClock = 0, broken = false, stamp = -1, bindingLangStamp = -1 }

-- The Arcane switch controls the same preference as the game's own Options page.
-- nil means this client does not expose the setting API, so keep the saved fallback.
local function NativeStoring()
	if type(AZS_IsStoringLevels) ~= "function" then return nil end
	local value = C.Call(AZS_IsStoringLevels)
	if type(value) == "boolean" then return value end
	if type(value) == "number" then return value ~= 0 end
	return nil
end

local function Waiting()
	if type(AZS_GetStoredLevels) ~= "function" then return 0 end
	local n = tonumber(C.Call(AZS_GetStoredLevels)) or 0
	if n > 0 and NativeStoring() == false then n = 0 end
	return n
end

-- Azeroth Survivors exposes Open Level-Ups as the native AZS_OPENLEVELS
-- binding action (Y by default). Read the live binding, never assign it.
local function RefreshKeyHint()
	if not root or not root.keyHint then return end
	local key, alternate = C.Call(GetBindingKey, "AZS_OPENLEVELS")
	if type(key) ~= "string" or key == "" then key = alternate end
	if type(key) ~= "string" or key == "" then key = nil end
	if S.binding == key and S.bindingLangStamp == C.langStamp then return end
	S.binding, S.bindingLangStamp = key, C.langStamp
	local hint = root.keyHint
	C.SetText(hint, key and C.F("Press {1}", key) or "")
	C.Vis(hint, key ~= nil)
	if not key then return end
	-- Fit the actual binding; modifier combinations may need two small lines.
	local size = 9
	C.SetFace(hint, C.FONT, size, "OUTLINE")
	if (hint:GetStringWidth() or 0) > 49 then
		C.SetText(hint, C.L("Press") .. "\n" .. key)
		while size > 6 and (hint:GetStringWidth() or 0) > 49 do
			size = size - 0.5
			C.SetFace(hint, C.FONT, size, "OUTLINE")
		end
	end
end

local function Open()
	if type(AZS_OpenStoredLevels) == "function" and S.n > 0 then
		C.Call(AZS_OpenStoredLevels)
		S.readAt = nil
		if GameTooltip then GameTooltip:Hide() end
	end
end

local function ShowTip()
	if not GameTooltip or C.unlocked then return end
	GameTooltip:SetOwner(root, "ANCHOR_TOP")
	GameTooltip:AddLine(C.L("Level Up!"), 0.98, 0.85, 0.52)
	GameTooltip:AddLine(C.F("{1} level-ups wait. Click to pick their cards.", S.n), 1, 1, 1, 1)
	C.ShowTip()
end

local function Theme(pal)
	C.PanelTheme(root.deco, pal)
	-- Match the action panel: metallic gold rails, and its exact class gem
	-- palette on the four corner diamonds (Hunter uses the muted dark green).
	local styles = C.BarStyles
	local suffix = styles and styles.BookClassSuffix and styles.BookClassSuffix()
	local theme = suffix and C.BarStyleData and C.BarStyleData[string.lower(suffix)]
	local bronze = { C.PanelMetal(pal) }
	local jewel = theme and (theme.jewel or theme.gem) or bronze
	local metal = root.deco.metal
	-- The shared panel contains four straight rails, then four corner
	-- segment/diamond pairs. Only the decorative diamonds get class tint;
	-- the separate red stored-count gem below is not part of this array.
	for i = 1, 4 do
		metal[i]:SetVertexColor(bronze[1], bronze[2], bronze[3], 1)
	end
	for i = 5, table.getn(metal), 2 do
		metal[i]:SetVertexColor(bronze[1], bronze[2], bronze[3], 1)
		metal[i + 1]:SetVertexColor(jewel[1], jewel[2], jewel[3], 1)
	end
	local g, t = pal.glow, pal.title
	root.glow:SetVertexColor(g[1], g[2], g[3])
	root.label:SetTextColor(t[1], t[2], t[3])
	root.keyHint:SetTextColor(t[1], t[2], t[3])
end

local function Step(dt, now)
	-- The native getter is just the published run's sl field. Watch that
	-- count (including same-stamp replacements) without entering the game
	-- API on every render; older clients retain the bounded fallback.
	local run = AZS_RUN
	local stored = type(run) == "table" and tonumber(run.sl) or nil
	if stored ~= nil then
		S.readAt = nil
		if stored ~= S.n then
			if stored > S.n then S.pop = now end
			S.n = stored
		end
	elseif not S.readAt or now >= S.readAt then
		local n = Waiting()
		if n > S.n then S.pop = now end -- one more: it pulses
		S.n, S.readAt = n, now + 1 / 30 - 0.00001
	end
	local n = S.n
	local want = (n > 0) and (1 - C.cardsFade) or 0
	S.alpha = C.Toward(S.alpha, want, 8, dt)
	if S.alpha < 0.01 then
		C.Vis(root, false)
		return
	end
	C.Vis(root, true)
	C.Alpha(root, S.alpha)
	local pal = C.BasePal()
	if S.stamp ~= C.palStamp then
		S.stamp = C.palStamp
		Theme(pal)
	end
	if S.countShown ~= n then
		S.countShown = n
		C.SetText(root.count, tostring(n))
	end
	-- a slow breath of light, and a bright pulse when one more comes
	local pop = 0
	if S.pop then
		local age = now - S.pop
		pop = C.Smooth(age / 0.08) * (1 - C.Smooth((age - 0.08) / 0.7))
		if age > 0.8 then S.pop = nil end
	end
	local breath = 0.5 + 0.5 * math.sin(now * 2.4)
	C.Alpha(root.glow, 0.35 + 0.25 * breath + 0.4 * pop)
	C.Size(root.glow, W * (1.35 + 0.25 * pop), H * (2.6 + 0.6 * pop))
	C.Alpha(root.gemGlow, 0.5 + 0.5 * pop)
	S.takeClock = S.takeClock - dt
	if S.takeClock <= 0 then
		S.takeClock = 2
		C.TakeHud("levels")
	end
end

local function Apply()
	S.readAt = nil
	if db.enabled then
		C.TakeHud("levels")
	else
		C.ReleaseHud("levels")
		C.Vis(root, false)
		S.alpha = 0
	end
end

-- Keep the Arcane hub checkbox and the native Options checkbox in lockstep.
local function SyncStoring(refreshHub)
	if not db then return end
	local actual = NativeStoring()
	if actual == nil or actual == db.enabled then return end
	db.enabled = actual
	if actual then S.broken = false end
	Apply()
	if refreshHub and C.RefreshHub then C.RefreshHub() end
end

local function SetStoring(on)
	local requested = on and true or false
	if type(AZS_SetStoringLevels) == "function" then
		C.Call(AZS_SetStoringLevels, requested)
		local actual = NativeStoring()
		if actual ~= nil then requested = actual end
	end
	db.enabled = requested
	S.broken = false
	Apply()
end

C.OnInit(function()
	db = C.DB("levelups", DEFAULTS)
	-- One-time correction for the old screen/slot-centered position. Do
	-- not reset the rest of the HUD or discard subsequent custom moves.
	if db.anchorRevision ~= 2 then
		local saved = C.Root()
		if type(saved.pos) == "table" then saved.pos.levelups = nil end
		db.anchorRevision = 2
	end
	local actual = NativeStoring()
	if actual ~= nil then db.enabled = actual end
	root = CreateFrame("Button", "ArcaneLevelUps", UIParent)
	root:SetWidth(W)
	root:SetHeight(H)
	root:SetFrameStrata("MEDIUM")
	C.SetPartScale(root, db.scale)
	root:EnableMouse(true)
	root.glow = C.Tex(root, "BACKGROUND", C.ART .. "Glow", "ADD")
	root.glow:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.glow:SetVertexColor(1, 0.72, 0.22)
	root.deco = C.Panel(root, false)
	root.label = C.Text(root, C.FONT, 14, "OUTLINE", "CENTER", 80)
	root.label:SetPoint("CENTER", root, "CENTER", 0, 0)
	root.label:SetTextColor(0.98, 0.85, 0.52)
	C.LText(root.label, "Level Up!")
	-- how many wait, on a red gem at the right end
	root.gemGlow = C.Tex(root, "ARTWORK", C.ART .. "Glow", "ADD")
	root.gemGlow:SetWidth(40)
	root.gemGlow:SetHeight(40)
	root.gemGlow:SetPoint("CENTER", root, "RIGHT", -18, 0)
	root.gemGlow:SetVertexColor(1, 0.4, 0.15)
	root.gem = C.Tex(root, "OVERLAY", C.ART .. "Gem")
	root.gem:SetWidth(26)
	root.gem:SetHeight(26)
	root.gem:SetPoint("CENTER", root, "RIGHT", -18, 0)
	root.gem:SetVertexColor(1, 0.3, 0.2)
	local top = CreateFrame("Frame", nil, root)
	top:SetAllPoints(root)
	top:SetFrameLevel(root:GetFrameLevel() + 2)
	root.count = C.Text(top, C.FONT, 12, "OUTLINE", "CENTER", 24)
	root.count:SetPoint("CENTER", root, "RIGHT", -18, 0)
	root.keyHint = C.Text(top, C.FONT, 9, "OUTLINE", "CENTER", 49)
	root.keyHint:SetHeight(H - 4)
	root.keyHint:SetPoint("LEFT", root, "LEFT", 2, 0)
	C.Vis(root.keyHint, false)
	RefreshKeyHint()
	root:SetScript("OnClick", Open)
	root:SetScript("OnEnter", ShowTip)
	root:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	C.Vis(root, false)
	C.Movable(root, "levelups", "Stored level-ups", function(f)
		f:ClearAllPoints()
		local jewel = ArcaneBar and ArcaneBar.deco and ArcaneBar.deco.classGems
			and ArcaneBar.deco.classGems[1]
		if jewel then
			-- The decorative rail is asymmetric: the tally widens it to
			-- the right and the emblem can inset its left edge. Follow the
			-- actual top-center jewel through both layout changes.
			f:SetPoint("BOTTOM", jewel, "CENTER", 0, 24)
		elseif ArcaneBar then
			f:SetPoint("BOTTOM", ArcaneBar, "TOP", 0, 22)
		else
			f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 118)
		end
	end)
	-- Native Options changes need a periodic sync, not an API read every
	-- rendered frame. The button's glow/animation stays frame-driven.
	C.Poll.Add("levelups.storing", 0.20, function()
		SyncStoring(true)
		if db.enabled then RefreshKeyHint() end
	end, true)
	local driver = CreateFrame("Frame", "ArcaneLevelUpsDriver")
	driver:SetScript("OnUpdate", function()
		if S.broken then return end
		if not db.enabled then return end
		local dt = arg1 or 0
		if dt > 0.1 then dt = 0.1 end
		local ok, err = pcall(Step, dt, GetTime())
		if not ok then
			S.broken = true
			db.enabled = false
			Apply()
			db.enabled = true
			C.Print(C.L("the level-up button stopped after an error, so the game's own is back: ") .. tostring(err))
		end
	end)
	Apply()
end)

C.OnWorld(function()
	S.readAt = nil
	if db and db.enabled then C.TakeHud("levels") end
end)

C.OnLogout(function()
	if db then C.ReleaseHud("levels") end
end)

C.RegisterPart({
	key = "levelups", name = "Stored level-ups",
	note = "Turns the game's Store Level-Ups setting on or off. When on: a glowing Level Up! button over the skill bar shows how many wait. Click it to pick their cards. Replaces the game's button.",
	get = function()
		if not db then return false end
		SyncStoring()
		return db.enabled
	end,
	set = function(on)
		if db then SetStoring(on) end
	end,
	getScale = function() return db and db.scale or 1 end,
	setScale = function(v)
		if db then
			db.scale = v
			C.SetPartScale(root, v)
		end
	end,
})
