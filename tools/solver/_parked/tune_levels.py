#!/usr/bin/env python3
"""Level-Bau-Helfer (Runde 3): loest jedes angegebene Level, schreibt den
Solver-par in den Header (und ink = par, falls ink fehlt/kleiner par) und
meldet Score + Band-Klasse. Der Levelbauer iteriert Layout -> tune ->
Layout, bis Klasse und Idee stimmen.

Aufruf: python tools/solver/tune_levels.py <datei|ordner> [--world N]
"""

from __future__ import annotations

import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402
import difficulty  # noqa: E402


def tune(path: str, world: int | None) -> bool:
    r = solver.solve(path, with_metrics=True)
    lid = os.path.basename(path)
    if r["error"]:
        print(f"{lid}: PARSE-FEHLER {r['error']}")
        return False
    if not r["solvable"]:
        print(f"{lid}: UNLOESBAR (ink={r['ink']})")
        return False
    text = open(path, encoding="utf-8").read()
    par = r["par_solver"]
    new = re.sub(r"(?m)^# par:.*$", f"# par: {par}", text)
    if r["ink"] < par:
        new = re.sub(r"(?m)^# ink:.*$", f"# ink: {par}", new)
    if new != text:
        open(path, "w", encoding="utf-8", newline="\n").write(new)
    score = difficulty.score_of(r["depth"], r["states"], r["branch"],
                                r["min_solutions"], r["slack"], par)
    cls = difficulty.band_class(world, score) if world else "?"
    trap = ""
    if r.get("trap_ok") is not None:
        trap = "  trap=OK" if r["trap_ok"] else "  trap=VERFEHLT"
    print(f"{lid}: par {par} ink {max(r['ink'], par)} score {score} ({cls})  "
          f"depth {r['depth']} states {r['states']} branch {r['branch']} "
          f"minsol {r['min_solutions']} slack {r['slack']}"
          f"  noecho={r['no_echo_solvable']}{trap}")
    return True


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    world = None
    if "--world" in sys.argv:
        world = int(sys.argv[sys.argv.index("--world") + 1])
    if not args:
        print(__doc__)
        return 2
    target = args[0]
    paths = sorted(glob.glob(os.path.join(target, "*.txt"))) \
        if os.path.isdir(target) else [target]
    ok = True
    for p in paths:
        ok = tune(p, world) and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
