#!/usr/bin/env python3
"""Exercise actual runtime code, not just the presence of source fragments."""
from pathlib import Path
import subprocess
import shutil

ROOT = Path(__file__).resolve().parents[1]
lua = shutil.which("lua5.1")
if not lua:
    raise SystemExit("Lua 5.1 is required")
def run(name, code):
    subprocess.run([lua, "-"], input=code, cwd=ROOT, text=True, check=True)
    print("PASS:", name)

run("poll removal during dispatch, re-add and deferred new work", r'''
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
run("known-good plate lifecycle, health, geometry and cached discovery", r'''
local counts={}
local function call(k) counts[k]=(counts[k] or 0)+1 end
local function reset() counts={} end
local now=0
function GetTime() return now end
local function obj(kind,parent,w,h)
    local f={kind=kind,p=parent,w=w or 100,h=h or 20,shown=true,alpha=1,scale=1,
             children={},regions={},scripts={},level=1}
    local m={}
    function m:GetObjectType() call("type");return self.kind end
    function m:GetName() return nil end
    function m:GetParent() return self.p end
    function m:GetChildren() call("children");return unpack(self.children) end
    function m:GetNumChildren() return table.getn(self.children) end
    function m:GetRegions() return unpack(self.regions) end
    function m:GetScript(k) return self.scripts[k] end
    function m:SetScript(k,v) self.scripts[k]=v end
    function m:Hide() local old=self.shown; self.shown=false; if old and self.scripts.OnHide then self.scripts.OnHide() end end
    function m:Show() local old=self.shown; self.shown=true; if not old and self.scripts.OnShow then self.scripts.OnShow() end end
    function m:IsShown() return self.shown end
    function m:IsVisible() call("visible");return self.shown and (not self.p or self.p.shown) end
    function m:GetAlpha() return self.alpha end
    function m:SetAlpha(v) self.alpha=v end
    function m:GetScale() return self.scale end
    function m:SetScale(v) call("scaleWrite");self.scale=v end
    function m:GetWidth() return self.w end
    function m:GetHeight() return self.h end
    function m:SetWidth(v) self.w=v;self.widthWritten=true end
    function m:SetHeight(v) self.h=v;self.heightWritten=true end
    function m:GetFrameLevel() return self.level end
    function m:SetFrameLevel(v) self.level=v end
    function m:SetText(v) self.text=v end
    function m:GetText() call("text");return self.text end
    function m:SetFont(face,size,flags) self.face=face;self.font=size;self.flags=flags end
    function m:GetFont() return self.face or "font",self.font or 10,self.flags or "" end
    function m:GetStringWidth() return string.len(tostring(self.text or ""))*(self.font or 10)*.5 end
    function m:GetValue() call("hp");return self.hp end
    function m:GetMinMaxValues() call("range");return 0,self.maxhp end
    function m:CreateTexture() local t=obj("Texture",self);table.insert(self.regions,t);return t end
    function m:CreateFontString() local t=obj("FontString",self);table.insert(self.regions,t);return t end
    function m:SetPoint(...) self.point={...} end
    function m:GetPoint() return unpack(self.point or {}) end
    function m:GetEffectiveScale() return self.scale * (self.p and self.p:GetEffectiveScale() or 1) end
    -- Model projected native anchors becoming unavailable when a StatusBar is
    -- hidden, and the legacy client's mixed-scale coordinate displacement.
    function m:GetCenter()
        if self.badCenter then return nil,nil end
        if self.point and type(self.point[2])=="table" then
            local rel=self.point[2]
            if not rel:IsShown() or rel.badCenter then return nil,nil end
            local x,y=rel:GetCenter()
            if not x then return nil,nil end
            return x+(self.point[4] or 0),y+(self.point[5] or 0)
        end
        return 600,400
    end
    local noop=function() end
    return setmetatable(f,{__index=function(_,k)
        if m[k] then return m[k] end
        if string.find(k,"^Set") or string.find(k,"^Clear") or string.find(k,"^Register") then return noop end
    end})
end
WorldFrame=obj("Frame")
UIParent=obj("Frame")
local drivers={}
function CreateFrame(kind,name,parent)
    local f=obj(kind,parent)
    if parent then table.insert(parent.children,f) end
    if name then drivers[name]=f end
    return f
end
Arcane={FONT="font",ART="art/",FLAT="flat",Nameplates={},palStamp=0}
local C=Arcane
dofile("Core/Math.lua")
dofile("Core/Storage.lua")
dofile("Core/Rendering.lua")
dofile("Core/Bars.lua")
dofile("Core/Theme.lua")
function C.SetFace(f,face,size,flags) f.csize=size;f:SetFont(face,size,flags) end
function C.L(x) return x end
local errors={}
function C.Print(msg) table.insert(errors,msg) end
local opts={showHealthText=true, showLevelBadges=true, showShrunkName=false, hideBossName=false}
function C.ArcaneNameplatesOption(k) return opts[k] end
C.Poll={tasks={},Add=function(k,_,f) C.Poll.tasks[k]=f end,Kick=function() end}
function AZS_GetPhase() return "playing" end
AZS_UNITS={{name="Boss",kind="boss",id="boss"}}
dofile("Nameplates/State.lua")
dofile("Nameplates/SpecialTargets.lua")
dofile("Nameplates/Visuals.lua")
dofile("Nameplates/ArcaneNameplates.lua")
for _,f in ipairs(C.inits) do f() end
local function make(name,visible)
    local f=obj("Button",WorldFrame,185,30)
    table.insert(WorldFrame.children,f)
    f.regions={obj("Texture",f),obj("Texture",f),obj("FontString",f),obj("FontString",f),obj("Texture",f),obj("Texture",f)}
    f.regions[3].text=name;f.regions[4].text="5"
    local bar=obj("StatusBar",f,100,12);bar.hp=80;bar.maxhp=100
    f.children={bar};f.shown=visible
    return f,bar
end
local f,bar=make("Boss",true)
for i=2,40 do make("Enemy"..i,true) end
for i=41,250 do make("Enemy"..i,false) end
local driver=drivers.ArcaneNameplatesDriver
local function scan() driver.scripts.OnUpdate() end
local function sync() C.Poll.tasks["nameplates.overlay"]() end
scan();sync()
assert(f.arcaneNameplatesAppliedCategory=="boss")
assert(f.arcaneNameplatesHealthBar.value==.8)
assert(f.arcaneNameplatesBossGuardianLabel:IsShown() and bar:IsShown() and bar:GetAlpha()==0)
local regular=WorldFrame.children[2]
assert(regular.arcaneNameplatesAppliedCategory=="regular")
assert(regular.arcaneNameplatesOverlay:IsShown())
assert(regular.arcaneNameplatesOverlay:GetWidth()==75)
assert(regular.arcaneNameplatesOverlay:GetScale()==1)
assert(regular.arcaneNameplatesLevelBadge.text.text=="5")
-- A live scale change must resize in native units, not change WorldFrame
-- child coordinate scale. Check the same geometry and visible native anchor.
C.SetUIScale(.8);scan();sync()
assert(regular.arcaneNameplatesOverlay:GetWidth()==60)
assert(regular.arcaneNameplatesOverlay:GetScale()==1)
assert(regular.arcaneNameplatesNativeBar:IsShown() and regular.arcaneNameplatesNativeBar:GetAlpha()==0)
C.SetUIScale(1);scan();sync()
assert(regular.arcaneNameplatesOverlay:GetWidth()==75)
-- Late native level metadata can arrive after the first successful style.
-- Crucially, do NOT invoke the slow health poll between these scans.
regular:Hide(); regular:Show()
regular.arcaneNameplatesLevelRegion.text=nil
scan()
assert(regular.arcaneNameplatesOverlay:IsShown())
assert(not regular.arcaneNameplatesLevelBadge:IsShown(), "reused plate must clear old level")
regular.arcaneNameplatesLevelRegion.text="12"
now=now+.016;scan()
assert(regular.arcaneNameplatesLevelBadge:IsShown() and regular.arcaneNameplatesLevelBadge.text.text=="12",
       "late level must appear on the same frame, before the 100ms health poll")
regular.arcaneNameplatesLevelRegion.text="13"
now=now+.016;scan()
assert(regular.arcaneNameplatesLevelBadge.text.text=="13", "changed level must not wait for health poll")
-- A pooled plate that first has incomplete native health must retry on the
-- next frame, not inherit a half-second failure cooldown.
local native=regular.arcaneNameplatesNativeBar
regular:Hide();regular:Show();native.maxhp=0
scan()
assert(native:IsShown() and native:GetAlpha()>0 and not regular.arcaneNameplatesOverlay:IsShown())
native.maxhp=100
now=now+.016;scan()
assert(regular.arcaneNameplatesOverlay:IsShown() and native:GetAlpha()==0,
       "newly ready pooled plate must take over on the very next frame")
-- A genuinely unready plate cannot trigger expensive re-styling forever.
regular:Hide();regular:Show();native.maxhp=0
for i=1,4 do now=now+.016;scan() end
assert(regular.arcaneNameplatesRetryAt>now)
native.maxhp=100;now=now+.016;scan()
assert(not regular.arcaneNameplatesOverlay:IsShown())
now=now+.11;scan()
assert(regular.arcaneNameplatesOverlay:IsShown())

-- Exercise the default 80%-as-100% UI calibration against the native plate
-- coordinate space. A game scale change is external; Arcane must not write
-- any projected frame scale, nor multiply the 0.8 HUD baseline into plates.
opts.showShrunkName=true;opts.showDebuffs=true
AZS_UNITS[1].debuffs={{icon="spell",stacks=3,remaining=5},{icon="spell2",permanent=true}}
local function near(a,b) assert(math.abs(a-b)<.000001, tostring(a).." ~= "..tostring(b)) end
local errorsBefore=#errors
reset()
for _,gameScale in ipairs({.65,.8,1,1.2}) do
    WorldFrame.scale=gameScale
    UIParent.scale=gameScale
    for _,userScale in ipairs({.5,.8,1,1.25,1.8,1}) do
        C.SetUIScale(userScale);scan();sync();C.Poll.tasks["nameplates.debuffs"]()
        near(C.UIScaleFactor(), .8*userScale)
        near(WorldFrame:GetScale(),gameScale)
        near(UIParent:GetScale(),gameScale)
        near(regular:GetScale(),1)
        near(native:GetScale(),1)
        near(regular.arcaneNameplatesOverlay:GetScale(),1)
        near(f.arcaneNameplatesOverlay:GetScale(),1)
        near(regular.arcaneNameplatesOverlay:GetEffectiveScale(),gameScale)
        near(regular.arcaneNameplatesOverlay:GetWidth(),75*userScale)
        near(regular.arcaneNameplatesOverlay:GetHeight(),9*userScale)
        near(f.arcaneNameplatesOverlay:GetWidth(),100*userScale)
        near(f.arcaneNameplatesOverlay:GetHeight(),12*userScale)
        near(native:GetWidth(),100);near(native:GetHeight(),12)
        assert(regular.arcaneNameplatesOverlay:IsShown() and native:GetAlpha()==0)
        assert(f.arcaneNameplatesOverlay:IsShown() and bar:GetAlpha()==0)
        local badge=regular.arcaneNameplatesLevelBadge
        near(badge:GetWidth(),18*userScale)
        assert(badge.text.text=="13" and badge:IsShown())
        assert(not badge.text.widthWritten and not badge.text.heightWritten)
        assert(badge.text:GetStringWidth()<=badge:GetWidth()-2*userScale)
        local rname=regular.arcaneNameplatesShrunkLabelHolder
        assert(rname:IsShown())
        near(rname.text.font,10*userScale)
        near(f.arcaneNameplatesBossGuardianLabel.font,11*userScale)
        near(regular.arcaneNameplatesHealthText.font,8*userScale)
        near(f.arcaneNameplatesHealthText.font,10*userScale)
        local row=f.arcaneNameplatesDebuffRow
        assert(row and row:IsShown())
        near(row:GetWidth(),34*userScale)
        near(row:GetHeight(),16*userScale)
        local icon=f.arcaneNameplatesDebuffIcons[1]
        near(icon:GetWidth(),16*userScale)
        near(icon.stacks.font,10*userScale)
        near(icon.duration.font,8*userScale)
        assert(icon.stacks.text==3 and icon.duration.text==5)
    end
end
assert(counts.scaleWrite==nil, "native-relative nameplate scaling must never call SetScale")
assert(#errors==errorsBefore, "scale matrix caused a runtime error")
WorldFrame.scale=1; UIParent.scale=1; C.SetUIScale(1)
opts.showShrunkName=false;opts.showDebuffs=false;scan();sync();C.Poll.tasks["nameplates.debuffs"]()
print("PASS: 24 native/game and Arcane scale combinations, immediate late-level update and bounded ready retries")
-- A shown replacement with no resolved screen position is not drawable.
regular.arcaneNameplatesOverlay.badCenter=true
now=now+.1;sync()
assert(regular.arcaneNameplatesNativeBar:IsShown() and regular.arcaneNameplatesNativeBar:GetAlpha()>0)
assert(regular.arcaneNameplatesLevelRegion:IsShown())
assert(not regular.arcaneNameplatesOverlay:IsShown())
regular.arcaneNameplatesOverlay.badCenter=false
now=now+.6;scan();sync()
assert(regular.arcaneNameplatesOverlay:IsShown() and regular.arcaneNameplatesNativeBar:GetAlpha()==0)
reset()
for i=1,100 do scan() end
assert(counts.children==nil, "steady-state scans must not enumerate WorldFrame")
assert(counts.text==8000, "visible identity checked every frame")
f:Hide();f:Show();f.regions[3].text="Enemy";f.regions[4].text="7";bar.hp=13
scan();now=now+.1;sync()
assert(f.arcaneNameplatesAppliedCategory=="regular")
assert(f.arcaneNameplatesOverlay:IsShown())
assert(f.arcaneNameplatesHealthBar.value==.13)
assert(f.arcaneNameplatesLevelBadge.text.text=="7")
-- Native V hides the parent, therefore the replacement inherits its visibility.
f:Hide();scan();assert(not f.arcaneNameplatesOverlay:IsShown())
f:Show();f.regions[3].text="Boss";bar.hp=45
scan();now=now+.1;sync()
assert(f.arcaneNameplatesAppliedCategory=="boss")
assert(f.arcaneNameplatesOverlay:IsShown())
assert(f.arcaneNameplatesHealthBar.value==.45)
opts.showHealthText=false;opts.showLevelBadges=false;C.ArcaneNameplatesRefresh(true);scan()
assert(not f.arcaneNameplatesHealthText:IsShown() and not f.arcaneNameplatesLevelBadge:IsShown())
-- Existing regular-name option must show a label above ordinary enemies, not only bosses.
opts.showShrunkName=true; C.ArcaneNameplatesRefresh(true);scan()
assert(regular.arcaneNameplatesShrunkLabelHolder:IsShown())
opts.showShrunkName=false; C.ArcaneNameplatesRefresh(true);scan()
assert(not regular.arcaneNameplatesShrunkLabelHolder:IsShown())
-- Simulate a failing renderer and a silent rejection, including pooled hidden-first entries.
local apply=C.Nameplates.Visuals.Apply
C.Nameplates.Visuals.Apply=function(frame)
    if frame==f then error("renderer failure") end
    if frame==regular then return false end
    return apply(frame)
end
C.ArcaneNameplatesRefresh(true);scan()
assert(bar:IsShown() and bar:GetAlpha()>0 and not f.arcaneNameplatesOverlay:IsShown())
assert(regular.arcaneNameplatesNativeBar:IsShown() and regular.arcaneNameplatesNativeBar:GetAlpha()>0 and not regular.arcaneNameplatesOverlay:IsShown())
assert(f.arcaneNameplatesAppliedCategory==nil and regular.arcaneNameplatesAppliedCategory==nil)
assert(#errors>=1)
scan();assert(bar:IsShown()) -- no immediate re-hide during retry interval
f:Hide();f:Show();assert(bar:IsShown()) -- pooled OnShow must not suppress native while replacement is unavailable
C.Nameplates.Visuals.Apply=apply;now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and bar:GetAlpha()==0)
assert(regular.arcaneNameplatesOverlay:IsShown() and regular.arcaneNameplatesNativeBar:IsShown() and regular.arcaneNameplatesNativeBar:GetAlpha()==0)
-- A single failed health read cannot stop subsequent plates from updating.
local read=bar.GetValue
bar.GetValue=function() error("health API failure") end
regular.arcaneNameplatesNativeBar.hp=42;regular.arcaneNameplatesHealthBar.snap=true
now=now+.1;sync()
assert(bar:IsShown() and bar:GetAlpha()>0 and not f.arcaneNameplatesOverlay:IsShown())
assert(regular.arcaneNameplatesHealthBar.value==.42)
bar.GetValue=read;now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and bar:GetAlpha()==0)
-- Simulate a late resize into invalid geometry; do not hide both native and replacement.
bar:SetWidth(0);now=now+.1;sync()
assert(bar:IsShown() and bar:GetAlpha()>0 and not f.arcaneNameplatesOverlay:IsShown())
bar:SetWidth(100);now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and bar:GetAlpha()==0)
-- Saved theme settings are read by the real options module and survive reload.
dofile("Nameplates/ArcaneNameplatesOptions.lua")
local db=C.DB("nameplates")
db.bossBarColorOn=true;db.bossBarColor={.1,.2,.3}
db.regularBarColorOn=true;db.regularBarColor={.4,.5,.6}
assert(C.ArcaneNameplatesBarColor("boss")[2]==.2)
assert(C.ArcaneNameplatesBarColor("regular")[3]==.6)
C.ArcaneNameplatesRefresh(true);scan();sync()
assert(f.arcaneNameplatesHealthBar.headB < regular.arcaneNameplatesHealthBar.headB)
assert(f.arcaneNameplatesOverlay:IsShown() and regular.arcaneNameplatesOverlay:IsShown())
''')
for test in ("test_ui_scale.lua", "test_scaled_levelups.lua", "test_arcane_load.lua"):
    subprocess.run([lua, str(ROOT / "tools" / "tests" / test)], cwd=ROOT, check=True)
