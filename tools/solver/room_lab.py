#!/usr/bin/env python3
"""Werkbank fuer einzelne Raeume: Kennzahlen und Loesungsweg auf einen Blick.

Aufruf: python tools/solver/room_lab.py <raum.txt> [...] [--trace]
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rooms_lib  # noqa: E402


def fmt(actions) -> str:
    if actions is None:
        return "-"
    out = []
    for a in actions:
        if a[0] == "m":
            out.append("R" if a[1] > 0 else "L")
        elif a[0] == "c":
            out.append("U" if a[1] < 0 else "D")
        elif a[0] == "t":
            out.append(f"T{a[1][0]},{a[1][1]}")
        else:
            out.append(f"S{a[1][0]},{a[1][1]}")
    return " ".join(out)


def main() -> int:
    trace = "--trace" in sys.argv
    for path in [a for a in sys.argv[1:] if not a.startswith("--")]:
        r = rooms_lib.room_metrics(path)
        rid = os.path.basename(path)[:-4]
        if r["error"]:
            print(f"{rid}: PARSE {r['error']}")
            continue
        if not r["solvable"]:
            print(f"{rid}: UNLOESBAR (ink {r['ink']})")
            continue
        flags = []
        if r["par_solver"] != r["par_header"]:
            flags.append(f"PAR-HEADER {r['par_header']}")
        if r["ink_max"] not in (r["par_solver"], r["par_solver"] + 1):
            flags.append("INK")
        if not 4 <= r["shortest"] <= 12:
            flags.append("LAENGE")
        if r["min_solutions"] > 3:
            flags.append("MINSOL")
        if r["no_echo_solvable"]:
            flags.append("OHNE-ECHO")
        if r["slack"] == 0:
            flags.append("slack0")
        if r.get("dead_ends"):
            flags.append(f"sackgassen:{r['dead_ends']}")
        if r["has_drop"] and not r["drop_reachable"]:
            flags.append("TROPFEN-UNERREICHBAR")
        if r["has_drop"] and r["drop_reachable"] and not r["drop_extra"]:
            flags.append("TROPFEN-AUF-DEM-WEG")
        if r["has_secret"] and not r["secret_reachable"]:
            flags.append("X-UNERREICHBAR")
        text = open(path, encoding="utf-8").read()
        tset = ",".join(sorted(rooms_lib.technique_set(text, r))) or "kern"
        print(f"{rid}: par {r['par_solver']} ink {r['ink']} Laenge {r['shortest']} "
              f"minsol {r['min_solutions']} slack {r['slack']} score {r['score']} "
              f"[{tset}] {' '.join(flags)}")
        if r["has_drop"]:
            print(f"    Tropfen: par {r['drop_par']} Laenge {r['drop_len']}")
        if r["has_secret"]:
            print(f"    X: par {r['secret_par']} Laenge {r['secret_len']}")
        # Duplikatregel (< 15 %) und "sieht aus wie" (Hinweis, kein Test)
        import glob
        mine = rooms_lib.grid_of(text)
        dup, look = [], []
        for other in glob.glob(os.path.join(os.path.dirname(path), "w*.txt")):
            if os.path.basename(other) == os.path.basename(path):
                continue
            og = rooms_lib.grid_of(open(other, encoding="utf-8").read())
            name = os.path.basename(other)[:-4]
            d = rooms_lib.difference(mine, og)
            if d < 0.15:
                dup.append(f"{name} {d:.0%}")
            look.append((rooms_lib.likeness(mine, og), name))
        look.sort()
        if dup:
            print("    DUPLIKAT: " + ", ".join(dup))
        if look:
            print("    sieht aus wie: " + ", ".join(f"{n} {v:.0%}" for v, n in look[:2]))
        if trace:
            print("    Weg:    ", fmt(r["actions"]))
            if r["drop_actions"]:
                print("    Tropfen:", fmt(r["drop_actions"]))
            if r["secret_actions"]:
                print("    X:      ", fmt(r["secret_actions"]))
    rooms_lib.save_cache()
    return 0


if __name__ == "__main__":
    sys.exit(main())
