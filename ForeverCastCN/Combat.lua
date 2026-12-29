local _, ns = ...
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
ns.read=read

function ns.percent(unit)
    local hp,max=read(UnitHealth,unit),read(UnitHealthMax,unit)
    if hp and max and max>0 then return hp*100/max end
    if CurveConstants and CurveConstants.ScaleTo100 then
        return read(UnitHealthPercent,unit,true,CurveConstants.ScaleTo100)
    end
end

-- Plate tokens are recycled. Forget history when a plate leaves.
local histories={}
function ns.dropPlate(unit) histories[unit]=nil end
local stable,pending,since=1,nil,0
local stackUntil,healerUntil,checkAt=0,0,0
local healer=false
function ns.resetCombat(event)
    histories.target=nil
    if event~="PLAYER_TARGET_CHANGED" then
        histories={}
        stable,pending,stackUntil,healerUntil,checkAt=1,nil,0,0,0
    end
end
function ns.confirm(kind)
    if kind=="stack" then stackUntil=GetTime()+15
    elseif kind=="heal" then healerUntil=GetTime()+30
    else stackUntil,healerUntil=0,0 end
end
local function ttd(now,unit,life)
    if not life or life<=0 then histories[unit]=nil return end
    local samples=histories[unit] or {}
    local last=samples[#samples]
    if last and (life>last.hp+3 or now-last.t>2) then samples={} last=nil end
    if not last or now-last.t>=.3 then samples[#samples+1]={t=now,hp=life} end
    while #samples>1 and now-samples[1].t>5 do table.remove(samples,1) end
    histories[unit]=samples
    local start=samples[1]
    if now-start.t>=1.4 and start.hp-life>=3 then
        return life*(now-start.t)/(start.hp-life)
    end
end

local function hasHealer(now)
    if now<healerUntil then return true end
    if now<checkAt then return healer end
    checkAt,healer=now+1,false
    local raid=read(IsInRaid)
    for i=1,(read(GetNumGroupMembers) or 0) do
        local u=(raid and "raid" or "party")..i
        if read(UnitGroupRolesAssigned,u)=="HEALER" and read(UnitIsConnected,u)
            and read(UnitIsDeadOrGhost,u)==false and read(UnitInRange,u)==true then
            healer=true
            break
        end
    end
    return healer
end

local function nearby(u)
    local dist=read(UnitDistanceSquared,u)
    if type(dist)=="number" and dist>0 then return dist<=100 end
    return read(CheckInteractDistance,u,3)==true
end

-- Exclude enemies targeting an unrelated player. Unknown targets remain estimates.
function ns.context(plates,hostile,manual,aff)
    local now=GetTime()
    local count,near=0,0
    local enemies=aff and {}
    for u in pairs(plates) do
        if hostile(u) and read(UnitAffectingCombat,u) and not read(UnitIsPlayer,u) then
            local victim=u.."target"
            if not read(UnitIsPlayer,victim) or read(UnitIsUnit,victim,"player")
                or read(UnitInParty,victim) or read(UnitInRaid,victim) or read(UnitIsUnit,u,"target") then
                count=count+1
                if enemies then enemies[#enemies+1]=u end
                if nearby(u) then near=near+1 end
            end
        end
    end
    count=math.max(1,count)
    if count==stable then pending=nil
    elseif count~=pending then pending,since=count,now
    elseif now-since>=.8 then stable,pending=count,nil end
    local n=manual==1 and 1 or manual==2 and 2 or stable
    local c={n=n,near=math.min(n,near),hp=ns.percent("player"),target=ns.percent("target")}
    c.ttd=ttd(now,"target",c.target)
    if near==0 and nearby("target") then c.near=1 end
    if aff then
        c.enemies=enemies
        c.lives={}
        for _,unit in ipairs(enemies) do
            local estimate=ttd(now,unit,ns.percent(unit))
            c.lives[unit]=estimate
            if read(UnitIsUnit,unit,"target") then
                c.selected=unit
                c.ttd=c.ttd or estimate
            end
        end
        c.heal=hasHealer(now)
        if now<stackUntil then c.near=n end
    end
    return c
end
