-- MenuKit Beta A: the main in-game test of MenuKit (see docs/beta-checklist.md).
-- Hold Shift and right-click things: each "A: <kind>" entry writes the whole target to a report.
-- Nothing here sends anything to the server.
-- Report: PersistentDB key "menukit_beta", read with: python tools/read-report.py menukit_beta
local REPORT_KEY = "menukit_beta"
local MAX_LINES = 300

-- PrettyUI is an optional dependency: its global exists only when it is installed and on.
---@type any
local prettyui = rawget(_G, "prettyui")

local lines = {}
local function report(text)
    lines[#lines + 1] = text
    while #lines > MAX_LINES do table.remove(lines, 1) end
    -- Saved after every line so nothing is lost if the client closes.
    PersistentDB:Set(REPORT_KEY, table.concat(lines, "\n"))
end

-- A target as one line: every field as key=value, sorted by key. Targets are plain tables.
local function dump(target)
    if target == nil then return "(nil)" end
    local keys = {}
    for k in pairs(target) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(target[k]) end
    return table.concat(parts, " ")
end

local menu = menukit.For("MenuKit Beta A")
report("A: started, MenuKit " .. tostring(menukit.version) .. " prettyui=" .. tostring(prettyui ~= nil))

local kinds = { "npc", "scenery", "grounditem", "player", "tile", "item", "component", "any" }
for _, kind in ipairs(kinds) do
    menu:Add({
        id = kind,
        on = kind,
        keys = "shift",
        label = "A: " .. kind,
        action = function(target)
            report("A: action " .. kind .. " | " .. dump(target))
        end,
    })
end

menu:OnOpen(function(targets)
    report("A: OnOpen count=" .. #targets)
    for i, t in ipairs(targets) do report("A:   open[" .. i .. "] " .. dump(t)) end
end)

menu:OnClose(function() report("A: OnClose") end)

menu:OnSelect(function(target, verb)
    report("A: OnSelect verb=[" .. tostring(verb) .. "] | " .. dump(target))
end)

-- PrettyUI submenus (checklist step 9). Only when PrettyUI is present; without it Beta A works as before.
local function hasPrettyUI()
    return prettyui ~= nil and prettyui.MiniMenu ~= nil and prettyui.MiniMenu.AddSubmenu ~= nil
end

local function submenuItems(npc, tag)
    return {
        { label = "Red", action = function() report("A: submenu " .. tag .. " Red on " .. tostring(npc.name)) end },
        { label = "Blue", action = function() report("A: submenu " .. tag .. " Blue on " .. tostring(npc.name)) end },
    }
end

if hasPrettyUI() then
    -- Robust form (README recipe): OnBuild only picks the target; our own MiniMenuReady handler adds the
    -- submenu, so it runs after PrettyUI's handler whatever order MenuKit and PrettyUI were turned on.
    local pickedNPC
    menu:OnBuild(function(build)
        pickedNPC = nil
        if Keyboard.IsShiftDown() then pickedNPC = build:Target("npc") end
        -- Direct form (Shift only): calls PrettyUI inside OnBuild. Expected to fail if MenuKit was enabled before PrettyUI.
        local npc = pickedNPC
        if npc then
            prettyui.MiniMenu.AddSubmenu(build.miniMenu, "A: direct submenu " .. tostring(npc.name), submenuItems(npc, "direct"))
        end
    end)
    Event.MiniMenuReady.Subscribe("menukit-beta-a", function(e)
        local npc = pickedNPC
        pickedNPC = nil
        if not npc then return end
        prettyui.MiniMenu.AddSubmenu(e.miniMenu, "A: robust submenu " .. tostring(npc.name), submenuItems(npc, "robust"))
    end)
end

function PluginShutdown()
    if hasPrettyUI() then Event.MiniMenuReady.Unsubscribe("menukit-beta-a") end
    menu:Clear()
end
