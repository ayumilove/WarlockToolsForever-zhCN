local _,ns=...
local read=ns.read
local movingUntil=0
function ns.resetMotion() movingUntil=0 end
function ns.motion(queue,bolt)
    local speed=read(GetUnitSpeed,"player")
    if not speed then return end
    local now=GetTime()
    if speed>0 then movingUntil=now+.25 elseif now>=movingUntil then return end
    local items,labels={},{}
    for _,entry in ipairs(queue) do
        local id=entry.id
        local instant=entry.texture or entry==bolt or id==1454 or id==980 or id==18265
        if id==172 then
            local info=read(C_Spell and C_Spell.GetSpellInfo,entry.name or id)
            instant=info and read(function() return info.castTime end)==0
        end
        if instant then
            if id==1454 and #items==0 and entry==queue[1] then
                local mp,max=read(UnitPower,"player",0),read(UnitPowerMax,"player",0)
                if mp and max and mp>=max*.2 then instant=false end
            end
            if instant then items[#items+1]=entry end
        end
    end
    if queue[1] and queue[1].id==1454 and items[1]~=queue[1] then items[#items+1]=queue[1] end
    if not items[1] then return "移动中 · 站定后继续","暂无合适的瞬发技能",nil end
    for i=1,math.min(3,#items) do labels[i]=items[i].label end
    return table.concat(labels," › "),"移动中 · 优先瞬发",items
end

local _,class=UnitClass("player")
local panel,refresh,mini
local function run(s) SlashCmdList.FOREVERCASTCN(s) end
local function text(p,s,x,y,font)
    local t=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetText(s)
    return t
end
local function fill(p,r,g,b,a)
    local t=p:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function button(p,x,y,w,h,title,fn)
    local b=CreateFrame("Button",nil,p)
    b:SetSize(w,h)
    b:SetPoint("TOPLEFT",x,-y)
    b.bg=fill(b,.13,.19,.26)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    b:SetNormalFontObject(GameFontHighlight)
    b:SetText(title)
    b:SetScript("OnClick",fn)
    return b
end
local function map(db)
    if not Minimap then return end
    if not mini and db.minimap then
        mini=CreateFrame("Button",nil,Minimap)
        mini:SetSize(30,30)
        mini:SetFrameStrata("MEDIUM")
        mini:SetFrameLevel(Minimap:GetFrameLevel()+8)
        mini:SetNormalTexture(136243)
        mini:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
        mini:SetScript("OnClick",function() run("settings") end)
        mini:SetScript("OnEnter",function(b)
            GameTooltip:SetOwner(b,"ANCHOR_LEFT")
            GameTooltip:SetText("无限 · 施法指引")
            GameTooltip:AddLine("点击打开设置 · 拖动调整位置")
            GameTooltip:Show()
        end)
        mini:SetScript("OnLeave",function() GameTooltip:Hide() end)
        mini:RegisterForDrag("LeftButton")
        mini:SetScript("OnDragStart",function(b)
            b:SetScript("OnUpdate",function()
                local x,y=GetCursorPosition()
                local cx,cy=Minimap:GetCenter()
                local scale=Minimap:GetEffectiveScale()
                db.mapAngle=math.atan2(y/scale-cy,x/scale-cx)
                map(db)
            end)
        end)
        mini:SetScript("OnDragStop",function(b) b:SetScript("OnUpdate",nil) end)
    end
    if mini then
        local a=db.mapAngle or -2.2
        mini:ClearAllPoints()
        mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*Minimap:GetWidth()/2,math.sin(a)*Minimap:GetHeight()/2)
        mini:SetShown(db.minimap==true)
    end
end
function ns.installSettings(db)
    map(db)
    if not Settings or not Settings.RegisterCanvasLayoutCategory or not Settings.RegisterAddOnCategory then return end
    local page=CreateFrame("Frame")
    page.name="无限 · 施法指引"
    text(page,page.name,24,28,"GameFontNormalLarge")
    text(page,"按角色保存 · 聊天栏输入 /fc 也能打开",24,66)
    button(page,24,102,180,34,"打开设置中心",function()
        if SettingsPanel and HideUIPanel then HideUIPanel(SettingsPanel) end
        if not panel or not panel:IsShown() then run("settings") end
    end)
    local category=Settings.RegisterCanvasLayoutCategory(page,page.name)
    Settings.RegisterAddOnCategory(category)
end

local function pagesFor(db)
    local pages,section={}
    local function page(name,description)
        section={name=name,desc=description}
        pages[#pages+1]=section
    end
    local function add(title,key,default,values,opts)
        local row=opts or {}
        row.title,row.key,row.default,row.values=title,key,default,values
        section[#section+1]=row
        return row
    end
    local help={
        noSoul="仅影响主动补碎片建议，不删除或移动背包物品。",
        noJudge="防护专精仍然跳过审判，避免误嘲讽。",
        noStrip="默认隐藏。启用后增加可点击目标条，战斗中变更将在脱战后生效。",
        noProc="保留 Dyres 的独立触发音效和弧形提示。",
        fcLogging="保留最近 400 条本地记录，关闭后不再追加。",
        allDots="只切换天赋筛选，不修改 Dyres 已勾选的效果。",
        opener="首领生命至少 95% 时提示一次，需要开启自动爆发。",
        noResources="关闭后停止痛苦术资源建议和其他术士的低蓝分流建议。",
        fire="为恶魔术士加入献祭和烧尽，开启天赋筛选时同步调整姓名板。",
    }
    local function toggle(title,key,default,spell,command)
        return add(title,key,default,nil,{spell=spell,command=command,help=help[key]})
    end
    local function action(title,label,cmd,confirm)
        return add(title,nil,nil,nil,{label=label,action=cmd,confirm=confirm})
    end
    local function range(title,key,default,a,b,step,unit,spell)
        local v={}
        for i=a,b,step do v[#v+1]=i end
        return add(title,key,default,v,{unit=unit or "%",spell=spell})
    end
    local function input(title,key,cmd,slot)
        add(title,key,nil,nil,{input=cmd,slot=slot})
    end
    local war=class=="WARLOCK"
    page("常规设置","显示与快捷操作  ·  所有改动按当前角色保存")
    toggle("启用施法指引","off",false,nil,{"off","on"}).invert=true
    toggle("仅在战斗中显示","always",false).invert=true
    toggle("动作条高亮","noGlow",false).invert=true
    toggle("显示快捷键","noKeys",false).invert=true
    toggle("引导分段","noTicks",false,nil,{"ticks off","ticks on"}).invert=true
    toggle("小地图入口","minimap",false)
    action("查看全部聊天命令","输出到聊天栏","help")
    page("界面布局","左右箭头调节  ·  解锁后拖动战斗提示，完成后再次锁定")
    add("显示模式","view","standard",{"mini","standard","detail","text"},{names={"极简","标准","详细","文字"}})
    range("主图标大小","mainSize",52,44,72,4," px")
    range("副图标大小","sideSize",32,24,40,2," px")
    range("图标间距","gap",7,3,15,1," px")
    add("背景不透明度","opacity",83,{0,10,20,30,40,50,60,70,80,83,90,100},{unit="%"})
    action("预览与位置调整","解锁 / 锁定","move")
    action("恢复初始位置","居中复位","reset")
    page("战斗策略","手动选择优先于自动识别  ·  已学技能由法术书决定")
    local trees=ns.trees[class]
    add("专精选择","tree",0,{0,1,2,3},{names={"自动识别",trees[1],trees[2],trees[3]}})
    add("战斗场景","mode",0,war and {0,1,2,3,4} or {0,1,2,3},{names={"自动识别","单体","双目标","首领","痛苦 · 火雨"}})
    action("重置专精和场景","恢复自动","auto")
    if war then
        action("确认近身聚怪  ·  15 秒","确认聚怪","stack")
        action("确认治疗覆盖  ·  30 秒","确认治疗","heal")
        action("取消临时确认","清除","clear")
        action("创建固定技能宏","创建宏","macros",true)
    end
    page("职业设置","仅显示当前职业  ·  灰色项目需要先学习对应技能")
    if war then
        toggle("痛苦 · 移动瞬发","noMotion",false).invert=true
        toggle("恶魔 · 火系路线","fire",false)
        toggle("自焚建议","noBurn",false,"地狱烈焰").invert=true
        range("自焚起始生命","burnAt",75,55,100,5,"%","地狱烈焰")
        range("自焚停止警告","stopAt",50,20,75,5,"%","地狱烈焰")
        range("恶魔 / 毁灭 · 火雨目标数","rainAt",3,2,6,1," 只","火焰之雨")
    elseif class=="DRUID" then
        toggle("平衡 · 日月之蚀计数","noEclipse",false,"星火术").invert=true
        toggle("猎豹 · 流血维护","noBleed",false,"割裂").invert=true
        range("猎豹 · 回能触发值","energyAt",25,10,50,5," 能量","变形之力")
        range("熊 · 挥击泄怒线","rageAt",50,30,90,5," 怒气","挥击")
        range("平衡 · 飓风目标数","hurricaneAt",3,2,6,1," 只","飓风")
    elseif class=="PALADIN" then
        range("奉献最低法力","conserveAt",30,10,90,5,"%","奉献")
        toggle("单体允许奉献","noSoloGround",false,"奉献").invert=true
        toggle("斩杀时提示愤怒之锤","noHammer",false,"愤怒之锤").invert=true
        toggle("非防护专精提示审判","noJudge",false,"审判").invert=true
        section.desc="防护专精始终跳过嘲讽审判  ·  圣印与换坦由玩家决定"
    elseif class=="PRIEST" then
        range("灭 · 生命安全线","deathHP",40,30,90,5,"%","暗言术：灭")
        toggle("移动时使用灭","noMoveDeath",false,"暗言术：灭").invert=true
        range("神圣新星最低法力","novaMana",50,20,90,5,"%","神圣新星")
        range("痛 · 目标最低存活时间","painLife",6,3,15,1," 秒","暗言术：痛")
        toggle("治疗专精空档输出","noHealDPS",false).invert=true
    end
    page("持续伤害","仅控制指引策略  ·  图标外观与实际增益由 Dyres 管理")
    toggle("显示 Dyres 已勾选的全部效果","allDots",false)
    if war then
        toggle("痛苦 · 切换目标提示","noPick",false).invert=true
        toggle("痛苦 · 到期边框","noExpiry",false).invert=true
        toggle("可点击目标条 · 脱战生效","noStrip",true,nil,{"strip off","strip on"}).invert=true
        for i,name in ipairs({"痛苦灾祸","腐蚀术","生命虹吸"}) do
            action(name.." · 取消估计计时","重新判断","retry "..i).spell=name
        end
    end
    if war then
        page("资源管理","分流需要足够生命值  ·  碎片库存上限沿用 Dyres 设置")
        toggle("智能资源管理","noResources",false,nil,{"resource off","resource on"}).invert=true
        range("填充分流蓝量","tapMana",40,25,50,5,"%","生命分流")
        range("分流最低生命","tapHP",75,70,90,5,"%","生命分流")
        range("吸取生命血线","drainHP",65,50,70,5,"%","吸取生命")
        toggle("吸取灵魂补充碎片","noSoul",false,"吸取灵魂").invert=true
        page("爆发管理","手动开启优先  ·  停止后本场不再自动触发")
        toggle("自动爆发","noRush",false,nil,{"rush off","rush auto"}).invert=true
        toggle("开场爆发","opener",false)
        range("收尾血线","executeAt",20,10,35,5)
        range("爆发时长","rushSeconds",15,10,30,5," 秒")
        input("优先爆发技能","burstSpell","burst")
        action("手动开启爆发","立即开启","rush")
        action("停止本场爆发","停止","rush stop")
        page("饰品与药水","输入 ID 或粘贴链接  ·  饰品填增益 ID，也支持列表中的 #序号")
        toggle("触发联动","noProc",false).invert=true
        input("爆发药水 · 物品","potion","pot")
        input("上饰品 · 增益",nil,"trinket 13",13)
        input("下饰品 · 增益",nil,"trinket 14",14)
        input("通用增益","procAura","trinket")
        action("脱战后列出增益","查看序号","buffs")
        action("查看当前绑定","输出到聊天栏","trinket")
    end
    page("实战诊断","仅保留最近 400 条  ·  清空前需再次确认")
    toggle("记录战斗决策","fcLogging",false,nil,{"log on","log off"})
    action("查看最近 10 条","输出到聊天栏","log")
    action("删除本角色的诊断记录","清空记录","log clear",true)
    page("配套插件","打开独立插件的设置  ·  此处不修改 Dyres 配置")
    for _,pair in ipairs({{"Dyres 工具集","DYRESTOOLKIT"},{"增益与触发音效","DYRESBUFFREMINDERS"},{"减益追踪","DYRESDEBUFFTRACKER"},{"术士工具与碎片","WARLOCKTOOLSFOREVER"}}) do
        action(pair[1],"打开设置","").external=pair[2]
    end
    return pages
end

function ns.settings(db,update)
    if panel then
        if panel:IsShown() then panel:Hide() else refresh() panel:Show() end
        return
    end
    local pages=pagesFor(db)
    local current,confirm=1,nil
    local nav,rows={},{}
    panel=CreateFrame("Frame","ForeverCastCNSettings",UIParent,"BackdropTemplate")
    panel:SetSize(712,536)
    local sw,sh=read(GetScreenWidth),read(GetScreenHeight)
    if sw and sh then panel:SetScale(math.min(1,(sw-16)/712,(sh-16)/536)) end
    panel:SetFrameStrata("DIALOG")
    panel:SetPoint("CENTER")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",panel.StartMoving)
    panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    panel:SetBackdropColor(.038,.057,.09,.99)
    panel:SetBackdropBorderColor(.43,.38,.26,1)
    if UISpecialFrames then table.insert(UISpecialFrames,"ForeverCastCNSettings") end
    local rail=CreateFrame("Frame",nil,panel)
    rail:SetPoint("TOPLEFT",1,-1)
    rail:SetSize(166,534)
    fill(rail,.065,.092,.134)
    text(rail,"无限",20,21,"GameFontNormalLarge")
    text(rail,"施法指引",20,50)
    text(rail,"|cff809bb6v0.21.0|r",20,502)
    local heading=text(panel,"",192,23,"GameFontNormalLarge")
    local desc=text(panel,"",192,55,"GameFontHighlightSmall")
    desc:SetTextColor(.63,.74,.85)
    local status=text(panel,"",192,491,"GameFontHighlightSmall")
    local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-6,-6)
    close:SetScript("OnClick",function() panel:Hide() end)
    local function value(r)
        if r.slot then
            local item=read(GetInventoryItemID,"player",r.slot)
            return item and db.trinkets and db.trinkets[item]
        end
        if r.key and db[r.key]~=nil then return db[r.key] end
        return r.default
    end
    local function apply(r,v)
        if r.command then run(r.command[v and 1 or 2])
        elseif r.input then run(r.input.." "..(v or "off"))
        elseif r.key then
            if v==0 and (r.key=="tree" or r.key=="mode") then v=nil end
            db[r.key]=v
        end
    end
    local function changed()
        confirm=nil
        map(db)
        update()
        refresh()
    end
    for i,p in ipairs(pages) do
        nav[i]=button(rail,9,84+(i-1)*39,148,34,p.name,function()
            current,confirm=i,nil
            refresh()
        end)
    end
    local reset=button(panel,554,481,134,31,"恢复本页默认",function()
        if confirm~="reset" then confirm="reset" refresh() return end
        for _,r in ipairs(pages[current]) do
            if r.key or (r.slot and read(GetInventoryItemID,"player",r.slot)) then apply(r,r.default) end
        end
        if current==2 then run("reset") end
        changed()
    end)
    panel:SetScript("OnHide",function()
        confirm=nil
        if ns.previewing and ns.previewing() then run("move") end
    end)
    -- Real icon dimensions, independent of the live combat frame and targeting.
    local sample=CreateFrame("Frame",nil,panel)
    sample:SetSize(264,101)
    sample:SetPoint("TOPLEFT",panel,"TOPLEFT",189,-360)
    sample:SetFrameLevel(panel:GetFrameLevel()+5)
    local backing=fill(sample,.025,.04,.07)
    local examples=({WARLOCK={980,172,686},DRUID={8921,5176,2912},
        PALADIN={20271,26573,20473},PRIEST={589,8092,585}})[class]
    local cards={}
    for i,id in ipairs(examples) do
        local card=CreateFrame("Frame",nil,sample)
        cards[i]=card
        if i==1 then fill(card,1,.79,.18) else fill(card,.36,.43,.51) end
        local icon=card:CreateTexture(nil,"ARTWORK")
        icon:SetPoint("TOPLEFT",2,-2)
        icon:SetPoint("BOTTOMRIGHT",-2,2)
        icon:SetTexture(read(C_Spell and C_Spell.GetSpellTexture,id) or 134400)
        icon:SetTexCoord(.07,.93,.07,.93)
        icon:SetAlpha(i==1 and 1 or .78)
    end
    local sampleText=text(sample,"",10,44)
    local function renderSample()
        sample:SetShown(current==2)
        if current~=2 then return end
        local main,side,gap=db.mainSize or 52,db.sideSize or 32,db.gap or 7
        local total=db.view=="mini" and 1 or 3
        local x=-(main+(total-1)*(side+gap))/2
        backing:SetColorTexture(.025,.04,.07,db.view=="mini" and 0 or (db.opacity or 83)/100)
        for i,card in ipairs(cards) do
            local size=i==1 and main or side
            card:SetSize(size,size)
            card:ClearAllPoints()
            card:SetPoint("LEFT",sample,"CENTER",x,0)
            card:SetShown(i<=total and db.view~="text")
            x=x+size+gap
        end
        sampleText:SetText(db.view=="text" and "当前技能   ›   后续技能   ›   填充" or "")
    end
    local function click(row,delta)
        local r=row.data
        if row.locked then return end
        if r.external then panel:Hide() SlashCmdList[r.external]("") return end
        if r.action then
            if r.action=="move" and ns.previewing and not ns.previewing() then
                panel:ClearAllPoints()
                panel:SetPoint("TOPLEFT",UIParent,"TOPLEFT",12,-12)
            end
            if r.confirm and confirm~=r then confirm=r refresh() return end
            run(r.action)
        elseif r.input then
            local s=row.edit:GetText():match("^%s*(.-)%s*$")
            if delta<0 then apply(r,nil)
            elseif s:match("^%d+$") or s:match(r.input=="pot" and "item:%d+" or "spell:%d+") or (r.slot and s:match("^#%d+$")) then
                local id=tonumber(s:match("%d+"))
                if not id or id<1 or id>2147483647 then status:SetText("请检查 ID 范围") return end
                apply(r,s)
            else status:SetText("|cffffa477请输入有效 ID 或对应链接|r") return end
            row.edit:ClearFocus()
        elseif r.values then
            local index=1
            for n,v in ipairs(r.values) do if value(r)==v then index=n end end
            local v=r.values[(index-1+delta)%#r.values+1]
            if (r.key=="burnAt" and v<=(db.stopAt or 50)) or (r.key=="stopAt" and v>=(db.burnAt or 75)) then
                status:SetText("|cffffa477起始值必须高于停止值|r") return
            end
            apply(r,v)
        else apply(r,not value(r)) end
        changed()
    end
    for i=1,7 do
        local box=CreateFrame("Frame",nil,panel)
        box:SetSize(500,49)
        box:SetPoint("TOPLEFT",189,-85-(i-1)*55)
        fill(box,.076,.111,.161)
        local row={box=box,label=text(box,"",14,17)}
        rows[i]=row
        row.main=button(box,314,9,171,31,"",function() click(row,1) end)
        row.prev=button(box,285,9,31,31,"−",function() click(row,-1) end)
        row.next=button(box,454,9,31,31,"+",function() click(row,1) end)
        row.val=text(box,"",329,17)
        row.val:ClearAllPoints()
        row.val:SetPoint("CENTER",box,"LEFT",385,0)
        local edit=CreateFrame("EditBox",nil,box,"InputBoxTemplate")
        row.edit=edit
        edit:SetSize(121,27)
        edit:SetPoint("LEFT",box,"LEFT",239,0)
        edit:SetAutoFocus(false)
        edit:SetMaxLetters(255)
        edit:SetScript("OnEnterPressed",function() click(row,1) end)
        edit:SetScript("OnEscapePressed",function(e) e:ClearFocus() refresh() end)
        row.save=button(box,367,9,56,31,"保存",function() click(row,1) end)
        row.clear=button(box,429,9,56,31,"清除",function() click(row,-1) end)
        box:EnableMouse(true)
        box:SetScript("OnEnter",function()
            if not GameTooltip or not row.data then return end
            local r=row.data
            GameTooltip:SetOwner(box,"ANCHOR_RIGHT")
            GameTooltip:SetText(r.title)
            GameTooltip:AddLine(row.locked and "尚未学习对应技能、未装备物品或插件未加载" or
                r.help or (r.input and "保存后立即生效，清除可解除绑定" or r.values and "使用减号和加号循环切换" or pages[current].desc),.76,.85,1,true)
            GameTooltip:Show()
        end)
        box:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    end
    refresh=function()
        local page=pages[current]
        renderSample()
        heading:SetText(page.name)
        desc:SetText(page.desc)
        status:SetText(confirm and "|cffffc467请再次点击确认|r" or "|cff66deba●|r  按角色保存   ·   拖动标题移动窗口")
        reset:SetText(confirm=="reset" and "确认恢复" or "恢复本页默认")
        reset:SetShown(not page[1].external)
        for i,b in ipairs(nav) do
            local active=i==current
            b.bg:SetColorTexture(active and .22 or .065,active and .21 or .092,active and .16 or .134,1)
            b:SetText(active and "|cffffd179"..pages[i].name.."|r" or "|cffb9cadd"..pages[i].name.."|r")
        end
        for i,row in ipairs(rows) do
            local r=page[i]
            row.data=r
            row.box:SetShown(r~=nil)
            row.edit:ClearFocus()
            if r then
                local v=value(r)
                row.locked=(r.external and not SlashCmdList[r.external]) or (r.spell and not ns.rank(r.spell))
                    or (r.slot and not read(GetInventoryItemID,"player",r.slot))
                row.box:SetAlpha(row.locked and .42 or 1)
                row.label:SetText(r.title)
                row.label:SetShown(current~=2 or i<6)
                row.main:SetShown(not r.values and not r.input)
                row.prev:SetShown(r.values~=nil)
                row.next:SetShown(r.values~=nil)
                row.val:SetShown(r.values~=nil)
                row.edit:SetShown(r.input~=nil)
                row.edit:EnableMouse(not row.locked)
                row.save:SetShown(r.input~=nil)
                row.clear:SetShown(r.input~=nil)
                if r.input then row.edit:SetText(v and tostring(v) or "")
                elseif r.values then
                    local title=tostring(v)..(r.unit or "")
                    for n,item in ipairs(r.values) do if item==v and r.names then title=r.names[n] end end
                    row.val:SetText(title)
                elseif r.action then
                    local title=r.label
                    if r.action=="move" then title=ns.previewing and ns.previewing() and "锁定指引" or "解锁并拖动" end
                    row.main:SetText(confirm==r and "再次点击确认" or title)
                    row.main.bg:SetColorTexture(.15,.23,.33,1)
                else
                    local on=(not not v)~=(not not r.invert)
                    row.main:SetText(on and "|cff83f4ce已开启|r" or "|cffb4c5d5已关闭|r")
                    row.main.bg:SetColorTexture(.09,on and .27 or .14,on and .24 or .19,1)
                end
            end
        end
    end
    ns.refreshSettings=function() if panel:IsShown() then refresh() end end
    refresh()
    panel:Show()
end
