local FakeMenuKit = require("fake_menukit")
local T = {}
local function load() FakeMenuKit.load("."); return require("menukit/text") end
function T.test_plain()
    local Text = load()
    assert(Text.Plain("<col=ffff00>Training dummy<col=0x00ff00> (level: 1)") == "Training dummy (level: 1)")
    assert(Text.Plain("Piercing<nbsp>Shot") == "Piercing Shot")
    assert(Text.Plain("a <lt>b<gt> ") == "a <b>")
    assert(Text.Plain(nil) == "" and Text.Plain(5) == "")
end
function T.test_colour()
    local Text = load()
    assert(Text.Colour("<col=FFFF00>Goblin") == "ffff00")
    assert(Text.Colour("<col=0x00ff00>x") == "00ff00")
    assert(Text.Colour("Goblin") == nil)
end
function T.test_escape()
    local Text = load()
    assert(Text.Escape("a<b>c") == "a<lt>b<gt>c")
end
function T.test_with_subject()
    local Text = load()
    assert(Text.WithSubject("Mark", { name = "Goblin", rawName = "<col=ffff00>Goblin" }) == "Mark <col=ffff00>Goblin</col>")
    assert(Text.WithSubject("Mark", { name = "a<b" }) == "Mark a<lt>b")
    assert(Text.WithSubject("Mark", { kind = "tile", x = 1, z = 2 }) == "Mark")
    assert(Text.WithSubject("Mark", { name = "" }) == "Mark")
end
return T
