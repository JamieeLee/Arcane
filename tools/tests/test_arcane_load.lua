-- Load all production Lua modules in TOC order, build real options hub
-- against an abstract legacy-frame implementation, click the new scale row.
table.getn = function(t) return #t end
math.mod = math.fmod
getglobal=function(n)return _G[n]end
getfenv=function()return _G end
local frames={}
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
local scaleRow
for _,row in ipairs(ArcaneOptions.rows) do if row.info.key=='uiScale' then scaleRow=row end end
assert(scaleRow and scaleRow.less and scaleRow.more)
assert(scaleRow.size.text=='100%')
assert(math.abs(ArcaneOptions:GetScale()-.8)<1e-6)
scaleRow.more.scripts.OnClick()
assert(scaleRow.size.text=='105%')
assert(math.abs(ArcaneOptions:GetScale()-.84)<1e-6)
assert(rows.hudSize.getScale()==1)
scaleRow.less.scripts.OnClick()
assert(scaleRow.size.text=='100%')
assert(rows.hudSize.getScale()==1)
-- Exercise the real nameplate settings panel entry point, not just its source.
C.ArcaneNameplatesToggleOptions(ArcaneOptions)
assert(ArcaneNameplatesOptions and ArcaneNameplatesOptions:IsShown())
assert(ArcaneNameplatesOptions:GetParent()==ArcaneOptions)
C.ArcaneNameplatesToggleOptions(ArcaneOptions)
assert(not ArcaneNameplatesOptions:IsShown())
print('PASS: all '..n..' TOC Lua modules load; 28 hub rows; UI Scale live button click, HUD Size unchanged, and all part sizing controls present')
