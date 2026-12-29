local _, ns = ...
local _, class = UnitClass("player")
if class ~= "WARLOCK" then return end

local function plain(value)
    if not (issecretvalue and issecretvalue(value)) then return value end
end

local effects = {
    {id=980, label="痛苦灾祸", seconds=24, ranks={980,1014,6217,11711,11712,11713}},
    {id=172, label="腐蚀术", seconds=18, ranks={172,6222,6223,7648,11671,11672,25311}},
    {id=18265, label="生命虹吸", seconds=30, ranks={18265,18879,18880,18881}},
    {id=1316697, label="折磨", ranks={1316697}},
    {id=5740, label="火焰之雨", ranks={5740,6219,11677,11678}},
    {id=689, label="吸取生命", ranks={689,699,709,7651,11699,11700}},
    {id=1949, label="地狱烈焰", ranks={1949,11683,11684}},
}
local channelUntil=0
local names, byID, learned = {}, {}, {}
local function book()
    for i,e in ipairs(effects) do
        local name = ns.read(C_Spell and C_Spell.GetSpellName,e.id)
        e.name = name or e.label
        names[e.name] = i
        local known = C_SpellBook and C_SpellBook.IsSpellKnown
        learned[i] = not known
        for _,id in ipairs(e.ranks) do
            byID[id] = i
            if known and ns.read(known,id) then learned[i] = true end
        end
        if ns.rank then
            local id=ns.rank(e.name) or ns.rank(e.label)
            learned[i]=id~=nil
            if id then byID[id]=i names[e.label]=i end
        end
    end
end

local pending, expires, plates = {}, {}, {}
ns.refreshAff=book
local attempts={}
local previousPick
local function avoided(key,id,at)
    local i=byID[id]
    if not i or i>3 or key=="target" or type(at)~="number" then return end
    local records=attempts[key] or {}
    attempts[key]=records
    local rec=records[i]
    if rec and rec.at==at then
        if expires[key] then expires[key][i]=rec.before end
        rec.failed=true
    elseif not rec or at>rec.at then
        records[i]={at=at,failed=true,before=expires[key] and expires[key][i]}
    end
end
local function targetKey()
    local guid = ns.read(UnitGUID,"target") or ns.read(DyresToolkit and DyresToolkit.MobKey,"target")
    if guid then return guid end
    for unit in pairs(plates) do
        if ns.read(UnitIsUnit,unit,"target") then return unit end
    end
    return "current"
end

-- Cast success is an estimate, not proof that a debuff landed.
function ns.affEvent(event,unit,a,b,c)
    if event=="PLAYER_LOGIN" or event=="SPELLS_CHANGED" or event=="LEARNED_SPELL_IN_TAB" or event=="PLAYER_LEVEL_UP" or event=="PLAYER_TALENT_UPDATE" then
        if DyresToolkit and not DyresToolkit.CastCNAvoid then DyresToolkit.CastCNAvoid=avoided end
        if not InCombatLockdown() then book() end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        pending,expires,attempts={},{},{}
        channelUntil=0
        if event=="PLAYER_ENTERING_WORLD" then plates={} end
        if not InCombatLockdown() then book() end
    elseif event=="NAME_PLATE_UNIT_ADDED" and plain(unit) then
        plates[unit]=true
    elseif event=="NAME_PLATE_UNIT_REMOVED" and plain(unit) then
        if previousPick==unit then previousPick=nil end
        attempts[unit],attempts["plate:"..unit]=nil,nil
        plates[unit],expires[unit],expires["plate:"..unit]=nil,nil,nil
        for cast,key in pairs(pending) do
            if key==unit or key=="plate:"..unit then pending[cast]=false end
        end
    elseif event=="PLAYER_TARGET_CHANGED" then
        previousPick=nil
        expires.current=nil
        for cast,key in pairs(pending) do if key=="current" then pending[cast]=false end end
    elseif plain(unit)=="player" then
        if event=="UNIT_SPELLCAST_CHANNEL_START" then
            channelUntil=byID[plain(b)]==7 and GetTime()+15 or 0
        elseif event=="UNIT_SPELLCAST_CHANNEL_STOP" then
            channelUntil=0
        elseif event=="UNIT_SPELLCAST_SENT" and plain(b) then
            pending[b]=targetKey()
        elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
            local cast,id=plain(a),plain(b)
            local key=pending[cast]
            if cast then pending[cast]=nil end
            if not id or key==false then return end
            local i=byID[id] or (C_Spell and names[plain(C_Spell.GetSpellName(id))])
            if i and effects[i].seconds then
                key=key or targetKey()
                expires[key]=expires[key] or {}
                local seconds=id==172 and 12 or id==6222 and 15 or effects[i].seconds
                local now=GetTime()
                attempts[key]=attempts[key] or {}
                local rec=attempts[key][i]
                if not (rec and rec.failed and rec.at==now) then
                    attempts[key][i]={at=now,before=expires[key][i]}
                    expires[key][i]=now+seconds
                end
            end
        elseif (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and plain(a) then
            pending[a]=nil
        end
    end
end

local small={"bane","corruption",agonyOnly=true}
local curse={"bane",agonyOnly=true}
local empty={}
local routes={{1,2,3,4},{1,2,3,4},{2,1,3,4},{5},{7},{1,7},{1,2,5},{1,2,4},{4},{1,5}}
local function canBurn(c,db)
    return learned[7] and not db.noBurn and c.hp and c.hp>=(db.burnAt or 75)
        and c.heal and c.near>=3
end

function ns.burnWarning(c,db)
    local name=ns.read(UnitChannelInfo,"player")
    if channelUntil<=GetTime() and not (name and name==effects[7].name) then return end
    if not c.hp then return "血量不可读 · 请检查生命值" end
    if c.hp<=(db.stopAt or 50) then return "生命值过低 · 请停止自焚" end
end

-- 2026-11-15 reference values, never a prediction of this character's DPS.
-- Compare partial ticks against the time the selected target is likely to live.
local function payoff(i,life)
    if not life then return true end
    local ticks=math.floor(math.min(life,effects[i].seconds)/(i==1 and 2 or 3))
    local damage=i==1 and (76*math.min(ticks,4)+99*math.min(4,math.max(0,ticks-4))
        +122*math.max(0,ticks-8)) or ticks*(i==2 and 159 or 70)
    return damage/1.5>=({148,217,287})[i]
end

function ns.affRoute(mode,c,db)
    if mode==4 then return 4 end
    if mode==3 then return 3 end
    if mode==1 or c.n==2 then
        if c.ttd and c.ttd<6 then return 9 end
        if c.ttd and c.ttd<21 then return 8 end
        return mode
    end
    local burn=canBurn(c,db)
    if c.n==3 then
        if c.ttd and c.ttd<12 then return burn and 5 or 4 end
        return burn and 6 or 10
    end
    if burn and c.near*214>=c.n*119 then return 5 end
    if c.ttd and c.ttd>=12 then return 7 end
    return 4
end

function ns.affPlan(route)
    if route==4 or route==5 or route==9 then return empty end
    if route==6 or route==10 then return curse end
    if route==7 or route==8 then return small end
    return ns.platePlans.WARLOCK[1]
end

local keys={"bane","corruption","siphon"}
local function unitKey(unit)
    return ns.read(UnitGUID,unit) or ns.read(DyresToolkit and DyresToolkit.MobKey,unit) or unit
end

function ns.retryDot(i)
    local timers=expires[targetKey()]
    if timers then timers[i]=nil end
end

local function timersFor(unit,key)
    local fallback=expires[key] or {}
    if ns.read(DyresToolkit and DyresToolkit.AuraEngineKind)~="lua" then return fallback end
    local timers={}
    for index=1,40 do
        local ok,a=pcall(C_UnitAuras.GetAuraDataByIndex,unit,index,"HARMFUL|PLAYER")
        if not ok or (issecretvalue and issecretvalue(a)) then return fallback end
        if not a then return timers end
        local id,finish=plain(a.spellId),plain(a.expirationTime)
        if not id or not finish then return fallback end
        local i=byID[id] or names[plain(a.name)]
        if i then timers[i]=finish end
    end
    return timers
end

-- One marker at most. Stay on the current target until its route is covered.
-- Never transfer the selected target's TTD estimate to another mob.
function ns.plateHints(route,c,db)
    if not route or not c.enemies or (db.noPick and db.noExpiry) then return end
    local plan=ns.affPlan(route)
    if #plan==0 then return end
    local slots=ns.read(DyresToolkit and DyresToolkit.CastCNSlots)
    local now,current=GetTime(),targetKey()
    local best,hints={},{}
    local soon,remaining
    for _,unit in ipairs(c.enemies) do
        local key=unitKey(unit)
        local selected=current==key or ns.read(UnitIsUnit,unit,"target")
        local hp=ns.percent(unit)
        local life=selected and c.ttd or (c.lives and c.lives[unit])
        local marks,missing,first={},0,nil
        local timers=timersFor(unit,key)
        for _,i in ipairs(routes[route]) do
            local slot=keys[i]
            if slot and learned[i] and (not slots or slots[slot]) and payoff(i,life)
                and not (i==3 and life and life<21)
                and (not hp or hp>15 or (life and life>=12)) then
                local left=(timers[i] or 0)-now
                if left<=0 then
                    missing=missing+1
                    first=first or i
                    if timers[i] and not db.noExpiry then marks[slot]="overdue" end
                elseif left<=3 and not db.noExpiry then
                    marks[slot]=left<=1 and "urgent" or "soon"
                    if selected and (not remaining or left<remaining) then
                        soon,remaining=effects[i].label,left
                    end
                end
            end
        end
        hints[unit]=marks
        local multi=c.n>1 and route~=3
        if first and (selected or (multi and current~="current")) then
            local score=(selected and 1000 or 0)+missing*100+(hp or 50)
            if unit==previousPick then score=score+12 end
            if not best.score or score>best.score or (score==best.score and unit<best.unit) then
                best={unit=unit,score=score,first=first,selected=selected}
            end
        end
    end
    previousPick=best.unit
    if best.unit and not db.noPick then
        local marks=hints[best.unit]
        local slot=keys[best.first]
        marks[slot]=marks[slot] or "pick"
        if not best.selected then marks.label="↓ 补"..effects[best.first].label end
    end
    return hints,best.unit and not best.selected and not db.noPick and effects[best.first].label,soon
end

local function sequence(mode)
    local result={}
    for _,i in ipairs(routes[mode]) do
        if i==5 and not learned[i] then i=4 end
        if i==4 and not learned[i] then i=6 end
        if learned[i] then result[#result+1]=i end
    end
    return result
end

function ns.affHint(mode,c,db)
    local route=sequence(mode)
    if #route==0 then return "未学会对应技能","请检查法术书" end
    local timers=timersFor("target",targetKey())
    local now=GetTime()
    local nextIndex, parts, queue=nil,{},{}
    for _,i in ipairs(route) do
        local e=effects[i]
        if not e.seconds or ((timers[i] or 0)<=now and payoff(i,c.ttd)) then
            nextIndex=nextIndex or i
            queue[#queue+1]=e
        end
        local color=i==nextIndex and "ffffd45a" or "ff98a6b8"
        parts[#parts+1]="|c"..color..e.label.."|r"
    end
    local tip="队列按施法估算 · 抵抗后看姓名板补挂"
    if mode==2 then tip="两只分别挂满三种效果，再引导折磨"
    elseif mode==3 then tip="按团队分工补诅咒，避免提前刷新"
    elseif mode==9 then tip="目标即将死亡，跳过长效技能"
    elseif mode==8 then tip="预计存活时间较短，跳过生命虹吸"
    elseif mode>=4 then
        if mode==5 or mode==6 then
            tip="自焚 "..(214*c.near).." / 火雨 "..(119*c.n).." · 参考 DPA，留意血量"
        elseif not learned[5] then tip="未学火雨，改用单体填充"
        elseif db.mode==4 then tip="手动火雨 · 选好落点"
        elseif db.noBurn then tip="已关闭自焚建议"
        elseif not learned[7] then tip="未学地狱烈焰"
        elseif not c.hp or c.hp<(db.burnAt or 75) then tip="生命值不足或不可读，避免自焚"
        elseif not c.heal then tip="未确认治疗覆盖，优先远程"
        elseif c.near<3 then tip="未确认近身，分散时分挂持续伤害"
        else tip="近身目标较少，火雨覆盖更多时优先火雨" end
    end
    if (mode==4 or mode==7 or mode==10) and learned[5] and not db.mode then
        tip="火雨参考 "..(119*c.n).." · "..tip
    end
    if ns.read(UnitChannelInfo,"player") then tip="引导中 · 留意血量和剩余时间" end
    return table.concat(parts," › "),tip,queue
end

-- Only create fixed character macros when explicitly requested, never edit existing ones.
function ns.affMacros()
    if InCombatLockdown() then print("脱战后再输入 /fc macros") return end
    if not CreateMacro or not GetMacroIndexByName then print("客户端不支持创建宏") return end
    book()
    for _,entry in ipairs({{"FC-Solo",1},{"FC-Duo",2},{"FC-Rain",4},{"FC-Burn",5}}) do
        local name,mode=entry[1],entry[2]
        local skills={}
        for _,i in ipairs(sequence(mode)) do skills[#skills+1]=effects[i].name end
        if GetMacroIndexByName(name)>0 then
            print(name.." 已存在，保留原宏")
        elseif (mode==4 and not learned[5]) or #skills~=#routes[mode] then
            print(name.." 所需技能未学齐")
        else
            local body="#showtooltip\n"
            if mode==4 or mode==5 then
                body=body.."/cast [nochanneling] "..skills[1]
            else
                body=body.."/cast [mod:shift,nochanneling] "..skills[#skills]
                    .."\n/castsequence [nomod,nochanneling] reset=target/combat/12 "..table.concat(skills,", ")..", null"
            end
            local ok,index=pcall(CreateMacro,name,134400,body,true)
            print(name..(ok and index and " 已创建，请从 /macro 拖到动作条" or " 创建失败，请检查宏空间"))
        end
    end
end

-- Keep protected buttons independent of the moving, frequently resized HUD.
local strip, layout
function ns.dotStrip(db,aff)
    if InCombatLockdown() then return end
    local kit=DyresToolkit
    local enabled=aff and not db.off and db.noStrip==false and kit and ns.read(kit.AuraEngineKind)
    local signature=enabled and table.concat({db.x or 0,db.y or -155,db.always and 1 or 0,
        learned[1] and 1 or 0,learned[2] and 1 or 0,learned[3] and 1 or 0},":")
    if signature==layout then return end
    if strip then
        UnregisterStateDriver(strip,"visibility")
        strip:Hide()
    end
    layout=signature
    if not enabled then return end
    if not strip then
        strip=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        strip:SetSize(112,34)
        strip:SetClampedToScreen(true)
        local container=kit.CreateAuraContainer(strip)
        container:SetSize(1,1)
        container:SetPoint("CENTER")
        for i=1,3 do
            local e=effects[i]
            local cast=CreateFrame("Button",nil,strip,"SecureActionButtonTemplate")
            strip[i]=cast
            cast:SetSize(34,34)
            cast:SetFrameLevel(container:GetFrameLevel()+10)
            cast:RegisterForClicks("AnyUp","AnyDown")
            cast:SetAttribute("useOnKeyDown",false)
            cast:SetAttribute("type1","spell")
            cast:SetAttribute("unit","target")
            cast:SetAttribute("spell",e.name)
            cast:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
            local grey=strip:CreateTexture(nil,"BACKGROUND")
            grey:SetAllPoints(cast)
            grey:SetTexture(C_Spell.GetSpellTexture(e.id))
            grey:SetDesaturated(true)
            grey:SetVertexColor(.65,.65,.65)
            cast.grey=grey
            local ids={}
            for _,id in ipairs(e.ranks) do ids[id]=true end
            container:AddAuraSlot(keys[i],"HARMFUL|PLAYER",{
                candidateFilters={includeSpellIDs=ids},
                initializeFrame=function(button)
                    button:ClearAllPoints()
                    button:SetAllPoints(cast)
                    button:EnableMouse(false)
                    local icon=button:CreateTexture(nil,"ARTWORK")
                    icon:SetAllPoints()
                    button:SetIcon(icon)
                    local cd=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate")
                    cd:SetAllPoints()
                    cd:EnableMouse(false)
                    cd:SetHideCountdownNumbers(true)
                    cd:SetSwipeColor(0,0,0,.35)
                    button:SetDurationCooldown(cd)
                    local text=cd:CreateFontString(nil,"OVERLAY","NumberFontNormal")
                    text:SetPoint("CENTER")
                    button:SetDurationText(text,{})
                end,
            })
        end
        container:SetUnit("target")
        container:UpdateAllAuras()
    end
    strip:ClearAllPoints()
    strip:SetPoint("CENTER",UIParent,"CENTER",db.x or 0,(db.y or -155)-84)
    local count=0
    for i=1,3 do if learned[i] then count=count+1 end end
    local x=(1-count)*19
    for i=1,3 do
        local b=strip[i]
        b:ClearAllPoints()
        b:SetPoint("CENTER",x,0)
        b:SetShown(learned[i])
        b.grey:SetShown(learned[i])
        if learned[i] then x=x+38 end
    end
    RegisterStateDriver(strip,"visibility",db.always and "[@target,harm,nodead] show; hide"
        or "[@target,harm,nodead,combat] show; hide")
end

-- Never infer an aura from the visibility of a protected widget.
local rushEnd,used,opened,manual,blocked=0,false,false,false,false
function ns.resetRush()
    rushEnd,used,opened,manual,blocked=0,false,false,false,false
end
function ns.startRush(seconds)
    rushEnd,used,opened,manual,blocked=GetTime()+seconds,true,true,true,seconds==0
end
function ns.beforeRush(db,hp)
    local at=db.executeAt or 20
    return not used and not blocked and not db.noRush and hp and hp>at and hp<=at+5
end
local function ready(fn,id)
    if not fn then return end
    local ok,start,duration,enabled=pcall(fn,id)
    if ok and plain(start)==0 and plain(duration)==0 and (plain(enabled)==1 or plain(enabled)==true) then return true end
end
function ns.rushHint(db,boss,hp,fighting,life)
    local now=GetTime()
    if fighting and boss and not blocked and not db.noRush then
        local execute=hp and hp>0 and hp<=(db.executeAt or 20)
        if not used and execute then
            used,opened,manual=true,true,false
            rushEnd=math.max(rushEnd,now+(db.rushSeconds or 15))
        elseif not opened and db.opener and hp and hp>=95 then
            opened,manual=true,false
            rushEnd=now+(db.rushSeconds or 15)
        end
    end
    if not manual and (not boss or not fighting) then return end
    if now>=rushEnd then return end
    local parts={"爆发 "..math.ceil(rushEnd-now).."秒"}
    if not manual and life and life<4 then
        parts[#parts+1]="收尾 · 保留长冷却"
    else
        for _,name in ipairs(ns.burstReady(db)) do parts[#parts+1]=name end
    end
    return table.concat(parts," · ")
end
function ns.burstReady(db)
    local parts={}
    local skills={20572,26297,33702}
    if db.burstSpell then table.insert(skills,1,db.burstSpell) end
    for _,id in ipairs(skills) do
        if ns.read(C_SpellBook and C_SpellBook.IsSpellKnown,id) then
            local cd=ns.read(C_Spell and C_Spell.GetSpellCooldown,id)
            if cd and ns.read(function() return cd.startTime end)==0 then
                parts[#parts+1]=ns.read(C_Spell.GetSpellName,id) or "爆发技能"
                break
            end
        end
    end
    for slot=13,14 do
        local id=ns.read(GetInventoryItemID,"player",slot)
        if id and ns.read(C_Item and C_Item.GetItemSpell,id)
            and ready(function(s) return GetInventoryItemCooldown("player",s) end,slot) then
            parts[#parts+1]=slot==13 and "上饰品" or "下饰品"
        end
    end
    if db.potion and (ns.read(C_Item and C_Item.GetItemCount,db.potion) or 0)>0
        and ready(C_Container and C_Container.GetItemCooldown or GetItemCooldown,db.potion) then
        parts[#parts+1]=ns.read(C_Item.GetItemNameByID,db.potion) or "药水"
    end
    return parts
end
