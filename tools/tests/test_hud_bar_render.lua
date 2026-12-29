-- Exercise production HUD bar math and region writes at 120 FPS. An optional
-- previous source directory enables a before/after trace and operation count.
math.mod = math.mod or math.fmod
local rawexp = math.exp
local counts
local function region()
 local r={visible=true}
 function r:CreateTexture() counts.regions=counts.regions+1; return region() end
 function r:SetAllPoints() end
 function r:SetWidth(v) self.w=v; counts.writes=counts.writes+1 end
 function r:SetHeight(v) self.h=v; counts.writes=counts.writes+1 end
 function r:SetAlpha(v) self.a=v; counts.writes=counts.writes+1 end
 function r:Show() self.visible=true; counts.writes=counts.writes+1 end
 function r:Hide() self.visible=false; counts.writes=counts.writes+1 end
 function r:SetTexture() end
 function r:SetBlendMode() end
 function r:SetPoint(a,b,c,d,e) self.point={a,b,c,d,e}; counts.writes=counts.writes+1 end
 function r:ClearAllPoints() end
 function r:SetTexCoord(a,b,c,d,e,f,g,h) self.uv={a,b,c,d,e,f,g,h}; counts.uv=counts.uv+1; counts.writes=counts.writes+1 end
 function r:SetVertexColor(a,b,c,d) self.color={a,b,c,d}; counts.writes=counts.writes+1 end
 function r:SetGradientAlpha(a,b,c,d,e,f,g,h,i) self.gradient={a,b,c,d,e,f,g,h,i}; counts.writes=counts.writes+1 end
 return r
end
function CreateFrame() return region() end
local function run(base)
 counts={regions=0,writes=0,uv=0,exp=0}
 math.exp=function(x) counts.exp=counts.exp+1;return rawexp(x) end
 Arcane={ART="Art/",FLAT="flat"}
 ArcaneDB={}
 dofile(base.."/Core/Math.lua")
 dofile("Core/Rendering.lua")
 dofile(base.."/Core/Bars.lua")
 local C=Arcane
 math.randomseed(523)
 local bars={C.NewBar(region(),230,12,true), C.NewBar(region(),206,8,false,true),
 C.NewBar(region(),400,8,true,true), C.NewBar(region(),246,12,true,true)}
 local snap={}
 local color={.2,.5,.8}
 for _,b in ipairs(bars) do C.BarColors(b,color,color,color) end
 local features={flow=false,echo=false,shield=false,shieldGone=false,wrap=false,drain=false}
 local oldUV,oldShield
 for i=1,2400 do
  local t=i/120
  local health=t<3 and .75 or (t<5 and .25 or (t<7 and .9 or .65))
  local mana=t<4 and .8 or (t<8 and .15 or .9)
  local xp=t<8 and .82 or (t<9 and 1 or .1)
  local boss=t<6 and 1 or (t<11 and .52 or 0)
  if i==1080 then bars[3].value,bars[3].vel,bars[3].echo,bars[3].echoHold=0,0,1,.3 end
  bars[1].shield=t>=5 and t<10 and .25 or 0
  ArcaneDB.calm=t>=13 and t<15
  local targets={health,mana,xp,boss}
  if i==1800 then for _,b in ipairs(bars) do C.BarLayout(b,b.w+10,b.h+2) end end
  for j,b in ipairs(bars) do
   C.BarStep(b,targets[j],1/120,t)
   assert(b.value==b.value and b.echo>=b.value)
   if b.fillA.visible then
    assert(math.abs(b.fillA.w+b.fillB.w-b.w*b.value)<1e-7)
   end
   if ArcaneDB.calm and b.flowTex then assert(not b.flowTex.visible) end
   if j==1 then
    if t<3 and b.flowTex.visible and b.flowTex.uv then
     if oldUV and oldUV~=b.flowTex.uv[1] then features.flow=true end
     oldUV=b.flowTex.uv[1]
    end
    if b.echoTex.visible then features.echo=true end
    if b.stripeTex.visible and b.stripeTex.uv then
     if oldShield and oldShield~=b.stripeTex.uv[1] then features.shield=true end
     oldShield=b.stripeTex.uv[1]
    end
    if t>12 and not b.shieldTex.visible then features.shieldGone=true end
   elseif j==3 and i>1080 and i<1140 and b.echoTex.visible then features.wrap=true
   elseif j==4 and t>13 and b.value==0 and not b.fillA.visible then features.drain=true end
   local f=b.flowTex
   local flowVisible=f and f.visible or false
   local phase=flowVisible and f.uv[1] or 0
   snap[table.getn(snap)+1]={b.value,b.vel,b.echo,b.echoHold,b.shieldShown,b.shieldFlash or 0,
     b.flowU,b.fillA.visible,b.echoTex.visible,b.spark.visible,flowVisible,phase,
     b.spark.visible and b.spark.color[4] or 0}
  end
 end
 for k,v in pairs(features) do assert(v,"missing effect: "..k) end
 math.exp=rawexp
 return snap,counts
end
local actual,ac=run(".")
if arg[1] then
 local old,bc=run(arg[1])
 assert(table.getn(actual)==table.getn(old))
 for i,a in ipairs(actual) do
  for j,v in ipairs(a) do
   local o=old[i][j]
   if j==12 then
    -- Continuous UV phase is exact; the painted coordinate may be one
    -- 60Hz interval behind while the fill is stationary.
    local diff=math.abs(v-o)
    assert(math.min(diff,math.abs(diff-.125))<=20/1024/60+1e-8,"flow sample drift")
   elseif type(v)=="number" then assert(math.abs(v-o)<1e-9,"math drift at "..i..":"..j)
   else assert(v==o,"visibility drift at "..i..":"..j) end
  end
 end
 for _,key in ipairs({"regions","writes","uv","exp"}) do
  print(string.format("%s: %d -> %d (%.1f%% less)",key,bc[key],ac[key],100*(bc[key]-ac[key])/bc[key]))
 end
 assert(ac.regions<bc.regions and ac.writes<bc.writes and ac.exp<bc.exp)
end
print("PASS: health, mana, XP wrap, boss drain, resize, moving light, damage echo, spark, absorb stripes and Calm mode")
