#!/usr/bin/env python3
"""Exercise actual runtime code, not just the presence of source fragments."""
from pathlib import Path
import subprocess
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]
legacy = "--lua50" in sys.argv[1:]
interpreter = "lua5.0" if legacy else "lua5.1"
lua = shutil.which(interpreter)
if not lua:
    raise SystemExit(f"{interpreter} is required")
def run(name, code):
    subprocess.run([lua, "-"], input=code, cwd=ROOT, text=True, check=True)
    print("PASS:", name)

if legacy:
    run("production TOC syntax in native Lua 5.0", r'''
assert(_VERSION == "Lua 5.0", "expected actual Lua 5.0 interpreter")
local n = 0
for line in io.lines("Arcane.toc") do
    if string.find(line, "%.lua$") then
        local chunk, err = loadfile(line)
        assert(chunk, err)
        n = n + 1
    end
end
assert(n > 0)
print("Parsed production Lua files:", n)
''')

run("poll removal during dispatch, re-add and deferred new work", r'''
if _VERSION ~= "Lua 5.0" then dofile("tools/tests/lua50_tables.lua") end
Arcane = {}
local driver = { shown = false }
function driver:Show() self.shown = true end
function driver:Hide() self.shown = false end
function driver:SetScript(k, f) self[k]=f end
function CreateFrame() return driver end
function GetTime() return 1 end
dofile("Core/Poll.lua")
local p = Arcane.Poll
local order = ""
p.Add("first", .1, function()
    order=order.."A"
    p.Remove("first")
    p.Remove("old")
    p.Add("old", .1, function() order=order.."D" end, true)
    p.Add("new", .1, function() order=order.."E" end, true)
end,true)
p.Add("next", .1, function() order=order.."B"; p.Remove("next") end,true)
p.Add("old", .1, function() error("cancelled job ran") end,true)
p.Add("last", .1, function() order=order.."C"; p.Remove("last") end,true)
driver.OnUpdate()
assert(order=="ABC", order)
driver.OnUpdate()
assert(order=="ABCDE", order)
p.Remove("old"); p.Remove("new")
assert(not driver.shown)
-- Repeated dispatch/compaction must not retain nil holes from old jobs.
for i=1,4 do
    p.Add("again", .1, function() p.Remove("again") end,true)
    driver.OnUpdate()
    assert(not driver.shown)
end
local function up(fn,key)
    for i=1,100 do
        local n,v=debug.getupvalue(fn,i)
        if not n then break end
        if n==key then return v end
    end
end
assert(table.getn(up(driver.OnUpdate,"ordered"))==0,"legacy poll list contains stale length")
local calls,scans=0,0
p.Add("idle",10,function() calls=calls+1 end)
local getn=table.getn
table.getn=function(t) scans=scans+1;return getn(t) end
for i=1,120 do driver.OnUpdate() end
assert(scans==0 and calls==0,"idle poll scheduler walked jobs")
p.Kick("idle");p.Kick("idle");driver.OnUpdate();assert(calls==1)
table.getn=getn
p.Remove("idle")
''')

run("memoized anchors distinguish relative points and skip true repeats", r'''
Arcane={}
dofile("Core/Rendering.lua")
local region, parent = {calls=0}, {}
function region:ClearAllPoints() end
function region:SetPoint(a,b,c,x,y) self.point=c;self.calls=self.calls+1 end
Arcane.Place(region,"CENTER",parent,"LEFT",0,0)
Arcane.Place(region,"CENTER",parent,"LEFT",0,0)
assert(region.calls==1)
Arcane.Place(region,"CENTER",parent,"RIGHT",0,0)
assert(region.calls==2 and region.point=="RIGHT")
''')

# Model the actual cached native plate shape, then use the production controller,
# state, special classification, bar renderer and visual modules together.
subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua")], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua"), "", "benchmark", "names"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua"), "", "benchmark", "names", "animated"], cwd=ROOT, check=True)
for fps in ("90", "40", "30"):
    subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua"), "", "benchmark", "names", "animated", fps, "250"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua"), "", "benchmark", "names", "animated", "40", "250", "15"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_nameplate_swarm.lua"), "", "benchmark", "names", "animated", "90", "250", "250", "layers"], cwd=ROOT, check=True)
print("PASS: event-only health lifecycle and bounded dense/sparse static/animated swarm regression")

for test in ("test_stutter.lua", "test_hud_bar_render.lua", "test_ui_scale.lua", "test_scaled_levelups.lua", "test_arcane_load.lua"):
    subprocess.run([lua, str(ROOT / "tools" / "tests" / test)], cwd=ROOT, check=True)

# Exercise default, narrow-single and paired guardian threshold layouts.
for width in (240, 339, 340, 380, 700):
    subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "boss-layout", str(width)], cwd=ROOT, check=True)

subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "timer-animation"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "xp-animation"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "skill-events"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "minimap-events"], cwd=ROOT, check=True)
subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "number-events"], cwd=ROOT, check=True)

subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "pet-layout"], cwd=ROOT, check=True)
for scenario in ("native-pet-events", "summary-events"):
    subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), scenario], cwd=ROOT, check=True)

subprocess.run([lua, str(ROOT / "tools/tests/test_arcane_load.lua"), "unit-events"], cwd=ROOT, check=True)
