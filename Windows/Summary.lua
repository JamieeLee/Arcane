-- Arcane UI: the run's summary.
-- When a run ends (won, fallen or left), a gold-railed panel fades in at the left of the screen
-- with what the run came to: its time, your level, the kills, elites, guardians and bosses slain,
-- the damage you dealt (and a second) and took, the gold earned and the caches opened. The
-- numbers count up as it opens. It stays clear of the game's own end screen and its buttons, and
-- goes when you close it, keep fighting in endless or start the next run. Move frames moves it.

local C = Arcane
local DEFAULTS = { enabled = true, scale = 1 }
local W, ROW_H, HEAD_H = 270, 20, 64
local COUNT_UP = 1.2
-- each line: its label, and how the game's end line gives it
local ROWS = {
	{ label = "Survived", field = "t", clock = true },
	{ label = "Level", field = "lvl" },
	{ label = "Kills", field = "kills" },
	{ label = "Elites slain", field = "elites" },
	{ label = "Guardians slain", field = "guardians" },
	{ label = "Bosses slain", field = "bosses" },
	{ label = "Damage dealt", field = "dmg" },
	{ label = "Damage a second", field = "dps" },
	{ label = "Damage taken", field = "taken" },
	{ label = "Gold earned", field = "gold" },
	{ label = "Caches opened", field = "chests" },
}
local RESULTS = {
	victory = { text = "Victory!", color = { 1, 0.84, 0.3 } },
	defeat = { text = "You have fallen", color = { 1, 0.36, 0.26 } },
	left = { text = "You left the run", color = { 0.8, 0.8, 0.85 } },
}

local db
local root
local S = { summaryKey = nil, result = nil, openedAt = nil, alpha = 0, values = {}, closed = false, broken = false, lastPhase = nil, runActive = false }

local function Value(row, v, k)
	if type(v) ~= "number" then return "-" end
	if row.clock then return C.Clock(v * k) end
	local n = math.floor(v * k + 0.5)
	if n >= 100000 then return C.Short(n) end
	return C.Commas(n)
end

-- the game's end line as numbers (and damage a second from the damage and the time)
local function Read(e)
	local out = {}
	for i = 1, table.getn(ROWS) do out[ROWS[i].field] = tonumber(e[ROWS[i].field]) end
	if out.dmg and out.t and out.t > 0 then out.dps = out.dmg / out.t end
	return out
end

local function Fill(e)
	local res = RESULTS[tostring(e.result)] or { text = "Run over", color = { 0.9, 0.9, 0.9 } }
	C.LText(root.title, res.text)
	root.title:SetTextColor(res.color[1], res.color[2], res.color[3])
	C.SetText(root.hero, type(e.hero) == "string" and e.hero or "")
	S.values = Read(e)
end

-- The result label repeats (for example, "left" can happen every run), so identify
-- an ending by the actual snapshot rather than by its outcome alone.
local function SummaryKey(e)
	return table.concat({
		tostring(e.result), tostring(e.t), tostring(e.lvl), tostring(e.kills),
		tostring(e.elites), tostring(e.guardians), tostring(e.bosses),
		tostring(e.dmg), tostring(e.taken), tostring(e.gold),
		tostring(e.chests), tostring(e.magnets), tostring(e.endl), tostring(e.hero),
	}, "\001")
end

local function Show(e, now)
	Fill(e)
	S.openedAt, S.countedUp = now, false
	S.closed = false
	C.Vis(root, true)
end

local function Close()
	S.closed = true
end

local function Step(dt, now)
	local phase = C.RunPhase()
	-- AZSEND replaces AZS_END before the addon event is delivered. Observe
	-- reference/stamp changes too, for initial load, missed events and
	-- same-timestamp publications. Only old clients without this table
	-- require the bounded getter fallback.
	local published = type(AZS_END) == "table"
	if S.summaryDirty or S.endTable ~= AZS_END or S.endStamp ~= AZS_END_UPDATED
		or phase ~= S.lastPhase or (not published and (not S.summaryAt or now >= S.summaryAt)) then
		S.summaryDirty, S.endTable, S.endStamp = false, AZS_END, AZS_END_UPDATED
		S.summaryAt = now + 0.2
		local e
		if published then
			if AZS_END.result then e = AZS_END end
		else
			e = C.Call(AZS_GetRunSummary)
		end
		S.nativeSummary = type(e) == "table" and e or nil
		S.nativeKey = S.nativeSummary and SummaryKey(S.nativeSummary) or nil
	end
	local e = S.nativeSummary

	-- The summary API can retain the previous end result while a new run is underway.
	-- Track the run lifecycle too: the result label alone is not unique.
	if phase == "playing" and S.lastPhase == "ready" then
		S.runActive = true
		S.closed = true
	end

	local key = S.nativeKey
	if S.runActive then
		-- Wait for this run's own end state and a changed summary snapshot. This prevents
		-- stale data from reopening during play and permits repeated identical outcomes.
		if e and key ~= S.summaryKey and (phase == nil or phase == "dead" or phase == "victory") then
			S.summaryKey = key
			S.result = tostring(e.result)
			S.endT = tonumber(e.t)
			S.runActive = false
			Show(e, now)
		end
	elseif e and (S.summaryKey == nil or tostring(e.result) ~= S.result) then
		-- Also support loading the addon while already outside a run with a summary ready, and
		-- another ending of the same run (your friends win after you fell). In co-op the run goes
		-- on after you fall and the game's end line keeps counting: that is still the same ending,
		-- so the summary keeps the numbers it opened with (no flicker) and stays closed once closed.
		S.summaryKey = key
		S.result = tostring(e.result)
		S.endT = tonumber(e.t)
		Show(e, now)
	end
	S.lastPhase = phase

	-- fighting on past a victory (endless): the summary steps aside
	if S.result == "victory" and not S.closed and S.endT then
		local t = tonumber(C.Call(AZS_GetRunTime))
		if t and t > S.endT + 3 then S.closed = true end
	end
	local want = (S.summaryKey and not S.closed) and 1 or 0
	S.alpha = C.Toward(S.alpha, want, want > 0 and 6 or 9, dt)
	if S.alpha < 0.01 then
		C.Vis(root, false)
		return
	end
	C.Vis(root, true)
	C.Alpha(root, S.alpha)
	if not S.countedUp then
		local k = C.Smooth(((now - (S.openedAt or now)) / COUNT_UP))
		for i = 1, table.getn(ROWS) do
			local row = ROWS[i]
			C.SetText(root.rows[i].value, Value(row, S.values[row.field], k))
		end
		S.countedUp = k == 1
	end
end

local function Build()
	root = CreateFrame("Frame", "ArcaneSummary", UIParent)
	root:SetWidth(W)
	root:SetHeight(HEAD_H + table.getn(ROWS) * ROW_H + 16)
	root:SetFrameStrata("DIALOG")
	C.SetPartScale(root, db.scale)
	root:EnableMouse(true)
	root.deco = C.Panel(root, false)
	C.PanelTheme(root.deco, C.Pal())
	root.title = C.Text(root, C.TITLE_FONT, 22, "OUTLINE", "CENTER", W - 40)
	root.title:SetPoint("TOP", root, "TOP", 0, -12)
	root.hero = C.Text(root, C.FONT, 11, "OUTLINE", "CENTER", W - 40)
	root.hero:SetPoint("TOP", root.title, "BOTTOM", 0, -4)
	root.hero:SetTextColor(0.75, 0.75, 0.8)
	root.rows = {}
	for i = 1, table.getn(ROWS) do
		local y = -HEAD_H - (i - 1) * ROW_H
		local r = {}
		if math.mod(i, 2) == 0 then
			r.band = C.Tex(root, "BORDER", C.FLAT)
			r.band:SetPoint("TOPLEFT", root, "TOPLEFT", 12, y + 2)
			r.band:SetPoint("TOPRIGHT", root, "TOPRIGHT", -12, y + 2)
			r.band:SetHeight(ROW_H)
			r.band:SetVertexColor(1, 1, 1, 0.04)
		end
		r.label = C.Text(root, C.FONT, 12, "OUTLINE", "LEFT", 150)
		r.label:SetPoint("TOPLEFT", root, "TOPLEFT", 18, y)
		r.label:SetTextColor(0.85, 0.82, 0.74)
		C.LText(r.label, ROWS[i].label)
		r.value = C.Text(root, C.FONT, 12, "OUTLINE", "RIGHT", 100)
		r.value:SetPoint("TOPRIGHT", root, "TOPRIGHT", -18, y)
		r.value:SetTextColor(1, 1, 1)
		root.rows[i] = r
	end
	local close = C.Button(root, 20, 20, "x", Close)
	close:SetPoint("TOPRIGHT", root, "TOPRIGHT", -8, -8)
	root.close = close
	C.Vis(root, false)
	-- at the left, below the party frames, clear of the game's end screen in the middle
	C.Movable(root, "summary", "Run summary", function(f)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -300)
	end)
	if type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
end

local function Apply()
	S.summaryDirty = true
	if not db.enabled then
		S.alpha = 0
		C.Vis(root, false)
	end
end

C.OnInit(function()
	db = C.DB("summary", DEFAULTS)
	Build()
	local driver = CreateFrame("Frame", "ArcaneSummaryDriver")
	driver:RegisterEvent("CHAT_MSG_ADDON")
	driver:SetScript("OnEvent", function()
		if arg1 == "AZSEND" or arg1 == "AZSZONE" then S.summaryDirty = true end
	end)
	driver:SetScript("OnUpdate", function()
		if S.broken or not db.enabled then return end
		local dt = arg1 or 0
		if dt > 0.1 then dt = 0.1 end
		local ok, err = pcall(Step, dt, GetTime())
		if not ok then
			S.broken = true
			C.Vis(root, false)
			C.Print(C.L("the run summary stopped after an error: ") .. tostring(err))
		end
	end)
	Apply()
end)

C.OnWorld(function()
	S.summaryDirty = true
	if root and type(AZS_SetOnTopOfScreens) == "function" then pcall(AZS_SetOnTopOfScreens, root, true) end
end)

C.RegisterPart({
	key = "summary", name = "Run summary",
	note = "When a run ends: your time, level, kills, elites, guardians and bosses slain, damage dealt and taken, gold and caches on one panel beside the game's end screen.",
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
