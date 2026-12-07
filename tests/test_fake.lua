local FakeMenuKit = require("fake_menukit")
local T = {}
function T.test_loads_version()
    local mk = FakeMenuKit.load(".")
    assert(mk.version == "1.0.0")
end
function T.test_add_positions()
    for _, at in ipairs({ "bottom", "aboveCancel", "top" }) do
        local _, Fake = FakeMenuKit.load(".")
        local m = Fake.menu({ Fake.cancel(), Fake.walk{ x = 1, z = 2 } }, { addAt = at })
        m:Add("X", function() end)
        local want = ({ bottom = 1, aboveCancel = 2, top = 3 })[at]
        assert(m.entries[want].overrideText == "X", at)
        assert(m.entryCount == 3)
    end
end
function T.test_click_sends_spurious_cancel()
    local _, Fake = FakeMenuKit.load(".")
    local seen = {}
    Event.MiniMenuEntrySelected.Subscribe("t", function(e) seen[#seen + 1] = e.entry.actionType end)
    local m = Fake.menu({ Fake.cancel() })
    m:Add("X", function() end)
    Fake.rightClick(m)
    Fake.click(m, "X")
    assert(seen[1] == 3000 and seen[2] == 1006 and #seen == 2)
end
return T
