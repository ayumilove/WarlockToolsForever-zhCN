local _,ns=...
local _,class=UnitClass("player")
local read=ns.read
local book,reverse={},{}
local aliases={["灾祸"]="痛苦灾祸",["斜掠"]="扫击",["割裂"]="撕扯",["槌击"]="重殴",["精灵之火（野性）"]="精灵之火(野性)"}
local function resolve(name)
    if book[name] then return name end
    return aliases[name] or name
end
function ns.rank(name) return book[resolve(name)] end
local function scan()
    local b=C_SpellBook
    local names,ids={},{}
    local function add(id,name)
        if id and name then names[name],ids[id]=id,name end
    end
    if b and b.GetNumSpellBookSkillLines and Enum and Enum.SpellBookItemType and Enum.SpellBookSpellBank then
        for line=1,b.GetNumSpellBookSkillLines() do
            local info=b.GetSpellBookSkillLineInfo(line)
            if info then
                for slot=info.itemIndexOffset+1,info.itemIndexOffset+info.numSpellBookItems do
                    local item=b.GetSpellBookItemInfo(slot,Enum.SpellBookSpellBank.Player)
                    if item and item.itemType==Enum.SpellBookItemType.Spell and not item.isOffSpec then
                        add(item.spellID,item.name)
                    end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellBookItemInfo then
        for tab=1,GetNumSpellTabs() do
            local _,_,start,count=GetSpellTabInfo(tab)
            for slot=start+1,start+count do
                local kind,id=GetSpellBookItemInfo(slot,"spell")
                if kind=="SPELL" then add(id,GetSpellBookItemName(slot,"spell")) end
            end
        end
    end
    return names,ids
end
local dirty=true
local eclipse=false
local function hasEclipse()
    local function matches(name) return name=="日月之蚀" or name=="月蚀" end
    if book["日月之蚀"] or book["月蚀"] then return true end
    if GetNumTalents and GetTalentInfo then
        for i=1,GetNumTalents(1) do
            local name,_,_,_,points=GetTalentInfo(1,i)
            if matches(name) and type(points)=="number" and points>0 then return true end
        end
    end
    local id=read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not id or not C_Traits then return false end
    for _,tree in ipairs(C_Traits.GetConfigInfo(id).treeIDs or {}) do
        for _,node in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
            local info=C_Traits.GetNodeInfo(id,node)
            local active=info and info.activeEntry
            if active and (active.rank or info.activeRank or 0)>0 then
                local entry=C_Traits.GetEntryInfo(id,active.entryID)
                local def=entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                if def and matches(read(C_Spell.GetSpellName,def.spellID)) then return true end
            end
        end
    end
    return false
end
function ns.refreshRanks()
    if not dirty or InCombatLockdown() then return end
    local ok,names,ids=pcall(scan)
    if ok then book,reverse=names,ids else book,reverse={},{} end
    dirty=not ok or not next(book)
    eclipse=class=="DRUID" and read(hasEclipse)
    if ns.refreshAff then ns.refreshAff() end
end
local durations={["月火术"]=12,["虫群"]=12,["精灵之火"]=40,["精灵之火（野性）"]=40,
    ["斜掠"]=9,["割裂"]=12,["割伤"]=15,["暗言术：痛"]=18,["噬灵瘟疫"]=24,
    ["神圣之火"]=7,["献祭"]=15,["腐蚀术"]=18,["痛苦灾祸"]=24,["浩劫灾祸"]=30,
    ["挫志咆哮"]=25,["奉献"]=8,["吸血鬼的拥抱"]=60}
local timers,sent,wrath,stars={},{},0,0
local function target()
    return read(UnitGUID,"target") or read(DyresToolkit and DyresToolkit.MobKey,"target") or "current"
end
local changes={PLAYER_LOGIN=true,PLAYER_ENTERING_WORLD=true,SPELLS_CHANGED=true,PLAYER_LEVEL_UP=true,
    PLAYER_TALENT_UPDATE=true,ACTIVE_TALENT_GROUP_CHANGED=true,TRAIT_CONFIG_UPDATED=true,
    LEARNED_SPELL_IN_TAB=true,UPDATE_SHAPESHIFT_FORM=true,PLAYER_EQUIPMENT_CHANGED=true}
function ns.rotationEvent(event,unit,a,b)
    if changes[event] then
        dirty=true
        if event:find("TALENT") or event=="TRAIT_CONFIG_UPDATED" then wrath,stars=0,0 end
        ns.refreshRanks()
    end
    if event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_DEAD" then
        timers,sent,wrath,stars={},{},0,0
    elseif event=="PLAYER_TARGET_CHANGED" then
        timers.current=nil
        for id,key in pairs(sent) do if key=="current" then sent[id]=false end end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        timers["plate:"..unit]=nil
    elseif event:find("^UNIT_SPELLCAST_") then
        if issecretvalue and (issecretvalue(b) or (event~="UNIT_SPELLCAST_SENT" and issecretvalue(a))) then return end
        if event=="UNIT_SPELLCAST_SENT" and b then sent[b]=target()
        elseif a and event=="UNIT_SPELLCAST_SUCCEEDED" then
            local key=sent[a]
            sent[a]=nil
            local name=reverse[b] or read(C_Spell and C_Spell.GetSpellName,b)
            if not name or key==false then return end
            key=key or target()
            if name=="愤怒" and eclipse then
                wrath=math.min(4,wrath+1)
                if wrath==4 then stars=2 end
            elseif name=="星火术" and stars>0 then
                stars=stars-1
                if stars==0 then wrath=0 end
            end
            for label,seconds in pairs(durations) do
                if resolve(label)==name then
                    local t=timers[key] or {}
                    timers[key]=t
                    local old=t[name]
                    t[name]={untilTime=GetTime()+seconds,stacks=math.min(5,1+(old and old.untilTime>GetTime() and old.stacks or 0))}
                end
            end
        elseif a and (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") then sent[a]=nil end
    end
end

local stationary={["精神鞭笞"]=true,["苦修"]=true,["吸取生命"]=true,["吸取灵魂"]=true,
    ["折磨"]=true,["飓风"]=true,["火焰之雨"]=true,["地狱烈焰"]=true}
local function usable(name,moving,instant)
    local id=book[name]
    if not id then return end
    local s=C_Spell or {}
    local cd=read(s.GetSpellCooldown,id)
    if cd and (read(function() return cd.duration end) or 0)>1.6 then return end
    if read(s.IsSpellUsable,id)==false or read(s.IsSpellInRange,id,"target")==false then return end
    local costs=read(s.GetSpellPowerCost,id)
    if costs and read(function()
        for _,cost in ipairs(costs) do
            if cost.type==0 or cost.type==1 or cost.type==3 then
                local available=read(UnitPower,"player",cost.type)
                if available and cost.cost and cost.cost>available then return true end
            end
        end
    end) then return end
    if moving and not instant then
        local info=read(s.GetSpellInfo,id)
        if stationary[name] or not info or read(function() return info.castTime end)~=0 then return end
    end
    return id
end

function ns.filterAff(queue,c,bolt,motion)
    local out={}
    local moving=motion and (read(GetUnitSpeed,"player") or 0)>0
    for _,v in ipairs(queue or {}) do
        local name=resolve(v.name or v.label)
        local id=usable(name,moving,v==bolt)
        if v.texture then out[#out+1]=v
        elseif id then out[#out+1]={id=id,name=name,label=v.label} end
    end
    if #out==0 then
        local id=usable("暗影箭",moving)
        if id then out[1]={id=id,name="暗影箭",label="暗影箭"} end
    end
    return out
end
function ns.queueText(q)
    local labels={}
    for i=1,math.min(3,#q) do
        local v=q[i]
        labels[i]=v.label..(v.count and "×"..v.count or "")
    end
    return labels[1] and table.concat(labels," › ") or "等待可用技能"
end
local function percent(kind)
    local value,max=read(UnitPower,"player",kind),read(UnitPowerMax,"player",kind)
    if value and max and max>0 then return value*100/max end
end
function ns.rotation(key,m,c,db,form)
    local q,seen={},{}
    local moving=(read(GetUnitSpeed,"player") or 0)>0
    local t=timers[target()] or {}
    local now=GetTime()
    local function left(name)
        local effect=t[resolve(name)]
        return effect and effect.untilTime-now or 0
    end
    local function add(label,count)
        local name=resolve(label)
        if seen[name] then return end
        local id=usable(name,moving)
        if not id then return end
        seen[name]=true
        q[#q+1]={name=name,label=name,id=id,count=count}
    end
    local life=c.ttd
    local function dot(name,minLife)
        if left(name)<=0 and (not life or life>=minLife) then add(name) end
    end
    local aoe=m==2
    local mana=percent(0)
    local tip
    if class=="WARLOCK" then
        if aoe and c.n>=(db.rainAt or 3) then add("火焰之雨") end
        if key==3 or (key==2 and db.fire) then
            dot("献祭",6)
            if left("献祭")>0 then add("燃烧") end
        end
        if key==3 and (moving or (life and life<3)) and (read(C_Item and C_Item.GetItemCount,6265) or 0)>0 then add("暗影灼烧") end
        if key==3 and aoe and c.n==2 and ns.rank("浩劫灾祸") then
            tip="浩劫灾祸留给副目标 · 集火主目标"
        end
        dot("腐蚀术",7)
        dot("痛苦灾祸",12)
        if key==2 and c.target and c.target<35 and ns.rank("灵魂之火") then
            local proc=read(C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName,"player","毁灭","HELPFUL")
            if proc and read(function() return proc.name end)=="毁灭" then
                add("灵魂之火")
            else tip="斩杀阶段 · 以 Dyres 免费触发提示为准" end
        end
        if key==3 or db.fire then add("烧尽") end
        add("暗影箭")
        if #q==0 then add("吸取生命") end
        if mana and mana<20 and c.hp and c.hp>=(db.tapHP or 75) and not db.noResources and
            (not life or life>5) and not read(UnitChannelInfo,"player") then
            local tap=resolve("生命分流")
            local id=usable(tap,moving)
            if id then table.insert(q,1,{id=id,name=tap,label=tap}) tip="法力不足 · 安全时分流" end
        end
        if key==2 and read(UnitExists,"pet")==false then tip="请检查恶魔宠物" end
    elseif class=="DRUID" then
        if key=="cat" then
            local cp=read(GetComboPoints,"player","target") or read(UnitPower,"player",4)
            local energy=read(UnitPower,"player",3)
            if read(IsStealthed) then add("毁灭") end
            if cp and cp>0 and life and life<4 then add("凶猛撕咬") end
            if cp and cp>=5 then
                if not db.noBleed and left("割裂")<=2 and (not life or life>=8) then add("割裂") end
                add("凶猛撕咬")
            end
            if energy and energy<=(db.energyAt or 25) and mana and mana>=40 then add("变形之力") end
            if not db.noBleed then dot("斜掠",5) end
            add("撕碎") add("爪击")
            tip=cp and ("连击点 "..cp.." · 无法背击时用正面技能") or "保持流血，留意站位"
        elseif key=="bear" then
            local rage=read(UnitPower,"player",1)
            if aoe then dot("挫志咆哮",5) add("挥击") end
            dot("精灵之火（野性）",8)
            add("原始撕咬")
            local stack=t["割伤"]
            if not stack or stack.stacks<5 or left("割伤")<=3 then add("割伤") end
            if rage and rage>(db.rageAt or 50) then add("挥击") end
            add("槌击")
            tip=aoe and "多目标轮换建立仇恨" or "保留应急怒气"
        elseif form and form~=0 and form~=31 then
            tip="当前形态暂停输出建议"
        else
            if m==3 then dot("精灵之火",10) end
            if aoe and c.n>=(db.hurricaneAt or 3) and not moving then add("飓风") end
            dot("月火术",5) dot("虫群",8)
            if key==1 and not db.noEclipse and eclipse and stars>0 then add("星火术",stars) end
            add("愤怒",key==1 and not db.noEclipse and eclipse and ns.rank("星火术") and wrath<4 and (4-wrath) or nil)
            add("星火术")
            tip=key==3 and "治疗空档输出 · 注意留蓝" or (not db.noEclipse and eclipse and "按施法估算充能，实际增益优先" or "维持可用持续伤害")
        end
    elseif class=="PALADIN" then
        local consecrate=(aoe or not db.noSoloGround) and mana and mana>=(db.conserveAt or 30) and (c.near or 0)>0
        if key==2 and (read(IsEquippedItemType,"盾牌")~=false) then add("神圣之盾") end
        if aoe and consecrate then dot("奉献",5) end
        if not db.noHammer and c.target and c.target<20 then add("愤怒之锤") end
        if key==1 then add("神圣震击") end
        add("神圣打击")
        if key~=2 and not db.noJudge then
            local judge=ns.rank("审判")
            if judge and read(C_Spell and C_Spell.IsSpellUsable,judge)==true then add("审判") end
        end
        if consecrate then dot("奉献",5) end
        tip=key==2 and "审判可能嘲讽 · 由坦克手动决定" or "技能空档保持平砍"
    elseif class=="PRIEST" then
        if key~=3 and db.noHealDPS then return {},"已关闭治疗专精输出建议" end
        if key==3 then
            if c.hp and c.hp>(db.deathHP or 40) and ((c.target and c.target<20) or (moving and not db.noMoveDeath)) then add("暗言术：灭") end
            dot("暗言术：痛",db.painLife or 6) dot("噬灵瘟疫",8)
            add("心灵震爆") add("精神鞭笞")
            tip="留意反伤 · 尽量完成鞭笞引导"
        else
            if aoe and c.near>=2 and mana and mana>(db.novaMana or 50) then add("神圣新星") end
            dot("神圣之火",5)
            if key==1 then add("苦修") end
            dot("暗言术：痛",7)
            tip="治疗空档输出 · 注意留蓝"
        end
        if key~=3 or not ns.rank("精神鞭笞") then add("惩击") end
    end
    if key==3 and class=="PRIEST" and read(UnitChannelInfo,"player")=="精神鞭笞" then
        tip="完成本次引导后再切换"
    end
    if not next(book) then tip="等待可读取的已学技能" end
    return q,tip or (moving and "移动时优先瞬发" or "按当前技能和冷却调整")
end
