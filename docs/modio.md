# MenuKit (mod.io description)

MenuKit lets other plugins add their own entries to your right-click menu, neatly placed just above
Cancel. It does nothing on its own: you install it because another plugin needs it.

<!-- GIF here -->

## For plugin developers

Add MenuKit to your `plugin.json`:

```json
"requiredDependencies": { "menukit": <mod.io ID> }
```

While developing, with MenuKit in your `dev_plugins/menukit` folder, use `{ "menukit": "menukit" }`.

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

Hold Shift and right-click an NPC: the menu shows `Mark <name>` just above Cancel.

**`menu:Clear()` in `PluginShutdown` is required.** Without it, your entries stay in the menu after
your plugin is turned off, and clicking one fails.

Full documentation, the reference tables, recipes and a fake client for offline tests:
https://github.com/nullopt/menukit
