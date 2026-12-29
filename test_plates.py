"""Exercise nameplate slots with the Toolkit's real plain Lua aura container."""
from lupa.lua51 import LuaRuntime
lua = LuaRuntime()
lua.execute(r'''
local function noop() end
local methods = {}
function methods:SetTexture(t) self.texture=t end
function methods:SetDesaturated(t) self.grey=t end
function methods:SetText(t) self.text=t end
function methods:SetScale(t) self.scale=t end
function methods:GetFrameLevel() return 1 end
function methods:Show() self.visible=true end
function methods:Hide() self.visible=false end
function methods:SetShown(v) self.visible=v end
function methods:SetScript(k,v) self[k]=v end
function methods:CreateTexture()
    local t = CreateFrame()
    self.lastTexture=t
    return t
end
methods.CreateFontString=methods.CreateTexture
methods.CreateMaskTexture=methods.CreateTexture
function CreateFrame()
    return setmetatable({},{__index=function(_,k) return methods[k] or noop end})
end
local tk={IsSecret=function() return false end,IsMobPlate=function() return true end,OnOwnerChanged=noop}
local ns={toolkit=tk}
function GetLocale() return "zhCN" end
function GetTime() return 100 end
function UnitCanAttack() return true end
function UnitIsDead() return false end
function UnitAffectingCombat() return true end
function UnitExists(u) return u=="nameplate1" or u=="nameplate2" end
local plates={nameplate1=CreateFrame(), nameplate2=CreateFrame()}
C_NamePlate={GetNamePlateForUnit=function(u) return plates[u] end}
local active=true
C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
    assert(filter=="HARMFUL|PLAYER")
    if active and i==1 and u=="nameplate1" then
        return {spellId=172,icon=999,duration=18,expirationTime=109}
    end
end}
for _,file in ipairs({"ClassData","Auras","PlateDots"}) do
    assert(loadfile("DyresToolkit/"..file..".lua"))("DyresToolkit",ns)
end
SlashCmdList={}
local d={}
for _,file in ipairs({"Locales","Core","Frost","Chime"}) do
    assert(loadfile("DyresDebuffTracker/"..file..".lua"))("DyresDebuffTracker",d)
end
for class,info in pairs(tk.ClassData) do
    local db=d.SanitizeDB({dots={plateDots=false,show={list=true}}},info)
    assert(db.dots.plateIcons and db.dots.plateDots and not db.dots.show.list,class)
    db.dots.show.list=true
    db.dots.plateIcons=false
    db.dots.plateDots=false
    d.SanitizeDB(db,info)
    assert(db.dots.show.list and not db.dots.plateIcons and not db.dots.plateDots)
end
local store=d.SanitizeDB({},tk.ClassData.WARLOCK).dots
local tracker={}
function tracker:KnowsSlot(key) return key=="corruption" end
function tracker:OrderedSlots() return tk.ClassData.WARLOCK.dots end
function tracker:SlotIcon() return 888 end
function tracker:SlotColor() return 1,1,1 end
function tracker:IsOwner() return true end
function tracker:CandidateFilters() return {includeSpellIDs={[172]=true}} end
local dots=tk.CreatePlateDots({tracker=tracker,store=store})
local a,b=dots.byUnit.nameplate1,dots.byUnit.nameplate2
local hit=a.container.byKey.corruption.button
assert(a.visible and b.visible and b.lastTexture.grey and b.lastTexture.texture==888)
assert(hit.visible and hit.display.icon.texture==999 and hit.display.text.text=="9 s")
assert(not b.container.byKey.corruption.button.visible)
active=false
a.container:UpdateAllAuras()
assert(not hit.visible and a.lastTexture.grey)
store.plateIconSize=33
dots:ApplyLayout()
assert(a.scale==1.5)
store.plateIcons=false
dots:Refresh()
assert(dots.byUnit.nameplate1.colored.corruption)
local guide={}
assert(loadfile("ForeverCastCN/Rules.lua"))("",guide)
local plans=guide.platePlans.WARLOCK
C_Spell={GetSpellName=function(id) return id==980 and "痛苦灾祸" or "其他" end}
function tracker:KnowsSlot(key) return true end
function tracker:CandidateFilters(key)
    return {includeSpellIDs={[980]=true,[603]=true,[1225228]=true}}
end
store.plateIcons=true
dots:Refresh()
tk.SetCastCNPlatePlan(plans[1])
local function keys()
    local names={}
    for i,slot in ipairs(dots.known) do names[i]=slot.key end
    return table.concat(names,",")
end
assert(keys()=="bane,corruption,siphon")
local ids=dots.byUnit.nameplate1.container.byKey.bane.filters.includeSpellIDs
assert(ids[980] and ids[11713] and not ids[603] and not ids[1225228])
local clock=100
function GetTime() return clock end
function UnitClass() return "术士","WARLOCK" end
function InCombatLockdown() return false end
function UnitIsUnit(a,b) return a=="nameplate1" and b=="target" end
function UnitHealthMax() return 100 end
local second=90
function UnitHealth(u) return u=="nameplate2" and second or 80 end
DyresToolkit=tk
-- Forever uses native slots with no Lua aura access for guide estimates.
tk.AuraEngineKind=function() return "engine" end
tk.MobKey=function(u) return u=="target" and "plate:nameplate1" or "plate:"..u end
assert(loadfile("ForeverCastCN/Combat.lua"))("",guide)
assert(loadfile("ForeverCastCN/Affliction.lua"))("",guide)
guide.affEvent("PLAYER_LOGIN")
local c={n=2,enemies={"nameplate1","nameplate2"}}
local function hints(db)
    local h,switch,soon=guide.plateHints(2,c,db or {})
    tk.SetCastCNPlateHints(h)
    return h,switch,soon
end
local h,sw=hints()
assert(h.nameplate1.bane=="pick" and not sw)
for _,id in ipairs({980,172,18265}) do guide.affEvent("UNIT_SPELLCAST_SUCCEEDED","player","cast",id) end
h,sw=hints()
local target=dots.byUnit.nameplate2
assert(sw=="痛苦灾祸" and target.marker.visible and target.edges.bane.visible)
second=10
h,sw=hints()
assert(not sw and not target.marker.visible)
second=90
clock=109
local soon
h,sw,soon=hints()
assert(h.nameplate1.corruption=="soon" and soon=="腐蚀术")
clock=111.5
h,sw=hints()
assert(h.nameplate1.corruption=="urgent")
clock=112
h,sw=hints()
assert(h.nameplate1.corruption=="overdue" and not sw)
hints({noPick=true,noExpiry=true})
assert(not dots.byUnit.nameplate1.edges.corruption.visible)
guide.affEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
h,sw=hints()
assert(h.nameplate1.bane=="pick")
tk.SetCastCNPlatePlan(plans[3])
assert(keys()=="immolate,corruption,bane")
local count=#dots.all
tk.SetCastCNPlatePlan(plans[1])
tk.SetCastCNPlatePlan(plans[3])
assert(#dots.all==count)
store.onPlates.corruption=false
dots:Refresh()
assert(keys()=="immolate,bane")
tk.SetCastCNPlatePlan(nil)
assert(keys():find("curse") and keys():find("siphon"))
''')
print("Nameplate tests OK")
