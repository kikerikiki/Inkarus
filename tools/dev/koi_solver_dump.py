#!/usr/bin/env python3
"""Lauf N5, K: Was der Solver als Fangfeld des Koi rechnet, fuer jeden Raum mit Koi.

Fuer jeden Koi-Raum (Raeume, in denen ein `C` steht) werden Stellungen gesammelt:
der Start, jeder Stand entlang der Loesungen (tools/dev/solutions.json) und alle
Staende bis zu drei Aktionen vom Start (Koi-Lage wechselt mit jeder Aktion). Fuer jeden
Stand und jedes gueltige Wurfziel steht hier, was der Solver rechnet:
  kind, cell  Wurfergebnis (solver.throw_outcome, ohne Wind)
  catch       die Zelle des Koi, auf dem das Echo landet (Fangfeld), sonst null
  dead        der Wurf ist das letzte Stueck (Inky loest sich auf)
  after       alle Echos nach der Aktion (apply_throw), sortiert; null bei kind != rest
Die Datei liest tools/dev/koi_view_test.gd und vergleicht sie mit dem Spiel.
  python tools/dev/koi_solver_dump.py [Ausgabe.json]
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import solver  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "tools", "dev", "koi_solver.json")
DEPTH = 3
MAX_STATES = 120


def koi_rooms():
    for f in sorted(glob.glob(os.path.join(ROOT, "game", "levels", "rooms", "*.txt"))):
        text = open(f, encoding="utf8").read()
        body = [l for l in text.splitlines() if l and not re.match(r"^#\s*[A-Za-z_]+\s*:", l)]
        if any("C" in l for l in body):
            yield os.path.basename(f)[:-4], text


def apply(d, state, action):
    k, a = action[0], action[1]
    if k == "m":
        return solver.apply_move(d, state, a)
    if k == "c":
        return solver.apply_climb(d, state, a)
    if k == "t":
        return solver.apply_throw(d, state, tuple(a))
    return solver.apply_suck(d, state, tuple(a))


def catch_of(d, state, cell):
    """Fangfeld: die Koi-Zelle unter dem Echo (ueber Objekte hinweg)."""
    w = solver.W(state)
    below = (cell[0], cell[1] + 1)
    while solver._obj_at(w, below) is not None:
        below = (below[0], below[1] + 1)
    return list(below) if solver.koi_at(w, below) else None


def echoes_of(st):
    """Alle Echos (trocken und nass) eines Zustands, sortiert."""
    out = set(st[1])
    for e in st[2]:   # nasse Echos: (Zelle, Zaehler)
        out.add(e[0] if isinstance(e[0], tuple) else e)
    return [list(c) for c in sorted(out)]


def sample(d, path, state):
    throws = []
    for y in range(d.rows):
        for x in range(d.cols):
            out = solver.throw_outcome(d, state, (x, y))
            if out is None:
                continue
            kind, cell, entry = out
            row = {"t": [x, y], "kind": kind, "cell": list(cell), "catch": None, "after": None}
            if kind == "rest":
                row["catch"] = catch_of(d, state, cell)
                nxt = solver.apply_throw(d, state, (x, y))
                if nxt is not None:
                    row["after"] = echoes_of(nxt)
                    row["dead"] = bool(nxt[10])   # das letzte Stueck geworfen
            throws.append(row)
    return {"path": path, "player": list(state[0]),
            "koi": [[list(p), dr] for (p, dr) in state[14]], "throws": throws}


def main():
    sols = json.load(open(os.path.join(ROOT, "tools", "dev", "solutions.json"), encoding="utf8"))
    out = {}
    for rid, text in koi_rooms():
        d = solver.parse(text, rid)
        start = solver.initial_state(d)
        seen = {}

        def add(path, state):
            if state not in seen:
                seen[state] = path

        add([], start)
        entry = sols.get(rid, {})
        for key in ("actions", "drop_actions", "secret_actions"):
            acts = entry.get(key)
            if not acts:
                continue
            st = start
            for i, a in enumerate(acts):
                st = apply(d, st, a)
                if st is None:
                    break
                add([list(x) for x in acts[:i + 1]], st)
        frontier = [([], start)]
        for _ in range(DEPTH):
            nxt = []
            for path, st in frontier:
                for action, ns in solver.successors(d, st):
                    if ns in seen or ns[10]:
                        continue
                    p = path + [[action[0], list(action[1]) if isinstance(action[1], tuple) else action[1]]]
                    add(p, ns)
                    nxt.append((p, ns))
                    if len(seen) >= MAX_STATES:
                        break
                if len(seen) >= MAX_STATES:
                    break
            frontier = nxt
            if len(seen) >= MAX_STATES:
                break
        out[rid] = [sample(d, path, st) for st, path in seen.items() if not st[10]]
    with open(OUT, "w", encoding="utf8") as f:
        json.dump(out, f, separators=(",", ":"))
    n = sum(len(v) for v in out.values())
    caught = sum(1 for v in out.values() for s in v for t in s["throws"] if t["catch"])
    print(f"{len(out)} Koi-Raeume, {n} Staende, {caught} Wuerfe fangen ein Koi -> {OUT}")


main()
