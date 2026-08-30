#!/usr/bin/env python3
"""Exportiert fuer jedes Level eine kuerzeste Solver-Loesung (bei Budget par)
nach tools/dev/solutions.json — Futter fuer tools/dev/replay_all.gd, das die
Loesungen durch die ECHTEN Spielregeln (PuzzleRules) nachspielt.

Aufruf: python tools/solver/export_solutions.py
"""

from __future__ import annotations

import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
OUT = os.path.join(ROOT, "tools", "dev", "solutions.json")


def main() -> int:
    out = {}
    for path in sorted(glob.glob(os.path.join(LEVELS, "w*_*.txt"))):
        level_id = os.path.basename(path).rsplit(".", 1)[0]
        d = solver.parse(open(path, encoding="utf-8").read(), level_id)
        if d.error:
            print(f"{level_id}: PARSE-FEHLER {d.error}")
            return 1
        r = solver.solve(path)
        if not r["solvable"]:
            print(f"{level_id}: UNLOESBAR")
            return 1
        actions = solver.trace_solution(d, r["par_solver"])
        out[level_id] = {"par": r["par_solver"], "actions": actions}
        print(f"{level_id}: par {r['par_solver']}, {len(actions)} Aktionen")
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f)
    print(f"{len(out)} Loesungen -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
