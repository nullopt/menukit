-- MenuKit Beta B: a second plugin for the in-game test of MenuKit (see docs/beta-checklist.md).
-- It adds "B: npc" (no keys) and "B: throws" (its action fails on purpose, so MenuKit
-- must switch it off after one click). Nothing here sends anything to the server.
-- Report: PersistentDB key "menukit_beta_b", read with: python tools/read-report.py menukit_beta_b
local REPORT_KEY = "menukit_beta_b"
local MAX_LINES = 300

local lines = {}
-- Keep earlier evidence across a plugin reload: start from what was saved, then mark the reload.
do
    local saved = PersistentDB:Get(REPORT_KEY)
    if type(saved) == "string" and saved ~= "" then
        for line in (saved .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
        lines[#lines + 1] = "--- reloaded ---"
    end
end
local function report(text)
    lines[#lines + 1] = text
    while #lines > MAX_LINES do table.remove(lines, 1) end
    -- Saved after every line so nothing is lost if the client closes.
    PersistentDB:Set(REPORT_KEY, table.concat(lines, "\n"))
end

local menu = menukit.For("MenuKit Beta B")
report("B: started, MenuKit " .. tostring(menukit.version))

menu:Add({
    id = "npc",
    on = "npc",
    label = "B: npc",
    action = function(target)
        report("B: npc action, name=" .. tostring(target.name) .. " uid=" .. tostring(target.uid))
    end,
})

-- Fails on purpose: after the first click MenuKit should switch this rule off.
menu:Add({
    id = "throws",
    on = "npc",
    label = "B: throws",
    action = function()
        report("B: throws action about to fail")
        error("beta-b: this error is on purpose")
    end,
})

-- Writes MenuKit's problem list so the switch-off is visible in the report.
local function logProblems(where)
    local problems = menukit.Problems()
    if #problems == 0 then
        report("B: " .. where .. " problems=none")
        return
    end
    for _, p in ipairs(problems) do
        report("B: " .. where .. " problem owner=" .. tostring(p.owner) .. " id=" .. tostring(p.id)
            .. " where=" .. tostring(p.where) .. " count=" .. tostring(p.count)
            .. " disabled=" .. tostring(p.disabled) .. " message=" .. tostring(p.message))
    end
end

menu:OnOpen(function() logProblems("OnOpen") end)

function PluginShutdown()
    menu:Clear()
end
