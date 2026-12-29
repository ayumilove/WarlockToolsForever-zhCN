local _, ns = ...
local read=ns.read
local bars={
    {"ActionButton","ACTIONBUTTON"},
    {"MultiBarBottomLeftButton","MULTIACTIONBAR1BUTTON"},
    {"MultiBarBottomRightButton","MULTIACTIONBAR2BUTTON"},
    {"MultiBarRightButton","MULTIACTIONBAR3BUTTON"},
    {"MultiBarLeftButton","MULTIACTIONBAR4BUTTON"},
    {"MultiBar5Button","MULTIACTIONBAR5BUTTON"},
    {"MultiBar6Button","MULTIACTIONBAR6BUTTON"},
    {"MultiBar7Button","MULTIACTIONBAR7BUTTON"},
}
local function public(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end
local function action(button)
    local slot=public(button.action) or read(button.GetAttribute,button,"action")
    if type(slot)~="number" then return end
    local query=GetActionInfo or (C_ActionBar and C_ActionBar.GetActionInfo)
    if not query then return end
    local ok,kind,id=pcall(query,slot)
    if ok and public(kind)=="spell" then return public(id) end
end
local function keyText(key)
    return (key:gsub("SHIFT%-","S-"):gsub("CTRL%-","C-"):gsub("ALT%-","A-")
        :gsub("NUMPAD","N"):gsub("BUTTON","M"):gsub("MOUSEWHEELUP","MW+"):gsub("MOUSEWHEELDOWN","MW-"))
end
local cache,dirty={},true
local events=CreateFrame("Frame")
for _,event in ipairs({"UPDATE_BINDINGS","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED",
    "UPDATE_BONUS_ACTIONBAR","UPDATE_SHAPESHIFT_FORM","PLAYER_ENTERING_WORLD","SPELLS_CHANGED",
    "UPDATE_OVERRIDE_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR","PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED"}) do
    pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function() dirty=true end)

local function scan()
    cache,dirty={},false
    for _,bar in ipairs(bars) do
        for index=1,12 do
            local name=bar[1]..index
            local button=_G[name]
            if button and not read(button.IsForbidden,button) then
                local id=read(action,button)
                local label=id and read(C_Spell.GetSpellName,id)
                if label then
                    local key=read(GetBindingKey,bar[2]..index)
                        or read(GetBindingKey,"CLICK "..name..":LeftButton")
                    local entry={button=button,key=key and keyText(key),id=id}
                    cache[label]=cache[label] or {}
                    table.insert(cache[label],entry)
                end
            end
        end
    end
end

local function find(label)
    local fallback
    for _,entry in ipairs(cache[label] or {}) do
        local b=entry.button
        if read(b.IsVisible,b) and read(action,b)==entry.id then
            if entry.key then return entry end
            fallback=fallback or entry
        end
    end
    return fallback
end

-- An independent, mouse-transparent outline. No hooks or writes on action buttons.
local outline=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
outline:Hide()
outline:EnableMouse(false)
outline:SetFrameStrata("HIGH")
outline:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=3})
outline:SetBackdropBorderColor(1,.79,.18,1)
local function mark(entry)
    if not entry then outline:Hide() return end
    local b=entry.button
    local x,y=read(b.GetLeft,b),read(b.GetBottom,b)
    local w,h=read(b.GetWidth,b),read(b.GetHeight,b)
    local scale=read(b.GetEffectiveScale,b)
    if not (x and y and w and h and scale) then outline:Hide() return end
    local ratio=scale/UIParent:GetEffectiveScale()
    outline:ClearAllPoints()
    outline:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x*ratio-3,y*ratio-3)
    outline:SetSize(w*ratio+6,h*ratio+6)
    outline:Show()
end

local function tile(parent,size,primary)
    local box=CreateFrame("Frame",nil,parent)
    box:SetSize(size,size)
    box:EnableMouse(false)
    local edge=box:CreateTexture(nil,"BACKGROUND")
    edge:SetAllPoints()
    if primary then edge:SetColorTexture(1,.79,.18,1) else edge:SetColorTexture(.36,.43,.51,.95) end
    local icon=box:CreateTexture(nil,"ARTWORK")
    local inset=primary and 2 or 1
    icon:SetPoint("TOPLEFT",inset,-inset)
    icon:SetPoint("BOTTOMRIGHT",-inset,inset)
    icon:SetTexCoord(.07,.93,.07,.93)
    icon:SetAlpha(primary and 1 or .78)
    local stripe=box:CreateTexture(nil,"OVERLAY",nil,0)
    stripe:SetColorTexture(0,0,0,.8)
    stripe:SetHeight(15)
    stripe:SetPoint("BOTTOMLEFT",inset,inset)
    stripe:SetPoint("BOTTOMRIGHT",-inset,inset)
    local key=box:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    key:SetPoint("CENTER",stripe,"CENTER")
    key:SetWidth(size-inset*2)
    key:SetWordWrap(false)
    local count=box:CreateFontString(nil,"OVERLAY","NumberFontNormal")
    count:SetPoint("TOPRIGHT",-2,-2)
    box.icon,box.key,box.stripe,box.count=icon,key,stripe,count
    return box
end

function ns.newHUD(parent)
    local root=CreateFrame("Frame",nil,parent)
    root:SetAllPoints()
    root:EnableMouse(false)
    local boxes={tile(root,52,true),tile(root,32),tile(root,32)}
    local caption=root:CreateFontString(nil,"OVERLAY","GameFontNormal")
    caption:SetPoint("BOTTOM",0,3)
    local hud={}
    function hud:clear()
        root:Hide()
        outline:Hide()
    end
    function hud:draw(db,queue,preview)
        if db.view=="text" or not queue or not queue[1] or not C_Spell then self:clear() return false end
        if dirty then scan() end
        local mini=db.view=="mini"
        local total=math.min(#queue,mini and 1 or 3)
        local main,side,gap=db.mainSize or 52,db.sideSize or 32,db.gap or 7
        local width=main+(total-1)*(side+gap)
        local wide=db.view=="detail"
        local primary
        for i,box in ipairs(boxes) do
            if i<=total then
                local item=queue[i]
                local name=item.name or item.label
                local entry=find(name)
                local texture=item.texture or read(C_Spell.GetSpellTexture,entry and entry.id or item.id or name)
                if not texture and i==1 then self:clear() return false end
                if not texture then total=i-1 box:Hide()
                else
                    if i==1 then primary=entry end
                    box:ClearAllPoints()
                    local size=i==1 and main or side
                    box:SetSize(size,size)
                    box.key:SetWidth(size-(i==1 and 4 or 2))
                    local left=i==1 and 0 or main+gap+(i-2)*(side+gap)
                    box:SetPoint("LEFT",root,"CENTER",left-width/2,mini and 0 or (wide and 0 or 9))
                    box.icon:SetTexture(texture)
                    local key=not db.noKeys and entry and entry.key
                    box.stripe:SetShown(not not key)
                    box.key:SetText(key or "")
                    box.count:SetText(item.count or "")
                    box:Show()
                end
            else box:Hide() end
        end
        local channel=read(UnitChannelInfo,"player")
        caption:SetText(channel and "引导中" or queue[1].label)
        caption:SetShown(not mini and not wide)
        parent:SetSize(wide and 440 or math.max(width+16,mini and 60 or 130),wide and main+54 or (mini and main+8 or main+28))
        if db.noGlow or preview or channel then outline:Hide() else mark(primary) end
        root:Show()
        return true
    end
    return hud
end
