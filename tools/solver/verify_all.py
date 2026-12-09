#!/usr/bin/env python3
"""Prueft alle Raeume des Spiels (aus den Level-Manifesten), die Testraeume
und die Negativfaelle (tools/solver/negative/*.txt). Exit-Code 0 nur, wenn
alles gruen ist.

Regeln pro Raum:
  1. loesbar
  2. par im Header == vom Solver gefundene Minimalloesung
  3. ink-Budget == par oder par+1
  4. hoechstens 3 unterschiedliche Minimalloesungen
  5. ohne Echos nicht loesbar (ausser Welt 1, Level 1 und 2)
  6. Tropfen erreichbar und nicht auf dem Weg; geheimer Ausgang erreichbar
Negativfaelle muessen sauber als UNLOESBAR erkannt werden.

Die Regeln ueber Level und Welten (Duplikate, Vielfalt, Kurve) prueft
check_rooms.py.

  --parked   prueft statt des Spiels die geparkten Welten
             (game/levels/_parked/*), damit sie nicht verrotten. Blockiert
             nichts: Das Ergebnis gehoert in den Bericht.
"""

from __future__ import annotations

import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402
import solver  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NEGATIVE = os.path.join(ROOT, "tools", "solver", "negative")
TEST_ROOMS = os.path.join(levels.ROOMS, "test_rooms_*.txt")


def check_room(path: str, tutorial: bool) -> tuple[list[str], dict]:
    r = rooms_lib.room_metrics(path)
    if r["error"]:
        return [f"Parse: {r['error']}"], r
    if not r["solvable"]:
        return [f"unloesbar mit ink={r['ink']}"], r
    problems = []
    if r["par_solver"] != r["par_header"]:
        problems.append(f"par: Header {r['par_header']} != Solver {r['par_solver']}")
    # Lauf T5, 1.2: Der letzte Raum (`free: true`) hat mehr Tinte als noetig und
    # darf viele Loesungen haben (check_rooms prueft F1 bis F6).
    free = r.get("free", False)
    if free:
        if r["ink_max"] <= r["par_solver"]:
            problems.append(f"free: ink {r['ink_max']} nicht ueber par {r['par_solver']}")
    elif r["ink_max"] not in (r["par_solver"], r["par_solver"] + 1):
        problems.append(f"ink {r['ink_max']} (mit Faessern) nicht in {{par, par+1}}")
    # Lauf T2, 2.5: Der Abschlussraum `end: dark` ist von der Eindeutigkeit
    # und von "ohne Echos loesbar" befreit (check_rooms prueft E1 bis E4).
    end_dark = r.get("end_dark", False)
    if r["min_solutions"] > 3 and not end_dark and not free:
        problems.append(f"{r['min_solutions']}+ Minimalloesungen (> 3)")
    if r["no_echo_solvable"] and not tutorial and not end_dark:
        problems.append("ohne Echos loesbar")
    if r["has_drop"] and not r["drop_reachable"]:
        problems.append("Tropfen nicht erreichbar")
    elif r["has_drop"] and not r["drop_extra"]             and not os.path.basename(path).startswith("test_"):
        # Die Dev-Raeume (test_*) pruefen das Einsammeln, nicht den Inhalt:
        # ihr Tropfen darf ein Umweg sein. Fuer Spielraeume gilt B2 streng.
        problems.append("Tropfen liegt auf dem Weg")
    if r["has_secret"] and not r["secret_reachable"]:
        problems.append("geheimer Ausgang nicht erreichbar")
    return problems, r


def main() -> int:
    parked = "--parked" in sys.argv
    failures = 0
    todo = []
    for m in (levels.parked_manifests() if parked else levels.all_manifests()):
        if m.error:
            print(f"{m.id}: FAIL Manifest: {m.error}")
            failures += 1
            continue
        for path in m.room_paths():
            todo.append((path, m.world == 1 and m.number <= 2))
    game_rooms = len(todo)
    if not parked:
        todo += [(p, False) for p in sorted(glob.glob(TEST_ROOMS))]

    print(f"{'Raum':<14} {'par':>3} {'ink':>3} {'kuerz.':>6} {'MinLoes':>7}  Status")
    print("-" * 62)
    for path, tutorial in todo:
        if not os.path.exists(path):
            print(f"{os.path.basename(path):<14} FAIL: Raumdatei fehlt")
            failures += 1
            continue
        problems, r = check_room(path, tutorial)
        status = "OK" if not problems else "FAIL: " + "; ".join(problems)
        failures += 1 if problems else 0
        par = r["par_solver"] if r["par_solver"] is not None else "-"
        sol = r["min_solutions"] if r["min_solutions"] is not None else "-"
        ln = r["shortest"] if r["shortest"] is not None else "-"
        print(f"{r['id']:<14} {par!s:>3} {r['ink']!s:>3} {ln!s:>6} {sol!s:>7}  {status}")
    rooms_lib.save_cache()

    print("-" * 62)
    negatives = [] if parked else sorted(glob.glob(os.path.join(NEGATIVE, "*.txt")))
    for path in negatives:
        r = solver.solve(path)
        ok = (not r["error"]) and (not r["solvable"])
        if not ok:
            failures += 1
            why = r["error"] if r["error"] else f"LOESBAR mit par={r['par_solver']}"
            print(f"{r['id']:<28} FAIL: {why} (muss unloesbar sein)")
        else:
            print(f"{r['id']:<28} OK (unloesbar, wie beabsichtigt)")

    print("-" * 62)
    print(f"{game_rooms} {'geparkte ' if parked else ''}Raeume, {len(todo) - game_rooms} Testraeume, "
          f"{len(negatives)} Negativfaelle, {failures} Fehler")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
