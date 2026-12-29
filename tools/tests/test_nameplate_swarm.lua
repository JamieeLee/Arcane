-- Real Arcane modules with a deterministic legacy-frame API model.
-- Optional argument is a directory containing the pre-change modules;
-- benchmark-only mode prints operation counts for direct prior/current comparison.
local baseline = arg and arg[1] ~= "" and arg[1] or nil
local loadModule = dofile
local function dofile(path)
    if baseline and (string.find(path,"^Nameplates/") or path=="Core/Bars.lua") then
        return loadModule(baseline.."/"..path)
    end
    return loadModule(path)
end
local counts={}
local function call(k) counts[k]=(counts[k] or 0)+1 end
local function reset() counts={} end
local now=0
function GetTime() return now end
local function obj(kind,parent,w,h)
    call("create:"..kind)
    local f={kind=kind,p=parent,w=w or 100,h=h or 20,shown=true,alpha=1,scale=1,
             children={},regions={},scripts={},level=1}
    local m={}
    function m:GetObjectType() call("type");return self.kind end
    function m:GetDrawLayer() call("drawLayerRead");return self.drawLayer end
    function m:DisableDrawLayer(layer)
        call("layerDisable")
        self.disabledLayers=self.disabledLayers or {}
        self.disabledLayers[layer]=true
        if self.failLayer==layer then error("layer API failed after writing") end
    end
    function m:EnableDrawLayer(layer)
        call("layerEnable")
        if self.disabledLayers then self.disabledLayers[layer]=nil end
    end
    function m:GetName() return nil end
    function m:GetParent() return self.p end
    function m:GetChildren() call("children");return unpack(self.children) end
    function m:GetNumChildren() return table.getn(self.children) end
    function m:GetRegions() return unpack(self.regions) end
    function m:GetScript(k) return self.scripts[k] end
    function m:HasScript(k) return self.kind=="StatusBar" and k=="OnValueChanged" and not self.noValueEvent end
    function m:SetValue(v)
        local changed=self.hp~=v
        self.hp=v
        if changed and self.scripts.OnValueChanged then
            call("callback");self.scripts.OnValueChanged(self,v)
        end
    end
    function m:SetMinMaxValues(lo,hi)
        local changed=self.maxhp~=hi
        self.maxhp=hi
        if changed and self.scripts.OnValueChanged then
            call("callback");self.scripts.OnValueChanged(self,self.hp)
        end
    end
    function m:SetScript(k,v) self.scripts[k]=v end
    function m:Hide() call("hideWrite");local old=self.shown; self.shown=false; if old and self.scripts.OnHide then self.scripts.OnHide() end end
    function m:Show() call("showWrite");local old=self.shown; self.shown=true; if not old and self.scripts.OnShow then self.scripts.OnShow() end end
    function m:IsShown() call("shown");return self.shown end
    function m:IsVisible() call("visible");return self.shown and (not self.p or self.p.shown) end
    function m:GetAlpha() call("alphaRead");return self.alpha end
    function m:SetAlpha(v) call("alphaWrite");self.alpha=v end
    function m:GetScale() return self.scale end
    function m:SetScale(v) call("scaleWrite");self.scale=v end
    function m:GetWidth() return self.w end
    function m:GetHeight() return self.h end
    function m:SetWidth(v) call("widthWrite");self.w=v;self.widthWritten=true end
    function m:SetHeight(v) call("heightWrite");self.h=v;self.heightWritten=true end
    function m:GetFrameLevel() return self.level end
    function m:SetFrameLevel(v) self.level=v end
    function m:SetText(v) call("textWrite");self.text=v end
    function m:GetText() call("text");return self.text end
    function m:SetFont(face,size,flags) call("fontWrite");self.face=face;self.font=size;self.flags=flags end
    function m:GetFont() return self.face or "font",self.font or 10,self.flags or "" end
    function m:GetStringWidth() call("measure");return string.len(tostring(self.text or ""))*(self.font or 10)*.5 end
    function m:GetValue() call("hp");return self.hp end
    function m:GetMinMaxValues() call("range");return 0,self.maxhp end
    function m:CreateTexture() local t=obj("Texture",self);table.insert(self.regions,t);return t end
    function m:CreateFontString() local t=obj("FontString",self);table.insert(self.regions,t);return t end
    function m:SetPoint(a,b,c,d,e) call("anchorWrite");self.point={a,b,c,d,e} end
    function m:SetTexCoord(a,b,c,d,e,f,g,h) call("texCoordWrite");self.uv={a,b,c,d,e,f,g,h} end
    function m:SetVertexColor(a,b,c,d) call("colorWrite");self.vertex={a,b,c,d} end
    function m:GetPoint() return unpack(self.point or {}) end
    function m:GetEffectiveScale() return self.scale * (self.p and self.p:GetEffectiveScale() or 1) end
    -- Model projected native anchors becoming unavailable when a StatusBar is
    -- hidden, and the legacy client's mixed-scale coordinate displacement.
    function m:GetCenter()
        call("center")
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
function AZS_GetPhase() call("phase");return "playing" end
function AZS_GetBosses() call("bossAPI");return {} end
function AZS_GetGuardians() call("guardianAPI");return {} end
function AZS_GetDebuffs() call("debuffAPI");return {} end
local runNow = 0
function AZS_GetRunTime() call("runClock");return runNow end
AZS_UNITS={{name="Boss",kind="boss",id="boss"}}
dofile("Nameplates/State.lua")
dofile("Nameplates/SpecialTargets.lua")
dofile("Nameplates/Visuals.lua")
dofile("Nameplates/ArcaneNameplates.lua")
for _,f in ipairs(C.inits) do f() end
local function paints(region)
    local owner=region.p
    return region.shown and owner.shown
        and (not owner.disabledLayers or not owner.disabledLayers[region.drawLayer])
        and region.alpha>0 and owner.alpha>0
end
local function masked(bar)
    return bar.disabledLayers and bar.disabledLayers.ARTWORK and bar:GetAlpha()>0
end
local function configureLayers(f,bar)
    local layers={"ARTWORK","HIGHLIGHT","OVERLAY","OVERLAY","OVERLAY","ARTWORK"}
    for i=1,6 do f.regions[i].drawLayer=layers[i] end
    local fill=obj("Texture",bar);fill.drawLayer="ARTWORK";bar.regions={fill}
end
local function make(name,visible,layered)
    local f=obj("Button",WorldFrame,185,30)
    table.insert(WorldFrame.children,f)
    f.regions={obj("Texture",f),obj("Texture",f),obj("FontString",f),obj("FontString",f),obj("Texture",f),obj("Texture",f)}
    f.regions[3].text=name;f.regions[4].text="5"
    local bar=obj("StatusBar",f,100,12);bar.hp=80;bar.maxhp=100
    f.children={bar};f.shown=visible
    if layered ~= false then configureLayers(f,bar) end
    return f,bar
end
local driver=drivers.ArcaneNameplatesDriver
local function scan() driver.scripts.OnUpdate() end
local function sync()
    if baseline then C.Poll.tasks["nameplates.overlay"]()
    else
        C.Poll.tasks["nameplates.geometry"]()
        if not (arg and arg[2]=="benchmark") then scan() end
    end
end
local function debuffs() C.Poll.tasks["nameplates.debuffs"]() end
local function animate() if C.Poll.tasks["nameplates.animation"] then C.Poll.tasks["nameplates.animation"](now) end end
local function n(k) return counts[k] or 0 end
-- Inspect only the two explicitly maintained hot lists. In upstream
-- Lua 5.0 the old manually populated list has no stored size, so each
-- getn visits every entry. Count calls and those implied list-entry reads
-- as a deterministic regression metric, independent of wall-clock noise.
local function up(fn,key)
    if type(fn)~="function" then return nil end -- optional older baseline can predate these lists
    for i=1,100 do
        local k,v=debug.getupvalue(fn,i)
        if not k then break end
        if k==key then return v end
    end
end
local activeList=up(up(driver.scripts.OnUpdate,"ScanNameplates"),"activePlates")
local animList=up(C.Nameplates.Visuals.AnimationTick,"animating")
local nativeGetn=table.getn
local function traceHotLengths()
    table.getn=function(t)
        local size=nativeGetn(t)
        if t==activeList or t==animList then
            call("hotGetn")
            if rawget(t,"n")==nil then counts.hotLengthEntries=(counts.hotLengthEntries or 0)+size+1 end
        end
        return size
    end
end
local function benchmark()
    -- 150 foes and a high-water pool of 500 hidden slots, 120 UI frames per
    -- second. Same constant native data in both revisions; no game FPS claim.
    local active,hidden=tonumber(arg and arg[6]) or 150,500
    traceHotLengths()
    local fps=tonumber(arg and arg[5]) or 120
    local affected=math.min(active, tonumber(arg and arg[7]) or active)
    local healthEvery=math.floor(fps/10+.5)
    local animationEvery=math.max(1,math.floor(fps/20+.5))
    opts.showShrunkName=arg and arg[3]=="names" or false
    opts.animateSpecialHealth=arg and arg[4]=="animated" or false
    -- Legacy baseline support only. Current regular mobs must ignore this flag.
    opts.animateRegularHealth=opts.animateSpecialHealth
    local layerBenchmark=not baseline
    for i=1,active do make("Whelp",true,layerBenchmark) end
    for i=1,hidden do make("Dormant",false,layerBenchmark) end
    reset();scan();sync();debuffs()
    local frames,textures=n("create:Frame"),n("create:Texture")
    local stationary,changed,spawn
    local peakHP,peakUV=0,0
    local function collect()
        return {visible=n("visible"),type=n("type"),shown=n("shown"),
            health=n("hp"),range=n("range"),flow=n("texCoordWrite"),
            font=n("fontWrite"),measure=n("measure"),width=n("widthWrite"),
            height=n("heightWrite"),anchors=n("anchorWrite"),boss=n("bossAPI"),
            color=n("colorWrite"),alpha=n("alphaWrite"),visibility=n("showWrite")+n("hideWrite"),
            textures=n("create:Texture"),frames=n("create:Frame"),peakHP=peakHP,peakUV=peakUV,
            text=n("text"),center=n("center"),hotGetn=n("hotGetn"),hotLengthEntries=n("hotLengthEntries"),
            alphaRead=n("alphaRead"),layerDisable=n("layerDisable"),layerEnable=n("layerEnable")}
    end
    local function report(k,t)
        local keys={"visible","type","shown","health","range","flow","font","measure","width","height","anchors","boss","color","alpha","visibility","textures","frames","peakHP","peakUV","text","center","hotGetn","hotLengthEntries","alphaRead","layerDisable","layerEnable"}
        local out={}
        for _,key in ipairs(keys) do table.insert(out,key.."="..t[key]) end
        print(k.." "..table.concat(out," "))
    end
    -- One second each: idle swarm, active combat and rapid pooled reuse.
    for phase=1,3 do
        reset();peakHP,peakUV=0,0
        for tick=1,fps do
            local hpBefore,uvBefore=n("hp"),n("texCoordWrite")
            now=now+1/fps
            if phase==2 and math.mod(tick-1,healthEvery)==0 then
                for i=1,affected do
                    local source=WorldFrame.children[i].arcaneNameplatesNativeBar
                    source:SetValue(80-math.floor((tick-1)/healthEvery)*3)
                end
            elseif phase==3 then
                local f=WorldFrame.children[math.mod(tick-1,active)+1]
                f:Hide();f.regions[3].text="Whelp "..tick;f.regions[4].text=nil;f:Show()
                AZS_UNITS_UPDATED=tick
                event="CHAT_MSG_ADDON";arg1="AZSUNITS";driver.scripts.OnEvent()
            end
            scan()
            if phase==3 then
                local f=WorldFrame.children[math.mod(tick-1,active)+1]
                assert(f.arcaneNameplatesOverlay:IsShown())
                f.regions[4].text="14"
                scan()
                assert(f.arcaneNameplatesLevelBadge:IsShown()
                    and f.arcaneNameplatesLevelBadge.text.text=="14",
                    "swarm late level must be same-frame")
            end
            if math.mod(tick,baseline and healthEvery or math.max(1,math.floor(fps/4+.5)))==0 then sync() end
            if math.mod(tick,math.max(1,math.floor(fps/4+.5)))==0 then debuffs() end
            if math.mod(tick,animationEvery)==0 then animate() end
            peakHP=math.max(peakHP,n("hp")-hpBefore)
            peakUV=math.max(peakUV,n("texCoordWrite")-uvBefore)
        end
        if phase==1 then stationary=collect()
        elseif phase==2 then
            changed=collect()
            if not baseline then
                for i=1,60 do now=now+.05;scan();sync();animate() end
                for i=1,active do
                    local frame=WorldFrame.children[i]
                    local bar=frame.arcaneNameplatesHealthBar
                    assert(math.abs(bar.fillA:GetWidth()+bar.fillB:GetWidth()-75*frame.arcaneNameplatesNativeBar.hp/100)<.000001, "every swarm fill must settle")
                end
                reset();for i=1,40 do now=now+.05;animate() end
                assert(n("widthWrite")==0 and n("texCoordWrite")==0 and n("visible")==0, "settled combat queue must be empty")
            end
        else spawn=collect() end
    end
    print("swarm active="..active.." hit="..affected.." fps="..fps.." names="..tostring(opts.showShrunkName).." special-animation="..tostring(opts.animateSpecialHealth).." frames="..frames.." textures="..textures)
    report("stationary",stationary);report("combat",changed);report("reuse",spawn)
    table.getn=nativeGetn
    if not baseline then
        if layerBenchmark then
            assert(stationary.layerDisable==0 and stationary.layerEnable==0 and stationary.alphaRead==0,
                "settled layer masking must not perform repeated layer or alpha work")
            for i=1,active do assert(WorldFrame.children[i].arcaneNameplatesLayerMask==3) end
        end
        assert(stationary.hotGetn==0 and changed.hotGetn==0 and spawn.hotGetn==0,
            "hot dense lists must not request their length on each render")
        -- Two frames/plate (bar + level badge); nine textures (seven bar
        -- regions plus badge border/background). No absent-name widgets.
        assert(frames==active*2 and textures==active*9)
        assert(stationary.type==0 and stationary.health==0
            and stationary.range==stationary.health and stationary.flow==0
            and stationary.font==0 and stationary.measure==0 and stationary.width==0)
        assert(stationary.peakHP<=48 and changed.peakHP<=48, "swarm health burst exceeded budget")
        assert(stationary.visible<=fps*active*2+(hidden+active)*12+active*20+100,
            "hidden pool repeated visibility or full discovery work")
        assert(changed.health>0 and changed.health<=math.min(1248,affected*math.ceil(fps/healthEvery)) and changed.range==changed.health, "only changed native bars may be sampled")
        if affected<active then assert(changed.health==affected*(math.ceil(fps/healthEvery)-1), "sparse events must not sample untouched plates") end
        assert(changed.frames==0, "animation must not allocate additional frames")
        assert(changed.flow==0 and changed.textures==0,
            "regular swarms must never allocate effect art or animate, even when special animation is enabled")
        for i=1,active do
            local b=WorldFrame.children[i].arcaneNameplatesHealthBar
            assert(not b.plateEcho and not b.plateFlow and not b.plateSpark)
        end
        assert(spawn.boss==0 and n("guardianAPI")==0 and n("debuffAPI")==0,"special plate data should use published snapshots")
        assert(table.getn(errors)==0,"swarm produced runtime errors")
    end
end
if baseline or (arg and arg[2]=="benchmark") then benchmark();return end
local f,bar=make("Boss",true)
for i=2,40 do make("Enemy"..i,true) end
for i=41,250 do make("Enemy"..i,false) end
scan();sync()
assert(f.arcaneNameplatesAppliedCategory=="boss")
assert(f.arcaneNameplatesHealthBar.fillA:GetWidth()+f.arcaneNameplatesHealthBar.fillB:GetWidth()==80)
assert(f.arcaneNameplatesBossGuardianLabel:IsShown() and bar:IsShown() and masked(bar))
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
assert(regular.arcaneNameplatesNativeBar:IsShown() and masked(regular.arcaneNameplatesNativeBar))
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
assert(native:IsShown() and (not masked(native) and native:GetAlpha()>0) and not regular.arcaneNameplatesOverlay:IsShown())
native.maxhp=100
now=now+.016;scan()
assert(regular.arcaneNameplatesOverlay:IsShown() and masked(native),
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
AZS_DEBUFFS={{id="boss",icon="spell",stacks=3,ends=5,permanent=0},{id="boss",icon="spell2",ends=-1,permanent=1}}
local function near(a,b) assert(math.abs(a-b)<.000001, tostring(a).." ~= "..tostring(b)) end
local errorsBefore=table.getn(errors)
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
        assert(regular.arcaneNameplatesOverlay:IsShown() and masked(native))
        assert(f.arcaneNameplatesOverlay:IsShown() and masked(bar))
        local badge=regular.arcaneNameplatesLevelBadge
        near(badge:GetWidth(),18*userScale)
        assert(badge.text.text=="13" and badge:IsShown())
        assert(not badge.text.widthWritten and not badge.text.heightWritten)
        assert(badge.text:GetStringWidth()<=badge:GetWidth()-2*userScale)
        local rname=regular.arcaneNameplatesShrunkLabel
        assert(rname:IsShown())
        near(rname.font,10*userScale)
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
        assert(f.arcaneNameplatesDebuffIcons[2].duration.text=="∞")
    end
end
assert(counts.scaleWrite==nil, "native-relative nameplate scaling must never call SetScale")
assert(table.getn(errors)==errorsBefore, "scale matrix caused a runtime error")
WorldFrame.scale=1; UIParent.scale=1; C.SetUIScale(1)
opts.showShrunkName=false;opts.showDebuffs=false;scan();sync();C.Poll.tasks["nameplates.debuffs"]()
print("PASS: 24 native/game and Arcane scale combinations, immediate late-level update and bounded ready retries")
-- A shown replacement with no resolved screen position is not drawable.
regular.arcaneNameplatesOverlay.badCenter=true
now=now+.1;sync()
assert(regular.arcaneNameplatesNativeBar:IsShown() and (not masked(regular.arcaneNameplatesNativeBar) and regular.arcaneNameplatesNativeBar:GetAlpha()>0))
assert(regular.arcaneNameplatesLevelRegion:IsShown())
assert(not regular.arcaneNameplatesOverlay:IsShown())
regular.arcaneNameplatesOverlay.badCenter=false
now=now+.6;scan();sync()
assert(regular.arcaneNameplatesOverlay:IsShown() and masked(regular.arcaneNameplatesNativeBar))
reset()
for i=1,100 do scan() end
assert(counts.children==nil, "steady-state scans must not enumerate WorldFrame")
assert(counts.text==8000, "visible identity checked every frame")
-- The underlying game is free to reassert every native texture, name,
-- level and bar's alpha. The optimized pass must keep masking on the
-- very next update without touching the approved Arcane geometry or HP.
local originalAnchor=regular.arcaneNameplatesOverlay.point
local originalHP=regular.arcaneNameplatesHealthText.text
for j=1,6 do regular.regions[j]:Show() end
native:SetAlpha(1)
reset();traceHotLengths();scan();table.getn=nativeGetn
assert(n("hotGetn")==0 and n("hp")==0 and n("range")==0 and n("widthWrite")==0 and n("anchorWrite")==0)
for j=1,6 do assert(not paints(regular.regions[j]),"native pixel escaped masking on same frame") end
assert(native:IsShown() and masked(native))
assert(regular.arcaneNameplatesOverlay.point==originalAnchor and regular.arcaneNameplatesHealthText.text==originalHP)
assert(activeList.n==40)
-- Silent hide/reappearance (without OnShow/OnHide) must not duplicate
-- a slot or leave a stale identity, even when swap-removing the middle.
regular.shown=false;scan();assert(activeList.n==39)
regular.regions[3].text="Silent reuse";regular.regions[4].text="25";native.hp=57
regular.shown=true;now=now+.11;scan()
assert(activeList.n==40 and regular.arcaneNameplatesPlateName=="Silent reuse"
    and regular.arcaneNameplatesLevelBadge.text.text=="25"
    and regular.arcaneNameplatesHealthText.text=="57/100")
-- Revisit all native masks on the next frame, and ensure the list is dense.
local seen={}
for j=1,activeList.n do assert(activeList[j] and not seen[activeList[j]]);seen[activeList[j]]=true end
assert(activeList[activeList.n+1]==nil)
print("PASS: same-frame native mask reassertions, unchanged geometry, silent reuse and no hot list length scans")

f:Hide();f:Show();f.regions[3].text="Enemy";f.regions[4].text="7";bar.hp=13
scan();now=now+.1;sync()
assert(f.arcaneNameplatesAppliedCategory=="regular")
assert(f.arcaneNameplatesOverlay:IsShown())
assert(math.abs(f.arcaneNameplatesHealthBar.fillA:GetWidth()+f.arcaneNameplatesHealthBar.fillB:GetWidth()-75*.13)<.000001)
assert(f.arcaneNameplatesLevelBadge.text.text=="7")
-- Native V hides the parent, therefore the replacement inherits its visibility.
f:Hide();scan();assert(not f.arcaneNameplatesOverlay:IsShown())
f:Show();f.regions[3].text="Boss";bar.hp=45
scan();now=now+.1;sync()
assert(f.arcaneNameplatesAppliedCategory=="boss")
assert(f.arcaneNameplatesOverlay:IsShown())
assert(math.abs(f.arcaneNameplatesHealthBar.fillA:GetWidth()+f.arcaneNameplatesHealthBar.fillB:GetWidth()-45)<.000001)
opts.showHealthText=false;opts.showLevelBadges=false;C.ArcaneNameplatesRefresh(true);scan()
assert(not f.arcaneNameplatesHealthText:IsShown() and not f.arcaneNameplatesLevelBadge:IsShown())
-- Existing regular-name option must show a label above ordinary enemies, not only bosses.
opts.showShrunkName=true; C.ArcaneNameplatesRefresh(true);scan()
assert(regular.arcaneNameplatesShrunkLabel:IsShown())
opts.showShrunkName=false; C.ArcaneNameplatesRefresh(true);scan()
assert(not regular.arcaneNameplatesShrunkLabel:IsShown())
-- Simulate a failing renderer and a silent rejection, including pooled hidden-first entries.
local apply=C.Nameplates.Visuals.Apply
C.Nameplates.Visuals.Apply=function(frame)
    if frame==f then error("renderer failure") end
    if frame==regular then return false end
    return apply(frame)
end
C.ArcaneNameplatesRefresh(true);scan()
assert(bar:IsShown() and (not masked(bar) and bar:GetAlpha()>0) and not f.arcaneNameplatesOverlay:IsShown())
assert(regular.arcaneNameplatesNativeBar:IsShown() and (not masked(regular.arcaneNameplatesNativeBar) and regular.arcaneNameplatesNativeBar:GetAlpha()>0) and not regular.arcaneNameplatesOverlay:IsShown())
assert(f.arcaneNameplatesAppliedCategory==nil and regular.arcaneNameplatesAppliedCategory==nil)
assert(table.getn(errors)>=1)
scan();assert(bar:IsShown()) -- no immediate re-hide during retry interval
f:Hide();f:Show();assert(bar:IsShown()) -- pooled OnShow must not suppress native while replacement is unavailable
C.Nameplates.Visuals.Apply=apply;now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and masked(bar))
assert(regular.arcaneNameplatesOverlay:IsShown() and regular.arcaneNameplatesNativeBar:IsShown() and masked(regular.arcaneNameplatesNativeBar))
-- A single failed health read cannot stop subsequent plates from updating.
local read=bar.GetValue
bar.GetValue=function() error("health API failure") end
bar:SetValue(44);regular.arcaneNameplatesNativeBar:SetValue(42)
now=now+.1;sync()
assert(bar:IsShown() and (not masked(bar) and bar:GetAlpha()>0) and not f.arcaneNameplatesOverlay:IsShown())
assert(math.abs(regular.arcaneNameplatesHealthBar.fillA:GetWidth()+regular.arcaneNameplatesHealthBar.fillB:GetWidth()-75*.42)<.000001)
bar.GetValue=read;now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and masked(bar))
-- Simulate a late resize into invalid geometry; do not hide both native and replacement.
bar:SetWidth(0);now=now+.1;sync()
assert(bar:IsShown() and (not masked(bar) and bar:GetAlpha()>0) and not f.arcaneNameplatesOverlay:IsShown())
bar:SetWidth(100);now=now+.6;scan();sync()
assert(f.arcaneNameplatesOverlay:IsShown() and bar:IsShown() and masked(bar))
-- Saved theme settings are read by the real options module and survive reload.
dofile("Nameplates/ArcaneNameplatesOptions.lua")
local db=C.DB("nameplates")
db.bossBarColorOn=true;db.bossBarColor={.1,.2,.3}
db.regularBarColorOn=true;db.regularBarColor={.4,.5,.6}
assert(C.ArcaneNameplatesOption("animateSpecialHealth")==false)
assert(C.ArcaneNameplatesBarColor("boss")[2]==.2)
assert(C.ArcaneNameplatesBarColor("regular")[3]==.6)
C.ArcaneNameplatesRefresh(true);scan();sync()
assert(f.arcaneNameplatesHealthBar.headB < regular.arcaneNameplatesHealthBar.headB)
assert(f.arcaneNameplatesOverlay:IsShown() and regular.arcaneNameplatesOverlay:IsShown())

-- An enemy can become a boss when a new unit snapshot arrives, with no
-- name or visibility change on its native frame.
-- Unknown levels must not allocate badge widgets until numeric metadata arrives.
local fresh, freshSource=make("Late Boss",true)
fresh.regions[4].text=nil
opts.showLevelBadges=true
scan()
assert(not fresh.arcaneNameplatesLevelBadge)
fresh.regions[4].text="19"
scan()
assert(fresh.arcaneNameplatesLevelBadge and fresh.arcaneNameplatesLevelBadge.text.text=="19")
assert(fresh.arcaneNameplatesAppliedCategory=="regular")
table.insert(AZS_UNITS,{name="Late Boss",kind="boss",id="late"})
AZS_UNITS_UPDATED=2
event="CHAT_MSG_ADDON";arg1="AZSUNITS";driver.scripts.OnEvent()
now=now+.25;debuffs();scan()
assert(fresh.arcaneNameplatesAppliedCategory=="boss")
assert(fresh.arcaneNameplatesOverlay:GetWidth()==100 and masked(freshSource))
-- A debuff-only revision keeps the lookup data fresh without reclassifying
-- every visible enemy. Adding or removing an actual special name still does.
local classifications=0
local classify=C.Nameplates.Special.IsBossOrGuardianPlate
C.Nameplates.Special.IsBossOrGuardianPlate=function(plate) classifications=classifications+1;return classify(plate) end
AZS_DEBUFFS_UPDATED=1
now=now+.25;debuffs();scan()
assert(classifications==0,"unchanged boss names must not invalidate all active plate classifications")
-- A countdown is computed from the live run clock, not a stale native getter snapshot.
opts.showDebuffs=true
AZS_DEBUFFS={{id="boss",icon="spell",stacks=3,ends=5,permanent=0},
    {id="boss",icon="spell2",ends=-1,permanent=1},{id="late",icon="spell3",ends=7,permanent=0}}
event="CHAT_MSG_ADDON";arg1="AZSDEBUFFS";driver.scripts.OnEvent()
runNow=2;reset();debuffs()
assert(f.arcaneNameplatesDebuffIcons[1].duration.text==3)
assert(fresh.arcaneNameplatesDebuffIcons[1].duration.text==5)
assert(n("runClock")==1,"multiple visible debuff rows must share one run-clock read")
for i=1,8 do now=now+.25;debuffs() end
assert(n("bossAPI")==0 and n("guardianAPI")==0 and n("debuffAPI")==0,
    "settled special plates must not query derived native lists")
local unaffectedSignature=f.arcaneNameplatesDebuffSignature
AZS_DEBUFFS[3]=nil
event="CHAT_MSG_ADDON";arg1="AZSDEBUFFS";driver.scripts.OnEvent()
debuffs()
assert(f.arcaneNameplatesDebuffSignature==unaffectedSignature,"another target's debuff update must not invalidate this row")
assert(not fresh.arcaneNameplatesDebuffRow:IsShown(),"same-revision debuff removal must hide the row")
opts.showDebuffs=false

-- Reusing a regular overlay at the same scale must not re-anchor it.
local saved=regular.arcaneNameplatesOverlay.point
regular:Hide();regular.regions[3].text="New regular";regular:Show();scan()
assert(regular.arcaneNameplatesAppliedCategory=="regular" and regular.arcaneNameplatesOverlay.point==saved,
       "pooled plate should retain its unchanged anchor")
C.Nameplates.Special.IsBossOrGuardianPlate=classify

-- All plates are direct by default, including recognized special targets.
local defaultSpecial=fresh.arcaneNameplatesHealthBar
freshSource:SetValue(39);now=now+.1;sync();now=now+.05;animate()
near(defaultSpecial.fillA:GetWidth()+defaultSpecial.fillB:GetWidth(),39)
assert(not defaultSpecial.plateEcho and not defaultSpecial.plateFlow and not defaultSpecial.plateSpark)
-- The regular gradient is direct and stable, even if the retired option
-- remains in a dev client's saved settings.
db.animateRegularHealth=true
db.animateSpecialHealth=true
C.ArcaneNameplatesRefresh(true);scan();sync()
local rb=regular.arcaneNameplatesHealthBar
local native=regular.arcaneNameplatesNativeBar
local function drawWidth() return rb.fillA:GetWidth()+rb.fillB:GetWidth() end
reset()
native:SetValue(35);now=now+.1;sync()
near(drawWidth(),75*.35)
assert(regular.arcaneNameplatesHealthText.text=="35/100")
assert(not rb.plateEcho and not rb.plateFlow and not rb.plateSpark)
now=now+.05;animate()
assert(n("texCoordWrite")==0 and n("create:Texture")==0)
-- Only a recognized named boss/guardian can animate. The same geometry,
-- native event-only health, damage motion and calm-mode rules apply.
local sb=fresh.arcaneNameplatesHealthBar
local function specialWidth() return sb.fillA:GetWidth()+sb.fillB:GetWidth() end
freshSource:SetValue(100);now=now+.1;sync()
for i=1,25 do now=now+.05;animate() end
near(specialWidth(),100)
freshSource:SetValue(35);now=now+.1;sync()
assert(fresh.arcaneNameplatesHealthText.text=="35/100")
near(specialWidth(),100)
reset();now=now+.05;animate()
assert(specialWidth()>35 and specialWidth()<100)
assert(sb.plateEcho:IsShown() and sb.plateFlow:IsShown() and sb.plateSpark:IsShown())
assert(n("hp")==0 and n("range")==0)
local before=specialWidth()
traceHotLengths();reset()
freshSource:SetValue(20);now=now+.05;sync();near(specialWidth(),before)
now=now+.05;animate();assert(specialWidth()<=before)
assert(n("hotGetn")==0);table.getn=nativeGetn
ArcaneDB.calm=true
now=now+.05;animate()
assert(not sb.plateFlow:IsShown() and sb.plateSpark:IsShown())
ArcaneDB.calm=false
for i=1,25 do now=now+.05;animate() end
near(specialWidth(),20)
assert(not sb.plateEcho:IsShown() and not sb.plateFlow:IsShown() and not sb.plateSpark:IsShown())
reset();for i=1,20 do now=now+.05;animate() end
assert(n("widthWrite")==0 and n("visible")==0 and n("texCoordWrite")==0)
-- Reuse the very same animated boss pool slot as a normal enemy. Old
-- effect regions stay hidden, new health snaps, no animation work survives.
freshSource:SetValue(90);now=now+.1;sync();now=now+.05;animate()
fresh:Hide();reset();now=now+.05;animate()
assert(n("widthWrite")==0 and n("texCoordWrite")==0)
fresh.regions[3].text="Fresh enemy";fresh.regions[4].text="16";freshSource.hp=55;fresh:Show();scan();sync()
near(specialWidth(),75*.55)
assert(fresh.arcaneNameplatesAppliedCategory=="regular")
assert(not sb.plateEcho:IsShown() and not sb.plateSpark:IsShown() and not sb.plateFlow:IsShown())
reset();freshSource:SetValue(20);now=now+.1;sync();now=now+.05;animate()
near(specialWidth(),15)
assert(not sb.plateFlow:IsShown() and n("texCoordWrite")==0)
fresh:Hide();fresh.regions[3].text="Late Boss";freshSource.hp=70;fresh:Show();scan();sync()
assert(fresh.arcaneNameplatesAppliedCategory=="boss");near(specialWidth(),70)
-- Disabling the special effect must snap to latest health immediately.
freshSource:SetValue(20);now=now+.1;sync();now=now+.05;animate()
db.animateSpecialHealth=false;C.ArcaneNameplatesRefresh(true);scan();sync()
near(specialWidth(),20)
freshSource:SetValue(60);now=now+.1;sync();near(specialWidth(),60)
assert(not sb.plateFlow:IsShown() and not sb.plateEcho:IsShown())
db.animateSpecialHealth=true;C.ArcaneNameplatesRefresh(true);scan();sync()
for i=1,5 do
    local last=specialWidth()
    freshSource:SetValue(60-i*3);now=now+.1;sync();animate()
    if i>1 then assert(specialWidth()<last, "special plate continuous hits must not freeze") end
end
freshSource:SetValue(30);now=now+.1;sync();now=now+.05;animate()
local original=C.PlateBarAnimate
C.PlateBarAnimate=function(b,t,calm) if b==sb then error("effect failure") end return original(b,t,calm) end
now=now+.06;animate()
assert((not masked(freshSource) and freshSource:GetAlpha()>0) and not fresh.arcaneNameplatesOverlay:IsShown())
C.PlateBarAnimate=original;now=now+.6;scan();sync()
assert(masked(freshSource) and fresh.arcaneNameplatesOverlay:IsShown())
near(specialWidth(),30)
freshSource:SetValue(70);now=now+.1;sync();now=now+.05;animate()
C.SetUIScale(.8);scan();sync();near(specialWidth(),80*.70)
assert(not sb.plateEcho:IsShown() and not sb.plateFlow:IsShown())
C.SetUIScale(1);scan();sync();near(specialWidth(),70)
-- Guardians and final bosses share the same classification, not a name heuristic.
for _,kind in ipairs({"guardian","final"}) do
    local name="Named "..kind
    table.insert(AZS_UNITS,{name=name,kind=kind,id=kind})
    local named,health=make(name,true)
    AZS_UNITS_UPDATED=AZS_UNITS_UPDATED+1;now=now+.25;debuffs();scan()
    assert(named.arcaneNameplatesAppliedCategory=="boss")
    health:SetValue(25);now=now+.1;sync();now=now+.05;animate()
    assert(named.arcaneNameplatesHealthBar.plateFlow:IsShown())
    named:Hide();now=now+.05;animate()
end
print("PASS: immediate regular fill, special-only animation, calm, idle zero writes, category reuse, toggle, scale and error isolation")

-- Native-only diagnostic must do no Arcane visual or polling work, even
-- if new native pool entries appear. On return, restore current identities.
C.ArcaneNameplatesCompareNative()
assert((not masked(native) and native:GetAlpha()>0) and not regular.arcaneNameplatesOverlay:IsShown())
local compareNew, compareBar=make("Comparison spawn",true)
regular:Hide();regular.regions[3].text="Comparison reuse";regular.regions[4].text="23";native.hp=48;regular:Show()
reset()
for i=1,20 do now=now+.05;scan();sync();debuffs();animate() end
assert(n("hp")==0 and n("range")==0 and n("visible")==0 and n("text")==0
    and n("widthWrite")==0 and n("texCoordWrite")==0 and n("hideWrite")==0 and n("showWrite")==0)
C.ArcaneNameplatesCompareNative()
scan();sync()
assert(regular.arcaneNameplatesOverlay:IsShown() and masked(native))
assert(regular.arcaneNameplatesLevelBadge.text.text=="23")
near(drawWidth(),75*.48)
assert(compareNew.arcaneNameplatesOverlay:IsShown() and masked(compareBar))
-- A missed native visibility event should still recover by reconciliation.
compareNew.shown=false
now=now+.11;scan()
compareNew.regions[3].text="Reconciled";compareNew.regions[4].text="31"
compareNew.shown=true
now=now+.11;scan()
assert(compareNew.arcaneNameplatesOverlay:IsShown())
assert(compareNew.arcaneNameplatesLevelBadge.text.text=="31")
-- A strict callback-only test deliberately does not heal a silent health
-- change via geometry or other polls. A subsequent real callback catches up.
local ev=C.Nameplates.Visuals
local hpText=regular.arcaneNameplatesHealthText.text
native.hp=33
reset()
for i=1,20 do now=now+.10;scan();sync();animate() end
assert(n("hp")==0 and regular.arcaneNameplatesHealthText.text==hpText,
    "silent callback must be exposed, never masked by hidden health polling")
native:SetValue(32);native:SetValue(31);native:SetValue(30)
reset();scan()
assert(n("hp")==1 and regular.arcaneNameplatesHealthText.text=="30/100",
    "coalesce hits before drawing a single native HP sample")
native:SetMinMaxValues(0,120)
scan()
assert(regular.arcaneNameplatesHealthText.text=="30/120", "maximum-only change must be delivered")
-- An original handler must survive attachment, native-only mode and restore.
local old=0
local other,otherBar=make("Existing hook",true)
local before=function() old=old+1 end
otherBar:SetScript("OnValueChanged",before)
scan()
otherBar:SetValue(40);scan()
assert(old==1 and other.arcaneNameplatesHealthText.text=="40/100")
C.ArcaneNameplatesCompareNative()
assert(otherBar:GetScript("OnValueChanged")==before)
otherBar:SetValue(37)
assert(old==2)
C.ArcaneNameplatesCompareNative();scan()
otherBar:SetValue(35);scan()
assert(old==3 and other.arcaneNameplatesHealthText.text=="35/100")
-- Missing handler type: initial style is still visible, but no hidden polling.
local silent,silentBar=make("Unsupported events",true)
silentBar.noValueEvent=true
scan()
local _,rejected=ev.HealthEventReport()
assert(rejected>=1)
silentBar:SetValue(19)
reset();for i=1,10 do now=now+.25;scan();sync();animate() end
assert(n("hp")==0 and silent.arcaneNameplatesHealthText.text=="80/100")
-- Queued HP must never leak across reuse or hidden frames.
otherBar:SetValue(7);other:Hide();other.regions[3].text="Another";otherBar.hp=64;other:Show()
scan();assert(other.arcaneNameplatesHealthText.text=="64/100")
otherBar:SetValue(12);other:Hide();reset();scan()
assert(n("hp")==0,"hidden queued health may not be sampled")
print("PASS: event-only health, missing callback stays stale, maximum-only changes, coalescing, preserved native handler and reuse")
print("PASS: session-only native comparison, no Arcane work while bypassed, visibility recovery")
print("PASS: nameplate reuse, native fallback, theme options and late boss metadata")

-- Isolated native draw-layer path. Model the public Benilla per-owner
-- render filter, not region visibility: native Show/alpha writes cannot
-- make a disabled layer draw, and children retain independent layer bits.
local experimental,experimentalBar=make("Layered Whelp",true,true)
experimental.regions[5]:Hide()
experimental.regions[6]:Hide()
scan()
assert(experimental.arcaneNameplatesLayerMask==3)
assert(experimentalBar:GetAlpha()==1 and experimentalBar:IsShown())
assert(experimental.regions[3]:IsShown() and experimental.regions[4]:IsShown())
assert(experimental.arcaneNameplatesOverlay:IsShown())
assert(experimental.arcaneNameplatesOverlay.p==experimental)
assert(not experimental.arcaneNameplatesOverlay.disabledLayers)
for i=1,6 do assert(not paints(experimental.regions[i])) end
assert(not paints(experimentalBar.regions[1]))
local anchor=experimental.arcaneNameplatesOverlay.point
reset()
for i=1,90 do
    -- The engine reasserts glow, skull and raid visibility and source alpha.
    experimental.regions[2].shown=true
    experimental.regions[5].shown=true
    experimental.regions[6].shown=true
    experimentalBar.alpha=.75
    scan()
    for j=1,6 do assert(not paints(experimental.regions[j])) end
    assert(not paints(experimentalBar.regions[1]))
end
assert(n("layerDisable")==0 and n("layerEnable")==0 and n("drawLayerRead")==0)
assert(n("hp")==0 and n("range")==0 and n("anchorWrite")==0)
assert(experimental.arcaneNameplatesOverlay.point==anchor)
experimentalBar:SetValue(52);scan()
assert(experimental.arcaneNameplatesHealthText.text=="52/100")
-- Restoring native view restores the draw layers, and keeps the live
-- skull/raid state and original native health/alpha untouched.
C.ArcaneNameplatesCompareNative()
assert(not experimental.arcaneNameplatesLayerMask)
assert(paints(experimental.regions[5]) and paints(experimental.regions[6]))
assert(paints(experimentalBar.regions[1]) and experimentalBar.alpha==.75)
assert(not experimental.arcaneNameplatesOverlay:IsShown())
C.ArcaneNameplatesCompareNative();scan()
assert(experimental.arcaneNameplatesLayerMask==3)
-- Reuse and late level retain the layer mask and existing Arcane bounds.
experimental:Hide()
experimental.regions[3].text="Layered Reuse"
experimental.regions[4].text="17"
experimentalBar.hp=62
experimental:Show();scan()
assert(experimental.arcaneNameplatesLayerMask==3
    and experimental.arcaneNameplatesLevelBadge.text.text=="17"
    and experimental.arcaneNameplatesHealthText.text=="62/100")
-- Failed geometry restores actual native presentation.
experimental.arcaneNameplatesOverlay.badCenter=true;now=now+.25;sync()
assert(not experimental.arcaneNameplatesLayerMask and paints(experimentalBar.regions[1]))
experimental.arcaneNameplatesOverlay.badCenter=false;now=now+.6;scan();sync()
assert(experimental.arcaneNameplatesLayerMask==3)
-- The status command must be read-only; it may not switch renderer.
reset()
C.ArcaneNameplatesReportMask()
assert(experimental.arcaneNameplatesLayerMask==3 and experimentalBar.alpha>0)
assert(n("layerDisable")==0 and n("layerEnable")==0 and n("alphaWrite")==0)
assert(string.find(errors[table.getn(errors)],"No legacy mask",1,true))
-- API error after a partial write rolls back every attempted layer and
-- leaves it unstyled just like a layout mismatch, with no repeated probes.
local broken,brokenBar=make("Partial failure",true,true)
broken.failLayer="OVERLAY"
local mismatch,mismatchBar=make("Unexpected layer",true,true)
mismatch.regions[3].drawLayer="HIGHLIGHT"
scan()
assert(not broken.arcaneNameplatesLayerMask and broken.arcaneNameplatesLayerMaskSupported==false)
assert(not broken.disabledLayers.ARTWORK and not broken.disabledLayers.OVERLAY and brokenBar.alpha>0 and not broken.arcaneNameplatesOverlay:IsShown())
assert(not mismatch.arcaneNameplatesLayerMask and mismatchBar.alpha>0 and not mismatch.arcaneNameplatesOverlay:IsShown())
reset();scan()
assert(n("layerDisable")==0 and n("drawLayerRead")==0)
C.ArcaneNameplatesReportMask()
assert(string.find(errors[table.getn(errors)],"active plates using native draw layers",1,true))
assert(string.find(errors[table.getn(errors)],"2 REJECTED (unstyled)",1,true))
assert(broken.arcaneNameplatesLayerFailure and mismatch.arcaneNameplatesLayerFailure)
assert(not broken.arcaneNameplatesAppliedCategory and not mismatch.arcaneNameplatesAppliedCategory)
assert(not brokenBar:GetScript("OnValueChanged") and not mismatchBar:GetScript("OnValueChanged"))
C.ArcaneNameplatesCompareNative()
assert(paints(experimentalBar.regions[1]) and brokenBar.alpha>0 and mismatchBar.alpha>0)
print("PASS: native layer mask, dynamic native reasserts, preserved source, reuse, geometry restoration, read-only status and explicit partial API rejection")
