#!/usr/bin/env python3
"""Abnahme-Check fuer einen Welt-Entwurf (Runde 3, D7).

Prueft einen _drafts/w<N>/final/-Ordner gegen ALLE Regeln, die spaeter
verify_all + check_curve + check_variety erzwingen — damit der Welt-Bauer
vor der Integration weiss, ob seine 20 Level bestehen.

  Pro Level (verify_all):  loesbar, par==Solver, ink in {par, par+1},
    minsol <= 3, ohne Echos NICHT loesbar (Welt 1: erst ab Level 3),
    Solver < 30 s, deklarierte traps bestehen.
  Kurve (check_curve):     Score im Welt-Band, Verteilung leicht/mittel/
    schwer exakt, gleitender Dreier-Mittelwert monoton (Toleranz 0.34),
    minsol-Trend (Mittel erste 5 >= letzte 5, Level 20 minsol <= 2).
  Mindfucks (D6):          Soll pro Welt (w1:2 w2:3 w3:3 w4:4 w5:4), nie
    auf Position 1..5, trap-Header + minsol <= 2 + par >= 4.
  ideen.md (check_variety): eine Zeile `wN_MM | Idee | ...` pro Level,
    keine doppelte Idee, keine drei Level in Folge mit identischem
    mechanics-Set, Mindfuck-Zeilen tragen ein `Mindfuck:`-Segment.

Aufruf: python tools/solver/check_world_draft.py <welt 1..5> [--report]
"""

from __future__ import annotations

import glob
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402
import difficulty  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MINDFUCK_SOLL = {1: 2, 2: 3, 3: 3, 4: 4, 5: 4}
SLIDE_TOL = 0.34


def main() -> int:
    if len(sys.argv) < 2 or not sys.argv[1].isdigit():
        print(__doc__)
        return 2
    world = int(sys.argv[1])
    report = "--report" in sys.argv
    base = os.path.join(ROOT, "game", "levels", "_drafts", f"w{world}")
    final_dir = os.path.join(base, "final")
    failures = 0

    paths = sorted(glob.glob(os.path.join(final_dir, f"w{world}_*.txt")))
    if len(paths) != 20:
        print(f"FAIL: {len(paths)}/20 Finals in {final_dir}")
        failures += 1

    rows = []
    for path in paths:
        lid = os.path.basename(path).rsplit(".", 1)[0]
        t0 = time.monotonic()
        r = solver.solve(path, with_metrics=True)
        elapsed = time.monotonic() - t0
        if r["error"]:
            print(f"FAIL {lid}: Parse: {r['error']}")
            failures += 1
            continue
        if not r["solvable"]:
            print(f"FAIL {lid}: unloesbar mit ink={r['ink']}")
            failures += 1
            continue
        probs = []
        if elapsed > 30.0:
            probs.append(f"Solver-Zeit {elapsed:.1f}s > 30s")
        if r["par_solver"] != r["par_header"]:
            probs.append(f"par Header {r['par_header']} != Solver {r['par_solver']}")
        if r["ink"] not in (r["par_solver"], r["par_solver"] + 1):
            probs.append(f"ink {r['ink']} nicht in {{par, par+1}}")
        if r["min_solutions"] is not None and r["min_solutions"] > 3:
            probs.append(f"minsol {r['min_solutions']} > 3")
        if r.get("trap_ok") is False:
            probs.append("trap-Check verfehlt")
        number = int(lid.split("_", 1)[1])
        if r["no_echo_solvable"] and (number >= 3 or world != 1):
            probs.append("ohne Echos loesbar")
        score = difficulty.score_of(r["depth"], r["states"], r["branch"],
                                    r["min_solutions"], r["slack"],
                                    r["par_solver"])
        has_trap = r.get("trap_ok") is not None
        rows.append((lid, number, score, r, has_trap))
        for p in probs:
            print(f"FAIL {lid}: {p}")
        failures += len(probs)
        if report:
            cls = difficulty.band_class(world, score)
            print(f"  {lid}: score {score:>3} ({cls})  par {r['par_solver']} "
                  f"depth {r['depth']} states {r['states']} branch {r['branch']} "
                  f"minsol {r['min_solutions']} slack {r['slack']}"
                  f"{'  trap' if has_trap else ''}")

    if len(rows) == 20:
        scores = [s for (_l, _n, s, _r, _t) in rows]
        lo, hi, need_l, need_m, need_h = difficulty.BANDS[world]
        for (lid, _n, sc, _r, _t) in rows:
            if not (lo <= sc <= hi):
                print(f"FAIL {lid}: Score {sc} ausserhalb Band {lo}..{hi}")
                failures += 1
        counts = {"leicht": 0, "mittel": 0, "schwer": 0}
        for (_l, _n, sc, _r, _t) in rows:
            counts[difficulty.band_class(world, sc)] += 1
        if (counts["leicht"], counts["mittel"], counts["schwer"]) != \
                (need_l, need_m, need_h):
            print(f"FAIL Verteilung {counts} != (leicht {need_l}, "
                  f"mittel {need_m}, schwer {need_h})")
            failures += 1
        windows = [sum(scores[i:i + 3]) / 3.0 for i in range(len(scores) - 2)]
        for i in range(1, len(windows)):
            if windows[i] < windows[i - 1] - SLIDE_TOL:
                print(f"FAIL Dreier-Mittel faellt bei Fenster {i} "
                      f"({windows[i - 1]:.1f} -> {windows[i]:.1f})")
                failures += 1
        minsols = [r["min_solutions"] for (_l, _n, _s, r, _t) in rows]
        if sum(minsols[-5:]) / 5.0 > sum(minsols[:5]) / 5.0:
            print(f"FAIL minsol-Trend: Ende {sum(minsols[-5:]) / 5.0:.1f} > "
                  f"Anfang {sum(minsols[:5]) / 5.0:.1f}")
            failures += 1
        if minsols[-1] > 2:
            print(f"FAIL Level 20 hat minsol {minsols[-1]} (> 2)")
            failures += 1
        # Mindfucks
        mf = [(lid, n, r) for (lid, n, _s, r, t) in rows if t]
        if len(mf) != MINDFUCK_SOLL[world]:
            print(f"FAIL {len(mf)} Mindfucks (trap-Header) != "
                  f"Soll {MINDFUCK_SOLL[world]}")
            failures += 1
        for (lid, n, r) in mf:
            if n <= 5:
                print(f"FAIL {lid}: Mindfuck auf Position {n} (<= 5)")
                failures += 1
            if r["min_solutions"] > 2:
                print(f"FAIL {lid}: Mindfuck mit minsol {r['min_solutions']} (> 2)")
                failures += 1
            if r["par_solver"] < 4:
                print(f"FAIL {lid}: Mindfuck mit par {r['par_solver']} (< 4)")
                failures += 1

    # ideen.md + Mechanik-Folgen
    ideen = os.path.join(base, "ideen.md")
    ideas: dict[str, str] = {}
    mindfuck_lines: set[str] = set()
    if not os.path.exists(ideen):
        print("FAIL: ideen.md fehlt")
        failures += 1
    else:
        for line in open(ideen, encoding="utf-8"):
            m = re.match(r"\s*(w\d+_\d+)\s*\|\s*([^|]+)", line)
            if m:
                ideas[m.group(1)] = m.group(2).strip().lower()
                if "mindfuck:" in line.lower():
                    mindfuck_lines.add(m.group(1))
        seen: dict[str, str] = {}
        for (lid, _n, _s, _r, has_trap) in rows:
            idea = ideas.get(lid)
            if idea is None:
                print(f"FAIL {lid}: keine Ideenzeile in ideen.md")
                failures += 1
            elif idea in seen:
                print(f"FAIL {lid}: Ideenzeile doppelt mit {seen[idea]}")
                failures += 1
            else:
                seen[idea] = lid
            if has_trap and lid not in mindfuck_lines:
                print(f"FAIL {lid}: trap-Header, aber kein 'Mindfuck:'-Segment "
                      "in der Ideenzeile")
                failures += 1
    mech_sets = []
    for path in paths:
        mechs = frozenset()
        for line in open(path, encoding="utf-8"):
            m = re.match(r"#\s*mechanics:\s*(.+)", line)
            if m:
                mechs = frozenset(x.strip() for x in m.group(1).split(","))
        mech_sets.append((os.path.basename(path), mechs))
    for i in range(len(mech_sets) - 2):
        a, b, c = mech_sets[i], mech_sets[i + 1], mech_sets[i + 2]
        if a[1] and a[1] == b[1] == c[1]:
            print(f"FAIL {a[0]}..{c[0]}: drei Level in Folge mit identischem "
                  f"Mechanik-Set {sorted(a[1])}")
            failures += 1

    print(f"check_world_draft w{world}:",
          "GRUEN" if failures == 0 else f"{failures} FEHLER")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
