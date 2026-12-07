-- The example plugin in examples/mark-npcs, run against the fake client the way a dependent would test it.
-- Note: the example defines the global PluginShutdown, which replaces MenuKit's own in this one Lua state.
local FakeMenuKit = require("fake_menukit")
local T = {}

local function dummyMenu(Fake)
    return Fake.menu({ Fake.cancel(), Fake.walk{ x = 3315, z = 10147 }, Fake.npc{ name = "Training dummy", uid = 7, level = 1 } })
end

local function has(list, text)
    for _, v in ipairs(list) do
        if v == text then return true end
    end
    return false
end

function T.test_mark_unmark_and_shutdown()
    local mk, Fake = FakeMenuKit.load(".")
    menukit = mk
    dofile("examples/mark-npcs/main.lua")

    -- Without Shift the entry is not offered.
    assert(not has(Fake.labels(Fake.rightClick(dummyMenu(Fake))), "Mark Training dummy"))

    Fake.keys{ shift = true }
    local m = Fake.rightClick(dummyMenu(Fake))
    assert(has(Fake.labels(m), "Mark Training dummy"))
    Fake.click(m, "Mark Training dummy")
    assert(has(Fake.logs, "You chose Mark on Training dummy"))

    m = Fake.rightClick(dummyMenu(Fake))
    assert(has(Fake.labels(m), "Unmark Training dummy"))
    assert(not has(Fake.labels(m), "Mark Training dummy"))

    PluginShutdown()
    local l = Fake.labels(Fake.rightClick(dummyMenu(Fake)))
    assert(not has(l, "Mark Training dummy") and not has(l, "Unmark Training dummy"))
    menukit = nil
end

return T
