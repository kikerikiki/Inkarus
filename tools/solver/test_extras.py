#!/usr/bin/env python3
"""Negativ- und Positivtests fuer Tintentropfen '*' und geheimen Ausgang 'X'
(Runde 4, E1). Exit-Code 0 nur, wenn alle Erwartungen stimmen.

Aufruf: python tools/solver/test_extras.py
"""

from __future__ import annotations

import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

CASES = [
    # (Name, Leveltext, erwartete Felder)
    ("Tropfen auf dem Weg ist kein Fund", """
# par: 0
# ink: 1
########
#S.*..E#
########
""", {"solvable": True, "drop_reachable": True, "drop_extra": False}),
    ("Tropfen im Fallschacht wird im Fallen gesammelt", """
# par: 0
# ink: 1
#####
#S.##
##*##
##.E#
#####
""", {"solvable": True, "drop_reachable": True, "drop_extra": False,
      "drop_len": 2}),
    ("Tropfen hinter Mauer ist unerreichbar", """
# par: 0
# ink: 1
########
#S..E#*#
########
""", {"solvable": True, "drop_reachable": False}),
    ("Tropfen kostet ein zusaetzliches Echo", """
# par: 0
# ink: 1
#######
#..*..#
#.....#
#S...E#
#######
""", {"solvable": True, "drop_reachable": False}),
    ("Tropfen ueber einer Statue: Echo extra", """
# par: 0
# ink: 1
########
#......#
#..*...#
#S....E#
########
""", {"solvable": True, "par_solver": 0, "drop_reachable": True,
      "drop_par": 1, "drop_extra": True}),
    ("Tropfen im Umweg zaehlt nicht mehr (Runde 5)", """
# par: 0
# ink: 1
########
#*S...E#
########
""", {"solvable": True, "drop_reachable": True, "drop_par": 0,
      "drop_len": 6, "drop_extra": False}),
    ("Tropfen verlangt ein Echo an anderer Stelle", """
# par: 1
# ink: 1
########
#...*.E#
#....###
#S...###
########
""", {"solvable": True, "par_solver": 1, "drop_reachable": True}),
    ("Tod mit Tropfen zaehlt nicht", """
# par: 0
# ink: 1
######
#E.S.#
####.#
####*#
####~#
######
""", {"solvable": True, "drop_reachable": False}),
    ("Geheimer Ausgang erreichbar, zaehlt aber nicht als Loesung", """
# par: 1
# ink: 1
########
#......#
#X..~.E#
##S#####
########
""", {"solvable": True, "par_solver": 1, "secret_reachable": True,
      "secret_par": 0}),
    ("Geheimer Ausgang eingemauert", """
# par: 0
# ink: 1
########
#S..E#X#
########
""", {"solvable": True, "secret_reachable": False}),
    ("Zwei Tropfen sind ein Parse-Fehler", """
# par: 0
# ink: 1
########
#S*.*.E#
########
""", {"error": "mehr als ein Tintentropfen"}),
    ("Zwei geheime Ausgaenge sind ein Parse-Fehler", """
# par: 0
# ink: 1
########
#SX.X.E#
########
""", {"error": "mehr als ein geheimer Ausgang"}),
]


def main() -> int:
    failures = 0
    for name, text, expect in CASES:
        with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False,
                                         encoding="utf-8") as f:
            f.write(text.strip("\n") + "\n")
            path = f.name
        try:
            r = solver.solve(path)
        finally:
            os.unlink(path)
        bad = {k: (r.get(k), v) for k, v in expect.items() if r.get(k) != v}
        if bad:
            failures += 1
            print(f"FAIL {name}: " + ", ".join(
                f"{k}={got!r} (erwartet {want!r})" for k, (got, want) in bad.items()))
        else:
            print(f"OK   {name}")
    # Wurf durch den geheimen Ausgang ist wie bei 'E' ungueltig
    d = solver.parse("# par: 0\n# ink: 1\n#####\n#S..#\n#.#X#\n#####\n", "x")
    st = solver.start_state(d)
    ok = solver.throw_outcome(d, st, (3, 1)) is None \
        and solver.throw_outcome(d, st, (3, 2)) is None
    print(("OK   " if ok else "FAIL ") + "Wurf auf/durch X abgelehnt")
    failures += 0 if ok else 1
    print(f"== {failures} Fehler ==")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
