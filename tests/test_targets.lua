local FakeMenuKit = require("fake_menukit")
local T = {}
function T.test_npc_fields_and_clean_name()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    local t = Targets.FromEntry(Fake.npc{ name = "Training dummy", uid = 90663, configID = 16027, x = 3315, z = 10147, level = 1 })
    assert(t.kind == "npc" and t.name == "Training dummy" and t.uid == 90663 and t.configID == 16027)
    assert(t.x == 3315 and t.z == 10147 and t.rawName:find("<col=ffff00>", 1, true))
end
function T.test_each_kind()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    assert(Targets.FromEntry(Fake.loc{ name = "Statue of War", configID = 114916, x = 3321, z = 10142 }).kind == "scenery")
    assert(Targets.FromEntry(Fake.walk{ x = 3316, z = 10144 }).x == 3316)
    local item = Targets.FromEntry(Fake.item{ name = "Adrenaline renewal potion (3)", itemID = 49081, interfaceID = 1473, staticID = 5, dynamicID = 3 })
    assert(item.kind == "item" and item.itemID == 49081 and item.dynamicID == 3)
    assert(Targets.FromEntry(Fake.component{ text = "Close", interfaceID = 1477, staticID = 9 }).kind == "component")
    assert(Targets.FromEntry(Fake.self{ name = "Me" }) == nil)
    assert(Targets.FromEntry(Fake.cancel()) == nil and Targets.FromEntry(Fake.pluginEntry("X")) == nil)
end
function T.test_ground_item_player_and_keys()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    local g = Targets.FromEntry(Fake.grounditem{ name = "Bones", itemID = 526, x = 7, z = 8 })
    assert(g.kind == "grounditem" and g.itemID == 526 and g.x == 7 and g.z == 8)
    assert(Targets.Key(g) == "grounditem:526:7:8")
    local p = Targets.FromEntry(Fake.player{ name = "Bob", uid = 12 })
    assert(p.kind == "player" and p.uid == 12 and Targets.Key(p) == "player:12")
    local s = Targets.FromEntry(Fake.loc{ name = "Tree", configID = 5, x = 1, z = 2 })
    assert(Targets.Key(s) == "scenery:5:1:2")
    local c = Targets.FromEntry(Fake.component{ text = "<col=ff0000>Close", interfaceID = 1, staticID = 2 })
    assert(c.text == "Close" and Targets.Key(c) == "component:1:2:nil:nil")
    assert(Targets.Key(Targets.FromEntry(Fake.walk{ x = 1, z = 2 })) == "tile")
end
function T.test_scan_order_dedupe_and_any()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    local g1 = Fake.npc{ name = "Goblin", uid = 1 }
    local g1b = Fake.npc{ name = "Goblin", uid = 1, verb = "Examine" }
    local g2 = Fake.npc{ name = "Goblin", uid = 2 }
    -- API order: bottom first. Visible top is the last element.
    local scan = Targets.Scan({ Fake.cancel(), g2, Fake.walk{ x = 5, z = 6 }, g1b, g1 })
    assert(#scan.byKind.npc == 2 and scan.byKind.npc[1].uid == 1)
    assert(#scan.list == 3 and scan.list[#scan.list].kind == "tile" and scan.any.uid == 1)
    assert(Targets.Scan({ Fake.cancel() }).any.kind == "none")
    assert(Targets.Scan({ Fake.walk{ x = 1, z = 2 } }).any.kind == "tile")
end
function T.test_item_entry_also_a_component()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    local scan = Targets.Scan({ Fake.item{ name = "Potion", itemID = 9, interfaceID = 1473, staticID = 5, dynamicID = 2 } })
    assert(#scan.byKind.item == 1 and #scan.byKind.component == 1)
    assert(scan.byKind.component[1].itemID == 9 and scan.list[1].kind == "item" and #scan.list == 1)
end
function T.test_unreadable_entries_skipped() -- Review Focus 2
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    local dead = Fake.npc{ name = "Gone", uid = 9 }; dead.npcData.entity.isValid = false
    local noData = Fake.npc{ name = "X", uid = 3 }; noData.npcData = nil
    local throws = setmetatable({}, { __index = function() error("dead userdata") end })
    local scan = Targets.Scan({ Fake.cancel(), throws, noData, dead, Fake.npc{ name = "Ok", uid = 4 } })
    assert(#scan.byKind.npc == 1 and scan.byKind.npc[1].name == "Ok")
end
function T.test_none_and_copy()
    local mk, Fake = FakeMenuKit.load(".")
    local Targets = require("menukit/targets")
    assert(Targets.None().kind == "none")
    local a = { kind = "npc", uid = 1 }
    local b = Targets.Copy(a); b.uid = 2
    assert(a.uid == 1 and b.kind == "npc")
end
return T
