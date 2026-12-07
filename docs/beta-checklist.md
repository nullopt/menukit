# MenuKit in-game checklist (Beta client)

This is the test run for MenuKit 1.0.0 in the RuneScape Beta client. Each step says what to do and what to
look for. The two test plugins write what they see to the client's plugin database; read it afterwards.

## Setup

1. Junctions in `C:\ProgramData\Jagex\RuneScape-BETA\dev_plugins`:

   | Folder | Points to |
   |---|---|
   | `menukit` | `src/` |
   | `menukit-beta-a` | `beta/menukit-beta-a` |
   | `menukit-beta-b` | `beta/menukit-beta-b` |
   | `menukit-example` | `examples/mark-npcs` |

2. In the client console run `prf` (the manifests are new).
3. Turn on, in this order: `menukit`, then `menukit-beta-a`, `menukit-beta-b`, `menukit-example` (`pon <name>`).
   MenuKit must be on first. If an entry does not appear, `prl <name>` that plugin.
4. Stand somewhere with an NPC, a tree, a few players if possible. Drop a cheap item on the floor.

**Every `A:` entry needs Shift held** (steps 2, 3, 5 and 7); without Shift only Beta B's entries show.

**Save the reports as you go.** A report keeps the last 300 lines, and a reload adds a `--- reloaded ---` line but keeps the old lines. After steps 2, 5 and 6, run
`python tools/read-report.py menukit_beta > beta-step<N>.txt` and `python tools/read-report.py menukit_beta_b > beta-b-step<N>.txt`
(N = the step number), so nothing is lost.

Reports: `python tools/read-report.py menukit_beta` (Beta A) and `python tools/read-report.py menukit_beta_b`
(Beta B). They hold the last 300 lines and are saved after every line, so you can read them while the
client runs.

## Steps

1. **Placement.** Right-click an NPC. Look for `B: npc <name>` directly above Cancel (Beta B has no keys,
   so it shows without Shift). Also look for `B: throws <name>` in the same group.
2. **Every target kind.** Hold Shift and right-click each of these, and each time click the `A:` entry that
   fits (`A: npc`, `A: scenery`, `A: grounditem`, `A: player`, `A: tile`, `A: item`, `A: component`; the
   `A: any` entry also appears each time and may be clicked once or twice). Targets, in order: an NPC, a
   tree, the item you dropped, another player, the bare ground, a backpack item, an interface button
   (for example a tab). The `A:` entries must appear just above Cancel, and each click must add one
   `A: action <kind> | ...` line to the Beta A report.
3. **Left-click.** Left-click an NPC (Attack). Then right-click an NPC and choose a game entry (for
   example Examine). Look in the Beta A report for an `OnSelect` line each time, with the verb and a
   target of kind `npc`.
4. **Errors are contained.** Right-click an NPC and click `B: throws`. Right-click again: `B: throws` must
   be gone, and `B: npc` must still be there. The Beta B report shows a `problem ... id=throws
   where=action ... disabled=true` line on that same right-click (the one where `B: throws` is missing).
5. **One event per choice.** Hold Shift, right-click an NPC and choose `A: npc`. Then right-click again and
   choose Cancel. In the Beta A report there must be exactly one `OnSelect` for the first choice (a verb that starts with `A: npc`) and exactly one for the second (`Cancel`). Not two for the first.
6. **Example plugin.** Hold Shift, right-click an NPC and choose `Mark <name>`. Right-click it again: the
   entry now reads `Unmark <name>`. Choose it; it reads `Mark` again. The client log shows
   `You chose ...` lines.
7. **Reload.** In the console run `prl menukit-beta-a`. Hold Shift, right-click an NPC: every `A:` entry
   appears once, not twice.
8. **Other plugins.** If you have Menu Entry Swapper, turn it on, and run plugins that use PrettyUI
   alongside. Right-click various things. Write down anything odd: missing, doubled or reordered
   entries, errors in the console.
9. **PrettyUI submenu (needs PrettyUI).** Beta A adds two submenus when PrettyUI is on, only while Shift is
   held over an NPC: `A: robust submenu <name>` (the README's robust recipe) and `A: direct submenu <name>`
   (the direct form inside `OnBuild`). Test both enable orders. For each, note whether each submenu
   opens and its Red/Blue entries add a `A: submenu ...` report line:
   - (a) PrettyUI turned on before MenuKit: `pon prettyui`, `pon menukit`, `pon menukit-beta-a`.
   - (b) MenuKit turned on before PrettyUI: `pon menukit`, `pon prettyui`, `pon menukit-beta-a`.
   (Turn everything off between the two orders; remember the library `prl` turns its dependents off.)
   The README says the direct form fails in (b) and the robust form works in both. Record which of the
   four combinations work.
10. **Cancel entry facts.** Choose Cancel on purpose from a menu (as in step 5). In the Beta A report, find
    the `A: OnSelect verb=[...]` line for it. Record the verb text (the docs assume `Cancel`) and the
    target `kind` (the docs assume `none`).
11. **Ground item and player targets.** In the step 2 report lines, `A: action grounditem | ...` and
    `A: action player | ...` list every field. Compare them with the target table in README.md
    (`grounditem`: `name`, `rawName`, `itemID`, `x`, `z`; `player`: `name`, `rawName`, `uid`; plus `kind`).
    Note any missing field, extra field, empty value or odd value (for example a name with tags left in,
    an `x`/`z` that is not the item's tile). Do the same for the other kinds if anything looks off.

## Results

Last run: not yet run.
