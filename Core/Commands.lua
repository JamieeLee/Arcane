-- Main /Arcane command router.
local C = Arcane

-- Session-only frame-gap sampler. It measures the entire client, not Lua
-- execution time; compare like-for-like runs with Arcane/native plates.
-- Create the driver only on request and hide it when sampling is stopped.
local hitchFrame, hitch
local function PlateMode()
	if C.Nameplates and C.Nameplates.nativeComparison then return "native plates" end
	return C.Nameplates and C.Nameplates.layerMaskExperiment and "Arcane plates (experimental mask)" or "Arcane plates (beta.2 mask)"
end

local function Hitch()
	if hitch then
		hitchFrame:Hide()
		local h = hitch
		hitch = nil
		C.Print(string.format("Frame-gap sample (%s): %.1fs, %d frames, %d >=50ms, %d >=100ms, %d >=250ms, worst %.1fms.",
			h.mixed and "mixed plate modes" or h.mode, h.elapsed, h.frames, h.slow, h.hitch, h.severe, h.worst * 1000))
		return
	end
	if not hitchFrame then
		hitchFrame = CreateFrame("Frame", nil, UIParent)
		hitchFrame:SetScript("OnUpdate", function()
			local h, dt = hitch, arg1 or 0
			if not h or dt <= 0 then return end
			if h.first then h.first = nil; return end -- omit the partial start frame
			if PlateMode() ~= h.mode then h.mixed = true end
			h.frames, h.elapsed = h.frames + 1, h.elapsed + dt
			if dt > h.worst then h.worst = dt end
			if dt >= 0.050 then h.slow = h.slow + 1 end
			if dt >= 0.100 then h.hitch = h.hitch + 1 end
			if dt >= 0.250 then h.severe = h.severe + 1 end
		end)
	end
	hitch = { first = true, mode = PlateMode(), frames = 0, elapsed = 0, slow = 0, hitch = 0, severe = 0, worst = 0 }
	hitchFrame:Show()
	C.Print("Frame-gap sampling started (" .. hitch.mode .. "). /arcane hitch to stop and report; avoid loading screens.")
end

------------------------------------------------------------------------ /Arcane
local function Slash(msg)
	msg = msg or ""
	local _, _, cmd, rest = string.find(msg, "^%s*(%S*)%s*(.-)%s*$")
	cmd = string.lower(cmd or "")
	if cmd == "" or cmd == "options" or cmd == "config" then
		C.ToggleHub()
	elseif cmd == "timer" or cmd == "sbt" then
		if C.timerSlash then C.timerSlash(rest) end
	elseif cmd == "numbers" or cmd == "sn" or cmd == "dmg" then
		if C.numberSlash then C.numberSlash(rest) end
	elseif cmd == "talents" then
		if C.ToggleTalents then C.ToggleTalents() end
	elseif cmd == "platecompare" then
		if C.ArcaneNameplatesCompareNative then C.ArcaneNameplatesCompareNative() end
	elseif cmd == "platemask" then
		if C.ArcaneNameplatesToggleLayerMask then C.ArcaneNameplatesToggleLayerMask(string.lower(rest or "")) end
	elseif cmd == "hitch" then
		Hitch()
	elseif cmd == "plateevents" then
		if C.ArcaneNameplatesReportEvents then C.ArcaneNameplatesReportEvents() end
	elseif cmd == "bossprobe" then
		if C.BossProbe then C.BossProbe() end
	elseif cmd == "probe" then
		if C.Probe then C.Probe() end
		if C.ProbeAnchors then C.ProbeAnchors() end
		if C.ProbeRanks then C.ProbeRanks() end
	elseif cmd == "move" or cmd == "unlock" then
		C.SetUnlocked(true)
		C.Print(C.L("drag the frames, then type /Arcane lock."))
	elseif cmd == "lock" then
		C.SetUnlocked(false)
		C.Print(C.L("frames locked."))
	elseif cmd == "reset" then
		C.ResetPositions()
		C.Print(C.L("frames are back in their places."))
	elseif cmd == "language" or cmd == "lang" or cmd == "langue" or cmd == "sprache" or cmd == "idioma" then
		local want = string.lower(rest or "")
		if want == "auto" then want = C.DetectLanguage() end
		local codes = {}
		for i = 1, table.getn(C.LANG_LIST) do
			local l = C.LANG_LIST[i]
			table.insert(codes, l.code .. " (" .. l.name .. ")")
			if string.lower(l.name) == want then want = l.code end
		end
		if want ~= "" and C.SetLanguage(want, true) then
			C.Print(C.F("language: {1}", C.LangName(C.lang)))
		else
			C.Print(C.F("/Arcane language followed by one of: {1}, or auto", table.concat(codes, ", ")))
		end
	else
		local handled = false
		for i = 1, table.getn(C.parts) do
			local p = C.parts[i]
			if p.key == cmd and not p.scaleOnly then
				local r = string.lower(rest or "")
				if r == "on" then p.set(true) elseif r == "off" then p.set(false) else p.set(not p.get()) end
				C.Print(C.F(p.get() and "{1}: on." or "{1}: off.", C.L(p.name)))
				handled = true
			end
		end
		if not handled then
			local keys = {}
			for i = 1, table.getn(C.parts) do
				if not C.parts[i].scaleOnly then table.insert(keys, C.parts[i].key) end
			end
			C.Print(C.F("/Arcane (options), move, lock, reset, language, timer ..., numbers ..., or a part on/off: {1}",
				table.concat(keys, ", ")))
		end
	end
	-- Options owns the hub refresh callback on Arcane, not as a global.
	if C.RefreshHub then C.RefreshHub() end
end

SLASH_ARCANE1 = "/Arcane"
SLASH_ARCANE2 = "/AUI"
SlashCmdList["ARCANE"] = Slash
