-- Loads a fresh MenuKit against the fake client. Every test calls load() so no state leaks between tests.
local Fake = require("fake_client")

local FakeMenuKit = {}
local pathAdded = {}

function FakeMenuKit.load(root)
    Fake.install()
    if not pathAdded[root] then
        package.path = root .. "/src/?.lua;" .. package.path
        pathAdded[root] = true
    end
    local stale = {}
    for key in pairs(package.loaded) do
        if type(key) == "string" and key:sub(1, 8) == "menukit/" then stale[#stale + 1] = key end
    end
    for _, key in ipairs(stale) do package.loaded[key] = nil end
    local menukit = dofile(root .. "/src/main.lua")
    return menukit, Fake
end

return FakeMenuKit
