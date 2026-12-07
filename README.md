# MenuKit

MenuKit is a shared right-click menu library for RuneScape 3 Client API plugins. Your plugin adds a
menu entry in about 8 lines, and MenuKit places it, orders it with other plugins' entries, hands your
action a plain `target` and keeps one plugin's errors from breaking the menu for the others.

Status: 1.0.0, not released yet. See [CHANGELOG.md](CHANGELOG.md).

## Quick start

Add MenuKit to your `plugin.json`:

```json
"requiredDependencies": { "menukit": "menukit" }
```

That is the form for a plugin in your `dev_plugins` folder, with MenuKit in `dev_plugins/menukit`.
A released plugin uses MenuKit's mod.io ID instead: `{ "menukit": <mod.io ID> }`. The ID is not known
yet; it will be listed here when MenuKit is published.

Then, in your `main.lua`:

```lua
local menu = menukit.For("my-plugin")
menu:Add({
    id     = "mark",
    on     = "npc",
    label  = "Mark",
    keys   = "shift",
    action = function(target) log("Marked " .. target.name .. " (uid " .. target.uid .. ")") end,
})

function PluginShutdown()
    menu:Clear()
end
```

Hold Shift and right-click an NPC called Goblin. The menu shows `Mark Goblin` just above Cancel, with
"Goblin" in the game's yellow. Choosing it runs your `action`.

Your plugin reaches MenuKit through the global `menukit`, named after the dependency key.

**`menu:Clear()` in `PluginShutdown` is required.** If your plugin is turned off without it, your
entries stay in the menu as "ghost" entries. Clicking one runs your old function, which fails because
the client has already removed your plugin's globals. MenuKit has no way to ask whether another plugin
is still on, so it cannot clean up for you. (As a backstop, an `action` that fails switches its entry
off at once, so a ghost disappears after its first click.)

A complete example plugin is in [examples/mark-npcs](examples/mark-npcs).

### Editor support

`types/menukit.lua` describes the whole API for the Lua language server, so `menu:Add({` completes.
Copy it into your project, or add its folder to `workspace.library` in your `.luarc.json`.

## Why use it

| Reason | Detail |
|---|---|
| Less code | About 8 lines replace 70-320. |
| Correct placement | Entries sit just above Cancel, grouped per plugin. A bare `MiniMenu:Add` leaves them below Cancel (checked in game). |
| Works with other plugins | One shared pass orders every plugin's entries the same way each time. Copied code cannot do this; a shared library can, because the client loads one copy for all dependents. |
| A ready `target` | The entry's subject as plain values: kind, clean name, IDs, tile. No tag stripping, no dead entity handles. |
| Tile under the cursor | Taken from the game's own Walk entry (checked equal to the mouse tile), replacing the Mouse + ScreenConvert workaround. |
| Modifier keys built in | `keys = "shift"` instead of hand-written keyboard checks. |
| Error isolation | A failing function is caught, reported once and switched off; other entries carry on. |
| Cheap when idle | Rules behind a modifier key cost nothing until the key is held. One scan of the menu serves all plugins. |
| Menu events with targets | `OnOpen`, `OnClose`, `OnSelect` deliver the same ready `target`, including for the game's own entries ("the player chose Attack on this NPC"). |
| Testable | A fake MenuKit ships for offline unit tests. |
| One place to fix | When Jagex changes the menu API, MenuKit updates and dependents keep working. |

Costs to be honest about: it is one more plugin for players to download. MenuKit falls under "Input
or menu customisation" (subject to review), though any plugin that adds menu entries is already in
that category.

If you already have your own menu code, [docs/migrating.md](docs/migrating.md) shows a real plugin's
menu code before and after.

## Reference

### `menukit` functions

| Function | What it does |
|---|---|
| `menukit.For(name)` | Returns your plugin's handle. `name` is your plugin's name: it sets the order of entries between plugins and appears in error messages. Calling `For` again with the same name drops everything the old handle held and returns a new handle; the old handle then ignores calls (and logs that once). This keeps a reloaded plugin from leaving duplicate entries. |
| `menukit.Problems()` | A list of every error MenuKit has caught, for all plugins. Each item: `owner` (plugin name), `id` (rule id, or `"OnBuild"`, `"OnOpen"`, `"OnClose"`, `"OnSelect"`), `where` (`"label"`, `"when"`, `"action"`, or the handler name), `message` (the first error), `count`, `disabled` (switched off yet). |
| `menukit.Plain(text)` | `text` without the game's tags. `<col=...>` and other tags are removed, `<lt>`, `<gt>` and `<nbsp>` become `<`, `>` and a space, and surrounding spaces are trimmed. Anything that is not a string gives `""`. |
| `menukit.FindNPC(target)` | The live NPC that a target points at, looked up again by `uid`. Returns `nil` if the target is not an NPC or the NPC is gone. Targets never hold game objects, so use this when you need the NPC itself. |
| `menukit.version` | `"1.0.0"` |

### Handle methods

| Method | What it does |
|---|---|
| `menu:Add(rule)` | Adds a menu rule (fields below). Raises an error at once if the rule is wrong. |
| `menu:Remove(id)` | Removes your rule with that `id`. Does nothing if there is none. |
| `menu:Clear()` | Removes all your rules and all four handlers (`OnBuild`, `OnOpen`, `OnClose`, `OnSelect`). |
| `menu:OnBuild(fn)` | `fn(build)` runs each time a menu is built. See [Advanced use](#advanced-use-onbuild). |
| `menu:OnOpen(fn)` | `fn(targets)` runs when a right-click menu opens. See [Events](#events). |
| `menu:OnClose(fn)` | `fn()` runs when the menu closes. |
| `menu:OnSelect(fn)` | `fn(target, verb)` runs when any entry is chosen. |

Each `On...` method keeps one function per handle. Setting it again replaces it, `nil` removes it,
and setting it gives it a clean error record. Anything else raises
`menukit: OnSelect needs a function or nil` (with that method's name).

Changes you make while a menu is being built, or from inside one of your own functions, apply from
the next menu.

### Rule fields

| Field | Required | Value |
|---|---|---|
| `id` | yes | A non-empty string, unique within your plugin. |
| `on` | yes | What must be in the menu: `"npc"`, `"scenery"`, `"grounditem"`, `"player"`, `"tile"`, `"item"`, `"component"` or `"any"` (table below). |
| `label` | yes | The entry's text, or `function(target)` that returns it. A function may return `nil` or `""` for "no entry this time". Returning anything else that is not a string counts as an error. `<col=rrggbb>` works in labels. |
| `action` | yes | `function(target)`, run when the player chooses the entry. |
| `keys` | no | Modifier keys that must be held, for example `"shift"`, `"ctrl"`, `"alt"`, `"shift+ctrl"`. Not case-sensitive; spaces are allowed. Leave it out to show the entry whatever is held. |
| `when` | no | `function(target)`. Return false or `nil` to leave the entry out. |
| `subject` | no | `true` (default) adds the target's name after the label in the game's colour, so `"Mark"` shows as `Mark Goblin`. `false` shows the label alone. Targets without a name (a tile, an interface component) always show the label alone. |
| `per` | no | `"subject"` (default): one entry per subject. `"name"`: one entry per distinct name. |

Each function gets its own copy of the target, so you can change it freely.

`menu:Add` raises one of these errors when a rule is wrong:

```text
menukit: Add needs a table
menukit: Add: 'id' must be a non-empty string
menukit: Add: id 'mark' is already used by this plugin
menukit: Add: 'on' must be one of npc, scenery, grounditem, player, tile, item, component, any
menukit: Add: 'label' must be a string or a function
menukit: Add: 'action' must be a function
menukit: Add: 'when' must be a function
menukit: Add: 'per' must be "subject" or "name"
menukit: Add: 'subject' must be true or false
menukit: Add: keys: keys must not be empty
menukit: Add: keys: unknown key 'control'
menukit: Add: keys: key 'shift' given twice
```

`menukit.For` raises `menukit: For needs the plugin's name` when the name is not a non-empty string.

### `on` values and `target` fields

| `on` | Matches | `target` fields (all plain values) |
|---|---|---|
| `"npc"` | an NPC | `name`, `rawName`, `uid`, `configID`, `x`, `z` |
| `"scenery"` | a tree, door, bank chest (the API calls these Locs) | `name`, `rawName`, `configID`, `x`, `z` |
| `"grounditem"` | an item on the floor | `name`, `rawName`, `itemID`, `x`, `z` |
| `"player"` | another player (never yourself) | `name`, `rawName`, `uid` |
| `"tile"` | the ground (the game's "Walk here" entry) | `x`, `z`, `fromMinimap` |
| `"item"` | an item in an interface (backpack, bank) | `name`, `rawName`, `itemID`, `interfaceID`, `staticID`, `dynamicID` |
| `"component"` | any interface component | `text`, `interfaceID`, `staticID`, `dynamicID`, plus `categoryID` for a plain component or `itemID` when it holds an item |
| `"any"` | every menu | `kind` plus that kind's fields |

Every target has `kind`: one of the `on` values above (never `"any"`), or `"none"`.

- `name` is the plain name. `rawName` is the same text with the game's tags, as the menu shows it.
- `x` and `z` are the tile (grid) coordinates.
- `fromMinimap` is true when the menu was opened on the minimap.
- An item in an interface also counts as a component, so `on = "component"` matches it too.
- Targets never hold game objects (entities, menu entries). Use `menukit.FindNPC(target)` when you
  need the NPC itself; it returns `nil` if the NPC has gone.

### Matching rules

These rules are fixed for every 1.x version.

- **Anywhere in the menu.** A rule matches when something of its kind is anywhere in the menu, not
  only on top. A right-click lists everything under the cursor, so `on = "tile"` matches every menu
  that has a Walk entry, including one opened on an NPC. This is how the game's own entries behave.
- **One entry per subject.** With several subjects of the kind (a crowd of goblins) the entry is
  offered once per subject, in menu order from the top, at most 3 per rule. (MenuKit takes the first
  3 subjects, then runs `when` and `label` on them; a fourth is not tried.) Subjects are told apart
  by: NPC and player `uid`; scenery `configID` + tile; ground item `itemID` + tile; item and
  component by their component IDs. `per = "name"` offers it once per distinct name instead.
- **`"any"`** is offered once per menu. Its target is the topmost subject that is not Walk or Cancel;
  failing that the tile; in a Cancel-only menu `target.kind` is `"none"`.
- **`keys` match exactly.** `"shift"` means Shift and no other modifier, so a `"shift"` rule and a
  `"shift+ctrl"` rule can coexist. A rule with no `keys` shows whatever is held. While the game is
  using the keyboard (for example while you type in a text box), MenuKit counts no keys as held.

### Where entries go

- Every entry MenuKit adds sits directly above Cancel.
- Plugins are ordered by the name given to `For` (plain text order, so capitals come first). Within a
  plugin, entries come in the order the rules were added, then the entries from `OnBuild`.
- MenuKit never makes an entry the left-click option. If Cancel is the top line, MenuKit keeps its
  entries below Cancel. In a menu with no Cancel, its entries never go on top.
- MenuKit only moves the entries it adds. It never moves an entry it did not add on purpose; when it
  moves its own entry past others, those shift by one line and keep their order.
- If the client refuses an entry, MenuKit skips it and carries on.
- Two plugins may add entries with the same text. Each is placed, and each runs its own plugin's
  action.

### Errors

Every function you give MenuKit runs inside `pcall`. A failing function never breaks the menu for
other plugins.

- The first error of each kind is logged once: `menukit: my-plugin/mark label failed: <message>`.
- A rule is switched off after **3** errors in its `label` (or 3 in its `when`), or after **1**
  error in its `action`. It stays off until you add it again (`Remove` then `Add`, or `For` again).
- A handler (`OnBuild`, `OnOpen`, `OnClose`, `OnSelect`) is switched off after **3** errors. It stays
  off until you set it again. An error in the action of an entry added with `build:Add` counts
  against `OnBuild` and switches it off at once.
- `menukit.Problems()` lists every error caught, switched off or not.

### Advanced use: `OnBuild`

```lua
menu:OnBuild(function(build)                -- runs every menu build; for cases the table form cannot express
    local tile = build:Target("tile")
    if tile then build:Add("Customise tile", customise, tile) end
    -- build.miniMenu is the raw client object (for a PrettyUI submenu, see the recipe below)
end)
```

| In `build` | What it does |
|---|---|
| `build:Target(kind)` | A copy of the first target of that kind in this menu (topmost), or `nil`. `build:Target("any")` never returns `nil`: in a Cancel-only menu it returns a target of kind `"none"`. |
| `build:Add(label, action, target)` | Adds an entry. `label` must be a non-empty string; it is used as it is (no name added). `action(target)` runs when it is chosen, with the `target` you passed (or `nil`). |
| `build.miniMenu` | The client's own menu object, for anything else. |

Entries added through `build:Add` are placed like any other.

`build:Add` raises `menukit: Add: label must be a non-empty string` or
`menukit: Add: action must be a function` inside your `OnBuild`, so a wrong call counts as an
`OnBuild` error.

`OnBuild` runs on every menu build, which is about 50 times a second while the menu is closed.
Keep it light. While any plugin has an `OnBuild`, MenuKit reads the menu on every build.

Entries you add yourself through `build.miniMenu:Add` are yours to place: MenuKit leaves entries it
did not add alone.

### Events

```lua
menu:OnOpen(function(targets) end)          -- what the menu was opened on
menu:OnClose(function() end)
menu:OnSelect(function(target, verb) end)   -- any entry chosen, the game's included
```

- **`OnOpen`** runs when a right-click menu opens. `targets` is a list of everything in it, topmost
  first, one per subject, built by the same rules as entry targets; the tile, if there is one, comes
  last. An empty list means a Cancel-only menu.
- **`OnClose`** runs when the menu closes, whether or not an entry was chosen.
- **`OnSelect`** runs when any entry is chosen: from an open menu, or by a plain left-click or tap,
  which never opens a menu. `target` is that entry's subject. `verb` is its verb with tags removed
  ("Attack", "Walk here").
  - For an entry added by a rule, `target` is the one its action received and `verb` is the rule's
    label without the name (`"Mark"`).
  - For an entry added with `build:Add`, `target` is the one you passed (kind `"none"` if you passed
    none) and `verb` is the whole label.
  - For an entry another plugin added by itself, and for Cancel, `target.kind` is `"none"`.
- After every plugin-entry click the client also reports a Cancel that the player did not choose.
  MenuKit drops it, so `OnSelect` fires once per choice. A Cancel the player really clicks is still
  reported.
- Each handler gets its own copy of the targets.
- MenuKit listens to the client's menu events only while some plugin has a handler for them, so an
  event nobody uses costs nothing.
- `OnSelect` can fire several times a second during normal play. Keep it light.
- These only watch. A handler cannot change or cancel the choice.

## Recipes

### Mark an NPC

The label changes with what you have marked. This is the [example plugin](examples/mark-npcs/main.lua).

```lua
local menu = menukit.For("mark-npcs")
local marked = {} -- uid -> true

menu:Add({
    id = "mark",
    on = "npc",
    keys = "shift",
    label = function(target)
        if marked[target.uid] then return "Unmark" end
        return "Mark"
    end,
    action = function(target)
        if marked[target.uid] then marked[target.uid] = nil else marked[target.uid] = true end
    end,
})
```

### Shift + right-click a tile

```lua
menu:Add({
    id = "tile",
    on = "tile",
    keys = "shift",
    label = "Mark tile",
    action = function(target)
        log("Tile " .. target.x .. ", " .. target.z)
    end,
})
```

A tile has no name, so the entry reads just `Mark tile`. It matches every menu with a "Walk here"
entry, including one opened on an NPC.

### An entry on backpack items

The backpack is interface 1473.

```lua
menu:Add({
    id = "note",
    on = "item",
    label = "Note",
    when = function(target) return target.interfaceID == 1473 end,
    action = function(target)
        log("Item " .. target.name .. " has ID " .. target.itemID)
    end,
})
```

### A label that changes

A label function runs each time the menu is built. Return a different text, or `nil` for no entry.

```lua
local favourites = {} -- name -> true

menu:Add({
    id = "favourite",
    on = "scenery",
    label = function(target)
        if target.name == "" then return nil end -- nothing to favourite
        if favourites[target.name] then return "Unfavourite" end
        return "Favourite"
    end,
    action = function(target)
        favourites[target.name] = not favourites[target.name] or nil
    end,
})
```

### Clean up on shutdown

```lua
function PluginShutdown()
    menu:Clear()
end
```

If your plugin already has a `PluginShutdown`, add `menu:Clear()` to it. This is required: see
[Quick start](#quick-start).

### A PrettyUI submenu through `OnBuild`

[PrettyUI](https://github.com/PrettyRS/prettyui) draws submenus. Your plugin must also depend on
PrettyUI. This recipe has not been checked in game yet for 1.0.0.

The obvious way is to call PrettyUI from inside `OnBuild`:

```lua
menu:OnBuild(function(build)
    local npc = build:Target("npc")
    if not npc then return end
    prettyui.MiniMenu.AddSubmenu(build.miniMenu, "Tag " .. npc.name, {
        { label = "Red", action = function() log("Red: " .. npc.name) end },
        { label = "Blue", action = function() log("Blue: " .. npc.name) end },
    })
end)
```

**This fails silently if MenuKit was turned on before PrettyUI.** PrettyUI clears its submenus at the
start of each menu build, in its own menu handler. The client runs each plugin's handler in the order
the plugins were turned on. If MenuKit's handler runs first, PrettyUI then clears the submenu you just
added: the line appears, but the submenu never opens. Nothing in your plugin can change that order.

The safe way: let `OnBuild` only pick the target, and add the submenu from your own menu handler.
Your plugin is turned on after both libraries it depends on, so its handler runs after theirs.

```lua
local tagNPC -- set by OnBuild, used by our own handler in the same menu build

menu:OnBuild(function(build)
    tagNPC = build:Target("npc")
end)

Event.MiniMenuReady.Subscribe("my-plugin", function(e)
    local npc = tagNPC
    tagNPC = nil
    if not npc then return end
    prettyui.MiniMenu.AddSubmenu(e.miniMenu, "Tag " .. npc.name, {
        { label = "Red", action = function() log("Red: " .. npc.name) end },
        { label = "Blue", action = function() log("Blue: " .. npc.name) end },
    })
end)

function PluginShutdown()
    Event.MiniMenuReady.Unsubscribe("my-plugin")
    menu:Clear()
end
```

Either way, PrettyUI places the submenu's line itself (its `position` option), not MenuKit.

## Testing your plugin

MenuKit ships a fake game client and a loader, so you can test your plugin's menu entries with plain
Lua, outside the game. You need a copy of the MenuKit repository; the example below assumes it sits
next to yours as `../menukit`.

```lua
-- tests/test_menu.lua in your plugin, run from your repository's root
package.path = "../menukit/testing/?.lua;" .. package.path
local FakeMenuKit = require("fake_menukit")

local mk, Fake = FakeMenuKit.load("../menukit") -- a fresh MenuKit and fake client on every call
menukit = mk                                    -- the global your plugin uses
dofile("src/main.lua")                          -- your plugin

Fake.keys{ shift = true }
local m = Fake.rightClick(Fake.menu({           -- lines are listed bottom line first
    Fake.cancel(),
    Fake.walk{ x = 3200, z = 3200 },
    Fake.npc{ name = "Goblin", uid = 1, level = 2 },
}))
-- Fake.labels(m) lists the lines top first, tags removed:
-- { "Attack Goblin (level: 2)", "Walk here", "Mark Goblin", "Cancel" }
Fake.click(m, "Mark Goblin")                    -- runs your action, then the menu events
```

What the fake gives you:

| Function | What it does |
|---|---|
| `FakeMenuKit.load(root)` | Installs a fresh fake client and loads MenuKit from `root/src`. Returns `menukit, Fake`. Call it at the start of every test so nothing leaks between tests. |
| `Fake.menu(entries, opts)` | A fake menu. `entries` are listed bottom line first. `opts.addAt` (`"bottom"`, `"aboveCancel"` or `"top"`) sets where the client puts added entries; the default is `"bottom"`. |
| `Fake.cancel()`, `Fake.walk{ x, z, fromMinimap }` | Cancel and "Walk here" lines. |
| `Fake.npc{ name, uid, configID, x, z, level, verb }` | An NPC line (the verb defaults to "Attack"). |
| `Fake.loc{ name, configID, x, z, verb }` | A scenery line. |
| `Fake.grounditem{ name, itemID, x, z, verb }` | A ground item line. |
| `Fake.player{ name, uid, verb }` | Another player's line. |
| `Fake.item{ name, itemID, interfaceID, staticID, categoryID, dynamicID, verb }` | An item in an interface. |
| `Fake.component{ text, interfaceID, staticID, categoryID, dynamicID, verb }` | An interface component. |
| `Fake.pluginEntry(label)` | A line added by a plugin that does not use MenuKit. |
| `Fake.keys{ shift, ctrl, alt, blocked }` | Sets which modifier keys are held. |
| `Fake.rightClick(menu)` | Builds the menu (your rules run) and opens it. Returns the menu. |
| `Fake.labels(menu)` | The menu's lines, top first, tags removed. |
| `Fake.click(menu, text)` | Chooses the line with that text: runs it, then reports the choice and the close, like the client. |
| `Fake.leftClick(entry)` | Reports a plain left-click on a line, without a menu. |
| `Fake.logs` | Every line logged with `log`. |

Your plugin and MenuKit share one Lua state in tests, so your `PluginShutdown` replaces MenuKit's.
That is fine: call yours.

## FAQ

**What does it cost while I play?** The game builds the menu about 50 times a second while it is closed,
and never while it is open. If no rule could apply (no rules, or the right keys are not held) and no
plugin has an `OnBuild`, MenuKit stops before reading the menu, so it costs almost nothing. Otherwise
it reads the menu once for all plugins, and a rule whose kind is not in the menu runs none of your
code.

**How do my entries order against plugins that don't use MenuKit?** The client runs each plugin's
menu code in the order the plugins were turned on, so MenuKit cannot always run last. It never moves
entries it did not add. Entries from plugins that do not use MenuKit may sit below Cancel, or between
MenuKit's entries and Cancel.

**Which moderation category is it in?** "Input or menu customisation", like any plugin that adds menu
entries. MenuKit's entries only ever run Lua functions; it never adds an entry that sends anything to
the server, never makes an entry the left-click option, and never moves entries it did not add.

**Can I set the left-click option?** Not in 1.x. MenuKit cannot reliably tell your plugin's own
interface from a game one, and this is the one path that could take over a player's left-click. If
you need it on your own interface, add and move that entry yourself inside `OnBuild` with
`build.miniMenu:Add` and `build.miniMenu:Swap`. MenuKit leaves entries it did not add alone.

**My entry does not show.** Check `menukit.Problems()` and the log for `menukit:` lines. A rule that
kept failing is switched off. Check `keys` too: `"shift"` does not match while Ctrl is also held.

## Licence

MIT. See [LICENSE](LICENSE).
