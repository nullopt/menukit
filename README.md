# MenuKit

A shared right-click menu library for RuneScape 3 Client API plugins. Your plugin adds a menu entry
in about 8 lines instead of 70-320: MenuKit places it just above Cancel, groups it with your other
entries, orders every plugin's entries the same way each time, hands your action a ready `target`
(kind, clean name, IDs, tile) and catches errors so one plugin's bug never breaks the menu for the
others. Modifier keys (`keys = "shift"`), menu events with targets and a fake for offline tests are
built in.

Status: in development.
