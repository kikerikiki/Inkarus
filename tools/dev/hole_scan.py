"""Lauf D, 3.4: Loecher ohne Zweck finden (und optional fuellen).

Ein Loch ist eine offene Zelle '.', die in KEINEM erreichbaren Zustand von
einer Regel angesehen wird: weder Inky noch ein Objekt steht dort, kein
gueltiger Wurf, kein Flug, kein Strich, keine Sichtlinie fragt sie ab.

Messung: Wir fahren den ganzen Zustandsraum (alle Aktionen, auch toedliche,
mit dem Tinten-Budget des Raums inkl. Tintenfaesser) und zeichnen jede Zelle
auf, die solver.is_solid oder Level.at waehrend einer GUELTIGEN Aktion abfragt
(ungueltige Wurfziele zaehlen nicht). Dazu kommen alle Zellen, auf denen
Inky oder ein Objekt in einem Zustand liegt, und die Zelle direkt ueber
jeder Zelle, auf der Inky je steht (Kopffreiheit: offener Raum, kein Loch in
der Wand).

Sicherheitsnetz: Jeder Kandidat wird mit Wand gefuellt und der Raum neu
geloest. Er gilt nur, wenn solve() (par, Laenge, Zahl der Minimalloesungen,
Falle, Tropfen, geheimer Ausgang) und die Zahl der erreichbaren Zustaende
gleich bleiben. Erst alle zusammen; scheitert das, einzeln.

    python tools/dev/hole_scan.py [w03 ...]          # nur melden
    python tools/dev/hole_scan.py --write [w03 ...]  # in den Bauplaenen fuellen
"""
from __future__ import annotations

import glob
import json
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import solver  # noqa: E402

ROOMS = os.path.join(ROOT, "game", "levels", "rooms")
PLANS = os.path.join(ROOT, "game", "levels", "plans")
SOLVE_KEYS = ("solvable", "par_solver", "shortest", "min_solutions", "trap_ok",
              "drop_reachable", "drop_par", "drop_len", "drop_extra",
              "secret_reachable", "secret_par", "secret_len", "no_echo_solvable")


class _Rec:
    on = False
    cur: set = set()


def _install():
    orig_solid = solver.is_solid
    orig_at = solver.Level.at

    def is_solid(d, w, cell):
        if _Rec.on:
            _Rec.cur.add(tuple(cell))
        return orig_solid(d, w, cell)

    def at(self, cell):
        if _Rec.on:
            _Rec.cur.add(tuple(cell))
        return orig_at(self, cell)

    solver.is_solid = is_solid
    solver.Level.at = at


_install()


def _state_cells(state):
    (player, statues, wet, filled, blocks, boulders, used, eaters, tick,
     spent, dead, won, drop, ships, koi, bamboo, strokes, awake, rn) = state
    out = {player}
    out |= set(statues) | {c for c, _t in wet} | set(filled) | set(blocks)
    out |= set(boulders) | {e[0] for e in eaters} | set(ships)
    out |= {k[0] for k in koi}
    for item in bamboo:
        out.add(item[0])
    for item in strokes:
        out.add(item[0])
    return out


def touched(d, max_states=150_000):
    """Alle angesehenen Zellen ueber den ganzen Zustandsraum. None, wenn der
    Raum zu gross ist."""
    seen = set()
    heads = set()   # Zellen, auf denen Inky je steht (Kopffreiheit darueber)
    _Rec.on = False
    start = solver.start_state(d)
    keys = {solver.key_of(start)}
    queue = [start]
    seen |= _state_cells(start)
    while queue:
        state = queue.pop()
        if state[10] or state[11]:
            continue
        actions = []
        for dx in (-1, 1):
            actions.append(lambda s=state, a=dx: solver.apply_move(d, s, a))
        for dy in (-1, 1):
            actions.append(lambda s=state, a=dy: solver.apply_climb(d, s, a))
        for r in range(d.rows):
            for c in range(d.cols):
                actions.append(lambda s=state, t=(c, r): solver.apply_throw(d, s, t))
        for t in list(state[1]) + [cell for (cell, _tm) in state[2]]:
            actions.append(lambda s=state, a=t: solver.apply_suck(d, s, a))
        for act in actions:
            _Rec.cur = set()
            _Rec.on = True
            try:
                nxt = act()
            finally:
                _Rec.on = False
            if nxt is None:
                continue
            seen |= _Rec.cur
            seen |= _state_cells(nxt)
            heads.add(nxt[0])
            k = solver.key_of(nxt)
            if k not in keys:
                keys.add(k)
                if len(keys) > max_states:
                    return None, len(keys)
                queue.append(nxt)
    # Die Luft direkt ueber Inky ist kein Loch in der Wand: sie bleibt offen,
    # auch wenn keine Regel sie abfragt (sonst stuende eine Decke auf dem Kopf).
    seen |= {(x, y - 1) for (x, y) in heads}
    heads.add(start[0])
    seen |= {(x, y - 1) for (x, y) in heads}
    return seen, len(keys)


def _signature(text, rid):
    with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False,
                                     encoding="utf-8", prefix=rid + "_") as f:
        f.write(text)
        tmp = f.name
    try:
        res = solver.solve(tmp)
    finally:
        os.unlink(tmp)
    d = solver.parse(text, rid)
    _cells, n = touched(d)
    return tuple(res.get(k) for k in SOLVE_KEYS), n


def _grid_rows(lines):
    """Indizes der Rasterzeilen einer Raumdatei (wie solver.parse)."""
    rows = []
    for i, raw in enumerate(lines):
        ln = raw.rstrip()
        if ln.startswith("#") and ":" in ln and not rows:
            continue
        if ln.strip():
            rows.append(i)
    return rows


def _fill(text, cells):
    lines = text.split("\n")
    rows = _grid_rows(lines)
    for (c, r) in cells:
        row = lines[rows[r]]
        assert row[c] == ".", (row, c)
        lines[rows[r]] = row[:c] + "#" + row[c + 1:]
    return "\n".join(lines)


def holes_of(path):
    text = open(path, encoding="utf-8").read()
    rid = os.path.basename(path)[:-4]
    d = solver.parse(text, rid)
    if d.error:
        return rid, None, "Fehler: " + d.error
    seen, n = touched(d)
    if seen is None:
        return rid, None, f"zu gross ({n})"
    cand = sorted(((c, r) for r in range(d.rows) for c in range(d.cols)
                   if d.lines[r][c] == "." and (c, r) not in seen),
                  key=lambda p: (p[1], p[0]))
    if not cand:
        return rid, [], ""
    base = _signature(text, rid)
    if _signature(_fill(text, cand), rid) == base:
        return rid, cand, ""
    ok = [p for p in cand if _signature(_fill(text, [p]), rid) == base]
    return rid, ok, f"{len(cand) - len(ok)} Kandidaten aendern den Raum"


def write_plan(world, found):
    """Fuellt die Loecher im Bauplan: Raum-Raster dort sind identisch mit den
    Rastern der Raumdateien (mkrooms kopiert sie)."""
    path = os.path.join(PLANS, world + ".txt")
    lines = open(path, encoding="utf-8").read().split("\n")
    level, idx, cur = None, 0, None
    room_grid = {}
    for i, raw in enumerate(lines):
        ln = raw.rstrip()
        m = re.match(r"== (w\d\d_\d\d)", ln)
        if m:
            level, idx, cur = m.group(1), 0, None
        elif ln.startswith("-- "):
            idx += 1
            cur = room_grid.setdefault(f"{level}_{idx:02d}", [])
        elif ln.startswith(("@ ", "! ")):
            continue
        elif ln.strip() and cur is not None:
            cur.append(i)
    for rid, cells in found.items():
        rows = room_grid[rid]
        for (c, r) in cells:
            row = lines[rows[r]]
            assert row[c] == ".", (rid, c, r, row)
            lines[rows[r]] = row[:c] + "#" + row[c + 1:]
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines))


def main(argv):
    write = "--write" in argv
    worlds = [a for a in argv if re.fullmatch(r"w0\d", a)] or ["w01", "w02", "w03", "w04", "w05"]
    report = {}
    for world in worlds:
        found = {}
        for path in sorted(glob.glob(os.path.join(ROOMS, world + "_*.txt"))):
            rid, cells, note = holes_of(path)
            if cells:
                found[rid] = cells
            if cells or note:
                print(f"{rid}: {cells if cells else ''} {note}".rstrip(), flush=True)
        total = sum(len(v) for v in found.values())
        print(f"== {world}: {total} Loecher in {len(found)} Raeumen", flush=True)
        report[world] = {k: v for k, v in found.items()}
        if write and found:
            write_plan(world, found)
    out = os.path.join(ROOT, "build", "ld", "holes.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    old = json.load(open(out)) if os.path.exists(out) else {}
    old.update({w: {k: [list(p) for p in v] for k, v in r.items()} for w, r in report.items()})
    json.dump(old, open(out, "w"), indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
