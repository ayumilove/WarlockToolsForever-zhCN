local _,ns=...
local _,class=UnitClass("player")
if class~="WARLOCK" then return end
local read=ns.read
local nightfall=17941
local bolt={label="暗影箭",id=686}
local function active(id)
    local aura=read(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,id)
    return aura and read(function() return aura.spellId end)==id
end

local function equipped(slot)
    return read(GetInventoryItemID,"player",slot)
end
local function filters(db)
    local ids,keys={},{}
    local function add(id)
        if id and not ids[id] then
            ids[id]=true
            keys[#keys+1]=tostring(id)
        end
    end
    add(db.procAura)
    if db.trinkets then
        for slot=13,14 do add(db.trinkets[equipped(slot) or 0]) end
    end
    table.sort(keys)
    return ids,table.concat(keys,",")
end

local snapshot,expires={},0
function ns.trinketCommand(s,db)
    if s=="buffs" then
        snapshot,expires={},GetTime()+60
        if InCombatLockdown() then print("请脱战后查看仍在生效的增益") return end
        for i=1,80 do
            local a=read(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex,"player",i,"HELPFUL")
            if not a then break end
            local id=read(function() return a.spellId end)
            local name=read(function() return a.name end)
            if id and name then
                snapshot[#snapshot+1]=id
                print("#"..#snapshot.." "..name.." ("..id..")")
            end
        end
        print(#snapshot>0 and "60秒内用 /fc trinket 13 #序号 绑定上饰品，14 为下饰品" or "没有可读取的增益")
        return
    end
    if s=="trinket" then
        for slot=13,14 do
            local item=equipped(slot)
            local id=item and db.trinkets and db.trinkets[item]
            print((slot==13 and "上饰品 " or "下饰品 ")..(item and (read(C_Item and C_Item.GetItemNameByID,item) or item) or "空或不可读").." · "..(id or "未绑定"))
        end
        print("通用增益 "..(db.procAura or "无"))
        return
    end
    if s=="trinket off" then
        db.procAura=nil
        print("已清除通用增益，单件解绑用 /fc trinket 13 off 或 14 off")
        return
    end
    local slot,arg=s:match("^trinket (1[34]) (.+)$")
    arg=arg or s:match("^trinket (.+)$") or ""
    local item=slot and equipped(tonumber(slot))
    if slot and not item then print("该栏没有可识别的饰品") return end
    local index=arg:match("^#(%d+)$")
    local id=tonumber(arg:match("^(%d+)$") or arg:match("spell:(%d+)"))
    if index and GetTime()<expires then id=snapshot[tonumber(index)] end
    if not (item and arg=="off") and (not id or id<=0 or id>=2147483648) then
        print("请用 /fc buffs 获取新序号，或提供增益法术ID或法术链接")
        return
    end
    if item then
        db.trinkets=db.trinkets or {}
        db.trinkets[item]=id
    else db.procAura=id end
    print((item and ("饰品 "..item) or "通用").." · "..(id or "已解绑")..(InCombatLockdown() and " · 脱战后更新" or ""))
end

-- On Forever the engine alone controls visibility. Never inspect slot state.
local root,signature,caption,container,hasSlot
local function build(parent,ids,key,dyres)
    if root then root:Hide() end
    root=CreateFrame("Frame",nil,parent)
    root:SetAllPoints()
    root:EnableMouse(false)
    container=DyresToolkit.CreateAuraContainer(root)
    container:SetPoint("CENTER")
    container:SetSize(1,1)
    local function slot(key,spell,left)
        container:AddAuraSlot(key,"HELPFUL",{
            candidateFilters={includeSpellIDs=left and {[spell]=true} or ids},
            initializeFrame=function(button)
                button:ClearAllPoints()
                button:SetSize(34,34)
                button:EnableMouse(false)
                if left then button:SetPoint("RIGHT",root,"LEFT",-7,0)
                else button:SetPoint("LEFT",root,"RIGHT",7,0) end
                local icon=button:CreateTexture(nil,"ARTWORK")
                icon:SetAllPoints()
                if left then icon:SetTexture(C_Spell.GetSpellTexture(686))
                else button:SetIcon(icon) end
                local text=button:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                text:SetPoint("TOP",button,"BOTTOM",0,-2)
                if left then text:SetText("瞬发") else caption=text end
                local time=button:CreateFontString(nil,"OVERLAY","NumberFontNormal")
                time:SetPoint("CENTER")
                button:SetDurationText(time,{})
            end,
        })
    end
    caption=nil
    if not dyres then slot("fcNightfall",nightfall,true) end
    hasSlot=key~=""
    if hasSlot then slot("fcTrinket",nil,false) end
    container:SetUnit("player")
    container:UpdateAllAuras()
    signature=key
end

function ns.procHints(parent,db,enabled,aoe,rush)
    local dyres=DyresBuffRemindersDB~=nil or read(C_AddOns and C_AddOns.IsAddOnLoaded,"DyresBuffReminders")
    local native=read(DyresToolkit and DyresToolkit.AuraEngineKind)=="engine"
    local ids,key=filters(db)
    if native and signature~=key and not InCombatLockdown() and not db.noProc then
        if dyres and key=="" then
            signature=key
        elseif hasSlot and key~="" then
            container:SetAuraSlotCandidateFilters("fcTrinket",{includeSpellIDs=ids})
            container:UpdateAllAuras()
            signature=key
        else build(parent,ids,key,dyres) end
    end
    if root then root:SetShown(native and enabled and not db.noProc and signature==key and (not dyres or key~="")) end
    if not enabled or db.noProc then return end
    if native then
        if caption and not rush then caption:SetText(ns.burstReady(db)[1] or "饰品触发")
        elseif caption then caption:SetText("饰品触发") end
        return
    end
    local message
    local triggered=false
    if not rush then for id in pairs(ids) do if active(id) then triggered=true break end end end
    if triggered then
        local ready=ns.burstReady(db)
        message="饰品触发"..(ready[1] and " · "..table.concat(ready," · ") or "")
    end
    if not aoe and active(nightfall) and read(C_Spell and C_Spell.IsSpellUsable,686)~=false then
        bolt.name=read(C_Spell and C_Spell.GetSpellName,686) or bolt.label
        return bolt,message
    end
    return nil,message
end
