#!/usr/bin/env python3
"""Prueft alle Spiel-Level (game/levels/w*_*.txt) und die Negativfaelle
(tools/solver/negative/*.txt). Gibt eine Tabelle aus, Exit-Code 0 nur wenn
alles gruen ist.

Regeln fuer Spiel-Level (aus dem Auftrag):
  1. loesbar
  2. par im Header == vom Solver gefundene Minimalloesung
  3. ink-Budget == par oder par+1
  4. hoechstens 3 unterschiedliche Minimalloesungen
  5. ohne Echos nicht loesbar (ab Welt 1 Level 3; L1/L2 nur Warnung)
Negativfaelle muessen sauber als UNLOESBAR erkannt werden.
"""

from __future__ import annotations

import glob
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

TIME_BUDGET_S = 30.0  # Auftrag D7: kein Level ueber 30 Sekunden Solver-Zeit

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
NEGATIVE = os.path.join(ROOT, "tools", "solver", "negative")


def check_level(path: str) -> tuple[list[str], dict]:
    t0 = time.monotonic()
    r = solver.solve(path)
    elapsed = time.monotonic() - t0
    problems = []
    if r["error"]:
        return [f"Parse: {r['error']}"], r
    if not r["solvable"]:
        return [f"unloesbar mit ink={r['ink']}"], r
    if elapsed > TIME_BUDGET_S:
        problems.append(f"Solver-Zeit {elapsed:.1f}s > {TIME_BUDGET_S:.0f}s")
    if r["par_solver"] != r["par_header"]:
        problems.append(f"par: Header {r['par_header']} != Solver {r['par_solver']}")
    if r["ink"] not in (r["par_solver"], r["par_solver"] + 1):
        problems.append(f"ink {r['ink']} nicht in {{par, par+1}}")
    if r["min_solutions"] is not None and r["min_solutions"] > 3:
        problems.append(f"{r['min_solutions']}+ Minimalloesungen (> 3)")
    if r.get("trap_ok") is False:
        problems.append("trap-Check verfehlt (Mindfuck-Deklaration falsch)")
    number = solver_number(r["id"])
    if r["no_echo_solvable"]:
        if number >= 3 or not r["id"].startswith("w1_"):
            problems.append("ohne Echos loesbar")
    return problems, r


def solver_number(level_id: str) -> int:
    try:
        return int(level_id.split("_", 1)[1])
    except (IndexError, ValueError):
        return 99


def main() -> int:
    game_levels = sorted(glob.glob(os.path.join(LEVELS, "w*_*.txt")))
    negatives = sorted(glob.glob(os.path.join(NEGATIVE, "*.txt")))
    failures = 0

    print(f"{'Level':<10} {'par':>3} {'ink':>3} {'kuerz.':>6} {'MinLoes':>7}  Status")
    print("-" * 60)
    for path in game_levels:
        problems, r = check_level(path)
        status = "OK" if not problems else "FAIL: " + "; ".join(problems)
        if problems:
            failures += 1
        par = r["par_solver"] if r["par_solver"] is not None else "-"
        sol = r["min_solutions"] if r["min_solutions"] is not None else "-"
        ln = r["shortest"] if r["shortest"] is not None else "-"
        print(f"{r['id']:<10} {par!s:>3} {r['ink']!s:>3} {ln!s:>6} {sol!s:>7}  {status}")

    print("-" * 60)
    for path in negatives:
        r = solver.solve(path)
        ok = (not r["error"]) and (not r["solvable"])
        if not ok:
            failures += 1
            why = r["error"] if r["error"] else f"LOESBAR mit par={r['par_solver']}"
            print(f"{r['id']:<28} FAIL: {why} (muss unloesbar sein)")
        else:
            print(f"{r['id']:<28} OK (unloesbar, wie beabsichtigt)")

    print("-" * 60)
    total = len(game_levels)
    print(f"{total} Level, {len(negatives)} Negativfaelle, {failures} Fehler")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
