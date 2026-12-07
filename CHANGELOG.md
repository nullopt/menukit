# Changelog

MenuKit uses semantic versions. There will be no breaking change inside 1.x.

## 1.0.0 (unreleased)

- `menukit.For(name)`: one handle per plugin. Calling it again with the same name replaces the old
  handle and drops its rules, so a reloaded plugin does not leave duplicate entries.
- `menu:Add(rule)`, `menu:Remove(id)`, `menu:Clear()`. Rules are checked when added, with clear
  error messages.
- Rule fields: `id`, `on`, `label` (text or function), `action`, and the optional `keys`, `when`,
  `subject` and `per`.
- `on` kinds: `npc`, `scenery`, `grounditem`, `player`, `tile`, `item`, `component`, `any`. Each
  action gets a plain `target` (kind, clean name, IDs, tile), never a game object.
- Entries are placed directly above Cancel, ordered by plugin name and then by the order rules were
  added. MenuKit never makes an entry the left-click option and never moves entries it did not add.
- One entry per subject, at most 3 per rule; `per = "name"` for one entry per distinct name.
- Modifier keys with exact matching: `keys = "shift"`, `"ctrl"`, `"alt"`, `"shift+ctrl"`, and so on.
- Error isolation: every plugin function runs inside `pcall`. A rule is switched off after 3 errors
  in `label` or `when`, or 1 in `action`; a handler after 3. The first error is logged.
- `menu:OnBuild(fn)` for entries the table form cannot express, with `build:Target`, `build:Add`
  and `build.miniMenu`.
- Menu events: `menu:OnOpen`, `menu:OnClose`, `menu:OnSelect`, with targets, including for the
  game's own entries. The client's extra Cancel after a plugin-entry click is dropped.
- `menukit.Problems()`, `menukit.Plain(text)`, `menukit.FindNPC(target)`, `menukit.version`.
- Costs nothing while no rule could apply: the menu is not read at all.
- `types/menukit.lua` for editor completion.
- `testing/fake_menukit.lua` and `testing/fake_client.lua` for dependents' offline tests.
- Example plugin: `examples/mark-npcs`.
