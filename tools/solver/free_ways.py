#!/usr/bin/env python3
"""Zaehlt die verschiedenen WEGE zum Ausgang im offenen Blatt (`free: true`,
Lauf R1, B4) und gibt je Weg eine Beispiel-Zugfolge aus.

Was ist ein verschiedener Weg? Streng, so wie der Spieler es empfindet:
  1. **Andere Striche.** Ein Weg ist eine Menge von Pinselpunkten, mit der man
     hinauskommt, wenn auf den anderen Punkten nie ein Echo liegt, und aus der
     kein Punkt fehlen darf (kleinste Menge). Damit zaehlt nicht: derselbe Weg
     mit einem Strich mehr, mit anderer Reihenfolge, mit Umweg oder mit einem
     zusaetzlichen Echo auf dem Boden.
  2. **Unter den Fuessen.** Auf jedem dieser Striche steht oder klettert Inky
     im Beispielweg. Ein Punkt, dessen Echo nur Stufe ist, macht keinen Weg.
  3. **Anderer Verlauf.** Zwei Wege sind verschieden, wenn sie hoechstens die
     Haelfte der Zellen teilen, in denen Inky steht (gemeinsame durch alle
     Zellen beider Wege). Den Verlauf misst der kuerzeste Weg der Menge.
Gezaehlt wird die groesste Gruppe von Wegen, die alle paarweise verschieden
sind.

Dazu die Probe "keine Sackgasse": Aus jedem erreichbaren Zustand fuehrt ein Weg
hinaus. Beides rechnet auf allen erreichbaren Zustaenden bei der Tinte des Raums.

Aufruf: python tools/solver/free_ways.py [raum.txt]
Ausgang 1, wenn es weniger als MIN_WAYS Wege oder eine Sackgasse gibt.
"""

from __future__ import annotations

import os
import sys
import time
from collections import deque
from itertools import combinations

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402
from room_lab import fmt  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFAULT = os.path.join(ROOT, "game", "levels", "rooms", "w05_12_05.txt")
MIN_WAYS = 4
MAX_SHARED = 0.5
MAX_STATES = 400_000


def brush_points(d):
    return [(c, r) for r in range(d.rows) for c in range(d.cols)
            if d.at((c, r)) in solver.BRUSH]


class Graph:
    """Alle erreichbaren Zustaende des Raums (ohne die nach einem Sieg), einmal
    gerechnet: je Zustand die Folgen (Aktion, Nummer), die Pinselpunkte, auf
    denen gerade ein Echo liegt, und ob es ein Sieg ueber den Ausgang ist."""

    def __init__(self, d, budget):
        points = set(brush_points(d))
        start = solver.start_state(d)
        self.states, self.next, self.won = [start], [], []
        index = {solver.key_of(start): 0}
        i = 0
        while i < len(self.states):
            state = self.states[i]
            i += 1
            self.won.append(bool(solver.goal_main(d, state)))
            steps = []
            if not state[11]:
                for action, nxt in solver.successors(d, state, budget):
                    key = (solver.key_of(nxt), nxt[11])
                    if key not in index:
                        if len(index) > MAX_STATES:
                            raise RuntimeError("Zustandsraum zu gross")
                        index[key] = len(self.states)
                        self.states.append(nxt)
                    steps.append((action, index[key]))
            self.next.append(steps)
        self.used = [frozenset(s[1] & points) for s in self.states]

    def shortest(self, allowed):
        """Kuerzester Weg zum Ausgang, wenn Echos nur auf den Pinselpunkten in
        `allowed` liegen duerfen: Liste (Aktion, Zustand) oder None."""
        prev = {0: None}
        todo = deque([0])
        while todo:
            i = todo.popleft()
            for action, j in self.next[i]:
                if j in prev or not self.used[j] <= allowed:
                    continue
                prev[j] = (i, action)
                if self.won[j]:
                    out = []
                    while prev[j] is not None:
                        i, action = prev[j]
                        out.append((action, self.states[j]))
                        j = i
                    return list(reversed(out))
                todo.append(j)
        return None

    def dead_ends(self):
        """Zahl der Zustaende, aus denen kein Weg hinausfuehrt."""
        back = [[] for _ in self.states]
        for i, steps in enumerate(self.next):
            for _action, j in steps:
                back[j].append(i)
        alive = [i for i, won in enumerate(self.won) if won]
        seen = set(alive)
        while alive:
            for i in back[alive.pop()]:
                if i not in seen:
                    seen.add(i)
                    alive.append(i)
        return len(self.states) - len(seen)


def trodden(d, states):
    """Pinselpunkte, auf deren Strich Inky im Lauf der Zustaende stand (Bruecke:
    die Zelle unter ihm) oder kletterte (Leiter: seine Zelle)."""
    out = set()
    for state in states:
        x, y = state[0]
        for owner, cells in solver.W(state).strokes.items():
            foot = (x, y) if d.at(owner) == "n" else (x, y + 1)
            if foot in cells:
                out.add(owner)
    return out


def minimal_sets(d, graph):
    """{kleinste Menge von Pinselpunkten: kuerzester Weg}."""
    points = brush_points(d)
    found = {}
    for size in range(len(points) + 1):
        for combo in combinations(points, size):
            use = frozenset(combo)
            if any(f <= use for f in found):
                continue
            path = graph.shortest(use)
            if path is not None:
                found[use] = path
    return found


def shared(a, b):
    return len(a & b) / len(a | b)


def best_group(ways):
    """Groesste Gruppe paarweise verschiedener Wege (Indizes)."""
    n = len(ways)
    for size in range(n, 0, -1):
        for combo in combinations(range(n), size):
            if all(shared(ways[i]["cells"], ways[j]["cells"]) <= MAX_SHARED
                   for i, j in combinations(combo, 2)):
                return list(combo)
    return []


def free_ways(d, graph):
    """(alle Wege nach Regel 1 und 2, Indizes der groessten Gruppe nach Regel 3,
    verworfene Mengen)."""
    start = graph.states[0]
    ways, dropped = [], []
    for use, path in minimal_sets(d, graph).items():
        states = [start] + [s for (_a, s) in path]
        row = {"points": sorted(use), "actions": [a for (a, _s) in path],
               "cells": {s[0] for s in states}}
        (ways if trodden(d, states) >= use else dropped).append(row)
    return ways, best_group(ways), dropped


def picture(d, way):
    """Das Blatt mit dem Weg: 'o' Inkys Zellen, '+' ein benutzter Punkt."""
    out = []
    for r in range(d.rows):
        row = ""
        for c in range(d.cols):
            ch = d.at((c, r))
            if (c, r) in way["points"]:
                ch = "+"
            elif (c, r) in way["cells"] and ch not in "SE":
                ch = "o"
            row += ch
        out.append(row)
    return out


def main() -> int:
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT
    with open(path, encoding="utf-8") as f:
        d = solver.parse(f.read(), os.path.basename(path)[:-4])
    if d.error:
        print("parst nicht:", d.error)
        return 1
    t0 = time.time()
    try:
        graph = Graph(d, d.ink)
    except RuntimeError as e:
        print(e)
        return 1
    ways, group, dropped = free_ways(d, graph)
    for i, way in enumerate(ways):
        mark = "Weg" if i in group else "zu aehnlich"
        names = " ".join(f"{d.at(p)}({p[0]},{p[1]})" for p in way["points"])
        print(f"{mark} {i + 1}: Striche {names}, {len(way['actions'])} Zuege: "
              f"{fmt(way['actions'])}")
        for row in picture(d, way):
            print("    " + row)
    for way in dropped:
        print(f"nicht gezaehlt (ein Punkt ist nur Stufe): {way['points']} {fmt(way['actions'])}")
    for i, j in combinations(group, 2):
        print(f"gemeinsame Zellen {i + 1}/{j + 1}: "
              f"{shared(ways[i]['cells'], ways[j]['cells']):.0%}")
    ends = graph.dead_ends()
    print(f"{len(group)} verschiedene Wege (verlangt {MIN_WAYS}), "
          f"{len(ways)} kleinste Strichmengen, Sackgassen: {ends} von "
          f"{len(graph.states)} Zustaenden, {time.time() - t0:.0f} s")
    return 0 if len(group) >= MIN_WAYS and not ends else 1


if __name__ == "__main__":
    sys.exit(main())
