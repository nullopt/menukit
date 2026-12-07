-- Targets: turns the game's menu entries into small plain tables ("targets")
-- that describe what an entry points at (an NPC, a tile, an item...). Plugins
-- only ever see these copies, never the game's own entry objects.
-- Every read of an entry goes through one guarded reader: if the game object
-- is gone or a field cannot be read, the entry is simply skipped.
local Text = require("menukit/text")

local Targets = {}

-- The game's enum tables are globals provided by the client. Read them
-- guarded so a missing global never breaks loading.
local function enum(globalName, key)
    local ok, v = pcall(function() return _G[globalName][key] end)
    if ok then return v end
    return nil
end

-- Build a target from one entry. May throw: callers wrap it in pcall.
local function read(entry)
    local actionType = entry.actionType
    local entryType = entry.actionEntryType
    local subject = entry.subjectText

    if actionType ~= nil and actionType == enum("MiniMenuActionType", "WALK") then
        local g = entry.groundData
        return { kind = "tile", x = g.coordGridX, z = g.coordGridZ, fromMinimap = g.fromMiniMap }
    end

    if entryType == enum("MiniMenuEntryType", "NPC") then
        local entity = entry.npcData.entity
        if not entity.isValid then return nil end
        local grid = entity.coordGrid
        return { kind = "npc", name = Text.Plain(entity.displayName), rawName = subject,
            uid = entity.uid, configID = entity.configID, x = grid.x, z = grid.z }
    elseif entryType == enum("MiniMenuEntryType", "LOC") then
        local loc = entry.locData
        local name = Text.Plain(loc.config.name)
        if name == "" then name = Text.Plain(subject) end
        return { kind = "scenery", name = name, rawName = subject,
            configID = loc.config.id, x = loc.coordGridX, z = loc.coordGridZ }
    elseif entryType == enum("MiniMenuEntryType", "OBJ") then
        local obj = entry.objData
        local grid = obj.entity.coordGrid
        return { kind = "grounditem", name = Text.Plain(obj.config.name), rawName = subject,
            itemID = obj.config.id, x = grid.x, z = grid.z }
    elseif entryType == enum("MiniMenuEntryType", "PLAYER") then
        -- Our own character (SELF) is deliberately not a target.
        local entity = entry.playerData.entity
        return { kind = "player", name = Text.Plain(entity.displayName), rawName = subject, uid = entity.uid }
    elseif entryType == enum("MiniMenuEntryType", "INTERFACE") then
        local data = entry.componentData
        local c = data.component
        local cfg = data.objConfig
        if cfg then
            local name = Text.Plain(cfg.name)
            if name == "" then name = Text.Plain(subject) end
            return { kind = "item", name = name, rawName = subject, itemID = cfg.id,
                interfaceID = c.interfaceID, staticID = c.staticID, dynamicID = c.dynamicID }
        end
        local text = Text.Plain(subject)
        if text == "" then text = Text.Plain(entry.fullText) end
        return { kind = "component", text = text, interfaceID = c.interfaceID, staticID = c.staticID,
            categoryID = c.categoryID, dynamicID = c.dynamicID }
    end
    return nil
end

-- The target an entry points at, or nil when it points at nothing we
-- report (Cancel, plugin entries, yourself) or cannot be read.
function Targets.FromEntry(entry)
    local ok, t = pcall(read, entry)
    if ok then return t end
    return nil
end

-- A stable text key: two entries for the same thing give the same key.
function Targets.Key(t)
    local kind = t.kind
    if kind == "npc" or kind == "player" then
        return kind .. ":" .. tostring(t.uid)
    elseif kind == "scenery" then
        return "scenery:" .. tostring(t.configID) .. ":" .. tostring(t.x) .. ":" .. tostring(t.z)
    elseif kind == "grounditem" then
        return "grounditem:" .. tostring(t.itemID) .. ":" .. tostring(t.x) .. ":" .. tostring(t.z)
    elseif kind == "item" or kind == "component" then
        return kind .. ":" .. tostring(t.interfaceID) .. ":" .. tostring(t.staticID)
            .. ":" .. tostring(t.categoryID) .. ":" .. tostring(t.dynamicID)
    elseif kind == "tile" then
        return "tile"
    end
    return tostring(kind)
end

function Targets.None()
    return { kind = "none" }
end

function Targets.Copy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = v end
    return c
end

-- Read a whole menu. The API lists entries bottom first, so walk from the
-- last (top, what the player sees first) down to the first.
function Targets.Scan(entries)
    local scan = { byKind = {}, list = {}, any = nil }
    local seenKind, seenList = {}, {}
    local tile

    local function addKind(t)
        local key = Targets.Key(t)
        local seen = seenKind[t.kind]
        if not seen then seen = {}; seenKind[t.kind] = seen end
        if seen[key] then return end
        seen[key] = true
        local arr = scan.byKind[t.kind]
        if not arr then arr = {}; scan.byKind[t.kind] = arr end
        arr[#arr + 1] = t
    end

    local count = 0
    local okCount, n = pcall(function() return #entries end)
    if okCount and type(n) == "number" then count = n end

    for i = count, 1, -1 do
        local okGet, entry = pcall(function() return entries[i] end)
        local t = okGet and entry ~= nil and Targets.FromEntry(entry) or nil
        if t then
            if t.kind == "tile" then
                tile = tile or t
                addKind(t)
            else
                -- An item is also a clickable component, so it is listed under both.
                if t.kind == "item" then
                    local comp = { kind = "component", text = Text.Plain(t.rawName), interfaceID = t.interfaceID,
                        staticID = t.staticID, dynamicID = t.dynamicID, itemID = t.itemID }
                    addKind(t)
                    addKind(comp)
                else
                    addKind(t)
                end
                local key = Targets.Key(t)
                if not seenList[key] then
                    seenList[key] = true
                    scan.list[#scan.list + 1] = t
                end
            end
        end
    end

    if tile then scan.list[#scan.list + 1] = tile end
    local first = scan.list[1]
    if first and first.kind ~= "tile" then
        scan.any = first
    else
        scan.any = tile or Targets.None()
    end
    return scan
end

return Targets
