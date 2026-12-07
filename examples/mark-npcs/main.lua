-- MenuKit example: hold Shift and right-click an NPC to mark or unmark it.
-- Every entry only runs a Lua function of this plugin; nothing is sent to the server.
local menu = menukit.For("mark-npcs")
local marked = {} -- uid -> true for each NPC marked with this plugin

menu:Add({
    id = "mark",
    on = "npc",
    keys = "shift", -- only while Shift (and no other modifier) is held
    label = function(target)
        if marked[target.uid] then return "Unmark" end
        return "Mark"
    end,
    action = function(target)
        if marked[target.uid] then marked[target.uid] = nil else marked[target.uid] = true end
    end,
})

-- Watches every choice made in the menu, the game's own entries included, and logs it for NPCs.
menu:OnSelect(function(target, verb)
    if target.kind == "npc" then
        log("You chose " .. verb .. " on " .. target.name)
    end
end)

-- Required: remove our entries when this plugin stops, or they stay in the menu as ghosts.
function PluginShutdown()
    menu:Clear()
end
