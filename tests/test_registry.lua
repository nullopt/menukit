local FakeMenuKit = require("fake_menukit")
local unpack = table.unpack or unpack
local noop = function() end
local T = {}
local function rule(t) t.id = t.id or "r"; t.on = t.on or "npc"; t.label = t.label or "L"; t.action = t.action or noop; return t end

function T.test_validation_messages()
    local mk, Fake = FakeMenuKit.load(".")
    local h = mk.For("p")
    local ok, err = pcall(h.Add, h, rule{ on = "tree" })
    assert(not ok and err:find("menukit: Add: 'on' must be one of", 1, true))
    h:Add(rule{ id = "a" })
    ok, err = pcall(h.Add, h, rule{ id = "a" })
    assert(err:find("id 'a' is already used", 1, true))
    ok, err = pcall(h.Add, h, rule{ id = "k", keys = "meta" })
    assert(err:find("keys: unknown key 'meta'", 1, true))
end

function T.test_other_validation_messages()
    local mk = FakeMenuKit.load(".")
    local h = mk.For("p")
    local function msg(t) local ok, e = pcall(h.Add, h, t); assert(not ok); return e end
    assert(msg(5):find("menukit: Add needs a table", 1, true))
    assert(msg(rule{ id = "" }):find("'id' must be a non-empty string", 1, true))
    assert(msg(rule{ label = 3 }):find("'label' must be a string or a function", 1, true))
    assert(msg(rule{ action = 3 }):find("'action' must be a function", 1, true))
    assert(msg(rule{ when = 3 }):find("'when' must be a function", 1, true))
    assert(msg(rule{ per = "x" }):find("'per' must be \"subject\" or \"name\"", 1, true))
    assert(msg(rule{ subject = "yes" }):find("'subject' must be true or false", 1, true))
    local ok, e = pcall(mk.For, "")
    assert(not ok and e:find("menukit: For needs the plugin's name", 1, true))
    ok, e = pcall(mk.For, 7)
    assert(not ok)
end

function T.test_rule_record_defaults()
    local mk = FakeMenuKit.load(".")
    local h = mk.For("p")
    h:Add(rule{ keys = "shift" })
    local r = h.rules[1]
    assert(r.subject == true and r.per == "subject" and r.disabled == false)
    assert(r.keys.shift and next(r.errors) == nil and r.when == nil)
    h:Remove("nope")
    h:Remove("r")
    assert(#h.rules == 0)
    h:Add(rule{})
end

function T.test_for_replaces_old_handle()
    local mk, Fake = FakeMenuKit.load(".")
    local Registry = require("menukit/registry")
    local old = mk.For("p"); old:Add(rule{})
    local new = mk.For("p")
    old:Add(rule{ id = "late" })
    assert(#Registry.Owners() == 1 and Registry.Owners()[1] == new and #new.rules == 0)
    assert(#Fake.logs == 1 and Fake.logs[1]:find("registered again", 1, true))
    old:Clear()
    assert(#Fake.logs == 1)
    assert(not old.active)
end

function T.test_owners_sorted_and_clear()
    local mk = FakeMenuKit.load(".")
    local Registry = require("menukit/registry")
    mk.For("zeta"):Add(rule{}); local a = mk.For("alpha"); a:Add(rule{}); a:OnOpen(noop)
    assert(Registry.Owners()[1].name == "alpha")
    a:Clear()
    assert(#a.rules == 0 and a.onOpen == nil and a.active)
end

function T.test_handlers_set_and_validate()
    local mk = FakeMenuKit.load(".")
    local h = mk.For("p")
    h:OnBuild(noop); h:OnOpen(noop); h:OnClose(noop); h:OnSelect(noop)
    assert(h.onBuild and h.onOpen and h.onClose and h.onSelect)
    h:OnBuild(nil)
    assert(h.onBuild == nil)
    local ok, e = pcall(h.OnSelect, h, 5)
    assert(not ok and e:find("menukit: OnSelect needs a function or nil", 1, true))
end

function T.test_fail_limits_and_problems()
    local mk, Fake = FakeMenuKit.load(".")
    local h = mk.For("p"); h:Add(rule{ id = "w" }); h:Add(rule{ id = "x" })
    local Registry = require("menukit/registry")
    assert(not Registry.Fail(h, "w", "when", "e1") and not Registry.Fail(h, "w", "when", "e2"))
    assert(Registry.Fail(h, "w", "when", "e3") and h.rules[1].disabled)
    assert(Registry.Fail(h, "x", "action", "boom") and h.rules[2].disabled)
    local p = mk.Problems()
    assert(#p == 2 and p[1].id == "w" and p[1].count == 3 and p[2].where == "action")
    assert(p[1].owner == "p" and p[1].message == "e1" and p[1].disabled)
    assert(#Fake.logs == 2) -- first error of each only
    assert(Fake.logs[1] == "menukit: p/w when failed: e1")
end

function T.test_handler_fail_switches_off_and_reset()
    local mk = FakeMenuKit.load(".")
    local Registry = require("menukit/registry")
    local h = mk.For("p"); h:OnBuild(noop)
    Registry.Fail(h, "OnBuild", "OnBuild", "a"); Registry.Fail(h, "OnBuild", "OnBuild", "b")
    assert(h.onBuild)
    assert(Registry.Fail(h, "OnBuild", "OnBuild", "c") and h.onBuild == nil)
    assert(#mk.Problems() == 1)
    h:OnBuild(noop)
    assert(#mk.Problems() == 0)
    Registry.Fail(h, "OnBuild", "OnBuild", "a")
    assert(h.onBuild)
end

function T.test_report_falls_back_to_print()
    local mk, Fake = FakeMenuKit.load(".")
    local Registry = require("menukit/registry")
    Registry.Report("menukit: one")
    assert(Fake.logs[1] == "menukit: one")
    local saved, seen = log, nil
    log = nil
    local oldprint = print
    print = function(s) seen = s end
    Registry.Report("menukit: two")
    print = oldprint
    log = saved
    assert(seen == "menukit: two")
end

function T.test_on_change_listener()
    local mk = FakeMenuKit.load(".")
    local Registry = require("menukit/registry")
    local n = 0
    Registry.OnChange(function() n = n + 1 end)
    local h = mk.For("p")
    h:Add(rule{}); h:Remove("r"); h:OnOpen(noop); h:Clear()
    assert(n == 5)
end

return T
