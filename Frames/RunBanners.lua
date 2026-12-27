-- Arcane UI: the game's separate run banner (the large red boss notice).
-- AZS publishes translated banner text independently of the legacy RaidBossEmoteFrame.
-- Use a native MessageFrame for stacking/fading; no Lua animation or encounter inference.
local C = Arcane
local DEFAULTS = { enabled = true, scale = 1 }
local db, frame, mover
local registered, owned, faulted = false, false, false
local function WasOwned()
	local saved = C.Root().hudWas
	return type(saved) == "table" and saved.banners == true
end

local function NativeShown()
	if type(AZS_IsHudShown) ~= "function" then return nil end
	local ok, value = pcall(AZS_IsHudShown, "banners")
	if not ok then return nil end
	if value == true or value == 1 then return true end
	if value == false or value == 0 then return false end
end

local function Supported()
	return type(AZS_RegisterBannerHandler) == "function"
		and type(AZS_UnregisterBannerHandler) == "function"
		and type(AZS_SetHudShown) == "function"
		and type(AZS_IsHudShown) == "function"
end

local function DefaultPosition(f)
	-- Separate the run banner from both stock warning feeds. Place the top
	-- about 46% down the screen, or below the native text's actual lower edge.
	local h = UIParent:GetHeight()
	local scale = f:GetScale()
	local y = h * .46
	-- Read geometry only: location/PvP messages retain their native rendering.
	local lanes = { "RaidWarningFrame", "RaidBossEmoteFrame", "ZoneTextFrame", "SubZoneTextFrame" }
	for i = 1, table.getn(lanes) do
		local native = getglobal(lanes[i])
		if native and type(native.GetBottom) == "function" and type(native.GetEffectiveScale) == "function" then
			local bottom = native:GetBottom()
			if bottom then
				local k = native:GetEffectiveScale() / UIParent:GetEffectiveScale()
				y = math.max(y, h - bottom * k + 16)
			end
		end
	end
	y = math.min(y, math.max(0, h - f:GetHeight() * scale - 12))
	f:ClearAllPoints()
	f:SetPoint("TOP", UIParent, "TOP", 0, -y / scale)
end

local function Scale()
	C.SetPartScale(frame, db.scale, false, true)
	C.ApplyPos(mover)
end

local function Release()
	owned = false
	C.ReleaseHud("banners")
	if frame then
		frame:Clear()
		frame:Hide()
		if mover then mover.box:Hide() end
	end
end

local function OnBanner(b)
	if not owned or faulted or type(b) ~= "table" or type(b.text) ~= "string" or b.text == "" then return end
	local function Draw()
		-- A location title may have appeared since world entry. Re-check its
		-- bounds only when a banner arrives, and never move a custom position.
		local positions = C.Root().pos
		if not C.unlocked and not (type(positions) == "table" and positions.runBanners) then
			DefaultPosition(frame)
		end
		local title = C.Pal().title
		-- Native localized wording is retained; embedded color escapes cannot
		-- override the Arcane text color requested for this feed.
		local line = string.gsub(b.text, "|c%x%x%x%x%x%x%x%x", "")
		line = string.gsub(line, "|r", "")
		frame:AddMessage(line, title[1], title[2], title[3], 1)
	end
	if not pcall(Draw) then
		-- Do not unregister while the game's callback list is being dispatched.
		-- Restore native visibility immediately, detach on the next sync.
		faulted = true
		Release()
	end
end

local function Detach()
	if registered and type(AZS_UnregisterBannerHandler) == "function" then
		local ok, result = pcall(AZS_UnregisterBannerHandler, OnBanner)
		if ok and result ~= false then registered = false end
	end
end

local function Sync()
	if not db or not frame then return end
	if not db.enabled or faulted or not Supported() then
		if owned or WasOwned() then Release() end
		Detach()
		return
	end
	local shown = NativeShown()
	if shown == nil then return end
	-- Respect a native preference that was already off; a persisted hudWas
	-- marker means Arcane was responsible for hiding it in the last session.
	local was = WasOwned()
	if not shown and not was then
		if owned then Release() end
		Detach()
		return
	end
	if not registered then
		local ok, result = pcall(AZS_RegisterBannerHandler, OnBanner)
		if not ok or result == false then
			if was then Release() end
			return
		end
		registered = true
	end
	if not owned then
		-- Resolve the movable, scaled display first. If initialization fails,
		-- the native HUD is still visible and we can abandon the takeover.
		owned = true
		local ok = pcall(function()
			Scale()
			frame:Show()
			if C.unlocked then
				mover.box:SetFrameLevel(frame:GetFrameLevel() + 20)
				mover.box:Show()
			else mover.box:Hide() end
		end)
		if not ok then
			faulted = true
			Release()
			Detach()
			return
		end
	end
	if shown then C.TakeHud("banners") end
	if NativeShown() ~= false then
		Release()
		Detach()
	end
end

C.OnInit(function()
	db = C.DB("runBanners", DEFAULTS)
	frame = CreateFrame("MessageFrame", "ArcaneRunBanners", UIParent)
	frame:SetWidth(660)
	frame:SetHeight(112)
	frame:SetFrameStrata("HIGH")
	frame:EnableMouse(false)
	C.SetFace(frame, C.FONT, 22, "OUTLINE")
	frame:SetShadowColor(0, 0, 0, 1)
	frame:SetShadowOffset(1, -1)
	frame:SetJustifyH("CENTER")
	frame:SetJustifyV("TOP")
	frame:SetInsertMode("BOTTOM")
	frame:SetSpacing(5)
	frame:SetFading(true)
	frame:SetTimeVisible(3.5)
	frame:SetFadeDuration(.8)
	frame:Hide()
	-- Never take native visibility before the replacement has a usable font.
	local face, size = frame:GetFont()
	if type(face) ~= "string" or face == "" or type(size) ~= "number" or math.abs(size - 22) > .01 then faulted = true end
	C.SetPartScale(frame, db.scale, false, true)
	mover = C.Movable(frame, "runBanners", "Run announcements", DefaultPosition)
	mover.active = function() return db.enabled and owned end
	Sync()
	-- Handle APIs arriving after Arcane, and native HUD reinitialization, on
	-- the existing low-frequency bus. MessageFrame owns all animation.
	C.Poll.Add("run_banners.ownership", .5, Sync, false)
end)

C.OnWorld(function()
	if not frame then return end
	frame:Clear()
	Sync()
	if mover then C.ApplyPos(mover) end
end)

C.OnLogout(function()
	if frame then Release(); Detach() end
end)

C.RegisterPart({
	key = "runBanners", name = "Run announcements",
	note = "The game's run banners in Arcane's text style. Move frames changes their position; size changes their font and display area. Turning this off restores native banners.",
	get = function() return db and db.enabled end,
	set = function(on)
		if db then db.enabled = on and true or false; Sync() end
	end,
	getScale = function() return db and db.scale or 1 end,
	setScale = function(v) if db then db.scale = v; Scale() end end,
})
