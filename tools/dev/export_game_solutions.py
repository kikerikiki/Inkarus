#!/usr/bin/env python3
"""Lauf N5, Strang L: Kopie der Lösungen fürs Spiel.

Liest tools/dev/solutions.json und schreibt game/data/loesungen.json: je Raum nur die
Züge der Hauptlösung ("actions", Format wie in replay_all.gd: ["m",dx] ["c",dy] ["t",[x,y]]
["s",[x,y]]). Danach vergleicht es mit den Raumdateien aller ausgelieferten Welten
(game/levels/w*.level) und meldet Räume ohne Lösung (Exit 1).

  python tools/dev/export_game_solutions.py [--check]
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools" / "dev" / "solutions.json"
DST = ROOT / "game" / "data" / "loesungen.json"
LEVELS = ROOT / "game" / "levels"


def room_ids():
    """Alle Raum-IDs der ausgelieferten Level (Manifest: Zeilen 'w01_01_01 | Text')."""
    ids = []
    for f in sorted(LEVELS.glob("w*.level")):
        for line in f.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^(w\d\d_\d\d_\d\d)\s*\|", line)
            if m:
                ids.append(m.group(1))
    return ids


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    src = json.loads(SRC.read_text(encoding="utf-8"))
    out = {rid: entry["actions"] for rid, entry in sorted(src.items())}
    text = json.dumps(out, separators=(",", ":"), ensure_ascii=False) + "\n"
    if "--check" in sys.argv:
        if not DST.exists() or DST.read_text(encoding="utf-8") != text:
            print("loesungen.json ist veraltet")
            return 1
    else:
        DST.write_text(text, encoding="utf-8")
    ids = room_ids()
    missing = [r for r in ids if r not in out or not out[r]]
    extra = [r for r in out if r not in set(ids)]
    print("Räume: %d, mit Lösung: %d, ohne: %d, überzählige Lösungen: %d"
          % (len(ids), len(ids) - len(missing), len(missing), len(extra)))
    for r in missing:
        print("FEHLT", r)
    for r in extra:
        print("ÜBERZÄHLIG", r)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
