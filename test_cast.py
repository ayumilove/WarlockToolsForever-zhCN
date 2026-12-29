from lupa.lua51 import LuaRuntime
for c in ['WARLOCK','DRUID','PALADIN','PRIEST']:
 l=LuaRuntime()
 l.globals().className=c
 l.execute('''
local now=100
function GetTime() return now end
function UnitIsUnit() return false end
function UnitClass() return "",className end
function InCombatLockdown() return false end
function UnitCanAttack() return true end
UnitAffectingCombat=UnitCanAttack
function GetShapeshiftFormID() return form end
function GetTalentTabInfo(i) return ns.trees[className][i],nil,i end
SlashCmdList={}
C_Timer={NewTicker=function(_,fn) tick=fn end}
frame=setmetatable({},{__index=function() return function() return frame end end})
function CreateFrame() return frame end
function frame:SetScript(k,v) _G[k]=v end
lines={}
function frame:SetText(s) table.insert(lines,s) end
ns={}
DyresToolkit={SetCastCNPlatePlan=function(p) plan=p end}
assert(loadfile("Rules.lua"))("",ns)
assert(loadfile("Combat.lua"))("",ns)
local testBook={}
for _,r in pairs(ns.rules[className]) do
 for i=1,3 do for word in r[i]:gmatch("%S+") do testBook[#testBook+1]=word:gsub("×%d+","") end end
end
for _,name in ipairs({"吸取生命","地狱烈焰","火焰之雨","暗言术：灭","愤怒之锤"}) do testBook[#testBook+1]=name end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "",nil,0,#testBook end
function GetSpellBookItemInfo(i) return "SPELL",100000+i end
function GetSpellBookItemName(i) return testBook[i] end
assert(loadfile("Rotation.lua"))("",ns)
assert(loadfile("Affliction.lua"))("ForeverCastCN",ns)
assert(loadfile("Resources.lua"))("",ns)
assert(loadfile("Display.lua"))("",ns)
assert(loadfile("Channel.lua"))("",ns)
assert(loadfile("Guide.lua"))("",ns)
OnEvent(nil,"PLAYER_LOGIN")
assert(lines[1]:find(ns.trees[className][3]))
local cmd=SlashCmdList.FOREVERCASTCN
for i=1,3 do
 cmd(tostring(i))
 assert(plan==ns.platePlans[className][i])
 for j,m in ipairs({"solo","aoe","boss"}) do
 cmd(m)
 local shown=lines[#lines-1]:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
 assert(#shown>0 and not shown:find("nil"),shown)
 end
end
cmd("dots all")
assert(not plan)
cmd("dots auto")
assert(plan==ns.platePlans[className][3])
cmd("auto")
if className=="WARLOCK" then
 cmd("off")
 cmd("1")
 assert(plan.agonyOnly)
 cmd("2")
 cmd("dots fire")
 assert(plan==ns.platePlans.WARLOCK.fire)
 cmd("dots shadow")
 assert(plan==ns.platePlans.WARLOCK[2])
 cmd("auto")
 cmd("on")
end
OnEvent(nil,"NAME_PLATE_UNIT_ADDED","nameplate1")
OnEvent(nil,"NAME_PLATE_UNIT_ADDED","nameplate2")
tick()
now=101
tick()
assert(lines[#lines-2]:find("群怪"))
if className=="WARLOCK" then
 cmd("1")
 local enemy="mobA"
 function GetTime() return now end
 function UnitGUID() return enemy end
 local function gold(skill)
    tick()
    assert(lines[#lines-1]:find("|cffffd45a"..skill.."|r",1,true),lines[#lines-1])
 end
 gold("痛苦灾祸")
 assert(#plan==3)
 OnEvent(nil,"UNIT_SPELLCAST_SENT","player","target","failed",980)
 OnEvent(nil,"UNIT_SPELLCAST_FAILED","player","failed",980)
 gold("痛苦灾祸")
 OnEvent(nil,"UNIT_SPELLCAST_SUCCEEDED","player","a",980)
 gold("腐蚀术")
 OnEvent(nil,"UNIT_SPELLCAST_SUCCEEDED","player","b",172)
 gold("生命虹吸")
 enemy="mobB"
 gold("痛苦灾祸")
 local hp=90
 function UnitHealth(u) if u=="player" then return hp end end
 function UnitHealthMax() return 100 end
 local function settle()
    tick()
    now=now+1
    tick()
 end
 OnEvent(nil,"NAME_PLATE_UNIT_ADDED","nameplate3")
 settle()
 gold("痛苦灾祸")
 assert(#plan==1)
 OnEvent(nil,"UNIT_SPELLCAST_SUCCEEDED","player","d",980)
 gold("火焰之雨")
 cmd("heal")
 gold("火焰之雨")
 cmd("stack")
 gold("地狱烈焰")
 OnEvent(nil,"NAME_PLATE_UNIT_ADDED","nameplate4")
 settle()
 gold("地狱烈焰")
 assert(#plan==0)
 assert(lines[#lines]:find("856") and lines[#lines]:find("476"))
 hp=74
 gold("火焰之雨")
 hp=85
 cmd("burn off")
 gold("火焰之雨")
 cmd("burn on")
 gold("地狱烈焰")
 OnEvent(nil,"UNIT_SPELLCAST_CHANNEL_START","player","burn",1949)
 hp=49
 tick()
 assert(lines[#lines-1]:find("请停止自焚"))
 OnEvent(nil,"UNIT_SPELLCAST_CHANNEL_STOP","player","burn",1949)
 hp=nil
 gold("火焰之雨")
 hp=90
 cmd("clear")
 gold("火焰之雨")
 function GetNumGroupMembers() return 2 end
 function UnitGroupRolesAssigned() return "HEALER" end
 function UnitIsConnected() return true end
 function UnitIsDeadOrGhost() return false end
 function UnitInRange() return true end
 function UnitDistanceSquared() return 64 end
 settle()
 gold("地狱烈焰")
 function UnitDistanceSquared() return 400 end
 gold("火焰之雨")
 cmd("burn 90 60")
 assert(ForeverCastCNDB.burnAt==90 and ForeverCastCNDB.stopAt==60)
 OnEvent(nil,"NAME_PLATE_UNIT_REMOVED","nameplate4")
 OnEvent(nil,"NAME_PLATE_UNIT_REMOVED","nameplate3")
 enemy="mobA"
 settle()
 gold("生命虹吸")
 cmd("solo")
 gold("生命虹吸")
 OnEvent(nil,"UNIT_SPELLCAST_SUCCEEDED","player","c",18265)
 gold("折磨")
 now=120
 gold("腐蚀术")
 cmd("rain")
 gold("火焰之雨")
 local macros={}
 function GetMacroIndexByName(n) return macros[n] and 1 or 0 end
 function CreateMacro(n,icon,body,char)
   assert(char and #body<=255 and not macros[n])
   macros[n]=body
   return 1
 end
 cmd("macros")
 assert(macros["FC-Solo"]:find("痛苦灾祸, 腐蚀术, 生命虹吸, 折磨",1,true))
 assert(macros["FC-Duo"]:find("痛苦灾祸, 腐蚀术, 生命虹吸, 折磨",1,true))
 assert(macros["FC-Rain"]:find("火焰之雨"))
 assert(macros["FC-Burn"]:find("地狱烈焰"))
 cmd("smart")
 local life=100
 function UnitHealth(u) return u=="player" and hp or life end
 OnEvent(nil,"PLAYER_TARGET_CHANGED")
 now=122
 life=50
 gold("折磨")
 assert(#plan==0)
 OnEvent(nil,"PLAYER_TARGET_CHANGED")
 assert(#plan==3)
end
function UnitClassification() return "worldboss" end
tick()
assert(lines[#lines-2]:find("首领"))
if className=="PRIEST" or className=="PALADIN" then
 function UnitHealth() return 12 end
 function UnitHealthMax() return 100 end
 tick()
 if className=="PRIEST" then assert(not lines[#lines-1]:find("暗言术：灭"))
 else assert(lines[#lines-1]:find("愤怒之锤")) end
end
if className=="DRUID" then
 function GetComboPoints() return 5 end
 form=1 tick() assert(lines[#lines]:find("连击点 5"))
 for id,name in pairs({[1]="猎豹",[5]="熊",[8]="熊",[31]="枭兽"}) do
 form=id tick() assert(lines[#lines-2]:find(name))
 assert(plan==ns.platePlans.DRUID[id==1 and "cat" or id==31 and 1 or "bear"])
 end
end
''')
 print(c,'OK')

l=LuaRuntime()
l.execute("""
function UnitClass() return "", "WARLOCK" end
function InCombatLockdown() return false end
now=1
function GetTime() return now end
ns={}
assert(loadfile("Combat.lua"))("",ns)
assert(loadfile("Affliction.lua"))("",ns)
ns.affEvent("PLAYER_LOGIN")
DyresToolkit={AuraEngineKind=function() return "lua" end}
C_UnitAuras={GetAuraDataByIndex=function(u,i,f)
 assert(f=="HARMFUL|PLAYER")
 if i==1 then return aura end
end}
function first() local _,_,q=ns.affHint(1,{},{}); return q[1].id end
ns.affEvent("UNIT_SPELLCAST_SUCCEEDED","player","x",980)
assert(first()==980)
aura={spellId=980,expirationTime=25}
assert(first()==172)
aura=nil
assert(first()==980)
DyresToolkit.AuraEngineKind=function() return "engine" end
assert(first()==172)
ns.retryDot(1)
assert(first()==980)
assert(not ns.rushHint({},true,21,true))
assert(ns.rushHint({},true,20,true))
now=17
assert(not ns.rushHint({},true,10,true))
ns.resetRush()
assert(not ns.rushHint({noRush=true},true,10,true))
ns.startRush(15)
C_Item={GetItemCount=function() return 1 end,GetItemNameByID=function() return "药剂" end}
GetItemCooldown=function() return 0,0,1 end
assert(ns.rushHint({potion=123},false,nil,true):find("药剂"))
GetItemCooldown=function() return 1,90,1 end
assert(not ns.rushHint({potion=123},false,nil,true):find("药剂"))
""")
l.execute("""
C_SpellBook={IsSpellKnown=function(id) return id==123 end}
C_Spell={GetSpellCooldown=function() return {startTime=0} end,GetSpellName=function() return "爆发技" end,
 GetSpellTexture=function(id) return id end}
assert(ns.rushHint({burstSpell=123},false,nil,true):find("爆发技"))
local clicks,slots={},0
function CreateFrame(t,n,p,template)
 local o=setmetatable({},{__index=function() return function() end end})
 function o:GetFrameLevel() return 1 end
 function o:CreateTexture() return CreateFrame() end
 function o:CreateFontString() return CreateFrame() end
 function o:SetAttribute(k,v) self[k]=v end
 if template=="SecureActionButtonTemplate" then table.insert(clicks,o) end
 return o
end
function RegisterStateDriver() end
function UnregisterStateDriver() end
function DyresToolkit.CreateAuraContainer()
 local o=CreateFrame()
 function o:AddAuraSlot(k,f,v)
  assert(f=="HARMFUL|PLAYER")
  slots=slots+1
  v.initializeFrame(CreateFrame())
 end
 return o
end
ns.dotStrip({},true)
assert(slots==0 and #clicks==0)
ns.dotStrip({noStrip=false},true)
ns.dotStrip({noStrip=false},true)
assert(slots==3 and #clicks==3 and clicks[2].unit=="target" and clicks[2].spell=="腐蚀术")
local hidden=false
function UnregisterStateDriver() hidden=true end
ns.dotStrip({noStrip=true},true)
assert(hidden)
""")

l=LuaRuntime()
l.execute("""
function UnitClass() return "", "WARLOCK" end
ns={}
assert(loadfile("Combat.lua"))("",ns)
assert(loadfile("Resources.lua"))("",ns)
now=0
function GetTime() return now end
local mp,moving,free,count=30,0,1,2
function UnitPower() return mp end
function UnitPowerMax() return 100 end
function GetUnitSpeed() return moving end
C_SpellBook={IsSpellKnown=function() return true end}
C_Item={GetItemCount=function(id) return id==6265 and count or 0 end}
C_Container={GetContainerNumFreeSlots=function() return free,0 end}
local c={hp=85,target=50}
local ch={current=function() return active end,afterTick=function() return ready end}
local function first(boss,rush,id)
    local q={{id=id or 1316697,label="折磨"}}
    local h,t,p=ns.resourcePlan(c,boss,rush,q,ch)
    return q[1].id,p,q[1].texture
end
assert(first()==1454)
assert(first(false,true)==1316697)
assert(first(false,false,980)==980)
mp=55 moving=6
assert(first()==1454)
ns.resourceEvent("UNIT_SPELLCAST_SUCCEEDED","player",1454)
assert(first()==1316697)
now=3 moving=0 mp=15
active="折磨"
local _,pending=first()
assert(pending=="生命分流")
ready=true
assert(first()==1454)
active=nil
c.hp=40
assert(first()==689)
c.hp=69
assert(first()==689)
c.hp=80
c.ttd=4
assert(first()==1316697)
mp=80
assert(first()==1120)
assert(first(false,true)==1316697)
free=0
assert(first()==1316697)
free=1 count=5
assert(first(true)==1316697)
count=6
assert(first()==1316697)
WarlockToolsForeverDB={shards={autoLimit=false,limit=10,counterLow=6}}
assert(first(true)==1120)
c.ttd=2
assert(first()==1316697)
c.ttd=10
assert(first()==1120)
count=10
assert(first()==1316697)
c.ttd=nil
mp=35
ns.resourceEvent("PLAYER_REGEN_ENABLED")
for i=1,4 do now=now+1 mp=mp-1 first() end
c.ttd=12
assert(first()==1316697)
c.hp=nil
assert(first()==1316697)
c.hp=25
C_Item.GetItemCount=function() return 1 end
C_Item.GetItemIconByID=function() return 999 end
C_Container.GetItemCooldown=function() return 0,0,1 end
local _,_,texture=first()
assert(texture==999)
C_Container.GetItemCooldown=function() return 1,60,1 end
assert(first()==689)
""")
print("Resource decisions OK")
l.execute("""
ns.resetCombat("PLAYER_ENTERING_WORLD")
now=100
local hp={player=90,a=100,b=70}
local target="a"
function UnitHealth(u) return hp[u=="target" and target or u] end
function UnitHealthMax() return 100 end
function UnitIsUnit(u,v) return u==target and v=="target" end
function UnitAffectingCombat() return true end
function UnitPower() return 80 end
function UnitPowerMax() return 100 end
local shards=1
C_Item.GetItemCount=function() return shards end
function snapshot() return ns.context({a=true,b=true},function() return true end,nil,true) end
snapshot()
now=102
hp.a,hp.b=95,50
local c=snapshot()
assert(c.ttd==38 and c.lives.b==5 and c.n==2)
local queue={{id=1316697,label="折磨"}}
assert(ns.soulTarget(c,queue)=="b")
assert(not ns.soulTarget(c,{{id=172}}))
shards=9
assert(not ns.soulTarget(c,queue))
shards=1
target="b"
ns.resetCombat("PLAYER_TARGET_CHANGED")
c=snapshot()
assert(c.ttd==5 and not ns.soulTarget(c,queue))
local channel={current=function() end,afterTick=function() end}
ns.resourcePlan(c,false,false,queue,channel)
assert(queue[1].id==1120)
ns.dropPlate("b")
ns.resetCombat("PLAYER_TARGET_CHANGED")
assert(not snapshot().ttd)
hp.a=100
assert(not snapshot().lives.a)
""")
print("Multi-target cleanup and handoff OK")
l.execute("""
assert(loadfile("Affliction.lua"))("",ns)
assert(loadfile("Procs.lua"))("",ns)
DyresToolkit={AuraEngineKind=function() return "lua" end}
local proc=true
C_UnitAuras={GetPlayerAuraBySpellID=function(id) if proc then return {spellId=id} end end}
C_Spell={GetSpellName=function() return "暗影箭" end}
local bolt,msg=ns.procHints(nil,{procAura=999},true,false,false)
assert(bolt.id==686 and msg:find("饰品触发"))
local q={{label="折磨",id=1316697}}
ns.resourcePlan({hp=90},false,false,q,{current=function() end},bolt,true)
assert(q[1].id==686 and q[2].id==1316697)
assert(not ns.procHints(nil,{},true,true,false))
proc=false
assert(not ns.procHints(nil,{},true,false,false))
DyresToolkit.AuraEngineKind=function() return "engine" end
DyresBuffRemindersDB={}
function InCombatLockdown() return false end
assert(not ns.procHints(nil,{},true,false,false))
local slots=0
function CreateFrame()
 return setmetatable({},{__index=function() return function() return CreateFrame() end end})
end
function DyresToolkit.CreateAuraContainer()
 local f=CreateFrame()
 function f:AddAuraSlot(key,filter,s)
  assert(key=="fcTrinket" and filter=="HELPFUL" and s.candidateFilters.includeSpellIDs[999])
  s.initializeFrame(CreateFrame())
  slots=slots+1
 end
 return f
end
ns.procHints(nil,{procAura=999},true,false,false)
ns.procHints(nil,{procAura=999},true,false,false)
assert(slots==1)
""")
print("Nightfall and trinket cues OK")
l.execute("""
local db={procAura=123}
local gear={[13]=111,[14]=222}
function GetInventoryItemID(_,slot) return gear[slot] end
C_UnitAuras.GetAuraDataByIndex=function(_,i) if i==1 then return {name="测试",spellId=888} end end
local function cmd(s) ns.trinketCommand(s,db) end
cmd("buffs")
cmd("trinket 13 #1")
cmd("trinket 14 777")
cmd("trinket off")
assert(db.trinkets[111]==888 and db.trinkets[222]==777 and not db.procAura)
now=now+61
cmd("trinket 14 #1")
assert(db.trinkets[222]==777)
DyresToolkit.AuraEngineKind=function() return "lua" end
C_UnitAuras.GetPlayerAuraBySpellID=function(id) if id==888 then return {spellId=id} end end
local function visible() local _,msg=ns.procHints(nil,db,true,false,false) return msg end
assert(visible())
gear[13]=333
assert(not visible())
gear[14]=111
assert(visible())
cmd("trinket 14 off")
assert(not visible() and db.trinkets[222]==777)
""")
print("Equipment changes OK")

LuaRuntime().execute("""
local ns={}
local now=100
function GetTime() return now end
function UnitClass() return "", "WARLOCK" end
function UnitGUID() return "mob-1" end
function InCombatLockdown() return false end
DyresToolkit={}
assert(loadfile("Combat.lua"))("",ns)
assert(loadfile("Affliction.lua"))("",ns)
assert(loadfile("OptionsCN.lua"))("",ns)
ns.affEvent("PLAYER_LOGIN")
local function first()
 local _,_,q=ns.affHint(1,{},{}); return q[1].id
end
local function cast() ns.affEvent("UNIT_SPELLCAST_SUCCEEDED","player","c",980) end
cast()
assert(first()==172)
DyresToolkit.CastCNAvoid("mob-2",980,now)
assert(first()==172)
DyresToolkit.CastCNAvoid("mob-1",980,now)
assert(first()==980)
now=102
DyresToolkit.CastCNAvoid("mob-1",980,now)
cast()
assert(first()==980)
now=104 cast()
now=106 cast()
DyresToolkit.CastCNAvoid("mob-1",980,now)
assert(first()==172)
local speed=7
function GetUnitSpeed() return speed end
local q={{id=1454,label="分流"},{id=980,label="灾祸"},{id=172,label="腐蚀"},{id=1316697,label="折磨"}}
function UnitPower() return 50 end
function UnitPowerMax() return 100 end
local _,_,items=ns.motion(q)
assert(#items==2 and items[1].id==980)
C_Spell={GetSpellInfo=function() return {castTime=0} end}
_,_,items=ns.motion(q)
assert(#items==3 and items[2].id==172)
speed=0
now=106.1 assert(ns.motion(q))
now=107 assert(not ns.motion(q))
local db={opener=true,executeAt=25,rushSeconds=10}
assert(ns.rushHint(db,true,100,true):find("10秒"))
now=118
assert(not ns.rushHint(db,true,99,true))
assert(ns.rushHint(db,true,25,true,3):find("保留"))
ns.startRush(0)
assert(not ns.rushHint(db,true,15,true))
ns.resetRush()
assert(ns.rushHint(db,true,99,true))
""")
print("Motion, DOT rollback, burst phases OK")

for role in ('WARLOCK','DRUID','PALADIN','PRIEST'):
 env=LuaRuntime()
 env.globals().role=role
 env.execute("""
 function UnitClass() return "",role end
 function GetTime() return 100 end
 function InCombatLockdown() return false end
 Enum={SpellBookItemType={Spell=1},SpellBookSpellBank={Player=0}}
 local data={}
 local speed,cp=0,0
 function GetUnitSpeed() return speed end
 function GetComboPoints() return cp end
 function UnitPower() return 70 end
 function UnitPowerMax() return 100 end
 C_SpellBook={GetNumSpellBookSkillLines=function() return 1 end,
 GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=#data} end,
 GetSpellBookItemInfo=function(i) return data[i] end}
 local disabled,cd
 C_Spell={IsSpellUsable=function(id) return id~=disabled end,
 GetSpellCooldown=function(id) return {duration=id==cd and 10 or 0} end,
 GetSpellInfo=function(id) return {castTime=id==1 and 1500 or 0} end}
 local ns={}
 assert(loadfile("Combat.lua"))("",ns)
 assert(loadfile("Rotation.lua"))("",ns)
 local function load(...)
    data={}
    for i,v in ipairs({...}) do data[i]={name=v,itemType=1,spellID=i} end
    data[#data+1]={name=data[1].name,itemType=2,spellID=999}
    data[#data+1]={name="未来技能",itemType=2,spellID=1000}
    ns.rotationEvent("SPELLS_CHANGED")
    assert(ns.rank(data[1].name)~=999 and not ns.rank("未来技能"))
 end
 local c={hp=90,target=15,n=1,near=1}
 local function first(key,form)
    local q=ns.rotation(key,1,c,{},form)
    for _,v in ipairs(q) do assert(v.id and v.id<999 and v.id~=disabled and v.id~=cd) end
    return q[1] and q[1].id,q[1] and q[1].count
 end
 if role=="WARLOCK" then
    load("暗影箭")
    assert(first(2)==1 and first(3)==1)
    assert(ns.filterAff({{label="折磨"}},c,nil,true)[1].id==1)
    load("暗影箭","献祭","燃烧","烧尽")
    assert(first(3)==2)
    ns.rotationEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",2)
    assert(first(3)==3)
    cd=3 assert(first(3)==4)
    disabled=4 assert(first(3)==1)
 elseif role=="DRUID" then
    load("愤怒","星火术")
    local _,n=first(1) assert(not n)
    load("愤怒","星火术","日月之蚀")
    for i=1,4 do ns.rotationEvent("UNIT_SPELLCAST_SUCCEEDED","player","x",1) end
    local id,count=first(1) assert(id==2 and count==2)
    load("爪击","割裂","凶猛撕咬","挥击","槌击")
    assert(first("cat",1)==1)
    cp=5 assert(first("cat",1)==2)
    ns.rotationEvent("UNIT_SPELLCAST_SUCCEEDED","player","x",2)
    assert(first("cat",1)==3 and first("bear",5)==4)
    assert(not first(1,3))
 elseif role=="PALADIN" then
    load("神圣打击","审判","愤怒之锤")
    assert(first(3)==3)
    cd=3 disabled=1
    assert(not first(2) and first(3)==2)
    load("神圣打击") disabled=nil
    assert(first(1)==1 and not ns.rank("愤怒之锤"))
 else
    load("惩击")
    assert(first(3)==1)
    load("惩击","暗言术：灭","精神鞭笞")
    assert(first(3)==2)
    c.hp=30 assert(first(3)==3)
    speed=6 assert(not first(3))
    c.hp=nil assert(not first(3))
    speed=0 load("惩击","苦修")
    assert(first(1)==2)
    load("惩击") assert(first(1)==1)
 end
 """)
 print(role,"rank and rotation OK")
