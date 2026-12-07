local FakeMenuKit = require("fake_menukit")
local T = {}
local function load()
    local _, Fake = FakeMenuKit.load(".")
    return require("menukit/keys"), Fake
end
function T.test_parse()
    local Keys = load()
    local s = Keys.Parse("Shift + ctrl")
    assert(s.shift and s.ctrl and not s.alt)
    assert(select(2, Keys.Parse("meta")) == "unknown key 'meta'")
    assert(select(2, Keys.Parse("shift+shift")) == "key 'shift' given twice")
    assert(select(2, Keys.Parse("")) == "keys must not be empty")
end
function T.test_matches_exactly()
    local Keys = load()
    local shift = Keys.Parse("shift")
    assert(Keys.Matches(shift, { shift = true, ctrl = false, alt = false }))
    assert(not Keys.Matches(shift, { shift = true, ctrl = true, alt = false }))
    assert(Keys.Matches(nil, { shift = true, ctrl = true, alt = true }))
end
function T.test_held()
    local Keys, Fake = load()
    Fake.keys{ shift = true, alt = true }
    local h = Keys.Held()
    assert(h.shift and h.alt and not h.ctrl)
end
function T.test_held_blocked()
    local Keys, Fake = load()
    Fake.keys{ shift = true, blocked = true }
    assert(not Keys.Held().shift)
end
return T
