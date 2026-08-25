#!/usr/bin/env python3
"""Headless-Solver fuer Inkarus-Puzzle-Level.

Spiegelt game/scripts/puzzle/puzzle_rules.gd 1:1 (Bresenham-Sichtlinie,
Settle-Reihenfolge, Wurf-/Saug-Validierung). Wer dort eine Regel aendert,
aendert sie auch hier — sonst luegt der Solver.

BFS ueber den Zustandsraum (Player, Statuen, gefuellte Pfuetzen, Verbrauch):
  - Aktionen: Schritt links/rechts (inkl. 1-Zellen-Stufe), Echo werfen,
    Statue zuruecksaugen (nur Reichweite + Sichtlinie).
  - par = kleinstes Budget B, mit dem das Level loesbar ist.
  - Zusaetzlich: Laenge der kuerzesten Loesung in Aktionen und die Anzahl
    unterschiedlicher Minimalloesungen. "Unterschiedlich" heisst: die Menge
    der Wurfziele unterscheidet sich (unter allen kuerzesten Loesungen mit
    Budget par). Zaehlung bricht bei 4 ab — relevant ist nur "<= 3".

Aufruf: python solver.py <level.txt> [--json]
"""

from __future__ import annotations

import json
import sys
from collections import deque
from dataclasses import dataclass, field

UP = (0, -1)
DOWN = (0, 1)

MAX_COLS = 10
MAX_ROWS = 14


@dataclass
class Level:
    id: str = ""
    name: str = ""
    par: int = 0
    ink: int = 0
    radius: int = 3
    mechanics: list = field(default_factory=list)
    cols: int = 0
    rows: int = 0
    lines: list = field(default_factory=list)   # Zeilen ohne 'S'
    spawn: tuple = (-1, -1)
    exit_cell: tuple = (-1, -1)
    has_o: bool = False
    error: str = ""

    def at(self, cell):
        c, r = cell
        if r < 0 or r >= self.rows or c < 0 or c >= self.cols:
            return "#"
        return self.lines[r][c]

    def in_bounds(self, cell):
        c, r = cell
        return 0 <= c < self.cols and 0 <= r < self.rows

    def plate_cells(self, group):
        ch = "P" if group == 0 else "Q"
        return [(c, r) for r in range(self.rows) for c in range(self.cols)
                if self.lines[r][c] == ch]


def parse(text: str, level_id: str) -> Level:
    d = Level(id=level_id)
    grid_lines = []
    for raw in text.split("\n"):
        line = raw.rstrip()
        if line.startswith("#") and ":" in line and not grid_lines:
            body = line.lstrip("#").strip()
            key, _, value = body.partition(":")
            key, value = key.strip(), value.strip()
            if key == "name":
                d.name = value
            elif key == "par":
                d.par = int(value)
            elif key == "ink":
                d.ink = int(value)
            elif key == "radius":
                d.radius = int(value)
            elif key == "mechanics":
                d.mechanics = [m.strip() for m in value.split(",")]
        elif not line.strip():
            continue
        else:
            grid_lines.append(line)
    if not grid_lines:
        d.error = "kein Grid"
        return d
    d.rows = len(grid_lines)
    d.cols = len(grid_lines[0])
    if d.rows > MAX_ROWS or d.cols > MAX_COLS:
        d.error = f"Grid zu gross: {d.cols}x{d.rows}"
        return d
    for r, line in enumerate(grid_lines):
        if len(line) != d.cols:
            d.error = f"Zeile {r} hat Laenge {len(line)}, erwartet {d.cols}"
            return d
        chars = list(line)
        for c, ch in enumerate(chars):
            if ch == "S":
                if d.spawn[0] >= 0:
                    d.error = "mehr als ein Spawn"
                    return d
                d.spawn = (c, r)
                chars[c] = "."
            elif ch == "E":
                if d.exit_cell[0] >= 0:
                    d.error = "mehr als ein Exit"
                    return d
                d.exit_cell = (c, r)
            elif ch == "o":
                d.has_o = True
            elif ch not in ".#xPQDF~":
                d.error = f"unbekanntes Zeichen '{ch}' bei {c},{r}"
                return d
        d.lines.append("".join(chars))
    if d.spawn[0] < 0:
        d.error = "kein Spawn (S)"
    elif d.exit_cell[0] < 0:
        d.error = "kein Exit (E)"
    return d


# Zustand: (player, statues frozenset, filled frozenset, spent, dead, won)
# spent ist NICHT ableitbar: in x/aus dem Grid verlorene Statuen bleiben bezahlt.

def initial_state(d: Level):
    return (d.spawn, frozenset(), frozenset(), 0, False, False)


def door_group(ch):
    return {"D": 0, "F": 1}.get(ch, -1)


def plate_group(ch):
    return {"P": 0, "Q": 1}.get(ch, -1)


def plate_pressed(d, player, statues, group):
    for cell in d.plate_cells(group):
        if player == cell or cell in statues:
            return True
    return False


def is_solid(d, player, statues, filled, cell):
    ch = d.at(cell)
    if ch == "#":
        return True
    if cell in statues:
        return True
    if ch == "~" and cell in filled:
        return True
    dg = door_group(ch)
    if dg >= 0:
        if plate_pressed(d, player, statues, dg):
            return False
        return player != cell
    return False


def is_lethal(d, filled, cell):
    ch = d.at(cell)
    return ch == "x" or (ch == "~" and cell not in filled)


def manhattan(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


def line_of_sight(d, player, statues, filled, a, b):
    """Bresenham, exakt wie in puzzle_rules.gd (Endpunkte blocken nicht)."""
    dx = abs(b[0] - a[0])
    dy = -abs(b[1] - a[1])
    sx = 1 if b[0] > a[0] else -1
    sy = 1 if b[1] > a[1] else -1
    err = dx + dy
    cur = list(a)
    while True:
        cur_t = (cur[0], cur[1])
        if cur_t != a and cur_t != b and is_solid(d, player, statues, filled, cur_t):
            return False
        if cur_t == b:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            cur[0] += sx
        if e2 <= dx:
            err += dx
            cur[1] += sy
    return True


def settle(d, player, statues, filled, spent):
    """Schwerkraft-Fixpunkt. Gibt (player, statues, filled, dead) zurueck.
    Reihenfolge exakt wie im Spiel: Statuen (unten zuerst), dann Player."""
    statues = set(statues)
    filled = set(filled)
    guard = 0
    while guard < 300:
        guard += 1
        changed = False
        for start in sorted(statues, key=lambda p: (-p[1], p[0])):
            if start not in statues:
                continue
            pos = start
            removed = False
            while True:
                below = (pos[0], pos[1] + 1)
                if not d.in_bounds(below):
                    statues.discard(start)
                    removed = True
                    changed = True
                    break
                if below == player:
                    break
                if is_solid(d, player, statues, filled, below):
                    break
                bch = d.at(below)
                if bch == "x":
                    statues.discard(start)
                    removed = True
                    changed = True
                    break
                if bch == "~" and below not in filled:
                    statues.discard(start)
                    filled.add(below)
                    removed = True
                    changed = True
                    break
                pos = below
            if not removed and pos != start:
                statues.discard(start)
                statues.add(pos)
                changed = True
        # Player fallen lassen
        moved = False
        while True:
            below = (player[0], player[1] + 1)
            if not d.in_bounds(below):
                return player, frozenset(statues), frozenset(filled), True
            if is_solid(d, player, statues, filled, below):
                break
            player = below
            moved = True
            if is_lethal(d, filled, player):
                return player, frozenset(statues), frozenset(filled), True
        changed = changed or moved
        if not changed:
            return player, frozenset(statues), frozenset(filled), False
    return player, frozenset(statues), frozenset(filled), False


def finish(d, player, statues, filled, spent):
    player, statues, filled, dead = settle(d, player, statues, filled, spent)
    won = (not dead) and player == d.exit_cell
    return (player, statues, filled, spent, dead, won)


def apply_move(d, state, dx):
    player, statues, filled, spent, dead, won = state
    if dead or won:
        return None
    t = (player[0] + dx, player[1])
    if not d.in_bounds(t):
        return None
    if not is_solid(d, player, statues, filled, t):
        if is_lethal(d, filled, t):
            return None
        player = t
    else:
        above = (player[0], player[1] - 1)
        t_up = (t[0], t[1] - 1)
        if not d.in_bounds(t_up):
            return None
        if is_solid(d, player, statues, filled, above) or \
           is_solid(d, player, statues, filled, t_up) or is_lethal(d, filled, t_up):
            return None
        player = t_up
    return finish(d, player, statues, filled, spent)


def throw_outcome(d, state, t, budget):
    player, statues, filled, spent, dead, won = state
    if dead or won or spent >= budget:
        return None
    if not d.in_bounds(t) or t == player:
        return None
    if is_solid(d, player, statues, filled, t):
        return None
    ch = d.at(t)
    if ch in ("E", "x"):
        return None
    if plate_group(ch) >= 0:
        return None
    if d.has_o and ch not in ("o", "~"):
        return None
    if manhattan(player, t) > d.radius:
        return None
    if not line_of_sight(d, player, statues, filled, player, t):
        return None
    if ch == "~" and t not in filled:
        return ("fill", t)
    pos = t
    while True:
        below = (pos[0], pos[1] + 1)
        if not d.in_bounds(below):
            return None
        if below == player:
            return None
        if is_solid(d, player, statues, filled, below):
            return ("rest", pos)
        bch = d.at(below)
        if bch in ("x", "E"):
            return None
        if bch == "~" and below not in filled:
            return ("fill", below)
        pos = below


def apply_throw(d, state, t, budget):
    out = throw_outcome(d, state, t, budget)
    if out is None:
        return None
    player, statues, filled, spent, dead, won = state
    kind, cell = out
    if kind == "fill":
        filled = filled | {cell}
    else:
        statues = statues | {cell}
    return finish(d, player, statues, filled, spent + 1)


def can_suck(d, state, t):
    player, statues, filled, spent, dead, won = state
    if dead or won or t not in statues:
        return False
    if manhattan(player, t) > d.radius:
        return False
    return line_of_sight(d, player, statues, filled, player, t)


def apply_suck(d, state, t):
    if not can_suck(d, state, t):
        return None
    player, statues, filled, spent, dead, won = state
    return finish(d, player, statues - {t}, filled, spent - 1)


def successors(d, state, budget):
    """Alle (aktion, folgezustand). aktion: ('m',dx) | ('t',cell) | ('s',cell)."""
    out = []
    for dx in (-1, 1):
        nxt = apply_move(d, state, dx)
        if nxt is not None and not nxt[4]:
            out.append((("m", dx), nxt))
    player, statues, filled, spent, dead, won = state
    if spent < budget:
        for r in range(d.rows):
            for c in range(d.cols):
                t = (c, r)
                nxt = apply_throw(d, state, t, budget)
                if nxt is not None and not nxt[4]:
                    out.append((("t", t), nxt))
    for t in statues:
        nxt = apply_suck(d, state, t)
        if nxt is not None and not nxt[4]:
            out.append((("s", t), nxt))
    return out


def key_of(state):
    player, statues, filled, spent, dead, won = state
    return (player, statues, filled, spent)


def bfs(d, budget, max_states=400_000):
    """Kuerzeste Loesung (in Aktionen) mit Budget-Deckel. Liefert
    (laenge oder None, dist-dict fuer die Loesungszaehlung). Der BFS laeuft
    nach dem ersten Sieg weiter, bis alle Ebenen < laenge fertig sind —
    sonst waere die dist-Map fuer count_min_solutions unvollstaendig."""
    start = finish(d, d.spawn, frozenset(), frozenset(), 0)
    if start[4]:
        return None, {}
    if start[5]:
        return 0, {key_of(start): 0}
    dist = {key_of(start): 0}
    q = deque([start])
    best = None
    while q:
        if len(dist) > max_states:
            raise RuntimeError("Zustandsraum zu gross")
        state = q.popleft()
        dcur = dist[key_of(state)]
        if best is not None and dcur >= best - 1:
            continue
        for _, nxt in successors(d, state, budget):
            if nxt[5]:
                if best is None:
                    best = dcur + 1
                continue
            k = key_of(nxt)
            if k not in dist:
                dist[k] = dcur + 1
                q.append(nxt)
    return best, dist


def count_min_solutions(d, budget, length, dist, cap=4, max_visits=200_000):
    """Anzahl unterschiedlicher Loesungen unter allen kuerzesten Loesungen.
    Zwei Loesungen gelten als gleich, wenn die Tinte am Ende an denselben
    Stellen steckt (Statuen + gefuellte Pfuetzen im Gewinnzustand) — reine
    Reihenfolge-Varianten desselben Aufbaus zaehlen nicht doppelt.
    Bricht bei `cap` ab; relevant ist nur "<= 3"."""
    start = finish(d, d.spawn, frozenset(), frozenset(), 0)
    signatures = set()
    visits = 0

    def dfs(state, depth):
        nonlocal visits
        if len(signatures) >= cap or visits > max_visits:
            return
        visits += 1
        for action, nxt in successors(d, state, budget):
            if nxt[5] and depth + 1 == length:
                signatures.add((nxt[1], nxt[2]))
                if len(signatures) >= cap:
                    return
                continue
            if depth + 1 >= length:
                continue
            if dist.get(key_of(nxt)) == depth + 1:
                dfs(nxt, depth + 1)

    dfs(start, 0)
    return len(signatures)


def trace_solution(d, budget):
    """Eine kuerzeste Loesung bei gegebenem Budget als Aktionsliste."""
    start = finish(d, d.spawn, frozenset(), frozenset(), 0)
    if start[4]:
        return None
    if start[5]:
        return []
    dist = {key_of(start): (0, None, None)}
    q = deque([start])
    while q:
        state = q.popleft()
        dcur = dist[key_of(state)][0]
        for action, nxt in successors(d, state, budget):
            if nxt[5]:
                path = [action]
                k = key_of(state)
                while k is not None:
                    _, pk, pa = dist[k]
                    if pa:
                        path.append(pa)
                    k = pk
                return list(reversed(path))
            k = key_of(nxt)
            if k not in dist:
                dist[k] = (dcur + 1, key_of(state), action)
                q.append(nxt)
    return None


def solve(path: str) -> dict:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    level_id = path.replace("\\", "/").rsplit("/", 1)[-1].rsplit(".", 1)[0]
    d = parse(text, level_id)
    result = {
        "id": d.id, "name": d.name, "par_header": d.par, "ink": d.ink,
        "radius": d.radius, "error": d.error, "solvable": False,
        "par_solver": None, "shortest": None, "min_solutions": None,
        "no_echo_solvable": None,
    }
    if d.error:
        return result
    for budget in range(0, d.ink + 1):
        length, dist = bfs(d, budget)
        if budget == 0:
            result["no_echo_solvable"] = length is not None
        if length is not None:
            result["solvable"] = True
            result["par_solver"] = budget
            result["shortest"] = length
            result["min_solutions"] = count_min_solutions(d, budget, length, dist)
            break
    return result


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    as_json = "--json" in sys.argv
    if not args:
        print(__doc__)
        sys.exit(2)
    r = solve(args[0])
    if "--trace" in sys.argv and r["solvable"]:
        d = parse(open(args[0], encoding="utf-8").read(), r["id"])
        for a in trace_solution(d, r["par_solver"]):
            print("   ", a)
    if as_json:
        print(json.dumps(r, ensure_ascii=False))
    else:
        if r["error"]:
            print(f"{r['id']}: PARSE-FEHLER: {r['error']}")
        elif not r["solvable"]:
            print(f"{r['id']}: UNLOESBAR (Budget {r['ink']})")
        else:
            print(f"{r['id']}: loesbar  par={r['par_solver']} (Header {r['par_header']})  "
                  f"ink={r['ink']}  kuerzeste Loesung={r['shortest']} Aktionen  "
                  f"Minimalloesungen={r['min_solutions']}"
                  f"{'+' if r['min_solutions'] >= 4 else ''}  "
                  f"ohne Echos loesbar={r['no_echo_solvable']}")
    sys.exit(0)


if __name__ == "__main__":
    main()
