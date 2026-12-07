local FakeMenuKit = require("fake_menukit")
---@diagnostic disable-next-line: deprecated -- plain `unpack` is the Lua 5.1 fallback; table.unpack is used when present
local unpack = table.unpack or unpack
local noop = function() end
local mk, Fake
local T = {}
local tests = {}

function tests.test_open_targets_topmost_first_tile_last()
    local got
    mk.For("p"):OnOpen(function(list) got = list end)
    Fake.rightClick(Fake.menu({ Fake.cancel(), Fake.loc{ name = "Dead tree", configID = 114738, x = 1, z = 2 }, Fake.walk{ x = 1, z = 2 }, Fake.npc{ name = "Dummy", uid = 7 } }))
    assert(got[1].kind == "npc" and got[2].kind == "scenery" and got[3].kind == "tile" and #got == 3)
end
function tests.test_each_handler_gets_own_copy()
    local a, b
    mk.For("a"):OnOpen(function(l) a = l; l[1].name = "changed" end)
    mk.For("b"):OnOpen(function(l) b = l end)
    Fake.rightClick(Fake.menu({ Fake.cancel(), Fake.npc{ name = "Dummy", uid = 7 } }))
    assert(a[1].name == "changed" and b[1].name == "Dummy")
end
function tests.test_select_game_entry_and_left_click()
    local seen = {}
    mk.For("p"):OnSelect(function(t, verb) seen[#seen + 1] = verb .. ":" .. t.kind end)
    local npc = Fake.npc{ name = "Dummy", uid = 7 }
    Fake.leftClick(npc)
    assert(seen[1] == "Attack:npc")
end
function tests.test_select_own_entry_once_and_spurious_cancel_dropped()
    local seen = {}
    local h = mk.For("p")
    h:Add({ id = "m", on = "npc", label = "Mark", action = noop })
    h:OnSelect(function(t, verb) seen[#seen + 1] = verb .. ":" .. t.kind end)
    local m = Fake.rightClick(Fake.menu({ Fake.cancel(), Fake.npc{ name = "Dummy", uid = 7 } }))
    Fake.click(m, "Mark Dummy")
    assert(#seen == 1 and seen[1] == "Mark:npc")
    m = Fake.rightClick(Fake.menu({ Fake.cancel(), Fake.npc{ name = "Dummy", uid = 7 } }))
    Fake.click(m, "Cancel") -- a real Cancel click still arrives
    assert(seen[2] == "Cancel:none")
end
function tests.test_close_and_subscription_only_while_needed()
    local closed = 0
    local h = mk.For("p")
    h:OnClose(function() closed = closed + 1 end)
    local m = Fake.rightClick(Fake.menu({ Fake.cancel() }))
    Fake.click(m, "Cancel")
    assert(closed == 1)
    h:OnClose(nil)
    assert(Fake.subscribed("MiniMenuClosed", "menukit") == false)
end
function tests.test_failing_handler_switched_off_after_three()
    local calls = 0
    mk.For("p"):OnSelect(function() calls = calls + 1; error("boom") end)
    for _ = 1, 5 do Fake.leftClick(Fake.npc{ name = "Dummy", uid = 7 }) end
    assert(calls == 3)
    assert(Fake.subscribed("MiniMenuEntrySelected", "menukit") == false)
end
function tests.test_shutdown_unsubscribes()
    mk.For("p"):OnOpen(noop)
    assert(Fake.subscribed("MiniMenuOpened", "menukit"))
    PluginShutdown()
    assert(not Fake.subscribed("MiniMenuOpened", "menukit"))
end

-- Two same-named NPCs give two lines with the same text. Choosing either must report the
-- target that line's action received, not the first record with that text.
function tests.test_select_same_text_reports_the_clicked_entry()
    local acted, selected = {}, {}
    local h = mk.For("p")
    h:Add({ id = "m", on = "npc", label = "Mark", action = function(t) acted[#acted + 1] = t.uid end })
    h:OnSelect(function(t) selected[#selected + 1] = t.uid end)
    local m = Fake.rightClick(Fake.menu({ Fake.cancel(), Fake.npc{ name = "Goblin", uid = 2 }, Fake.npc{ name = "Goblin", uid = 1 } }))
    -- Fake.click takes the topmost match; choose each line by hand, lowest first, the way the client does
    -- (action first, then the Selected event, then the extra Cancel).
    local lines = {}
    for i, e in ipairs(m.entries) do
        if e.overrideText == "Mark <col=ffff00>Goblin</col>" then lines[#lines + 1] = i end
    end
    assert(#lines == 2)
    for _, i in ipairs(lines) do
        local e = m.entries[i]
        e.fn(unpack(e.args))
        Fake.fire("MiniMenuEntrySelected", { entry = e })
        Fake.fire("MiniMenuEntrySelected", { entry = m.entries[1] }) -- the client's extra Cancel
    end
    assert(#acted == 2 and acted[1] ~= acted[2])
    assert(#selected == 2 and selected[1] == acted[1] and selected[2] == acted[2])
end

for name, fn in pairs(tests) do
    T[name] = function()
        mk, Fake = FakeMenuKit.load(".")
        fn()
    end
end
return T
