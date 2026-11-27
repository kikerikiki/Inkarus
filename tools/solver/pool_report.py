#!/usr/bin/env python3
"""Rohdaten fuer docs/ROOM_POOL.md (Runde 4, F1): pro Bestandslevel Groesse,
Kennzahlen (aus .curve_cache.json), Mechaniken, Ideenzeile und die
Duplikat-Gruppe (gleiches Raster, weniger als 15 % abweichende Zellen, auch
gespiegelt).

Aufruf: python tools/solver/pool_report.py <levelordner> [--json]
"""

from __future__ import annotations

import glob
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import rooms_lib  # noqa: E402


def main() -> int:
    folder = sys.argv[1]
    cache = json.load(open(os.path.join(HERE, ".curve_cache.json"), encoding="utf-8"))
    ideas = {}
    # Die geparkten Welten liegen seit Runde 6 im Archiv neben dem Repo.
    md = os.path.join(ROOT, "..", "Inkarus_archiv", "game", "levels", "_parked_worlds", "LEVELS_RUNDE3.md")
    if not os.path.exists(md):
        md = os.path.join(ROOT, "docs", "LEVELS.md")
    for line in open(md, encoding="utf-8"):
        m = re.match(r"(w\d+_\d+)\s*\|\s*([^|]+)", line)
        if m:
            ideas[m.group(1)] = m.group(2).strip()
    rows = []
    for path in sorted(glob.glob(os.path.join(folder, "w*_*.txt"))):
        text = open(path, encoding="utf-8").read()
        lid = os.path.basename(path)[:-4]
        grid = rooms_lib.grid_of(text)
        mech = ""
        for line in text.split("\n"):
            m = re.match(r"#\s*mechanics:\s*(.+)", line)
            if m:
                mech = m.group(1).strip()
        met = cache.get(hashlib.sha1(text.encode()).hexdigest(), {})
        rows.append({"id": lid, "grid": grid, "cols": len(grid[0]), "rows": len(grid),
                     "mech": mech, "idea": ideas.get(lid, ""), **met})
    # Duplikat-Gruppen
    group = {}
    for i, a in enumerate(rows):
        for b in rows[:i]:
            if rooms_lib.difference(a["grid"], b["grid"]) < 0.15:
                group[a["id"]] = group.get(b["id"], b["id"])
                break
    for r in rows:
        r["dup_of"] = group.get(r["id"], "")
        del r["grid"]
    if "--json" in sys.argv:
        print(json.dumps(rows, ensure_ascii=False))
    else:
        for r in rows:
            print(f"{r['id']} {r['cols']}x{r['rows']} par={r.get('par')} depth={r.get('depth')} "
                  f"minsol={r.get('minsol')} slack={r.get('slack')} dup={r['dup_of'] or '-'} "
                  f"[{r['mech']}] {r['idea'][:70]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
