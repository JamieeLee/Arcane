if _VERSION ~= "Lua 5.0" then dofile("tools/tests/lua50_tables.lua") end
local frames, inits, dbs = {}, {}, {}
local native, stored, opened, owned, clock, cls = true, 3, 0, false, 0, "HUNTER"
UIParent = {}
local assignedKey, secondaryKey = "Y", nil
function GetBindingKey(action) assert(action=="AZS_OPENLEVELS"); return assignedKey,secondaryKey end
local function region(name)
  local f = {name=name, scripts={}, textures={}, points={}}
  function f:SetWidth(w) self.w=w end
  function f:SetHeight(h) self.h=h end
  function f:SetFrameStrata() end
  function f:SetScale(s) self.scale=s end
  function f:GetScale() return self.scale or 1 end
  function f:GetStringWidth()
    local max=0
    for line in (string.gmatch or string.gfind)(self.text or "", "[^\n]+") do max=math.max(max,string.len(line)*(self.fontSize or 9)*.52) end
    return max
  end
  function f:EnableMouse() end
  function f:SetPoint(a,b,c,d,e) table.insert(self.points,{a,b,c,d,e}) end
  function f:ClearAllPoints() self.points={} end
  function f:SetAllPoints() end
  function f:SetFrameLevel() end
  function f:GetFrameLevel() return 1 end
  function f:SetVertexColor(a,b,c,d) self.color={a,b,c,d} end
  function f:SetTextColor(a,b,c,d) self.color={a,b,c,d} end
  function f:SetScript(key,val) self.scripts[key]=val end
  return f
end
function CreateFrame(_,name)
  local f=region(name)
  if name then frames[name]=f end
  return f
end
function UnitClass() return cls, cls end
function AZS_IsStoringLevels() return native end
function AZS_SetStoringLevels(v) native=v end
local reads=0
function AZS_GetStoredLevels() reads=reads+1;return stored end
function AZS_OpenStoredLevels() opened=opened+1 end
function GetTime() return clock end
Arcane={ART="Art/",FONT="font",palStamp=0,cardsFade=0,Poll={}}
local C=Arcane
function C.OnInit(f) table.insert(inits,f) end
function C.OnWorld() end
function C.OnLogout() end
function C.DB(key,defaults)
  dbs[key]=dbs[key] or {}
  for k,v in pairs(defaults or {}) do if dbs[key][k]==nil then dbs[key][k]=v end end
  return dbs[key]
end
function C.BasePal() return {trough={.07,.05,.03},glow={1,.80,.45},title={.98,.85,.52}} end
function C.Call(f,a,b) if type(f)=="function" then if b~=nil then return f(a,b) elseif a~=nil then return f(a) else return f() end end end
function C.SetFace(f,_,sz) f.fontSize=sz end
function C.L(s) return s end
function C.F(s,x) return (string.gsub(s,"{1}",x)) end
C.langStamp=0
function C.Tex(parent,layer,file,blend) local t=region();t.file=file;table.insert(parent.textures,t);return t end
function C.Text(parent,font,size,flags,justify,width) local t=region();t.w=width;return t end
function C.LText(r,s) r.text=s end
function C.SetText(r,s) r.text=s end
function C.Vis(r,b) r.visible=b end
function C.Alpha(r,a) r.alpha=a end
function C.Size(r,w,h) r:SetWidth(w);r:SetHeight(h) end
function C.Toward(a,b) return b end
function C.Smooth(x) return math.min(1,math.max(x,0)) end
function C.TakeHud(key) assert(key=="levels");owned=true end
function C.ReleaseHud(key) assert(key=="levels");owned=false end
function C.Movable(r,key,label,default) default(r) end
function C.Poll.Add(key,interval,callback) C.sync=callback end
function C.RegisterPart(p) C.part=p end
function C.Print(s) error(s) end
dofile("Core/Math.lua")
dofile("Core/Storage.lua")
dofile("Core/Panels.lua")
dofile("SkillBar/StylesData.lua")
dofile("SkillBar/Styles.lua")
ArcaneBar = region("ArcaneBar")
ArcaneBar.deco = {classGems={region("actualTopRailJewel"),region("actualBottomRailJewel")}}
ArcaneDB={pos={levelups={x=1,y=2},stats={x=345,y=678},bar={x=500,y=600}}}
dofile("Frames/LevelUps.lua")
for _,f in ipairs(C.inits) do f() end
local root,driver=frames.ArcaneLevelUps,frames.ArcaneLevelUpsDriver
local function tick() clock=clock+.1;arg1=.1;driver.scripts.OnUpdate() end
local function color(r,c) for i=1,3 do assert(math.abs(r.color[i]-c[i])<1e-8,(r.file or "text").." channel "..i) end end
assert(root.w==180 and root.h==30)
assert(math.abs(root.scale-.8)<1e-6)
C.SetUIScale(1.25);assert(math.abs(root.scale-1)<1e-6)
C.SetUIScale(1)
assert(root.label.text=="Level Up!")
assert(root.gem.file=="Art/Gem" and root.gem.w==26 and root.gem.h==26)
assert(root.gem.points[1][3]=="RIGHT" and root.gem.points[1][4]==-18)
assert(root.count.points[1][3]=="RIGHT" and root.count.points[1][4]==-18)
assert(root.points[1][2]==ArcaneBar.deco.classGems[1] and root.points[1][3]=="CENTER" and root.points[1][4]==0 and root.points[1][5]==24)
assert(ArcaneDB.levelups.anchorRevision==2 and not ArcaneDB.pos.levelups)
assert(ArcaneDB.pos.stats.x==345 and ArcaneDB.pos.bar.x==500)
assert(root.label.points[1][4]==0)
assert(root.keyHint.points[1][3]=="LEFT" and root.keyHint.text=="Press Y" and root.keyHint.visible)
assignedKey="U";C.sync();assert(root.keyHint.text=="Press U")
assignedKey="CTRL-SHIFT-F12";C.sync();assert(root.keyHint.text=="Press\nCTRL-SHIFT-F12" and root.keyHint:GetStringWidth()<=49)
assignedKey=nil;secondaryKey="F";C.sync();assert(root.keyHint.text=="Press F")
secondaryKey=nil;C.sync();assert(not root.keyHint.visible and root.keyHint.text=="")
assignedKey="Y";C.sync();assert(root.keyHint.visible and root.keyHint.text=="Press Y")
assert(owned)
for key,theme in pairs(C.BarStyleData) do
  cls=string.upper(key); C.palStamp=C.palStamp+1;tick()
  assert(root.visible==true)
  for i=1,4 do color(root.deco.metal[i],{.95,.79,.44}) end
  for i=5,12,2 do color(root.deco.metal[i],{.95,.79,.44});color(root.deco.metal[i+1],theme.jewel or theme.gem) end
  color(root.gem,{1,.3,.2})
  color(root.deco.fill,{.521,.485,.449})
  color(root.label,{.98,.85,.52})
  assert(root.count.text=="3")
  assert(table.getn(root.deco.metal)==12)
  print("PASS class:",key)
end
stored=12;tick();assert(root.count.text=="12")
local startReads=reads
local firstGlow=root.glow.alpha
for i=1,120 do clock=clock+1/120;arg1=1/120;driver.scripts.OnUpdate() end
assert(reads-startReads<=32 and reads-startReads>=28,"stored count polling not capped")
assert(root.glow.alpha~=firstGlow,"level-up breath stopped")
stored=13
for i=1,4 do clock=clock+1/120;arg1=1/120;driver.scripts.OnUpdate() end
assert(root.count.text=="13","new stored level delayed beyond sampling window")
root.scripts.OnClick();assert(opened==1)
stored=0;for i=1,10 do tick() end;assert(not root.visible)
stored=5;tick();assert(root.visible and root.count.text=="5")
native=false;C.sync();assert(not owned and not root.visible and not C.part.get())
C.part.set(true);assert(native and owned);tick();assert(root.visible and root.count.text=="5")
AZS_RUN={sl=5}
local nativeReads=reads
for i=1,120 do clock=clock+1/120;arg1=1/120;driver.scripts.OnUpdate() end
assert(reads==nativeReads,"native published stored levels must not call getter")
AZS_RUN.sl=6;clock=clock+1/120;arg1=1/120;driver.scripts.OnUpdate()
assert(root.count.text=="6" and reads==nativeReads,"native level-up count must update immediately")
AZS_RUN.sl=0;for i=1,10 do tick() end;assert(not root.visible)
for _,t in ipairs(root.textures) do assert(not string.find(t.file,"Book") and not string.find(t.file,"Tome")) end
print("PASS count, native setting sync, click, zero-level visibility, top jewel centered anchor and isolated saved-position migration, actual binding changes, unbound action, and geometry")
