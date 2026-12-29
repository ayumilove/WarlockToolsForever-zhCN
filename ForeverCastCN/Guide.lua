local _, ns = ...
local _, class = UnitClass("player")
local trees = ns.trees[class]
if not trees then return end
local db, spec, preview
function ns.previewing() return preview end
local plates = {}
local read=ns.read

local function detect()
    -- A learned Torment identifies deep Affliction even on clients that
    -- expose no talent groups, or while group details are still loading.
    if class=="WARLOCK" and C_SpellBook and read(C_SpellBook.IsSpellKnown,1316697) then
        return 1
    end
    local best, points = nil, 0
    local function consider(name,n)
        for i,label in ipairs(trees) do
            if name and name:find(label,1,true) and n>points then
                best,points=i,n
            end
        end
    end
    if GetTalentTabInfo then
        for i=1,3 do
            local ok,a,b,c,_,e=pcall(GetTalentTabInfo,i)
            if not ok then break end
            if type(a)=="number" then consider(b,e or 0)
            else consider(a,c or 0) end
        end
    end
    local t=C_Traits
    local id=read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if best or not id or not t then return best end
    for _,tree in ipairs(t.GetConfigInfo(id).treeIDs) do
        local ids,names={},{}
        for _,g in ipairs(t.GetGroupDisplayInfoByTreeID(tree)) do
            ids[#ids+1]=g.groupID
            names[g.groupID]=g.displayName
        end
        for _,g in ipairs(t.GetGroupCurrencyInfo(id,ids) or {}) do
            local n=0
            for _,c in ipairs(g.currencyInfos or {}) do n=n+(c.spent or 0) end
            consider(names[g.traitNodeGroupID],n)
        end
    end
    return best
end

local function hostile(u)
    return read(UnitCanAttack,"player",u) and not read(UnitIsDeadOrGhost,u)
end
local function scene(aff,c)
    if db.mode and (aff or db.mode~=4) then return db.mode end
    if read(UnitClassification,"target")=="worldboss" or read(UnitLevel,"target")==-1 then return 3 end
    for i=1,5 do
        if read(UnitIsUnit,"target","boss"..i) then return 3 end
    end
    return c.n>=2 and 2 or 1
end

local f=CreateFrame("Frame",nil,UIParent)
f:SetSize(440,84)
f:SetClampedToScreen(true)
local bg=f:CreateTexture(nil,"BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(.025,.04,.07,.83)
local function line(y,font)
    local s=f:CreateFontString(nil,"OVERLAY",font)
    s:SetPoint("TOP",0,y)
    return s
end
local title=line(-8,"GameFontNormal")
local banner=line(0,"GameFontNormal")
banner:ClearAllPoints()
banner:SetPoint("BOTTOM",f,"TOP",0,6)
banner:Hide()
local spells=line(-31,"GameFontHighlightLarge")
local note=line(-59,"GameFontHighlight")
local modes={"单体","群怪","首领","火雨"}
local hud=ns.newHUD(f)
local channel=ns.newChannel(f)
local function display(queue)
    bg:SetColorTexture(.025,.04,.07,(db.opacity or 83)/100)
    local icons=hud:draw(db,queue,preview or channel:active())
    bg:SetShown(not icons or db.view~="mini")
    spells:SetShown(not icons)
    title:SetShown(not icons or db.view=="detail")
    note:SetShown(not icons or db.view=="detail")
    if not icons then f:SetSize(440,84) end
    note:ClearAllPoints()
    note:SetPoint("BOTTOM",0,9)
    f:Show()
end

local function update()
    if not db then return end
    ns.refreshRanks()
    local i=db.tree or spec or ({WARLOCK=1,DRUID=1,PALADIN=3,PRIEST=3})[class]
    local key=i
    local label=(db.tree or spec) and trees[i] or "基础输出"
    local form
    if class=="DRUID" then
        form=read(GetShapeshiftFormID)
        if form==1 then key="cat" label=label.." · 猎豹"
        elseif form==5 or form==8 then key="bear" label=label.." · 熊"
        elseif form==31 then key=1 label=label.." · 枭兽" end
    end
    -- Maintain plates even with the guide hidden or no selected target.
    local planKey = key
    if class=="WARLOCK" and key==2 and db.fire then planKey="fire" end
    local aff=class=="WARLOCK" and key==1 and ns.affHint
    if ns.dotStrip then ns.dotStrip(db,aff) end
    banner:Hide()
    local fighting=read(UnitAffectingCombat,"player")
    local idle=not preview and not db.always and fighting==false
    local c=idle and {n=1,near=0} or ns.context(plates,hostile,db.mode,aff)
    local m=scene(aff,c)
    local route=aff and ns.affRoute(m,c,db)
    local warning=ns.burnWarning and ns.burnWarning(c,db)
    if DyresToolkit and DyresToolkit.SetCastCNPlatePlan then
        local plan = ns.platePlans[class][planKey]
        if aff then plan=ns.affPlan(route) end
        if db.allDots then plan=nil end
        DyresToolkit.SetCastCNPlatePlan(plan)
    end
    local switch,soon,hints
    if DyresToolkit and DyresToolkit.SetCastCNPlateHints then
        if aff and not db.off and not idle and not warning and not preview and hostile("target") then
            hints,switch,soon=ns.plateHints(route,c,db)
        end
        if not hints then DyresToolkit.SetCastCNPlateHints(nil) end
    end
    channel:prepare(soon)
    if ns.procHints and (not aff or not fighting or preview or warning or db.off or not hostile("target")) then
        ns.procHints(f,db,false)
    end
    if warning and not db.off then
        title:SetText("|cffff6644地狱烈焰 · "..(c.hp and math.floor(c.hp).."%" or "血量未知").."|r")
        spells:SetText("|cffff5544"..warning.."|r")
        note:SetText("移动或按停止施法键中断引导")
        if db.fcLogging and fighting and not preview then ns.logPlan(db,c,m,nil,warning,"自焚安全警告") end
        display(nil)
        return
    end
    if db.off or idle or (not preview and not hostile("target")) then
        hud:clear()
        f:Hide()
        return
    end
    local rush,burstText
    if ns.rushHint then
        local message=ns.rushHint(db,m==3,c.target,fighting and not preview,c.ttd)
        if message then
            rush=true
            burstText=message:gsub("爆发 %d+秒","爆发")
            banner:SetText("|cffffbf45"..message.."|r")
            banner:Show()
            if aff and m==3 and c.ttd and c.ttd<6 then route=9 end
        end
    end
    if aff then
        local hint,tip,queue=ns.affHint(route,c,db)
        if not queue or #queue==0 then queue=ns.filterAff(queue,c,nil,false) end
        local resource,reason,pending
        local bolt,message
        if ns.procHints and fighting and not preview then
            bolt,message=ns.procHints(f,db,true,route==4 or route==5 or route==6 or route==7 or route==10,rush)
            if message then burstText=message banner:SetText(message) banner:Show() end
        end
        if (bolt or not db.noResources) and not preview and fighting and ns.resourcePlan then
            resource,reason,pending=ns.resourcePlan(c,m==3,rush,queue,channel,bolt,db.noResources,db)
            channel:nextSkill(pending)
        end
        if hints and (resource or pending or rush) then
            switch=nil
            for _,marks in pairs(hints) do
                if marks.label then
                    marks.label=nil
                    for k,v in pairs(marks) do if v=="pick" then marks[k]=nil end end
                end
            end
        elseif hints and not switch and not db.noPick and not db.noResources and fighting
            and m==2 and not db.noSoul and not channel:active() and ns.soulTarget then
            local unit=ns.soulTarget(c,queue)
            if unit and hints[unit] and next(read(DyresToolkit.CastCNSlots) or {}) then
                hints[unit].label="↓ 吸取灵魂"
                switch="吸取灵魂"
            end
        end
        if hints then DyresToolkit.SetCastCNPlateHints(hints) end
        if resource then
            hint,tip=resource,reason
        elseif switch and not channel:active() then
            hint="|cffffd45a切换目标  ›  "..switch.."|r"
            tip="手动选择姓名板带金色标记的怪物"
            queue=nil
        end
        if ns.motion and not preview and fighting and not db.noMotion and queue and not pending then
            local text,why,items=ns.motion(queue,bolt)
            if text then hint,tip,queue=text,why,items end
        end
        if queue then
            queue=ns.filterAff(queue,c,bolt,not db.noMotion)
            hint=ns.queueText(queue)
            if queue[1] then
                local first=queue[1].label
                hint="|cffffd45a"..first.."|r"..hint:sub(#first+1)
            end
        end
        local context=m==2 and (c.n.." 只 · 近身约 "..c.near) or modes[m]
        local hp=c.hp and ("  生命 "..math.floor(c.hp).."%") or ""
        local life=c.ttd and c.ttd<100 and ("  预计 "..math.ceil(c.ttd).."秒") or ""
        title:SetText(label.."    /    "..context..(db.mode and "（手动）" or "")..hp..life)
        spells:SetText(hint)
        note:SetText(tip)
        if db.fcLogging and fighting and not preview then ns.logPlan(db,c,m,queue,hint,tip,burstText,pending) end
        display(queue)
        return
    end
    title:SetText(label.."    /    "..modes[m]..(db.mode and "（手动）" or "").."    ·    输出优先级")
    local queue,tip=ns.rotation(key,m,c,db,form)
    local priority=ns.queueText(queue)
    spells:SetText(priority)
    note:SetText(tip)
    if db.fcLogging and fighting and not preview then ns.logPlan(db,c,m,queue,priority,tip,burstText) end
    display(queue)
end
local function position()
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",db.x or 0,db.y or -155)
end
f:Hide()
f:SetMovable(true)
f:EnableMouse(false)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",f.StartMoving)
f:SetScript("OnDragStop",function()
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local a,b=UIParent:GetCenter()
    db.x,db.y=x-a,y-b
    position()
    update()
end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_REGEN_DISABLED","PLAYER_TARGET_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_ENABLED","UPDATE_SHAPESHIFT_FORM","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","TRAIT_CONFIG_UPDATED","PLAYER_ENTERING_WORLD"}) do
    pcall(f.RegisterEvent,f,event)
end
do
    for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED",
        "UNIT_SPELLCAST_INTERRUPTED"}) do
        f:RegisterUnitEvent(event,"player")
    end
    for _,event in ipairs({"SPELLS_CHANGED","PLAYER_LEVEL_UP","LEARNED_SPELL_IN_TAB","PLAYER_EQUIPMENT_CHANGED"}) do
        pcall(f.RegisterEvent,f,event)
    end
end
f:RegisterEvent("PLAYER_DEAD")
for _,suffix in ipairs({"START","UPDATE","STOP"}) do
    f:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_"..suffix,"player")
end
f:SetScript("OnEvent",function(_,event,u,a,b,c)
    ns.rotationEvent(event,u,a,b)
    if db and db.fcLogging then ns.logEvent(db,event,b) end
    if event=="PLAYER_ENTERING_WORLD" then plates={} end
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_REGEN_ENABLED" then
        ns.resetCombat(event)
        if ns.resetMotion then ns.resetMotion() end
        if ns.resetRush and event~="PLAYER_TARGET_CHANGED" then ns.resetRush() end
    end
    if db and not db.off and not db.noTicks then channel:event(event,b) end
    if ns.resourceEvent then ns.resourceEvent(event,u,b) end
    if ns.affEvent then ns.affEvent(event,u,a,b,c) end
    if event:find("^UNIT_SPELLCAST_") then
        if event=="UNIT_SPELLCAST_SUCCEEDED" or event:find("CHANNEL") then update() end
        return
    end
    if event=="NAME_PLATE_UNIT_ADDED" then plates[u]=true return end
    if event=="NAME_PLATE_UNIT_REMOVED" then plates[u]=nil ns.dropPlate(u) return end
    if event=="PLAYER_LOGIN" then
        ForeverCastCNDB=ForeverCastCNDB or {}
        db=ForeverCastCNDB
        if ns.installSettings and not pcall(ns.installSettings,db) then
            print("施法指引：快捷入口加载失败，可用 /fc 打开设置")
        end
        position()
        C_Timer.NewTicker(.35,update)
    end
    if not db then return end
    if event~="PLAYER_TARGET_CHANGED" and not InCombatLockdown() then
        spec=read(detect)
        if ns.refreshSettings and (event=="SPELLS_CHANGED" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_REGEN_ENABLED") then ns.refreshSettings() end
    end
    update()
end)
SLASH_FOREVERCASTCN1="/fc"
SlashCmdList.FOREVERCASTCN=function(s)
    s=s:lower():match("^%s*(.-)%s*$")
    if s=="log" or s=="log on" or s=="log off" or s=="log clear" then
        ns.logCommand(db,s)
        if ns.refreshSettings then ns.refreshSettings() end
        return
    end
    if s=="" or s=="settings" or s=="设置" then ns.settings(db,update) return end
    local high,low=s:match("^burn (%d+) (%d+)$")
    local pot=s:match("^pot (%d+)$") or s:match("^pot .*item:(%d+)")
    local skill=s:match("^burst (%d+)$") or s:match("^burst .*spell:(%d+)")
    local retry=s:match("^retry ([123])$")
    if ns.procHints and (s=="proc off" or s=="proc on") then db.noProc=s=="proc off"
    elseif ns.trinketCommand and (s=="buffs" or s=="trinket" or s:match("^trinket ")) then
        ns.trinketCommand(s,db)
    elseif ns.resourcePlan and (s=="resource on" or s=="resource off") then
        db.noResources=s=="resource off"
        ns.resourceEvent("PLAYER_REGEN_ENABLED")
    elseif ns.startRush and s=="rush" then ns.startRush(db.rushSeconds or 15)
    elseif ns.startRush and s=="rush stop" then ns.startRush(0)
    elseif ns.startRush and s=="rush off" then db.noRush=true ns.resetRush()
    elseif ns.startRush and s=="rush auto" then db.noRush=nil ns.resetRush()
    elseif ns.startRush and skill then db.burstSpell=tonumber(skill) print("爆发技能 ID "..skill)
    elseif s=="burst off" then db.burstSpell=nil
    elseif ns.startRush and pot then db.potion=tonumber(pot) print("爆发药水 ID "..pot)
    elseif s=="pot off" then db.potion=nil
    elseif ns.retryDot and retry then ns.retryDot(tonumber(retry))
    elseif ns.dotStrip and (s=="strip off" or s=="strip on") then
        db.noStrip=s=="strip off"
        if InCombatLockdown() then print("目标条设置脱战后生效") end
    elseif s=="mini" or s=="standard" or s=="detail" or s=="text" then db.view=s
    elseif s=="ticks on" or s=="ticks off" then db.noTicks=s=="ticks off"
    elseif s=="pick on" or s=="pick off" then db.noPick=s=="pick off"
    elseif s=="expiry on" or s=="expiry off" then db.noExpiry=s=="expiry off"
    elseif s=="glow off" then db.noGlow=true
    elseif s=="glow on" then db.noGlow=nil
    elseif s=="keys off" then db.noKeys=true
    elseif s=="keys on" then db.noKeys=nil
    elseif s=="always" then db.always=true
    elseif s=="combat" then db.always=nil
    elseif high and ns.affHint then
        high,low=tonumber(high),tonumber(low)
        if high>100 or low<1 or low>=high then print("需满足 1 ≤ 停止值 < 起始值 ≤ 100") return end
        db.burnAt,db.stopAt=high,low
        print("自焚建议起始 "..high.."% · 停止警告 "..low.."%")
    elseif s=="burn off" then db.noBurn=true
    elseif s=="burn on" then db.noBurn=nil
    elseif s=="stack" or s=="heal" or s=="clear" then
        ns.confirm(s)
        print(s=="stack" and "已确认近身聚怪 15 秒" or s=="heal" and "已确认治疗覆盖 30 秒" or "已清除手动确认")
    elseif trees[tonumber(s)] then db.tree=tonumber(s)
    elseif s=="auto" then db.tree=nil db.mode=nil
    elseif s=="dots all" then db.allDots=true
    elseif s=="dots auto" then db.allDots=nil
    elseif s=="dots fire" then db.fire=true db.allDots=nil
    elseif s=="dots shadow" then db.fire=nil db.allDots=nil
    elseif s=="macros" and ns.affMacros then ns.affMacros() return
    elseif s=="rain" and ns.affHint then db.mode=4
    elseif s=="solo" then db.mode=1
    elseif s=="aoe" then db.mode=2
    elseif s=="boss" then db.mode=3
    elseif s=="smart" then db.mode=nil
    elseif s=="off" then db.off=true preview=false
    elseif s=="on" then db.off=false
    elseif s=="move" then preview=not preview db.off=false
    elseif s=="reset" then db.x,db.y=nil,nil position()
    else
        print("/fc 中文设置中心 | /fc help 命令列表")
        print("/fc log on/off 战斗记录 | log 查看最近10条 | log clear 清空")
        print("/fc ticks on/off 引导分段 | pick on/off 推荐目标 | expiry on/off 到期边框")
        print("/fc mini 极简 | standard 标准 | detail 详细 | text 文字 | glow on/off 高亮 | keys on/off 按键 | always 选敌显示 | combat 仅战斗")
        if ns.affHint then
            print("/fc proc on/off 触发提示 | buffs 增益列表 | trinket 查看 | trinket 13/14 #序号或增益ID | trinket off 清除通用")
            print("/fc resource on/off 痛苦术资源建议")
            print("/fc strip on/off 目标条 | retry 1/2/3 重挂灾祸/腐蚀/虹吸")
            print("/fc burst 技能ID或链接 指定优先爆发技能 | burst off 清除")
            print("/fc rush 手动爆发 | rush stop 停止 | rush auto/off 首领自动提示 | pot 物品ID或链接 | pot off")
            print("/fc rain 火雨 | aoe 双目标 | macros 创建宏 | burn 75 50 起始和停止血线 | burn on/off")
            print("/fc stack 确认近身聚怪15秒 | heal 确认治疗30秒 | clear 清除确认") end
        print("/fc dots auto 天赋筛选 | dots all 全部已勾选技能 | dots fire 恶魔火系 | dots shadow 恶魔暗系")
        print("/fc 1/2/3 "..table.concat(trees,"/").." | solo 单体 | aoe 群怪 | boss 首领 | smart 自动场景 | auto 全自动 | move 预览拖动或锁定 | reset 复位 | on/off 开关")
        return
    end
    if db.noTicks or db.off then channel:stop() end
    f:EnableMouse(preview or false)
    if ns.refreshSettings then ns.refreshSettings() end
    update()
end
