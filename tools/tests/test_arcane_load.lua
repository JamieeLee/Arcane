-- Load all production Lua modules in TOC order, build real options hub
-- against an abstract legacy-frame implementation, click the new scale row.
table.getn = function(t) return #t end
math.mod = math.fmod
getglobal=function(n)return _G[n]end
getfenv=function()return _G end
local frames, created={},{}
local function region(parent,name,kind)
 local f={p=parent,s=1,w=100,h=100,scripts={},visible=true,name=name,kind=kind}
 local functions={}
 function functions:GetParent()return self.p end
 function functions:GetScale()return self.s end
 function functions:SetScale(v)self.s=v end
 function functions:GetEffectiveScale()return self.s*(self.p and self.p:GetEffectiveScale() or 1)end
 function functions:GetWidth()return self.w end
 function functions:GetHeight()return self.h end
 function functions:SetWidth(v)self.w=v end
 function functions:SetPoint(...)self.point={...} end
 function functions:SetChecked(v)self.checked=v end
 function functions:GetChecked()return self.checked end
 function functions:SetVertexColor(...)self.color={...} end
 function functions:SetHeight(v)self.h=v end
 function functions:SetScript(k,v)self.scripts[k]=v end
 function functions:GetScript(k)return self.scripts[k]end
 function functions:SetText(v)self.text=v end
 function functions:GetText()return self.text end
 function functions:GetName()return self.name end
 function functions:Show()self.visible=true end
 function functions:Hide()self.visible=false end
 function functions:IsShown()return self.visible end
 function functions:GetFrameLevel()return 1 end
 function functions:GetFrameStrata()return 'MEDIUM'end
 function functions:CreateTexture()return region(self,nil,'Texture')end
 function functions:CreateFontString()return region(self,nil,'FontString')end
 function functions:GetObjectType()return self.kind end
 function functions:GetFont()return 'font',12,'' end
 function functions:GetStringWidth()return 30 end
 function functions:GetStringHeight()return 12 end
 function functions:GetLeft()return 10 end
 function functions:GetTop()return 500 end
 function functions:GetRight()return self.w+10 end
 function functions:GetBottom()return 500-self.h end
 function functions:GetCenter()return 400,300 end
 function functions:GetChildren()return end
 function functions:GetRegions()return end
 function functions:GetPoint()return 'CENTER',UIParent,'CENTER',0,0 end
 function functions:GetNumPoints()return 1 end
 local function noop() end
 setmetatable(f,{__index=function(_,k)
    if functions[k] then return functions[k] end
    if k:find('^Set') or k:find('^Enable') or k:find('^Register') or k:find('^Clear') or k:find('^Unregister') then return noop end
 end})
 if name then _G[name]=f;frames[name]=f end
 table.insert(created,f)
 return f
end
UIParent=region(nil,'UIParent','Frame');UIParent.w=1600;UIParent.h=900
WorldFrame=region(nil,'WorldFrame','Frame')
function CreateFrame(kind,name,parent) return region(parent,name,kind) end
function GetTime() return 1 end
function GetLocale()return 'enUS'end
function GetScreenWidth()return 1600 end
function GetScreenHeight()return 900 end
SlashCmdList={}
UISpecialFrames={}
local n=0
for line in io.lines('Arcane.toc') do
 if line:match('%.lua$') then
  n=n+1
  local ok,e=pcall(dofile,''..line)
  assert(ok,line..': '..tostring(e))
 end
end
local C=Arcane
assert(#C.parts==28,'part count '..tostring(#C.parts))
local rows={}
for _,part in ipairs(C.parts) do rows[part.key]=part end
assert(rows.uiScale and rows.hudSize and rows.uiScale ~= rows.hudSize)
assert(rows.uiScale.getScale()==1 and rows.hudSize.getScale()==1)
for k,v in pairs(rows) do
 if k~='bar' then assert(v.getScale and v.setScale,'missing scale control: '..k) end
end
C.ToggleHub()
assert(ArcaneOptions:IsShown())
-- Initialize the real skill bar and level-up frames, not just their
-- module registrations. The hub above is deliberately usable pre-init.
for _,init in ipairs(C.inits) do
 local file=debug.getinfo(init,"S").source
 if file=="@SkillBar/Bar.lua" or file=="@Frames/LevelUps.lua" then init() end
end
-- The actual dynamically extended skill-panel rail jewel, not a fake
-- screen/ability-slot center, is the default anchor.
assert(ArcaneLevelUps.point[2]==ArcaneBar.deco.classGems[1])
assert(ArcaneLevelUps.point[3]=="CENTER" and ArcaneLevelUps.point[4]==0)
local levelMover
for _,m in ipairs(C.movers) do if m.key=="levelups" then levelMover=m end end
assert(levelMover)
local position=C.Root().pos or {};C.Root().pos=position
position.levelups={x=200,y=400}
C.ApplyPos(levelMover)
assert(ArcaneLevelUps.point[2]==UIParent and ArcaneLevelUps.point[1]=="TOPLEFT")
position.levelups=nil
C.ApplyPos(levelMover)
assert(ArcaneLevelUps.point[2]==ArcaneBar.deco.classGems[1])
local scaleRow
for _,row in ipairs(ArcaneOptions.rows) do if row.info.key=='uiScale' then scaleRow=row end end
assert(scaleRow and scaleRow.less and scaleRow.more)
assert(scaleRow.size.text=='100%')
assert(math.abs(ArcaneOptions:GetScale()-.8)<1e-6)
scaleRow.more.scripts.OnClick()
assert(scaleRow.size.text=='105%')
assert(ArcaneLevelUps.point[2]==ArcaneBar.deco.classGems[1])
assert(math.abs(ArcaneOptions:GetScale()-.84)<1e-6)
assert(rows.hudSize.getScale()==1)
scaleRow.less.scripts.OnClick()
assert(scaleRow.size.text=='100%')
assert(rows.hudSize.getScale()==1)
-- Exercise Creed's original nameplate option controls through the live hub button.
local function click(f)
 assert(f and f.scripts.OnClick,"missing clickable control")
 this=f
 f.scripts.OnClick()
 this=nil
end
local function findButton(parent,label,y)
 for _,f in ipairs(created) do
  if f.p==parent and f.kind=="Button" and f.text and f.text.text==label
     and (not y or (f.point and f.point[5]==y)) then return f end
 end
end
local hubButton=findButton(ArcaneOptions,"Arcane Nameplate Settings")
click(hubButton)
assert(ArcaneNameplatesOptions and ArcaneNameplatesOptions:IsShown())
assert(ArcaneNameplatesOptions:GetParent()==ArcaneOptions)
local panel=ArcaneNameplatesOptions
local presets={{0,.64,1},{1,.69,0},{.37,.78,1},{1,.44,0},{1,.95,.28},{1,.59,.81}}
local function eqColor(actual,expected)
 assert(actual and #actual>=3,"missing color")
 for j=1,3 do assert(math.abs(actual[j]-expected[j])<1e-8,"unexpected RGB channel "..j) end
end
local function swatchAt(x,y)
 for _,f in ipairs(created) do
  if f.p==panel and f.kind=="Button" and f.point and f.point[4]==x and f.point[5]==y and f.fill then return f end
 end
end
local function checkbox(key)
 for _,f in ipairs(created) do
  if f.p==panel and f.arcaneNameplatesOptionKey==key then return f end
 end
end
local db=C.DB("nameplates")
assert(C.ArcaneNameplatesBarColor("boss")==nil and C.ArcaneNameplatesBarColor("regular")==nil)
local titles={{"boss",-250},{"regular",-326}}
local prior=C.ArcaneNameplatesRefresh
local refreshes=0
C.ArcaneNameplatesRefresh=function(force) assert(force);refreshes=refreshes+1;prior(force) end
for _,row in ipairs(titles) do
 local category,y=row[1],row[2]
 local other=category=="boss" and "regular" or "boss"
 local otherColor=C.ArcaneNameplatesBarColor(other)
 for i,rgb in ipairs(presets) do
  local f=swatchAt(18+(i-1)*21,y-43)
  eqColor(f and f.fill.color,rgb)
  local oldRefreshes=refreshes
  click(f)
  assert(refreshes==oldRefreshes+1 and db[category.."BarColorOn"]==true)
  eqColor(db[category.."BarColor"],rgb)
  eqColor(C.ArcaneNameplatesBarColor(category),rgb)
  if otherColor then eqColor(C.ArcaneNameplatesBarColor(other),otherColor)
  else assert(C.ArcaneNameplatesBarColor(other)==nil) end
 end
 -- Test the legacy ColorSelect widget's live preview and Cancel restore.
 local picker=region(UIParent,"ArcaneTestColorPicker","Frame")
 ColorPickerFrame=picker
 function picker:SetColorRGB(r,g,b) self.rgb={r,g,b};if self.func then self.func() end end
 function picker:GetColorRGB() return unpack(self.rgb) end
 local primary=swatchAt(210,y-18)
 click(primary)
 assert(picker:IsShown())
 eqColor(picker.rgb,presets[6])
 picker:SetColorRGB(.21,.35,.67)
 eqColor(C.ArcaneNameplatesBarColor(category),{.21,.35,.67})
 picker.cancelFunc(picker.previousValues)
 eqColor(C.ArcaneNameplatesBarColor(category),presets[6])
 click(primary)
 picker:SetColorRGB(.16,.28,.44)
 eqColor(C.ArcaneNameplatesBarColor(category),{.16,.28,.44})
 local toggle=checkbox(category.."BarColorOn")
 toggle:SetChecked(nil);click(toggle)
 assert(C.ArcaneNameplatesBarColor(category)==nil)
 toggle:SetChecked(1);click(toggle)
 eqColor(C.ArcaneNameplatesBarColor(category),{.16,.28,.44})
 click(findButton(panel,"Reset",y-19))
 assert(C.ArcaneNameplatesBarColor(category)==nil)
end
-- Make sure visibility/health options remain independent of the color choices.
for _,key in ipairs({"showDebuffs","hideBossName","showShrunkName","showHealthText","showLevelBadges"}) do
 local b=checkbox(key);assert(b)
 local old=C.ArcaneNameplatesOption(key)
 if old then b:SetChecked(nil) else b:SetChecked(1) end
 click(b)
 assert(C.ArcaneNameplatesOption(key)==not old)
 b:SetChecked(old and 1 or nil);click(b)
 assert(C.ArcaneNameplatesOption(key)==old)
end
click(hubButton)
assert(not panel:IsShown())
print("PASS: actual hub button, all 12 Creed color presets, independent boss/regular colors, custom ColorSelect apply/cancel, checkbox, Reset and display options")
print('PASS: all '..n..' TOC Lua modules load; 28 hub rows; UI Scale live button click, HUD Size unchanged, and all part sizing controls present')
