if _VERSION ~= "Lua 5.0" then dofile("tools/tests/lua50_tables.lua") end
local clock, now, clockReads = 0, 0, 0
function GetTime() return now end
function debugprofilestop() clockReads = clockReads + 1; return clock end
function getglobal(name) return getfenv(0)[name] end
function CreateFrame(kind, name)
	local f = { shown = false, scripts = {} }
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	function f:SetScript(key, fn) self.scripts[key] = fn end
	function f:GetScript(key) return self.scripts[key] end
	getfenv(0)[name] = f
	return f
end
local output = {}
Arcane = { Print = function(msg) table.insert(output, msg) end }
dofile("Core/Poll.lua")
dofile("Core/Stutter.lua")
local boss = CreateFrame("Frame", "ArcaneBossesDriver")
local calls = 0
local function update()
	calls = calls + 1
	clock = clock + 7
end
local function OnEvent(self, evt, prefix)
	assert((self == boss and evt == "CHAT_MSG_ADDON" and prefix == "AZSUNITS") or (event == "CHAT_MSG_ADDON" and arg1 == "AZSUNITS"))
	clock = clock + 3
end
boss:SetScript("OnUpdate", update)
boss:SetScript("OnEvent", OnEvent)
Arcane.Poll.Add("test", 1, function(t)
	assert(t == now)
	clock = clock + 4
end,true)
local poll = ArcanePollDriver:GetScript("OnUpdate")
assert(clockReads == 0 and not ArcaneStutterSampler)
Arcane.ToggleStutter()
assert(ArcaneStutterSampler.shown)
local function sample(dt)
	arg1 = dt
	ArcaneStutterSampler:GetScript("OnUpdate")()
	arg1 = nil
end
clock = clock + 10; sample(.01)
clock = clock + 10; sample(.01)
boss:GetScript("OnUpdate")()
event, arg1 = "CHAT_MSG_ADDON", "AZSUNITS"
boss:GetScript("OnEvent")()
event, arg1 = nil, nil
boss:GetScript("OnEvent")(boss,"CHAT_MSG_ADDON","AZSUNITS")
ArcanePollDriver:GetScript("OnUpdate")()
clock = clock + 2; sample(.032)
Arcane.ToggleStutter()
assert(not ArcaneStutterSampler.shown)
assert(boss:GetScript("OnUpdate") == update and boss:GetScript("OnEvent") == OnEvent)
assert(ArcanePollDriver:GetScript("OnUpdate") == poll and calls == 1)
local report = table.concat(output,"\n")
assert(string.find(report,"BossesDriver.OnUpdate: max 7.00ms",1,true), report)
assert(string.find(report,"BossesDriver.OnEvent [AZSUNITS]: max 3.00ms",1,true),report)
assert(string.find(report,"poll:test: max 4.00ms",1,true),report)
assert(string.find(report,"Gap 32.0ms",1,true),report)
local reads = clockReads
now = 2; boss:GetScript("OnUpdate")(); poll()
assert(clockReads == reads, "idle sampling overhead")
-- If the client lacks the timer, report frame gaps only and leave scripts intact.
debugprofilestop = nil
output = {}
Arcane.ToggleStutter()
assert(boss:GetScript("OnUpdate") == update)
sample(.01); sample(.01); sample(.040)
Arcane.ToggleStutter()
assert(string.find(table.concat(output,"\n"),"frame gaps only",1,true))
print("PASS: opt-in stutter profiler, native clock, legacy/explicit event args, exclusive poll attribution, 32ms gap and inactive restore")
