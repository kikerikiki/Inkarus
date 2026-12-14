#!/usr/bin/env python3
"""Gemeinsame Helfer fuer Raum-Pruefungen (Runde 4): Raster lesen, Raster
vergleichen (auch gespiegelt), Mechaniken eines Raums bestimmen."""

from __future__ import annotations

# Zellzeichen -> Mechanik-Name. Kern (Wand, Spawn, Ausgang, Tropfen, leer)
# zaehlt nicht als Mechanik.
MECHANIC_OF = {
    "o": "punkte", "x": "radierer", "P": "platte", "Q": "platte",
    "D": "tuer", "F": "tuer", "~": "pfuetze", "i": "fass", "V": "sauger",
    "H": "leiter", "B": "block", "O": "boulder", "L": "lichtfalle",
    "R": "rift", "N": "notiz", "a": "sand", "^": "spikes", "c": "kaffee",
    "l": "lampe", "[": "band", "]": "band", "z": "presse", "p": "papier",
    "f": "sperrzone", "G": "zahnrad", "j": "zahnluecke", "m": "magnet",
    "h": "redacted", "t": "klebe", "k": "fresser", "<": "waage", ">": "waage",
    "X": "geheim",
    # Welt 3 (Origami) und Welt 5 (Tuschebild), Lauf A. Die Schere ist die
    # Lichtfalle 'L'. 'n' ist eine eigene Mechanik (Leiter statt Bruecke, eigene
    # Karte pinsel_hoch). Schiff 'b' und Koi 'C' stehen in Wasser.
    "U": "faltboden", "W": "faltboden", "b": "schiff", "(": "frosch",
    ")": "frosch", "e": "pinsel", "w": "pinsel", "n": "pinsel_hoch",
    "C": "koi", "Y": "bambus",
    # Welt 4 (Regen), Lauf T1. Der Regen selbst kommt aus der Kopfzeile
    # `rain`. Der Wolken-Stopper 'I' gehoert zur Wolke.
    "u": "weichpapier", "v": "loeschblatt", "K": "wolke", "I": "wolke",
    "d": "dunkel", "J": "haken",
    # Welt 2 als Wut (Lauf T3): Glut und rissige Wand.
    "g": "glut", "%": "risswand",
    # Lauf T5: das alte Echo (vorgesetztes trockenes Echo, nicht zurueckholbar).
    "A": "altes_echo",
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
    swap = {"[": "]", "]": "[", "<": ">", ">": "<", "(": ")", ")": "(",
            "e": "w", "w": "e"}
    return ["".join(swap.get(ch, ch) for ch in reversed(row)) for row in grid]


def _diff(a: list, b: list) -> float:
    cells = len(a) * len(a[0])
    return sum(1 for ra, rb in zip(a, b) for ca, cb in zip(ra, rb) if ca != cb) / cells


def _trim(grid: list) -> list:
    """Schneidet reine Wandzeilen und -spalten am Rand ab und legt genau
    einen Wandring um den Inhalt. Macht Raeume vergleichbar, die sich nur in
    der Wanddicke oder Lage im Raster unterscheiden."""
    rows = [r for r in grid]
    while len(rows) > 1 and set(rows[0]) == {"#"}:
        rows.pop(0)
    while len(rows) > 1 and set(rows[-1]) == {"#"}:
        rows.pop()
    while len(rows[0]) > 1 and all(r[0] == "#" for r in rows):
        rows = [r[1:] for r in rows]
    while len(rows[0]) > 1 and all(r[-1] == "#" for r in rows):
        rows = [r[:-1] for r in rows]
    width = len(rows[0]) + 2
    return ["#" * width] + ["#" + r + "#" for r in rows] + ["#" * width]


def _same_size_diff(na: list, nb: list) -> float:
    if len(na) != len(nb) or len(na[0]) != len(nb[0]):
        return 1.0
    return min(_diff(na, nb), _diff(na, _mirror(nb)))


def difference(a: list, b: list) -> float:
    """Anteil abweichender Zellen (0..1) — die Duplikatregel aus dem Auftrag:
    unter 15 % gilt als Duplikat, auch gespiegelt. Spawn und Tropfen zaehlen
    als leer.

    Verglichen wird das Raster, wie es ist, UND das auf den Inhalt
    zugeschnittene Raster (_trim): Ein Raum wird nicht dadurch neu, dass er
    eine Wandspalte mehr hat oder im Raster verschoben ist. Raster, die auch
    zugeschnitten verschieden gross sind, gelten als verschieden."""
    na, nb = _norm(a), _norm(b)
    return min(_same_size_diff(na, nb), _same_size_diff(_trim(na), _trim(nb)))


def likeness(a: list, b: list) -> float:
    """Wie aehnlich zwei Raeume AUSSEHEN (0 = gleich, 1 = nichts gemeinsam),
    unabhaengig von Groesse und Lage: abweichende Zellen im Verhaeltnis zu
    allen Zellen, die in mindestens einem Raster keine Wand sind, ueber jede
    Verschiebung und gespiegelt. Kein Test, sondern ein Hinweis fuer die
    Selbstkritik (room_lab, ROOM_REVIEW): kleine Werte heissen "sieht aus
    wie", nicht "ist ein Duplikat"."""
    na, nb = _norm(a), _norm(b)
    height = max(len(na), len(nb))
    width = max(len(na[0]), len(nb[0]))

    def place(grid):
        h, w = len(grid), len(grid[0])
        out = []
        for dy in range(height - h + 1):
            for dx in range(width - w + 1):
                rows = ["#" * width] * dy
                rows += ["#" * dx + row + "#" * (width - w - dx) for row in grid]
                rows += ["#" * width] * (height - h - dy)
                out.append(rows)
        return out

    def content_diff(x, y):
        differ = content = 0
        for rx, ry in zip(x, y):
            for cx, cy in zip(rx, ry):
                if cx != "#" or cy != "#":
                    content += 1
                    differ += cx != cy
        return differ / content if content else 0.0

    best = 1.0
    pa = place(na)
    for cand in (nb, _mirror(nb)):
        for pb in place(cand):
            for qa in pa:
                best = min(best, content_diff(qa, pb))
    return best


def mechanics_of(text: str) -> frozenset:
    """Mechanik-Set eines Raums: aus den Zellzeichen plus Header (wet, wind,
    fold: inverse)."""
    grid = grid_of(text)
    head = header_of(text)
    mechs = {MECHANIC_OF[ch] for row in grid for ch in row if ch in MECHANIC_OF}
    if head.get("wet") in ("on", "forever"):
        mechs.add("nass")
    if head.get("wind", "0") not in ("0", ""):
        mechs.add("wind")
    if head.get("fold") == "inverse":
        mechs.add("falt_verkehrt")
    if "rain" in head:
        mechs.add("regen")
    return frozenset(mechs)


# ---------------------------------------------------------------- Kennzahlen

import hashlib  # noqa: E402
import json  # noqa: E402
import math  # noqa: E402
import os  # noqa: E402

_HERE = os.path.dirname(os.path.abspath(__file__))
CACHE_PATH = os.path.join(_HERE, ".rooms_cache.json")
# Bei jeder Aenderung an Regeln oder Kennzahlen erhoehen: verwirft den Cache.
CACHE_VERSION = 28  # Lauf T7: Stufe durch Toedliches toetet, Brocken faellt durch die rissige Wand weiter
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
    # Der trap-Eintrag aendert keine Kennzahl dieses Caches (first_move_trap
    # misst check_challenge): Er zaehlt nicht zum Schluessel.
    keyed = "".join(ln for ln in text.splitlines(True) if not ln.startswith("# trap:"))
    key = hashlib.sha1(keyed.encode("utf-8")).hexdigest()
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
    r["dead_ends"] = None
    if not r["error"] and r["solvable"]:
        d = solver.parse(text, room_id)
        r["actions"] = solver.trace_solution(d, r["par_solver"])
        r["uses_suck"] = any(a[0] == "s" for a in r["actions"])
        # slack misst, ob der Raum IM SPIEL verloren ist: also mit dem
        # echten Tintenbudget des Raums, nicht mit par.
        r["slack"] = solver.metrics(d, r["ink_max"], r["shortest"], {}, 0)["slack"]
        r["dead_ends"] = dead_ends(d, r["ink_max"])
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
      'laufen'   — par == 0 (der Raum braucht kein Echo)
    'geheim' (X) zaehlt nicht mit: der geheime Ausgang ist keine Mechanik."""
    mechs = set(mechanics_of(text)) - {"geheim"}
    if (metrics.get("par_solver") or 0) == 0:
        mechs.add("laufen")
    if metrics.get("uses_suck"):
        mechs.add("saugen")
    if (metrics.get("par_solver") or 0) >= 2:
        mechs.add("mehrfach")
    return frozenset(mechs)


def dead_ends(d, budget, max_states=150_000):
    """Zahl der erreichbaren Zustaende, aus denen der Raum (mit Budget
    `budget`, ueber 'E') nicht mehr loesbar ist — Sackgassen. Tod zaehlt
    nicht: der setzt den Raum zurueck. None = Zustandsraum zu gross.
    Einfuehrungsraeume (Header `note:`) muessen 0 haben: Man darf sich dort
    nicht festspielen koennen."""
    import solver
    from collections import deque
    start = solver.start_state(d)
    if start[10] or start[11]:
        return 0
    index = {solver.key_of(start): 0}
    preds = [[]]
    wins = set()
    q = deque([start])
    while q:
        if len(index) > max_states:
            return None
        cur = q.popleft()
        ci = index[solver.key_of(cur)]
        for _a, nxt in solver.successors(d, cur, budget):
            if nxt[11]:
                if solver.goal_main(d, nxt):
                    wins.add(ci)
                continue
            k = solver.key_of(nxt)
            if k not in index:
                index[k] = len(preds)
                preds.append([])
                q.append(nxt)
            preds[index[k]].append(ci)
    good = set(wins)
    stack = list(wins)
    while stack:
        i = stack.pop()
        for p in preds[i]:
            if p not in good:
                good.add(p)
                stack.append(p)
    return len(preds) - len(good)


def mask_of(grid: list) -> list:
    """Silhouette: nur Wand gegen Nicht-Wand."""
    return ["".join("#" if ch == "#" else "." for ch in row) for row in grid]


def silhouette_distance(a: list, b: list) -> float:
    """Wie verschieden die FORM zweier Raeume ist (0 = gleiche Silhouette),
    unabhaengig von Groesse, Lage und Spiegelung."""
    return likeness(mask_of(a), mask_of(b))
