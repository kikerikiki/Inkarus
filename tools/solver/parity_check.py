#!/usr/bin/env python3
"""Gegenstück zu tools/dev/parity_dump.gd: spielt dieselbe LCG-Aktionsfolge
über den Python-Solver und vergleicht die Zustands-Keys mit dem Godot-Dump.

Ablauf:
  godot --headless --path game --script res://../tools/dev/parity_dump.gd
  python tools/solver/parity_check.py
"""

from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TRACE = os.path.join(ROOT, "tools", "dev", "parity_trace.json")

LEVELS = {
    "test_basic": os.path.join(ROOT, "game", "levels", "test_basic.txt"),
    "neg1_walled_exit": os.path.join(ROOT, "tools", "solver", "negative", "neg1_walled_exit.txt"),
    "neg2_tower_budget": os.path.join(ROOT, "tools", "solver", "negative", "neg2_tower_budget.txt"),
    "neg3_door_no_plate": os.path.join(ROOT, "tools", "solver", "negative", "neg3_door_no_plate.txt"),
    "neg4_double_puddle": os.path.join(ROOT, "tools", "solver", "negative", "neg4_double_puddle.txt"),
    "neg5_useless_points": os.path.join(ROOT, "tools", "solver", "negative", "neg5_useless_points.txt"),
}
STEPS = 80


def key_of(state) -> str:
    player, statues, filled, spent, dead, won = state
    st = sorted(statues)
    fi = sorted(filled)
    return f"{player}|{st}|{fi}|{spent}"


def enumerate_actions(d, state):
    out = []
    for dx in (-1, 1):
        nxt = solver.apply_move(d, state, dx)
        if nxt is not None and not nxt[4]:
            out.append(("m", dx))
    player, statues, filled, spent, dead, won = state
    if spent < d.ink:
        for r in range(d.rows):
            for c in range(d.cols):
                t = (c, r)
                if solver.throw_outcome(d, state, t, d.ink) is None:
                    continue
                nxt = solver.apply_throw(d, state, t, d.ink)
                if nxt is not None and not nxt[4]:
                    out.append(("t", t))
    for t in sorted(statues, key=lambda p: (p[1], p[0])):
        if not solver.can_suck(d, state, t):
            continue
        nxt = solver.apply_suck(d, state, t)
        if nxt is not None and not nxt[4]:
            out.append(("s", t))
    return out


def trace(d) -> list[str]:
    state = solver.finish(d, d.spawn, frozenset(), frozenset(), 0)
    keys = [key_of(state)]
    lcg = 42
    for _ in range(STEPS):
        if state[4] or state[5]:
            break
        actions = enumerate_actions(d, state)
        if not actions:
            break
        lcg = (lcg * 1103515245 + 12345) % 2147483648
        kind, arg = actions[lcg % len(actions)]
        if kind == "m":
            state = solver.apply_move(d, state, arg)
        elif kind == "t":
            state = solver.apply_throw(d, state, arg, d.ink)
        else:
            state = solver.apply_suck(d, state, arg)
        keys.append(key_of(state))
    return keys


def main() -> int:
    with open(TRACE, encoding="utf-8") as f:
        godot_traces = json.load(f)
    failures = 0
    for level_id, path in LEVELS.items():
        d = solver.parse(open(path, encoding="utf-8").read(), level_id)
        if d.error:
            print(f"{level_id}: PARSE-FEHLER {d.error}")
            failures += 1
            continue
        py = trace(d)
        gd = godot_traces.get(level_id)
        if gd is None:
            print(f"{level_id}: fehlt im Godot-Dump")
            failures += 1
            continue
        if py == gd:
            print(f"{level_id}: OK ({len(py)} Zustaende identisch)")
        else:
            failures += 1
            n = min(len(py), len(gd))
            diff = next((i for i in range(n) if py[i] != gd[i]), n)
            print(f"{level_id}: DIVERGENZ ab Schritt {diff}")
            print(f"  godot:  {gd[diff] if diff < len(gd) else '<ende>'}")
            print(f"  python: {py[diff] if diff < len(py) else '<ende>'}")
    print("Paritaet:", "GRUEN" if failures == 0 else f"{failures} FEHLER")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
