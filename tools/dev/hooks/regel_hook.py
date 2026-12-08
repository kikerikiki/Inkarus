"""Hook nach Edit/Write: Wurde eine Regeldatei geändert, laeuft sofort der Paritaetstest.
Bei rot meldet der Hook mit Exit 2 die Fehler an Claude zurueck."""
import json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

REGELDATEIEN = ("solver.py", "puzzle_rules.gd")
# Echter Paritaetsbefehl (siehe CLAUDE.md, Pruefbefehle): Godot-Dump + parity_check.py.
BEFEHL = [sys.executable, os.path.join(ROOT, "tools", "dev", "hooks", "paritaet.py")]

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
pfad = (data.get("tool_input") or {}).get("file_path", "").replace("\\", "/")
if not pfad.endswith(REGELDATEIEN):
    sys.exit(0)
r = subprocess.run(BEFEHL, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
if r.returncode != 0:
    zeilen = (r.stdout + r.stderr).strip().splitlines()[-25:]
    print("Paritaet rot nach Aenderung an " + pfad + ":\n" + "\n".join(zeilen), file=sys.stderr)
    sys.exit(2)
# Gruen: kurze Rueckmeldung an Claude (PostToolUse, additionalContext).
letzte = (r.stdout.strip().splitlines() or ["Paritaet: GRUEN"])[-1]
print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                  "additionalContext": "Regel-Hook nach Aenderung an " + pfad + ": " + letzte}}))
sys.exit(0)
