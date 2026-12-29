local addonName, DDT = ...

-- The engines for your class (stage E): Dyre's Toolkit's DoT tracker,
-- nameplate dots, damage to come, and crowd-control bar, each given its part
-- of the saved settings and the frame names below.
--
-- A class Tools AddOn wins for its own class (lead decision 7a, 2026-11-01).
-- This AddOn claims every owner kind (and its HealthBars source) at priority
-- 5, under a Tools AddOn's 10, so where both are on, the Tools AddOn shows,
-- writes, and says it, and this one steps aside on its own. Warlock Tools
-- Forever 1.4.1 and Mage Tools Forever 1.2.3, released before the owner
-- registry, never claim: while one of those versions (or one whose version
-- cannot be read) is loaded for your class, this AddOn makes no engines for
-- that class at all and its pages say which AddOn has them (lead, stage B
-- answer 2). Their later versions claim, and the claims decide.

DDT.PRIORITY = 5
DDT.CLASS_ADDONS = {
    WARLOCK = {addon = "WarlockToolsForever", title = "Warlock Tools Forever", unclaimedThrough = "1.4.1"},
    MAGE = {addon = "MageToolsForever", title = "Mage Tools Forever", unclaimedThrough = "1.2.3"},
}
DDT.NAMES = {
    dots = {target = "DyresDebuffTrackerTarget", focus = "DyresDebuffTrackerFocus", list = "DyresDebuffTrackerList"},
    control = "DyresDebuffTrackerControl",
    controlRow = "DyresDebuffTrackerControlRow",
    controlClick = "DyresDebuffTrackerControlClick",
    controlFocus = "DyresDebuffTrackerControlFocus",
    -- The Warlock's smart curse: the Toolkit's hidden secure button, clicked
    -- by the key binding in Bindings.xml (as Warlock Tools Forever's).
    smartCurse = "DyresDebuffTrackerSmartCurse",
}
-- "! Curse": the smart curse as a character macro, while the control macros
-- are on (Warlock Tools Forever's rule, moved here with its tracker).
DDT.CURSE_MACRO = "! Curse"
BINDING_HEADER_DYRESDEBUFFTRACKER = "Dyre's Debuff Tracker"
_G["BINDING_NAME_CLICK " .. DDT.NAMES.smartCurse .. ":LeftButton"] = DDT.T("Smart curse (Warlock)")
local CONTROL_ROWS = 5
local CONTROL_WIDTH = 200
-- The control bar's rows: name line 18, bar line 16, padding 6, gap 4.
local CONTROL_ROW_STEP = 44
local CONTROL_POINT = {"CENTER", "CENTER", -260, -60}
-- The control bar's look from its settings (MTF's Polymorph bar, for every
-- class): the name line grows with the text size, the icon fits the bar.
local CONTROL_HEADER, CONTROL_PADDING, CONTROL_GAP, CONTROL_ICON_INSET = 18, 6, 4, 2
-- Slider steps come quickly while a slider is dragged: the engine's slots are
-- rebuilt once, this long after the last (MTF's rule).
local CONTROL_BUILD_DELAY = 0.2
-- A class's own control-bar behavior, from its old Tools AddOn. Mage: MTF
-- 1.5.1 Polymorph.lua, moved with its bar (Dyre: "Yes, move it"): one row
-- (one Polymorph at a time), its purple, the spell's name on the bar, your
-- focus first (no focus on Era: the mob under the mouse, else your target),
-- secret GUIDs locked by the nameplate, the time left as text where no unit
-- shows the mob, the click there whenever you know Polymorph.
DDT.CONTROL_CLASS = {
    MAGE = {rows = 1, color = {0.75, 0.45, 0.95}, label = true,
        find = {"focus", "target", "plates"},
        lock = {units = {"focus", "mouseover", "target"}, stopAt = {mouseover = true}, plateKey = true},
        focusLock = {units = {"focus"}, plateKey = true, secretHostile = true},
        countdown = true, clickThrough = true, fixedClick = "polymorph"},
}
local DOT_POINT = {"CENTER", "CENTER", -260, 120}

local function Metadata(addon, field)
    local read = type(C_AddOns) == "table" and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
    if type(read) ~= "function" then
        return nil
    end
    local value = read(addon, field)
    return type(value) == "string" and value or nil
end

local function Loaded(addon)
    local loaded = type(C_AddOns) == "table" and C_AddOns.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
    return type(loaded) == "function" and loaded(addon) == true
end

-- Whether version "a.b.c" is at most limit, part by part ("1.4.10" > "1.4.9").
function DDT.VersionAtMost(version, limit)
    local function Parts(text)
        local parts = {}
        for number in tostring(text):gmatch("%d+") do
            parts[#parts + 1] = tonumber(number)
        end
        return parts
    end
    local a, b = Parts(version), Parts(limit)
    for index = 1, math.max(#a, #b) do
        local x, y = a[index] or 0, b[index] or 0
        if x ~= y then
            return x < y
        end
    end
    return true
end

-- Your class's Tools AddOn: its info and whether this AddOn steps aside for
-- it without a claim (loaded, and a version from before the owner registry).
function DDT.ClassAddOn(class)
    local info = DDT.CLASS_ADDONS[class]
    if not info or not Loaded(info.addon) then
        return info, false
    end
    local version = Metadata(info.addon, "Version")
    return info, version == nil or DDT.VersionAtMost(version, info.unclaimedThrough)
end

-- The player's class file name ("WARLOCK"), never a secret.
local function PlayerClass()
    local _, class = UnitClass("player")
    if DDT.toolkit.IsSecret(class) or type(class) ~= "string" then
        return nil
    end
    return class
end

local function PredictColor()
    for _, preset in ipairs(DDT.PREDICT_COLORS) do
        if preset.key == DDT.db.predict.color then
            return preset.color
        end
    end
    return DDT.PREDICT_COLORS[1].color
end

local function Locked()
    return DDT.toolkit.IsLocked()
end

-- Each slot's and panel's color (WTF's, moved here): read live.
function DDT.SlotColor(key)
    return DDT.toolkit.HexColor(DDT.db.dots.colors[key])
end

function DDT.PanelColor(key)
    return DDT.toolkit.HexColor(DDT.db.dots.panelColors[key])
end

-- "! Curse" (Warlock): written only while this AddOn has the Warlock's DoTs
-- and the control macros are on, and you know Curse of Weakness; deleted
-- when the macros are off or you lose Weakness (only one this AddOn wrote).
-- Out of combat (in combat, when it ends). Another owner keeps its own.
function DDT.ApplyCurseMacro()
    local keeper, tracker = DDT.curseKeeper, DDT.dotTracker
    if not keeper or not tracker or not DDT.Owns("dots") then
        return
    end
    DDT.toolkit.OutOfCombat(keeper, function()
        local body = tracker:SmartCurseBody()
        -- Its own switch, apart from crowd control (Dyre, 2026-11-27: "Keep
        -- ! Curse separate").
        if DDT.db.dots.curseMacro == false then
            if keeper.written[DDT.CURSE_MACRO] then
                keeper:Delete(DDT.CURSE_MACRO)
            end
        elseif body then
            if keeper:Write(DDT.CURSE_MACRO, body) == "adopted" then
                DDT.Report(DDT.T("Dyre's Debuff Tracker keeps your \"%s\" macro now."):format(DDT.CURSE_MACRO))
            end
        elseif keeper.written[DDT.CURSE_MACRO] then
            keeper:Delete(DDT.CURSE_MACRO)
        end
    end)
end

-- The curse slot's click and letter, then "! Curse".
function DDT.ApplySmartCurse()
    if DDT.dotTracker and type(DDT.dotTracker.ApplySmartCurse) == "function" then
        DDT.dotTracker:ApplySmartCurse()
    end
    DDT.ApplyCurseMacro()
end

-- The DoT tracker and its plate dots, for these slots (never empty).
local function CreateTracker(slots)
    local toolkit, db = DDT.toolkit, DDT.db
    local warlock = DDT.class == "WARLOCK"
    local names = {target = DDT.NAMES.dots.target, focus = DDT.NAMES.dots.focus, list = DDT.NAMES.dots.list,
        smartCurse = warlock and DDT.NAMES.smartCurse or nil}
    local tracker, missing = toolkit.CreateDotTracker({addon = addonName, priority = DDT.PRIORITY, class = DDT.class,
        store = db.dots, names = names, point = DOT_POINT, locked = Locked, ctrlMove = true,
        slots = slots,
        slotColor = DDT.SlotColor, panelColor = DDT.PanelColor,
        onSmartCurse = warlock and function() DDT.ApplyCurseMacro() end or nil,
        movable = {register = toolkit.RegisterMovable, beginDrag = toolkit.BeginDrag, endDrag = toolkit.EndDrag},
        predictor = DDT.predictor,
        onSpellsChanged = function()
            if DDT.plateDots then
                DDT.plateDots:Refresh()
            end
        end})
    if not tracker then
        DDT.Report(DDT.T("The DoT tracker stays off: this client lacks %s."):format(tostring(missing)))
        return
    end
    DDT.dotTracker = tracker
    DDT.plateDots = toolkit.CreatePlateDots({tracker = tracker, store = db.dots})
    if warlock and type(tracker.SmartCurseBody) == "function" and type(toolkit.CreateMacroKeeper) == "function"
            and type(toolkit.OutOfCombat) == "function" then
        DDT.curseKeeper = toolkit.CreateMacroKeeper({owned = db.macrosOwned, warn = DDT.Report})
        -- The Warlock's DoTs change hands (Warlock Tools Forever on or off,
        -- loaded or not): "! Curse" follows.
        toolkit.OnOwnerChanged("dots:WARLOCK", function() DDT.ApplyCurseMacro() end)
        DDT.ApplyCurseMacro()
    end
end

local function CreateDots()
    local toolkit, db = DDT.toolkit, DDT.db
    -- Where the combat log is restricted (Forever), Toolkit 2.6 reads hidden
    -- ticks (predictor.hidden); nil on an older Toolkit there: no damage to come.
    -- The predictor reads the class table itself, so damage to come and DIES
    -- count every DoT, side-effect ones too, with or without a tracker.
    DDT.predictor = toolkit.CreateDotPredictor({addon = addonName, priority = DDT.PRIORITY, class = DDT.class,
        store = db.predict, color = PredictColor})
    -- Side-effect DoTs only while "Side-effect DoTs" is on. Nothing left to
    -- track (a Mage with it off; Dyre, 2026-12-02: "don't render the trackers
    -- at all; not an empty one"): no tracker, no plate dots, and no
    -- `dots:<CLASS>` claim, until Side-effect DoTs turns on (DDT.ApplyRiders).
    local slots = DDT.TrackedSlots(DDT.classData.dots, db.dots.riders)
    if #slots == 0 then
        DDT.nothingTracked = true
        return
    end
    CreateTracker(slots)
end

-- Whether "Side-effect DoTs" can apply live: the Toolkit's DoT tracker takes
-- new slots (`TRACKER_SET_SLOTS`, `tracker:SetSlots`). Without it, a reload.
function DDT.LiveRiders()
    local toolkit = DDT.toolkit
    return toolkit ~= nil and type(toolkit.TRACKER_SET_SLOTS) == "number"
        and type(toolkit.OutOfCombat) == "function"
end

-- Settings variables to update once the slots changed (Options.lua adds the
-- "Side-effect DoTs" row's, on our page and on a host's).
DDT.ridersVariables = {}

-- "Side-effect DoTs" changed (Dyre, 2026-12-02: "I expected toggling this
-- button to re-enable the disabled trackers. It didn't."): the tracker takes
-- the new slots at once, out of combat (secure frames; in combat at
-- PLAYER_REGEN_ENABLED). A class with nothing tracked gets its tracker made
-- now; turned off again, the tracker keeps no slots and draws nothing.
function DDT.ApplyRiders()
    if not DDT.classData or DDT.yieldsTo or not DDT.toolkit or #(DDT.classData.dots or {}) == 0 then
        return
    end
    if not DDT.LiveRiders() then
        DDT.Report(DDT.RIDERS_RELOAD)
        return
    end
    DDT.toolkit.OutOfCombat("DyresDebuffTracker:riders", function()
        local slots = DDT.TrackedSlots(DDT.classData.dots, DDT.db.dots.riders)
        if DDT.dotTracker then
            DDT.dotTracker:SetSlots(slots)
        elseif #slots > 0 then
            CreateTracker(slots)
        end
        DDT.nothingTracked = #slots == 0 or nil
        DDT.RefreshDots(true)
        -- The rows grey or come alive: they watch the row's variable.
        if type(Settings) == "table" and type(Settings.NotifyUpdate) == "function" then
            for _, variable in ipairs(DDT.ridersVariables) do
                pcall(Settings.NotifyUpdate, variable)
            end
        end
    end)
end

-- The focus box shows the first bar spell a row cannot recast (WTF's Fear);
-- a class whose control spells all click has none.
local function FocusBoxKey(spells)
    for _, spell in ipairs(spells) do
        if spell.bar and not spell.click then
            return spell.key
        end
    end
end

local function SampleNames(spells)
    local samples = {}
    for _, spell in ipairs(spells) do
        if spell.bar and #samples < 2 then
            samples[#samples + 1] = spell.label .. " (sample)"
        end
    end
    return samples
end

-- The bar's look now, from its settings.
function DDT.ControlLook()
    local control, own = DDT.db.control, DDT.CONTROL_CLASS[DDT.class] or {}
    local text = control.textScale / 100
    local header = math.floor(CONTROL_HEADER * text + 0.5)
    local line = control.barHeight
    return {width = control.width, header = header, line = line, icon = line - CONTROL_ICON_INSET,
        padding = CONTROL_PADDING, gap = CONTROL_GAP, height = header + line + CONTROL_PADDING, text = text,
        alpha = control.opacity / 100, color = own.color, label = own.label}
end

-- What the engine's slots were built for: a change rebuilds them.
local function ControlBuildKey(look)
    return string.format("%d:%d:%d:%d", look.width, look.line, math.floor(look.text * 100 + 0.5),
        math.floor(look.alpha * 100 + 0.5))
end

local control = {}

-- A look change: the rows at once, also in combat, and one rebuild of the
-- engine slots after the slider rests (the engine waits out combat).
local function ScheduleControlBuild()
    local tracker = DDT.controlTracker
    if not tracker or ControlBuildKey(DDT.ControlLook()) == control.buildKey then
        return
    end
    tracker:ApplyLook()
    local token = {}
    control.buildToken = token
    local function Build()
        if control.buildToken == token then
            control.buildKey = ControlBuildKey(DDT.ControlLook())
            tracker:Rebuild()
        end
    end
    if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
        C_Timer.After(CONTROL_BUILD_DELAY, Build)
    else
        Build()
    end
end

local function CreateControl()
    local toolkit, db = DDT.toolkit, DDT.db
    local spells = DDT.classData.control
    local own = DDT.CONTROL_CLASS[DDT.class] or {}
    local rows = own.rows or CONTROL_ROWS
    local sizes = {scale = DDT.CONTROL_SCALE, opacity = DDT.CONTROL_OPACITY}
    for _, spec in ipairs(DDT.CONTROL_LOOK) do
        sizes[spec.key] = {min = spec.min, max = spec.max, step = spec.step, default = spec.default,
            label = spec.label, percent = spec.percent}
    end
    local widget = toolkit.CreateWidget({addon = addonName, key = "control", title = DDT.T("Crowd Control"),
        store = db.control, width = CONTROL_WIDTH, height = rows * CONTROL_ROW_STEP - CONTROL_GAP,
        name = DDT.NAMES.control, point = CONTROL_POINT, sizes = sizes,
        sizeOrder = {"scale", "width", "barHeight", "textScale"},
        -- Reset size: the bar's own sizes; Bar size and Opacity stay (MTF's).
        resetSizes = {"width", "barHeight", "textScale"},
        measure = function()
            local look = DDT.ControlLook()
            return look.width, rows * (look.height + look.gap) - look.gap
        end,
        onLayout = function(_, _, _, scale)
            if DDT.controlTracker then
                DDT.controlTracker:SetScale(scale)
                ScheduleControlBuild()
            end
        end,
        onOpacity = function() ScheduleControlBuild() end})
    DDT.controlWidget = widget
    local focusKey = FocusBoxKey(spells)
    local tracker, missing = toolkit.CreateControlTracker({addon = addonName, priority = DDT.PRIORITY,
        class = DDT.class, store = db.control, parent = widget, rows = rows, look = DDT.ControlLook,
        -- The time left as text while no unit shows the mob, for every class
        -- (Dyre, 2026-11-27: a feared mob out of range kept only its name).
        find = own.find, lock = own.lock, focusLock = own.focusLock, countdown = own.countdown ~= false,
        clickThrough = own.clickThrough, fixedClick = own.fixedClick,
        names = {row = DDT.NAMES.controlRow, click = DDT.NAMES.controlClick,
            focus = focusKey and DDT.NAMES.controlFocus or nil},
        focusBox = focusKey and {key = focusKey} or nil, locked = Locked, samples = SampleNames(spells),
        announce = {
            text = function(key) return db.control.announce[key] and db.control.texts[key] or nil end,
            say = function() return db.control.say end,
        },
        keeper = {owned = db.macrosOwned, warn = DDT.Report},
        onAdopt = function(name)
            DDT.Report(DDT.T("Dyre's Debuff Tracker keeps your \"%s\" macro now."):format(name))
        end,
        onDragStart = function() toolkit.BeginDrag(widget) end,
        onDragStop = function() toolkit.EndDrag(widget) end})
    if not tracker then
        DDT.Report(DDT.T("The crowd-control bar stays off: this client lacks %s."):format(tostring(missing)))
        return
    end
    DDT.controlTracker = tracker
    control.buildKey = ControlBuildKey(DDT.ControlLook())
    tracker:SetScale(db.control.scale / 100)
end

-- Dyre's Toolkit Profile (Toolkit 2.10.0; Dyre, 2026-11-17: "one place to
-- go to persist your profile"). The live settings stay in
-- DyresDebuffTrackerDB; the Toolkit keeps the copies, the UI, and the text.
-- Kept per character (characterKeys): macrosOwned, the character macros this
-- AddOn keeps (macros are per character). The DoT tracker's recast memory
-- (dots.lastCurse, lastBane, lastControl: the spell you last cast, which the
-- tracker writes) sits inside dots, where characterKeys cannot reach, so the
-- part's sanitize keeps this character's own values instead.
DDT.PROFILE_CHARACTER_KEYS = {"macrosOwned"}

-- Any settings table (empty, partial, older, newer, another character's or
-- class's) to a full, repaired one for this character. Never errors.
function DDT.ProfileSettings(settings)
    settings = type(settings) == "table" and settings or {}
    local clean = DDT.SanitizeDB({dots = settings.dots, predict = settings.predict, control = settings.control,
        frost = settings.frost, brand = settings.brand, wintersChill = settings.wintersChill, macrosOwned = settings.macrosOwned, toolsImported = settings.toolsImported,
        chimeImported = settings.chimeImported},
        DDT.classData)
    local live = type(DDT.db) == "table" and type(DDT.db.dots) == "table" and DDT.db.dots or {}
    for _, slot in ipairs(DDT.classData and DDT.classData.dots or {}) do
        if slot.lastUsed then
            clean.dots[slot.lastUsed] = type(live[slot.lastUsed]) == "string" and live[slot.lastUsed] or nil
        end
    end
    return clean
end

-- A copied or imported profile is in DyresDebuffTrackerDB (written in place,
-- so every engine's store is the same table): every engine reads it again.
-- The Toolkit applies a profile only out of combat; the secure parts still
-- go through each engine's out-of-combat path.
function DDT.ApplyProfile()
    local toolkit = DDT.toolkit
    if toolkit and type(toolkit.ReapplyWidgets) == "function" then
        toolkit.ReapplyWidgets(addonName)
    end
    -- Places, colors, then Refresh (owner claim, from dots.enabled) and
    -- Rebuild (theme, sizes, grow, order, health, panel opacity).
    if DDT.dotTracker then
        DDT.dotTracker:ResetPosition()
        DDT.dotTracker:ApplyPanelColors()
    end
    DDT.RefreshDots(true)
    if DDT.plateDots then
        DDT.plateDots:ApplyColors()
        DDT.plateDots:ApplyOpacity()
    end
    DDT.ApplySmartCurse()
    -- A copied profile wins over a later first-login copy from a Tools AddOn.
    DDT.db.toolsImported = true
    DDT.db.chimeImported = true
    -- Scale and look, then Refresh: the owner claim (control.enabled), the
    -- clicks, the plate timers, and the macros (each out of combat).
    local control = DDT.controlTracker
    if control then
        control:SetScale(DDT.db.control.scale / 100)
        control:Rebuild()
        control:Refresh()
    end
    DDT.RefreshFrost()
    DDT.RefreshBrand()
    DDT.RefreshChill()
end

-- The DoT tracker's layout for the Toolkit's "Copy layout from" (2.26.0;
-- Dyre, 2026-12-09: "add the tracker panels to the layout copy"). Its panels
-- are not widgets, so the Toolkit cannot find them: their places, sizes
-- (tracker-wide and per panel), and grow directions. The control bar is a
-- widget, so the Toolkit finds it by itself. An older Toolkit ignores this.
DDT.LAYOUT_PATHS = {
    {"dots", "position"}, {"dots", "sections"}, {"dots", "grow"},
    {"dots", "trackerSize"}, {"dots", "sizes"},
}
for _, panel in ipairs({"target", "focus", "list"}) do
    table.insert(DDT.LAYOUT_PATHS, {"dots", "panels", panel, "trackerSize"})
    table.insert(DDT.LAYOUT_PATHS, {"dots", "panels", panel, "sizes"})
end

-- Joins the profile, where the Toolkit has one (2.10.0); else nothing changes.
function DDT.RegisterProfile()
    local toolkit = DDT.toolkit
    if not toolkit or type(toolkit.RegisterProfilePart) ~= "function" then
        return false
    end
    return toolkit.RegisterProfilePart({addon = addonName, title = DDT.TITLE,
        current = function() return DDT.db end, sanitize = DDT.ProfileSettings,
        characterKeys = DDT.PROFILE_CHARACTER_KEYS, refresh = DDT.ApplyProfile,
        layout = DDT.LAYOUT_PATHS}) == true
end

-- At login: your class, its table, and the engines it has data for.
function DDT.Start()
    DDT.class = PlayerClass()
    DDT.classData = DDT.class and DDT.toolkit.ClassSpells(DDT.class) or nil
    DDT.SanitizeDB(DDT.db, DDT.classData)
    -- After the saved settings, before the frames: a waiting part lands now.
    DDT.profileJoined = DDT.RegisterProfile()
    -- The class Tools AddOn's settings, once, before the engines read them.
    DDT.ImportFromTools(DDT.db, DDT.class, DDT.classData)
    -- Dyre's Buff Reminders' Winter's Chill chime settings, once (Mage).
    DDT.ImportChillChime(DDT.db, DDT.class)
    -- WTF's smart curse key, out of combat (now, else when combat ends).
    if DDT.class == "WARLOCK" and type(DDT.toolkit.OutOfCombat) == "function" then
        DDT.toolkit.OutOfCombat(DDT.CURSE_BINDING, DDT.MoveCurseBinding)
    end
    -- The Mage's frozen and chilled arcs: this AddOn's own, so also while
    -- a Tools AddOn has the DoTs (no other AddOn draws them).
    if DDT.class == "MAGE" then
        local arcs, missing = DDT.CreateFrostArcs(DDT.toolkit, function() return DDT.db.frost end)
        if arcs then
            DDT.frostArcs = arcs
        else
            DDT.frostMissing = tostring(missing)
            DDT.Report(DDT.T("The frozen and chilled arcs stay off: this client lacks %s."):format(tostring(missing)))
        end
        -- The Winter's Chill talent, read before the arc and the chime use it.
        DDT.StartChillTalent()
        -- The Winter's Chill arc, the same way.
        local cells, lacks = DDT.CreateChillArcs(DDT.toolkit, function() return DDT.db.wintersChill end)
        if cells then
            DDT.chillArcs = cells
        else
            DDT.chillMissing = tostring(lacks)
            DDT.Report(DDT.T("The Winter's Chill arc stays off: this client lacks %s."):format(tostring(lacks)))
        end
        -- The Winter's Chill stack chime (Chime.lua; Classic Era for now).
        DDT.StartChillChime()
    end
    -- The Warlock's Demonic Brand pentagram, the same way. Only where the client
    -- knows the debuff (Forever); on Classic Era, quietly none.
    if DDT.class == "WARLOCK" then
        local arcs, missing = DDT.CreateBrandArcs(DDT.toolkit, function() return DDT.db.brand end)
        if arcs then
            DDT.brandArcs = arcs
        else
            DDT.brandMissing = tostring(missing)
            if DDT.BrandKnown() then
                DDT.Report(DDT.T("The Demonic Brand pentagram stays off: this client lacks %s.")
                    :format(tostring(missing)))
            end
        end
    end
    -- Hide nameplates: this AddOn's own, so also while a Tools AddOn has the DoTs.
    DDT.StartHidePlates()
    if not DDT.classData then
        return
    end
    local info, yields = DDT.ClassAddOn(DDT.class)
    if yields then
        DDT.yieldsTo = info
        return
    end
    if #(DDT.classData.dots or {}) > 0 then
        CreateDots()
    end
    if #(DDT.classData.control or {}) > 0 then
        CreateControl()
    end
    -- Fork 1.7.0-fork.1: the DoT and Banish end warnings (Warnings.lua).
    if type(DDT.InitializeWarnings) == "function" then
        DDT.InitializeWarnings()
    end
end

-- What a page says about a kind: "ours", the title of the AddOn that has it,
-- or "none" (no data for your class).
local KIND_ENGINE = {dots = "dotTracker", control = "controlTracker"}

function DDT.KindStatus(kind)
    if DDT.yieldsTo then
        return DDT.yieldsTo.title
    end
    local engine = DDT[KIND_ENGINE[kind]]
    -- No tracker because nothing is tracked: the kind is still ours (the
    -- predictor, the "Side-effect DoTs" row), unless another AddOn claims it.
    if not engine and not (kind == "dots" and DDT.nothingTracked) then
        return "none"
    end
    local ownerKind = kind .. ":" .. DDT.class
    local owner = DDT.toolkit.KindOwner(ownerKind)
    if owner == nil or owner == addonName then
        return "ours"
    end
    return Metadata(owner, "Title") or owner
end

function DDT.Owns(kind)
    return DDT.KindStatus(kind) == "ours"
end

-- Settings changed: every engine follows.
-- Whether the Toolkit draws each panel with its own settings
-- (TRACKER_PANEL_OPTIONS, Toolkit 2.13.0).
function DDT.PerPanel()
    return DDT.toolkit ~= nil and type(DDT.toolkit.TRACKER_PANEL_OPTIONS) == "table"
end

-- With an older Toolkit the page has only the tracker-wide rows: on each
-- change there, each panel's saved settings follow them, so a later Toolkit
-- update starts from what the player last set. Not at login: per-panel
-- values saved with a newer Toolkit stay until a tracker-wide change.
function DDT.MirrorPanels()
    local dots = DDT.db and DDT.db.dots
    if DDT.PerPanel() or type(dots) ~= "table" then
        return
    end
    for _, key in ipairs(DDT.PANELS) do
        dots.panels[key] = DDT.SanitizePanel({}, dots)
    end
end

function DDT.RefreshDots(rebuild)
    DDT.MirrorPanels()
    if DDT.dotTracker then
        DDT.dotTracker:Refresh()
        -- The panel frame switch (Toolkit TRACKER_FRAME): at once, also in combat.
        if type(DDT.dotTracker.ApplyPanelColors) == "function" then
            DDT.dotTracker:ApplyPanelColors()
        end
        if rebuild then
            DDT.dotTracker:Rebuild()
        end
    end
    if DDT.plateDots then
        DDT.plateDots:Refresh()
    end
    if DDT.predictor then
        DDT.predictor:Refresh()
    end
    DDT.RefreshHidePlates()
end

-- Hide nameplates (ShadowTech87 on CurseForge, 2026-12-09: nameplates clutter
-- the screen while the tracker shows the DoTs; Dyre: hide them "without
-- disabling them"). The game's part of each plate (plate.UnitFrame: health
-- bar, name, cast bar) gets alpha 0, and the plate stays, so the nameplate
-- units keep working and our marks, parented to the plate itself (DoT dots,
-- control timers, the Mage's and Warlock's arcs), still show. Not the
-- nameplate alpha CVars: those fade the whole plate with our marks on it, and
-- they are saved by the client, so they would outlive this AddOn. This
-- changes nothing that is saved: without DDT the next login shows the plates.
-- Checked in client on Forever (Dyre, 2026-12-09, a /run probe): the plate
-- is not forbidden, UnitFrame:SetAlpha(0) hides it, the DoT dots stay, no
-- error. Your own plate (the personal resource display) is never hidden.
-- "Hide enemy" (Dyre, 2026-12-09, after trying it: "I don't personally like
-- it; especially running around town"): only a plate whose unit you can
-- attack hides, so friendly players and town NPCs keep theirs; a unit that
-- turns hostile or friendly (UNIT_FLAGS, UNIT_FACTION) follows.
local hiddenPlates = setmetatable({}, {__mode = "k"})

-- Three choices (Dyre, 2026-12-09: "Give it 3 options. Hide All, Hide Enemy,
-- or Don't Hide"): "all", "enemy", "none" (`DDT.HIDE_PLATES`, Core.lua).
-- Which plates hide now: "all", "enemy", or nil.
function DDT.HidePlatesMode()
    local dots = DDT.db and DDT.db.dots
    if type(dots) ~= "table" or dots.enabled ~= true then
        return nil
    end
    local mode = dots.hidePlates
    return (mode == "all" or mode == "enemy") and mode or nil
end

function DDT.HidePlatesOn()
    return DDT.HidePlatesMode() ~= nil
end

local function PlateUnitFrame(plate)
    if type(plate) ~= "table" or (type(plate.IsForbidden) == "function" and plate:IsForbidden()) then
        return nil
    end
    local frame = plate.UnitFrame
    if type(frame) ~= "table" or type(frame.SetAlpha) ~= "function"
            or (type(frame.IsForbidden) == "function" and frame:IsForbidden()) then
        return nil
    end
    return frame
end

-- The plate's unit: the event's, else the one Blizzard's plate keeps.
local function PlateUnit(plate, unit)
    if type(unit) == "string" then
        return unit
    end
    unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
    return type(unit) == "string" and unit or nil
end

local function IsEnemy(unit)
    if not unit then
        return false
    end
    local canAttack = UnitCanAttack("player", unit)
    return not DDT.toolkit.IsSecret(canAttack) and canAttack == true
end

local function ApplyHidePlate(plate, own, unit)
    local frame = PlateUnitFrame(plate)
    if not frame then
        return
    end
    local mode = DDT.HidePlatesMode()
    if mode and plate ~= own and (mode == "all" or IsEnemy(PlateUnit(plate, unit))) then
        frame:SetAlpha(0)
        hiddenPlates[frame] = true
    elseif hiddenPlates[frame] then
        frame:SetAlpha(1)
        hiddenPlates[frame] = nil
    end
end

local function OwnPlate()
    return C_NamePlate.GetNamePlateForUnit("player")
end

-- Every plate on screen follows the setting; plates we hid come back when off.
function DDT.RefreshHidePlates()
    if type(C_NamePlate) ~= "table" or type(C_NamePlate.GetNamePlateForUnit) ~= "function" then
        return
    end
    if not DDT.HidePlatesOn() then
        for frame in pairs(hiddenPlates) do
            frame:SetAlpha(1)
            hiddenPlates[frame] = nil
        end
        return
    end
    if type(C_NamePlate.GetNamePlates) ~= "function" then
        return
    end
    local own = OwnPlate()
    for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        ApplyHidePlate(plate, own)
    end
end

-- A plate that comes on screen, and a new target (in case the game sets the
-- plate's alpha again when it is selected).
function DDT.StartHidePlates()
    if DDT.plateHider or type(C_NamePlate) ~= "table" or type(C_NamePlate.GetNamePlateForUnit) ~= "function" then
        return
    end
    local frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, unit)
        if not DDT.HidePlatesOn() and next(hiddenPlates) == nil then
            return
        end
        if event == "NAME_PLATE_UNIT_ADDED" then
            ApplyHidePlate(C_NamePlate.GetNamePlateForUnit(unit), OwnPlate(), unit)
        elseif event == "UNIT_FLAGS" or event == "UNIT_FACTION" then
            if type(unit) == "string" and unit:find("^nameplate") then
                ApplyHidePlate(C_NamePlate.GetNamePlateForUnit(unit), OwnPlate(), unit)
            end
        else
            DDT.RefreshHidePlates()
        end
    end)
    frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("UNIT_FLAGS")
    frame:RegisterEvent("UNIT_FACTION")
    DDT.plateHider = frame
    DDT.RefreshHidePlates()
end

function DDT.RefreshFrost()
    if DDT.frostArcs then
        DDT.frostArcs:Refresh()
    end
end

function DDT.RefreshBrand()
    if DDT.brandArcs then
        DDT.brandArcs:Refresh()
    end
end

function DDT.RefreshChill()
    if DDT.chillArcs then
        DDT.chillArcs:Refresh()
    end
    DDT.RefreshChillChime()
end

-- The Winter's Chill arc on your target's nameplate, on or off (the "Show"
-- button and /ddt show chill): three of five segments white, no debuff needed.
DDT.CHILL_PREVIEW_TEXT = {
    started = DDT.T("The Winter's Chill arc is on your target's nameplate, and Size and Height change it at "
        .. "once. Press Show or type /ddt show chill to hide it; a new target or its nameplate going away hides "
        .. "it too."),
    stopped = DDT.T("The Winter's Chill arc is hidden."),
    ["no plate"] = DDT.T("To show the Winter's Chill arc, target a mob with its nameplate showing first."),
}

function DDT.PreviewChill()
    if not DDT.chillArcs then
        DDT.Report(DDT.class == "MAGE"
            and DDT.T("Can't show the Winter's Chill arc: this client lacks %s.")
                :format(tostring(DDT.chillMissing))
            or DDT.T("The Winter's Chill arc is for Mages only."))
        return nil
    end
    local result = DDT.chillArcs:TogglePreview()
    DDT.Report(DDT.CHILL_PREVIEW_TEXT[result])
    return result
end

-- The Winter's Chill rows back to their defaults, in place.
function DDT.ResetChill()
    local defaults = DDT.SanitizeDB({}, DDT.classData).wintersChill
    for key, value in pairs(defaults) do
        DDT.db.wintersChill[key] = value
    end
    DDT.RefreshChill()
end

-- The Demonic Brand pentagram on your target's nameplate, on or off (the
-- "Show" button and /ddt show brand). No debuff needed.
DDT.BRAND_PREVIEW_TEXT = {
    started = DDT.T("The Demonic Brand pentagram is on your target's nameplate, and Size and Height change it "
        .. "at once. Press Show or type /ddt show brand to hide it; a new target or its nameplate going away "
        .. "hides it too."),
    stopped = DDT.T("The Demonic Brand pentagram is hidden."),
    ["no plate"] = DDT.T("To show the Demonic Brand pentagram, target a mob with its nameplate showing first."),
}

function DDT.PreviewBrand()
    if not DDT.brandArcs then
        DDT.Report(DDT.class == "WARLOCK"
            and DDT.T("Can't show the Demonic Brand pentagram: this client has no Demonic Brand (%s).")
                :format(tostring(DDT.brandMissing))
            or DDT.T("The Demonic Brand pentagram is for Warlocks only."))
        return nil
    end
    local result = DDT.brandArcs:TogglePreview()
    DDT.Report(DDT.BRAND_PREVIEW_TEXT[result])
    return result
end

-- The Demonic Brand rows back to their defaults (in place: the settings read
-- DDT.db.brand live).
function DDT.ResetBrand()
    local defaults = DDT.SanitizeDB({}, DDT.classData).brand
    for key, value in pairs(defaults) do
        DDT.db.brand[key] = value
    end
    DDT.RefreshBrand()
end

function DDT.RefreshControl()
    if DDT.controlTracker then
        DDT.controlTracker:Refresh()
    end
end

-- A DoT's color: the tracker's bars (rebuilt) and the nameplate dots.
function DDT.RefreshDotColors()
    DDT.RefreshDots(true)
    if DDT.plateDots then
        DDT.plateDots:ApplyColors()
    end
end

-- A panel's opacity: the panel at once; its bars with the rebuild.
function DDT.RefreshPanelOpacity()
    if DDT.dotTracker then
        DDT.dotTracker:ApplyPanelOpacity()
    end
end

-- A panel back to its defaults (its place stays): shown, its own settings
-- (health, frame, outline, size), grow, color, and opacity.
function DDT.ResetPanel(key)
    local dots, defaults = DDT.db.dots, DDT.SanitizeDB({}, DDT.classData).dots
    dots.panels[key] = defaults.panels[key]
    dots.show[key], dots.grow[key] = defaults.show[key], defaults.grow[key]
    dots.panelColors[key], dots.panelOpacity[key] = defaults.panelColors[key], defaults.panelOpacity[key]
    DDT.RefreshPanelOpacity()
    DDT.RefreshDots(true)
end

function DDT.RefreshPlateDotsOpacity()
    if DDT.plateDots then
        DDT.plateDots:ApplyOpacity()
    end
end

-- The toolkit's lock changed (it says one line for every AddOn).
function DDT.SetLocked()
    if DDT.dotTracker then
        DDT.dotTracker:Refresh()
    end
    DDT.RefreshControl()
end

function DDT.ResetPositions()
    DDT.db.dots.position = nil
    DDT.db.dots.sections = {}
    if DDT.dotTracker then
        DDT.dotTracker:ResetPosition()
    end
    DDT.toolkit.ResetWidgets(addonName)
    DDT.Report(DDT.T("Frames are back in their default places."))
end

function DDT.DebugLines()
    local lines = {string.format("class=%s table=%s yields=%s dots=%s control=%s", tostring(DDT.class),
        tostring(DDT.classData ~= nil), tostring(DDT.yieldsTo and DDT.yieldsTo.addon), DDT.KindStatus("dots"),
        DDT.KindStatus("control"))}
    if DDT.nothingTracked then
        lines[#lines + 1] = "tracker none: every DoT is a side effect, and Side-effect DoTs is off"
    end
    for _, part in ipairs({{"tracker", DDT.dotTracker}, {"predict", DDT.predictor}, {"control", DDT.controlTracker}}) do
        if part[2] then
            for _, line in ipairs(part[2]:DebugLines()) do
                lines[#lines + 1] = part[1] .. " " .. line
            end
        end
    end
    -- The Mage's frozen and chilled arcs (Frost.lua).
    if DDT.frostArcs then
        for _, line in ipairs(DDT.frostArcs:DebugLines()) do
            lines[#lines + 1] = "frost " .. line
        end
    elseif DDT.class == "MAGE" then
        lines[#lines + 1] = "frost off: this client lacks " .. tostring(DDT.frostMissing)
    else
        lines[#lines + 1] = "frost none (Mage only)"
    end
    -- The Mage's Winter's Chill arc (Frost.lua).
    if DDT.chillArcs then
        for _, line in ipairs(DDT.chillArcs:DebugLines()) do
            lines[#lines + 1] = "chill " .. line
        end
    elseif DDT.class == "MAGE" then
        lines[#lines + 1] = "chill off: this client lacks " .. tostring(DDT.chillMissing)
    else
        lines[#lines + 1] = "chill none (Mage only)"
    end
    if DDT.class == "MAGE" then
        lines[#lines + 1] = "chill talent " .. DDT.ChillTalentText()
    end
    lines[#lines + 1] = DDT.ChillChimeDebug()
    -- The Warlock's Demonic Brand pentagram (Frost.lua).
    if DDT.brandArcs then
        for _, line in ipairs(DDT.brandArcs:DebugLines()) do
            lines[#lines + 1] = "brand " .. line
        end
    elseif DDT.class == "WARLOCK" then
        lines[#lines + 1] = "brand off: this client lacks " .. tostring(DDT.brandMissing)
    else
        lines[#lines + 1] = "brand none (Warlock only)"
    end
    return lines
end
