-- Load all production Lua modules in TOC order, build real options hub
-- against an abstract legacy-frame implementation, click the new scale row.
-- On the actual Lua 5.0 interpreter leave its library completely native.
-- On Lua 5.1 CI reproduce the legacy size rules for the same fixtures.
if _VERSION ~= "Lua 5.0" then dofile("tools/tests/lua50_tables.lua") end
math.mod = math.mod or math.fmod
getglobal=function(n)return _G[n]end
getfenv=function()return _G end
local frames, created={},{}
-- Model natural, unwrapped glyph advances independently of the label's
-- bounding rectangle. The old constant 30-unit measurement could never
-- reproduce the long-name regression. Quantize at the effective scale to
-- exercise font-size changes caused by pixel rounding as well.
local bossLayoutTest=arg and arg[1]=="boss-layout"
local function naturalWidth(f,size)
 local visible=string.gsub(string.gsub(f.text or "", "|c%x%x%x%x%x%x%x%x",""),"|r","")
 local units=0
 for glyph in (string.gmatch or string.gfind)(visible,"[%z\1-\127\194-\244][\128-\191]*") do
  if glyph==" " then units=units+.33
  elseif string.len(glyph)>1 then units=units+1
  elseif string.find(glyph,"%u") then units=units+.72
  else units=units+.62 end
 end
 local scale=f:GetEffectiveScale()
 local faceFactor=f.face and string.find(f.face,"LettersCJK",1,true) and 1.12 or 1
 return math.floor(units*(size or f.fontSize or 12)*scale*faceFactor+.5)/scale
end
local function region(parent,name,kind)
 local f={p=parent,s=1,w=100,h=100,scripts={},visible=true,name=name,kind=kind}
 local functions={}
 function functions:SetMovable(v)self.movable=v end
 function functions:SetClampedToScreen(v)self.clamped=v end
 function functions:SetToplevel(v)self.topLevel=v end
 function functions:EnableMouse(v)self.mouse=v end
 function functions:RegisterForDrag(v)self.dragButton=v end
 function functions:StartMoving()assert(self.movable);self.moving=true end
 function functions:StopMovingOrSizing()assert(self.moving);self.moving=false end
 function functions:SetMinMaxValues(a,b)self.minValue,self.maxValue=a,b end
 function functions:SetValueStep(v)self.valueStep=v end
 function functions:SetValue(v)
  assert(v>=self.minValue and v<=self.maxValue)
  local old=self.value
  self.value=v
  if old~=v and self.scripts.OnValueChanged then self.scripts.OnValueChanged() end
 end
 function functions:GetValue()return self.value end
 function functions:SetThumbTexture(t)self.thumb=t end
 function functions:GetParent()return self.p end
 function functions:GetScale()return self.s end
 function functions:SetScale(v)self.s=v end
 function functions:GetEffectiveScale()return self.s*(self.p and self.p:GetEffectiveScale() or 1)end
 function functions:GetWidth()return self.w end
 function functions:GetHeight()return self.h end
 function functions:SetWidth(v)self.w=v end
 function functions:SetPoint(a,b,c,d,e)
  self.point={a,b,c,d,e}
  self.points=self.points or {}
  self.points[self.point[1]]=self.point
 end
 function functions:ClearAllPoints()self.point=nil;self.points={} end
 function functions:SetTexture(v)self.texture=v end
 function functions:SetTexCoord(a,b,c,d,e,f,g,h)self.uv={a,b,c,d,e,f,g,h}; self.uvWrites=(self.uvWrites or 0)+1 end
 function functions:SetChecked(v)self.checked=v end
 function functions:GetChecked()return self.checked end
 function functions:SetVertexColor(a,b,c,d)self.color={a,b,c,d} end
 function functions:SetTextColor(a,b,c,d)self.textColor={a,b,c,d} end
 function functions:SetAlpha(v)self.alpha=v end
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
 function functions:SetFont(face,size,flags) self.face,self.fontSize,self.flags=face,size,flags;self.fontWrites=(self.fontWrites or 0)+1 end
 function functions:GetFont()return self.face or 'font',self.fontSize or 12,self.flags or '' end
 function functions:SetJustifyH(v)self.justifyH=v end
 function functions:SetJustifyV(v)self.justifyV=v end
 function functions:AddMessage(a,b,c,d,e,f,g) self.messages=self.messages or {};table.insert(self.messages,{a,b,c,d,e,f,g}) end
 function functions:Clear()self.messages={} end
 function functions:GetStringWidth()
  if not bossLayoutTest then return 30 end
  self.measureReads=(self.measureReads or 0)+1
  if (self.measureDelay or 0)>0 then self.measureDelay=self.measureDelay-1;return 0 end
  return naturalWidth(self)
 end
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
    if string.find(k,'^Set') or string.find(k,'^Enable') or string.find(k,'^Register') or string.find(k,'^Clear') or string.find(k,'^Unregister') then return noop end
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
ArcaneDB={bar={style=3,medallionSide="LEFT",scale=1},pos={stats={x=123,y=456}}}
local n=0
for line in io.lines('Arcane.toc') do
 if string.find(line,'%.lua$') then
  n=n+1
  local ok,e=pcall(dofile,''..line)
  assert(ok,line..': '..tostring(e))
 end
end
local C=Arcane
-- Exercise the actual player, party, XP and hurt drivers against a legacy
-- client whose fields only change on explicit native/publication events.
if arg and arg[1]=="unit-events" then
 local now, phase = 1, "playing"
 GetTime=function() return now end
 AZS_GetPhase=function() return phase end
 AZS_GetRunTime=function() return now end
 AZS_RUN={hp=900,hpm=1000,sh=0,lvl=8,xp=10,xpn=100}
 AZS_RUN_UPDATED=1
 local model={
  player={name="Hero",hp=900,hpm=1000,mp=90,mpm=100,level=8},
  party1={name="One",hp=500,hpm=1000,mp=60,mpm=100,level=7},
  party2={name="Two",hp=600,hpm=1000,mp=70,mpm=100,level=6},
 }
 local reads={}
 local function read(field,unit,default)
  local key=field..":"..unit
  reads[key]=(reads[key] or 0)+1
  local d=model[unit]
  if d and d[field]~=nil then return d[field] end
  return default
 end
 UnitExists=function(unit) return read("exists",unit,model[unit]~=nil) end
 UnitHealth=function(unit) return read("hp",unit,0) end
 UnitHealthMax=function(unit) return read("hpm",unit,0) end
 UnitMana=function(unit) return read("mp",unit,0) end
 UnitManaMax=function(unit) return read("mpm",unit,0) end
 UnitPowerType=function(unit) return read("power",unit,0) end
 UnitName=function(unit) return read("name",unit,nil) end
 UnitLevel=function(unit) return read("level",unit,1) end
 UnitClass=function(unit) read("class",unit,nil);return "Hunter","HUNTER" end
 UnitIsConnected=function(unit) return read("connected",unit,true) end
 UnitIsDeadOrGhost=function(unit) return read("dead",unit,false) end
 UnitBuff=function(unit,index) return read("buff",unit,nil) end
 UnitXP=function(unit) return read("xp",unit,20) end
 UnitXPMax=function(unit) return read("xpn",unit,100) end
 GetNumPartyMembers=function() return 2 end
 local reports={}
 C.Print=function(msg) table.insert(reports,msg) end
 for _,init in ipairs(C.inits) do
  local file=debug.getinfo(init,"S").source
  if file=="@Frames/Units.lua" or file=="@Frames/Party.lua" or file=="@Windows/Hurt.lua"
      or file=="@SkillBar/Styles.lua" or file=="@SkillBar/Bar.lua" then init() end
 end
 local function up(fn,key)
  for i=1,100 do local n,v=debug.getupvalue(fn,i);if n==key then return v end;if not n then break end end
  error("missing "..key)
 end
 local player,party,hurt,skill=ArcaneUnitsDriver,ArcanePartyDriver,ArcaneHurtDriver,ArcaneBarDriver
 local P=up(up(player.scripts.OnUpdate,"Tick"),"P")
 local rows=up(up(party.scripts.OnUpdate,"Step"),"rows")
 local H=up(up(hurt.scripts.OnUpdate,"Step"),"S")
 local stepXP=up(up(skill.scripts.OnUpdate,"Step"),"StepXP")
 local xp=up(stepXP,"xp")
 local function fire(f,e,arg)
  event,arg1=e,arg
  f.scripts.OnEvent()
 end
 local function tick(n)
  for i=1,n do
   now=now+1/60;arg1=1/60
   player.scripts.OnUpdate();party.scripts.OnUpdate();hurt.scripts.OnUpdate()
   stepXP(1/60,now,phase)
   assert(table.getn(reports)==0,reports[1])
  end
 end
 tick(1)
 assert(P.hpText.text=="900 / 1,000" and rows[1].hpText.text=="500 / 1,000")
 assert(rows[2].hpText.text=="600 / 1,000")
 reads={}
 tick(120)
 assert(not next(reads),"settled unit frames still query native fields")
 model.party1.hp=250
 fire(party,"UNIT_HEALTH","party1");fire(player,"UNIT_HEALTH","party1")
 tick(1)
 assert(reads["hp:party1"]==1 and reads["hpm:party1"]==1)
 assert(not reads["hp:party2"] and not reads["mp:party1"] and not reads["hp:player"])
 assert(rows[1].hpText.text=="250 / 1,000" and rows[2].hpText.text=="600 / 1,000")
 reads={}
 model.player.hp=400
 fire(player,"UNIT_HEALTH","player");fire(party,"UNIT_HEALTH","player")
 tick(1)
 assert(P.hpText.text=="400 / 1,000" and reads["hp:player"]==1 and not reads["mp:player"])
 assert(not reads["hp:party1"] and not reads["hp:party2"])
 reads={}
 model.party2.mp=25
 fire(party,"UNIT_MANA","party2");tick(1)
 assert(reads["mp:party2"]==1 and not reads["hp:party2"] and not reads["mp:party1"])
 assert(rows[2].data.mp==25)
 reads={}
 AZS_RUN.sh=120;AZS_RUN_UPDATED=2;fire(player,"CHAT_MSG_ADDON","AZSRUN")
 tick(1);assert(P.hp.shield==.12 and string.find(P.hpText.text,"+120",1,true))
 assert(not next(reads),"run shield publication read native unit data")
 -- Aura change reads that row alone and unchanged auras are not rescanned.
 fire(party,"UNIT_AURA","party1");tick(1)
 assert(reads["buff:party1"]==1 and not reads["buff:party2"])
 reads={};tick(10);assert(not next(reads))
 model.party2.dead=true;model.party2.hp=0
 fire(party,"UNIT_FLAGS","party2");fire(party,"UNIT_HEALTH","party2");tick(1)
 assert(rows[2].hpText.text=="Dead")
 model.party2={name="Replacement",hp=800,hpm=2000,mp=100,mpm=100,level=10}
 fire(party,"PARTY_MEMBERS_CHANGED");tick(1)
 assert(rows[2].name.text=="Replacement" and rows[2].hpText.text=="800 / 2,000")
 model.party2=nil;fire(party,"PARTY_MEMBERS_CHANGED");tick(160)
 assert(not rows[2].frame:IsShown(),"departed member did not fade away")
 -- Native XP alone changes outside a run; the level flash still uses
 -- the independent animation path already exercised in xp-animation.
 phase="ready";AZS_RUN_UPDATED=3;tick(1);reads={}
 tick(10);assert(not reads["xp:player"] and not reads["xpn:player"])
 model.player.xp=41;fire(skill,"PLAYER_XP_UPDATE","player");tick(1)
 assert(reads["xp:player"]==1 and string.find(xp.text.text,"41 / 100",1,true))
 -- Incoming and healing lists are read only on publication, even while
 -- the animation driver runs. Same-timestamp messages also invalidate.
 phase="playing";AZS_RUN_UPDATED=4
 AZS_TAKEN={{source="Wolf",dmg=10}};AZS_HEALING={{name="Heal",dmg=10}}
 tick(1);local taken=H.seen;local heal=H.healSeen
 tick(15);assert(H.seen==taken and H.healSeen==heal,"unchanged combat lists rebuilt")
 AZS_TAKEN[1].dmg=45;fire(hurt,"CHAT_MSG_ADDON","AZSTAKEN");tick(1)
 assert(H.seen.Wolf==45 and H.healSeen==heal and H.seen~=taken)
 AZS_HEALING[1].dmg=30;AZS_HEALING_UPDATED=2;tick(1)
 assert(H.healSeen.Heal==30)
 tick(18);assert(table.getn(H.live)>0,"damage/healing animation lost")
 print("PASS: native per-unit health/power, run shields, aura events, roster/fade, native XP, and event-driven damage/healing")
 return
end
-- Exercise production pet slots and the party's linked default, separately
-- from unrelated UI initialization. Model both summons and controllable pets.
if arg and arg[1]=="pet-layout" then
 ArcanePlayer=region(UIParent,"ArcanePlayer","Frame")
 for _,init in ipairs(C.inits) do
  local file=debug.getinfo(init,"S").source
  if file=="@Frames/Party.lua" or file=="@Windows/Pets.lua" then init() end
 end
 local function up(fn,key)
  for i=1,100 do
   local n,v=debug.getupvalue(fn,i)
   if not n then break end
   if n==key then return v end
  end
  error("Missing upvalue "..key)
 end
 local driver=ArcanePetBarDriver.scripts.OnUpdate
 local st=up(driver,"S")
 local pet=ArcanePetBar
 local party=ArcaneParty
 local partyMover,petPart
 for _,m in ipairs(C.movers) do if m.key=="party" then partyMover=m end end
 for _,p in ipairs(C.parts) do if p.key=="pets" then petPart=p end end
 assert(partyMover and petPart and party.point[2]==pet and party.point[3]=="BOTTOMLEFT")
 assert(pet.point[2]==ArcanePlayer and pet.point[4]==26 and pet.point[5]==-8)
 assert(pet.h==53)
 local groups={{key="wolf",name="Wolf",count=2,remaining=13},{key="raptor",name="Raptor",count=1}}
 local clock,groupReads=1,0
 GetTime=function() return clock end
 AZS_GetSummonGroups=function() groupReads=groupReads+1;return groups end
 C.hitValues={Bite={last=456},["Kill Command"]={last=360},["Raptor Strike"]={last=380},["Bestial Wrath"]={last=1400}}
 local function step(n)
  for i=1,(n or 1) do
   clock=clock+.11;arg1=.1;driver()
   assert(not st.broken,"pet driver stopped")
  end
 end
 step()
 assert(pet.visible and pet.h==112)
 local slots=st.slots
 assert(table.getn(slots)==8)
 assert(slots[1].kind=="summon" and slots[5].kind=="summon")
 assert(slots[1].button.w==34 and slots[5].button.w==34)
 assert(slots[2].button.w==22 and slots[2].button.h==22)
 assert(slots[1].button.point[4]==7 and slots[5].button.point[4]==24)
 assert(slots[1].button.point[5]==-7 and slots[5].button.point[5]==-62)
 assert(slots[2].button.point[5]==-13 and slots[6].button.point[5]==-68)
 assert(slots[1].time.text=="13" and slots[1].count.text=="2" and slots[2].time.text=="456")
 assert(slots[1].bezel.texture==C.ART.."Portrait" and slots[2].bezel.texture==C.ART.."Portrait")
 assert(math.abs(slots[1].bezel.w-34*.91)<1e-6 and math.abs(slots[2].bezel.w-22*.91)<1e-6)
 assert(slots[1].bezel.color[1]==C.BRONZE.rim[1] and slots[1].bezel.point[1]=="CENTER")
 assert(slots[2].circleParts[1].visible and not slots[2].coolParts[1].visible)
 local count=table.getn(created)
 step(8);assert(table.getn(created)==count,"settled pet strip allocated extra regions")
 local reads=groupReads
 for i=1,120 do clock=clock+1/60;arg1=1/60;driver() end
 assert(groupReads-reads>=17 and groupReads-reads<=21,"pet data reads must be bounded to about 10 Hz at 60 FPS")
 assert(table.getn(created)==count and pet.h==112 and slots[2].time.text=="456")
 C.hitValues.Bite.last=999
 step();assert(slots[2].time.text=="999","latest hit data must still refresh")
 C.hitValues.Bite.last=456
 -- Add/delete rows; the default party anchor stays linked to the changing bottom.
 local defaultPoint=party.point
 table.insert(groups,{key="imp",name="Imp",count=1})
 step();assert(pet.h==167 and party.point==defaultPoint and party.point[2]==pet)
 table.remove(groups);step();assert(pet.h==112)
 -- Manually saved party position is not re-anchored by the pet.
 C.Root().pos.party={x=300,y=500};C.ApplyPos(partyMover)
 local saved=party.point
 groups={groups[1]};step();assert(pet.h==57 and party.point==saved and party.point[2]==UIParent)
 groups={};step(15);assert(not pet.visible and pet.h==53 and party.point==saved)
 C.Root().pos.party=nil;C.ApplyPos(partyMover);assert(party.point[2]==pet)
 -- Real controllable pet actions retain the old 30-unit slots and row pitch.
 local actionReads,cooldownReads=0,0
 GetPetActionInfo=function(i)
  actionReads=actionReads+1
  if i<=6 then return "Action "..i,nil,"Interface\\Icons\\INV_Misc_QuestionMark",false,i==1,true,i==2 end
 end
 PetHasActionBar=function() return true end
 local cdStart=clock
 GetPetActionCooldown=function(i) cooldownReads=cooldownReads+1;if i==1 then return cdStart,2,1 end return 0,0,0 end
 local cast,auto
 CastPetAction=function(i) cast=i end
 TogglePetAutocast=function(i) auto=i end
 step()
 assert(pet.h==104 and slots[1].button.w==30 and slots[6].button.point[5]==-58)
 assert(slots[1].glow.visible and slots[2].glow.visible and slots[1].coolParts[20].visible)
 local oldReads,oldCD=actionReads,cooldownReads
 local before=slots[1].lastCutoff
 clock=clock+.09;arg1=.09;driver()
 assert(actionReads==oldReads and cooldownReads==oldCD,"render must not fetch action/cooldown data between reads")
 assert(slots[1].lastCutoff>before,"cooldown sweep must animate between data reads")
 arg1="LeftButton";slots[1].button.scripts.OnClick();assert(cast==1)
 arg1="RightButton";slots[2].button.scripts.OnClick();assert(auto==2)
 petPart.setScale(1.25);assert(math.abs(pet:GetScale()-1)<1e-6 and party.point[2]==pet)
 petPart.set(false);assert(pet.h==53 and not pet.visible and party.point[2]==pet)
 local disabledReads=actionReads;step(10);assert(actionReads==disabledReads,"disabled pets should not query native action data")
 petPart.set(true);step();assert(pet.h==104 and pet.visible)
 print("PASS: pet portrait/ability/action sizes, matching bronze ring, row geometry, cooldown/clicks, pool reuse, independent scale, and default/custom party anchors")
 return
end
-- Native event paths: no list recreation during stable frames, even while
-- countdowns, hits and cooldown sweeps continue to refresh.
if arg and arg[1]=="native-pet-events" then
 local now,runClock,groupReads,actionReads,cdReads=1,10,0,0,0
 GetTime=function() return now end
 AZS_GetRunTime=function() return runClock end
 AZS_PETS={};AZS_PETS_UPDATED=1
 local groups={{key="wolf",name="Wolf",count=2,remaining=13}}
 AZS_GetSummonGroups=function() groupReads=groupReads+1;return groups end
 local actionBar=false
 PetHasActionBar=function() return actionBar end
 GetPetActionInfo=function(i) actionReads=actionReads+1;if i==1 then return "Bite",nil,"BiteIcon",false,1,nil,nil end end
 GetPetActionCooldown=function(i) cdReads=cdReads+1;return now,2,1 end
 C.hitValues={Bite={last=456}}
 ArcanePlayer=region(UIParent,"ArcanePlayer","Frame")
 for _,init in ipairs(C.inits) do
  if debug.getinfo(init,"S").source=="@Windows/Pets.lua" then init() end
 end
 local driver=ArcanePetBarDriver
 local st
 for i=1,100 do local n,v=debug.getupvalue(driver.scripts.OnUpdate,i);if not n then break end;if n=="S" then st=v;break end end
 assert(st)
 local function tick(n)
  for i=1,n do now=now+1/60;arg1=1/60;driver.scripts.OnUpdate();assert(not st.broken) end
 end
 local function fire(e,a) event,arg1=e,a;driver.scripts.OnEvent() end
 tick(1)
 assert(groupReads==1 and st.slots[1].time.text=="13" and st.slots[2].time.text=="456")
 local watch=st.skillWatch
 tick(120);assert(groupReads==1 and st.skillWatch==watch and st.slots[1].time.text=="13")
 runClock=11;tick(8);assert(st.slots[1].time.text=="12","run clock countdown stopped")
 C.hitValues.Bite.last=999;tick(8);assert(st.slots[2].time.text=="999" and st.skillWatch==watch)
 C.hitValues["Kill Command"]={last=360};tick(8);assert(st.n==3 and st.skillWatch~=watch)
 groups[1].count=3;groups[1].remaining=12
 fire("CHAT_MSG_ADDON","AZSPETS");fire("CHAT_MSG_ADDON","AZSPETS");tick(1)
 assert(groupReads==2 and st.slots[1].count.text=="3","same-stamp publications must coalesce")
 AZS_PETS={};groups={};tick(1);assert(groupReads==3 and st.n==0)
 actionBar=true;fire("UNIT_PET","player");tick(1)
 assert(st.actions==1 and actionReads==10)
 local a,c=actionReads,cdReads
 tick(15);assert(actionReads==a and cdReads==c)
 fire("PET_BAR_UPDATE_COOLDOWN");tick(1);assert(actionReads==a and cdReads==c+1)
 watch=st.skillWatch;tick(60)
 assert(actionReads==a+10 and st.skillWatch==watch,"repair probe rebuilt unchanged actions")
 local part
 for _,p in ipairs(C.parts) do if p.key=="pets" then part=p end end
 part.set(false);a=actionReads;tick(120);assert(actionReads==a)
 part.set(true);tick(1);assert(st.actions==1 and ArcanePetBar.visible)
 print("PASS: published pet groups, pause-aware labels, hit updates, coalesced events, action/cooldown separation and repair probes")
 return
end
if arg and arg[1]=="summary-events" then
 local now,reads,phaseReads=1,0,0
 GetTime=function() return now end
 AZS_RUN={ph="ready"};AZS_END={};AZS_END_UPDATED=1
 AZS_GetRunSummary=function() reads=reads+1;return AZS_END end
 AZS_GetPhase=function() phaseReads=phaseReads+1;return AZS_RUN.ph end
 for _,init in ipairs(C.inits) do
  if debug.getinfo(init,"S").source=="@Windows/Summary.lua" then init() end
 end
 local driver=ArcaneSummaryDriver
 local st
 for i=1,100 do local n,v=debug.getupvalue(driver.scripts.OnUpdate,i);if not n then break end;if n=="S" then st=v;break end end
 assert(st)
 local function tick(n)
  for i=1,n do now=now+1/60;arg1=1/60;driver.scripts.OnUpdate();assert(not st.broken) end
 end
 tick(1);AZS_RUN.ph="playing";tick(120)
 assert(reads==0 and phaseReads==0 and not ArcaneSummary.visible)
 AZS_RUN.ph="dead";AZS_END={result="dead",t=100,kills=42,hero="Wolf"};tick(1)
 assert(st.result=="dead" and st.values.kills==42 and ArcaneSummary.visible)
 tick(180);assert(st.countedUp and reads==0 and phaseReads==0)
 local count=0;local format=C.Commas
 C.Commas=function(v) count=count+1;return format(v) end
 tick(120);assert(count==0,"settled summary formatted numbers again")
 local opened=st.openedAt
 AZS_END.kills=44;event,arg1="CHAT_MSG_ADDON","AZSEND";driver.scripts.OnEvent();tick(1)
 assert(st.openedAt==opened and st.values.kills==42,"same ending should preserve first summary")
 AZS_RUN.ph="ready";tick(1);AZS_RUN.ph="playing";tick(1);AZS_RUN.ph="dead"
 AZS_END.kills=55;event,arg1="CHAT_MSG_ADDON","AZSEND";driver.scripts.OnEvent();tick(1)
 assert(st.openedAt>opened and st.values.kills==55 and reads==0 and phaseReads==0)
 print("PASS: native run summary publication, same-stamp update, settled formatting, repeated outcome and no getter reads")
 return
end
-- Real timer with the unknown-zone fallback used by Onyxia's Lair and
-- with a known particle theme. Test motion, clock accuracy, pause and resize.
if arg and arg[1]=="timer-animation" then
 local now, raw, phase=1, 300, "playing"
 GetTime=function() return now end
 AZS_GetPhase=function() return phase end
 AZS_GetRunTime=function() return raw end
 AZS_GetRunLength=function() return 1200 end
 local nativeBossReads=0
 AZS_GetBosses=function() nativeBossReads=nativeBossReads+1;return {} end
 AZS_ZONE={zone="onyxia",zname="Onyxia's Lair",len=1200}
 AZS_ZONE_UPDATED=1
 AZS_RUN={}
 DEFAULT_CHAT_FRAME=region(nil,"TestChat","Frame")
 event="VARIABLES_LOADED";ArcaneTimerDriver.scripts.OnEvent()
 local function up(fn,key)
  for i=1,100 do
   local n,v=debug.getupvalue(fn,i)
   if not n then break end
   if n==key then return v end
  end
  error("Missing upvalue "..key)
 end
 local stepfn=up(ArcaneTimerDriver.scripts.OnUpdate,"Step")
 local W,S=up(stepfn,"W"),up(stepfn,"S")
 local db=up(stepfn,"db")
 local function step(n,advance)
  for i=1,n do
   now=now+1/120
   if advance then raw=raw+1/120 end
   arg1=1/120
   ArcaneTimerDriver.scripts.OnUpdate()
   assert(S.errors==0,DEFAULT_CHAT_FRAME.messages and DEFAULT_CHAT_FRAME.messages[1][1] or "timer error")
  end
 end
 step(600,true)
 assert(W.root.visible and W.fillA.visible and W.fillB.visible)
 assert(string.find(W.title.text,"Onyxia",1,true))
 assert(W.flow1.visible and W.flow2.visible and W.spark.visible and W.head.visible)
 local u, v, head = W.flow1.uv[1], W.flow2.uv[1], W.head.color[4]
 local count=W.flow1.uvWrites
 step(120,true)
 assert(W.flow1.uv[1]~=u and W.flow2.uv[1]~=v and W.head.color[4]~=head)
 assert(W.flow1.uvWrites-count<120,"redundant full-rate UV updates during slow fill")
 assert(math.abs(W.fillA.w+W.fillB.w-S.width*S.fill)<=.031251)
 assert(W.clock.text==C.Clock(raw),"clock inaccurate")
 local hasParticle=false
 for _,p in ipairs(S.parts) do if p.on and p.tex.visible then hasParticle=true end end
 assert(hasParticle,"timer particles absent")
 -- Ongoing slow animation in pause; exact settled width.
 phase="paused";step(240,false)
 count=W.flow1.uvWrites
 local start=W.flow1.uv[1]
 step(120,false)
 assert(W.flow1.uv[1]~=start and W.flow1.uvWrites-count<=65)
 assert(W.clock.text==C.Clock(raw))
 db.flow=false;step(120,false)
 assert(not W.flow1.visible and not W.flow2.visible and not W.shine.visible)
 assert(W.spark.visible and W.head.visible)
 db.flow=true;step(120,false)
 assert(W.flow1.visible and W.flow2.visible)
 phase="playing";AZS_ZONE={zone="brm",zname="Blackrock Mountain",len=1200};AZS_ZONE_UPDATED=2
 step(600,true)
 assert(S.themeKey=="brm" and string.find(W.title.text,"Blackrock",1,true))
 assert(S.motif==C.TimerData.MOTIFS.embers)
 -- Live schedule HP comes from the documented AZS_UNITS list. A guardian
 -- with the same name may not be matched to the scheduled boss, and no
 -- separate native boss/debuff getter is needed.
 local R=up(stepfn,"R")
 AZS_SCHEDULE={{at=300,name="Scheduled",state="up",final=1}}
 AZS_UNITS={{kind="guardian",name="Scheduled",hp=1,hpm=100,state=1},
            {kind="boss",name="Scheduled",hp=75,hpm=100,state=0}}
 event,arg1="CHAT_MSG_ADDON","AZSBOSSES";ArcaneTimerDriver.scripts.OnEvent();step(20,true)
 assert(R.sched[1].hp==.75 and not R.sched[1].enraged)
 AZS_UNITS[2].hp,AZS_UNITS[2].state=25,1
 event,arg1="CHAT_MSG_ADDON","AZSUNITS";ArcaneTimerDriver.scripts.OnEvent();step(1,true)
 assert(R.sched[1].hp==.25 and R.sched[1].enraged)
 assert(nativeBossReads==0,"timer rebuilt the native boss/debuff list")
 C.timerReset();step(120,true)
 assert(math.abs(W.fillA.w+W.fillB.w-S.width*S.fill)<=.031251)
 print("PASS: Onyxia fallback and ember timer, two scrolling flows, flicker, particles, pause, options, exact clock and resize")
 return
end
-- Actual XP state machine: visual frame rate is independent of pace text.
if arg and arg[1]=="xp-animation" then
 local now, elapsed, reads=1,0,0
 GetTime=function() return now end
 AZS_GetRunTime=function() reads=reads+1;return elapsed end
 AZS_GetPhase=function() return "playing" end
 AZS_ZONE={run=1}
 AZS_RUN={xp=90,xpn=100,lvl=1}
 for _,init in ipairs(C.inits) do
  local file=debug.getinfo(init,"S").source
  if file=="@SkillBar/Styles.lua" or file=="@SkillBar/Bar.lua" then init() end
 end
 local function up(fn,key)
  for i=1,100 do
   local n,v=debug.getupvalue(fn,i)
   if n==key then return v end
   if not n then break end
  end
  error("missing "..key)
 end
 local step=up(up(ArcaneBarDriver.scripts.OnUpdate,"Step"),"StepXP")
 local xp,S=up(step,"xp"),up(step,"S")
 local function frames(n)
  for i=1,n do now=now+1/120;elapsed=elapsed+1/120;step(1/120,now,AZS_GetPhase()) end
 end
 frames(720)
 assert(reads<=63 and reads>=50,"pace read count "..reads)
 assert(string.find(xp.text.text,"Level 1",1,true) and string.find(xp.text.text,"xp/s",1,true))
 assert(xp.flowTex.visible and math.abs(xp.value-.9)<1e-6)
 AZS_RUN.xp,AZS_RUN.xpn,AZS_RUN.lvl=5,120,2
 frames(1)
 assert(S.wrap and S.flashLevel>.9 and string.find(xp.text.text,"Level 2",1,true))
 local sawEcho=false
 for i=1,240 do frames(1);if not S.wrap and xp.echoTex.visible then sawEcho=true end end
 assert(sawEcho and not S.wrap and math.abs(xp.value-5/120)<.001)
 assert(S.flashLevel==0 and string.find(xp.text.text,"5 / 120",1,true))
 print("PASS: actual XP text, 10Hz pace reads, immediate level text, level flash, wrap and pale echo")
 return
end
-- Identity reads are independent of cooldown sampling and animation.
if arg and arg[1]=="skill-events" then
 local now,phase=1,"playing"
 GetTime=function() return now end
 AZS_GetRunTime=function() return now end
 AZS_GetPhase=function() return phase end
 AZS_ZONE={run=1};AZS_RUN={xp=5,xpn=10,lvl=1}
 AZS_SPELLS={{key="one",spell=1,rank=1,cd=1,cdmax=2}}
 local reads, actions, gear={},{[1]="SpellOne"}, {[11]="RingOne"}
 local function mark(k) reads[k]=(reads[k] or 0)+1 end
 GetActionTexture=function(slot) mark("action:"..slot);return actions[slot] end
 HasAction=function(slot) return actions[slot] and 1 or nil end
 GetActionCooldown=function(slot) mark("cooldown:"..slot);return 1,2,1 end
 GetInventoryItemTexture=function(unit,slot) mark("jewel:"..slot);return gear[slot] end
 GetInventoryItemQuality=function(unit,slot) return gear[slot] and 2 end
 GetInventoryItemCooldown=function(unit,slot) mark("jcd:"..slot);return 1,2,1 end
 local reports={}
 C.Print=function(msg) table.insert(reports,msg) end
 for _,init in ipairs(C.inits) do
  local file=debug.getinfo(init,"S").source
  if file=="@SkillBar/Styles.lua" or file=="@SkillBar/Bar.lua" then init() end
 end
 C.cardsFade=0
 local driver=ArcaneBarDriver
 local function fire(e,a) event,arg1=e,a;driver.scripts.OnEvent() end
 local function frames(n)
  for i=1,n do now=now+1/60;arg1=1/60;driver.scripts.OnUpdate();assert(table.getn(reports)==0,reports[1]) end
 end
 frames(1)
 assert(reads["action:1"]==1 and reads["action:2"]==1 and reads["jewel:11"]==1)
 reads={};frames(120)
 for k in pairs(reads) do assert(not string.find(k,"^action:") and not string.find(k,"^jewel:"),"settled identity reread: "..k) end
 assert(reads["cooldown:1"] and reads["jcd:11"],"cooldown sampling was lost")
 reads={};actions[2]="SpellTwo";fire("ACTIONBAR_SLOT_CHANGED",2);frames(1)
 assert(reads["action:2"]==1 and not reads["action:1"] and not reads["jewel:11"],"slot event was not isolated")
 -- Replace an occupied slot with recorded casts. In Lua 5.0, clearing
 -- a list with nil retains the old table.insert length and breaks cast aging.
 reads={};actions[1]="ReplacementSpell";fire("ACTIONBAR_SLOT_CHANGED",1);frames(120)
 assert(reads["action:1"]==1,"replacement action must be read once")
 reads={};AZS_SPELLS[1].cd=.5;fire("CHAT_MSG_ADDON","AZSSPELLS");frames(1)
 assert(not reads["action:1"],"cooldown-only publication reread icons")
 AZS_SPELLS[1].rank=2;fire("CHAT_MSG_ADDON","AZSSPELLS");frames(1)
 assert(reads["action:1"]==1,"rank publication did not invalidate identities")
 reads={};fire("UNIT_INVENTORY_CHANGED","party1");frames(1)
 assert(not reads["jewel:11"],"other unit inventory touched our gear")
 gear[11]="RingTwo";fire("UNIT_INVENTORY_CHANGED","player");frames(1)
 assert(reads["jewel:11"]==1 and not reads["action:1"])
 reads={};phase="choosing";frames(1);phase="playing";frames(1)
 assert(reads["action:1"]==2 and reads["jewel:11"]==2,"card transition did not refresh identities")
 -- Published totem counts must not invoke the old getter or reconstruct
 -- the aggregate on each count tick; events cover same-stamp mutation.
 local state
 for i=1,100 do
  local n,v=debug.getupvalue(driver.scripts.OnUpdate,i)
  if not n then break end
  if n=="Step" then
   for j=1,100 do local k,x=debug.getupvalue(v,j);if not k then break end;if k=="S" then state=x;break end end
  end
 end
 assert(state)
 AZS_TOTEMS={{icon=actions[1],count=2}};AZS_TOTEMS_UPDATED=1
 AZS_GetTotems=function() error("unexpected native totem getter") end
 frames(1);local totals=state.totemCounts;assert(totals and totals.replacementspell==2)
 frames(120);assert(state.totemCounts==totals)
 AZS_TOTEMS[1].count=4;fire("CHAT_MSG_ADDON","AZSTOTEMS");frames(1)
 assert(state.totemCounts~=totals and state.totemCounts.replacementspell==4)
 print("PASS: native slot/inventory events, spell identity publications, zero idle icon reads and live cooldowns")
 return
end
-- Published minimap data must not depend on an extra native getter or
-- clipped render dt. Same-stamp events and coordinate-space readiness matter.
if arg and arg[1]=="minimap-events" then
 local runTime=10
 AZS_GetRunTime=function() return runTime end
 local pos={x=11,y=22,spaceId=3}
 AZS_GetPlayerPosition=function() return pos end
 AZS_GetLairs=function() error("redundant lair getter") end
 AZS_RUN={px=40,py=50}
 local function up(fn,key)
  for i=1,100 do
   local n,v=debug.getupvalue(fn,i)
   if not n then break end
   if n==key then return v end
  end
  error("Missing upvalue "..key)
 end
 for _,init in ipairs(C.inits) do
  if debug.getinfo(init,"S").source=="@Minimap/Chests.lua" then init() end
 end
 local driver=ArcaneChestsDriver
 local step=up(driver.scripts.OnUpdate,"Step")
 local notice,hero,lairList,stepLairs=up(step,"Notice"),up(step,"Hero"),up(step,"LairList"),up(step,"StepLairs")
 local S,L=up(notice,"S"),up(stepLairs,"L")
 local left=up(up(stepLairs,"PlaceLair"),"LairLeft")
 local function publish(p) event,arg1="CHAT_MSG_ADDON",p;driver.scripts.OnEvent() end
 local x,y,space=hero()
 assert(x==11 and y==22 and space==3)
 pos=nil;assert(hero()==nil,"must not reuse old-world coordinates")
 local lair={state="empty",left=15}
 AZS_LAIRS={lair};AZS_LAIRS_UPDATED=1
 assert(lairList()==AZS_LAIRS)
 stepLairs(lairList(),.1,nil);assert(left(lair)==15)
 runTime=14;stepLairs(lairList(),.1,nil);assert(left(lair)==11)
 stepLairs(lairList(),.1,nil);assert(left(lair)==11,"paused clock must stop timer")
 lair.left=10;publish("AZSLAIRS")
 stepLairs(lairList(),.1,nil);assert(left(lair)==10,"same-stamp lair update was lost")
 AZS_LAIRS=nil;assert(lairList()==nil)
 AZS_ZONE_UPDATED=1;AZS_CHESTS_UPDATED=1
 local chests={{id=1}}
 notice(chests,0,.1,"playing");assert(S.seen[1] and not S.ping[1])
 chests[2]={id=2};publish("AZSCHESTS")
 notice(chests,1,.1,"playing");assert(S.ping[2]==1)
 notice(chests,2,.1,"playing");assert(S.ping[2]==1)
 notice({},3,.1,"ready");local seen=S.seen
 notice({},4,.1,"ready");assert(seen==S.seen,"ready phase recreated cache arrays")
 print("PASS: minimap publication-only identity, same-stamp chests/lairs, run-clock countdown and current-world coordinates")
 return
end
-- Check classification before combat intake, not after a timed rescan.
if arg and arg[1]=="number-events" then
 local N=C.Numbers
 local now,phase,phaseReads=1,"playing",0
 GetTime=function() return now end
 AZS_GetPhase=function() phaseReads=phaseReads+1;return phase end
 AZS_RUN={ph=phase};AZS_UNITS_UPDATED=1
 AZS_UNITS={{kind="guardian",name="First"},{kind="elite",name="Ordinary"}}
 N.Config.InitDB();N.CombatAPI.active=true
 C.cardsFade=0;C.cardsUp=false
 local expected="First"
 N.CombatAPI.ReadEvents=function()
  local names=N.Combat.bossNames
  if expected then assert(names[expected],"new boss was not classified before hit intake")
  else assert(next(names)==nil,"stale encounter names") end
  assert(not names.Ordinary,"ordinary elites must not receive boss treatment")
 end
 local function frames(n)
  for i=1,n do now=now+1/60;N.Lifecycle.OnFrame();assert(N.Lifecycle.errors==0,"combat text driver failed") end
 end
 local function publish(prefix) event,arg1="CHAT_MSG_ADDON",prefix;ArcaneNumbersDriver.scripts.OnEvent() end
 frames(1);local n=phaseReads
 frames(120);assert(phaseReads==n,"idle combat frames rebuilt boss-name index")
 AZS_UNITS[1].name="Second";expected="Second";publish("AZSUNITS")
 frames(1);assert(not N.Combat.bossNames.First)
 AZS_UNITS[1]={kind="final",name="Third"};expected="Third";AZS_UNITS_UPDATED=2
 frames(1);assert(not N.Combat.bossNames.Second)
 phase,expected="ready",nil;AZS_RUN.ph=phase;frames(1)
 phase,expected="playing","Third";AZS_RUN.ph=phase;publish("AZSZONE");frames(1)
 assert(not C.Poll.Kick("numbers.boss_names"),"obsolete timer still registered")
 print("PASS: combat text classifies encounters on published unit/phase changes before hit intake")
 return
end

-- Separate execution mode exercises the actual timer and animated boss rows
-- without the rest of the hub test changing their fixtures.
if arg and arg[1]=="boss-layout" then
 local width=tonumber(arg[2]) or 380
 ArcaneDB.bosses={width=width}
 local now=1
 GetTime=function() return now end
 local bosses,guards={},{}
 local bossPhase="playing"
 AZS_GetPhase=function() return bossPhase end
 AZS_GetRunTime=function() return now end
 local bossReads, guardReads = 0, 0
 AZS_GetBosses=function() bossReads=bossReads+1;return bosses end
 AZS_GetGuardians=function() guardReads=guardReads+1;return guards end
 local reports={}
 C.Print=function(message) table.insert(reports,message) end
 event="VARIABLES_LOADED";ArcaneTimerDriver.scripts.OnEvent()
 assert(C.timerRoot,"real timer must initialize")
 for _,init in ipairs(C.inits) do
  if debug.getinfo(init,"S").source=="@Frames/Bosses.lua" then init() end
 end
 local root=ArcaneBosses
 local parts={}
 for _,part in ipairs(C.parts) do parts[part.key]=part end
 local function near(a,b)
  assert(math.abs(a-b)<1e-6,tostring(a).." ~= "..tostring(b))
 end
 local function anchorGap()
  assert(root.point[1]=="TOP" and root.point[2]==C.timerRoot and root.point[3]=="BOTTOM")
  near(-root.point[5]*root:GetEffectiveScale(),20*C.timerRoot:GetEffectiveScale())
 end
 -- Vary game/client scale, Arcane-wide scale and each local setting.
 for _,game in ipairs({.65,.8,1,1.2}) do
  UIParent.s=game
  for _,global in ipairs({.5,.8,1,1.25,1.8}) do
   C.SetUIScale(global)
   for _,timerScale in ipairs({.6,1,1.6}) do
    parts.timer.setScale(timerScale)
    for _,bossScale in ipairs({.6,1,1.6}) do
     parts.bosses.setScale(bossScale)
     near(root:GetScale(),.8*global*bossScale)
     near(C.timerRoot:GetScale(),.8*global*timerScale)
     anchorGap()
    end
   end
  end
 end
 -- Resetting the timer itself must refresh the clearance, even without an
 -- Arcane-wide scaling or frame-position update.
 C.timerReset();anchorGap()
 ArcaneDB.pos.bosses={x=123,y=456}
 parts.timer.setScale(.6)
 assert(root.point[1]=="TOPLEFT" and root.point[2]==UIParent)
 near(root.point[4]*root:GetScale(),123)
 near(root.point[5]*root:GetScale(),456)
 C.SetUIScale(.8)
 near(root.point[4]*root:GetScale(),123)
 near(root.point[5]*root:GetScale(),456)
 ArcaneDB.pos.bosses=nil
 C.SetUIScale(1);parts.timer.setScale(1);parts.bosses.setScale(1);UIParent.s=1
 anchorGap()
 near(root:GetScale(), .8)
 local function publish(prefix)
  event="CHAT_MSG_ADDON";arg1=prefix or "AZSUNITS";ArcaneBossesDriver.scripts.OnEvent()
 end
 local function step(dt)
  now=now+dt;arg1=dt;ArcaneBossesDriver.scripts.OnUpdate()
  assert(table.getn(reports)==0,reports[1])
 end
 local debuffs={}
 for i=1,10 do debuffs[i]={icon="Spell"..i,remaining=8,duration=10,stacks=2} end
 local function unit(id,guardian,final)
  return {id=id,name="Long "..id.." Enemy",hp=543210,hpm=987654,awake=guardian,final=final,debuffs=debuffs}
 end
 local function active()
  local out={}
  for _,f in ipairs(created) do
   if f.p==root and f:IsShown() and f.point and f.point[1]=="TOP" and f.point[2]==root then
    table.insert(out,f)
   end
  end
  return out
 end
 local function rowLabels(f)
  local name,value
  for _,fs in ipairs(created) do
   if fs.kind=="FontString" and fs.point and fs.point[2] and fs.point[2].p==f
      and fs.point[2].point and fs.point[2].point[1]=="TOPLEFT" and fs.point[2].point[2]==f then
    if fs.point[1]=="BOTTOMLEFT" then name=fs
    elseif fs.point[1]=="BOTTOMRIGHT" or fs.point[1]=="CENTER" then value=fs end
   end
  end
  assert(name and value,"boss row labels missing")
  return name,value
 end
 local function labelFor(text)
  for _,f in ipairs(active()) do
   local name=rowLabels(f)
   if name.text==text then return name,f end
  end
  error("missing complete name: "..text)
 end
 local function checkRows(expected)
  local list=active()
  assert(table.getn(list)==expected,"expected "..expected.." visible rows, got "..table.getn(list))
  local bounds={}
  for _,f in ipairs(list) do
   local x,y=f.point[4],-f.point[5]
   local b={left=x-f.w/2,right=x+f.w/2,top=y,bottom=y+f.h}
   -- Include all visible debuff icons and their time labels, not only the nominal row.
   for _,icon in ipairs(created) do
    if icon.p==f and icon.data and icon:IsShown() then
     local a=icon.point
     assert(a and a[1]=="TOPLEFT" and a[3]=="BOTTOMLEFT")
     local bar=a[2]
     local barTop=-bar.point[5]
     local iconLeft=b.left+a[4]
     local bottom=y+barTop+bar.h-a[5]+icon.h+3
     assert(iconLeft>=b.left and iconLeft+icon.w<=b.right+.01,"debuff crossed row's width")
     b.bottom=math.max(b.bottom,bottom)
    end
   end
   -- Real name and value FontStrings occupy either different non-overlapping
   -- lanes above a boss or the name above/health inside a guardian.
   local name,value=rowLabels(f)
   local base=value.point[1]=="BOTTOMRIGHT" and 12 or 11
   assert(name.fontSize<=base and name.fontSize>=1)
   assert(naturalWidth(name)<=name.w-2+.001,
          "name would clip or show ellipses at width "..width..": "..tostring(name.text))
   if naturalWidth(name,base)<=name.w-2 then
    assert(name.fontSize==base,"short name was unnecessarily shrunk")
   elseif name.fontSize<base then
    assert(naturalWidth(name,name.fontSize+.5)>name.w-2-.001,"name did not use the largest fitting half-point size")
   end
   if value.point[1]=="BOTTOMRIGHT" then
    assert(name.point[4]+name.w<=f.w-value.w,"boss name and HP lanes intersect")
   end
   assert(b.bottom<=root.h+.01,"row extends beyond mover")
   table.insert(bounds,b)
  end
  for i=1,table.getn(bounds) do for j=i+1,table.getn(bounds) do
   local a,b=bounds[i],bounds[j]
   assert(a.right<=b.left or b.right<=a.left or a.bottom<=b.top or b.bottom<=a.top,
      "animated boss/guardian rows intersect")
  end end
 end
 -- Every visible row has ten debuffs offered, including at the narrowest width.
 bosses={unit("B1",false,true),unit("B2",false,false)}
 guards={unit("G1",true),unit("G2",true),unit("G3",true),unit("G4",true)}
 bosses[1].name="Hogger"
 bosses[2].name="Risen Knight"
 guards[1].name="Scholomance Dark Summoner"
 guards[2].name="Spectral Tutor"
 guards[3].name="Necrofiend"
 guards[4].name="Risen Construct";publish("AZSUNITS")
 step(.1);checkRows(6)
 -- The original entrance spring must actually move on screen, not just
 -- exist as a helper in source. It approaches the first slot smoothly.
 local firstRow=active()[1]
 local entrance=firstRow.point[5]
 assert(entrance>0 and entrance<10,"boss entrance animation was removed")
 local entranceAlpha=firstRow.alpha
 assert(entranceAlpha>0 and entranceAlpha<1,"boss must fade in")
 step(.05);checkRows(6)
 assert(firstRow.point[5]>0 and firstRow.point[5]<entrance,"boss entrance did not glide")
 assert(firstRow.alpha>entranceAlpha and firstRow.alpha<1,"entrance fade must progress during motion")
 local settledReads = bossReads + guardReads
 for i=1,30 do step(.05);checkRows(6) end
 assert(bossReads+guardReads==settledReads,"unchanged boss snapshot re-read")
 near(firstRow.point[5],0)
 -- Full labels, independent of the actual nameplate string's ellipsis
 -- behavior; the narrow test also exercises the colored ENRAGED suffix.
 local longName=labelFor("Scholomance Dark Summoner")
 bosses[1].name="High Inquisitor of the Crimson Cathedral";bosses[1].enraged=true;publish("AZSUNITS")
 step(.11);checkRows(6)
 local bossName=labelFor("High Inquisitor of the Crimson Cathedral  |cffff7a2aENRAGED|r")
 local shortName=labelFor("Spectral Tutor")
 assert(shortName.fontSize==11)
 local reads,writes=longName.measureReads,longName.fontWrites
 for i=1,20 do step(.05);checkRows(6) end
 guards[1].hp=guards[1].hp-4000;publish("AZSUNITS");step(.11);checkRows(6)
 assert(longName.measureReads==reads and longName.fontWrites==writes,
        "stable name was remeasured or refit during health updates")
 -- Native, global and local scale changes use the same real fit path.
 UIParent.s=.65;C.SetUIScale(1.25);parts.bosses.setScale(.75)
 step(.1);checkRows(6)
 assert(longName.measureReads>reads)
 reads=longName.measureReads
 C.SetLanguage("ja",false);step(.1);checkRows(6)
 assert(longName.face==C.FACE_CJK and longName.measureReads>reads)
 guards[2].name="闇の魔法を操るスコロマンスの召喚師";publish("AZSUNITS");step(.11);checkRows(6)
 assert(labelFor("闇の魔法を操るスコロマンスの召喚師")==shortName)
 guards[2].name="Spectral Tutor";publish();step(.11);checkRows(6)
 C.SetLanguage("en",false);UIParent.s=1;C.SetUIScale(1);parts.bosses.setScale(1)
 step(.1);checkRows(6)
 -- An enrage state change triggers only its own name fit; shorter names
 -- restore the default font immediately on the same row.
 bosses[1].enraged=false;publish("AZSUNITS");step(.11);checkRows(6)
 assert(labelFor("High Inquisitor of the Crimson Cathedral")==bossName)
 guards[1].name="Imp";publish("AZSUNITS");step(.11);checkRows(6)
 assert(labelFor("Imp")==longName and longName.fontSize==11)
 -- The client may return zero until a new font is measured. A pending
 -- fit must resume, not be permanently cached as fitting.
 longName.measureDelay=2
 guards[1].name="Scholomance Dark Summoner";publish();step(.11);step(.05);step(.05)
 checkRows(6);assert(labelFor("Scholomance Dark Summoner")==longName)
 -- Same-kind width changes must invalidate the previous fitted size, too.
 local newWidth=width<340 and width+1 or width-1
 if newWidth==339 then newWidth=341 end
 ArcaneDB.bosses.width=newWidth;step(.11);checkRows(6)
 ArcaneDB.bosses.width=width;step(.11);checkRows(6)
 for i=1,20 do step(.05);checkRows(6) end
 local firstHeight=root.h
 assert(firstHeight>2*44,"root must grow beyond two rows")
 -- Add/remove debuffs while units are already visible.
 local secondRow=active()[2]
 local oldY=secondRow.point[5]
 bosses[1].debuffs=nil;publish("AZSDEBUFFS");step(.1);checkRows(6)
 assert(secondRow.point[5]>oldY and secondRow.point[5]<oldY+22,"debuff collapse must glide")
 for i=1,30 do step(.05);checkRows(6) end
 assert(root.h<firstHeight)
 near(secondRow.point[5],oldY+22)
 local function icons(f)
  local n=0
  for _,icon in ipairs(created) do if icon.p==f and icon.data and icon:IsShown() then n=n+1 end end
  return n
 end
 bosses[1].debuffs=debuffs;publish("AZSDEBUFFS");step(.1);checkRows(6);near(root.h,firstHeight)
 assert(secondRow.point[5]<oldY+22 and secondRow.point[5]>oldY,"debuff expansion must glide, not jump")
 assert(icons(firstRow)==0,"new icons appeared before the neighboring bar moved")
 for i=1,40 do step(.025);checkRows(6) end
 near(secondRow.point[5],oldY); assert(icons(firstRow)>0,"reserved debuffs did not appear")
 -- Keep an entire dying row's slot until the original death fade completes.
 table.remove(bosses,1);publish("AZSUNITS");step(.1);checkRows(6)
 assert(firstRow.alpha>0 and firstRow.alpha<1,"death fade missing")
 near(secondRow.point[5],oldY);near(root.h,firstHeight)
 for i=1,150 do
  step(.05);checkRows(table.getn(active()))
  if firstRow:IsShown() then near(secondRow.point[5],oldY) end
 end
 checkRows(5);assert(root.h<firstHeight)
 -- Guardian re-pairing must keep the horizontal spring, including
 -- a lone former left-hand guardian gliding toward the center.
 local thirdGuardian=active()[4]
 local gx=thirdGuardian.point[4]
 guards={guards[1],guards[2],guards[3]};publish("AZSUNITS");step(.1);checkRows(5)
 local crossed=false
 for i=1,150 do
  step(.05);checkRows(table.getn(active()))
  local x=thirdGuardian.point[4]
  if gx<0 and x>gx and x<0 then crossed=true end
 end
 checkRows(4)
 if width>=340 then assert(gx<0 and crossed and thirdGuardian.point[4]==0,"guardian re-pair slide was removed") end
 -- Reinsert the missing guardian, including the intermediate crossing.
 guards[4]=unit("G5",true);publish("AZSUNITS")
 step(.1);checkRows(table.getn(active()))
 if width>=340 then
  assert(table.getn(active())==4,"new guardian must wait while its partner glides out of the way")
  assert(thirdGuardian.point[4]<0 and thirdGuardian.point[4]>gx,"existing guardian must glide before the newcomer appears")
 end
 local appeared=false
 for i=1,60 do
  step(.025);checkRows(table.getn(active()))
  if table.getn(active())==5 and not appeared then
   appeared=true
   local newcomer
   for _,f in ipairs(active()) do
    if f~=thirdGuardian and f.point[4]>0 and math.abs(f.point[5]-thirdGuardian.point[5])<15 then newcomer=f end
   end
   if width>=340 then assert(newcomer and newcomer.alpha>0 and newcomer.alpha<1,"new guardian must fade in beside its partner") end
  end
 end
 checkRows(5)
 if width>=340 then near(thirdGuardian.point[4],gx);assert(appeared,"guardian never entered") end
 table.insert(bosses,unit("B3",false,true));publish("AZSUNITS");step(.1);checkRows(table.getn(active()))
 for i=1,60 do step(.025);checkRows(table.getn(active())) end
 checkRows(6)
 -- Clear the encounter, then exercise a real one-to-two-to-one transition
 -- at 60 FPS, including removal of the FIRST guardian, not only the last.
 bosses,guards={},{};publish("AZSUNITS")
 for i=1,150 do step(.025);checkRows(table.getn(active())) end
 checkRows(0)
 local function namedRow(id)
  for _,f in ipairs(active()) do
   for _,fs in ipairs(created) do
    if fs.kind=="FontString" and fs.point and fs.point[2] and fs.point[2].p==f
       and fs.text=="Long "..id.." Enemy" then return f end
   end
  end
 end
 guards={unit("Solo",true)};publish("AZSUNITS")
 for i=1,80 do step(1/60);checkRows(table.getn(active())) end
 checkRows(1)
 local solo=namedRow("Solo");assert(solo);near(solo.point[4],0)
 guards[2]=unit("Partner",true);publish("AZSUNITS")
 local newcomer
 local visibleWhileMoving=false
 for i=1,80 do
  step(1/60);checkRows(table.getn(active()))
  local f=namedRow("Partner")
  if f and not newcomer then
   newcomer=f;assert(f.alpha>0 and f.alpha<1,"paired entrant must fade")
   if width>=340 then
    assert(f.point[4]>0 and solo.point[4]<0,"second guardian entered before splitting")
   end
  end
  if f and f.alpha<1 and f.point[4]>0 then visibleWhileMoving=true end
 end
 checkRows(2);assert(newcomer)
 if width>=340 then assert(visibleWhileMoving and solo.point[4]<0 and newcomer.point[4]>0) end
 local liveX,liveY=newcomer.point[4],newcomer.point[5]
 guards={guards[2]};publish("AZSUNITS")
 local moved=false
 for i=1,120 do
  step(1/60);checkRows(table.getn(active()))
  if solo:IsShown() then
   near(newcomer.point[4],liveX);near(newcomer.point[5],liveY)
   assert(namedRow("Solo")==solo,"departing unit lost its original name during fade")
  elseif (width>=340 and newcomer.point[4]>0 and newcomer.point[4]<liveX)
      or (width<340 and newcomer.point[5]>liveY and newcomer.point[5]<0) then moved=true end
 end
 checkRows(1);assert(moved,"surviving guardian must slide after the departing one fades")
 near(newcomer.point[4],0);near(newcomer.point[5],0)
 -- A newcomer that disappears before its delayed fade must not leave
 -- a ghost slot, nor prevent the surviving guardian from recentering.
 guards[2]=unit("Transient",true);publish("AZSUNITS")
 for i=1,7 do step(1/60);checkRows(table.getn(active())) end
 table.remove(guards,2);publish("AZSUNITS")
 for i=1,120 do step(1/60);checkRows(table.getn(active())) end
 checkRows(1);near(newcomer.point[4],0);near(newcomer.point[5],0)
 -- Native getters are the source of truth, including awake state.
 -- The game may publish the run pulse or the lair/schedule without an
 -- AZSUNITS notification. None may be blocked on an unrelated stamp.
 guards={};bosses={};publish("AZSUNITS")
 for i=1,120 do step(1/60);checkRows(table.getn(active())) end
 checkRows(0)
 guards={unit("Silent Guardian",false)}
 AZS_LAIRS={{id=guards[1].id,state="asleep",left=0}}
 publish("AZSLAIRS")
 for i=1,30 do step(1/60) end
 checkRows(0)
 guards[1].awake=true;publish("AZSRUN") -- no unit or lair publication
 for i=1,60 do step(1/60);checkRows(table.getn(active())) end
 checkRows(1);assert(namedRow("Silent Guardian"))
 local beforeLairReads=bossReads+guardReads
 for i=1,120 do step(1/60) end
 assert(bossReads+guardReads==beforeLairReads,"idle render frames queried the native lists")
 guards[1].hp=1000;AZS_RUN={t=1};step(1/60)
 for i=1,12 do step(1/60) end
 local _,hpLabel=rowLabels(namedRow("Silent Guardian"))
 assert(string.find(hpLabel.text,"1,000",1,true) or string.find(hpLabel.text,"1.0K",1,true) or string.find(hpLabel.text,"1K",1,true),"run snapshot HP change did not render: "..tostring(hpLabel.text))
 guards[1].awake=0;publish("AZSLAIRS")
 for i=1,120 do step(1/60);checkRows(table.getn(active())) end
 checkRows(0)
 AZS_LAIRS=nil
 -- Run transitions must not stay blocked waiting for an unrelated unit
 -- update. The run pulse alone triggers the native encounter roster.
 bossPhase="ready";step(.016)
 AZS_ZONE_UPDATED=100;publish("AZSZONE");step(.016)
 guards={unit("Ready Guardian",true)}
 bossPhase="playing";AZS_RUN.t=2;publish("AZSRUN")
 for i=1,90 do step(1/60);checkRows(table.getn(active())) end
 checkRows(1);assert(namedRow("Ready Guardian"))
 bosses={unit("Scheduled Boss",false,false)};publish("AZSBOSSES")
 for i=1,90 do step(1/60);checkRows(table.getn(active())) end
 checkRows(2);assert(namedRow("Scheduled Boss"))
 C.BossProbe()
 assert(table.getn(reports)>=7 and string.find(reports[1],"phase=playing",1,true))
 local logged=table.concat(reports," ")
 assert(string.find(logged,"Scheduled Boss",1,true) and string.find(logged,"Ready Guardian",1,true) and string.find(logged,"AZSRUN=",1,true))
 reports={}
 bossPhase="ready";step(.016)
 for i=1,120 do step(1/60) end
 checkRows(0)
 -- Reproduce Jamie's live Naxxramas probe: normal native booleans,
 -- one awake guardian, no scheduled boss. The original failure was
 -- on the next sort after the first row had been populated.
 guards={
  {id=2214592601,name="Highlord Mograine",hp=68317,hpm=68317,awake=false},
  {id=2231369818,name="Thane Korth'azz",hp=62361,hpm=69110,awake=true},
  {id=2248147035,name="Lady Blaumeux",hp=68317,hpm=68317,awake=false},
  {id=2264924252,name="Sir Zeliek",hp=68317,hpm=68317,awake=false},
 }
 bosses={};bossPhase="playing";AZS_RUN={t=30.62,bu=0,ga=1}
 publish("AZSRUN");publish("AZSUNITS")
 for i=1,120 do step(1/60);checkRows(1) end
 local _,thaneRow=labelFor("Thane Korth'azz")
 guards[2].hp=50000;publish("AZSUNITS")
 for i=1,60 do step(1/60);checkRows(1) end
 local _,thaneHp=rowLabels(thaneRow)
 assert(string.find(thaneHp.text,"50",1,true),"live unit HP change not painted")
 guards[2].awake=false;guards[3].awake=true;publish("AZSUNITS")
 for i=1,120 do step(1/60);checkRows(table.getn(active())) end
 checkRows(1);labelFor("Lady Blaumeux")
 bossPhase="ready";step(.016)
 for i=1,120 do step(1/60) end
 checkRows(0)
 print("PASS: exact Naxxramas probe roster, Lua 5.0 remembered list sizes, health and guardian transition")
 print("PASS: native guardian state, independent run/lair/schedule publications, no unit latch or idle roster reads")
 print("PASS: boss name fitting, full text, cached metrics, language/scale/enrage/reuse, fade-slide and non-overlapping live rows at width "..width)
 return
end
local bannerHandler, nativeBanners, registrations, unregistrations=nil,false,0,0
local failRegistration, failHide=false,false
function AZS_IsHudShown(part) if part=="banners" then return nativeBanners end end
function AZS_SetHudShown(part,shown)
 if part=="banners" and not (failHide and not shown) then nativeBanners=shown end
end
function AZS_RegisterBannerHandler(fn)
 if failRegistration then return false end
 assert(not bannerHandler); bannerHandler=fn; registrations=registrations+1
end
function AZS_UnregisterBannerHandler(fn)
 assert(bannerHandler==fn); bannerHandler=nil; unregistrations=unregistrations+1
end
-- A native zone splash is a chain of FontStrings that is taller than
-- its parent frames. The legacy Region API exposes their owner's scale,
-- not GetEffectiveScale on the FontStrings themselves.
RaidWarningFrame=region(UIParent,'RaidWarningFrame','Frame')
RaidBossEmoteFrame=region(UIParent,'RaidBossEmoteFrame','Frame')
RaidWarningFrame.s=.85;RaidWarningFrame.h=36
RaidBossEmoteFrame.s=1.1;RaidBossEmoteFrame.h=28
local function relative(f) return f:GetEffectiveScale()/UIParent:GetEffectiveScale() end
local function anchoredTop(f)
 local p=f.point or {"TOP",UIParent,"TOP",0,-136}
 local ref=p[2]
 local y=p[3]=="BOTTOM" and ref:GetBottom()*relative(ref) or
  (ref==UIParent and UIParent:GetHeight() or ref:GetTop()*relative(ref))
 return (y+(p[5] or 0)*relative(f))/relative(f)
end
for _,f in ipairs({RaidWarningFrame,RaidBossEmoteFrame}) do
 f.GetTop=anchoredTop
 f.GetBottom=function(self)return self:GetTop()-self:GetHeight() end
end
ZoneTextFrame=region(UIParent,'ZoneTextFrame','Frame');ZoneTextFrame.s=.8
SubZoneTextFrame=region(UIParent,'SubZoneTextFrame','Frame');SubZoneTextFrame.s=1.15
function ZoneTextFrame:GetBottom()return 750/relative(self) end
function SubZoneTextFrame:GetBottom()return 730/relative(self) end
local function nativeLine(parent,name,top,bottom,size)
 local f=region(parent,name,"FontString");f.GetEffectiveScale=false
 f.top,f.bottom,f.fontSize=top,bottom,size
 f.GetTop=function(self)return self.top/relative(self:GetParent()) end
 f.GetBottom=function(self)return self.bottom/relative(self:GetParent()) end
 return f
end
ZoneTextString=nativeLine(ZoneTextFrame,"ZoneTextString",715,660,55)
PVPInfoTextString=nativeLine(ZoneTextFrame,"PVPInfoTextString",660,625,35)
-- At startup there may only be a standalone subzone, before the full splash.
SubZoneTextString=nativeLine(SubZoneTextFrame,"SubZoneTextString",715,680,30)
ZoneTextString:SetText("Duskwood")
PVPInfoTextString:SetText("Contested Territory")
SubZoneTextString:SetText("Raven Hill Cemetery")
local function nativeBottom(f)return f:GetBottom()*relative(f) end
local function nativeTop(f)return f:GetTop()*relative(f) end
assert(table.getn(C.parts)==29,'part count '..tostring(table.getn(C.parts)))
local rows={}
for _,part in ipairs(C.parts) do rows[part.key]=part end
assert(rows.uiScale and rows.hudSize and rows.uiScale ~= rows.hudSize)
assert(rows.uiScale.getScale()==1 and rows.hudSize.getScale()==1)
for k,v in pairs(rows) do
 if k~='bar' then assert(v.getScale and v.setScale,'missing scale control: '..k) end
end
-- Graphics controls own their CVars; loading/opening Arcane may not change them.
local cvars={noSpellEffects="0",spellEffectLevel="2"}
local writes={}
local rejectCVar, missingCVar
function GetCVar(k) if k==missingCVar then error("unsupported CVar") end; return cvars[k] end
function SetCVar(k,v)
 assert(cvars[k]~=nil)
 table.insert(writes,{k,v})
 if k==rejectCVar then error("denied CVar") end
 cvars[k]=v
end
C.ToggleHub()
assert(ArcaneOptions:IsShown())
local slider=ArcaneOptions.effects
assert(slider and slider.mouse and slider.minValue==0 and slider.maxValue==3 and slider.valueStep==1)
assert(slider:GetValue()==3 and table.getn(writes)==0)
slider:SetValue(0)
assert(cvars.noSpellEffects=="1" and cvars.spellEffectLevel=="2" and table.getn(writes)==1)
slider:SetValue(1)
assert(cvars.noSpellEffects=="0" and cvars.spellEffectLevel=="0" and table.getn(writes)==3)
slider:SetValue(2)
assert(cvars.noSpellEffects=="0" and cvars.spellEffectLevel=="1" and table.getn(writes)==4)
slider:SetValue(3)
assert(cvars.spellEffectLevel=="2" and table.getn(writes)==5)
C.ToggleHub()
cvars.spellEffectLevel="0"
C.ToggleHub()
assert(slider:GetValue()==1 and table.getn(writes)==5,"external graphics setting must be respected")
C.ToggleHub();missingCVar="spellEffectLevel";C.ToggleHub()
assert(not slider.mouse and not slider.available and table.getn(writes)==5)
slider:SetValue(2);assert(table.getn(writes)==5)
C.ToggleHub();missingCVar=nil;C.ToggleHub()
assert(slider.mouse and slider:GetValue()==1 and table.getn(writes)==5)
rejectCVar="spellEffectLevel"
slider:SetValue(3)
assert(slider:GetValue()==1 and cvars.spellEffectLevel=="0" and table.getn(writes)==6)
rejectCVar=nil
-- Test actual group layout and control bounds, not the former half-split.
local seen={}
assert(table.getn(ArcaneOptions.rows)==table.getn(C.parts))
for _,row in ipairs(ArcaneOptions.rows) do
 local key=row.info.key
 assert(not seen[key],key.." appears twice")
 seen[key]=true
 assert(row:IsShown() and row.point[4]>=0 and row.point[5]<=0)
 assert(-row.point[5]+row.h<=ArcaneOptions.h)
 if row.more then assert(row.less and row.size and row.point[4]+296<=ArcaneOptions.w) end
end
assert(ArcaneOptions.rows[1].info.key=="uiScale" and ArcaneOptions.rows[2].info.key=="hudSize")
for key in pairs(rows) do assert(seen[key],"hidden settings part "..key) end
local function assertDraggable(f)
 assert(f.movable and f.clamped and f.mouse and f.topLevel and f.dragButton=="LeftButton")
 f.scripts.OnDragStart();assert(f.moving)
 f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER",64,48)
 f.scripts.OnDragStop();assert(not f.moving)
end
assertDraggable(ArcaneOptions)
ArcaneOptions.lang.scripts.OnClick()
local language=ArcaneLanguageMenu
assert(language:IsShown() and language:GetParent()==UIParent)
assertDraggable(language)
local languagePoint=language.point
C.ToggleHub()
assert(language:IsShown(),"language must stay independent of hub")
C.ToggleHub()
ArcaneOptions.lang.scripts.OnClick()
ArcaneOptions.lang.scripts.OnClick()
assert(language:IsShown() and language.point==languagePoint,"language reopens at dragged position")
ArcaneOptions.lang.scripts.OnClick()
print("PASS: complete grouped hub; native four-step spell effects setting, readback, errors and independent language dragging")

-- Initialize the real skill bar and level-up frames, not just their
-- module registrations. The hub above is deliberately usable pre-init.
for _,init in ipairs(C.inits) do
 local file=debug.getinfo(init,"S").source
 if file=="@Frames/Units.lua" or file=="@Windows/Chat.lua" or file=="@SkillBar/Styles.lua" or file=="@SkillBar/Bar.lua" or file=="@Frames/LevelUps.lua" or file=="@Frames/NativeText.lua" or file=="@Frames/RunBanners.lua" then init() end
end
assert(ArcaneDB.bar.style==nil and ArcaneDB.bar.medallionSide==nil and ArcaneDB.pos.stats.x==123)
-- Verify every original class asset against independent measured ring geometry.
-- The mock records actual renderer anchors, sizes and texture references.
local measurements={
 hunter={{220,128,140},{292,128,140}},
 warrior={{220,128,140},{292,131,140}},
 paladin={{220,130,145},{292,130,143}},
 mage={{226,123,168},{292,129,141}},
 priest={{212,127,145},{291,137,130}},
 rogue={{220,128,144},{293,130,140}},
 shaman={{221,127,140},{293,127,140}},
 warlock={{220,128,140},{291,125,130}},
 druid={{220,129,142},{292,131,140}},
}
local baseU=76/110*.85
local deco=ArcaneBar.deco
local function almost(a,b) assert(math.abs(a-b)<1e-7,tostring(a).." ~= "..tostring(b)) end
local function anchor(region,point,relative,x,y)
 local a=region.points[point]
 assert(a and a[1]==point and a[2]==deco.frame and a[3]==relative)
 almost(a[4],x);almost(a[5],y)
end
local initialW,initialH=deco.frame:GetWidth(),deco.frame:GetHeight()
local originalClass,originalScale=UnitClass,ArcaneBar:GetScale()
local initialRegions=table.getn(created)
assert(table.getn(deco.metal)==4 and not deco.sigils and not deco.ends and not deco.hybridArcane)
local gem1,gem2=deco.classGems[1].point,deco.classGems[2].point
for _,scale in ipairs({.64,.8,1.12}) do
 ArcaneBar:SetScale(scale)
 for _,width in ipairs({initialW,initialW+120}) do
  deco.frame:SetWidth(width)
  for class,metrics in pairs(measurements) do
   UnitClass=function() return class,string.upper(class) end
   C.BarStyles.Theme(deco,C.BarStyles.Palette())
   for i,m in ipairs(metrics) do
    local emblem=deco.classEmblems[i]
    local u=emblem:GetWidth()/512
    local side=i==1 and "LEFT" or "RIGHT"
    local suffix=string.upper(string.sub(class,1,1))..string.sub(class,2)
    assert(emblem:IsShown() and emblem.texture==C.ART.."PanelEmblem"..suffix..(i==1 and "L" or "R"))
    almost(emblem:GetHeight()/256,u)
    almost(u*m[3],baseU*140)
    anchor(emblem,"TOPLEFT",side,(i==1 and 36 or -24)-m[1]*u,m[2]*u)
    if class=="hunter" then almost(u,baseU) end
   end
   local theme=C.BarStyleData[class]
   local expected=theme.jewel or theme.gem
   for i=1,2 do for c=1,3 do almost(deco.classGems[i].color[c],expected[c]) end end
   if class=="rogue" then
    almost(expected[1],.90);almost(expected[2],.74);almost(expected[3],.32)
    almost(C.BarStyles.Palette().gem[1],.67)
   end
   local baseRail=C.PANEL_RAIL or 8
   local railY=(16*76/110-baseRail)/2
   anchor(deco.railT,"TOPLEFT","TOPLEFT",44,railY)
   anchor(deco.railT,"TOPRIGHT","TOPRIGHT",-24,railY)
   anchor(deco.railB,"BOTTOMLEFT","BOTTOMLEFT",44,-railY)
   anchor(deco.railB,"BOTTOMRIGHT","BOTTOMRIGHT",-24,-railY)
   anchor(deco.fill,"TOPLEFT","TOPLEFT",44,-2)
   anchor(deco.fill,"BOTTOMRIGHT","BOTTOMRIGHT",-24,2)
   assert(deco.classGems[1].point==gem1 and deco.classGems[2].point==gem2)
   assert(deco.frame:GetWidth()==width and deco.frame:GetHeight()==initialH)
  end
 end
end
assert(table.getn(created)==initialRegions,"class switch allocated new regions")
UnitClass=originalClass
ArcaneBar:SetScale(originalScale)
deco.frame:SetWidth(initialW)
C.BarStyles.Theme(deco,C.BarStyles.Palette())
print("PASS: all 18 original emblems, uniform ring anchors across scales and widths, fixed seams, class jewels, and no hidden retired regions or repeated allocation")
-- Class changes must still propagate with the skill bar disabled and while
-- the native run loadout is not yet available.
local barRow=rows.bar
barRow.set(false)
local ctx={runId="test-run",localOwnerId="me"}
function AZS_GetMeterContext() return ctx end
local loadoutReady=false
function AZS_GetMeterLoadout()
 if loadoutReady then return {actors={me={classKey="rogue"}}} end
end
UnitClass=function() return "Hunter","HUNTER" end
local function pollClass()
 assert(C.Poll.Kick("class.theme"))
 ArcanePollDriver.scripts.OnUpdate()
end
pollClass()
assert(C.BarStyles.BookClassSuffix()=="Hunter")
local stamp=C.palStamp
loadoutReady=true
pollClass()
assert(C.BarStyles.BookClassSuffix()=="Rogue" and C.palStamp>stamp)
arg1=.05
ArcaneUnitsDriver.scripts.OnUpdate()
local badge,portrait
for _,f in ipairs(created) do
 if f.texture==C.ART.."Badge" then badge=f end
 if f.texture==C.ART.."Portrait" then portrait=f end
end
assert(badge and portrait)
almost(badge.color[1],.90);almost(badge.color[2],.74);almost(badge.color[3],.32)
almost(portrait.color[1],.95);almost(portrait.color[2],.79);almost(portrait.color[3],.44)
AZS_GetMeterContext=nil;AZS_GetMeterLoadout=nil;UnitClass=originalClass
for _,world in ipairs(C.worlds) do
 if debug.getinfo(world,"S").source=="@SkillBar/Styles.lua" then world() end
end
barRow.set(true)
-- Exercise native chat width clearing and restoration without hidden textures.
local chat=region(UIParent,"ChatFrame1","MessageFrame")
chat.w=430
rows.chat.set(true)
assert(chat:GetWidth()<430 and chat:GetWidth()>=200)
barRow.set(false)
arg1=.1;ArcaneChatDriver.scripts.OnUpdate()
assert(chat:GetWidth()==430 and chat.arcaneW==nil)
barRow.set(true)
rows.chat.set(true)
assert(chat:GetWidth()<430)
rows.chat.set(false)
assert(chat:GetWidth()==430 and chat.arcaneW==nil)
print("PASS: class propagation with skill bar disabled, delayed loadout retry, Rogue player badge/bronze portrait ring, and chat clearance restoration")
-- The XP caption is tied to the actual trough in both dimensions.
local xpCaption
for _,f in ipairs(created) do
 if f.kind=="FontString" and f.p and f.p.p and f.p.p.p==ArcaneBar
    and f.point and f.point[2]==f.p.p and f.csize==10 then xpCaption=f end
end
assert(xpCaption and xpCaption.justifyH=="CENTER")
assert(xpCaption.point[1]=="CENTER" and xpCaption.point[3]=="CENTER")
assert(xpCaption.point[4]==0 and xpCaption.point[5]==0)
assert(xpCaption:GetWidth()==xpCaption.p.p:GetWidth())
-- The run banner must not override a user's initially disabled native feed.
local run=ArcaneRunBanners
assert(run and run.kind=="MessageFrame" and not run:IsShown() and not bannerHandler)
local runWorld
for _,world in ipairs(C.worlds) do
 if debug.getinfo(world,"S").source=="@Frames/RunBanners.lua" then runWorld=world end
end
assert(runWorld)
local bannerRow
for _,row in ipairs(ArcaneOptions.rows) do if row.info.key=="runBanners" then bannerRow=row end end
assert(bannerRow and bannerRow.more and bannerRow.less)
nativeBanners=true
failRegistration=true;runWorld()
assert(nativeBanners and not run:IsShown() and not bannerHandler)
failRegistration=false;failHide=true;runWorld()
assert(nativeBanners and not run:IsShown() and not bannerHandler)
failHide=false;runWorld()
assert(not nativeBanners and run:IsShown() and bannerHandler)
assert(run.point[1]=="TOP" and run.point[2]==UIParent and run.point[3]=="TOP")
-- The warning must already clear a potential three-line splash before the
-- native subzone changes its anchor. No dependency on visibility or fade.
assert(nativeTop(RaidWarningFrame)<=590-16+1e-6,"native warning overlaps the reserved three-line location splash")
assert(nativeTop(RaidBossEmoteFrame)<=nativeBottom(RaidWarningFrame)-12+1e-6)
local function runTop()return UIParent:GetHeight()+run.point[5]*run:GetScale() end
assert(runTop()<=nativeBottom(RaidBossEmoteFrame)-16+1e-6)
-- Now the native client seats the subzone under the territory; its rendered
-- edge extends further below the parent than previously reserved.
SubZoneTextString.top,SubZoneTextString.bottom=625,570
event="ZONE_CHANGED_NEW_AREA";ArcaneNativeTextTheme.scripts.OnEvent()
assert(nativeTop(RaidWarningFrame)<=570-16+1e-6,"native warning overlaps the actual subzone line")
assert(runTop()<=nativeBottom(RaidBossEmoteFrame)-16+1e-6)
local settled = runTop()
-- Fade-out alone never changes the lane or touches native text.
ZoneTextFrame:Hide();SubZoneTextFrame:Hide()
event="ZONE_CHANGED";ArcaneNativeTextTheme.scripts.OnEvent()
assert(runTop()==settled and ZoneTextString:GetText()=="Duskwood")
assert(SubZoneTextString:GetText()=="Raven Hill Cemetery")
assert(not ZoneTextFrame:IsShown() and not SubZoneTextFrame:IsShown())
print("PASS: native warning and run banners reserve the full three-line location splash across scale, event order and fade")
assert(run.justifyH=="CENTER" and run.justifyV=="TOP" and run.face==C.Face(C.FONT))
local p=C.Pal().title
bannerHandler({id=1,boss=true,text="|cffff0000Hogger is defeated!|r"})
bannerHandler({id=2,boss=false,text="A new wave approaches!"})
assert(table.getn(run.messages)==2 and run.messages[1][1]=="Hogger is defeated!" and run.messages[2][1]=="A new wave approaches!")
assert(run.messages[1][2]==p[1] and run.messages[1][3]==p[2] and run.messages[1][4]==p[3])
local bannerMover
for _,m in ipairs(C.movers) do if m.key=="runBanners" then bannerMover=m end end
assert(bannerMover and bannerMover.active())
C.SetUnlocked(true);assert(bannerMover.box:IsShown())
C.SetUnlocked(false);assert(not bannerMover.box:IsShown())
local previous=C.Root().pos or {}; C.Root().pos=previous
previous.runBanners={x=266,y=422}; C.ApplyPos(bannerMover)
local savedPoint=run.point
event="ZONE_CHANGED_INDOORS";ArcaneNativeTextTheme.scripts.OnEvent()
assert(run.point==savedPoint,"location update must not override saved banner position")

assert(run.point[1]=="TOPLEFT" and run.point[2]==UIParent)
bannerRow.more.scripts.OnClick()
assert(math.abs(run:GetScale()-.84)<1e-6 and bannerRow.size.text=="105%")
assert(math.abs(run.point[4]*run:GetScale()-266)<1e-6)
bannerRow.less.scripts.OnClick()
assert(math.abs(run:GetScale()-.8)<1e-6 and bannerRow.size.text=="100%")
previous.runBanners=nil;C.ApplyPos(bannerMover)
bannerRow.scripts.OnClick()
assert(nativeBanners and not run:IsShown() and not bannerHandler and table.getn(run.messages)==0)
bannerRow.scripts.OnClick()
assert(not nativeBanners and run:IsShown() and bannerHandler)
runWorld();assert(registrations==3 and unregistrations==2 and table.getn(run.messages)==0)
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
assert(math.abs(run:GetScale()-.84)<1e-6)
assert(rows.hudSize.getScale()==1)
scaleRow.less.scripts.OnClick()
assert(scaleRow.size.text=='100%')
assert(rows.hudSize.getScale()==1)
local hudRow
for _,row in ipairs(ArcaneOptions.rows) do if row.info.key=='hudSize' then hudRow=row end end
assert(hudRow and hudRow.more and hudRow.less)
hudRow.more.scripts.OnClick()
assert(hudRow.size.text=="105%" and rows.uiScale.getScale()==1)
assert(math.abs(ArcaneBar:GetScale()-.84)<1e-6)
hudRow.less.scripts.OnClick()
assert(hudRow.size.text=="100%" and rows.uiScale.getScale()==1)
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
local hubButton=findButton(ArcaneOptions,"Nameplate settings")
click(hubButton)
assert(ArcaneNameplatesOptions and ArcaneNameplatesOptions:IsShown())
assert(ArcaneNameplatesOptions:GetParent()==UIParent)
assertDraggable(ArcaneNameplatesOptions)
local plateOptionsPoint=ArcaneNameplatesOptions.point
C.ToggleHub();assert(ArcaneNameplatesOptions:IsShown());C.ToggleHub()
click(hubButton);click(hubButton)
assert(ArcaneNameplatesOptions.point==plateOptionsPoint)
scaleRow.more.scripts.OnClick()
assert(math.abs(ArcaneNameplatesOptions:GetScale()-.84)<1e-6 and math.abs(language:GetScale()-.84)<1e-6)
scaleRow.less.scripts.OnClick()
local panel=ArcaneNameplatesOptions
local presets={{0,.64,1},{1,.69,0},{.37,.78,1},{1,.44,0},{1,.95,.28},{1,.59,.81}}
local function eqColor(actual,expected)
 assert(actual and table.getn(actual)>=3,"missing color")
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
local titles={{"boss",-276},{"regular",-352}}
local prior=C.ArcaneNameplatesRefresh
local refreshes=0
C.ArcaneNameplatesRefresh=function(force) assert(force);refreshes=refreshes+1;prior(force) end
local animated=checkbox("animateSpecialHealth")
assert(animated and db.animateSpecialHealth==false)
animated:SetChecked(1);click(animated)
assert(db.animateSpecialHealth==true and refreshes==1)
animated:SetChecked(nil);click(animated)
assert(db.animateSpecialHealth==false and refreshes==2)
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
-- A native renderer failure restores stock immediately and detaches after dispatch.
function run:AddMessage()error("render failure")end
bannerHandler({id=3,text="test"})
assert(nativeBanners and not run:IsShown() and bannerHandler)
runWorld()
assert(not bannerHandler and nativeBanners)
print("PASS: XP actual trough alignment; run-banner registration, fail-open behavior, native text/color, lower lane, mover, local/global scale and cleanup")
-- Build actual detailed settings windows via their public hub buttons.
event="VARIABLES_LOADED";ArcaneTimerDriver.scripts.OnEvent()
local timerButton=findButton(ArcaneOptions,"Boss timer settings")
local numbersButton=findButton(ArcaneOptions,"Damage number settings")
for _,entry in ipairs({{timerButton,"ArcaneTimerOptions"},{numbersButton,"ArcaneNumbersOptions"}}) do
 click(entry[1])
 local popup=_G[entry[2]]
 assert(popup and popup:IsShown() and popup:GetParent()==UIParent)
 assertDraggable(popup)
 local savedPoint=popup.point
 click(entry[1]);assert(not popup:IsShown())
 click(entry[1]);assert(popup:IsShown() and popup.point==savedPoint)
 C.ToggleHub();assert(popup:IsShown());C.ToggleHub()
 scaleRow.more.scripts.OnClick();assert(math.abs(popup:GetScale()-.84)<1e-6)
 scaleRow.less.scripts.OnClick()
 click(entry[1]);assert(not popup:IsShown())
end
-- Royal is the first-run/reset default, not a forced profile migration. Use
-- actual class updates and draw a live critical-hit widget through Animation.
local N=C.Numbers
local cfg=N.Config
assert(cfg.db.look=="royal" and cfg.db.royalJewels==true,"fresh profile must use class Royal")
local freshNumbers=ArcaneDB.numbers
ArcaneDB.numbers={look="custom",font=3,backdrop="gilded",royalJewels=false,enabled=false}
cfg.InitDB()
assert(cfg.db.look=="custom" and cfg.db.font==3 and cfg.db.backdrop=="gilded" and cfg.db.enabled==false and cfg.db.royalJewels==false)
assert(N.Looks.Backdrop({crit=true})=="NumGilded" and N.Looks.Font({crit=true})==3)
ArcaneDB.numbers={look="comic",font=2}
cfg.InitDB();assert(cfg.db.look=="comic" and cfg.db.font==2 and N.Looks.Backdrop({crit=true})=="NumBurst")
ArcaneDB.numbers=freshNumbers;cfg.InitDB()
click(numbersButton)
local popup=ArcaneNumbersOptions
popup.ShowPage("appearance")
N.Options.RefreshOptions()
assert(popup.royalJewels:IsShown() and popup.royalJewels.mark:IsShown())
local savedClass=UnitClass
local crit={born=1,lastHit=1,total=799,shown=799,count=1,crit=true,direct=true,onScreen=true,vis=1,
 bump=0,nudge=0,nudgeGoal=0,x=300,y=200,id=123}
assert(N.Combat.nLabels==0)
N.Combat.labels[1]=crit;N.Combat.nLabels=1
UnitClass=function()return "Hunter","HUNTER"end;pollClass()
N.Animation.Render(1.1,.016)
local widget=crit.w
assert(widget.backShown and widget.back.texture==C.ART.."NumGildedHunter" and widget.flashShown)
local regionCount=table.getn(created)
local originalClassLookup=C.BarStyles.BookClassSuffix
local classReads=0
C.BarStyles.BookClassSuffix=function()classReads=classReads+1;return originalClassLookup()end
for class,theme in pairs(C.BarStyleData) do
 UnitClass=function()return class,string.upper(class)end
 pollClass()
 local expected="NumGilded"..theme.emblem
 N.Animation.Render(1.12,.016)
 local reads=classReads
 for j=1,30 do assert(N.Looks.Backdrop(crit)==expected)end
 assert(classReads==reads,"class lookup repeated on stationary crits")
 assert(crit.w==widget and widget.back.texture==C.ART..expected and table.getn(created)==regionCount,
        "Royal class switch must reuse the same backdrop region")
end
C.BarStyles.BookClassSuffix=originalClassLookup
click(popup.royalJewels)
assert(not cfg.db.royalJewels and not popup.royalJewels.mark:IsShown())
N.Animation.Render(1.15,.016)
assert(widget.back.texture==C.ART.."NumGilded" and widget.flashShown and table.getn(created)==regionCount)
C.NumbersSlash("elemental")
assert(not popup.royalJewels:IsShown() and N.Looks.Backdrop({crit=true,school=4})=="NumFlame")
C.NumbersSlash("custom")
assert(not popup.royalJewels:IsShown() and N.Looks.Backdrop(crit)==nil)
C.NumbersSlash("reset")
assert(cfg.db.look=="royal" and cfg.db.royalJewels and popup.royalJewels:IsShown() and popup.royalJewels.mark:IsShown())
-- A non-crit does not acquire Royal plaque art, and retirement still uses the
-- original widget pool; the optional texture adds no regions.
crit.crit=false;N.Animation.Render(1.18,.016);assert(not widget.backShown and not widget.flashShown)
N.Combat.ClearAll();assert(not widget.holder:IsShown() and N.Combat.nLabels==0)
UnitClass=savedClass;pollClass()
click(numbersButton)
print("PASS: Royal defaults, saved choices, all nine class plaques, live pooled crit rendering, gold toggle, reset and class-cache stability")
for _,init in ipairs(C.inits) do
 if debug.getinfo(init,"S").source=="@Windows/Stats.lua" then init() end
end
ArcaneStats:Show()
click(ArcaneStats.pick);assert(ArcaneStatsMenu:IsShown())
assertDraggable(ArcaneStatsMenu)
local statsPoint=ArcaneStatsMenu.point
click(ArcaneStats.pick);click(ArcaneStats.pick)
assert(ArcaneStatsMenu:IsShown() and ArcaneStatsMenu.point==statsPoint)
rows.stats.setScale(1.05)
assert(ArcaneStatsMenu.point==statsPoint,"moving/scaling stats must not re-anchor the dragged picker")
rows.stats.setScale(1)
-- Stats publication reads happen once, never at idle frame rate; a same-tick
-- event must still refresh in-place table changes and preserve a color flash.
local backingStats={dmg=2,crit=.2,hp=100}
local statReads=0
AZS_STATS=setmetatable({}, {__index=function(_,k) statReads=statReads+1;return backingStats[k] end})
AZS_STATS_UPDATED=1
rows.stats.set(true)
C.cardsUp=false
local function statStep(dt) arg1=dt;ArcaneStatsDriver.scripts.OnUpdate() end
statStep(.1)
assert(ArcaneStats.rows[1].value.text=="+100%" and statReads>0,"initial stat snapshot missing")
statReads=0
for i=1,120 do statStep(.016) end
assert(statReads==0,"idle Stats window reread unchanged published data")
backingStats.dmg=3
event="CHAT_MSG_ADDON";arg1="AZS";ArcaneStatsDriver.scripts.OnEvent()
statStep(.016)
assert(ArcaneStats.rows[1].value.text=="+200%" and statReads>0,"same-timestamp stat event ignored")
statReads=0
for i=1,120 do statStep(.016) end
assert(statReads==0,"stat color animation must not reread data")
AZS_STATS=nil
print("PASS: stat publications, same-timestamp events, idle and flash frames without stat reads")
C.ToggleTalents()
assert(ArcaneTalents:IsShown())
assertDraggable(ArcaneTalents)
assert(ArcaneDB.pos.talents,"talents drag must update its existing saved position")
C.ToggleTalents()
print("PASS: actual timer, damage number, nameplate, language, stats and talent popouts drag; reopening and scaling preserve user placement")
print('PASS: all '..n..' TOC Lua modules load; 29 hub rows; UI Scale live button click, HUD Size unchanged, and all part sizing controls present')
