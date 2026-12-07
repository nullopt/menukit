"""Print the latest report the plugin saved via PersistentDB.

Usage: python tools/read-report.py [key]   (default key: menukit_beta)
Reads the Beta client's plugin database read-only.
"""
import sqlite3
import sys

DB = "C:/ProgramData/Jagex/RuneScape-BETA/plugins/PluginData.db"
key = sys.argv[1] if len(sys.argv) > 1 else "menukit_beta"

conn = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
rows = conn.execute("SELECT PluginID, Type, Value FROM DataStore WHERE Key = ?", (key,)).fetchall()
if not rows:
    print(f"No '{key}' entry yet. Use the plugin in-game first; the client may only write the DB on plugin "
          f"disable/client close.")
    sys.exit(1)
for plugin_id, value_type, value in rows:
    text = value.decode("utf-8", "replace") if isinstance(value, bytes) else str(value)
    print(f"--- plugin={plugin_id} type={value_type}")
    print(text)
