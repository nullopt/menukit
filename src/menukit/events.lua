-- Observer events for plugins that use MenuKit: "the menu opened", "the menu closed",
-- "an entry was chosen". These only WATCH. A handler is told what happened after the
-- fact; it cannot change the menu, cancel the choice or alter what the game does.
-- MenuKit listens to the client's menu events only while some plugin has asked for
-- them, and gives every plugin its own plain copy of the targets (never client objects).
local Registry = require("menukit/registry")
local Targets = require("menukit/targets")
local Build = require("menukit/build")
local Text = require("menukit/text")

local Events = {}

local ID = "menukit"
local NAMES = { "MiniMenuOpened", "MiniMenuClosed", "MiniMenuEntrySelected" }
local subscribed = {}        -- event name -> true while we listen
local dropNextCancel = false -- true right after a plugin entry was chosen

-- Run one plugin's handler safely; a handler that keeps failing is switched off.
local function call(h, id, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        if Registry.Fail(h, id, id, err) then Events.Refresh() end
    end
end

-- Hand each plugin its own copy, so one plugin cannot change what another sees.
local function copyList(list)
    local out = {}
    for i, t in ipairs(list) do out[i] = Targets.Copy(t) end
    return out
end

local function onOpened(e)
    local owners = Registry.Owners() -- snapshot: changes made by a handler apply to the next event
    local okL, list = pcall(function() return Targets.Scan(e.miniMenu.entries).list end)
    if not okL or type(list) ~= "table" then list = {} end
    for _, h in ipairs(owners) do
        local fn = h.onOpen
        if fn then
            local okC, mine = pcall(copyList, list)
            if okC then call(h, "OnOpen", fn, mine) end
        end
    end
end

local function onClosed()
    for _, h in ipairs(Registry.Owners()) do
        local fn = h.onClose
        if fn then call(h, "OnClose", fn) end
    end
end

local function onSelected(e)
    -- The client's entries are userdata: read them only inside pcall.
    local isPlugin, isCancel, label, verbText, target = false, false, "", "", nil
    local ok = pcall(function()
        local entry = e.entry
        isPlugin = entry.actionEntryType == MiniMenuEntryType.PLUGIN
        isCancel = entry.actionType == MiniMenuActionType.CANCEL
        if isPlugin then
            label = entry.overrideText or ""
        else
            verbText = entry.verbText or ""
            target = Targets.FromEntry(entry)
        end
    end)
    -- Taken on every selection, so a remembered record is only ever used for the choice that ran it.
    local okRun, run = pcall(Build.TakeLastRun)
    if not okRun then run = nil end
    local verb
    if not ok then
        isPlugin, isCancel = false, false
        target, verb = nil, ""
    end
    if isPlugin then
        -- After a plugin entry is chosen the client also reports a Cancel we did not
        -- cause; that one is dropped so each choice is reported once.
        dropNextCancel = true
        local rec
        if run and run.text == label then
            rec = run -- the entry whose action just ran: exactly the line the player chose
        else
            local okR, records = pcall(function() return Build.Last()[label] end)
            rec = okR and records and records[1] or nil
        end
        if rec and rec.target then
            target, verb = Targets.Copy(rec.target), rec.verb
        else
            target, verb = nil, Text.Plain(label)
        end
    else
        if isCancel and dropNextCancel then
            dropNextCancel = false
            return
        end
        dropNextCancel = false
        if verb == nil then
            local okV, v = pcall(Text.Plain, verbText)
            verb = okV and v or ""
        end
    end
    for _, h in ipairs(Registry.Owners()) do
        local fn = h.onSelect
        if fn then
            local okT, mine = pcall(function() return Targets.Copy(target or Targets.None()) end)
            if okT then call(h, "OnSelect", fn, mine, verb) end
        end
    end
end

local HANDLER = {
    MiniMenuOpened = { field = "onOpen", fn = onOpened },
    MiniMenuClosed = { field = "onClose", fn = onClosed },
    MiniMenuEntrySelected = { field = "onSelect", fn = onSelected },
}

local function wanted(field)
    for _, h in ipairs(Registry.Owners()) do
        if h[field] then return true end
    end
    return false
end

-- Listen to each client event only while at least one plugin has a handler for it.
function Events.Refresh()
    for _, name in ipairs(NAMES) do
        local spec = HANDLER[name]
        local want = wanted(spec.field)
        if want and not subscribed[name] then
            subscribed[name] = true
            Event[name].Subscribe(ID, function(e)
                local ok, err = pcall(spec.fn, e)
                if not ok then Registry.Report("menukit: " .. name .. " failed: " .. tostring(err)) end
            end)
        elseif not want and subscribed[name] then
            subscribed[name] = nil
            Event[name].Unsubscribe(ID)
        end
    end
end

function Events.Shutdown()
    for _, name in ipairs(NAMES) do
        if subscribed[name] then
            subscribed[name] = nil
            Event[name].Unsubscribe(ID)
        end
    end
    dropNextCancel = false
end

return Events
