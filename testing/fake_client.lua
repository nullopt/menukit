-- A fake RS3 client for tests: events, right-click menus, keyboard, NPC list and logging.
-- Entries are plain tables shaped like the API's MiniMenuEntry.
---@diagnostic disable-next-line: deprecated
---@diagnostic disable-next-line: deprecated -- plain `unpack` is the Lua 5.1 fallback; table.unpack is used when present
local unpack = table.unpack or unpack

local Fake = { logs = {}, npcs = {} }

local ACTION = {
    OP_LOC1 = 3, OP_NPC1 = 9, OP_NPC2 = 10, OP_NPC3 = 11, OP_NPC4 = 12, OP_NPC5 = 13,
    OP_OBJ1 = 18, WALK = 23, OP_PLAYER1 = 44, IF_BUTTONX1 = 57, PLUGIN = 3000, CANCEL = 1006,
}
local ENTRY = { INTERFACE = 1, OBJ = 2, LOC = 3, NPC = 4, PLAYER = 7, SELF = 8, PLUGIN = 10 }

local keyState = {}

-- Events: any name works; subscribers run in subscription order.
local function newEvent()
    local ev = { subs = {} }
    ev.Subscribe = function(id, fn)
        for _, s in ipairs(ev.subs) do
            if s.id == id then s.fn = fn; return end
        end
        ev.subs[#ev.subs + 1] = { id = id, fn = fn }
    end
    ev.Unsubscribe = function(id)
        for i, s in ipairs(ev.subs) do
            if s.id == id then table.remove(ev.subs, i); return end
        end
    end
    return ev
end

local function newEventTable()
    return setmetatable({}, { __index = function(t, name)
        local ev = newEvent()
        rawset(t, name, ev)
        return ev
    end })
end

function Fake.install()
    Fake.logs = {}
    Fake.npcs = {}
    keyState = {}
    Fake.open = false
    Event = newEventTable()
    MiniMenu = { IsOpen = function() return Fake.open end }
    MiniMenuActionType = {}
    for k, v in pairs(ACTION) do MiniMenuActionType[k] = v end
    MiniMenuEntryType = {}
    for k, v in pairs(ENTRY) do MiniMenuEntryType[k] = v end
    Keyboard = {
        IsAvailable = function() return true end,
        IsBlocked = function() return keyState.blocked == true end,
        IsShiftDown = function() return keyState.shift == true end,
        IsControlDown = function() return keyState.ctrl == true end,
        IsAltDown = function() return keyState.alt == true end,
    }
    NPCList = { ByUID = function(uid)
        local out = {}
        for _, e in ipairs(Fake.npcs) do
            if e.uid == uid then out[#out + 1] = e end
        end
        return out
    end }
    log = function(msg) Fake.logs[#Fake.logs + 1] = msg end
end

-- True when the plugin with this id is subscribed to the named event.
function Fake.subscribed(eventName, id)
    for _, s in ipairs(Event[eventName].subs) do
        if s.id == id then return true end
    end
    return false
end

function Fake.keys(t)
    keyState = { shift = t.shift, ctrl = t.ctrl, alt = t.alt, blocked = t.blocked }
end

function Fake.fire(name, payload)
    local ev = Event[name]
    local copy = {}
    for i, s in ipairs(ev.subs) do copy[i] = s end
    for _, s in ipairs(copy) do s.fn(payload) end
end

-- Entry builders ------------------------------------------------------------

local function entry(actionType, entryType, verb, subject)
    subject = subject or ""
    return {
        actionType = actionType,
        actionEntryType = entryType,
        verbText = verb,
        subjectText = subject,
        fullText = (subject == "") and verb or (verb .. " " .. subject),
    }
end

function Fake.cancel()
    return entry(ACTION.CANCEL, 0, "Cancel", "")
end

function Fake.walk(a)
    local e = entry(ACTION.WALK, 0, "Walk here", "")
    e.groundData = { coordGridX = a.x, coordGridZ = a.z, fromMiniMap = a.fromMinimap or false }
    return e
end

function Fake.npc(a)
    local subject = "<col=ffff00>" .. a.name
    if a.level then subject = subject .. "<col=0x00ff00> (level: " .. a.level .. ")" end
    local e = entry(ACTION.OP_NPC1, ENTRY.NPC, a.verb or "Attack", subject)
    local entity = {
        uid = a.uid, displayName = a.name, configID = a.configID,
        coordGrid = { x = a.x, z = a.z }, isValid = true,
    }
    Fake.npcs[#Fake.npcs + 1] = entity
    e.npcData = { entity = entity }
    return e
end

function Fake.loc(a)
    local e = entry(ACTION.OP_LOC1, ENTRY.LOC, a.verb or "Examine", "<col=00ffff>" .. a.name)
    e.locData = { config = { id = a.configID, name = a.name }, coordGridX = a.x, coordGridZ = a.z }
    return e
end

function Fake.grounditem(a)
    local e = entry(ACTION.OP_OBJ1, ENTRY.OBJ, a.verb or "Take", "<col=ff9040>" .. a.name)
    e.objData = { config = { id = a.itemID, name = a.name }, entity = { coordGrid = { x = a.x, z = a.z } } }
    return e
end

function Fake.player(a)
    local e = entry(ACTION.OP_PLAYER1, ENTRY.PLAYER, a.verb or "Follow", "<col=ffffff>" .. a.name)
    e.playerData = { entity = { uid = a.uid, displayName = a.name } }
    return e
end

Fake["self"] = function(a)
    local e = entry(ACTION.OP_PLAYER1, ENTRY.SELF, "Examine", "<col=ffffff>" .. a.name)
    e.playerData = { entity = { uid = a.uid, displayName = a.name } }
    return e
end

function Fake.item(a)
    local e = entry(ACTION.IF_BUTTONX1, ENTRY.INTERFACE, a.verb or "Drop", "<col=f8d56b>" .. a.name)
    e.componentData = {
        component = { interfaceID = a.interfaceID, staticID = a.staticID, categoryID = a.categoryID, dynamicID = a.dynamicID },
        objConfig = { id = a.itemID, name = a.name },
    }
    return e
end

function Fake.component(a)
    local e = entry(ACTION.IF_BUTTONX1, ENTRY.INTERFACE, a.verb or "Select", a.text)
    e.componentData = {
        component = { interfaceID = a.interfaceID, staticID = a.staticID, categoryID = a.categoryID, dynamicID = a.dynamicID },
    }
    return e
end

function Fake.pluginEntry(label)
    return {
        actionType = ACTION.PLUGIN, actionEntryType = ENTRY.PLUGIN, overrideText = label,
        fullText = "", verbText = "", subjectText = "", args = {},
    }
end

-- Menus ---------------------------------------------------------------------

function Fake.menu(entries, opts)
    local addAt = (opts and opts.addAt) or "bottom"
    local menu = { entries = {}, entryCount = 0 }
    for i, e in ipairs(entries) do menu.entries[i] = e end
    menu.entryCount = #menu.entries
    function menu:Add(label, fn, ...)
        local e = {
            actionType = ACTION.PLUGIN, actionEntryType = ENTRY.PLUGIN, overrideText = label,
            fullText = "", verbText = "", subjectText = "", fn = fn, args = { ... },
        }
        local at
        if addAt == "bottom" then
            at = 1
        elseif addAt == "aboveCancel" then
            at = #self.entries + 1
            for i, x in ipairs(self.entries) do
                if x.actionType == ACTION.CANCEL then at = i + 1; break end
            end
        else
            at = #self.entries + 1
        end
        table.insert(self.entries, at, e)
        self.entryCount = #self.entries
    end
    function menu:Swap(a, b)
        self.entries[a], self.entries[b] = self.entries[b], self.entries[a]
    end
    return menu
end

function Fake.rightClick(menu)
    Fake.fire("MiniMenuReady", { miniMenu = menu })
    Fake.open = true
    Fake.fire("MiniMenuOpened", { miniMenu = menu })
    return menu
end

local function visibleText(e)
    local text = e.overrideText
    if text == nil or text == "" then text = e.fullText end
    return (text:gsub("<[^>]*>", ""))
end

function Fake.labels(menu)
    local out = {}
    for i = #menu.entries, 1, -1 do out[#out + 1] = visibleText(menu.entries[i]) end
    return out
end

function Fake.click(menu, text)
    local chosen
    for i = #menu.entries, 1, -1 do
        if visibleText(menu.entries[i]) == text then chosen = menu.entries[i]; break end
    end
    assert(chosen, "no menu entry with text: " .. tostring(text))
    local isPlugin = chosen.actionType == ACTION.PLUGIN
    if isPlugin and chosen.fn then chosen.fn(unpack(chosen.args or {})) end
    Fake.fire("MiniMenuEntrySelected", { entry = chosen })
    Fake.open = false
    Fake.fire("MiniMenuClosed", { miniMenu = menu })
    if isPlugin then
        for _, e in ipairs(menu.entries) do
            if e.actionType == ACTION.CANCEL then
                Fake.fire("MiniMenuEntrySelected", { entry = e })
                break
            end
        end
    end
end

function Fake.leftClick(e)
    Fake.fire("MiniMenuEntrySelected", { entry = e })
end

return Fake
