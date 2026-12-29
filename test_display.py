"""Exercise the actual HUD, action page changes and recommendation transitions."""
from lupa.lua51 import LuaRuntime
LuaRuntime().execute(r'''
local frames={}
local methods={}
local function noop() end
local function obj()
    return setmetatable({children={},shown=true},{__index=function(_,k) return methods[k] or noop end})
end
UIParent=obj()
function CreateFrame(_,_,parent)
    local o=obj()
    o.parent=parent
    frames[#frames+1]=o
    if parent then table.insert(parent.children,o) end
    return o
end
function methods:CreateTexture() return obj() end
function methods:CreateFontString() self.lastFont=obj() return self.lastFont end
function methods:SetScript(k,fn) self[k]=fn end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetTexture(t) self.texture=t end
function methods:SetText(t) self.text=t end
function methods:GetText() return self.text end
function methods:SetPoint(...) self.point={...} end
function methods:SetShown(v) self.shown=v end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:GetEffectiveScale() return 1 end
function methods:GetLeft() return self.x end
function methods:GetBottom() return 12 end
function methods:GetFrameLevel() return 1 end
function methods:GetWidth() return 36 end
function methods:GetHeight() return 36 end
ActionButton1=obj()
ActionButton1.action,ActionButton1.x=1,80
MultiBarBottomLeftButton3=obj()
MultiBarBottomLeftButton3.action,MultiBarBottomLeftButton3.x=63,180
local names={[980]="痛苦灾祸",[11713]="痛苦灾祸",[172]="腐蚀术",[18265]="生命虹吸",[1316697]="折磨",[1949]="地狱烈焰"}
C_Spell={GetSpellName=function(i) return names[i] end,GetSpellTexture=function(i) return names[i] and i end}
function GetActionInfo(slot)
    if slot==1 then return "spell",11713 end
    if slot==63 then return "spell",172 end
    return "macro",172
end
local binding="SHIFT-3"
function GetBindingKey(command)
    if command=="ACTIONBUTTON1" then return "1" end
    if command=="MULTIACTIONBAR1BUTTON3" then return binding end
end
local fighting=true
function UnitAffectingCombat() return fighting end
function UnitCanAttack() return true end
local now=20
function GetTime() return now end
function UnitClass() return "术士","WARLOCK" end
function GetTalentTabInfo(i) return "痛苦",nil,20 end
function InCombatLockdown() return false end
C_Timer={NewTicker=function(_,cb) tick=cb end}
SlashCmdList={}
function GetNumSpellTabs() return 1 end
local ranks={980,11713,172,18265,1316697,1949,1454}
function GetSpellTabInfo() return "",nil,0,#ranks end
function GetSpellBookItemInfo(i) return "SPELL",ranks[i] end
function GetSpellBookItemName(i) return names[ranks[i]] or "生命分流" end
local ns={}
for line in io.lines("ForeverCastCN.toc") do
    if line:match("%.lua$") then assert(loadfile(line))("ForeverCastCN",ns) end
end
local events,outline,guide=frames[1],frames[2],frames[3]
local one,two,three=unpack(guide.children[1].children)
local cmd=SlashCmdList.FOREVERCASTCN
guide.OnEvent(guide,"PLAYER_LOGIN")
assert(guide.shown and one.width==52 and two.width==32 and three.shown)
assert(one.key.text=="1" and two.key.text=="S-3" and three.key.text=="")
assert(outline.shown and outline.point[4]==77)
guide.OnEvent(guide,"UNIT_SPELLCAST_SUCCEEDED","player","cast",11713)
assert(one.icon.texture==172 and outline.point[4]==177)
assert(two.icon.texture==18265 and three.icon.texture==1316697)
function UnitChannelInfo() return "折磨" end
tick()
assert(not outline.shown)
UnitChannelInfo=nil
tick()
assert(outline.shown)
local channel=frames[#frames]
function UnitChannelInfo() return "折磨",nil,nil,20000,26000 end
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_START","player","cast",1316697)
assert(channel.shown and not outline.shown)
now=22.25
channel.OnUpdate(channel,.1)
assert(channel.lastFont.text:find("2/6"))
function UnitChannelInfo() return "折磨",nil,nil,20000,24500 end
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_UPDATE","player","cast",1316697)
assert(channel.lastFont.text:find("3/6"))
UnitChannelInfo=nil
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_STOP","player","cast",1316697)
assert(not channel.shown and outline.shown)
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_START","player","cast",1949)
assert(channel.lastFont.text:find("0/15"))
cmd("ticks off")
assert(not channel.shown)
cmd("ticks on")
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_STOP","player","cast",1949)
cmd("mini")
assert(one.shown and not two.shown and not three.shown)
cmd("detail")
assert(three.shown and guide.width==440)
cmd("glow off")
assert(not outline.shown)
cmd("glow on")
binding="CTRL-Q"
events.OnEvent(events,"UPDATE_BINDINGS")
tick()
assert(one.key.text=="C-Q")
MultiBarBottomLeftButton3.action=2
events.OnEvent(events,"ACTIONBAR_PAGE_CHANGED")
tick()
assert(one.key.text=="" and not outline.shown)
MultiBarBottomLeftButton3.action=63
events.OnEvent(events,"ACTIONBAR_SLOT_CHANGED")
cmd("keys off")
assert(one.key.text=="" and outline.shown)
cmd("text")
assert(not outline.shown and not guide.children[1].shown)
cmd("standard")
names[1454]="生命分流"
C_SpellBook={IsSpellKnown=function(id) return id==1454 or id==1316697 end}
function UnitHealth() return 90 end
function UnitHealthMax() return 100 end
function UnitPower() return 12 end
function UnitPowerMax() return 100 end
tick()
assert(one.icon.texture==1454 and one.width==52 and two.width==32)
cmd("resource off")
assert(one.icon.texture~=1454)
cmd("resource on")
local start=now
function UnitChannelInfo() return "折磨",nil,nil,start*1000,(start+6)*1000 end
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_START","player","cast",1316697)
assert(one.icon.texture~=1454)
now=start+.5
channel.OnUpdate(channel,.1)
assert(channel.lastFont.text:find("生命分流"))
now=start+1.1
tick()
assert(one.icon.texture==1454)
now=start+1.8
tick()
assert(one.icon.texture==1454)
UnitChannelInfo=nil
guide.OnEvent(guide,"UNIT_SPELLCAST_CHANNEL_STOP","player","cast",1316697)
cmd("resource off")
local db=ForeverCastCNDB
assert(not db.fcLog)
cmd("log on")
tick()
local log=db.fcLog
assert(log.count==2 and log.rows[2].action)
tick()
assert(log.count==2)
now=now+5
tick()
assert(log.count==3)
function issecretvalue(v) return v==9999 end
guide.OnEvent(guide,"UNIT_SPELLCAST_FAILED","player","private",9999)
assert(log.rows[log.head].spellID==nil)
for i=1,410 do guide.OnEvent(guide,"UNIT_SPELLCAST_FAILED","player","private",i) end
assert(log.count==400 and log.rows[log.head].spellID==410)
cmd("log")
cmd("log off")
local head=log.head
tick()
assert(head==log.head)
cmd("log clear")
assert(not db.fcLog and not db.fcLogging)
fighting=false
tick()
assert(not guide.shown and not outline.shown)
cmd("always")
assert(guide.shown and outline.shown)
cmd("move")
assert(not outline.shown)
local index=#frames+1
cmd("")
local panel=frames[index]
assert(panel.shown and panel.width==712)
local rail=panel.children[1]
local function page(n) rail.children[n].OnClick() end
local function row(n) return panel.children[4+n] end
local function click(n,k) row(n).children[k or 1].OnClick() end
page(7)
click(2)
assert(db.opener==true)
click(3,3)
assert(db.executeAt==25)
page(6)
click(3,3)
assert(db.tapHP==80)
page(2)
click(2,3)
assert(db.mainSize==56 and one.width==56)
panel.children[3].OnClick()
assert(db.mainSize==56)
panel.children[3].OnClick()
assert(db.mainSize==52 and one.width==52)
page(3)
click(1,3)
assert(db.tree==1)
page(1)
click(3)
assert(db.noGlow)
page(8)
click(1)
assert(db.noProc)
row(2).children[4]:SetText("1234")
click(2,5)
assert(db.potion==1234)
click(2,6)
assert(not db.potion)
function GetInventoryItemID(_,slot) return slot==13 and 123 end
page(8)
row(3).children[4]:SetText("5678")
click(3,5)
assert(db.trinkets[123]==5678)
click(3,6)
assert(not db.trinkets[123])
page(4)
click(4,3)
assert(db.burnAt==80)
click(6,3)
assert(not db.rainAt)
page(9)
click(1)
assert(db.fcLogging)
click(1)
assert(not db.fcLogging)
page(10)
page(1)
Minimap=obj()
click(6)
assert(db.minimap and Minimap.children[1].shown)
click(6)
assert(not db.minimap and not Minimap.children[1].shown)
cmd("设置")
assert(not panel.shown)
cmd("off")
assert(not guide.shown and not outline.shown)
for _,role in ipairs({"PRIEST","PALADIN","DRUID"}) do
    function UnitClass() return "",role end
    local c={read=ns.read,trees=ns.trees,rank=function() return 1 end}
    assert(loadfile("OptionsCN.lua"))("",c)
    local d={}
    local i=#frames+1
    c.settings(d,function() end)
    local pane=frames[i]
    assert(#pane.children[1].children==7)
    for _,b in ipairs(pane.children[1].children) do b.OnClick() end
    pane.children[1].children[4].OnClick()
    local first=pane.children[5]
    first.children[role=="DRUID" and 1 or 3].OnClick()
    if role=="DRUID" then assert(d.noEclipse)
    elseif role=="PALADIN" then assert(d.conserveAt==35)
    else assert(d.deathHP==45) end
end
''')
print("HUD and action bar tests OK")
