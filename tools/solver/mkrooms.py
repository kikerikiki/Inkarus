#!/usr/bin/env python3
"""Schreibt Raeume und Manifeste aus einer kompakten Bauplan-Datei.

Bauplan (Text):
    == w01_03 | Türme | normal
    -- Ideenzeile des Raums            (optional: "par 2 ink 3 radius 2 wet wind -1 hint throw 4,4")
                                       (Welt 3/4: "fold inverse", "bamboo 2";
                                        jedes "schluessel wert"-Paar wird zum Raum-Header)
                                       (Lauf T4 B: "frog_mood 1", "frog_uses 3",
                                        "fold_of w01_02_01", "skin 2")
                                       (Lauf T5: "free true" oder "free" allein fuer
                                        den letzten Raum, "rain 3 skin 4" im Bonus)
    @ par 2 ink 3
    #########
    #S.....E#
    #########
    -- naechste Ideenzeile
    ! irrweg: Der Spieler wird X versuchen, und das scheitert, weil Y.
    ! gedanke: Erst wenn er Z begreift, geht es.
    ! strafe: Was beim Irrweg passiert.
    ! art: reihenfolge        (Irrweg-Art, eine aus check_rooms.ARTEN)
    ...
Die "!"-Zeilen (Runde 6, Phase 3) wandern als Kommentar ins Manifest:
"# irrweg <raum>: ...". Das Spiel ignoriert sie, levels.py liest sie.
Jeder Block nach "--" ist ein Raum des Levels; "@"-Zeile traegt die Header.
Aufruf: python tools/solver/mkrooms.py <bauplan.txt>
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LEVELS = os.path.join(os.path.dirname(os.path.dirname(HERE)), "game", "levels")


def flush_level(level, rooms):
    if level is None:
        return
    lid, name, ltype = level
    lines = [f"# name: {name}", f"# type: {ltype}"]
    for i, (idea, head, grid, extra) in enumerate(rooms, 1):
        rid = f"{lid}_{i:02d}"
        lines.append(f"{rid} | {idea}")
        for key, value in extra:
            lines.append(f"# {key} {rid}: {value}")
        out = [f"# name: {name} {i}"]
        tokens = head.split()
        k = 0
        while k < len(tokens):
            key = tokens[k]
            if key == "wet":
                out.append("# wet: on")
                k += 1
            elif key == "wetlock":
                out.append("# wet: forever")
                k += 1
            elif key == "free" and (k + 1 >= len(tokens) or tokens[k + 1] not in ("true", "false")):
                # Lauf T5, 1.2: der letzte Raum; "free" allein heisst "free true"
                out.append("# free: true")
                k += 1
            elif key == "hint":
                out.append(f"# hint: {tokens[k + 1]} {tokens[k + 2]}")
                k += 3
            else:
                if k + 1 >= len(tokens):
                    raise SystemExit(f"{rid}: '@'-Zeile: '{key}' ohne Wert")
                out.append(f"# {key}: {tokens[k + 1]}")
                k += 2
        with open(os.path.join(LEVELS, "rooms", rid + ".txt"), "w",
                  encoding="utf-8", newline="\n") as f:
            f.write("\n".join(out + grid) + "\n")
    with open(os.path.join(LEVELS, lid + ".level"), "w", encoding="utf-8",
              newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print(f"{lid}: {len(rooms)} Raeume")


def main() -> int:
    level, rooms, cur = None, [], None
    for raw in open(sys.argv[1], encoding="utf-8").read().split("\n"):
        line = raw.rstrip()
        if line.startswith("== "):
            if cur:
                rooms.append(tuple(cur))
            flush_level(level, rooms)
            parts = [p.strip() for p in line[3:].split("|")]
            level, rooms, cur = (parts[0], parts[1], parts[2] if len(parts) > 2 else "normal"), [], None
        elif line.startswith("-- "):
            if cur:
                rooms.append(tuple(cur))
            cur = [line[3:].strip(), "", [], []]
        elif line.startswith("@ "):
            cur[1] = line[2:].strip()
        elif line.startswith("! ") and cur is not None:
            key, _, value = line[2:].partition(":")
            cur[3].append((key.strip(), value.strip()))
        elif line.strip() and cur is not None:
            cur[2].append(line)
    if cur:
        rooms.append(tuple(cur))
    flush_level(level, rooms)
    return 0


if __name__ == "__main__":
    sys.exit(main())
