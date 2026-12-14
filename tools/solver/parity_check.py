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
# Lauf A, A2: Raeume der neuen Mechaniken. Fuer sie wird zusaetzlich der GANZE
# Zustandsraum verglichen (Spur "<raum>#voll", siehe parity_dump.gd).
FULL = ["par_fold_basic",
        "par_fold_edge",
        "par_fold_inverse",
        "par_ship_basic",
        "par_ship_edge",
        "par_ship_mix",
        "par_frog_basic",
        "par_frog_chain",
        "par_frog_mix",
        "par_brush_basic",
        "par_brush_edge",
        "par_brush_wet",
        "par_koi_basic",
        "par_koi_edge",
        "par_koi_mix",
        "par_bamboo_basic",
        "par_bamboo_edge",
        "par_bamboo_mix",
        "par_mix_ride", "par_mix_eater",
        "par_mix_frog_rift", "par_mix_koi_rift",
        # Lauf B, Teil 0
        "par_scissor_basic",
        "par_scissor_mix",
        "par_fold_plate",
        "par_fold_plate_wet",
        "par_fold_plate_inv",
        "par_ship_cargo",
        "par_ship_cargo_mix",
        "par_koi_fall",
        "par_koi_stack",
        "par_koi_stack_wet",
        "par_bamboo_sleep",
        "par_bamboo_lift",
        "par_brush_ladder",
        # Lauf D, Teil 1
        "par_los_corner",
        "par_frog_impact",
        # Lauf F, 1.2
        "par_frog_corner",
        # Lauf T1: Welt 4 (Regen)
        "par_rain_roofs",
        "par_rain_objects",
        "par_rain_ship",
        "par_rain_soft",
        "par_rain_blot",
        "par_cloud",
        "par_cloud_wall",
        "par_dark_echo",
        "par_dark_rain",
        # Lauf T2: Haken, Zaehler, Wolke, Dunkelheit, end: dark
        "par_hook",
        "par_hook_block",
        "par_rain_one",
        "par_cloud_walk",
        "par_dark_kill",
        "par_dark_wet",
        "par_end_dark",
        # Lauf T3: Glut, rissige Wand
        "par_ember",
        "par_ember_block",
        "par_ember_sand",
        "par_ember_wind",
        "par_ember_exit",
        "par_crack",
        "par_crack_fall",
        "par_ember_crack",
        # Lauf T4, A2: Brocken in der Wand, Rollen durch die Luecke, Ausgang ohne Boden
        "par_crack_lodge",
        "par_crack_roll",
        "par_exit_air",
        # Lauf T4, B: frog_uses (der Frosch taucht ab), leere Stelle
        "par_frog_uses",
        "par_frog_dive",
        # Lauf T5: altes Echo, das offene Blatt (free), Regen im Bonus von Welt 5
        "par_old_echo",
        "par_old_move",
        "par_old_rain",
        "par_free",
        "par_bonus_rain",
        # Lauf R1: Brocken nur auf Boden, Last der Waage, Wind ohne Vorschau
        "par_boulder_ground",
        "par_scale",
        "par_scale_load",
        "par_wind_calm",
        # Lauf T7: Stufe durch die Zelle ueber Inky, Brocken faellt durch die rissige Wand
        "par_step_over",
        "par_step_dark",
        "par_step_ride",
        "par_crack_through",
        "par_crack_land"]
for par in FULL:
    LEVEL_DIRS[par] = os.path.join(ROOT, "tools", "solver", "parity", par + ".txt")
FULL_CAP = 6000
# Die Testraeume aus test_new_rules.py (dort --export), je CASE_CAP Zustaende.
CASES = os.path.join(ROOT, "tools", "solver", "parity", "new_rule_cases.txt")
CASE_CAP = 400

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
     spent, dead, won, drop, ships, koi, bamboo, strokes, awake, rn) = state
    st = arr(v2(c) for c in sorted(statues))
    we = arr_str(sorted(f"{v2(c)}:{t}" for (c, t) in wet))
    fi = arr(v2(c) for c in sorted(filled))
    bl = arr(v2(c) for c in sorted(blocks))
    bo = arr(v2(c) for c in sorted(boulders))
    us = arr_str(sorted(f"{c[0]},{c[1]}|{tag}" for (c, tag) in used))
    ea = arr_str(sorted(f"{v2(pos)}:{d}" for (pos, d) in eaters))
    base = (f"{v2(player)}|{st}|{we}|{fi}|{bl}|{bo}|{us}|{ea}|{tick % 2}|{spent}"
            f"|{int(drop)}")
    rk = "" if rn is None else (f"|R{rn[0]}|{rn[1]}|"
                                f"{arr(v2(c) for c in sorted(rn[2]))}|{rn[3]}")
    if not (ships or koi or bamboo or strokes or awake):
        return base + rk  # wie PuzzleState.key(): der alte Schluessel
    sh = arr(v2(c) for c in sorted(ships))
    ko = arr_str(sorted(f"{v2(pos)}:{d}" for (pos, d) in koi))
    ba = arr_str(sorted(f"{v2(c)}:{h}" for (c, h) in bamboo))
    sk = arr_str(sorted(f"{v2(o)}>{arr(v2(c) for c in cells)}" for (o, cells) in strokes))
    aw = arr(v2(c) for c in sorted(awake))
    return f"{base}|{sh}|{ko}|{ba}|{sk}|{aw}{rk}"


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
    statues, wet, used, spent = state[1], state[2], state[6], state[9]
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


def preview(d, state, t) -> str:
    """Wurfvorschau als Text, exakt wie _preview in parity_dump.gd."""
    out = solver.throw_preview(d, state, t)
    flings = ", ".join(f"{v2(a)}>{v2(b)}" for (a, b) in out["flings"])
    stroke = "-"
    if "stroke" in out:
        stroke = arr(v2(c) for c in out["stroke"]) + ("w" if out["stroke_wet"] else "")
    return "{%s,%s,[%s],%s}" % (out["kind"], v2(out["cell"]), flings, stroke)


def full(d, cap=FULL_CAP) -> list[str]:
    """Der ganze Zustandsraum als Zeilen, exakt wie _full in parity_dump.gd."""
    start = solver.start_state(d)
    order = [start]
    seen = {key_of(start)}
    out = []
    i = 0
    while i < len(order) and i < cap:
        state = order[i]
        i += 1
        line = key_of(state)
        if state[10] or state[11]:
            out.append(line + "|ende")
            continue
        for (kind, arg), nxt in solver.all_actions(d, state):
            if kind in ("m", "c"):
                word = f"{kind}{arg}"
            elif kind == "t":
                word = f"t{v2(arg)}{preview(d, state, arg)}"
            else:
                word = f"s{v2(arg)}"
            k = key_of(nxt)
            line += f" ;{word}={k}" + ("|tot" if nxt[10] else ("|sieg" if nxt[11] else ""))
            if not nxt[10] and not nxt[11] and k not in seen:
                seen.add(k)
                order.append(nxt)
        out.append(line)
    return out


def sums(lines) -> list[str]:
    """Je Zeile die ersten acht Zeichen ihres MD5 (wie _sums im Godot-Dump)."""
    import hashlib
    return [hashlib.md5(ln.encode("utf-8")).hexdigest()[:8] for ln in lines]


def chunks(text) -> list[str]:
    return [text[i:i + 8] for i in range(0, len(text or ""), 8)]


def main() -> int:
    with open(TRACE, encoding="utf-8") as f:
        godot_traces = json.load(f)
    failures = 0
    jobs = []
    for level_id, path in LEVEL_DIRS.items():
        jobs.append((level_id, path, False))
        jobs.append((level_id + "#toedlich", path, True))
    total = 0
    for level_id in FULL:
        d = solver.parse(open(LEVEL_DIRS[level_id], encoding="utf-8").read(), level_id)
        lines = full(d)
        if "--debug" in sys.argv and sys.argv[sys.argv.index("--debug") + 1] == level_id:
            print(lines[int(sys.argv[sys.argv.index("--debug") + 2])])
        py = sums(lines)
        gd = godot_traces.get(level_id + "#voll")
        gd = None if gd is None else chunks(gd)
        if gd is None:
            print(f"{level_id}#voll: fehlt im Godot-Dump")
            failures += 1
        elif py == gd:
            total += len(py)
            capped = " (gedeckelt)" if len(py) >= FULL_CAP else " (vollstaendig)"
            print(f"{level_id}#voll: OK ({len(py)} Zustaende mit allen Aktionen identisch{capped})")
        else:
            failures += 1
            n = min(len(py), len(gd))
            diff = next((i for i in range(n) if py[i] != gd[i]), n)
            print(f"{level_id}#voll: DIVERGENZ in Zustand {diff} (python {len(py)}, godot {len(gd)} Zeilen)")
            print(f"  python: {lines[diff] if diff < len(lines) else '<ende>'}")
            print(f"  godot:  ... parity_dump.gd -- {level_id} {diff}")
    print(f"Zustandsraum-Paritaet: {total} Zustaende ueber {len(FULL)} Raeume")
    case_total = case_bad = case_count = 0
    for block in open(CASES, encoding="utf-8").read().split("=== "):
        if not block.strip():
            continue
        name, _, text = block.partition("\n")
        name = name.strip()
        case_count += 1
        d = solver.parse(text, name)
        lines = full(d, CASE_CAP)
        py = sums(lines)
        gd = godot_traces.get(name + "#voll")
        gd = None if gd is None else chunks(gd)
        if py == gd:
            case_total += len(py)
            continue
        case_bad += 1
        failures += 1
        if gd is None:
            print(f"{name}#voll: fehlt im Godot-Dump")
            continue
        n = min(len(py), len(gd))
        diff = next((i for i in range(n) if py[i] != gd[i]), n)
        print(f"{name}#voll: DIVERGENZ in Zustand {diff} (python {len(py)}, godot {len(gd)} Zeilen)")
        print(f"  python: {lines[diff] if diff < len(lines) else '<ende>'}")
    print(f"Testraeume der neuen Regeln: {case_count} Raeume, {case_total} Zustaende identisch, "
          f"{case_bad} Divergenzen")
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
