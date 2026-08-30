#!/usr/bin/env python3
"""Kurven-Test (Runde 3, D4): beide Schwierigkeitskurven muessen stimmen.

  1. Innerhalb jeder Welt steigt der gleitende Dreier-Mittelwert des Scores
     ueber die 20 Level monoton (einzelne Ausreisser nach unten erlaubt,
     der Mittelwert nie fallend; Toleranz 0.34, damit ein einzelner
     Verschnaufer nicht drei Fenster kippt).
  2. Ueber die Welten steigen die Baender (difficulty.BANDS) und die
     verbindliche Verteilung leicht/mittel/schwer pro Welt stimmt exakt.
  3. minsol sinkt tendenziell: Mittel der ersten 5 >= Mittel der letzten 5,
     und Level 20 hat minsol <= 2.

Metriken sind teuer -> Cache unter tools/solver/.curve_cache.json,
Schluessel = SHA1 des Levelinhalts.

Aufruf: python tools/solver/check_curve.py [--report]
        --report druckt die Tabelle fuer docs/DIFFICULTY.md
"""

from __future__ import annotations

import glob
import hashlib
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402
import difficulty  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".curve_cache.json")
SLIDE_TOL = 0.34


def load_cache() -> dict:
    if os.path.exists(CACHE):
        with open(CACHE, encoding="utf-8") as f:
            return json.load(f)
    return {}


def level_metrics(path: str, cache: dict) -> dict:
    text = open(path, encoding="utf-8").read()
    key = hashlib.sha1(text.encode()).hexdigest()
    if key in cache:
        return cache[key]
    r = solver.solve(path, with_metrics=True)
    if r["error"] or not r["solvable"]:
        entry = {"error": r["error"] or "unloesbar"}
    else:
        entry = {
            "par": r["par_solver"], "depth": r["depth"], "states": r["states"],
            "branch": r["branch"], "minsol": r["min_solutions"],
            "slack": r["slack"],
            "score": difficulty.score_of(r["depth"], r["states"], r["branch"],
                                         r["min_solutions"], r["slack"],
                                         r["par_solver"]),
        }
    cache[key] = entry
    with open(CACHE, "w", encoding="utf-8") as f:
        json.dump(cache, f)
    return entry


def main() -> int:
    report = "--report" in sys.argv
    cache = load_cache()
    worlds: dict[int, list[tuple[str, dict]]] = {}
    for path in sorted(glob.glob(os.path.join(LEVELS, "w*_*.txt"))):
        lid = os.path.basename(path).rsplit(".", 1)[0]
        world = int(lid[1:].split("_", 1)[0])
        worlds.setdefault(world, []).append((lid, level_metrics(path, cache)))

    failures = 0
    for world in sorted(worlds):
        rows = worlds[world]
        print(f"-- Welt {world} ({len(rows)} Level)")
        errs = [(lid, m) for (lid, m) in rows if "error" in m]
        for lid, m in errs:
            print(f"   FAIL {lid}: {m['error']}")
            failures += 1
        if errs:
            continue
        scores = [m["score"] for (_lid, m) in rows]
        if report:
            for (lid, m) in rows:
                cls = difficulty.band_class(world, m["score"]) if world in difficulty.BANDS else "?"
                print(f"   {lid}: score {m['score']:>3} ({cls})  par {m['par']} "
                      f"depth {m['depth']} states {m['states']} "
                      f"branch {m['branch']} minsol {m['minsol']} slack {m['slack']}")
        # Kurve 1: gleitender Dreier-Mittelwert monoton
        windows = [sum(scores[i:i + 3]) / 3.0 for i in range(len(scores) - 2)]
        for i in range(1, len(windows)):
            if windows[i] < windows[i - 1] - SLIDE_TOL:
                print(f"   FAIL Dreier-Mittel faellt bei Fenster {i} "
                      f"({windows[i - 1]:.1f} -> {windows[i]:.1f})")
                failures += 1
        if world in difficulty.BANDS:
            lo, hi, need_l, need_m, need_h = difficulty.BANDS[world]
            out_of_band = [(lid, m["score"]) for (lid, m) in rows
                           if not (lo <= m["score"] <= hi)]
            for lid, sc in out_of_band:
                print(f"   FAIL {lid}: Score {sc} ausserhalb Band {lo}..{hi}")
                failures += 1
            counts = {"leicht": 0, "mittel": 0, "schwer": 0}
            for (_lid, m) in rows:
                counts[difficulty.band_class(world, m["score"])] += 1
            if len(rows) == 20 and (counts["leicht"], counts["mittel"],
                                    counts["schwer"]) != (need_l, need_m, need_h):
                print(f"   FAIL Verteilung {counts} != "
                      f"(leicht {need_l}, mittel {need_m}, schwer {need_h})")
                failures += 1
        # minsol-Trend
        minsols = [m["minsol"] for (_lid, m) in rows]
        if len(minsols) >= 10:
            first5 = sum(minsols[:5]) / 5.0
            last5 = sum(minsols[-5:]) / 5.0
            if last5 > first5:
                print(f"   FAIL minsol-Trend: Ende {last5:.1f} > Anfang {first5:.1f}")
                failures += 1
            if minsols[-1] > 2:
                print(f"   FAIL letztes Level hat minsol {minsols[-1]} (> 2)")
                failures += 1
        if failures == 0:
            print(f"   OK  Scores {min(scores)}..{max(scores)}")
    print("check_curve:", "GRUEN" if failures == 0 else f"{failures} FEHLER")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
