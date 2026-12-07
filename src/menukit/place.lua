-- Placement of the entries MenuKit adds to a right-click menu.
--
-- Why this exists: the game decides where MiniMenu:Add puts a new entry, and it is not
-- predictable. MenuKit wants one thing only: every entry it adds sits directly above
-- "Cancel", so the menu looks the same every time and the players' usual choices
-- (Attack, Walk here, Examine...) keep their usual lines.
--
-- Two promises that matter for fair play:
--  * MenuKit only ever moves the entry it has just added. The only other entries that shift
--    are the ones that happen to sit between it and its destination, which the swap
--    passes over; they keep their order relative to each other.
--  * An entry of ours is never allowed to become the top line. The top line is what a plain
--    left-click runs, and a plugin must not take over the player's normal click.
--
-- Entries are listed bottom line first: entries[1] is the lowest line, entries[entryCount]
-- the top line. "Directly above Cancel" therefore means index (Cancel's index + 1).
---@diagnostic disable-next-line: deprecated -- plain `unpack` is the Lua 5.1 fallback; table.unpack is used when present
local unpack = table.unpack or unpack

local Place = {}

local Session = {}
Session.__index = Session

-- Client objects can throw when a field is read (e.g. an entity that just despawned),
-- so every read is guarded and an unreadable entry is simply treated as "not ours".
local function entryCount(menu)
    local ok, n = pcall(function() return menu.entryCount end)
    return (ok and type(n) == "number") and n or 0
end

local function readEntry(menu, i)
    local ok, actionType, entryType, text = pcall(function()
        local e = menu.entries[i]
        return e.actionType, e.actionEntryType, e.overrideText
    end)
    if ok then return actionType, entryType, text end
    return nil
end

local function isCancel(menu, i)
    local actionType = readEntry(menu, i)
    return actionType ~= nil and actionType == MiniMenuActionType.CANCEL
end

local function isPluginEntry(menu, i, label)
    local _, entryType, text = readEntry(menu, i)
    return entryType ~= nil and entryType == MiniMenuEntryType.PLUGIN and text == label
end

-- Index of the Cancel entry, or nil when the menu has none.
local function cancelIndex(menu)
    for i = 1, entryCount(menu) do
        if isCancel(menu, i) then return i end
    end
    return nil
end

local function countLabel(menu, label)
    local c = 0
    for i = 1, entryCount(menu) do
        if isPluginEntry(menu, i, label) then c = c + 1 end
    end
    return c
end

-- Move the entry at index p to directly above Cancel using neighbour swaps only.
-- Cancel's index is read again after every swap rather than assumed.
local function moveAboveCancel(menu, p)
    local c = cancelIndex(menu)
    while c and p < c do -- below Cancel: step up, passing through Cancel itself
        menu:Swap(p, p + 1)
        p = p + 1
        c = cancelIndex(menu)
    end
    while c and p > c + 1 do -- further above Cancel: step down
        menu:Swap(p - 1, p)
        p = p - 1
        c = cancelIndex(menu)
    end
end

-- Start placing entries for one menu build.
function Place.Begin(miniMenu)
    return setmetatable({ menu = miniMenu, placed = 0 }, Session)
end

-- Add one entry and put it in its place. Returns false (and moves nothing) if the entry
-- cannot be found afterwards.
function Session:Add(label, fn, ...)
    local menu, k = self.menu, self.placed
    local n0, c0 = entryCount(menu), cancelIndex(menu)
    local before = countLabel(menu, label)
    -- Is the top line, before our Add, already someone else's entry with our text? If so,
    -- an entry with that text at the top afterwards could be theirs, and we must not
    -- mistake it for ours (we would end up moving another plugin's entry).
    local topWasSame = n0 > (c0 or 0) + k and isPluginEntry(menu, n0, label)
    -- The client may refuse some labels by throwing; that must not break the whole build.
    local args = { ... }
    local okAdd = pcall(function() menu:Add(label, fn, unpack(args)) end)
    if not okAdd then return false end
    local n, c1 = entryCount(menu), cancelIndex(menu)
    -- Exactly one line must have appeared. If not, the client ignored the Add: touch nothing.
    if n ~= n0 + 1 then return false end

    if c0 and c0 < n0 then
        -- Normal case. Our earlier entries are the k lines directly above Cancel; the new
        -- one is somewhere outside that block. Three outcomes of the client's Add:
        local new
        if c1 == c0 + 1 then
            new = nil -- inserted below Cancel: found by the search below
        elseif c1 == c0 and topWasSame then
            -- A same-text entry of someone else was on top. If two same-text entries now
            -- sit on the top lines we cannot tell ours from theirs: move nothing.
            if isPluginEntry(menu, n - 1, label) and n - 1 > c1 + k + 1 then return false end
            if not isPluginEntry(menu, c1 + 1, label) then return false end
            new = c1 + 1 -- directly above Cancel (already in place)
        elseif c1 == c0 and n > c1 + k and isPluginEntry(menu, n, label) then
            new = n -- inserted at the very top
        elseif c1 == c0 and isPluginEntry(menu, c1 + 1, label) then
            new = c1 + 1 -- inserted directly above Cancel (already in place)
        end
        if not new then
            for i = 1, n do -- lowest index outside our block of k entries above Cancel
                if (not c1 or i < c1 + 1 or i > c1 + k) and isPluginEntry(menu, i, label) then
                    new = i
                    break
                end
            end
        end
        if not new then return false end
        moveAboveCancel(menu, new)
    elseif c0 then
        -- Cancel was already the top line, so any entry above it would become the
        -- left-click option. Keep ours below Cancel. Our entry is above Cancel only if
        -- it landed at the top; below Cancel it is already fine. (With several identical
        -- labels this is best-effort: no placement depends on telling them apart.)
        if c1 == c0 and isPluginEntry(menu, n, label) then
            menu:Swap(c1, n)
        elseif countLabel(menu, label) <= before then
            return false
        end
    else
        -- No Cancel at all: just make sure we are not the top line. Best-effort for
        -- identical labels, as above, but never at the cost of moving someone else's entry.
        if countLabel(menu, label) <= before then return false end
        if n > 1 and isPluginEntry(menu, n, label) then
            if topWasSame and isPluginEntry(menu, n - 1, label) then return false end
            if not topWasSame then menu:Swap(n - 1, n) end
        end
    end

    self.placed = k + 1
    return true
end

return Place
