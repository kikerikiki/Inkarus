#!/usr/bin/env python3
"""Gegenstück zu tools/dev/parity_dump.gd (Runde 3: volles Mechanik-Set):
spielt dieselbe LCG-Aktionsfolge über den Python-Solver und vergleicht die
Zustands-Keys mit dem Godot-Dump. Der Key wird hier EXAKT im Format von
PuzzleState.key() serialisiert (Godot-Array-Stringform, Vector2i "(x, y)").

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

LEVEL_DIRS = {
    "test_basic": os.path.join(ROOT, "game", "levels", "test_basic.txt"),
}
for neg in ["neg1_walled_exit", "neg2_tower_budget", "neg3_door_no_plate",
            "neg4_double_puddle", "neg5_useless_points"]:
    LEVEL_DIRS[neg] = os.path.join(ROOT, "tools", "solver", "negative", neg + ".txt")
for par in ["par_wet", "par_ladder", "par_blocks", "par_takt", "par_rift_wind",
            "par_belt_magnet", "par_sand", "par_items", "par_eater",
            "par_scale", "par_lamp", "par_drop", "par_wet_forever",
            "par_door_jam", "par_door_block"]:
    LEVEL_DIRS[par] = os.path.join(ROOT, "tools", "solver", "parity", par + ".txt")

STEPS = 80


def v2(cell) -> str:
    return f"({cell[0]}, {cell[1]})"


def arr(items) -> str:
    return "[" + ", ".join(items) + "]"


def arr_str(items) -> str:
    """Godot stringifiziert String-Arrays MIT Anfuehrungszeichen."""
    return "[" + ", ".join(f'"{i}"' for i in items) + "]"


def key_of(state) -> str:
    (player, statues, wet, filled, blocks, boulders, used, eaters, tick,
     spent, dead, won, drop) = state
    st = arr(v2(c) for c in sorted(statues))
    we = arr_str(sorted(f"{v2(c)}:{t}" for (c, t) in wet))
    fi = arr(v2(c) for c in sorted(filled))
    bl = arr(v2(c) for c in sorted(blocks))
    bo = arr(v2(c) for c in sorted(boulders))
    us = arr_str(sorted(f"{c[0]},{c[1]}|{tag}" for (c, tag) in used))
    ea = arr_str(sorted(f"{v2(pos)}:{d}" for (pos, d) in eaters))
    return (f"{v2(player)}|{st}|{we}|{fi}|{bl}|{bo}|{us}|{ea}|{tick % 2}|{spent}"
            f"|{int(drop)}")


def enumerate_actions(d, state):
    out = []
    for dx in (-1, 1):
        nxt = solver.apply_move(d, state, dx)
        if nxt is not None and not nxt[10]:
            out.append(("m", dx))
    for dy in (-1, 1):
        nxt = solver.apply_climb(d, state, dy)
        if nxt is not None and not nxt[10]:
            out.append(("c", dy))
    (player, statues, wet, filled, blocks, boulders, used, eaters, tick,
     spent, dead, won, drop) = state
    if spent < solver.budget_of(d, used):
        for r in range(d.rows):
            for c in range(d.cols):
                t = (c, r)
                if solver.throw_outcome(d, state, t) is None:
                    continue
                nxt = solver.apply_throw(d, state, t)
                if nxt is not None and not nxt[10]:
                    out.append(("t", t))
    suckable = sorted(statues, key=lambda p: (p[1], p[0])) \
        + sorted((c for (c, _t) in wet), key=lambda p: (p[1], p[0]))
    for t in suckable:
        if not solver.can_suck(d, state, t):
            continue
        nxt = solver.apply_suck(d, state, t)
        if nxt is not None and not nxt[10]:
            out.append(("s", t))
    return out


def trace(d) -> list[str]:
    state = solver.start_state(d)
    keys = [key_of(state)]
    lcg = 42
    for _ in range(STEPS):
        if state[10] or state[11]:
            break
        actions = enumerate_actions(d, state)
        if not actions:
            break
        lcg = (lcg * 1103515245 + 12345) % 2147483648
        kind, arg = actions[lcg % len(actions)]
        if kind == "m":
            state = solver.apply_move(d, state, arg)
        elif kind == "c":
            state = solver.apply_climb(d, state, arg)
        elif kind == "t":
            state = solver.apply_throw(d, state, arg)
        else:
            state = solver.apply_suck(d, state, arg)
        keys.append(key_of(state))
    return keys


def trace_all(d) -> list[str]:
    """Zweite Spur (Runde 6): ALLE gueltigen Aktionen, auch die toedlichen.
    Stirbt Inky, steht der Zustand mit '|tot' in der Spur und es geht vom
    Start weiter. Exakt wie _trace_all in parity_dump.gd."""
    state = solver.start_state(d)
    keys = [key_of(state)]
    lcg = 4242
    for _ in range(STEPS):
        if state[10] or state[11]:
            state = solver.start_state(d)
            keys.append(key_of(state))
        actions = solver.all_actions(d, state)
        if not actions:
            break
        lcg = (lcg * 1103515245 + 12345) % 2147483648
        _action, state = actions[lcg % len(actions)]
        keys.append(key_of(state) + ("|tot" if state[10] else ""))
    return keys


def main() -> int:
    with open(TRACE, encoding="utf-8") as f:
        godot_traces = json.load(f)
    failures = 0
    jobs = []
    for level_id, path in LEVEL_DIRS.items():
        jobs.append((level_id, path, False))
        jobs.append((level_id + "#toedlich", path, True))
    for level_id, path, deadly in jobs:
        d = solver.parse(open(path, encoding="utf-8").read(), level_id)
        if d.error:
            print(f"{level_id}: PARSE-FEHLER {d.error}")
            failures += 1
            continue
        py = trace_all(d) if deadly else trace(d)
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
