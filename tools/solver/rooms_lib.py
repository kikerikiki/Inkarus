#!/usr/bin/env python3
"""Gemeinsame Helfer fuer Raum-Pruefungen (Runde 4): Raster lesen, Raster
vergleichen (auch gespiegelt), Mechaniken eines Raums bestimmen."""

from __future__ import annotations

# Zellzeichen -> Mechanik-Name. Kern (Wand, Spawn, Ausgang, Tropfen, leer)
# zaehlt nicht als Mechanik.
MECHANIC_OF = {
    "o": "punkte", "x": "radierer", "P": "platte", "Q": "platte",
    "D": "platte", "F": "platte", "~": "pfuetze", "i": "fass", "V": "sauger",
    "H": "leiter", "B": "block", "O": "boulder", "L": "lichtfalle",
    "R": "rift", "N": "notiz", "a": "sand", "^": "spikes", "c": "kaffee",
    "l": "lampe", "[": "band", "]": "band", "z": "presse", "p": "papier",
    "f": "sperrzone", "G": "zahnrad", "j": "zahnluecke", "m": "magnet",
    "h": "redacted", "t": "klebe", "k": "fresser", "<": "waage", ">": "waage",
    "X": "geheim",
}
# Fuer den Vergleich sind diese Zeichen gleichwertig mit "leer".
_NEUTRAL = {"S": ".", "*": "."}


def grid_of(text: str) -> list:
    """Rasterzeilen einer Raumdatei (ohne Header)."""
    out = []
    for raw in text.split("\n"):
        line = raw.rstrip()
        if not line.strip():
            continue
        if line.startswith("#") and ":" in line and not out:
            continue
        out.append(line)
    return out


def header_of(text: str) -> dict:
    head = {}
    for raw in text.split("\n"):
        line = raw.rstrip()
        if line.startswith("#") and ":" in line:
            key, _, value = line.lstrip("#").partition(":")
            head.setdefault(key.strip(), value.strip())
        elif line.strip():
            break
    return head


def _norm(grid: list) -> list:
    return ["".join(_NEUTRAL.get(ch, ch) for ch in row) for row in grid]


def _mirror(grid: list) -> list:
    swap = {"[": "]", "]": "[", "<": ">", ">": "<"}
    return ["".join(swap.get(ch, ch) for ch in reversed(row)) for row in grid]


def _diff(a: list, b: list) -> float:
    cells = len(a) * len(a[0])
    return sum(1 for ra, rb in zip(a, b) for ca, cb in zip(ra, rb) if ca != cb) / cells


def difference(a: list, b: list) -> float:
    """Anteil abweichender Zellen (0..1), Minimum aus direkt und gespiegelt.
    Spawn und Tropfen zaehlen als leer. Verschieden grosse Raster gelten als
    voellig verschieden (1.0)."""
    if len(a) != len(b) or len(a[0]) != len(b[0]):
        return 1.0
    na, nb = _norm(a), _norm(b)
    return min(_diff(na, nb), _diff(na, _mirror(nb)))


def mechanics_of(text: str) -> frozenset:
    """Mechanik-Set eines Raums: aus den Zellzeichen plus Header (wet, wind)."""
    grid = grid_of(text)
    head = header_of(text)
    mechs = {MECHANIC_OF[ch] for row in grid for ch in row if ch in MECHANIC_OF}
    if head.get("wet") == "on":
        mechs.add("nass")
    if head.get("wind", "0") not in ("0", ""):
        mechs.add("wind")
    return frozenset(mechs)


# ---------------------------------------------------------------- Kennzahlen

import hashlib  # noqa: E402
import json  # noqa: E402
import math  # noqa: E402
import os  # noqa: E402

_HERE = os.path.dirname(os.path.abspath(__file__))
CACHE_PATH = os.path.join(_HERE, ".rooms_cache.json")
# Bei jeder Aenderung an Regeln oder Kennzahlen erhoehen: verwirft den Cache.
CACHE_VERSION = 3
_cache = None


def _load_cache() -> dict:
    global _cache
    if _cache is None:
        _cache = {}
        if os.path.exists(CACHE_PATH):
            try:
                data = json.load(open(CACHE_PATH, encoding="utf-8"))
                if data.get("version") == CACHE_VERSION:
                    _cache = data.get("rooms", {})
            except (OSError, ValueError):
                _cache = {}
    return _cache


def save_cache() -> None:
    if _cache is None:
        return
    with open(CACHE_PATH, "w", encoding="utf-8") as f:
        json.dump({"version": CACHE_VERSION, "rooms": _cache}, f)


def room_score(depth: int, states: int, branch: float, minsol: int,
               slack: int, par: int) -> int:
    """Difficulty-Score 0..100 fuer einen RAUM (docs/DIFFICULTY.md).
    Gegenueber der Level-Formel aus Runde 3 sind die Kappen an kurze Raeume
    angepasst (Laenge 14 statt 36, Zustandsraum 10^4 statt 10^5, par 4 statt
    6). Kontrolle, nie Ziel: kein Raum wird auf diesen Wert hin gebaut."""
    log_states = max(0.0, min((math.log10(max(states, 1)) - 1.0) / 3.0, 1.0))
    s = (
        0.30 * min(depth, 14) / 14.0
        + 0.20 * log_states
        + 0.20 * min(par, 4) / 4.0
        + 0.10 * ((4 - min(minsol, 4)) / 3.0) * min(depth, 12) / 12.0
        + 0.10 * (5 - min(slack, 5)) / 5.0
        + 0.10 * min(branch, 12.0) / 12.0
    )
    return max(0, min(100, round(100 * s)))


def room_metrics(path: str) -> dict:
    """Loest einen Raum mit allen Kennzahlen (gecacht ueber den Dateiinhalt).
    Zusaetzlich zu solver.solve: `text`-unabhaengige Felder
      uses_suck — die exportierte Minimalloesung saugt mindestens einmal
      score     — room_score
      actions / drop_actions / secret_actions — Loesungswege fuer replay_all
    """
    import solver
    text = open(path, encoding="utf-8").read()
    key = hashlib.sha1(text.encode("utf-8")).hexdigest()
    cache = _load_cache()
    if key in cache:
        return dict(cache[key], id=os.path.basename(path)[:-4])
    room_id = os.path.basename(path)[:-4]
    r = solver.solve(path, with_metrics=True)
    r["actions"] = None
    r["drop_actions"] = None
    r["secret_actions"] = None
    r["uses_suck"] = False
    r["score"] = None
    if not r["error"] and r["solvable"]:
        d = solver.parse(text, room_id)
        r["actions"] = solver.trace_solution(d, r["par_solver"])
        r["uses_suck"] = any(a[0] == "s" for a in r["actions"])
        r["score"] = room_score(r["depth"], r["states"], r["branch"],
                                r["min_solutions"], r["slack"], r["par_solver"])
        if r["drop_reachable"]:
            r["drop_actions"] = solver.trace_solution(d, r["drop_par"],
                                                      goal=solver.goal_drop)
        if r["secret_reachable"]:
            r["secret_actions"] = solver.trace_solution(d, r["secret_par"],
                                                        goal=solver.goal_secret)
    cache[key] = r
    return dict(r, id=room_id)


def technique_set(text: str, metrics: dict) -> frozenset:
    """Mechanik-Set fuer die Vielfaltsregel: Zellzeichen und Header (siehe
    mechanics_of) plus zwei aus der Loesung abgeleitete Techniken, damit
    reine Kern-Raeume nicht alle als dasselbe Set zaehlen:
      'saugen'   — die Minimalloesung holt ein Echo zurueck
      'mehrfach' — par >= 2 (mehrere Echos gleichzeitig in der Welt)
    'geheim' (X) zaehlt nicht mit: der geheime Ausgang ist keine Mechanik."""
    mechs = set(mechanics_of(text)) - {"geheim"}
    if metrics.get("uses_suck"):
        mechs.add("saugen")
    if (metrics.get("par_solver") or 0) >= 2:
        mechs.add("mehrfach")
    return frozenset(mechs)
