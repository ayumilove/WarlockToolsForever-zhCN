local _, DBR = ...

-- zhCN text for Dyre's Buff Reminders. Strings are looked up by their English
-- text (a miss falls back to English, as DDT's and WTF's tables do), so only
-- user-visible text goes through DBR.T: labels, tooltips, headings, and chat
-- messages. Slash commands, saved keys, debug output, and the brand names
-- stay as they are.

local zhText = {
    [" is up: wait for the countdown."] = "仍在生效，请等待倒计时结束。",
    [" on your "] = "用于",
    ["A debuff"] = "减益效果",
    ["Click: "] = "点击将",
    ["Power Word: Shield"] = "真言术：盾",
    ["Show an icon when your group's tank, or you with no tank, can get a new Power Word: Shield; click it to cast it."] = "坦克可以重新施加真言术：盾时显示图标，点击施放。没有坦克时监控自己。",
    ["Show an icon while your weapon has no oil and you carry a wizard or mana oil; click it to put one on."] = "武器未涂油且携带巫师之油或法力之油时显示图标，点击涂油。",
    ["Show an icon while your weapon has no sharpening stone or weightstone and you carry or can make one; click it to put one on."] = "武器未使用磨刀石或平衡石且携带或能制作时显示图标，点击使用。",
    ["main hand."] = "主手。",
    ["off hand."] = "副手。",
    ["Which side of your character the arc sits on."] = "选择弧线显示在角色哪一侧。",
    ["A bar you can snap to other frames, or an arc beside your character."] = "选择可吸附到其他框体的条形，或角色身旁的弧形。",
    ["Pet Taunt Warning"] = "宠物嘲讽提醒",
    ["The notes played for each stack."] = "选择每层播放的音阶。",
    ["Play a rising note each time you gain an Arcane Blast stack."] = "奥术冲击每增加一层，音调升高一级。",
    ["The count that turns the cells green; past it they turn red."] = "达到此数值时变绿，超过时变红。",
    ["How solid it is."] = "调整不透明度。",
    ["Its size as a bar; an arc uses Arc size."] = "调整条形大小，弧形请调整弧线大小。",
    ["Show your combo points as a row of cells: blue under your target, green at it, red above it."] = "用色块显示连击点，低于目标为蓝色，达到为绿色，超过为红色。",
    ["Show your Arcane Blast stacks as a row of cells: blue under your target, green at it, red above it."] = "用色块显示奥术冲击层数，低于目标为蓝色，达到为绿色，超过为红色。",
    ["The sound to play; Text to Speech says \"Soulstone ending\"."] = "选择提醒音效。文字转语音会读出“灵魂石即将失效”。",
    ["Show an icon while your weapon has no sharpening stone or weightstone and you carry one or can make one."] = "武器未使用磨刀石或平衡石，且你携带或可以制作时显示图标。",
    ["Show the ammo and reagents you have left, and the food, oil, and stones you're missing."] = "显示剩余弹药和施法材料，并提示缺少的食物增益、武器油和磨石。",
    ["Show the bar all the time, or only while no aspect is up; a fight that starts with Cheetah or Pack up shows it too."] = "始终显示，或仅在缺少守护时显示。开启猎豹或豹群守护进入战斗时也会显示。",
    ["Your weapon has no stone on it, and you can make one."] = "武器尚未使用磨石，你可以制作一个。",
    ["Your weapon has no stone on it, and you carry some."] = "武器尚未使用磨石，背包中已有磨石。",
    ["Running out."] = "即将耗尽。",
    ["Well Fed"] = "进食充分",
    ["Weapon oil"] = "武器油",
    ["Weapon stone"] = "武器磨石",
    ["Soulstone ending"] = "灵魂石即将失效",
    ["1 minute left on your healer."] = "治疗者身上的灵魂石还剩 1 分钟。",
    ["Use /dbr (settings: Reminders, Consumables, Chimes, Procs, Cast Chimes, Combo Point Chimes), /dbr unlock, /dbr lock, /dbr reset, /dbr show <proc>, /dbr debug, /dbr probe on|off, or /dbr sprobe [watch]."] = "使用 /dbr 打开设置，或输入 /dbr unlock、/dbr lock、/dbr reset、/dbr show <触发名>、/dbr debug、/dbr probe on|off、/dbr sprobe [watch]。",
    ["Arcane Blast counter"] = "奥术冲击计数器",
    ["Combo point counter"] = "连击点计数器",
    ["Low mana warning"] = "低法力值警告",
    ["Low health warning"] = "低生命值警告",
    ["Show it on screen"] = "在屏幕上显示",
    ["Sound when a fight starts"] = "进入战斗时播放声音",
    ["Warn you while your mana is low, so you can drink before the next fight."] = "法力值过低时提醒你在下次战斗前喝水。",
    ["How low your mana gets before you are warned."] = "法力值降到此比例时提醒。",
    ["Warn you while your health is low, so you can heal up before the next fight."] = "生命值过低时提醒你在下次战斗前恢复。",
    ["Health at or below"] = "生命值不高于",
    ["How low your health gets before you are warned."] = "生命值降到此比例时提醒。",
    ["Show an icon while you have no food buff."] = "缺少食物增益时显示图标。",
    ["Show an icon while your weapon has no oil and you carry a wizard or mana oil."] = "携带巫师之油或法力之油且武器未涂油时显示图标。",
    ["Warn on screen when your Soulstone on someone has 1 minute left."] = "你给他人绑定的灵魂石还剩 1 分钟时，在屏幕上提醒。",
    ["Play a sound with the Soulstone warning."] = "灵魂石即将失效时播放声音。",
    ["Smart group buff"] = "智能团队增益",
    ["Only with a tank"] = "仅有坦克时",
    ["Stack target"] = "目标层数",
    ["Theme"] = "样式",
    ["Side"] = "位置",
    ["Sound for each stack"] = "每层播放声音",
    ["Warn: Soulstone ending"] = "提醒：灵魂石即将失效",
    ["Low mana"] = "法力值过低",
    ["Low health"] = "生命值过低",
    -- Buff labels and their own tooltips (Buffs.lua).
    ["Arcane Intellect"] = "奥术智慧",
    ["Armor (Frost, Ice, or Mage Armor)"] = "护甲（霜甲术、冰甲术或法师护甲）",
    ["Dampen or Amplify Magic"] = "魔法抑制或魔法增效",
    ["Aspect"] = "守护",
    ["Pet"] = "宠物",
    ["Battle Shout"] = "战斗怒吼",
    ["Demon Armor"] = "恶魔护甲",
    ["Pet (your demon)"] = "宠物（你的恶魔）",
    ["Demonic Sacrifice"] = "恶魔牺牲",
    ["Soul Link"] = "灵魂链接",
    ["Mark of the Wild"] = "野性印记",
    ["Thorns"] = "荆棘术",
    ["Righteous Fury"] = "正义之怒",
    ["Power Word: Fortitude"] = "真言术：韧",
    ["Inner Fire"] = "心灵之火",
    ["Divine Spirit"] = "神圣之灵",
    ["Shadow Protection"] = "暗影防护",
    ["Warn: Righteous Fury on when not tanking"] = "提醒：非坦克时开着正义之怒",
    ["Warn: pet taunt on in a group"] = "提醒：小队中宠物嘲讽已开启",
    ["Sacrifice a demon to gain more power."] = "牺牲一个恶魔以获得更强的力量。",
    ["Show an icon while your demon is out and Soul Link is not up; click it to cast it."] =
        "你的恶魔在场且灵魂链接未生效时显示图标；点击施放。",

    -- Reagent labels (Consumables.lua).
    ["Arcane Brilliance"] = "奥术光辉",
    ["Arcane Powder"] = "魔粉",
    ["Infernal Stone"] = "地狱火石",
    ["Ritual of Doom"] = "末日仪式",
    ["Demonic Figurine"] = "恶魔雕像",
    ["Maple Seed"] = "枫树种子",
    ["Stranglethorn Seed"] = "荆棘谷种子",
    ["Ashwood Seed"] = "灰木种子",
    ["Hornbeam Seed"] = "鹅耳枥种子",
    ["Ironwood Seed"] = "铁木种子",
    ["Gift of the Wild"] = "野性赐福",
    ["Wild Berries"] = "野生浆果",
    ["Wild Thornroot"] = "野生荆棘根",

    -- Combo point note sets (ProcSpells.lua).
    ["Bassoon"] = "巴松管",
    ["Sax"] = "萨克斯",
    ["Same as Full"] = "与“满点”相同",

    -- Settings page (Options.lua).
    ["Dyre's Buff Reminders"] = "Dyre's Buff Reminders",
    ["The AddOn settings page is unavailable on this client. Use /dbr unlock, /dbr lock, and /dbr reset."] =
        "此客户端无法使用插件设置页。请使用 /dbr unlock、/dbr lock 和 /dbr reset。",
    ["Your class has no chime spells yet."] = "你的职业暂时没有冷却铃声法术。",
    ["Enable"] = "启用",
    ["Sound"] = "音效",
    ["Procs"] = "触发效果",
    ["Chimes"] = "冷却铃声",
    ["Reminders"] = "提醒",
    ["Cast Chimes"] = "施法铃声",
    ["Combo Point Chimes"] = "连击点铃声",
    ["Aspect bar"] = "守护栏",
    ["Demon bar"] = "恶魔栏",
    ["Consumables"] = "消耗品",
    ["Seal timer"] = "圣印计时",
    ["Warning messages"] = "警告消息",
    ["Show proc arcs with SpellActivationOverlay"] = "使用 SpellActivationOverlay 时也显示触发效果弧光",
    ["You also use SpellActivationOverlay, so only the sounds play; tick this to show the arcs too (after a /reload)."] =
        "你还使用了 SpellActivationOverlay，因此只会播放音效；勾选此项可同时显示弧光（重载后生效）。",
    ["Shows an arc and plays a chime when a proc makes an important spell or ability ready."] =
        "触发效果使重要法术或技能可用时，显示弧光并播放铃声。",
    ["Play a sound just before %s is ready again."] = "%s 即将再次就绪时播放音效。",
    ["The sound for %s; Text to Speech says what you set under Spoken text."] =
        "%s 的音效；文字转语音会朗读你在“朗读文本”中设置的内容。",
    ["Play a sound the moment %s appears on you."] = "%s 出现在你身上时立即播放音效。",
    ["Play a sound the moment %s becomes usable."] = "%s 变为可用时立即播放音效。",
    ["Greyed out: %s plays this sound now."] = "已灰显：现在由 %s 播放此音效。",
    ["The sound for %s."] = "%s 的音效。",
    ["Play a sound the moment a proc appears on you, such as Clearcasting."] =
        "触发效果出现在你身上时播放音效，例如节能施法。",
    [" Install Dyre's Sounds to hear them."] = " 安装 Dyre's Sounds 后才能听到。",
    ["Play a sound just after you cast %s."] = "施放 %s 后播放音效。",
    ["Play a sound just after you shift into %s."] = "变形为 %s 后播放音效。",
    ["The sound for %s; Text to Speech says \"%s\"."] = "%s 的音效；文字转语音会朗读“%s”。",
    ["Full"] = "满点",
    ["Spend"] = "消耗",
    ["Play a note for each combo point you earn, and a sound when you spend them."] =
        "每获得一个连击点播放一个音符，消耗连击点时播放音效。",
    ["Play a sound when you reach the most combo points."] = "达到最多连击点时播放音效。",
    ["Play a sound when you spend your combo points."] = "消耗连击点时播放音效。",
    ["Only when full"] = "仅满点时",
    ["Play only Full's sound (and Spend's), not a note for each point."] =
        "仅播放“满点”的音效（以及“消耗”），不为每个连击点播放音符。",
    ["Note set"] = "音符组",
    ["The notes played for each combo point."] = "每个连击点播放的音符。",
    ["Play a sound just after you cast a travel spell, Charge, and others, or shift into a Druid form."] =
        "施放旅行法术、冲锋等技能，或变形为德鲁伊形态后播放音效。",
    ["Spoken text"] = "朗读文本",
    ["What the voice says when this chime plays."] = "此铃声播放时语音朗读的内容。",
    ["Plays what the voice will say."] = "试听语音将要朗读的内容。",
    ["What each chime says when its sound is Text to Speech. Press Enter to keep an edit, Escape to undo it. "
        .. "Leave it empty to hear the spell's name and \"ready\"."] =
        "当铃声的音效为文字转语音时，每个铃声朗读的内容。按回车保存修改，按 Esc 撤销。留空则朗读法术名和“就绪”。",
    ["Play"] = "播放",
    ["Edit"] = "编辑",
    ["Choose what Text to Speech says for each chime."] = "选择每个铃声由文字转语音朗读的内容。",
    ["Play a sound just before your chosen spells are ready again."] =
        "你选择的法术即将再次就绪时播放音效。",
    ["Chime early (seconds)"] = "提前响铃（秒）",
    ["How long before a cooldown ends the chime plays."] = "冷却结束前多久播放铃声。",
    ["You can change the spoken text after combat."] = "战斗结束后才能修改朗读文本。",
    ["Reset size"] = "重置大小",
    ["Reminder icons"] = "提醒图标",
    ["Reminder icons: size"] = "提醒图标：大小",
    ["Reminder icons: opacity"] = "提醒图标：不透明度",
    ["The size of every reminder icon."] = "所有提醒图标的大小。",
    ["How solid every reminder icon is."] = "所有提醒图标的不透明度。",
    ["Put every reminder icon back to its default size."] = "把所有提醒图标恢复为默认大小。",
    ["Aspect reminder: size"] = "守护提醒：大小",
    ["Aspect reminder: opacity"] = "守护提醒：不透明度",
    ["Seal timer: size"] = "圣印计时：大小",
    ["Seal timer: opacity"] = "圣印计时：不透明度",
    ["Warning messages: size"] = "警告消息：大小",
    ["When the Aspect reminder shows: Normal (no aspect up, or Cheetah or Pack in combat), "
        .. "Speed-Running (Cheetah is fine in combat), or Disabled."] =
        "守护提醒的显示时机：普通（未开守护，或战斗中开着猎豹/豹群）、速跑（战斗中允许猎豹守护）或禁用。",
    ["Sound at combat start"] = "进入战斗时音效",
    ["Play a sound when combat starts with no aspect up, or with Cheetah or Pack up."] =
        "进入战斗时没有守护，或开着猎豹/豹群守护时播放音效。",
    ["The sound at combat start; Text to Speech says which aspect is up."] =
        "进入战斗时的音效；文字转语音会朗读当前守护。",
    ["Show a bar with a button for each aspect you know; click one to swap to it."] =
        "显示守护栏，每个已学会的守护一个按钮；点击即可切换。",
    ["Lay the aspect buttons out in a row or a column."] = "守护按钮横向排成一行或纵向排成一列。",
    ["Lay the demon buttons out in a row or a column."] = "恶魔按钮横向排成一行或纵向排成一列。",
    ["Stack the buttons top to bottom instead of left to right."] = "按钮自上而下排列，而不是从左到右。",
    ["Aspect bar: size"] = "守护栏：大小",
    ["Aspect bar: opacity"] = "守护栏：不透明度",
    ["Demon bar: size"] = "恶魔栏：大小",
    ["Demon bar: opacity"] = "恶魔栏：不透明度",
    ["Drain Life flash"] = "吸取生命闪烁",
    ["Flash the Drain Life icon while you channel it with your health high."] =
        "引导吸取生命且生命值较高时，让吸取生命图标闪烁。",
    ["Health at or above"] = "生命值不低于",
    ["The flash shows only while your health is at or above this."] = "仅当生命值不低于此值时显示闪烁。",
    ["Only when mana is low"] = "仅在法力低时",
    ["Flash only while your mana is also low."] = "仅在法力也较低时闪烁。",
    ["Mana at or below"] = "法力不高于",
    ["The flash shows only while your mana is at or below this."] = "仅当法力不高于此值时显示闪烁。",
    ["Drain Life flash: size"] = "吸取生命闪烁：大小",
    ["Drain Life flash: opacity"] = "吸取生命闪烁：不透明度",
    ["Show how many of %s's reagent you carry (%s)."] = "显示你携带的%s材料数量（%s）。",
    ["Warn at"] = "警告阈值",
    ["The %s reagent count that turns red and pulses."] = "%s材料数量低于此值时变红并闪烁。",
    ["Show how much ammo or reagents you have left."] = "显示剩余弹药或材料数量。",
    ["Ammo"] = "弹药",
    ["Show your equipped arrows or bullets and how many are left."] = "显示已装备的箭或子弹及其剩余数量。",
    ["The ammo count that turns red and pulses."] = "弹药数量低于此值时变红并闪烁。",
    ["Consumables: size"] = "消耗品：大小",
    ["Consumables: opacity"] = "消耗品：不透明度",
    ["Remind before it runs out (sec)"] = "结束前提醒（秒）",
    ["Show %s's icon this many seconds before it runs out."] = "在%s结束前这么多秒显示其图标。",
    ["Remind before a buff runs out"] = "增益结束前提醒",
    ["Warn when this share of a buff's time is left (10% of a 30-minute buff is 3 minutes)."] =
        "剩余时间占比低于此值时提醒（30 分钟增益的 10% 即 3 分钟）。",
    ["Visibility when not needed"] = "不需要时的可见度",
    ["How visible a buff with \"Show only when needed\" is while it is up; 0% hides it."] =
        "开启“仅在需要时显示”的增益在其生效期间的可见度；0% 表示隐藏。",
    ["Missing buff"] = "缺少增益",
    ["How a reminder shows that its buff is gone: Glow or Red border."] =
        "增益消失时提醒的显示方式：发光或红色边框。",
    ["Show an icon for each of your buffs while it is missing or about to run out."] =
        "你的增益缺失或即将结束时，为它显示图标。",
    ["%s: also your group"] = "%s：也包括你的小队",
    ["Show only when needed"] = "仅在需要时显示",
    ["Show %s's icon in full only while it is missing or about to run out."] =
        "仅在%s缺失或即将结束时完整显示其图标。",
    ["Show only in combat"] = "仅在战斗中显示",
    ["Show %s only in combat."] = "仅在战斗中显示%s。",
    ["Always show %s"] = "始终显示%s",
    ["Show %s even when you are not tanking."] = "即使你不是坦克也显示%s。",
    ["Show your seal and its time left; in combat with none up, click it to cast your last seal."] =
        "显示你的圣印及剩余时间；战斗中未开圣印时，点击施放上一个圣印。",
    ["Warn on screen while Righteous Fury is on in a group where you are not the tank."] =
        "在小队中你不是坦克却开着正义之怒时，在屏幕上警告。",
    ["Warn on screen while your pet's taunt is on autocast in a group where you are not the tank."] =
        "在小队中你不是坦克却让宠物自动施放嘲讽时，在屏幕上警告。",
    ["Greyed out: %s gives this warning now."] = "已灰显：现在由 %s 发出此警告。",
    ["The settings open out of combat. Type /dbr again when the fight is over."] =
        "设置只能在战斗外打开。战斗结束后再输入 /dbr。",

    -- Commands, login, and diagnostics (Core.lua, Commands.lua).
    ["  Ready. Type /dbr to open the settings."] = "  就绪。输入 /dbr 打开设置。",
    ["Dyre's Buff Reminders needs Dyre's Toolkit 2.0 or later: install or update it from CurseForge. "
        .. "DBR stays off until then."] =
        "Dyre's Buff Reminders 需要 Dyre's Toolkit 2.0 或更高版本：请从 CurseForge 安装或更新。在此之前 DBR 不会启用。",
    ["AddOn files are from different versions (missing Buffs.lua, Seals.lua, ChimeSpells.lua, or ProcSpells.lua). "
        .. "Reinstall every Dyre's Buff Reminders file, then restart the client."] =
        "插件文件版本不一致（缺少 Buffs.lua、Seals.lua、ChimeSpells.lua 或 ProcSpells.lua）。请重新安装 Dyre's Buff Reminders 的所有文件，然后重启客户端。",
    ["AddOn files are from different versions (missing %s). Reinstall every Dyre's Buff Reminders file, "
        .. "then restart the client."] =
        "插件文件版本不一致（缺少 %s）。请重新安装 Dyre's Buff Reminders 的所有文件，然后重启客户端。",
    ["This client lacks %s, which the buff reminders need. DBR stays off."] =
        "此客户端缺少 %s，增益提醒需要它。DBR 不会启用。",
    ["There are no buff reminders for your class yet."] = "你的职业暂时还没有增益提醒。",
    ["Another AddOn (%s) also uses %s. Use %s instead."] = "另一个插件（%s）也使用 %s。请改用 %s。",
    ["DBR's frames move back to their default places after combat."] = "战斗结束后，DBR 框体会移回默认位置。",
    ["DBR's frames moved back to their default places."] = "DBR 框体已移回默认位置。",
    ["Use /dbr (settings: Reminders, Consumables, Chimes, Procs, Cast Chimes, Combo Point Chimes), /dbr unlock, "
        .. "/dbr lock, /dbr reset, /dbr show <proc>, /dbr debug, or /dbr probe on|off."] =
        "使用 /dbr（设置：提醒、消耗品、冷却铃声、触发效果、施法铃声、连击点铃声）、/dbr unlock、/dbr lock、/dbr reset、/dbr show <触发>、/dbr debug，或 /dbr probe on|off。",
    ["Dyre's Buff Reminders is unavailable. Check the DBR login message."] =
        "Dyre's Buff Reminders 不可用。请查看 DBR 的登录消息。",
    ["Your class has no proc arcs to show."] = "你的职业没有可展示的触发弧线。",
    ["Showing a proc needs Dyre's Toolkit 2.24.0 or later."] = "展示触发效果需要 Dyre's Toolkit 2.24.0 或更高版本。",
    ["Proc preview off."] = "已关闭触发预览。",
    ["No proc called \"%s\". Yours: %s."] = "没有名为“%s”的触发。你的触发：%s。",
    ["%s is on screen. Type /dbr show to hide it; a fight hides it too."] =
        "%s 已显示在屏幕上。输入 /dbr show 可隐藏；进入战斗也会隐藏。",
    ["Not in combat."] = "战斗中无法显示。",
    ["probe on"] = "probe on",
    ["probe off"] = "probe off",

    -- Reminders at runtime.
    ["About to run out"] = "即将结束",
    ["Red border"] = "红色边框",
    ["Show only when needed"] = "仅在需要时显示",
    ["Opacity in combat"] = "战斗内不透明度",
    ["Mage Tools Forever"] = "Mage Tools Forever",
    ["Warlock Tools Forever"] = "Warlock Tools Forever",
    ["Copied your buff reminder settings from %s. Change them here, under Dyre's Buff Reminders."] =
        "已从 %s 复制你的增益提醒设置。请在此处的 Dyre's Buff Reminders 下修改。",
    ["Drag to move the demon bar."] = "拖动以移动恶魔栏。",
    ["You sacrificed this demon; summoning it again ends Demonic Sacrifice."] =
        "你牺牲了这个恶魔；再次召唤它会结束恶魔牺牲。",
    ["You summoned this demon last."] = "你上次召唤的就是这个恶魔。",
    ["Drag to move it."] = "拖动以移动。",
    ["Missing: %s"] = "缺少：%s",
    ["Running out: %s"] = "即将结束：%s",
    ["(leaves your form first)"] = "（会先取消你的形态）",
    ["It recasts the %s you used last. Cast a different %s to change it."] =
        "它会重新施放你上次使用的%s。施放其他%s即可更改。",
    ["No aspect is up."] = "没有开启守护。",
    ["%s is up: a problem in combat."] = "%s 已开启：战斗中会有问题。",
    ["Righteous Fury"] = "正义之怒",
    ["%s is on"] = "%s 已开启",
    ["You're not the tank. Turn it off."] = "你不是坦克。请关闭它。",
    ["Pet taunt on"] = "宠物嘲讽已开启",
    ["Your pet's taunt"] = "你宠物的嘲讽",
    ["%s is on autocast in a group. Turn it off."] = "%s 在小队中自动施放。请关闭它。",
    ["%s and %s are on autocast in a group. Turn it off."] = "%s 和 %s 在小队中自动施放。请关闭它们。",
    ["found(id=%s left=%s dur=%s)"] = "found(id=%s left=%s dur=%s)",

    -- Procs and chimes at runtime.
    ["Idées claires"] = "Idées claires",
    ["Copied your Nightfall sound setting from Warlock Tools Forever."] =
        "已从 Warlock Tools Forever 复制你的夜幕音效设置。",
    ["Copied your proc arcs and sounds from Dyre's Shields Up."] =
        "已从 Dyre's Shields Up 复制你的触发弧光与音效设置。",
    ["SpellActivationOverlay is loaded, so Dyre's proc arcs stay off; their sounds still play. "
        .. "To show both, turn on \"Show proc arcs with SpellActivationOverlay\" in /dbr (after a /reload)."] =
        "已加载 SpellActivationOverlay，因此 Dyre 的触发弧光保持关闭；音效仍会播放。若要同时显示，请在 /dbr 中开启“使用 SpellActivationOverlay 时也显示触发效果弧光”（重载后生效）。",
    [" also plays the Nightfall sound, so you may hear it twice. Turn off its Nightfall sound, or update it: "
        .. "get it from CurseForge."] =
        " 也会播放夜幕音效，因此你可能听到两次。请关闭它的夜幕音效，或从 CurseForge 更新它。",
    ["Get it from CurseForge."] = "请从 CurseForge 获取。",
    ["Install Dyre's Sounds to hear the cooldown chimes and proc sounds. Without it, DBR still times "
        .. "the chimes but plays nothing; the buff reminders work as usual."] =
        "安装 Dyre's Sounds 才能听到冷却铃声和触发音效。未安装时 DBR 仍会计算铃声时间但不会发声；增益提醒照常工作。",
    ["Update Dyre's Sounds to hear the cooldown chimes and proc sounds. This version is too old for DBR, "
        .. "so it plays nothing."] =
        "更新 Dyre's Sounds 才能听到冷却铃声和触发音效。当前版本对 DBR 来说太旧，因此不会发声。",
    ["%s is now part of Dyre's Buff Reminders. Remove its AddOn folder (DyresCooldownChimes); until then it "
        .. "plays your chimes and DBR plays none."] =
        "%s 现已并入 Dyre's Buff Reminders。请删除它的插件文件夹（DyresCooldownChimes）；在此之前它会播放你的铃声，DBR 不会播放。",
    ["%s also plays cooldown chimes, so you may hear some twice. Turn off its Cooldown chimes until its "
        .. "next update."] =
        "%s 也会播放冷却铃声，因此有些声音可能重复。请在其下次更新前关闭它的“冷却铃声”。",
    ["Copied your chime settings from %s. Change them here, under Dyre's Buff Reminders."] =
        "已从 %s 复制你的铃声设置。请在此处的 Dyre's Buff Reminders 下修改。",

    -- Consumables at runtime.
    ["You have ammunition in your inventory. Remember to equip your ammo."] =
        "你的背包里有弹药。记得装备弹药。",
    ["You do not have ammunition in your inventory. Remember to equip your ammo."] =
        "你的背包里没有弹药。记得准备并装备弹药。",
    ["Drag to move the Consumables bar."] = "拖动以移动消耗品栏。",
    ["%s left; warns at %s."] = "剩余 %s；低于 %s 时警告。",
    ["For %s (Rank %s)."] = "用于%s（等级 %s）。",
    ["(not cached)"] = "（未缓存）",
    ["(not cached, loading)"] = "（未缓存，加载中）",

    -- Seals and aspects at runtime.
    ["Seal of"] = "圣印：",
    ["the Crusader"] = "十字军",
    ["No seal"] = "无圣印",
    ["Click: %s"] = "点击：%s",
    ["Drag to move it."] = "拖动以移动。",
    ["The seal timer stays off: this client lacks Blizzard's aura container and aura reads."] =
        "圣印计时不会启用：此客户端缺少暴雪的光环容器和光环读取接口。",
    ["Drag to move the aspect bar."] = "拖动以移动守护栏。",
    ["It is up now."] = "当前已开启。",
    ["Click: cast %s. A click never turns an aspect off."] = "点击：施放%s。点击不会关闭守护。",
    ["Drag to move the aspect bar."] = "拖动以移动守护栏。",

    -- Aura engine.
    ["This client lacks Blizzard's aura container and aura reads, so the buff reminders stay off."] =
        "此客户端缺少暴雪的光环容器和光环读取接口，因此增益提醒不会启用。",

    -- Settings and runtime strings added with 1.17.0's full localization.
    [" and "] = "和",
    [" reagent"] = "材料",
    ["you"] = "你",
    ["on %s"] = "（目标：%s）",
    ["%s: on %s"] = "%s：监视 %s",
    ["Click: %s."] = "点击：%s。",
    ["Click: %s%s%s."] = "点击：%s%s%s。",
    ["%s ready"] = "%s已就绪",
    ["%s is up"] = "%s已开启",
    ["No aspect up"] = "没有守护",
    ["Normal"] = "普通",
    ["Speed-Running"] = "赶路模式",
    ["Disabled"] = "禁用",
    ["Glow"] = "发光",
    ["Demon"] = "恶魔",
    ["Vertical"] = "纵向",
    ["Spent"] = "已消耗",
    ["Point"] = "连击点",
    ["Running low."] = "数量偏低。",
    ["Bullets"] = "子弹",
    ["Arrows"] = "箭矢",
    ["party or raid member who uses mana"] = "使用法力的小队或团队成员",
    ["party or raid member"] = "小队或团队成员",
    ["Your proc arc choice applies after a /reload."] = "触发弧光设置将在 /reload 后生效。",
    ["Copied your chime settings from %s."] = "已从 %s 复制你的铃声设置。",

    -- Proc and cast labels, tooltips, and speech.
    ["Clearcasting|mage"] = "节能施法",
    ["Clearcasting|shaman"] = "节能施法",
    ["Clearcasting|druid"] = "清晰预兆",
    ["Nature's Grace"] = "自然之赐",
    ["Flurry"] = "乱舞",
    ["Overpower"] = "压制",
    ["Revenge"] = "复仇",
    ["Mongoose Bite"] = "猫鼬撕咬",
    ["Counterattack"] = "反击",
    ["Riposte"] = "还击",
    ["Quick Shots"] = "快速射击",
    ["Quick Strikes"] = "快速打击",
    ["Your ranged attacks are 30% faster."] = "你的远程攻击速度提高 30%。",
    ["Your melee attacks are 30% faster."] = "你的近战攻击速度提高 30%。",
    ["Deadly Aspects: your ranged attacks are 30% faster."] = "致命守护：你的远程攻击速度提高 30%。",
    ["Deadly Aspects: your melee attacks are 30% faster."] = "致命守护：你的近战攻击速度提高 30%。",
    ["Missile Barrage"] = "飞弹速射",
    ["Fingers of Frost"] = "寒冰指",
    ["Nightfall"] = "夜幕",
    ["Decimation"] = "毁灭",
    ["Arcane Concentration: your next damage spell costs no mana."] =
        "奥术专注：你的下一个伤害法术不消耗法力。",
    ["Elemental Focus: your next damage spell costs no mana."] =
        "元素专注：你的下一个伤害法术不消耗法力。",
    ["Omen of Clarity: your next damage or healing spell or offensive ability costs nothing."] =
        "清晰预兆：你的下一个伤害或治疗法术、或进攻技能不消耗资源。",
    ["Nightfall gives you Shadow Trance: your next Shadow Bolt is instant."] =
        "夜幕使你获得暗影冥思：你的下一个暗影箭瞬发。",
    ["Your next damage spell costs no mana."] = "你的下一个伤害法术不消耗法力。",
    ["Your next damage or healing spell or offensive ability costs nothing."] =
        "你的下一个伤害或治疗法术或进攻技能不消耗资源。",
    ["Your next spell casts faster."] = "你的下一个法术施法更快。",
    ["Your next three swings are faster."] = "你的接下来三次挥击更快。",
    ["Shadow Trance: your next Shadow Bolt is instant."] = "暗影冥思：你的下一个暗影箭瞬发。",
    ["Soul Fire casts faster and costs no Soul Shard for 10 seconds."] =
        "灵魂之火施法更快，并在 10 秒内不消耗灵魂碎片。",
    ["After your target dodges; dimmed while you lack the rage."] = "目标闪避后可用；怒气不足时变暗。",
    ["After your target dodges; dimmed while you lack the mana."] = "目标闪避后可用；法力不足时变暗。",
    ["After you parry; dimmed while you lack the mana."] = "招架后可用；法力不足时变暗。",
    ["After you parry; dimmed while you lack the energy."] = "招架后可用；能量不足时变暗。",
    ["After you block, dodge, or parry; dimmed while you lack the rage."] =
        "格挡、闪避或招架后可用；怒气不足时变暗。",
    ["The %s look is on screen. Type /dbr show to hide it; a fight hides it too."] =
        "%s外观已显示在屏幕上。输入 /dbr show 隐藏；进入战斗也会隐藏。",
    [" Looks: %s."] = " 外观：%s。",
    ["Arcane"] = "奥术",
    ["Fire"] = "火焰",
    ["Frost"] = "冰霜",
    ["Shadow"] = "暗影",
    ["Steel"] = "钢铁",
    ["Nature"] = "自然",
    ["\n\nA macro that catches it, also during a cast:\n"] = "\n\n可在施法途中抓住它的宏：\n",
    ["\n\nWith two charges up, both arcs show; when you use one, the right arc goes."] =
        "\n\n两层充能都在时两侧弧光都会显示；用掉一层后右侧弧光消失。",
    ["Arcane Missiles"] = "奥术飞弹",
    ["Travel Form"] = "旅行形态",
    ["Bear Form (and Dire Bear)"] = "熊形态（及巨熊形态）",
    ["Cat Form"] = "猫形态",
    ["Aquatic Form"] = "水栖形态",
    ["Moonkin Form"] = "枭兽形态",
    ["Dash"] = "急奔",
    ["Feral Charge"] = "野性冲锋",
    ["Enrage"] = "激怒",
    ["Demoralizing Roar"] = "挫志咆哮",
    ["Challenging Roar"] = "挑战咆哮",
    ["Bash"] = "重击",
    ["Frenzied Regeneration"] = "狂暴回复",
    ["Aspect of the Cheetah"] = "猎豹守护",
    ["Aspect of the Pack"] = "豹群守护",
    ["Sprint"] = "疾跑",
    ["Charge"] = "冲锋",
    ["Intercept"] = "拦截",
    ["Execute"] = "斩杀",
    ["Whirlwind"] = "旋风斩",
    ["Demoralizing Shout"] = "挫志怒吼",
    ["Challenging Shout"] = "挑战怒吼",
    ["Intimidating Shout"] = "破胆怒吼",
    ["Taunt"] = "嘲讽",
    ["Rend"] = "撕裂",
    ["Intervene"] = "援护",
    ["Commanding Shout"] = "命令怒吼",
    ["Victory Rush"] = "胜利冲锋",
    ["Meep meep"] = "哔哔",
    ["Rawr"] = "嗷",
    ["Meow"] = "喵",
    ["Splash"] = "哗啦",
    ["Hoot hoot"] = "咕咕",

    -- Reagents and reminder tooltips at runtime.
    ["Inferno"] = "地狱火",
    ["Rebirth"] = "复生",
    ["Also remind you when a %s lacks %s."] = "当%s缺少%s时也会提醒你。",
    ["Show an icon while %s is missing or about to run out; click it to cast it."] =
        "%s缺失或即将结束时显示图标；点击即可施放。",
    ["Show an icon while %s is missing on you, or on your group's tank; click it to cast it."] =
        "当%s在你身上或小队坦克身上缺失时显示图标；点击即可施放。",
    ["Stack the demon buttons top to bottom instead of left to right."] =
        "恶魔按钮自上而下排列，而不是从左到右。",

    -- Added with 1.19.0: aspect bar Show row, Consumables Only when low, Imp Fire Shield.
    ["Show the bar all the time, or only while no aspect is up. In combat it always shows."] =
        "始终显示守护栏，或仅在没有守护时显示。战斗中始终显示。",
    ["Only when no aspect is up"] = "仅在没有守护时",
    ["Show"] = "显示",
    ["Always"] = "始终",
    ["When missing"] = "缺失时",
    ["Only when low"] = "仅数量低时",
    ["Show an icon only when you are down to its Warn at or fewer."] =
        "仅在数量降至警告值或更低时显示图标。",
    ["Fire Shield"] = "火焰之盾",
}

local chinese = GetLocale() == "zhCN"
function DBR.T(text, context)
    if not chinese then return text end
    if type(text) ~= "string" or text == "" then
        return text
    end
    if type(context) == "string" then
        local keyed = zhText[text .. "|" .. context]
        if keyed then
            return keyed
        end
    end
    return zhText[text] or text
end

-- A spell's name as this client spells it (zhCN here), else the English label
-- the data gives. Chime, cast, and proc names are client spells, so their
-- official name wins; buff reminders keep their own label (some cover several
-- spells) and are translated in zhText above.
function DBR.EntryName(entry)
    if type(entry) ~= "table" then
        return DBR.T(tostring(entry or ""))
    end
    local id = entry.spell or entry.reactive
    if type(id) ~= "number" and type(entry.spells) == "table" then
        id = entry.spells[1]
    end
    if type(id) == "number" and type(C_Spell) == "table" and type(C_Spell.GetSpellName) == "function" then
        local name = C_Spell.GetSpellName(id)
        if type(name) == "string" and name ~= "" and not (issecretvalue and issecretvalue(name)) then
            return name
        end
    end
    return DBR.T(entry.label or "")
end
