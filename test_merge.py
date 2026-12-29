"""Run from the repository root using Python with lupa installed."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

for locale in ('zhCN','enUS'):
    lua=LuaRuntime()
    lua.globals().locale=locale
    lua.execute("""
    function GetLocale() return locale end
    function UnitName() return "小巫","星" end
    function UnitClass() return "术士","WARLOCK" end
    function time() return 100 end
    function CreateFrame()
        return setmetatable({},{__index=function() return function() end end})
    end
    C_Spell={GetSpellName=function() return "灵魂石" end}
    SlashCmdList={}
    """)
    for toc in sorted(Path('.').glob('*/*.toc')):
        module=lua.table()
        lua.globals()[toc.stem+'Test']=module
        for entry in toc.read_text().splitlines():
            if not entry or entry.startswith('#'): continue
            path=toc.parent/entry.replace('\\','/')
            assert path.exists(),path
            if path.suffix!='.lua': continue
            chunk=lua.compile(path.read_text(),name=str(path))
            if toc.stem in ('DyresBuffReminders','WarlockToolsForever'):
                chunk(toc.stem,module)
    lua.execute("""
    local w=WarlockToolsForeverTest
    local b=DyresBuffRemindersTest
    assert(w.T("Consumables")== (locale=="zhCN" and "消耗品" or "Consumables"))
    assert(b.T("Low health")== (locale=="zhCN" and "生命值过低" or "Low health"))
    assert(w.SanitizeShardLimit(201)==200)
    w.db={stones={}}
    w.StartStoneStatus()
    local function cast(target)
        w.OnStoneCast("UNIT_SPELLCAST_SENT","player",target,"cast",20707)
        w.OnStoneCast("UNIT_SPELLCAST_SUCCEEDED","player","cast",20707)
        return w.db.stones.soulstone
    end
    assert(cast("小巫-星").name=="you")
    local other=cast("队友")
    assert(other.name=="队友" and other.ends==7300)
    assert(cast("小巫-星")==other)
    """)
    print(locale,'OK')
