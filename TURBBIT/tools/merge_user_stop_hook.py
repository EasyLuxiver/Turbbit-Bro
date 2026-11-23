#!/usr/bin/env python3
"""Merge the TURBBIT autonomous Stop hook into user settings (idempotent)."""

import json
from pathlib import Path

SETTINGS = Path.home() / ".claude" / "settings.json"
COMMAND = 'python "d:/GAMESTUDIO/TURBBIT/tools/autonomous_stop_hook.py"'

settings = json.loads(SETTINGS.read_text(encoding="utf-8"))
hooks = settings.setdefault("hooks", {})
stop = hooks.setdefault("Stop", [])
already = any(
    any(COMMAND == str(h.get("command", "")) for h in entry.get("hooks", []))
    for entry in stop if isinstance(entry, dict)
)
if not already:
    stop.append({"hooks": [{
        "type": "command",
        "command": COMMAND,
        "timeout": 10,
        "statusMessage": "Autonomous window check",
    }]})
    SETTINGS.write_text(
        json.dumps(settings, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print("MERGED user Stop hook")
else:
    print("already present")
