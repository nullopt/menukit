-- MenuKit: shared right-click menu library. Other plugins call these functions;
-- this plugin only ever runs Lua functions and never sends anything to the server.
local Registry = require("menukit/registry")
local Text = require("menukit/text")
local Build = require("menukit/build")
local Events = require("menukit/events")

local reported = false

-- MenuKit alone listens for the menu being ready; it builds every plugin's entries in one pass.
Event.MiniMenuReady.Subscribe("menukit", function(e)
    local ok, err = pcall(function() Build.Run(e.miniMenu) end)
    if not ok and not reported then
        reported = true
        Registry.Report("menukit: build failed: " .. tostring(err))
    end
end)

-- The observer events are subscribed only while some plugin has a handler for them.
Registry.OnChange(Events.Refresh)

function PluginShutdown()
    Event.MiniMenuReady.Unsubscribe("menukit")
    Events.Shutdown()
end

-- The live NPC a target points at, or nil (not an npc, or it is gone).
local function FindNPC(target)
    local ok, npc = pcall(function()
        if target.kind ~= "npc" then return nil end
        local npc1 = NPCList.ByUID(target.uid)[1]
        if npc1 and npc1.isValid then return npc1 end
        return nil
    end)
    if ok then return npc end
    return nil
end

return {
    version = "1.0.0",
    For = Registry.For,
    Problems = Registry.Problems,
    Plain = Text.Plain,
    FindNPC = FindNPC,
}
