-- Opt-in transition profiler. No active sampler or wrapped driver until requested.
-- Measures synchronous Arcane callbacks, not GPU time or native engine work.
local C = Arcane
local session, sampler
local drivers = {
	"ArcaneCore", "ArcanePollDriver", "ArcaneMenuGuard", "ArcaneOverCards",
	"ArcaneNameplatesDriver", "ArcaneBossesDriver", "ArcaneSkullsDriver",
	"ArcaneTimerDriver", "ArcaneNumbersDriver", "ArcaneBarDriver",
	"ArcaneUnitsDriver", "ArcanePartyDriver", "ArcanePetBarDriver",
	"ArcaneMeterDriver", "ArcaneStatsDriver", "ArcaneMinimapDriver",
	"ArcaneChestsDriver", "ArcaneLootDriver", "ArcaneLevelUpsDriver",
	"ArcaneDownedDriver", "ArcaneSummaryDriver", "ArcaneTallyDriver",
	"ArcaneCharacterDriver", "ArcaneCharacterEvents", "ArcaneNativeTextTheme",
	"ArcaneChatDriver", "ArcaneLuckDriver", "ArcaneHurtDriver",
}
local scripts = { "OnUpdate", "OnEvent" }

local function PlateMode()
	if C.Nameplates and C.Nameplates.nativeComparison then return "stock V" end
	return "Arcane plates"
end

local function Wrap(h, name, callback, isEvent)
	local s = { name = name, calls = 0, total = 0, max = 0, slow = 0 }
	table.insert(h.sources, s)
	-- Fixed parameters avoid Lua 5.0's implicit vararg table on every callback.
	return function(a,b,c,d,e,f,g,i,j,k,l,m)
		if session ~= h or h.badClock then return callback(a,b,c,d,e,f,g,i,j,k,l,m) end
		local tag = isEvent and (type(b) == "string" and b or event) or nil
		local prefix = c or arg1
		if tag == "CHAT_MSG_ADDON" and type(prefix) == "string" and string.sub(prefix, 1, 3) == "AZS" then tag = prefix end
		local parentTime = h.childTime
		h.childTime = 0
		local start = h.clock()
		callback(a,b,c,d,e,f,g,i,j,k,l,m)
		local elapsed = h.clock() - start
		local own = math.max(0, elapsed - h.childTime)
		h.childTime = parentTime + elapsed
		if elapsed < 0 then h.badClock = true; return end
		-- Exclusive time: nested poll jobs / synchronously invoked wrapped events
		-- are not counted again inside their parent driver.
		s.calls, s.total = s.calls + 1, s.total + own
		if own >= 2 then s.slow = s.slow + 1 end
		if own > s.max then s.max, s.tag = own, tag; h.callbackClockMoved = true end
		h.windowTotal = h.windowTotal + own
		if own > h.windowMax then h.windowMax, h.windowName, h.windowTag = own, name, tag end
	end
end

local function HookDrivers(h)
	for i = 1, table.getn(drivers) do
		local frame = getglobal(drivers[i])
		if frame and frame.GetScript and frame.SetScript then
			for j = 1, table.getn(scripts) do
				local script = scripts[j]
				local original = frame:GetScript(script)
				if type(original) == "function" then
					local name = string.sub(drivers[i], 7) .. "." .. script
					local wrapped = Wrap(h, name, original, script == "OnEvent")
					frame:SetScript(script, wrapped)
					table.insert(h.hooks, { frame = frame, script = script, original = original, wrapped = wrapped })
				end
			end
		end
	end
	if C.Poll and C.Poll.ProfileJobs then
		C.Poll.ProfileJobs(function(key, callback)
			return Wrap(h, "poll:" .. key, callback, false)
		end)
	end
end

local function Sample(self, elapsed)
	local h = session
	local dt = elapsed or arg1
	if not h or type(dt) ~= "number" or dt <= 0 then return end
	local now = h.clock and h.clock()
	if now then
		if now < h.lastClock then h.badClock = true end
		if now > h.lastClock then h.clockMoved = true end
		h.lastClock = now
	end
	if PlateMode() ~= h.mode then h.mixed = true end
	if h.first then
		h.first = false
	else
		local ms = dt * 1000
		h.frames, h.elapsed = h.frames + 1, h.elapsed + dt
		if ms > h.worst then h.worst = ms end
		if ms >= 25 then h.over25 = h.over25 + 1 end
		if ms >= 50 then h.over50 = h.over50 + 1 end
		if not h.baseline then h.baseline = ms end
		-- Catch short spikes at high FPS, while distinguishing steady low FPS.
		if ms >= math.max(16, 1.5 * h.baseline) then
			h.spikes = h.spikes + 1
			local low = 1
			for i = 2, 3 do if h.worstGaps[i].ms < h.worstGaps[low].ms then low = i end end
			local record = h.worstGaps[low]
			if ms > record.ms then
				record.ms, record.at = ms, h.elapsed
				record.prevTotal, record.prevMax, record.prevName, record.prevTag = h.prevTotal, h.prevMax, h.prevName, h.prevTag
				record.total, record.max, record.name, record.tag = h.windowTotal, h.windowMax, h.windowName, h.windowTag
			end
		else
			h.baseline = h.baseline * 0.95 + ms * 0.05
		end
	end
	h.prevTotal, h.prevMax, h.prevName, h.prevTag = h.windowTotal, h.windowMax, h.windowName, h.windowTag
	h.windowTotal, h.windowMax, h.windowName, h.windowTag, h.childTime = 0, 0, nil, nil, 0
end

local function Label(name, tag)
	if not name then return "none" end
	if tag then return name .. " [" .. tag .. "]" end
	return name
end

local function Stop()
	local h = session
	session = nil
	sampler:Hide()
	if C.Poll and C.Poll.ProfileJobs then C.Poll.ProfileJobs(nil) end
	for i = 1, table.getn(h.hooks) do
		local x = h.hooks[i]
		if x.frame:GetScript(x.script) == x.wrapped then x.frame:SetScript(x.script, x.original) end
	end
	C.Print(string.format("Stutter (%s): %.1fs, %d frames, baseline %.1fms, worst %.1fms; %d spikes, %d >=25ms, %d >=50ms.",
		h.mixed and "mixed plate modes" or h.mode, h.elapsed, h.frames, h.baseline or 0, h.worst, h.spikes, h.over25, h.over50))
	if not h.clock or not h.clockMoved or not h.callbackClockMoved or h.badClock then
		C.Print("No reliable high-resolution clock; frame gaps only, no callback attribution.")
		return
	end
	table.sort(h.sources, function(a,b) return a.max > b.max end)
	for i = 1, math.min(5, table.getn(h.sources)) do
		local s = h.sources[i]
		if s.calls > 0 then
			C.Print(string.format("%s: max %.2fms, mean %.3fms, %d calls >=2ms (%d calls).",
				Label(s.name,s.tag), s.max, s.total / s.calls, s.slow, s.calls))
		end
	end
	table.sort(h.worstGaps, function(a,b) return a.ms > b.ms end)
	for i = 1, 3 do
		local x = h.worstGaps[i]
		if x.ms > 0 then
			-- OnUpdate ordering is client-owned. The gap can straddle the sampling
			-- boundary, so show both neighboring windows, not a claimed cause.
			C.Print(string.format("Gap %.1fms @%.1fs: prior Lua %.2f (%s %.2f); adjacent %.2f (%s %.2f).",
				x.ms, x.at, x.prevTotal or 0, Label(x.prevName,x.prevTag), x.prevMax or 0,
				x.total, Label(x.name,x.tag), x.max))
		end
	end
end

function C.ToggleStutter()
	if session then Stop(); return end
	local h = { sources = {}, hooks = {}, first = true, frames = 0, elapsed = 0,
		worst = 0, spikes = 0, over25 = 0, over50 = 0, childTime = 0,
		windowTotal = 0, windowMax = 0, worstGaps = { {ms=0}, {ms=0}, {ms=0} }, mode = PlateMode() }
	-- Read the native monotonic millisecond timer without resetting its global latch.
	-- A stub or unexpectedly reset clock invalidates attribution rather than inventing timings.
	if type(debugprofilestop) == "function" then
		local ok, value = pcall(debugprofilestop)
		if ok and type(value) == "number" and value >= 0 then h.clock, h.lastClock = debugprofilestop, value end
	end
	session = h
	if not sampler then
		sampler = CreateFrame("Frame", "ArcaneStutterSampler", UIParent)
		sampler:SetScript("OnUpdate", Sample)
	end
	if h.clock then HookDrivers(h) end
	sampler:Show()
	C.Print("Stutter sampling started (" .. h.mode .. "). /arcane stutter again to stop; avoid loading/screenshots. No settings changed.")
end
