#!/usr/bin/env python3
"""Abwechslungs-Test (Runde 3, D5):

1. Keine drei aufeinanderfolgenden Level einer Welt mit identischem
   Mechanik-Set (aus dem `mechanics:`-Header).
2. Keine doppelte Ideenzeile innerhalb einer Welt (aus docs/LEVELS.md,
   Zeilenformat: `wN_MM | <Idee> | ...`).
3. Jedes Spiel-Level hat eine Ideenzeile in docs/LEVELS.md.

Aufruf: python tools/solver/check_variety.py
"""

from __future__ import annotations

import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
LEVELS_MD = os.path.join(ROOT, "docs", "LEVELS.md")


def main() -> int:
    failures = 0
    worlds: dict[int, list[tuple[str, frozenset]]] = {}
    for path in sorted(glob.glob(os.path.join(LEVELS, "w*_*.txt"))):
        lid = os.path.basename(path).rsplit(".", 1)[0]
        world = int(lid[1:].split("_", 1)[0])
        mechs = frozenset()
        for line in open(path, encoding="utf-8"):
            m = re.match(r"#\s*mechanics:\s*(.+)", line)
            if m:
                mechs = frozenset(x.strip() for x in m.group(1).split(","))
        worlds.setdefault(world, []).append((lid, mechs))

    for world, rows in sorted(worlds.items()):
        for i in range(len(rows) - 2):
            a, b, c = rows[i], rows[i + 1], rows[i + 2]
            if a[1] and a[1] == b[1] == c[1]:
                print(f"FAIL {a[0]}..{c[0]}: drei Level in Folge mit "
                      f"identischem Mechanik-Set {sorted(a[1])}")
                failures += 1

    ideas: dict[str, str] = {}
    if os.path.exists(LEVELS_MD):
        for line in open(LEVELS_MD, encoding="utf-8"):
            m = re.match(r"\s*(w\d+_\d+)\s*\|\s*([^|]+)", line)
            if m:
                ideas[m.group(1)] = m.group(2).strip().lower()
    per_world_ideas: dict[int, dict[str, str]] = {}
    for world, rows in sorted(worlds.items()):
        seen: dict[str, str] = {}
        for (lid, _mechs) in rows:
            idea = ideas.get(lid)
            if idea is None:
                print(f"FAIL {lid}: keine Ideenzeile in docs/LEVELS.md")
                failures += 1
                continue
            if idea in seen:
                print(f"FAIL {lid}: Ideenzeile doppelt mit {seen[idea]}: '{idea}'")
                failures += 1
            seen[idea] = lid
        per_world_ideas[world] = seen

    print("check_variety:", "GRUEN" if failures == 0 else f"{failures} FEHLER")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
