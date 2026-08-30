#!/usr/bin/env python3
"""Difficulty-Score 0..100 aus den Solver-Metriken (Runde 3, D4).

Formel (dokumentiert in docs/DIFFICULTY.md — dort steht auch das Warum):

  score = 100 * ( 0.26 * min(depth, 36)/36
                + 0.20 * clamp((log10(states) - 1)/4, 0, 1)
                + 0.16 * min(par, 6)/6
                + 0.10 * ((4 - min(minsol, 4))/3) * min(depth, 20)/20
                + 0.18 * (5 - min(slack, 5))/5
                + 0.10 * min(branch, 12)/12 )

Die Gewichte sind kalibriert, nicht hergeleitet: minsol zaehlt nur
tiefengewichtet (ein Drei-Zuege-Level mit einem Weg ist nicht schwer),
states beginnt erst ueber 10 Zustaenden zu zaehlen, slack straft schnelle
Toedlichkeit. Ein maximal verschachteltes 10x14-Level landet nahe 100.
"""

from __future__ import annotations

import math


def score_of(depth: int, states: int, branch: float, minsol: int,
             slack: int, par: int) -> int:
    log_states = max(0.0, min((math.log10(max(states, 1)) - 1.0) / 4.0, 1.0))
    s = (
        0.26 * min(depth, 36) / 36.0
        + 0.20 * log_states
        + 0.16 * min(par, 6) / 6.0
        + 0.10 * ((4 - min(minsol, 4)) / 3.0) * min(depth, 20) / 20.0
        + 0.18 * (5 - min(slack, 5)) / 5.0
        + 0.10 * min(branch, 12.0) / 12.0
    )
    return max(0, min(100, round(100 * s)))


# Score-Baender pro Welt und verbindliche Verteilung (leicht/mittel/schwer).
# "leicht" = unteres Band-Drittel, "schwer" = oberes.
BANDS = {
    1: (5, 35, 11, 7, 2),
    2: (15, 50, 8, 8, 4),
    3: (30, 65, 5, 9, 6),
    4: (45, 85, 3, 8, 9),
    5: (60, 100, 2, 6, 12),
}


def band_class(world: int, score: int) -> str:
    lo, hi, _l, _m, _h = BANDS[world]
    third = (hi - lo) / 3.0
    if score < lo + third:
        return "leicht"
    if score < lo + 2 * third:
        return "mittel"
    return "schwer"
