# Moving your own menu code to MenuKit

This guide takes a real plugin's menu code and rewrites it with MenuKit. The plugin is
[Entity Hider](https://github.com/Rcm37/entity-hider) by Rcm37. Its right-click feature adds
`Hide <name> (Entity Hider)` to the menu for NPCs and other players, and adds that name to a hide list.

## Before

This is the menu code from Entity Hider's `right_click_hider.lua`, lines 49-113, as of commit
[`d682b7a`](https://github.com/Rcm37/entity-hider/blob/d682b7a6737d92069bc67d31629ed5da70ee5831/right_click_hider.lua#L49-L113).
The rest of the file (the `hide` function, undo, settings) is not about the menu and stays the same.

Entity Hider by Rcm37, BSD 3-Clause. The quoted code keeps its licence notice:

> Copyright (c) 2026, Rcm37
>
> Redistribution and use in source and binary forms, with or without
> modification, are permitted provided that the following conditions are met:
>
> 1. Redistributions of source code must retain the above copyright notice, this
>    list of conditions and the following disclaimer.
>
> 2. Redistributions in binary form must reproduce the above copyright notice,
>    this list of conditions and the following disclaimer in the documentation
>    and/or other materials provided with the distribution.
>
> 3. Neither the name of the copyright holder nor the names of its
>    contributors may be used to endorse or promote products derived from
>    this software without specific prior written permission.
>
> THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
> AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
> IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
> DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
> FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
> DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
> SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
> CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
> OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
> OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

```lua
local function targetFromEntry(entry)
    local entity, setting, kind, isPlayer
    if entry.actionEntryType == MiniMenuEntryType.NPC then
        entity = entry.npcData and entry.npcData.entity
        if not entity or not entity.isValid or not entity.config then return end
        local isFamiliar = Familiars.IsFamiliar(entity)
        setting = isFamiliar and "customFamiliars" or "customNPCs"
        kind = isFamiliar and "Familiar / pet" or "NPC"
    elseif entry.actionEntryType == MiniMenuEntryType.PLAYER then
        entity = entry.playerData and entry.playerData.entity
        if not entity or not entity.isValid then return end
        setting, kind, isPlayer = "customRSNs", "Player", true
        -- The local player is controlled by Hide Yourself, not the name list.
        local self = PlayerList.Self()
        if self and Names.Key(self.displayName, true) == Names.Key(entity.displayName, true) then return end
    else
        return
    end

    local name = Names.Clean(entity.displayName, isPlayer)
    -- Commas separate saved names, so such names cannot be represented in a list.
    if name == "" or name:find(",", 1, true) then return end
    if Names.Contains(Settings.get(setting), name, isPlayer, setting) then return end
    return { name = name, setting = setting, kind = kind, isPlayer = isPlayer,
        preset = Settings.get("activePreset"), scope = Settings.GetStorageScope() }
end

local function onMenuReady(event)
    if not Settings.IsStorageReady() then return end
    if not Settings.get("enabled") then return end
    if Settings.get("rightClickRequireCtrlShift")
        and not (Keyboard.IsControlDown() and Keyboard.IsShiftDown()) then
        return
    end
    local menu = event.miniMenu
    local targets, seen = {}, {}
    -- Snapshot before Add mutates the menu, and deduplicate multiple operations
    -- (or multiple NPCs) that would all hide the same saved name.
    for _, entry in ipairs(menu.entries) do
        local target = targetFromEntry(entry)
        if target then
            local key = target.setting .. ":" .. Names.Key(target.name, target.isPlayer)
            if not seen[key] then
                seen[key] = true
                targets[#targets + 1] = target
            end
        end
    end
    for _, target in ipairs(targets) do
        menu:Add("Hide " .. target.name .. " (Entity Hider)", hide, target)
    end
end

local active = false

-- Keep the last-hide undo state when disabled.
local function setEnabled(enabled)
    if active == enabled then return end
    if enabled then
        Event.MiniMenuReady.Subscribe(EVENT_ID, onMenuReady)
    else
        Event.MiniMenuReady.Unsubscribe(EVENT_ID)
    end
    active = enabled
end
```

This code is careful: it skips entities that are gone, and it never keeps an entity after the menu
is built. What it does not do is place its entries: `menu:Add` leaves them wherever the client puts
them, which is usually below Cancel.

## After

The same feature with MenuKit. Entity Hider's own rules (which list a name goes in, names it cannot
save, names already hidden) stay as they are. What goes away is reading the menu entries,
removing duplicates, checking the keyboard and subscribing to the menu event.

```lua
local menu = menukit.For("entity-hider")

-- Entity Hider's own checks, now reading MenuKit's plain target instead of the menu entry.
-- Returns what hide() needs, or nil when this name cannot be hidden from the menu.
local function hiderTarget(target)
    local setting, kind, isPlayer
    if target.kind == "npc" then
        local entity = menukit.FindNPC(target) -- the live NPC, or nil if it has gone
        if not entity or not entity.config then return end
        local isFamiliar = Familiars.IsFamiliar(entity)
        setting = isFamiliar and "customFamiliars" or "customNPCs"
        kind = isFamiliar and "Familiar / pet" or "NPC"
    else
        setting, kind, isPlayer = "customRSNs", "Player", true
        -- The local player is controlled by Hide Yourself, not the name list.
        local self = PlayerList.Self()
        if self and Names.Key(self.displayName, true) == Names.Key(target.name, true) then return end
    end

    local name = Names.Clean(target.name, isPlayer)
    -- Commas separate saved names, so such names cannot be represented in a list.
    if name == "" or name:find(",", 1, true) then return end
    if Names.Contains(Settings.get(setting), name, isPlayer, setting) then return end
    return { name = name, setting = setting, kind = kind, isPlayer = isPlayer,
        preset = Settings.get("activePreset"), scope = Settings.GetStorageScope() }
end

-- Add the two menu rules, or none when the plugin is off. Called again when a setting changes.
local function updateMenu()
    menu:Clear()
    if not Settings.get("enabled") then return end
    local keys = Settings.get("rightClickRequireCtrlShift") and "shift+ctrl" or nil
    for _, on in ipairs({ "npc", "player" }) do
        menu:Add({
            id = "hide-" .. on,
            on = on,
            keys = keys,
            per = "name",     -- one entry per name, not one per NPC
            subject = false,  -- the label below already holds the name
            when = function() return Settings.IsStorageReady() end,
            label = function(target)
                local t = hiderTarget(target)
                return t and ("Hide " .. t.name .. " (Entity Hider)")
            end,
            action = function(target)
                local t = hiderTarget(target)
                if t then hide(t) end
            end,
        })
    end
end
```

Then, in the same file:

- `onSettingChanged` calls `updateMenu()` when `enabled` or `rightClickRequireCtrlShift` changes,
  instead of `setEnabled`.
- `Hider.Start` calls `updateMenu()` instead of `setEnabled(...)`.
- `Hider.Shutdown` calls `menu:Clear()` instead of `setEnabled(false)`. This is required: without
  it, the entries stay in the menu after the plugin is turned off.
- `plugin.json` adds `"menukit": "menukit"` to `requiredDependencies` (MenuKit's mod.io ID for a
  release).

## What changes for players

- The entries sit just above Cancel instead of below it, next to other plugins' MenuKit entries.
- With the Ctrl + Shift setting on, the entries show while exactly Ctrl and Shift are held. Before,
  holding Alt as well also worked.
- MenuKit looks at no more than 3 subjects per rule in one menu (so at most 3 NPC names and 3 player
  names, counted before names already hidden are left out). Before, there was no limit.
- Duplicates are removed by exact name within NPCs and within players. Before, names that differ
  only in capitals counted as one, and NPC names were split by list (familiars and other NPCs).
- The click checks the settings at click time rather than when the menu was built. Before, if the
  preset changed while the menu was open, the click did nothing; now it adds the name to the preset
  that is active.
- If the label or action keeps failing, MenuKit switches that entry off and logs it once, and the
  rest of the menu keeps working.
