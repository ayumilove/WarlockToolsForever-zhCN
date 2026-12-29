local _,ns=...
local read=ns.read
local limit=400
local start,last,sampled
local function push(db,row)
    local log=db.fcLog
    if not log then log={head=0,count=0,rows={}} db.fcLog=log end
    log.head=log.head%limit+1
    log.count=math.min(limit,log.count+1)
    row.seconds=math.floor((GetTime()-start)*10)/10
    log.rows[log.head]=row
end
local function begin(db)
    if start then return end
    start,last,sampled=GetTime(),nil,nil
    push(db,{event="开始记录",time=read(date,"%Y-%m-%d %H:%M:%S")})
end
local function finish(db,reason)
    if start then push(db,{event=reason}) end
    start,last,sampled=nil,nil,nil
end
local events={
    UNIT_SPELLCAST_SUCCEEDED="施法成功",UNIT_SPELLCAST_FAILED="施法失败",
    UNIT_SPELLCAST_INTERRUPTED="施法被打断",UNIT_SPELLCAST_CHANNEL_START="开始引导",
    UNIT_SPELLCAST_CHANNEL_STOP="结束引导",
}
function ns.logEvent(db,event,id)
    if not db or not db.fcLogging then return end
    if event=="PLAYER_REGEN_ENABLED" then finish(db,"脱战")
    elseif event=="PLAYER_ENTERING_WORLD" then finish(db,"切换场景")
    elseif event=="PLAYER_DEAD" then finish(db,"死亡")
    elseif event=="PLAYER_REGEN_DISABLED" then begin(db)
    elseif start and event=="PLAYER_TARGET_CHANGED" then
        last=nil
        push(db,{event="切换目标"})
    elseif events[event] and (start or read(UnitAffectingCombat,"player")) then
        begin(db)
        local row={event=events[event]}
        if not (issecretvalue and issecretvalue(id)) and type(id)=="number" then
            row.spellID=id
            row.spell=read(C_Spell and C_Spell.GetSpellName,id)
        end
        push(db,row)
    end
end
local function round(value)
    if value then return math.floor(value+.5) end
end
function ns.logPlan(db,c,mode,queue,hint,reason,rush,pending)
    begin(db)
    local action=queue and queue[1] and queue[1].label or hint or "无建议"
    action=action:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local key=table.concat({mode,c.n,action,reason or "",rush or "",pending or ""},"/")
    local now=GetTime()
    if key==last and now-sampled<5 then return end
    last,sampled=key,now
    local mp,max=read(UnitPower,"player",0),read(UnitPowerMax,"player",0)
    local row={event="推荐",action=action,reason=reason,mode=mode,enemies=c.n,
        near=c.near,hp=round(c.hp),target=round(c.target),ttd=round(c.ttd),
        burst=rush,pending=pending}
    if mp and max and max>0 then row.mana=round(mp*100/max) end
    local speed=read(GetUnitSpeed,"player")
    if speed then row.moving=speed>0 end
    push(db,row)
end
function ns.logCommand(db,s)
    if s=="log on" then
        db.fcLogging=true
        if read(UnitAffectingCombat,"player") then begin(db) end
    elseif s=="log off" then
        finish(db,"停止记录")
        db.fcLogging=nil
    elseif s=="log clear" then
        db.fcLog=nil
        start,last,sampled=nil,nil,nil
    end
    local log=db.fcLog
    local count=log and log.count or 0
    print("施法指引记录 "..(db.fcLogging and "已开启" or "已关闭").." · "..count.."/"..limit)
    if s~="log" or not log then return end
    for offset=math.min(count,10)-1,0,-1 do
        local r=log.rows[(log.head-offset-1)%limit+1]
        local line=string.format("+%.1fs %s %s",r.seconds,r.event,r.action or r.spell or r.spellID or r.time or "")
        if r.action then
            line=line.." · "..r.enemies.."敌 血"..(r.hp or "?").."% 蓝"..(r.mana or "?").."% · "..(r.reason or "")
        end
        print(line)
    end
end
