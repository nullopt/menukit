local FakeMenuKit = require("fake_menukit")
local T = {}
local function noop() end
local function setup()
    local _, Fake = FakeMenuKit.load(".")
    return Fake, require("menukit/place")
end
local function base(Fake)
    return { Fake.cancel(), Fake.npc{ name = "Dummy", uid = 1, verb = "Examine" }, Fake.walk{ x = 1, z = 1 }, Fake.npc{ name = "Dummy", uid = 1 } }
end
local POSITIONS = { "bottom", "aboveCancel", "top" }

function T.test_above_cancel_in_order()
    for _, at in ipairs(POSITIONS) do
        local Fake, Place = setup()
        local m = Fake.menu(base(Fake), { addAt = at })
        local s = Place.Begin(m)
        assert(s:Add("A1", noop) and s:Add("A2", noop) and s:Add("B1", noop))
        assert(table.concat(Fake.labels(m), "|") == "Attack Dummy|Walk here|Examine Dummy|A1|A2|B1|Cancel", at)
    end
end
function T.test_identical_labels_each_placed() -- Review Focus 1
    for _, at in ipairs(POSITIONS) do
        local Fake, Place = setup()
        local m = Fake.menu(base(Fake), { addAt = at })
        local s = Place.Begin(m)
        assert(s:Add("Mark Goblin", noop) and s:Add("Mark Goblin", noop))
        local l = Fake.labels(m)
        assert(l[#l] == "Cancel" and l[#l - 1] == "Mark Goblin" and l[#l - 2] == "Mark Goblin", at)
        assert(#l == 6, at)
    end
end
function T.test_cancel_on_top_stays_top() -- Review Focus 5
    for _, at in ipairs(POSITIONS) do
        local Fake, Place = setup()
        local m = Fake.menu({ Fake.walk{ x = 1, z = 1 }, Fake.cancel() }, { addAt = at })
        local s = Place.Begin(m)
        assert(s:Add("X", noop) and s:Add("Y", noop))
        local l = Fake.labels(m)
        assert(l[1] == "Cancel" and #l == 4, at)
    end
end
function T.test_no_cancel_never_top() -- Review Focus 5
    for _, at in ipairs(POSITIONS) do
        local Fake, Place = setup()
        local m = Fake.menu({ Fake.walk{ x = 1, z = 1 }, Fake.npc{ name = "D", uid = 1 } }, { addAt = at })
        local s = Place.Begin(m)
        assert(s:Add("X", noop) and s:Add("Y", noop))
        assert(Fake.labels(m)[1] == "Attack D", at)
    end
end
function T.test_never_moves_foreign_entries()
    for _, at in ipairs(POSITIONS) do
        local Fake, Place = setup()
        local m = Fake.menu(base(Fake), { addAt = at })
        m:Add("Outsider", noop) -- another plugin, before MenuKit's pass
        Place.Begin(m):Add("Mine", noop)
        local l = Fake.labels(m)
        -- Mine sits directly above Cancel; the outsider keeps its own side of Cancel.
        local pos = {}
        for i, text in ipairs(l) do pos[text] = i end
        assert(pos.Mine == pos.Cancel - 1, at)
        if at == "bottom" then assert(l[#l] == "Outsider", at) else assert(pos.Outsider < pos.Mine, at) end
    end
end
function T.test_returns_false_when_nothing_added()
    local Fake, Place = setup()
    local m = Fake.menu(base(Fake))
    m.Add = function() end -- the client ignored the call
    assert(Place.Begin(m):Add("X", noop) == false)
    assert(#Fake.labels(m) == 4)
end
function T.test_unreadable_entries_do_not_break_placement()
    local Fake, Place = setup()
    local m = Fake.menu(base(Fake), { addAt = "top" })
    m.entries[3] = setmetatable({}, { __index = function() error("despawned") end })
    assert(Place.Begin(m):Add("X", noop))
    assert(m.entries[2].overrideText == "X" and m.entries[1].actionType == MiniMenuActionType.CANCEL)
end
return T
