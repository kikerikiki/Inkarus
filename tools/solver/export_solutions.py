#!/usr/bin/env python3
"""Exportiert fuer jeden Raum des Spiels (und die Testraeume) die
Solver-Loesungen nach tools/dev/solutions.json — Futter fuer
tools/dev/replay_all.gd und tools/dev/playthrough_all.gd, die sie durch die
ECHTEN Spielregeln bzw. ueber echte Touch-Ereignisse nachspielen.

Pro Raum: {"par", "actions"} — kuerzeste Loesung bei Budget par.
Mit Tropfen zusaetzlich {"drop_par", "drop_actions"}, mit geheimem Ausgang
{"secret_par", "secret_actions"}.

Aufruf: python tools/solver/export_solutions.py
"""

from __future__ import annotations

import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "tools", "dev", "solutions.json")


def main() -> int:
    paths = []
    for m in levels.all_manifests():
        if m.error:
            print(f"{m.id}: Manifest-Fehler {m.error}")
            return 1
        paths += m.room_paths()
    paths += sorted(glob.glob(os.path.join(levels.ROOMS, "test_rooms_*.txt")))
    out = {}
    for path in paths:
        r = rooms_lib.room_metrics(path)
        if r["error"] or not r["solvable"]:
            print(f"{r['id']}: nicht loesbar ({r['error'] or 'unloesbar'})")
            return 1
        entry = {"par": r["par_solver"], "actions": r["actions"]}
        if r["drop_actions"] is not None:
            entry["drop_par"] = r["drop_par"]
            entry["drop_actions"] = r["drop_actions"]
        if r["secret_actions"] is not None:
            entry["secret_par"] = r["secret_par"]
            entry["secret_actions"] = r["secret_actions"]
        out[r["id"]] = entry
    rooms_lib.save_cache()
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f)
    print(f"{len(out)} Raeume -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
