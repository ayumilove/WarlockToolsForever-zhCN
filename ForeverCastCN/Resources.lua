local _,ns=...
local _,class=UnitClass("player")
if class~="WARLOCK" then return end
local read=ns.read
local spells={
    tap={id=1454,label="生命分流",1454,1455,1456,11687,11688,11689},
    life={id=689,label="吸取生命",689,699,709,7651,11699,11700},
    soul={id=1120,label="吸取灵魂",1120,8288,8289,11675},
}
local function available(s)
    if ns.rank then
        local id=ns.rank(s.label)
        if id and read(C_Spell and C_Spell.IsSpellUsable,id)~=false then
            s.name=s.label
            return s
        end
        return
    end
    local known=C_SpellBook and C_SpellBook.IsSpellKnown
    for i=#s,1,-1 do
        local id=s[i]
        if read(known,id) then
            s.name=read(C_Spell and C_Spell.GetSpellName,id) or s.label
            if read(C_Spell and C_Spell.IsSpellUsable,id)~=false then return s end
            return
        end
    end
end

local samples,restoring,afterTap={},false,0
function ns.resourceEvent(event,unit,id)
    if event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_DEAD" then
        samples,restoring,afterTap={},false,0
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and not (issecretvalue and issecretvalue(unit)) and unit=="player" then
        if issecretvalue and issecretvalue(id) then return end
        for _,rank in ipairs(spells.tap) do
            if rank==id then samples,afterTap={},GetTime()+2 end
        end
    end
end

-- Estimate net drain over a short window. Never extrapolate through a refill.
local function mana(now)
    local cur,max=read(UnitPower,"player",0),read(UnitPowerMax,"player",0)
    if not cur or not max or max<=0 then samples={} return end
    local pct=cur*100/max
    local last=samples[#samples]
    if last and (now-last.time>2 or pct>last.value+5) then samples={} last=nil end
    if not last or now-last.time>=.3 then samples[#samples+1]={time=now,value=pct} end
    while #samples>1 and now-samples[1].time>6 do table.remove(samples,1) end
    local first=samples[1]
    local dt,spent=now-first.time,first.value-pct
    if dt>=2 and spent>=3 then return pct,pct*dt/spent end
    return pct
end

local function inventory()
    local count=read(C_Item and C_Item.GetItemCount or GetItemCount,6265)
    if not count or not C_Container then return end
    local settings=WarlockToolsForeverDB and WarlockToolsForeverDB.shards or {}
    local space,total=false,0
    for bag=0,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        local ok,free,family=pcall(C_Container.GetContainerNumFreeSlots,bag)
        if ok and not (issecretvalue and (issecretvalue(free) or issecretvalue(family))) then
            local soul=family and math.floor(family/4)%2==1
            if soul then total=total+(read(C_Container.GetContainerNumSlots,bag) or 0) end
            if free and free>0 and (bag==0 or family==0 or soul) then space=true end
        end
    end
    local limit=settings.autoLimit==false and settings.limit or (total>0 and total or 6)
    if space and count<limit then return count,limit,settings.counterLow or 2 end
end

local function stone()
    for _,id in ipairs({9421,5510,5509,5511,5512}) do
        if (read(C_Item and C_Item.GetItemCount or GetItemCount,id) or 0)>0 then
            local ok,start,duration,enabled=pcall(C_Container and C_Container.GetItemCooldown or GetItemCooldown,id)
            if ok and not (issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enabled)))
                and start==0 and duration==0 and (enabled==1 or enabled==true) then
                local icon=read(C_Item and C_Item.GetItemIconByID or GetItemIcon,id)
                if icon then return {label="治疗石",texture=icon} end
            end
        end
    end
end

local function choose(c,boss,rush,first,active,db)
    local now=GetTime()
    local mp,seconds=mana(now)
    local hp=c.hp
    if not hp or hp<=0 then restoring=false return end
    local moving=(read(GetUnitSpeed,"player") or 0)>0
    local life=c.ttd
    local filler=first.id==1316697 or first.id==689
    if hp<=30 then
        local item=stone()
        if item then return item,"生命危急 · 优先治疗石",true end
    end
    if hp>=80 or (c.heal and hp>55) then restoring=false end
    if hp<=45 or (hp<=(db.drainHP or 65) and not c.heal and not rush and filler) then restoring=true end
    if restoring and not moving and (hp<=45 or (not rush and filler)) and (not life or life>2) then
        local skill=available(spells.life)
        if skill then return skill,"生命 "..math.floor(hp).."% · 吸取恢复",hp<=30 end
    end
    local enough=life and ((seconds and seconds>=life+2) or (life<=5 and mp and mp>=10))
    if mp and hp>=(db.tapHP or 75) and not restoring and now>=afterTap and not enough then
        local urgent=mp<20 and (not rush or mp<10 or (seconds and seconds<3))
        if urgent or (not rush and c.target and c.target>0 and
            ((moving and mp<60) or (mp<(db.tapMana or 40) and filler and not active)
            or (boss and ns.beforeRush and ns.beforeRush(db,c.target) and mp<50 and filler and not active))) then
            local skill=available(spells.tap)
            if skill then return skill,"法力 "..math.floor(mp).."%"..(moving and " · 移动分流" or (boss and ns.beforeRush and ns.beforeRush(db,c.target) and " · 爆发前准备" or " · 补充法力")) end
        end
    end
    if db.noSoul or rush or moving or hp<=55 or not mp or not filler or not life or life<3
        or read(UnitIsPlayer,"target") or (mp and mp<20) then return end
    local count,limit,low=inventory()
    if not count then return end
    local urgent=count<=low
    if (boss and not urgent) or life>(urgent and 10 or 6) then return end
    local skill=available(spells.soul)
    if skill then return skill,"碎片 "..count.."/"..limit.." · 收尾补充" end
end

-- Only redirect a filler cast when the other mob can survive a full tick.
function ns.soulTarget(c,queue)
    if c.n~=2 or #c.enemies~=2 or not c.selected or not queue or not queue[1]
        or (queue[1].id~=1316697 and queue[1].id~=689)
        or not c.hp or c.hp<75 or (c.ttd and c.ttd<=10)
        or read(UnitChannelInfo,"player") or (read(GetUnitSpeed,"player") or 0)>0 then return end
    local other=c.enemies[1]==c.selected and c.enemies[2] or c.enemies[1]
    local life=c.lives[other]
    if not life or life<4 or life>=6 then return end
    local mp,max=read(UnitPower,"player",0),read(UnitPowerMax,"player",0)
    if not mp or not max or max<=0 or mp/max<.4 then return end
    local count,_,low=inventory()
    if count and count<=low and available(spells.soul) then return other end
end

function ns.resourcePlan(c,boss,rush,queue,channel,bolt,disabled,db)
    if not queue or not queue[1] then return end
    local active=channel:current() or read(UnitChannelInfo,"player")
    local skill,reason,emergency
    if not disabled then skill,reason,emergency=choose(c,boss,rush,queue[1],active,db or {}) end
    if bolt and not emergency and not (skill==spells.life and c.hp and c.hp<=45) then
        skill,reason=bolt,"夜幕 · 瞬发暗影箭"
    end
    if not skill then
        if active~=spells.soul.label and active~=spells.life.label then channel:afterTick(nil) return end
        skill,reason=queue[1],"恢复输出"
    end
    if active and not emergency then
        if active==skill.label or active==skill.name then
            channel:afterTick(nil)
            reason="继续引导 · "..reason
        elseif not channel:afterTick(skill.label) then
            return nil,nil,skill.label
        else
            reason="本跳后 · "..reason
        end
    end
    if queue[1]~=skill then
        for i=#queue,1,-1 do
            if skill.id and queue[i].id==skill.id then table.remove(queue,i) end
        end
        table.insert(queue,1,skill)
    end
    local labels={}
    for i=1,math.min(3,#queue) do labels[i]=queue[i].label end
    return table.concat(labels," › "),reason
end
