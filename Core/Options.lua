-- Shared buttons and the main Arcane options hub.
local C = Arcane

------------------------------------------------------------------------ the options hub
local hub, RefreshHub

-- Settings dialogs are always draggable, independently of HUD move mode.
function C.MakeSettingsMovable(frame, onStop)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:SetToplevel(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function() frame:StartMoving() end)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		if onStop then onStop() end
	end)
end

-- A settings window opened from the hub is a sibling of the hub under UIParent.
-- Give the whole child window a higher frame level: otherwise the hub's direct
-- FontStrings can draw over the child's title even while its child controls draw
-- above the hub. Keep the same DIALOG strata so it stays below true fullscreen
-- dialogs (such as the game's level-up cards).
function C.AboveHub(frame)
	if not frame then return end
	frame:SetFrameStrata("DIALOG")
	local level = UIParent:GetFrameLevel() + 10
	if hub then level = math.max(level, hub:GetFrameLevel() + 10) end
	frame:SetFrameLevel(level)
end

local function HubText(parent, size, r, g, b)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	C.SetFace(fs, C.FONT, size)
	fs:SetTextColor(r, g, b)
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetShadowOffset(1, -1)
	return fs
end

local function PaintButton(button)
	if button.selected then
		button:SetBackdropColor(0.50, 0.38, 0.07, 1)
		button:SetBackdropBorderColor(0.91, 0.70, 0.30, 1)
	elseif button.hot then
		button:SetBackdropColor(0.24, 0.24, 0.28, 1)
		button:SetBackdropBorderColor(0.65, 0.65, 0.7, 1)
	else
		button:SetBackdropColor(0.13, 0.13, 0.16, 1)
		button:SetBackdropBorderColor(0.32, 0.32, 0.36, 1)
	end
end

function C.Button(parent, width, height, label, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetWidth(width)
	button:SetHeight(height)
	button:EnableMouse(true)
	button:SetBackdrop({ bgFile = C.FLAT, edgeFile = C.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	button.text = HubText(button, 11, 1, 1, 1)
	button.text:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.text:SetText(label or "")
	button.hot, button.selected = false, false
	button:SetScript("OnEnter", function()
		button.hot = true
		PaintButton(button)
	end)
	button:SetScript("OnLeave", function()
		button.hot = false
		PaintButton(button)
	end)
	button:SetScript("OnClick", onClick)
	PaintButton(button)
	return button
end

local function PartRow(parent, x, y, info)
	local row = CreateFrame("Button", nil, parent)
	row:SetWidth(200)
	row:SetHeight(20)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	row:EnableMouse(true)
	local edge = row:CreateTexture(nil, "BORDER")
	edge:SetTexture(C.FLAT)
	edge:SetVertexColor(0.38, 0.38, 0.42, 1)
	edge:SetWidth(14)
	edge:SetHeight(14)
	edge:SetPoint("LEFT", row, "LEFT", 0, 0)
	local box = row:CreateTexture(nil, "ARTWORK")
	box:SetTexture(C.FLAT)
	box:SetVertexColor(0.06, 0.06, 0.08, 1)
	box:SetPoint("TOPLEFT", edge, "TOPLEFT", 1, -1)
	box:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -1, 1)
	row.mark = row:CreateTexture(nil, "OVERLAY")
	row.mark:SetTexture(C.FLAT)
	row.mark:SetVertexColor(0.91, 0.70, 0.30, 1)
	row.mark:SetPoint("TOPLEFT", edge, "TOPLEFT", 3, -3)
	row.mark:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -3, 3)
	row.label = HubText(row, 12, 0.92, 0.92, 0.92)
	row.label:SetPoint("LEFT", edge, "RIGHT", 8, 0)
	C.LText(row.label, info.name)
	row:SetScript("OnEnter", function()
		row.label:SetTextColor(0.98, 0.85, 0.52)
		if GameTooltip and info.note then
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			GameTooltip:AddLine(C.L(info.name), 0.98, 0.85, 0.52)
			GameTooltip:AddLine(C.L(info.note), 1, 1, 1, 1)
			C.ShowTip()
		end
	end)
	row:SetScript("OnLeave", function()
		row.label:SetTextColor(0.92, 0.92, 0.92)
		if GameTooltip then GameTooltip:Hide() end
	end)
	if info.scaleOnly then
		-- A size-only row is not a theme/feature toggle.
		edge:Hide(); box:Hide(); row.mark:Hide()
		row.label:ClearAllPoints()
		row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
	else
		row:SetScript("OnClick", function()
			info.set(not info.get())
			RefreshHub()
		end)
	end
	row.info = info
	if info.getScale and not info.hideScale then
		row.less = C.Button(parent, 22, 20, "-", function()
			info.setScale(C.Clamp(math.floor((info.getScale() - 0.05) * 20 + 0.5) / 20, 0.5, 1.8))
			RefreshHub()
		end)
		row.less:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 206, y)
		row.size = HubText(parent, 11, 1, 1, 1)
		row.size:SetPoint("LEFT", row.less, "RIGHT", 0, 0)
		row.size:SetWidth(46)
		row.size:SetJustifyH("CENTER")
		row.more = C.Button(parent, 22, 20, "+", function()
			info.setScale(C.Clamp(math.floor((info.getScale() + 0.05) * 20 + 0.5) / 20, 0.5, 1.8))
			RefreshHub()
		end)
		row.more:SetPoint("LEFT", row.less, "RIGHT", 46, 0)
	end
	return row
end

RefreshHub = function()
	if not hub then return end
	for i = 1, table.getn(hub.rows) do
		local row = hub.rows[i]
		if not row.info.scaleOnly then
			if row.info.get() then row.mark:Show() else row.mark:Hide() end
		end
		if row.size then
			row.size:SetText(string.format("%d%%", math.floor((row.info.getScale() or 1) * 100 + 0.5)))
		end
	end
	hub.move.selected = C.unlocked
	C.LText(hub.move.text, C.unlocked and "Lock frames" or "Move frames")
	PaintButton(hub.move)
	hub.calm.selected = ArcaneDB and ArcaneDB.calm and true or false
	PaintButton(hub.calm)
	local locked = ArcaneDB and ArcaneDB.lockWindows and true or false
	hub.lock.selected = locked
	C.LText(hub.lock.text, locked and "Meter and luck windows: resizing locked" or "Meter and luck windows: resizing enabled")
	PaintButton(hub.lock)
	C.SetText(hub.lang.text, C.F("Language: {1}", C.LangName(C.lang)))

	hub.lang.selected = hub.langMenu:IsShown()
	PaintButton(hub.lang)
	for i = 1, table.getn(hub.langMenu.items) do
		local b = hub.langMenu.items[i]
		b.selected = b.code == C.lang
		PaintButton(b)
	end
end
C.RefreshHub = function() RefreshHub() end

-- The hub owns layout, never part state. All registered parts stay visible.
local HUB_W, COL_W = 638, 312
local GROUPS = {
	{
		{ "Combat", { "timer", "bosses", "skulls", "numbers", "hurt", "runBanners", "errors" } },
		{ "Player & party", { "player", "party", "downed", "bar", "pets", "levelups", "tally" } },
	},
	{
		{ "Minimap", { "minimap", "clock", "button", "chests", "lairs" } },
		{ "Windows & tools", { "meter", "stats", "luck", "character", "chat", "summary", "loot", "fps" } },
	},
}

local function Divider(o, y)
	local line = o:CreateTexture(nil, "ARTWORK")
	line:SetTexture(C.FLAT)
	line:SetVertexColor(1, 1, 1, 0.10)
	line:SetWidth(HUB_W - 28)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", o, "TOPLEFT", 14, y)
end

-- Use the client's real graphics controls, never a second saved copy or a
-- recurring write. Off preserves the existing detail setting; the other
-- three positions select a detail level and enable spell effects.
local EFFECT_LEVELS = { "Off", "Low", "Medium", "High" }
local function ReadEffects()
	if type(GetCVar) ~= "function" or type(SetCVar) ~= "function" then return nil end
	local ok, off = pcall(GetCVar, "noSpellEffects")
	local valid, detail = pcall(GetCVar, "spellEffectLevel")
	off, detail = tonumber(off), tonumber(detail)
	if not ok or not valid or (off ~= 0 and off ~= 1)
		or (detail ~= 0 and detail ~= 1 and detail ~= 2) then return nil end
	return off, detail
end

local function RefreshEffects(o)
	local off, detail = ReadEffects()
	local slider = o.effects
	slider.available = off ~= nil
	slider:EnableMouse(slider.available)
	slider:SetAlpha(slider.available and 1 or 0.45)
	slider.syncing = true
	if slider.available then
		slider:SetValue(off == 1 and 0 or detail + 1)
		C.LText(o.effectStatus, EFFECT_LEVELS[slider:GetValue() + 1])
	else
		C.LText(o.effectStatus, "Unavailable")
	end
	slider.syncing = false
end

local function BuildEffects(o)
	local label = HubText(o, 12, 0.92, 0.92, 0.92)
	label:SetPoint("TOPLEFT", o, "TOPLEFT", 14, -78)
	C.LText(label, "Spell effects")
	o.effectStatus = HubText(o, 10, 0.91, 0.70, 0.30)
	o.effectStatus:SetPoint("LEFT", label, "RIGHT", 10, 0)

	local slider = CreateFrame("Slider", "ArcaneSpellEffectsSlider", o)
	o.effects = slider
	slider:SetPoint("TOPLEFT", o, "TOPLEFT", 306, -73)
	slider:SetWidth(290)
	slider:SetHeight(18)
	slider:SetOrientation("HORIZONTAL")
	slider:SetMinMaxValues(0, 3)
	slider:SetValueStep(1)
	local track = slider:CreateTexture(nil, "BACKGROUND")
	track:SetTexture(C.FLAT)
	track:SetVertexColor(0.29, 0.27, 0.22, 1)
	track:SetPoint("LEFT", slider, "LEFT", 0, 0)
	track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
	track:SetHeight(4)
	local thumb = slider:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture(C.FLAT)
	thumb:SetVertexColor(0.91, 0.70, 0.30, 1)
	thumb:SetWidth(12)
	thumb:SetHeight(16)
	slider:SetThumbTexture(thumb)
	for i = 1, 4 do
		local mark = HubText(o, 10, 0.72, 0.72, 0.75)
		mark:SetWidth(64)
		mark:SetJustifyH("CENTER")
		mark:SetPoint("TOP", slider, "BOTTOMLEFT", (i - 1) * 290 / 3, 1)
		C.LText(mark, EFFECT_LEVELS[i])
	end
	slider:SetScript("OnValueChanged", function()
		if slider.syncing or not slider.available then return end
		local off, detail = ReadEffects()
		if off == nil then RefreshEffects(o); return end
		local level = math.floor(slider:GetValue() + 0.5)
		local ok = true
		if level == 0 then
			if off ~= 1 then ok = pcall(SetCVar, "noSpellEffects", "1") end
		else
			if detail ~= level - 1 then ok = pcall(SetCVar, "spellEffectLevel", tostring(level - 1)) end
			if ok and off ~= 0 then ok = pcall(SetCVar, "noSpellEffects", "0") end
		end
		-- Read back the authoritative setting, including rejected writes.
		RefreshEffects(o)
		if not ok or not slider.available or slider:GetValue() ~= level then
			C.Print(C.L("Spell effects setting could not be applied."))
		end
	end)
end

local function BuildHub()
	local o = CreateFrame("Frame", "ArcaneOptions", UIParent)
	hub = o
	o:SetWidth(HUB_W)
	o:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
	o:SetFrameStrata("DIALOG")
	o:SetBackdrop({ bgFile = C.FLAT, edgeFile = C.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	o:SetBackdropColor(0.05, 0.05, 0.07, 0.96)
	o:SetBackdropBorderColor(0, 0, 0, 1)
	C.MakeSettingsMovable(o)
	o:Hide()
	if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ArcaneOptions") end

	local title = HubText(o, 18, 1, 0.82, 0.25)
	C.SetFace(title, C.TITLE_FONT, 20)
	title:SetPoint("TOPLEFT", o, "TOPLEFT", 14, -12)
	title:SetText("Arcane UI")
	local version = HubText(o, 10, 0.55, 0.55, 0.6)
	version:SetPoint("LEFT", title, "RIGHT", 8, -2)
	version:SetText("v" .. C.VERSION)
	local close = C.Button(o, 22, 22, "x", function() o:Hide() end)
	close:SetPoint("TOPRIGHT", o, "TOPRIGHT", -10, -10)

	o.rows = {}
	local byKey = {}
	for i = 1, table.getn(C.parts) do
		local info = C.parts[i]
		byKey[info.key] = info
	end
	local function AddRow(key, x, y)
		local info = byKey[key]
		if not info then error("Missing or duplicate Arcane settings part: " .. key) end
		table.insert(o.rows, PartRow(o, x, y, info))
		byKey[key] = nil
	end
	AddRow("uiScale", 14, -44)
	AddRow("hudSize", 14 + COL_W, -44)
	BuildEffects(o)
	Divider(o, -112)

	local bottom = -122
	for col = 1, table.getn(GROUPS) do
		local x, y = 14 + (col - 1) * COL_W, -122
		for g = 1, table.getn(GROUPS[col]) do
			local group = GROUPS[col][g]
			local head = HubText(o, 11, 0.91, 0.70, 0.30)
			head:SetPoint("TOPLEFT", o, "TOPLEFT", x, y)
			C.LText(head, group[1])
			local size = HubText(o, 10, 0.6, 0.6, 0.65)
			size:SetPoint("TOPLEFT", o, "TOPLEFT", x + 232, y)
			C.LText(size, "SIZE")
			y = y - 18
			for i = 1, table.getn(group[2]) do
				AddRow(group[2][i], x, y)
				y = y - 22
			end
			y = y - 8
		end
		bottom = math.min(bottom, y)
	end
	-- Registration and layout are an explicit contract; the runtime audit
	-- also checks this so new parts cannot accidentally disappear.
	if next(byKey) then error("Arcane settings layout is missing a registered part") end
	Divider(o, bottom + 2)
	local y = bottom - 8

	local timerButton = C.Button(o, 148, 24, "", function()
		if C.timerOptions then C.timerOptions() end
	end)
	C.LText(timerButton.text, "Boss timer settings")
	timerButton:SetPoint("TOPLEFT", o, "TOPLEFT", 14, y)
	local numbersButton = C.Button(o, 148, 24, "", function()
		if C.numberOptions then C.numberOptions() end
	end)
	C.LText(numbersButton.text, "Damage number settings")
	numbersButton:SetPoint("TOPLEFT", o, "TOPLEFT", 168, y)
	local nameplatesButton = C.Button(o, 148, 24, "", function()
		if C.ArcaneNameplatesToggleOptions then C.ArcaneNameplatesToggleOptions() end
	end)
	C.LText(nameplatesButton.text, "Nameplate settings")
	nameplatesButton:SetPoint("TOPLEFT", o, "TOPLEFT", 14 + COL_W, y)
	o.lang = C.Button(o, 148, 24, "", function()
		if o.langMenu:IsShown() then o.langMenu:Hide() else C.AboveHub(o.langMenu); o.langMenu:Show() end
		RefreshHub()
	end)
	o.lang:SetPoint("TOPLEFT", o, "TOPLEFT", 168 + COL_W, y)
	y = y - 30
	o.move = C.Button(o, 302, 24, "", function()
		C.SetUnlocked(not C.unlocked)
		RefreshHub()
	end)
	o.move:SetPoint("TOPLEFT", o, "TOPLEFT", 14, y)
	local reset = C.Button(o, 302, 24, "", function()
		C.ResetPositions()
		C.Print(C.L("frames are back in their places."))
	end)
	C.LText(reset.text, "Reset positions")
	reset:SetPoint("TOPLEFT", o, "TOPLEFT", 14 + COL_W, y)
	y = y - 30
	o.calm = C.Button(o, 302, 24, "", function()
		local root = C.Root()
		root.calm = not root.calm
		RefreshHub()
	end)
	C.LText(o.calm.text, "Calm mode: no flowing light in the bars")
	o.calm:SetPoint("TOPLEFT", o, "TOPLEFT", 14, y)
	o.lock = C.Button(o, 302, 24, "", function()
		local root = C.Root()
		root.lockWindows = not root.lockWindows
		RefreshHub()
	end)
	o.lock:SetPoint("TOPLEFT", o, "TOPLEFT", 14 + COL_W, y)
	o:SetHeight(-y + 38)
	C.SetPartScale(o, 1, false, true)

	-- The language picker is a real independent settings dialog, not a
	-- child of the hub that would be moved, scaled or closed with it.
	local menu = CreateFrame("Frame", "ArcaneLanguageMenu", UIParent)
	o.langMenu = menu
	local n = table.getn(C.LANG_LIST)
	local rows = math.ceil(n / 2)
	menu:SetWidth(298)
	menu:SetHeight(rows * 22 + 42)
	C.SetPartScale(menu, 1, false, true)
	menu:SetPoint("CENTER", UIParent, "CENTER", 120, 0)
	C.AboveHub(menu)
	menu:SetBackdrop({ bgFile = C.FLAT, edgeFile = C.FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	menu:SetBackdropColor(0.05, 0.05, 0.07, 0.98)
	menu:SetBackdropBorderColor(0.91, 0.70, 0.30, 0.8)
	C.MakeSettingsMovable(menu)
	menu:Hide()
	menu:SetScript("OnHide", RefreshHub)
	if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ArcaneLanguageMenu") end
	local heading = HubText(menu, 14, 1, 0.82, 0.25)
	heading:SetPoint("TOPLEFT", menu, "TOPLEFT", 10, -10)
	C.LText(heading, "Language")
	local closeMenu = C.Button(menu, 22, 22, "x", function() menu:Hide(); RefreshHub() end)
	closeMenu:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -8, -6)
	menu.items = {}
	for i = 1, n do
		local info = C.LANG_LIST[i]
		local b = C.Button(menu, 142, 20, info.name, function()
			C.SetLanguage(this.code, true)
			menu:Hide()
			RefreshHub()
		end)
		b.code = info.code
		if info.face then C.SetFace(b.text, C.FONT, 11, nil, info.face) end
		local col, row = math.mod(i - 1, 2), math.floor((i - 1) / 2)
		b:SetPoint("TOPLEFT", menu, "TOPLEFT", 4 + col * 148, -34 - row * 22)
		menu.items[i] = b
	end
	C.OnLanguage(RefreshHub)
end

function C.ToggleHub()
	if not hub then BuildHub() end
	if hub:IsShown() then
		hub:Hide()
	else
		RefreshEffects(hub)
		RefreshHub()
		hub:Show()
	end
end
