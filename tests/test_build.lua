local FakeMenuKit = require("fake_menukit")
local unpack = table.unpack or unpack
local noop = function() end
local mk, Fake
local T = {}
local tests = {}

local function dummyMenu(extra)
    local e = { Fake.cancel(), Fake.npc{ name = "Training dummy", uid = 7, level = 1, verb = "Examine" }, Fake.walk{ x = 3315, z = 10147 }, Fake.npc{ name = "Training dummy", uid = 7, level = 1 } }
    for _, x in ipairs(extra or {}) do table.insert(e, 2, x) end
    return Fake.menu(e)
end

function tests.test_quick_start_entry_and_action()
    local got
    mk.For("p"):Add({ id = "mark", on = "npc", label = "Mark", action = function(t) got = t end })
    local m = Fake.rightClick(dummyMenu())
    local l = Fake.labels(m)
    assert(l[#l - 1] == "Mark Training dummy" and l[#l] == "Cancel")
    Fake.click(m, "Mark Training dummy")
    assert(got.uid == 7 and got.name == "Training dummy")
end
function tests.test_order_by_plugin_name_then_registration()
    mk.For("zeta"):Add({ id = "z", on = "tile", label = "Z", action = noop })
    local a = mk.For("alpha"); a:Add({ id = "a1", on = "tile", label = "A1", action = noop }); a:Add({ id = "a2", on = "tile", label = "A2", action = noop })
    local l = Fake.labels(Fake.rightClick(dummyMenu()))
    assert(table.concat({ l[#l - 3], l[#l - 2], l[#l - 1] }, "|") == "A1|A2|Z")
end
function tests.test_keys_gate_and_idle_menu_is_not_read()
    mk.For("p"):Add({ id = "s", on = "npc", label = "S", keys = "shift", action = noop })
    local Targets, scans = require("menukit/targets"), 0
    local scan = Targets.Scan
    Targets.Scan = function(...) scans = scans + 1 return scan(...) end -- build.lua must call Targets.Scan through the module table
    Fake.rightClick(dummyMenu())
    assert(scans == 0)
    Fake.keys{ shift = true }
    assert(Fake.labels(Fake.rightClick(dummyMenu()))[4] == "S Training dummy")
end
function tests.test_crowd_cap_and_per_name()
    local crowd = { Fake.cancel() }
    for uid = 1, 5 do crowd[#crowd + 1] = Fake.npc{ name = "Goblin", uid = uid } end
    local h = mk.For("p")
    h:Add({ id = "each", on = "npc", label = "Each", subject = false, action = noop })
    h:Add({ id = "names", on = "npc", label = "Name", per = "name", action = noop })
    local l = Fake.labels(Fake.rightClick(Fake.menu(crowd)))
    local each, names = 0, 0
    for _, s in ipairs(l) do if s == "Each" then each = each + 1 elseif s == "Name Goblin" then names = names + 1 end end
    assert(each == 3 and names == 1)
end
function tests.test_error_isolation()
    local h = mk.For("bad")
    h:Add({ id = "w", on = "npc", label = "W", when = function() error("boom") end, action = noop })
    h:Add({ id = "a", on = "npc", label = "A", action = function() error("boom") end })
    mk.For("good"):Add({ id = "g", on = "npc", label = "G", action = noop })
    local m = Fake.rightClick(dummyMenu())
    Fake.click(m, "A Training dummy")
    local l = table.concat(Fake.labels(Fake.rightClick(dummyMenu())), "|")
    assert(l:find("G Training dummy", 1, true) and not l:find("A Training dummy", 1, true)) -- action: off after 1
    Fake.rightClick(dummyMenu()) -- when: 3rd error now
    local p = mk.Problems()
    assert(#p == 2 and p[1].where == "action" and p[1].disabled and p[2].where == "when" and p[2].count == 3 and p[2].disabled)
end
function tests.test_label_empty_or_wrong_type() -- Review Focus 3
    local h = mk.For("p")
    h:Add({ id = "e", on = "npc", label = function() return "" end, action = noop })
    h:Add({ id = "n", on = "npc", label = function() return 42 end, action = noop })
    assert(#Fake.labels(Fake.rightClick(dummyMenu())) == 4) -- the 4 game entries, nothing added
    assert(mk.Problems()[1].id == "n" and mk.Problems()[1].where == "label")
end
function tests.test_identical_labels_run_own_action() -- Review Focus 1
    local ran = {}
    mk.For("a"):Add({ id = "m", on = "npc", label = "Mark", action = function() ran[#ran + 1] = "a" end })
    mk.For("b"):Add({ id = "m", on = "npc", label = "Mark", action = function() ran[#ran + 1] = "b" end })
    local m = Fake.rightClick(dummyMenu())
    for i = #m.entries, 1, -1 do local e = m.entries[i]; if (e.overrideText or ""):gsub("<[^>]*>", "") == "Mark Training dummy" then e.fn(unpack(e.args)) end end
    assert(table.concat(ran, ",") == "a,b")
end
function tests.test_changes_during_build_apply_next_time() -- Review Focus 4
    local h = mk.For("a")
    h:Add({ id = "x", on = "npc", label = "X", when = function() mk.For("a"); return true end, action = noop })
    mk.For("b"):Add({ id = "y", on = "npc", label = "Y", action = noop })
    local l = table.concat(Fake.labels(Fake.rightClick(dummyMenu())), "|")
    assert(l:find("X Training dummy", 1, true) and l:find("Y Training dummy", 1, true))
    l = table.concat(Fake.labels(Fake.rightClick(dummyMenu())), "|")
    assert(not l:find("X Training dummy", 1, true) and l:find("Y Training dummy", 1, true))
end
function tests.test_on_build_and_find_npc()
    local tile
    mk.For("p"):OnBuild(function(b) local t = b:Target("tile"); b:Add("Customise tile", function(x) tile = x end, t) end)
    local m = Fake.rightClick(dummyMenu())
    Fake.click(m, "Customise tile")
    assert(tile.x == 3315)
    assert(mk.FindNPC({ kind = "npc", uid = 7 }).displayName == "Training dummy")
    assert(mk.FindNPC({ kind = "npc", uid = 99 }) == nil and mk.FindNPC({ kind = "tile" }) == nil)
end

function tests.test_unprintable_error_does_not_stop_later_plugins()
    local bad = setmetatable({}, { __tostring = function() error("nope") end })
    mk.For("a"):Add({ id = "w", on = "npc", label = "W", when = function() error(bad) end, action = noop })
    mk.For("b"):Add({ id = "y", on = "npc", label = "Y", action = noop })
    for _ = 1, 3 do
        assert(table.concat(Fake.labels(Fake.rightClick(dummyMenu())), "|"):find("Y Training dummy", 1, true))
    end
    local p = mk.Problems()
    assert(#p == 1 and p[1].owner == "a" and p[1].disabled and p[1].count == 3)
    assert(table.concat(Fake.labels(Fake.rightClick(dummyMenu())), "|"):find("Y Training dummy", 1, true))
end
function tests.test_on_build_set_mid_build_applies_next_time()
    local h = mk.For("a")
    local ran = 0
    h:Add({ id = "x", on = "npc", label = "X", when = function() h:OnBuild(function() ran = ran + 1 end); return true end, action = noop })
    Fake.rightClick(dummyMenu())
    assert(ran == 0)
    Fake.rightClick(dummyMenu())
    assert(ran == 1)
end

for name, fn in pairs(tests) do
    T[name] = function()
        mk, Fake = FakeMenuKit.load(".")
        fn()
    end
end
return T
