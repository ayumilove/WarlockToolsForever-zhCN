local _,ns=...
-- Expected base ticks, not combat-log damage. Scale segments to a readable
-- channel interval, otherwise use the base interval from CHANNEL_START.
local spells={
    {1316697,"折磨",6,6}, {689,"吸取生命",5,5}, {1120,"吸取灵魂",15,5},
    {1949,"地狱烈焰",15,15}, {5740,"火焰之雨",8,4},
    {47540,"苦修",2,2}, {15407,"精神鞭笞",3,3}, {16914,"飓风",10,10},
}
local function public(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end
local function identify(id,name)
    local lookup=C_Spell and C_Spell.GetSpellName
    name=name or (id and ns.read(lookup,id))
    for _,spec in ipairs(spells) do
        if id==spec[1] or (name and (name==spec[2] or name==ns.read(lookup,spec[1]))) then
            return spec
        end
    end
end

function ns.newChannel(anchor)
    local frame=CreateFrame("Frame",nil,UIParent)
    frame:SetPoint("TOP",anchor,"BOTTOM",0,-5)
    frame:SetSize(204,28)
    frame:EnableMouse(false)
    frame:Hide()
    local label=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("BOTTOM")
    label:SetShadowOffset(1,-1)
    local bars={}
    local spec,start,finish,shown,soon,pending
    local requested,releaseAt
    local function stop()
        spec,start,finish,shown,pending=nil,nil,nil,nil,nil
        requested,releaseAt=nil,nil
        frame:Hide()
    end
    local function draw()
        local now=GetTime()
        if not spec or now>=finish then stop() return end
        local total=spec[4]
        local elapsed=math.max(0,(now-start)/(finish-start)*total)
        local done=math.min(total-1,math.floor(elapsed))
        if shown~=done then
            for i=1,total do
                local bar=bars[i]
                if i<=done then bar:SetColorTexture(.16,.84,.75,1)
                elseif i==done+1 then bar:SetColorTexture(1,.77,.21,1)
                else bar:SetColorTexture(.21,.25,.32,.95) end
            end
            shown=done
        end
        local nextTick=(done+1-elapsed)*(finish-start)/total
        local message=string.format("%s  ·  约 %d/%d 跳  ·  下跳 %.1fs",spec[2],done,total,nextTick)
        if pending then message=message.."  ›  "..pending
        elseif soon then message=message.."  |cffffd45a"..soon.."将结束|r" end
        label:SetText(message)
    end
    local wait=0
    frame:SetScript("OnUpdate",function(_,dt)
        wait=wait+dt
        if wait>=.05 then wait=0 draw() end
    end)
    local api={stop=stop}
    function api:event(event,id)
        if event=="UNIT_SPELLCAST_CHANNEL_STOP" or event=="PLAYER_ENTERING_WORLD"
            or event=="PLAYER_DEAD" then stop() return end
        if event~="UNIT_SPELLCAST_CHANNEL_START" and event~="UNIT_SPELLCAST_CHANNEL_UPDATE" then return end
        local ok,name,_,_,a,b,_,_,spell=pcall(UnitChannelInfo,"player")
        local new=identify(public(id) or (ok and public(spell)),ok and public(name))
        if not new and event=="UNIT_SPELLCAST_CHANNEL_UPDATE" then new=spec end
        if not new then stop() return end
        if event=="UNIT_SPELLCAST_CHANNEL_START" or spec~=new then
            requested,releaseAt=nil,nil
            start=GetTime()
            finish=start+new[3]
        end
        a,b=public(a),public(b)
        if ok and type(a)=="number" and type(b)=="number" and b>a and b/1000>GetTime() then
            start,finish=a/1000,b/1000
        end
        spec,shown=new,nil
        local count=spec[4]
        local stride=204/count
        for i=1,math.max(count,#bars) do
            if not bars[i] then bars[i]=frame:CreateTexture(nil,"ARTWORK") end
            local bar=bars[i]
            bar:SetShown(i<=count)
            if i<=count then
                bar:ClearAllPoints()
                bar:SetPoint("TOPLEFT",frame,"TOPLEFT",(i-1)*stride,0)
                bar:SetSize(stride-2,7)
            end
        end
        frame:Show()
        draw()
    end
    function api:prepare(name) soon,pending=name,nil end
    function api:nextSkill(name) pending=name end
    function api:current() if self:active() then return spec[2] end end
    function api:afterTick(name)
        if not name or not self:active() then
            requested,releaseAt=nil,nil
            return false
        end
        if requested~=name then
            local step=(finish-start)/spec[4]
            local now=GetTime()
            local elapsed=math.max(0,now-start)
            local ticks=math.floor(elapsed/step)
            if ticks==0 or elapsed%step>.15 then ticks=ticks+1 end
            requested,releaseAt=name,start+ticks*step
        end
        return GetTime()>=releaseAt
    end
    function api:active() return spec~=nil and GetTime()<finish end
    return api
end
