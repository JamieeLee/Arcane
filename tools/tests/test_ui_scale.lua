-- Lua model test: master and per-part multipliers, inherited map children,
-- native handoff, saved preferences/positions, and dialog bounds.
if _VERSION ~= "Lua 5.0" then dofile("tools/tests/lua50_tables.lua") end
Arcane = {}
dofile('Core/Math.lua')
dofile('Core/Storage.lua')
local C = Arcane
local function frame(parent,s,w,h)
  local f={p=parent,s=s or 1,w=w or 100,h=h or 100,calls=0}
  function f:GetParent() return self.p end
  function f:GetScale() return self.s end
  function f:SetScale(v) self.s=v;self.calls=self.calls+1 end
  function f:GetWidth() return self.w end
  function f:GetHeight() return self.h end
  function f:GetEffectiveScale() return self.s*(self.p and self.p:GetEffectiveScale() or 1) end
  return f
end
local function eq(a,b) assert(math.abs(a-b)<0.000001,string.format('%s expected %s',a,b)) end
UIParent=frame(nil,1,1200,800)
WorldFrame=frame(nil,1,1200,800)
ArcaneDB={bar={scale=1}, stats={scale=1.25},pos={bar={x=200,y=50}}}
local bar,stats,fps,world,dialog = frame(UIParent),frame(UIParent),frame(UIParent),frame(WorldFrame),frame(UIParent,1,640,650)
C.SetPartScale(bar,1); C.SetPartScale(stats,1.25); C.SetPartScale(fps,1); C.SetPartScale(world,1); C.SetPartScale(dialog,1,false,true)
eq(C.GetUIScale(),1); eq(bar.s,.8); eq(stats.s,1); eq(fps.s,.8); eq(world.s,.8)
local map=frame(UIParent,.9)
local layer=frame(map,1)
local pin=frame(layer,1)
C.SetPartScale(pin,1.2,true);eq(pin.s,.96)
C.SetPartScale(map,.9)
C.RefreshScaleFrames()
eq(pin.s,1.2);eq(pin:GetEffectiveScale(),.9*.8*1.2)
local native=frame(UIParent,.95)
local input=frame(native,.9)
C.ScaleNativePart(native,true,1.1);C.ScaleNativePart(input,true,1.1)
eq(native.s,.95*1.1*.8);eq(input.s,.9)
local notified,moves=0,0
C.OnUIScale(function() notified=notified+1 end)
C.movers={{frame=bar},{frame=stats}}
C.ApplyPos=function(m) moves=moves+1 end
C.SetUIScale(1.25)
eq(C.GetUIScale(),1.25);eq(bar.s,1);eq(stats.s,1.25);eq(fps.s,1);eq(world.s,1)
eq(pin:GetEffectiveScale(),.9*1.2);eq(native.s,.95*1.1)
eq(ArcaneDB.bar.scale,1);eq(ArcaneDB.stats.scale,1.25);eq(ArcaneDB.pos.bar.x,200)
assert(notified==1 and moves==4)
C.SetPartScale(stats,.75);eq(stats.s,.75);eq(bar.s,1);eq(C.GetUIScale(),1.25)
C.SetUIScale(.75);eq(stats.s,.45);eq(bar.s,.6);eq(pin:GetEffectiveScale(),.9*.6*1.2)
C.UnscalePart(map,.9);C.RefreshScaleFrames();eq(map.s,.9);eq(pin.s,.72)
C.ScaleNativePart(input,false);C.ScaleNativePart(native,false);eq(native.s,.95);eq(input.s,.9)
C.SetUIScale(1.8);eq(bar.s,1.44);eq(dialog.s,math.min(1.44,788/650))
C.SetUIScale(1);eq(bar.s,.8);eq(stats.s,.6)
eq(UIParent.s,1);eq(WorldFrame.s,1);assert(UIParent.calls==0 and WorldFrame.calls==0)
assert(ArcaneDB.uiScale.scale==1)
-- New roots use persisted global values without a refresh/reload.
C.SetUIScale(1.15)
local f=frame(UIParent);C.SetPartScale(f,1.2);eq(f.s,.8*1.15*1.2)
-- Native game scale still multiplies independently.
UIParent.s=.9;eq(bar:GetEffectiveScale(),.8*1.15*.9)
print('PASS: default 100%, independent local scales, inherited children, native restoration, persistence, position callbacks, dialog bounds, and native game scale independence')
