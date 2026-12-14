#!/usr/bin/env python3
"""Headless-Solver fuer Inkarus-Puzzle-Level (Runde 3: volles Mechanik-Set).

Spiegelt game/scripts/puzzle/puzzle_rules.gd 1:1. Wer dort eine Regel aendert,
aendert sie auch hier — sonst luegt der Solver. Paritaet: parity_check.py.

Zustand (Tupel, alles hashbar):
  (player, statues, wet, filled, blocks, boulders, used, eaters, tick,
   spent, dead, won, drop, ships, koi, bamboo, strokes, awake)
  - drop:    Tintentropfen '*' dieses Raums eingesammelt (Index 12)
  - ships:   frozenset Wasserzellen mit Papierschiff 'b' (Index 13)
  - koi:     Tupel ((Zelle, Richtung), ...) sortiert nach (y, x) (Index 14)
  - bamboo:  frozenset (Spross-Zelle, Hoehe) fuer Hoehen > 0 (Index 15)
  - strokes: frozenset (Pinsel-Echo-Zelle, Tupel der Strichzellen) —
             einmal festgelegt, auch leer (Index 16)
  - awake:   frozenset wacher Bambus-Sprosse (Index 17)
  - statues: frozenset Zellen (trockene Statuen)
  - wet:     frozenset (Zelle, Restaktionen) — nasse Echos (D2)
  - filled:  frozenset gefuellter Pfuetzen-/Sandzellen
  - blocks:  frozenset Schiebebloecke 'B'
  - boulders:frozenset Boulder 'O'
  - used:    frozenset (Zelle, Tag) — Einmal-Bits: 'i' Fass geleert,
             'V' Sauger bezahlt, 'N' Note scharf/weg, 'p' Papier gebrochen,
             'j' Zahnluecke gefuellt; 'A' altes Echo in dieser Zelle (Lauf T5:
             es steht zugleich in statues, die Marke wandert mit)
  - eaters:  Tupel ((Zelle, Richtung), ...) sortiert
  - tick:    Aktionszahl (im Key nur tick % 2 — der globale Takt)

End-of-Action-Pipeline (exakt diese Reihenfolge, gespiegelt in GDScript):
  tick+1 -> Trocknen (wet-1) -> Ink Eater -> Koi (zuerst landet, was ueber ihm
  faellt, dann schwimmt er) -> Foerderband -> Magnet -> Presse -> Bambus
  (wacher waechst) -> Schwerkraft-Fixpunkt -> Schere (Lichtfalle) ->
  Lampe (Sofort-Trocknung) -> Sticky-Note-Buchfuehrung -> Bambus wacht auf ->
  Sieg-Check.
  Pinselstriche werden nach jedem Schritt nachgezogen (_strokes_update):
  Ein Strich ohne trockenes Pinsel-Echo verschwindet, ein trockenes Echo auf
  einem Pinselpunkt ohne Strich zieht ihn. Faltboden wird wie Tueren bei
  jeder Abfrage aus dem Plattenstand bestimmt (fold_solid). Froschspruenge
  und Schiffsfahrten laufen innerhalb der ausloesenden Aktion.

Aufruf: python solver.py <level.txt> [--json] [--trace] [--metrics]
"""

from __future__ import annotations

import json
import sys
from collections import deque
from dataclasses import dataclass, field

MAX_COLS = 10
MAX_ROWS = 14
BRUSH = "ewn"          # Pinselpunkte: Strich nach rechts, links, oben
STICKY = "cewn"        # Tinte bleibt kleben: Kaffeefleck und Pinselpunkte
STROKE_MAX = 6         # hoechste Strichlaenge in Zellen
FROG_JUMPS = 8         # Abbruch einer Froschkette
STROKE_STOP = "ewnx^zLHEX*"  # Zellzeichen, vor denen ein Strich endet
# Lauf T5, 1.1: das alte Echo 'A'. Im Zustand ist es eine Statue (statues) mit
# der Marke (Zelle, "A") in `used`; als Objektart heisst es "A".
OLD = "A"
INK_KINDS = ("s", "w", OLD)   # Tinte: trocken, nass, alt
DRY_KINDS = ("s", OLD)        # trockene Tinte


@dataclass
class Level:
    id: str = ""
    name: str = ""
    par: int = 0
    ink: int = 0
    radius: int = 3
    wet_on: bool = False
    wet_actions: int = 2
    wet_forever: bool = False  # wet: forever — trocknet nur im Lampenlicht
    wind: int = 0
    trap: tuple | None = None
    trap_step: bool = False  # Header "trap: m4,1": der Zug ist ein Schritt
    mechanics: list = field(default_factory=list)
    cols: int = 0
    rows: int = 0
    lines: list = field(default_factory=list)
    spawn: tuple = (-1, -1)
    exit_cell: tuple = (-1, -1)
    secret_cell: tuple = (-1, -1)   # geheimer Ausgang 'X' (optional)
    drop_cell: tuple = (-1, -1)     # Tintentropfen '*' (optional)
    has_o: bool = False
    rifts: list = field(default_factory=list)
    lamps: list = field(default_factory=list)
    magnets: list = field(default_factory=list)
    scale_l: tuple | None = None
    scale_r: tuple | None = None
    start_blocks: frozenset = frozenset()
    start_boulders: frozenset = frozenset()
    start_eaters: tuple = ()
    # Welt 3 / Welt 5 (Lauf A, A2)
    fold_inverse: bool = False      # Header "fold: inverse"
    bamboo_max: int = 3             # Header "bamboo: n"
    start_ships: frozenset = frozenset()
    start_koi: tuple = ()
    sprouts: tuple = ()             # Bambus-Sprosse 'Y', sortiert (y, x)
    scissors: tuple = ()            # Scheren (Lichtfallen) 'L', zeilenweise
    has_frog: bool = False
    has_brush: bool = False
    has_fold: bool = False
    # Irgendeine Zelle der Welten 3/4 im Raum? Sonst ueberspringt is_solid
    # die neuen Abfragen (reine Beschleunigung, keine Regel).
    has_new: bool = False
    # Welt 4 "Regen" (Lauf T1)
    rain: int = 0                   # Header "rain: n" (0 = kein Regen)
    dark_k: int = 0                 # Header "dark: k" (0 = keine Dunkelheit)
    cloud: tuple = (-1, -1)         # Wolke 'K': Startzelle ihrer Mitte
    soft: tuple = ()                # Weichpapier 'u', zeilenweise
    start_dark: frozenset = frozenset()   # dunkle Zellen 'd'
    end_dark: bool = False          # Header "end: dark" (Lauf T2, 2.5)
    has_w4: bool = False            # Regen oder Dunkelheit: Zusatz im Zustand
    # Welt 2 "Wueste" als Wut (Lauf T3, B1)
    embers: tuple = ()              # Glut 'g' beim Start, zeilenweise
    has_ember: bool = False
    has_crack: bool = False         # rissige Wand '%'
    # Welt 3, Lauf T4 B: der Frosch als Figur
    frog_uses: int = 0              # Header "frog_uses: n": Wuerfe je Frosch (0 = unbegrenzt)
    frog_mood: int = -1             # Header "frog_mood: 0|1|2", reine Darstellung (-1 = fehlt)
    fold_of: str = ""               # Header "fold_of: w01_LL_RR", reine Pruefangabe
    skin: int = 0                   # Header "skin: n", reine Darstellung
    look: int = 0                   # Header "look: n", reine Darstellung
    empty_spots: tuple = ()         # leere Stelle '_' (Deko, die Zelle ist Luft)
    # Lauf T5: altes Echo 'A' und der letzte Raum (`free: true`)
    start_old: frozenset = frozenset()
    free: bool = False              # Header "free: true": das offene Blatt
    _plates: dict = field(default_factory=dict)
    _alive: dict = field(default_factory=dict)   # siehe _alive_map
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
        cells = self._plates.get(group)
        if cells is None:
            ch = "P" if group == 0 else "Q"
            cells = [(c, r) for r in range(self.rows) for c in range(self.cols)
                     if self.lines[r][c] == ch]
            self._plates[group] = cells
        return cells

    def rift_partner(self, cell):
        if len(self.rifts) != 2:
            return None
        return self.rifts[1] if cell == self.rifts[0] else self.rifts[0]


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
            elif key == "wet":
                d.wet_on = value in ("on", "forever")
                d.wet_forever = value == "forever"
            elif key == "wet_actions":
                d.wet_actions = int(value)
            elif key == "wind":
                d.wind = int(value)
            elif key == "fold":
                d.fold_inverse = value == "inverse"
            elif key == "bamboo":
                d.bamboo_max = int(value)
            elif key == "rain":
                d.rain = int(value) if value else 3
            elif key == "dark":
                d.dark_k = int(value) if value else 3
            elif key == "end":
                d.end_dark = value == "dark"
            elif key == "frog_uses":
                d.frog_uses = int(value)
            elif key == "frog_mood":
                d.frog_mood = int(value)
            elif key == "fold_of":
                d.fold_of = value
            elif key == "skin":
                d.skin = int(value)
            elif key == "look":
                d.look = int(value)
            elif key == "free":
                d.free = value in ("true", "")
            elif key == "trap":
                # "x,y": Wurf auf die Zelle (sonst Schritt dorthin);
                # "mx,y": ausdruecklich der Schritt dorthin (Runde 6).
                d.trap_step = value.strip().startswith("m")
                x, _, y = value.strip().lstrip("m").partition(",")
                d.trap = (int(x.strip()), int(y.strip()))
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
    blocks, boulders, eaters = set(), set(), []
    ships, koi, sprouts, scissors = set(), [], [], []
    soft, dark = [], set()
    embers = []
    empty = []
    old = set()
    for r, line in enumerate(grid_lines):
        if len(line) != d.cols:
            d.error = f"Zeile {r} hat Laenge {len(line)}, erwartet {d.cols}"
            return d
        chars = list(line)
        for c, ch in enumerate(chars):
            cell = (c, r)
            if ch == "S":
                if d.spawn[0] >= 0:
                    d.error = "mehr als ein Spawn"
                    return d
                d.spawn = cell
                chars[c] = "."
            elif ch == "E":
                if d.exit_cell[0] >= 0:
                    d.error = "mehr als ein Exit"
                    return d
                d.exit_cell = cell
            elif ch == "X":
                if d.secret_cell[0] >= 0:
                    d.error = "mehr als ein geheimer Ausgang"
                    return d
                d.secret_cell = cell
            elif ch == "*":
                if d.drop_cell[0] >= 0:
                    d.error = "mehr als ein Tintentropfen"
                    return d
                d.drop_cell = cell
            elif ch == "o":
                d.has_o = True
            elif ch == "R":
                d.rifts.append(cell)
            elif ch == "l":
                d.lamps.append(cell)
            elif ch == "m":
                d.magnets.append(cell)
            elif ch == "<":
                d.scale_l = cell
            elif ch == ">":
                d.scale_r = cell
            elif ch == "B":
                blocks.add(cell)
                chars[c] = "."
            elif ch == "O":
                boulders.add(cell)
                chars[c] = "."
            elif ch == "k":
                eaters.append((cell, 1))
                chars[c] = "."
            elif ch == "b":
                ships.add(cell)     # Papierschiff: die Zelle ist Wasser
                chars[c] = "~"
            elif ch == "C":
                koi.append((cell, 1))  # Koi: die Zelle ist Wasser
                chars[c] = "~"
            elif ch == "Y":
                sprouts.append(cell)
            elif ch in "()":
                d.has_frog = True
            elif ch in BRUSH:
                d.has_brush = True
            elif ch in "UW":
                d.has_fold = True
            elif ch == "L":
                scissors.append(cell)
            elif ch == "K":
                if d.cloud[0] >= 0:
                    d.error = "mehr als eine Wolke"
                    return d
                d.cloud = cell      # Wolke: Lage im Zustand, die Zelle ist Luft
                chars[c] = "."
            elif ch == "u":
                soft.append(cell)
            elif ch == "d":
                dark.add(cell)      # Dunkelheit: Lage im Zustand
                chars[c] = "."
            elif ch == "g":
                embers.append(cell)  # Glut: brennt von Anfang an
            elif ch == "%":
                d.has_crack = True
            elif ch == "_":
                empty.append(cell)  # leere Stelle (Lauf T4 B): Deko, die Zelle ist Luft
                chars[c] = "."
            elif ch == OLD:
                old.add(cell)       # altes Echo (Lauf T5): eine Statue, die Zelle ist Luft
                chars[c] = "."
            elif ch not in ".#xPQDF~iVHRNa^clzpfGjmht[]<>IvJ":  # '*', 'X' oben
                d.error = f"unbekanntes Zeichen '{ch}' bei {c},{r}"
                return d
        d.lines.append("".join(chars))
    d.start_blocks = frozenset(blocks)
    d.start_boulders = frozenset(boulders)
    d.start_eaters = tuple(sorted(eaters))
    d.start_ships = frozenset(ships)
    d.start_koi = tuple(sorted(koi, key=lambda k: (k[0][1], k[0][0])))
    d.sprouts = tuple(sorted(sprouts, key=lambda p: (p[1], p[0])))
    d.scissors = tuple(scissors)
    d.soft = tuple(soft)
    d.start_dark = frozenset(dark)
    d.embers = tuple(embers)
    d.empty_spots = tuple(empty)
    d.start_old = frozenset(old)
    d.has_ember = bool(embers)
    d.has_w4 = bool(d.rain or d.dark_k)
    d.has_new = bool(ships or koi or sprouts or d.has_frog or d.has_brush
                     or d.has_fold)
    if len(d.rifts) not in (0, 2):
        d.error = "Rift braucht genau 2 Zellen"
    elif d.rain < 0 or d.dark_k < 0:
        d.error = "rain und dark duerfen nicht negativ sein"
    elif d.rain and d.wet_on:
        d.error = "rain und wet schliessen sich aus"
    elif d.cloud[0] >= 0 and not d.rain:
        d.error = "Wolke (K) braucht rain im Raumkopf"
    elif d.cloud[0] >= 0 and not (1 <= d.cloud[0] <= d.cols - 2):
        d.error = "Wolke (K) braucht links und rechts eine Zelle im Raum"
    elif dark and not d.dark_k:
        d.error = "Dunkelheit (d) braucht dark im Raumkopf"
    elif (d.scale_l is None) != (d.scale_r is None):
        d.error = "Waage braucht beide Schalen (< und >)"
    elif d.spawn[0] < 0:
        d.error = "kein Spawn (S)"
    elif d.frog_mood != -1 and not 0 <= d.frog_mood <= 2:
        d.error = "frog_mood gilt nur 0, 1 oder 2"
    elif d.frog_uses < 0 or (d.frog_uses and not d.has_frog):
        d.error = "frog_uses braucht einen Frosch und einen Wert ab 1"
    elif d.end_dark:
        # Lauf T2, 2.5: der Abschlussraum. Kein Ausgang, kein Regen, nichts
        # Toedliches ausser dem Dunkel, das hier nicht toetet.
        if d.exit_cell[0] >= 0 or d.secret_cell[0] >= 0:
            d.error = "end: dark vertraegt keinen Ausgang"
        elif d.rain:
            d.error = "end: dark vertraegt keinen Regen"
        elif not dark or not d.dark_k:
            d.error = "end: dark braucht Dunkelheit (d) und dark im Raumkopf"
        elif eaters or ships or koi or any(ch in "~x^zfLV" for ln in d.lines for ch in ln):
            d.error = "end: dark vertraegt keine toedliche Zelle"
    elif d.exit_cell[0] < 0:
        d.error = "kein Exit (E)"
    return d


# ---------------------------------------------------------------- Zustand

def initial_state(d: Level):
    return (d.spawn, d.start_old, frozenset(), frozenset(), d.start_blocks,
            d.start_boulders, frozenset((c, OLD) for c in d.start_old),
            d.start_eaters, 0, 0, False, False,
            False, d.start_ships, d.start_koi, frozenset(), frozenset(),
            frozenset(), _rn_start(d))


def _rn_start(d: Level):
    """Zusatz im Zustand fuer Welt 4 (Lauf T1): (Inkys Regenzaehler, Spalte der
    Wolkenmitte, dunkle Zellen, Aktionen seit dem letzten Schritt der
    Dunkelheit). None in Raeumen ohne `rain` und ohne `dark`: Ihr Zustand und
    ihr Schluessel bleiben, wie sie waren. -1 / -99 / -1 heisst: gibt es hier
    nicht."""
    if not d.has_w4:
        return None
    return (d.rain if d.rain else -1,
            d.cloud[0] if d.cloud[0] >= 0 else -99,
            d.start_dark, 0 if d.dark_k else -1)


def key_of(state):
    (player, statues, wet, filled, blocks, boulders, used, eaters, tick,
     spent, dead, won, drop, ships, koi, bamboo, strokes, awake, rn) = state
    if not (ships or koi or bamboo or strokes or awake):
        # Raum ohne Schiff, Koi, Bambus, Strich: der alte, kuerzere Schluessel
        if rn is None:
            return (player, statues, wet, filled, blocks, boulders, used,
                    eaters, tick % 2, spent, drop)
        return (player, statues, wet, filled, blocks, boulders, used, eaters,
                tick % 2, spent, drop, rn)
    if rn is None:
        return (player, statues, wet, filled, blocks, boulders, used, eaters,
                tick % 2, spent, drop, ships, koi, bamboo, strokes, awake)
    return (player, statues, wet, filled, blocks, boulders, used, eaters,
            tick % 2, spent, drop, ships, koi, bamboo, strokes, awake, rn)


def is_exit_char(ch):
    """Ausgang 'E' oder geheimer Ausgang 'X' — beide beenden den Raum."""
    return ch == "E" or ch == "X"


def at_exit(d, cell):
    return cell == d.exit_cell or cell == d.secret_cell


def door_group(ch):
    return {"D": 0, "F": 1}.get(ch, -1)


def plate_group(ch):
    return {"P": 0, "Q": 1}.get(ch, -1)


def ink_bonus(d, used):
    return sum(1 for (cell, tag) in used if tag == "i")


def budget_of(d, used):
    return d.ink + ink_bonus(d, used)


_NONE = frozenset()


class W:
    """Arbeitszustand (mutabel) waehrend einer Aktion."""

    __slots__ = ("player", "statues", "wet", "filled", "blocks", "boulders",
                 "used", "eaters", "tick", "spent", "dead", "won", "drop",
                 "ships", "koi", "bamboo", "strokes", "awake", "tops",
                 "rn", "rain_inky", "cloud_x", "dark", "dark_t", "act",
                 "smashed", "smashers", "fell", "pans")

    def __init__(self, state):
        (self.player, statues, wet, filled, blocks, boulders, used, eaters,
         self.tick, self.spent, self.dead, self.won, self.drop,
         ships, koi, bamboo, strokes, awake, rn) = state
        self.rn = rn is not None
        self.act = ""       # Art der laufenden Aktion ("m", "t"), nicht im Zustand
        self.smashed = False  # rissige Wand: je Stoss und je Sturz eine (nicht im Zustand)
        # Zellen der Brocken, die in dieser Aktion schon eine rissige Wand
        # zerschlagen haben (Lauf T7; nicht im Zustand, siehe _fall_object)
        self.smashers = set()
        self.fell = 0         # so viele Zellen fiel das letzte Objekt (nicht im Zustand)
        self.pans = None      # Waagschalen, waehrend etwas faellt (nicht im Zustand)
        if rn is None:
            self.rain_inky, self.cloud_x, self.dark, self.dark_t = -1, -99, _NONE, -1
        else:
            self.rain_inky, self.cloud_x, dark, self.dark_t = rn
            self.dark = set(dark)
        self.awake = set(awake) if awake else set()
        self.tops = None    # nur waehrend einer Aktion (_bamboo_tops)
        self.ships = set(ships) if ships else set()
        self.koi = list(koi) if koi else []
        self.bamboo = dict(bamboo) if bamboo else {}
        self.strokes = dict(strokes) if strokes else {}
        self.statues = set(statues)
        self.wet = dict(wet)
        self.filled = set(filled)
        self.blocks = set(blocks)
        self.boulders = set(boulders)
        self.used = set(used)
        self.eaters = list(eaters)

    def freeze(self):
        return (self.player, frozenset(self.statues),
                frozenset(self.wet.items()), frozenset(self.filled),
                frozenset(self.blocks), frozenset(self.boulders),
                frozenset(self.used), tuple(sorted(self.eaters)),
                self.tick, self.spent, self.dead, self.won, self.drop,
                frozenset(self.ships) if self.ships else _NONE,
                tuple(sorted(self.koi, key=lambda k: (k[0][1], k[0][0])))
                if self.koi else (),
                frozenset(self.bamboo.items()) if self.bamboo else _NONE,
                frozenset(self.strokes.items()) if self.strokes else _NONE,
                frozenset(self.awake) if self.awake else _NONE,
                (self.rain_inky, self.cloud_x, frozenset(self.dark),
                 self.dark_t) if self.rn else None)

    def collect_drop(self, d):
        """Tintentropfen '*': eingesammelt beim Betreten oder Hindurchfallen."""
        if not self.drop and self.player == d.drop_cell:
            self.drop = True


# ---------------------------------------------------------------- Abfragen

def scale_load(d: Level, w: W, home):
    """Lauf R1, B5: die Last einer Waagschale als [(Zelle, Art)] von unten nach
    oben, Art "p" ist Inky. `home` ist ihre Ruhelage. Die Schale haengt dort,
    eine Zelle tiefer oder eine hoeher; was auf ihr steht, steht also auf Hoehe
    home (gesenkt), home-1 (Ruhe) oder home-2 (gehoben). Die Last beginnt beim
    untersten Ding in diesen drei Zellen und reicht bis zur ersten Luecke.
    Was sich selbst haelt, steht nicht auf der Schale, wiegt nicht und beendet
    die Last: Inky an einer Leiter, Tinte am Kaffeefleck, Pinselpunkt oder
    Haken."""
    x, y = home
    for r in (y, y - 1, y - 2):
        out = []
        cur = (x, r)
        while True:
            if cur == w.player:
                if is_ladder(d, w, cur):
                    return out
                kind = "p"
            else:
                kind = _obj_at(w, cur)
                if kind is None:
                    break
                if kind in INK_KINDS and (d.at(cur) in STICKY or d.at(cur) == "J"):
                    return out
            out.append((cur, kind))
            cur = (x, cur[1] - 1)
        if out:
            return out
    return []


def scale_pans(d: Level, w: W):
    """Aktuelle Waagschalen-Zellen (abgeleitet): Die schwerere Seite haengt
    eine Zelle tiefer als in Ruhe, die leichtere eine hoeher; bei Gleichstand
    haengen beide in Ruhe. Gewicht = Zahl der Dinge in der Last (scale_load),
    jedes wiegt gleich viel. Waehrend etwas faellt, stehen die Schalen still
    (w.pans). Ist ueber der Last einer steigenden Schale nicht genug Platz,
    klemmt die Waage: Beide Schalen fahren nur so weit, wie die Last hinauf
    kann. Liegt oder steht etwas in der Zelle unter einer Schale in Ruhe,
    sinkt sie nicht; haelt sich in der Zelle ueber ihr etwas selbst fest, steigt
    sie nicht. Niemand wird zerdrueckt."""
    if d.scale_l is None:
        return None, None
    if w.pans is not None:
        return w.pans
    (lx, ly), (rx, ry) = d.scale_l, d.scale_r
    left, right = scale_load(d, w, d.scale_l), scale_load(d, w, d.scale_r)
    tilt = (len(left) > len(right)) - (len(left) < len(right))
    if tilt:
        blocked = [(lx, ly + 1) if tilt > 0 else (rx, ry + 1)]
        if not (right if tilt > 0 else left):
            blocked.append((rx, ry - 1) if tilt > 0 else (lx, ly - 1))
        if any(c == w.player or _obj_at(w, c) is not None for c in blocked):
            tilt = 0
    if left and ly + tilt <= left[0][0][1]:
        tilt = max(tilt, _scale_stop(d, w, left, ly + tilt) - ly)
    if right and ry - tilt <= right[0][0][1]:
        tilt = min(tilt, ry - _scale_stop(d, w, right, ry - tilt))
    return (lx, ly + tilt), (rx, ry - tilt)


def _scale_stop(d: Level, w: W, load, goal):
    """Reihe, bis zu der eine Schale unter ihrer Last steigt: `goal` oder tiefer,
    wenn ueber der Last nicht genug frei ist."""
    x, low = load[0][0]
    top = load[-1][0][1]
    row = low + 1
    w.pans = (None, None)   # die Frage nach freien Zellen fragt nicht nach der Waage
    while row > goal and _cargo_free(d, w, (x, top - 1)):
        row -= 1
        top -= 1
    w.pans = None
    return row


def _on_scale(d: Level, w: W, cell):
    """Gehoert, was in dieser Zelle ist, zur Last einer Waagschale?"""
    for home in (d.scale_l, d.scale_r):
        if home[0] == cell[0] and any(c == cell for c, _k in scale_load(d, w, home)):
            return True
    return False


def _scale_ride(d: Level, w: W):
    """Lauf R1, B5: Die Last faehrt mit ihrer Schale, als Ganzes und Zelle fuer
    Zelle: hinauf, wenn sie nicht mehr ueber der Schale liegt,
    hinab, wenn zwischen ihr und der Schale Luft ist. Die neuen Zellen gelten
    als betreten wie beim Tragen auf dem Koi (_carry). True, wenn etwas gefahren
    ist."""
    if d.scale_l is None:
        return False
    rode = False
    for i, home in enumerate((d.scale_l, d.scale_r)):
        load = scale_load(d, w, home)
        if not load:
            continue
        pan = scale_pans(d, w)[i]
        low = load[0][0]
        if low[1] >= pan[1]:
            dy = -1     # frei ist es dort: sonst klemmte die Waage (_scale_stop)
        elif low[1] + 1 < pan[1] and _cargo_free(d, w, (low[0], low[1] + 1)):
            dy = 1
        else:
            continue
        _carry(d, w, load, 0, dy)
        rode = True
        if w.dead:
            break
    return rode


def gear_open(d: Level, w: W, cell):
    """Zahnrad: offen bei geradem Takt ODER wenn ein Objekt es verklemmt."""
    if cell in w.statues or cell in w.wet or cell in w.blocks or cell in w.boulders:
        return True
    return w.tick % 2 == 0


def frog_dir(ch):
    """Faltfrosch: '(' schleudert nach links (-1), ')' nach rechts (+1)."""
    if ch == "(":
        return -1
    if ch == ")":
        return 1
    return 0


def frog_gone(d: Level, w: W, cell):
    """Lauf T4 B: Ist der Frosch in dieser Zelle abgetaucht (Header
    `frog_uses`)? Dann ist die Zelle Wasser `~`."""
    return bool(d.frog_uses) and (cell, "fg") in w.used


def cell_at(d: Level, w: W, cell):
    """Das Zeichen der Zelle JETZT: wie d.at, nur ist ein abgetauchter Frosch
    Wasser `~` (Lauf T4 B). Ohne `frog_uses` immer d.at."""
    ch = d.at(cell)
    if d.frog_uses and (ch == "(" or ch == ")") and (cell, "fg") in w.used:
        return "~"
    return ch


def frog_thrown(d: Level, w: W, frog):
    """Wie oft der Frosch in `frog` schon geworfen hat (nur mit `frog_uses`
    gezaehlt; im Zustand als Marke (frog, "f<k>") in `used`, nach dem letzten
    Wurf (frog, "fg"))."""
    if not d.frog_uses:
        return 0
    if (frog, "fg") in w.used:
        return d.frog_uses
    for k in range(d.frog_uses - 1, 0, -1):
        if (frog, f"f{k}") in w.used:
            return k
    return 0


def frog_left(d: Level, w: W, frog):
    """Verbleibende Wuerfe des Froschs: -1 ohne `frog_uses` (unbegrenzt, keine
    Zahl), 0 nach dem Abtauchen."""
    if not d.frog_uses:
        return -1
    return d.frog_uses - frog_thrown(d, w, frog)


def _frog_count(d: Level, w: W, frog):
    """Lauf T4 B: Ein Wurf hat stattgefunden (der Flieger hat die Zelle ueber
    dem Frosch verlassen; ein Huepfer zaehlt nicht). Mit `frog_uses` zaehlt der
    Frosch ihn; war es sein letzter, taucht er sofort ab: Seine Zelle ist ab
    jetzt Wasser. Rueckgabe: True, wenn er abgetaucht ist."""
    if not d.frog_uses:
        return False
    k = frog_thrown(d, w, frog)
    if k:
        w.used.discard((frog, f"f{k}"))
    k += 1
    if k >= d.frog_uses:
        w.used.add((frog, "fg"))
        return True
    w.used.add((frog, f"f{k}"))
    return False


def fold_group(ch):
    return {"U": 0, "W": 1}.get(ch, -1)


def fold_solid(d: Level, w: W, cell):
    """Faltboden 'U'/'W': fest, solange eine Platte seiner Gruppe gedrueckt
    ist (Header 'fold: inverse': solange KEINE gedrueckt ist). Er faltet sich
    nie in etwas hinein: Steht Inky oder ein Objekt in der Zelle, bleibt sie
    offen, bis sie frei ist (dasselbe Prinzip wie door_open). Die Darstellung
    zeichnet den Faltboden nach DIESER Funktion."""
    fg = fold_group(d.at(cell))
    if fg < 0:
        return False
    if plate_pressed(d, w, fg) == d.fold_inverse:
        return False
    return cell != w.player and _obj_at(w, cell) is None


def koi_at(w: W, cell):
    for (pos, _dir) in w.koi:
        if pos == cell:
            return True
    return False


def bamboo_at(d: Level, w: W, cell):
    """Gewachsene Bambuszelle (der Spross 'Y' selbst ist statisch fest)."""
    for (sprout, height) in w.bamboo.items():
        if sprout[0] == cell[0] and sprout[1] - height <= cell[1] < sprout[1]:
            return True
    return False


def stroke_dir(d: Level, owner):
    """Richtung des Strichs eines Pinsel-Echos auf `owner`. 'e' rechts, 'w'
    links, 'n' oben."""
    ch = d.at(owner)
    if ch == "e":
        return (1, 0)
    if ch == "w":
        return (-1, 0)
    if ch == "n":
        return (0, -1)
    return None


def stroke_at(d: Level, w: W, cell):
    """0 = kein Strich, 1 = waagerechter Strich (fest wie Wand),
    2 = senkrechter Strich (Leiterzelle wie 'H', nicht fest)."""
    for (owner, cells) in w.strokes.items():
        if cell in cells:
            return 2 if d.at(owner) == "n" else 1
    return 0


def ember_at(d: Level, w: W, cell):
    """Brennt die Zelle gerade? Glut ist eine Startzelle 'g' oder ein
    Wandstueck, in das sie sich gefressen hat ("gi"), solange sie weder
    ausgebrannt ("gb", Luft) noch geloescht ("gc", verkohlt und fest) ist."""
    used = w.used
    if (cell, "gb") in used or (cell, "gc") in used:
        return False
    return (cell, "gi") in used or d.at(cell) == "g"


def _ember_ground(d: Level, w: W, cell):
    """Fester Grund im Sinn der Glut: Wand, Glut, Verkohltes, rissige Wand,
    gefuelltes Wasser, gefuellter Sand. Dinge (Echo, Block, Brocken), Tueren
    und Inky zaehlen nicht."""
    ch = cell_at(d, w, cell)
    if ch == "#" or ch == "g":
        return (cell, "gb") not in w.used
    if ch == "h":
        return True
    if ch == "%":
        return (cell, "cr") not in w.used
    if ch in "~a":
        return cell in w.filled
    return False


def _burnable(d: Level, w: W, cell):
    """Kann sich die Glut in diese Zelle fressen? Nur in eine Bodenzelle aus
    Wand: fest, und die Zelle darueber ist kein fester Grund. Sand, Wasser,
    Verkohltes, Ausgebranntes und rissige Wand brennen nicht."""
    if not d.in_bounds(cell) or d.lines[cell[1]][cell[0]] != "#":
        return False
    used = w.used
    if (cell, "gb") in used or (cell, "gc") in used or (cell, "gi") in used:
        return False
    above = (cell[0], cell[1] - 1)
    return d.in_bounds(above) and not _ember_ground(d, w, above)


def burning_cells(d: Level, w: W):
    """Alle Zellen, die gerade brennen, zeilenweise."""
    out = [c for c in d.embers if ember_at(d, w, c)]
    out += [c for (c, tag) in w.used if tag == "gi" and ember_at(d, w, c)]
    out.sort(key=lambda p: (p[1], p[0]))
    return out


def is_solid(d: Level, w: W, cell):
    ch = d.at(cell)
    if d.frog_uses and (ch == "(" or ch == ")") and (cell, "fg") in w.used:
        ch = "~"  # Lauf T4 B: der Frosch ist abgetaucht, die Zelle ist Wasser
    if ch == "#":
        # Lauf T3: Boden, den die Glut gefressen hat, ist fuer immer Luft.
        return not (d.has_ember and (cell, "gb") in w.used)
    if ch == "h":
        return True
    if ch == "g":
        return (cell, "gb") not in w.used   # Glut und Verkohltes sind fest
    if ch == "%" and (cell, "cr") not in w.used:
        return True  # rissige Wand, bis sie bricht; danach Luft (ein Brocken darin ist fest)
    if w.dark and cell in w.dark:
        return True  # Dunkelheit: nicht betretbar
    if ch == "u" and (cell, "ug") not in w.used:
        return True  # Weichpapier: fest, bis es reisst. Gerissen ist die
        # Zelle Luft, und was darin liegt, ist fest wie ueberall (Lauf T2).
    if cell in w.statues or cell in w.blocks or cell in w.boulders:
        return True
    if cell in w.wet:
        return True  # nass = fest, mit Player-Ausnahmen in apply_move
    if d.has_new:
        if ch in "()Y":
            return True  # Faltfrosch, Bambus-Spross
        if cell in w.ships or (w.koi and koi_at(w, cell)):
            return True  # Schiff und Koi sind fester Boden
        if w.bamboo and bamboo_at(d, w, cell):
            return True
        if w.strokes and stroke_at(d, w, cell) == 1:
            return True
        if ch in "UW":
            return fold_solid(d, w, cell)
    if ch == "~" and cell in w.filled:
        return True
    if ch == "a" and cell in w.filled:
        return True
    if ch == "N":
        return (cell, "gone") not in w.used
    if ch == "p":
        return (cell, "p") not in w.used  # gebrochen = weg
    if ch == "j":
        return (cell, "j") not in w.used  # gefuellt = offen
    if ch == "z":  # die Schere 'L' ist nie fest (Lauf B, 0.1)
        return w.tick % 2 == 1  # Stempel unten bei ungeradem Takt
    if ch == "G":
        return not gear_open(d, w, cell)
    if ch == "V":
        return False  # Runde 6: betretbar; ohne Tinte loest sich Inky auf
    if door_group(ch) >= 0:
        return not door_open(d, w, cell)
    if d.scale_l is not None:
        pl, pr = scale_pans(d, w)
        if cell == pl or cell == pr:
            return True
    return False


def door_open(d: Level, w: W, cell):
    """Tuer 'D'/'F' (Runde 6, Phase 5a): offen, solange eine Platte ihrer
    Gruppe gedrueckt ist ODER etwas in der Tuerzelle steckt (Inky, Echo nass
    oder trocken, Block, Brocken). Eine Tuer schliesst nie auf etwas: Sie
    bleibt verklemmt offen, bis die Zelle frei ist, und faellt dann zu.
    Dasselbe Prinzip wie beim Zahnrad (gear_open). Folgen: Inky geht aus
    einer verklemmten Tuer nach beiden Seiten hinaus; schiebt er ein nasses
    Echo, einen Block oder Brocken aus der Tuerzelle, steht er selbst darin
    und haelt sie offen; ein trockenes Echo versperrt die offene Tuer, bis
    man es zurueckholt. Die Darstellung zeichnet die Tuer nach DIESER
    Funktion, nicht nach is_solid (das Objekt in der Zelle ist selbst fest)."""
    dg = door_group(d.at(cell))
    if dg < 0:
        return False
    if plate_pressed(d, w, dg):
        return True
    return cell == w.player or _obj_at(w, cell) is not None


def plate_pressed(d: Level, w: W, group):
    for cell in d.plate_cells(group):
        if w.player == cell or cell in w.statues or cell in w.blocks \
                or cell in w.boulders:
            return True
    return False


def is_lethal_for_player(d: Level, w: W, cell):
    """Beim ENDEN eines Falls in dieser Zelle stirbt der Player."""
    ch = cell_at(d, w, cell)
    if ch == "x" or ch == "f":
        return True
    if ch == "~" and cell not in w.filled:
        return True
    return False


def walk_kills(d: Level, w: W, cell):
    """Runde 6, R1: Toedliches ist betretbar. Wer in eine toedliche Zelle
    (ungefuellte Pfuetze, Radiergummi, Sperrzone) oder in den Fresser LAEUFT,
    stirbt dort. Dornen toeten immer, auch seitlich (Regie zu Phase 1: was
    toedlich aussieht, toetet)."""
    if d.at(cell) == "^" or is_lethal_for_player(d, w, cell):
        return True
    for (pos, _dir) in w.eaters:
        if pos == cell:
            return True
    return False


def blocks_player_walk(d: Level, w: W, cell):
    """Seit Runde 6 blockt nichts Toedliches mehr den Schritt."""
    return False


def manhattan(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


def line_of_sight(d: Level, w: W, a, b):
    dx = abs(b[0] - a[0])
    dy = -abs(b[1] - a[1])
    sx = 1 if b[0] > a[0] else -1
    sy = 1 if b[1] > a[1] else -1
    err = dx + dy
    cur = list(a)
    while True:
        cur_t = (cur[0], cur[1])
        if cur_t != a and cur_t != b and is_solid(d, w, cur_t):
            return False
        if cur_t == b:
            break
        e2 = 2 * err
        step_x = e2 >= dy
        step_y = e2 <= dx
        # Lauf D, 1.1: Ein Diagonalschritt geht nicht zwischen zwei festen
        # Eckzellen hindurch (ist nur eine fest, bleibt er frei).
        if step_x and step_y and is_solid(d, w, (cur[0] + sx, cur[1])) \
                and is_solid(d, w, (cur[0], cur[1] + sy)):
            return False
        if step_x:
            err += dy
            cur[0] += sx
        if step_y:
            err += dx
            cur[1] += sy
    return True


def on_ladder(d: Level, cell):
    return d.at(cell) == "H"


def is_ladder(d: Level, w: W, cell):
    """Leiterzelle: 'H' oder eine Zelle eines senkrechten Pinselstrichs."""
    if d.at(cell) == "H":
        return True
    return bool(w.strokes) and stroke_at(d, w, cell) == 2


def open_water(d: Level, w: W, cell):
    """Offenes Wasser fuer Schiff und Koi: ungefuellte Pfuetze ohne Schiff,
    Koi, Strich oder Bambus."""
    return d.in_bounds(cell) and cell_at(d, w, cell) == "~" and not is_solid(d, w, cell)


def frog_path(d: Level, w: W, pos, fd):
    """Bahn eines Froschwurfs ab `pos` (Zelle ueber dem Frosch) in Richtung
    fd: die zwei Zellen eine Reihe hoeher, dann die Zielzelle drei weiter.
    Lauf D, 1.2: Der Frosch wirft immer. Rueckgabe: die freien Bahnzellen bis
    vor die erste belegte (ausserhalb des Raums, fest, Objekt oder Inky), also
    0 bis 3 Zellen; die letzte ist das Ende des Flugs. [] heisst: er huepft
    nur.
    Lauf F, 1.2: Die zwei schraegen Schritte (erster und letzter) gehen wie
    die Sichtlinie nicht zwischen zwei festen Eckzellen hindurch."""
    out = []
    corners = (((pos[0] + fd, pos[1]), (pos[0], pos[1] - 1)), None,
               ((pos[0] + 3 * fd, pos[1] - 1), (pos[0] + 2 * fd, pos[1])))
    for i, cell in enumerate(((pos[0] + fd, pos[1] - 1),
                              (pos[0] + 2 * fd, pos[1] - 1),
                              (pos[0] + 3 * fd, pos[1]))):
        if not d.in_bounds(cell) or is_solid(d, w, cell) or cell == w.player:
            break
        c = corners[i]
        if c is not None and is_solid(d, w, c[0]) and is_solid(d, w, c[1]):
            break
        out.append(cell)
    return out


def stroke_blocked(d: Level, w: W, cell):
    """Hindernis fuer einen Pinselstrich: Raumrand, feste Zelle (Wand,
    geschlossene Tuer, fester Faltboden, Bambus, Schiff, Koi), jedes Objekt,
    Inky, ein Tintenfresser, ein anderer Pinselpunkt, eine Leiter 'H', 'x' '^'
    'z' 'L' 'E' 'X' '*' und jede Zelle eines schon gezogenen Strichs."""
    if not d.in_bounds(cell) or is_solid(d, w, cell) or cell == w.player:
        return True
    if d.at(cell) in STROKE_STOP:
        return True
    if stroke_at(d, w, cell) != 0:
        return True
    for (pos, _dir) in w.eaters:
        if pos == cell:
            return True
    return False


def stroke_cells(d: Level, w: W, owner):
    """Die Zellen, die ein Pinsel-Echo auf `owner` JETZT ziehen wuerde: ab der
    Nachbarzelle in Strichrichtung, Zelle fuer Zelle, bis vor das erste
    Hindernis, hoechstens STROKE_MAX. Reine Funktion (auch fuer die
    Wurfvorschau)."""
    v = stroke_dir(d, owner)
    out = []
    if v is None:
        return out
    cur = (owner[0] + v[0], owner[1] + v[1])
    while len(out) < STROKE_MAX and not stroke_blocked(d, w, cur):
        out.append(cur)
        cur = (cur[0] + v[0], cur[1] + v[1])
    return out


STROKE_KIND = {"e": "waagerecht", "w": "waagerecht", "n": "leiter"}


def strokes_of(d: Level, w: W):
    """Lauf T5, 1.2 und 4.1: die Striche, die JETZT liegen, als Liste
    (Startzelle, Richtung, Laenge, Art), nach der Startzelle (Zeile, Spalte)
    sortiert. Startzelle ist die erste Strichzelle (die Nachbarzelle des
    Pinselpunkts in Strichrichtung), Richtung (dx, dy), Art "waagerecht" oder
    "leiter". Ein Strich der Laenge 0 (kein Platz) ist kein Strich und fehlt.
    Gespiegelt in PuzzleRules.strokes(data, state)."""
    out = []
    for owner, cells in w.strokes.items():
        if not cells:
            continue
        out.append((cells[0], stroke_dir(d, owner), len(cells),
                    STROKE_KIND[d.at(owner)]))
    out.sort(key=lambda t: (t[0][1], t[0][0]))
    return out


def stroke_image(d: Level, state):
    """Das Strichbild eines Zustands: die Menge seiner Striche (strokes_of)."""
    return frozenset(strokes_of(d, W(state)))


def stroke_images(d: Level, budget=None, max_states=200_000, goal=None,
                  deadly=False):
    """Lauf T5, 1.2: zaehlt die verschiedenen Strichbilder beim Sieg (fuer den
    letzten Raum, `free: true`). Durchsucht ALLE vom Start erreichbaren
    Zustaende (Breitensuche, Tinte hoechstens `budget`, Vorgabe: ink des Raums
    mit Faessern), nicht nur die kuerzesten Wege. Jeder Sieg ueber den Ausgang
    'E' (goal_main) ist eine Loesung; ihr Strichbild ist stroke_image.
    Rueckgabe dict:
      images    {Strichbild: kuerzeste Zugfolge dorthin}, ein Bild ohne Strich
                ist frozenset()
      states    Zahl der besuchten Zustaende
      complete  True, wenn der Zustandsraum ganz durchsucht ist. Sonst ist die
                Suche bei max_states abgebrochen: Die Bilder sind dann nur ein
                Teil, und "keine Loesung ohne Strich" ist NICHT bewiesen.
      message   klare Meldung fuer Menschen.
    Mit deadly=True zusaetzlich (alle Aktionen, auch die toedlichen):
      deadly          Zahl der toedlichen Zuege (Zustand, Aktion) im Raum
      deadly_example  Zugfolge bis zum ersten toedlichen Zug"""
    if goal is None:
        goal = goal_main
    if budget is None:
        budget = d.ink + sum(row.count("i") for row in d.lines)
    start = start_state(d)
    images = {}
    if start[10]:
        return {"images": images, "states": 1, "complete": True,
                "message": "Inky ist beim Start tot"}
    if start[11]:
        if goal(d, start):
            images[stroke_image(d, start)] = []
        return {"images": images, "states": 1, "complete": True,
                "message": "beim Start schon gewonnen"}
    prev = {key_of(start): None}
    q = deque([start])
    complete = True
    deaths, death_path = 0, None

    def path_to(k, last):
        out = [last]
        while prev[k] is not None:
            k, a = prev[k]
            out.append(a)
        return list(reversed(out))

    while q:
        if len(prev) > max_states:
            complete = False
            break
        state = q.popleft()
        k = key_of(state)
        if deadly:
            succ = [(a, n) for (a, n) in all_actions(d, state)
                    if n[10] or n[9] <= budget]
        else:
            succ = successors(d, state, budget)
        for action, nxt in succ:
            if nxt[10]:
                deaths += 1
                if death_path is None:
                    death_path = path_to(k, action)
                continue
            if nxt[11]:
                if goal(d, nxt):
                    img = stroke_image(d, nxt)
                    if img not in images:
                        images[img] = path_to(k, action)
                continue
            nk = key_of(nxt)
            if nk not in prev:
                prev[nk] = (k, action)
                q.append(nxt)
    n = len(images)
    if complete:
        msg = f"{n} Strichbilder beim Sieg, {len(prev)} Zustaende (vollstaendig)"
    else:
        msg = (f"ABBRUCH nach {max_states} Zustaenden: mindestens {n} Strichbilder, "
               "die Suche ist unvollstaendig (keine Aussage ueber Loesungen ohne Strich)")
    out = {"images": images, "states": len(prev), "complete": complete,
           "message": msg}
    if deadly:
        out["deadly"] = deaths
        out["deadly_example"] = death_path
    return out


def _strokes_update(d: Level, w: W):
    """Zieht die Striche nach. Ein Strich, dessen Pinsel-Echo nicht mehr
    trocken auf seinem Punkt steht (zurueckgesaugt, zerstoert, weggezogen),
    verschwindet sofort. Ein trockenes Echo auf einem Pinselpunkt, das noch
    keinen Strich hat, zieht ihn jetzt, einmal und endgueltig (auch wenn er
    leer bleibt). Rueckgabe: True, wenn ein Strich verschwunden ist."""
    if not d.has_brush:
        return False
    gone = False
    for owner in sorted(w.strokes, key=lambda p: (p[1], p[0])):
        if owner not in w.statues:
            del w.strokes[owner]
            gone = True
    for cell in sorted(w.statues, key=lambda p: (p[1], p[0])):
        if d.at(cell) in BRUSH and cell not in w.strokes                 and (cell, OLD) not in w.used:
            # Lauf T5: ein altes Echo auf einem Pinselpunkt zieht keinen Strich
            w.strokes[cell] = tuple(stroke_cells(d, w, cell))
    return gone


# ---------------------------------------------------------------- Objekte

def _remove_obj(w: W, cell):
    if cell in w.statues:
        w.statues.discard(cell)
        w.used.discard((cell, OLD))  # ein altes Echo nimmt seine Marke mit
    w.wet.pop(cell, None)
    w.blocks.discard(cell)
    w.boulders.discard(cell)
    w.smashers.discard(cell)


def _obj_at(w: W, cell):
    if cell in w.statues:
        return OLD if (cell, OLD) in w.used else "s"
    if cell in w.wet:
        return "w"
    if cell in w.blocks:
        return "b"
    if cell in w.boulders:
        return "o"
    return None


def is_old_echo(w: W, cell):
    """Lauf T5, 1.1: Steht in der Zelle ein altes Echo?"""
    return cell in w.statues and (cell, OLD) in w.used


def _place_obj(w: W, cell, kind, wet_timer=0):
    if kind == "s":
        w.statues.add(cell)
    elif kind == OLD:
        w.statues.add(cell)
        w.used.add((cell, OLD))
    elif kind == "w":
        w.wet[cell] = wet_timer
    elif kind == "b":
        w.blocks.add(cell)
    elif kind == "o":
        w.boulders.add(cell)


def own_plate_holds(d: Level, pos, below, kind):
    """Lauf B, 0.8: Was auf einer Platte landet (trockenes Echo, Block,
    Brocken; Inky ohnehin), haelt den Faltboden SEINER Gruppe direkt darunter.
    Nasses drueckt keine Platte und faellt hindurch; mit 'fold: inverse' oeffnet
    das Gewicht den Boden, hier wird also nichts gehalten. (Steht schon etwas in
    der Faltbodenzelle, ist sie ohnehin belegt: der Aufrufer prueft das.)"""
    if kind == "w" or d.fold_inverse:
        return False
    pg = plate_group(d.at(pos))
    return pg >= 0 and pg == fold_group(d.at(below))


def drop_object(d: Level, w: W, cell, kind, wet_timer=0, throw_probe=False,
                flings=None, fell=0):
    """Ein Objekt faellt ab `cell` (_drop). Die Waagschalen stehen dabei still:
    Erst wenn es liegt, gilt sein Gewicht (Lauf R1, B5)."""
    if d.scale_l is None or w.pans is not None:
        return _drop(d, w, cell, kind, wet_timer, throw_probe, flings, fell)
    w.pans = scale_pans(d, w)
    out = _drop(d, w, cell, kind, wet_timer, throw_probe, flings, fell)
    w.pans = None
    return out


def _fall_object(d: Level, w: W, cell, kind):
    """Ein Objekt ohne Halt faellt ab der Zelle darunter. Rueckgabe wie
    drop_object. Die Waagschalen bleiben stehen, wie sie mit ihm standen."""
    timer = w.wet.get(cell, 0)
    w.pans = scale_pans(d, w) if d.scale_l is not None else None
    # Lauf T7, B4.1: Je Aktion zerschlaegt ein Brocken hoechstens eine rissige
    # Wand, auch wenn ihm danach noch einmal der Boden wegbricht.
    w.smashed = cell in w.smashers
    _remove_obj(w, cell)
    out = drop_object(d, w, (cell[0], cell[1] + 1), kind, timer, fell=1)
    w.pans = None
    return out


def _drop(d: Level, w: W, cell, kind, wet_timer, throw_probe, flings, fell):
    """Laesst ein Objekt ab `cell` fallen und wendet Lande-Regeln an.
    Rueckgabe (status, zelle):
      ("rest", pos)   — liegt; Objekt wurde platziert
      ("fill", pos)   — Tinte hat Pfuetze/Sand gefuellt (w.filled ergaenzt)
      ("gone", None)  — zerstoert/versunken (x/^/f/Rand, Block in ~/a)
      ("invalid", None) — nur bei throw_probe: Flugbahn beruehrt E oder den
        Player — so ein Wurf ist kein gueltiger Zug (Regel aus Runde 1).
    Das Objekt ist waehrenddessen NICHT in den Mengen enthalten.
    Faltfrosch: Landet ein Echo (auch nass) oder ein Block in der Zelle
    direkt ueber einem Frosch, wirft er es (Lauf D, 1.2: immer) die Bahn
    entlang bis vor das erste Hindernis (frog_path); dort faellt es normal
    weiter (Ketten bis FROG_JUMPS). Ist schon die erste Bahnzelle belegt,
    huepft es nur und bleibt liegen. `flings` sammelt die Wuerfe als
    (von, nach) fuer die Wurfvorschau (beim Huepfer von == nach)."""
    ink = kind in INK_KINDS
    pos = cell
    guard = 0
    jumps = 0
    while guard < 200:
        guard += 1
        ch = cell_at(d, w, pos)
        # Rift: Objekt faellt hinein -> erscheint am Partner
        if ch == "R":
            partner = d.rift_partner(pos)
            if partner is not None and _obj_at(w, partner) is None \
                    and partner != w.player and not is_solid(d, w, partner):
                pos = partner
                ch = d.at(pos)
        if throw_probe and is_exit_char(ch):
            return ("invalid", None)
        if ch == "^" or ch == "x":
            return ("gone", pos)
        if ch == "~" and pos not in w.filled:
            if ink:
                w.filled.add(pos)
                return ("fill", pos)
            return ("gone", pos)  # Block/Boulder versinkt spurlos
        if ch == "a" and pos not in w.filled:
            if ink:
                w.filled.add(pos)
                return ("fill", pos)
            return ("gone", pos)
        if ch == "f" and kind in DRY_KINDS:
            # Sperrzone loescht trockene Tinte; Nasses passiert/ruht
            return ("gone", pos)
        if ink and ch in STICKY:
            break  # Kaffeefleck/Pinselpunkt: Tinte bleibt kleben
        if ink and ch == "J":
            break  # Haken (Lauf T2, 2.1): das Echo bleibt haengen
        if not ink and w.dark and pos in w.dark:
            return ("gone", pos)  # Block/Brocken im Dunkel ist weg (2.4)
        below = (pos[0], pos[1] + 1)
        if not d.in_bounds(below):
            return ("gone", pos)
        if below == w.player:
            if throw_probe:
                return ("invalid", None)
            break
        if not ink and w.dark and below in w.dark:
            return ("gone", below)  # faellt ins Dunkel
        if kind == "o" and fell and d.has_crack and not w.smashed \
                and d.at(below) == "%" and (below, "cr") not in w.used:
            # Lauf T3, B1 / T7, B4.1: Ein fallender Brocken zerschlaegt die
            # rissige Wand und faellt durch die Luecke weiter, bis er landet.
            # Je Stoss und je Sturz eine: Eine zweite traegt ihn.
            w.used.add((below, "cr"))
            w.smashed = True
            pos = below
            fell += 1
            continue
        if is_solid(d, w, below) or (d.has_fold
                                     and own_plate_holds(d, pos, below, kind)):
            fd = frog_dir(cell_at(d, w, below)) if d.has_frog and kind != "o" else 0
            if fd == 0 or jumps >= FROG_JUMPS:
                break
            # Froschwurf: die Bahn entlang bis vor das erste Hindernis
            jumps += 1
            flight = frog_path(d, w, pos, fd)
            end = flight[-1] if flight else pos
            if flings is not None:
                flings.append((pos, end))
            if not flight:
                break  # nur ein Huepfer: es bleibt auf dem Frosch liegen
            _frog_count(d, w, below)  # Lauf T4 B: frog_uses
            for arc in flight[:-1]:
                ach = d.at(arc)
                if throw_probe and is_exit_char(ach):
                    return ("invalid", None)
                if ach == "^" or ach == "x" or (ach == "f" and kind in DRY_KINDS):
                    return ("gone", arc)
            pos = end
            continue
        pos = below
        fell += 1
    w.fell = fell
    _place_obj(w, pos, kind, wet_timer)
    if kind == "o" and w.smashed:
        w.smashers.add(pos)
    return ("rest", pos)


# ---------------------------------------------------------------- Pipeline

def end_of_action(d: Level, w: W):
    """Alles, was nach der eigentlichen Player-Aktion passiert.
    Welt 4 (Lauf T1): Nach dem Takt wird der Regen abgeglichen und die Wolke
    zieht; Regen zaehlt und Dunkelheit kommen NACH der Schwerkraft, damit
    zaehlt, wo Inky und die Echos die Aktion BEENDEN. Wer im Ausgang steht,
    hat gewonnen, bevor Regen und Dunkelheit zaehlen."""
    w.tick += 1
    if d.has_w4:
        _rain_sync(d, w)
        _cloud_step(d, w)
    _pipeline(d, w)
    if w.dead or w.won:
        return
    if at_exit(d, w.player):
        w.won = True
        return
    if d.has_w4:
        _rain_end(d, w)
        if w.dead:
            return
        _dark_step(d, w)
        if not w.dead and not w.won and at_exit(d, w.player):
            w.won = True
    if d.has_ember and not w.dead and not w.won:
        _ember_step(d, w)
        if not w.dead and not w.won and at_exit(d, w.player):
            w.won = True


def _pipeline(d: Level, w: W):
    if not d.has_new:
        # Raum ohne Zellen der Welten 3/4: die Pipeline wie bisher.
        _dry_step(d, w)
        _eater_step(d, w)
        _belt_step(d, w)
        _magnet_step(d, w)
        _press_step(d, w)
        settle(d, w)
        if w.dead or w.won:
            return
        _scissor_step(d, w)
        if w.dead:
            return
        _lamp_step(d, w)
        _note_step(d, w)
        return
    left = _bamboo_left(d, w)
    _dry_step(d, w)
    _strokes_update(d, w)   # faellige Pinselstriche entstehen beim Trocknen
    _eater_step(d, w)
    _strokes_update(d, w)
    was_dead = w.dead
    _koi_step(d, w)
    if w.dead and not was_dead:
        return  # im Fall auf den Koi oder vom Koi in Toedliches getragen
    _strokes_update(d, w)
    _belt_step(d, w)
    _strokes_update(d, w)
    _magnet_step(d, w)
    _strokes_update(d, w)
    _press_step(d, w)
    _strokes_update(d, w)
    left |= _bamboo_left(d, w)
    _bamboo_step(d, w)
    settle(d, w)
    if w.dead:
        return
    _scissor_step(d, w)
    if w.dead:
        return
    _lamp_step(d, w)
    _strokes_update(d, w)   # unter der Laterne ist der Strich sofort da
    _note_step(d, w)
    _bamboo_wake(d, w, left | _bamboo_left(d, w))


# ---------------------------------------------------------------- Welt 4

def in_rain(d: Level, w: W, cell):
    """Liegt die Zelle im Regen? Ohne Wolke: wenn in ihrer Spalte bis zur
    Raumdecke nichts Festes ueber ihr ist. Mit Wolke: nur in den drei Spalten
    unter der Wolke, und nichts Festes zwischen Wolke und Zelle. Dach ist
    alles Feste (is_solid): Wand, Block, Brocken, fester Faltboden,
    geschlossene Tuer, Schiff, heiles Seidenpapier, Weichpapier, ein Echo
    (nass oder trocken), Dunkelheit. Inky ist kein Dach."""
    if not d.rain:
        return False
    x, y = cell
    top = 0
    if d.cloud[0] >= 0:
        if abs(x - w.cloud_x) > 1 or y <= d.cloud[1]:
            return False
        top = d.cloud[1] + 1
    for r in range(top, y):
        if is_solid(d, w, (x, r)):
            return False
    return True


def _rain_sync(d: Level, w: W):
    """Regen-Abgleich: Ein Echo im Regen ist nass (schiebbar, kein Tritt,
    drueckt keine Platte) mit Zaehler n; ein Echo unter einem Dach oder auf
    einem Loeschblatt 'v' ist trocken und fest, der Zaehler ist weg. Alle
    Echos werden am selben Stand gemessen. True, wenn sich etwas aendert."""
    if not d.rain:
        return False
    # Lauf T5: Ein altes Echo ist schon lange trocken, der Regen macht es
    # nicht nass (es verlaeuft also auch nie).
    to_wet = [c for c in w.statues if d.at(c) != "v" and (c, OLD) not in w.used
              and in_rain(d, w, c)]
    to_dry = [c for c in w.wet if d.at(c) == "v" or not in_rain(d, w, c)]
    # Lauf T2, 2.2: Ein Echo, das in einer Wurf-Aktion nass wird, hat nach
    # dem Zaehlen am Ende der Aktion n (drei volle Zuege nach dem Wurf).
    fresh = d.rain + (1 if w.act == "t" else 0)
    for c in to_wet:
        w.statues.discard(c)
        w.wet[c] = fresh
    for c in to_dry:
        del w.wet[c]
        w.statues.add(c)
    return bool(to_wet or to_dry)


def _rain_settle(d: Level, w: W):
    """Abgleich und Schwerkraft im Wechsel, hoechstens dreimal (eine Tuer
    ueber ihrer eigenen Platte koennte sonst endlos pendeln)."""
    for _ in range(3):
        if not _rain_sync(d, w):
            return
        settle(d, w)
        if w.dead:
            return


def _cloud_step(d: Level, w: W):
    """Die Wolke zieht eine Zelle in Richtung von Inkys Spalte, gemessen an
    ihrer Mitte. Die Zelle, die sie neu bedecken wuerde, muss im Raum liegen,
    darf nicht fest und kein Wolken-Stopper 'I' sein."""
    if d.cloud[0] < 0 or w.act != "m":
        return  # Lauf T2, 2.3: sie zieht nur, wenn Inky gegangen ist
    dx = (w.player[0] > w.cloud_x) - (w.player[0] < w.cloud_x)
    if dx == 0:
        return
    cell = (w.cloud_x + 2 * dx, d.cloud[1])
    if not d.in_bounds(cell) or d.at(cell) == "I" or is_solid(d, w, cell):
        return
    w.cloud_x += dx
    _rain_sync(d, w)


def _rain_end(d: Level, w: W):
    """Regen zaehlt, nach der Schwerkraft: erst jedes nasse Echo minus eins,
    dann Inky (ein Echo, das gerade auf null faellt, ist in dieser Aktion noch
    Dach). Dann verlaufen die Echos mit Zaehler null: Die Tinte ist sofort
    wieder bei Inky. Was darauf stand, faellt."""
    if not d.rain:
        return
    _rain_settle(d, w)
    if w.dead:
        return
    for c in w.wet:
        w.wet[c] -= 1
    if in_rain(d, w, w.player):
        w.rain_inky -= 1
        if w.rain_inky <= 0:
            w.dead = True
            return
    else:
        w.rain_inky = d.rain
    gone = [c for c in w.wet if w.wet[c] <= 0]
    if not gone:
        return
    for c in gone:
        del w.wet[c]
        w.spent -= 1
    settle(d, w)
    if w.dead:
        return
    _rain_settle(d, w)


def _dark_touch(d: Level, w: W):
    """Inky beruehrt das Dunkel (2.4): Er stirbt. Im Abschlussraum
    `end: dark` (2.5) ist der Raum damit geschafft."""
    if d.end_dark:
        w.won = True
    else:
        w.dead = True


def _dark_step(d: Level, w: W):
    """Dunkelheit: Alle k Aktionen nimmt sie jede Zelle neben einer dunklen
    (waagerecht, senkrecht), die keine Wand ist. Steht dort ein Echo, frisst
    sie das Echo und nimmt die Zelle in diesem Schritt nicht: Die Tinte ist
    fuer den Raum verloren. Block, Brocken, Schiff und Koi in einer
    geschluckten Zelle sind weg, Inky zerfliesst."""
    if not d.dark_k:
        return
    w.dark_t += 1
    if w.dark_t < d.dark_k:
        return
    w.dark_t = 0
    targets = set()
    for (x, y) in w.dark:
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if d.in_bounds(n) and n not in w.dark and d.at(n) not in "#h":
                targets.add(n)
    if not targets:
        return
    for n in sorted(targets, key=lambda p: (p[1], p[0])):
        kind = _obj_at(w, n)
        if kind in INK_KINDS:
            _remove_obj(w, n)   # das Echo haelt sie einen Schritt auf
            continue
        if kind is not None:
            _remove_obj(w, n)
        w.ships.discard(n)
        if w.koi:
            w.koi = [k for k in w.koi if k[0] != n]
        w.dark.add(n)
        if w.player == n:
            _dark_touch(d, w)
    if w.dead or w.won:
        return
    if d.has_brush:
        _strokes_update(d, w)
    settle(d, w)
    if w.dead or w.won:
        return
    _rain_settle(d, w)


def _ember_quench(d: Level, w: W):
    """Lauf T3, B1: Ein Echo (nass oder trocken), das direkt auf einer Glut
    liegt, loescht sie und ist verloren (die Tinte bleibt verbraucht). Die
    Zelle bleibt fest und verkohlt. Danach faellt, was auf dem Echo stand.
    Steht am Ende Inky auf einer Glut, stirbt er."""
    guard = 0
    while guard < 50:
        guard += 1
        hit = False
        for cell in sorted(list(w.statues) + list(w.wet), key=lambda p: (p[1], p[0])):
            below = (cell[0], cell[1] + 1)
            if ember_at(d, w, below):
                _remove_obj(w, cell)
                w.used.add((below, "gc"))
                hit = True
        if not hit:
            break
        settle(d, w)
        if w.dead or w.won:
            return
    if ember_at(d, w, (w.player[0], w.player[1] + 1)) and not at_exit(d, w.player):
        w.dead = True


def _ember_step(d: Level, w: W):
    """Lauf T3, B1: die Glut, am Ende der Aktion nach Schwerkraft und Sieg.
    1. Loeschen und Tod (_ember_quench).
    2. Bei geradem Takt (alle zwei Aktionen) frisst jede Glut sich in die
       Bodenzellen links und rechts (_burnable) und ist selbst danach fuer
       immer Luft. Alle zugleich.
    3. Schwerkraft, dann wieder Loeschen und Tod: Ein Echo auf einer Zelle,
       die gerade Feuer faengt, loescht sie sofort; Inky dort stirbt."""
    _ember_quench(d, w)
    if w.dead or w.won or w.tick % 2:
        return
    burning = burning_cells(d, w)
    if not burning:
        return
    fresh = []
    for (x, y) in burning:
        for n in ((x - 1, y), (x + 1, y)):
            if _burnable(d, w, n):
                fresh.append(n)
    for c in burning:
        w.used.add((c, "gb"))
    for n in fresh:
        w.used.add((n, "gi"))
    settle(d, w)
    if w.dead or w.won:
        return
    _ember_quench(d, w)


def _soft_step(d: Level, w: W):
    """Weichpapier 'u': fest, bis es reisst. Es reisst, wenn die Last es
    verlaesst (es hat einmal getragen), und sofort unter zwei Lasten
    uebereinander oder unter einem Block oder Brocken. True, wenn eines
    reisst."""
    torn = False
    for cell in d.soft:
        if (cell, "ug") in w.used:
            continue
        a = (cell[0], cell[1] - 1)
        kind = _obj_at(w, a)
        if kind is not None or w.player == a:
            a2 = (a[0], a[1] - 1)
            if kind in ("b", "o") or _obj_at(w, a2) is not None \
                    or w.player == a2:
                w.used.discard((cell, "ua"))
                w.used.add((cell, "ug"))
                torn = True
            else:
                w.used.add((cell, "ua"))
        elif (cell, "ua") in w.used:
            w.used.discard((cell, "ua"))
            w.used.add((cell, "ug"))
            torn = True
    return torn


def _dry_step(d: Level, w: W):
    if d.wet_forever or d.rain:
        return  # nur die Lampe trocknet; im Regen zaehlt _rain_end
    for cell in list(w.wet.keys()):
        w.wet[cell] -= 1
        if w.wet[cell] <= 0:
            del w.wet[cell]
            if d.at(cell) == "f":
                pass  # in der Sperrzone getrocknet -> zerstoert (Budget weg)
            else:
                w.statues.add(cell)


def _eater_step(d: Level, w: W):
    new_eaters = []
    for (pos, direction) in sorted(w.eaters):
        moved = False
        for dir_try in (direction, -direction):
            target = (pos[0] + dir_try, pos[1])
            below = (target[0], target[1] + 1)
            obj = _obj_at(w, target)
            # Eater laeuft auf festem Boden; Statuen/Nasses frisst er
            if obj in INK_KINDS:
                _remove_obj(w, target)
                new_eaters.append((target, dir_try))
                moved = True
                break
            if target == w.player:
                w.dead = True
                new_eaters.append((target, dir_try))
                moved = True
                break
            if not is_solid(d, w, target) and d.in_bounds(target) \
                    and (is_solid(d, w, below) or not d.in_bounds(below)):
                new_eaters.append((target, dir_try))
                moved = True
                break
        if not moved:
            new_eaters.append((pos, direction))
    w.eaters = new_eaters


def _passive_enter(d: Level, w: W):
    """Inky wird in eine Zelle GETRAGEN (Schiffsfahrt, Koi). Die Zelle gilt
    als betreten: Toedliches toetet (R1), ein Riss versetzt, Tropfen, Fass
    und Sauger wirken wie bei einem Schritt."""
    cell = w.player
    if walk_kills(d, w, cell):
        w.dead = True
        return
    if d.at(cell) == "R":
        partner = d.rift_partner(cell)
        if partner is not None and not is_solid(d, w, partner) \
                and _obj_at(w, partner) is None:
            w.player = partner
    _enter_cell_effects(d, w)


def column_on(d: Level, w: W, base):
    """Die Saeule auf einem Schiff oder Koi: ab `base` (Zelle darueber) nach
    oben alles, was dort steht, bis zur ersten Luecke, als [(Zelle, Art)] von
    unten nach oben; Art "p" ist Inky. Festgeklebte Tinte (Kaffeefleck,
    Pinselpunkt) haengt am Papier und beendet die Saeule."""
    out = []
    cur = base
    while True:
        if cur == w.player:
            out.append((cur, "p"))
        else:
            kind = _obj_at(w, cur)
            if kind is None or (kind in INK_KINDS and d.at(cur) in STICKY):
                return out
            out.append((cur, kind))
        cur = (cur[0], cur[1] - 1)


def _cargo_free(d: Level, w: W, cell):
    """Kann ein Stueck der Saeule in diese Zelle getragen werden?"""
    return d.in_bounds(cell) and not is_solid(d, w, cell) and cell != w.player


def _carry(d: Level, w: W, pieces, dx, dy=0):
    """Traegt die Stuecke der Saeule (von unten nach oben) eine Zelle weit
    (`dy` -1/1: Die Last faehrt mit ihrer Waagschale, Lauf R1).
    Erst ruecken alle, dann gelten die Zellen von unten nach oben als
    betreten: Inky wie bei einem Schritt (_passive_enter; stirbt er, ist
    Schluss), Fracht wie beim Hineinfallen (_cargo_enter)."""
    timers = [w.wet.get(cell, 0) for (cell, _k) in pieces]
    smashers = [cell in w.smashers for (cell, _k) in pieces]
    for (cell, kind) in pieces:
        if kind != "p":
            _remove_obj(w, cell)
    moved = []
    for (cell, kind), timer, smasher in zip(pieces, timers, smashers):
        to = (cell[0] + dx, cell[1] + dy)
        if kind == "p":
            w.player = to
        else:
            _place_obj(w, to, kind, timer)
            if smasher:
                w.smashers.add(to)
        moved.append((to, kind))
    for (to, kind) in moved:
        if kind == "p":
            _passive_enter(d, w)
            if w.dead:
                return
        else:
            _cargo_enter(d, w, to, kind)


def _cargo_enter(d: Level, w: W, cell, kind):
    """Fracht wird in eine Zelle getragen: 'x' und '^' zerstoeren sie, offenes
    Wasser und Sand verschlucken sie (Tinte fuellt), die Sperrzone loescht
    trockene Tinte. Wie in drop_object."""
    ch = cell_at(d, w, cell)
    if ch in "x^" or (ch == "f" and kind in DRY_KINDS):
        _remove_obj(w, cell)
    elif ch in "~a" and cell not in w.filled:
        _remove_obj(w, cell)
        if kind in INK_KINDS:
            w.filled.add(cell)


def _koi_land(d: Level, w: W):
    """Lauf B, 0.3: Bevor die Koi schwimmen, landet, was in dieser Aktion in
    ihrer Spalte auf sie faellt (Inky oder Objekt mit freiem Weg bis auf den
    Koi oder auf seine Saeule), von unten nach oben. Alles andere faellt erst
    in der Schwerkraft."""
    for (pos, _dir) in w.koi:
        cur = (pos[0], pos[1] - 1)
        while d.in_bounds(cur):
            below = (cur[0], cur[1] + 1)
            if cur == w.player:
                moved = _player_fall(d, w)
                if moved and not w.dead and d.has_frog:
                    _frog_player(d, w)  # ueber einen Riss auf einen Frosch
                if w.dead:
                    return
            else:
                kind = _obj_at(w, cur)
                if kind is None:
                    if is_solid(d, w, cur):
                        break
                elif kind in INK_KINDS and d.at(cur) in STICKY:
                    break
                elif below != w.player and not is_solid(d, w, below):
                    _fall_object(d, w, cur, kind)
            cur = (cur[0], cur[1] - 1)


def _koi_step(d: Level, w: W):
    """Koi 'C': schwimmt nach jeder Aktion eine Zelle in seiner Richtung, wenn
    dort offenes Wasser ist. Sonst dreht er um und schwimmt, wenn moeglich,
    sofort eine Zelle zurueck. Geht beides nicht, bleibt er umgedreht stehen.
    Vorher landet, was auf ihn faellt (_koi_land). Er traegt die ganze Saeule
    ueber sich (column_on; Lauf B, 0.4). Ist die Zelle am Ziel eines Stuecks
    nicht frei, wird die Saeule ab dort abgestreift: dieses Stueck und alle
    darueber bleiben und fallen in der Schwerkraft, die darunter fahren mit.
    Reihenfolge mehrerer Koi: nach (y, x)."""
    if not w.koi:
        return
    w.koi.sort(key=lambda k: (k[0][1], k[0][0]))
    if not w.dead:
        _koi_land(d, w)
        if w.dead:
            return
    for i in range(len(w.koi)):
        pos, direction = w.koi[i]
        moved = False
        for dir_try in (direction, -direction):
            target = (pos[0] + dir_try, pos[1])
            if not open_water(d, w, target):
                continue
            w.koi[i] = (target, dir_try)
            moved = True
            column = column_on(d, w, (pos[0], pos[1] - 1))
            keep = 0
            while keep < len(column) and _cargo_free(
                    d, w, (column[keep][0][0] + dir_try, column[keep][0][1])):
                keep += 1
            _carry(d, w, column[:keep], dir_try)
            if w.dead:
                return
            break
        if not moved:
            w.koi[i] = (pos, -direction)


def _bamboo_step(d: Level, w: W):
    """Bambus 'Y': Ist er wach, waechst er bei ungeradem Takt um eine Zelle
    nach oben, wenn die Zelle ueber seiner Spitze ganz leer ist
    (bamboo_can_grow). Hoechstens bamboo_max Zellen ueber dem Spross.
    Gewachsenes bleibt fuer immer."""
    if w.tick % 2 != 1:
        return
    for sprout in d.sprouts:
        if bamboo_can_grow(d, w, sprout):
            w.bamboo[sprout] = w.bamboo.get(sprout, 0) + 1


def bamboo_can_grow(d: Level, w: W, sprout):
    """Kann der Spross jetzt wachsen? Er muss wach sein (Lauf B, 0.6), die
    Zelle ueber seiner Spitze ganz leer (im Raum, nicht fest, kein Objekt,
    nicht Inky, kein Strich, kein 'E', 'X', '*', keine Schere 'L'), und die
    Hoechstgrenze darf nicht erreicht sein."""
    if sprout not in w.awake:
        return False
    height = w.bamboo.get(sprout, 0)
    if height >= d.bamboo_max:
        return False
    above = (sprout[0], sprout[1] - height - 1)
    if not d.in_bounds(above) or is_solid(d, w, above) or above == w.player:
        return False
    return stroke_at(d, w, above) == 0 and d.at(above) not in ("E", "X", "*", "L")


def _bamboo_top(d: Level, w: W, sprout):
    """Was auf der Spitze steht: "p" Inky, "i" Echo (nass oder trocken), "b"
    Block, "o" Brocken, None nichts."""
    cell = (sprout[0], sprout[1] - w.bamboo.get(sprout, 0) - 1)
    if cell == w.player:
        return "p"
    kind = _obj_at(w, cell)
    return "i" if kind in INK_KINDS else kind


def _bamboo_tops(d: Level, w: W):
    """Zu Beginn einer Aktion: Was steht auf den schlafenden Bambussen?"""
    out = {}
    for sprout in d.sprouts:
        if sprout not in w.awake:
            top = _bamboo_top(d, w, sprout)
            if top is not None:
                out[sprout] = top
    return out


def _bamboo_left(d: Level, w: W):
    """Schlafende Sprosse, die das, was zu Beginn der Aktion auf ihnen stand,
    inzwischen verlassen hat (Inky geht, ein Echo wird zurueckgeholt, gefressen
    oder zerstoert, ein Block geschoben, etwas weggetragen)."""
    if not w.tops:
        return set()
    return {s for (s, top) in w.tops.items() if _bamboo_top(d, w, s) != top}


def _bamboo_wake(d: Level, w: W, left):
    """Lauf B, 0.6: Am Ende der Aktion wacht auf, wen etwas verlassen hat oder
    neben dessen oberstem Stueck (Spross oder Spitze) Inky steht. Er waechst
    also fruehestens in der naechsten Aktion. Einmal wach, immer wach."""
    for sprout in d.sprouts:
        if sprout in w.awake:
            continue
        tip_y = sprout[1] - w.bamboo.get(sprout, 0)
        if sprout in left or (w.player[1] == tip_y
                              and abs(w.player[0] - sprout[0]) == 1):
            w.awake.add(sprout)


def _belt_step(d: Level, w: W):
    """Objekte AUF Bandzellen (Objektzelle direkt ueber dem Band) rutschen
    eine Zelle in Bandrichtung, in Bandrichtung abgearbeitet."""
    moves = []
    for r in range(d.rows):
        for c in range(d.cols):
            ch = d.lines[r][c]
            if ch not in "[]":
                continue
            direction = -1 if ch == "[" else 1
            above = (c, r - 1)
            kind = _obj_at(w, above)
            if kind is None:
                continue
            moves.append((above, direction, kind))
    # rechtslaufende zuerst von rechts, linkslaufende von links
    moves.sort(key=lambda m: -m[0][0] * m[1])
    for (cell, direction, kind) in moves:
        if _obj_at(w, cell) != kind:
            continue
        target = (cell[0] + direction, cell[1])
        if target == w.player or is_solid(d, w, target) \
                or not d.in_bounds(target):
            continue
        timer = w.wet.get(cell, 0)
        w.smashed = cell in w.smashers
        _remove_obj(w, cell)
        drop_object(d, w, target, kind, timer)  # Status egal: Band schiebt blind


def _magnet_step(d: Level, w: W):
    for magnet in d.magnets:
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            cur = (magnet[0] + dx, magnet[1] + dy)
            while d.in_bounds(cur):
                kind = _obj_at(w, cur)
                if kind in INK_KINDS:
                    if manhattan(cur, magnet) <= 1:
                        _remove_obj(w, cur)  # zerrissen, Budget bleibt weg
                    else:
                        target = (cur[0] - dx, cur[1] - dy)
                        timer = w.wet.get(cur, 0)
                        _remove_obj(w, cur)
                        _place_obj(w, target, kind, timer)
                    break
                if kind is not None or is_solid(d, w, cur) or cur == w.player:
                    break
                cur = (cur[0] + dx, cur[1] + dy)


def _press_step(d: Level, w: W):
    """Takt-Stempel: Die Presse 'z' schlaegt bei ungeradem Takt zu — Tinte in
    der Zelle wird zerstoert, der Player stirbt."""
    if w.tick % 2 != 1:
        return
    for r in range(d.rows):
        for c in range(d.cols):
            ch = d.lines[r][c]
            if ch != "z":
                continue
            cell = (c, r)
            if _obj_at(w, cell) in INK_KINDS:
                _remove_obj(w, cell)
            if w.player == cell:
                w.dead = True


def _scissor_step(d: Level, w: W):
    """Schere (Lichtfalle) 'L', Lauf B, 0.1: nie fest. Am Ende jeder Aktion mit
    ungeradem Takt, nach der Schwerkraft, schnappt sie: Inky in der Zelle
    stirbt, Tinte in der Zelle wird zerstoert (Block und Brocken nicht). Was
    dadurch nachfaellt, faellt sofort; faellt es in eine Schere, gilt dasselbe.
    Danach steht am Ende einer ungeraden Aktion nie Inky oder Tinte in ihr."""
    if not d.scissors or w.tick % 2 != 1:
        return
    while True:
        hit = False
        for cell in d.scissors:
            if _obj_at(w, cell) in INK_KINDS:
                _remove_obj(w, cell)
                hit = True
            if w.player == cell:
                w.dead = True
        if w.dead or not hit:
            return
        settle(d, w)
        if w.dead:
            return


def _lamp_step(d: Level, w: W):
    for lamp in d.lamps:
        cur = (lamp[0], lamp[1] + 1)
        while d.in_bounds(cur):
            if cur in w.wet:
                del w.wet[cur]
                if d.at(cur) == "f":
                    pass  # trocken geworden in der Sperrzone -> weg
                else:
                    w.statues.add(cur)
                break
            if is_solid(d, w, cur):
                break
            cur = (cur[0], cur[1] + 1)


def _note_step(d: Level, w: W):
    """Sticky Note: scharf, sobald der Player draufsteht; weg, sobald er sie
    (scharf) nicht mehr belegt."""
    for r in range(d.rows):
        for c in range(d.cols):
            if d.lines[r][c] != "N":
                continue
            cell = (c, r)
            if (cell, "gone") in w.used:
                continue
            standing = w.player == (c, r - 1)
            if standing:
                w.used.add((cell, "armed"))
            elif (cell, "armed") in w.used:
                w.used.add((cell, "gone"))


# ---------------------------------------------------------------- Settle

def settle(d: Level, w: W):
    guard = 0
    while guard < 300:
        guard += 1
        # Ein Strich ohne Pinsel-Echo verschwindet: was darauf stand, faellt.
        changed = d.has_brush and _strokes_update(d, w)
        if d.soft and _soft_step(d, w):
            changed = True
        objs = []
        for cell in w.statues:
            objs.append((cell, OLD if (cell, OLD) in w.used else "s"))
        for cell in w.wet:
            objs.append((cell, "w"))
        for cell in w.blocks:
            objs.append((cell, "b"))
        for cell in w.boulders:
            objs.append((cell, "o"))
        objs.sort(key=lambda t: (-t[0][1], t[0][0], t[1]))
        # Duennes Papier bricht unter einer (trockenen) Statue — der Traeger
        # verschwindet dauerhaft, die Statue faellt in derselben Settle-Runde.
        for cell in list(w.statues):
            below = (cell[0], cell[1] + 1)
            if d.at(below) == "p" and (below, "p") not in w.used:
                w.used.add((below, "p"))
                changed = True
        for (cell, kind) in objs:
            if _obj_at(w, cell) != kind:
                continue
            if kind in INK_KINDS and d.at(cell) == "J":
                continue  # am Haken haengt das Echo
            if kind in INK_KINDS and d.at(cell) in STICKY:
                continue  # Kaffeefleck/Pinselpunkt: Tinte klebt, Schwerkraft greift nicht
            below = (cell[0], cell[1] + 1)
            if d.in_bounds(below) and (below == w.player or is_solid(d, w, below)):
                continue
            if d.scale_l is not None and _on_scale(d, w, cell):
                continue  # faehrt mit der Waagschale (_scale_ride)
            if not d.in_bounds(below):
                _remove_obj(w, cell)
                changed = True
                continue
            status, rest = _fall_object(d, w, cell, kind)
            if status != "rest" or rest != cell:
                changed = True
        # Player fallen lassen
        moved = _player_fall(d, w)
        if w.dead or w.won:
            return
        if moved and d.has_frog:
            # nach einem Sturz ueber einem Frosch gelandet: er schleudert
            _frog_player(d, w)
            if w.dead:
                return
        if d.scale_l is not None and _scale_ride(d, w):
            moved = True
            if w.dead:
                return
        changed = changed or moved
        if not changed:
            return


def _fall_cell(d: Level, w: W):
    """Inky ist in eine Zelle gefallen oder geflogen: Tropfen einsammeln,
    Riss versetzt, Toedliches toetet. Rueckgabe: True, wenn er tot ist."""
    w.collect_drop(d)
    pch = d.at(w.player)
    if pch == "R":
        partner = d.rift_partner(w.player)
        if partner is not None and not is_solid(d, w, partner) \
                and _obj_at(w, partner) is None:
            w.player = partner
            pch = d.at(w.player)
    if pch == "^" or is_lethal_for_player(d, w, w.player):
        w.dead = True
        return True
    return False


def _player_fall(d: Level, w: W):
    """Laesst Inky fallen, bis er steht (oder stirbt). True, wenn er gefallen
    ist. Die Waagschalen stehen dabei still wie in drop_object."""
    if d.scale_l is None:
        return _player_drop(d, w)
    if _on_scale(d, w, w.player):
        return False  # er faehrt mit der Waagschale (_scale_ride)
    w.pans = scale_pans(d, w)
    out = _player_drop(d, w)
    w.pans = None
    return out


def _player_drop(d: Level, w: W):
    moved = False
    if at_exit(d, w.player):
        return False  # T4 A2.3: der Ausgang zaehlt beim Betreten, auch ohne Boden
    strokes = w.strokes
    while True:
        if d.at(w.player) == "H" or (strokes and stroke_at(d, w, w.player) == 2):
            break  # Leiterzelle (is_ladder)
        below = (w.player[0], w.player[1] + 1)
        if not d.in_bounds(below):
            w.dead = True
            return moved
        if w.dark and below in w.dark:
            w.player = below    # Sturz ins Dunkel (2.4)
            _dark_touch(d, w)
            return True
        if is_solid(d, w, below):
            break
        w.player = below
        moved = True
        if _fall_cell(d, w):
            return moved
    return moved


def _frog_player(d: Level, w: W):
    """Inky ist gerade in der Zelle direkt ueber einem Frosch GELANDET
    (Schritt, Stufe, Leiter, Sturz, anderer Frosch). Lauf D, 1.2: Der Frosch
    wirft immer. Inky fliegt die Bahn (frog_path) bis vor das erste Hindernis
    und faellt von dort sofort normal weiter. Durchflogene Bahnzellen gelten
    wie Zellen eines Sturzes (Tropfen, Toedliches); die Endzelle wie eine
    Landezelle (_fall_cell, ein Riss wirkt nur dort). Ketten bis FROG_JUMPS.
    Ist schon die erste Bahnzelle belegt, huepft er nur und bleibt stehen
    (kein neuer Wurf in derselben Aktion)."""
    jumps = 0
    while jumps < FROG_JUMPS:
        pos = w.player
        frog = (pos[0], pos[1] + 1)
        fd = frog_dir(cell_at(d, w, frog))
        if fd == 0:
            return
        jumps += 1
        flight = frog_path(d, w, pos, fd)
        if not flight:
            return  # nur ein Huepfer
        _frog_count(d, w, frog)  # Lauf T4 B: frog_uses
        for arc in flight[:-1]:
            w.player = arc
            w.collect_drop(d)
            if d.at(arc) == "^" or is_lethal_for_player(d, w, arc):
                w.dead = True
                return
        w.player = flight[-1]
        if _fall_cell(d, w):
            return
        _player_fall(d, w)
        if w.dead:
            return


def _ship_ride(d: Level, w: W, dx):
    """Papierschiff: Inky ist mit einem Schritt von der Seite auf ein Schiff
    getreten oder auf etwas, das (in beliebiger Hoehe) auf ihm steht. Das
    Schiff gleitet mit der ganzen Saeule (column_on) in Schrittrichtung weiter,
    solange die naechste Zelle der Wasserreihe offenes Wasser ist UND die
    Zielzelle JEDES Stuecks der Saeule frei (Lauf B, 0.5). Ueberfahrene Zellen
    gelten fuer Inky als betreten (_passive_enter), Fracht geht in toedlichen
    Zellen verloren (_cargo_enter). Ein Ausgang oder Riss beendet die Fahrt;
    ebenso, wenn die Saeule unter Inky abreisst (Fracht zerstoert oder an einem
    Pinselpunkt festgeklebt)."""
    ship = (w.player[0], w.player[1] + 1)
    while _obj_at(w, ship) is not None:
        ship = (ship[0], ship[1] + 1)
    if ship not in w.ships:
        return
    while True:
        column = column_on(d, w, (ship[0], ship[1] - 1))
        if all(kind != "p" for (_c, kind) in column):
            return
        nxt = (ship[0] + dx, ship[1])
        if not open_water(d, w, nxt):
            return
        for (cell, _k) in column:
            if not _cargo_free(d, w, (cell[0] + dx, cell[1])):
                return
        w.ships.discard(ship)
        w.ships.add(nxt)
        ship = nxt
        to = (w.player[0] + dx, w.player[1])
        _carry(d, w, column, dx)
        if w.dead or w.player != to or at_exit(d, to):
            return


def _after_step(d: Level, w: W, dx, teleported):
    """Was ein Schritt in derselben Aktion noch ausloest: Schiffsfahrt
    (nur seitlicher Schritt oder Stufe, dx != 0), dann Froschsprung. Steht Inky schon im
    Ausgang, passiert beides nicht."""
    if at_exit(d, w.player):
        return
    if dx != 0 and not teleported and w.ships:
        _ship_ride(d, w, dx)
        if w.dead or at_exit(d, w.player):
            return
    if d.has_frog:
        _frog_player(d, w)


# ---------------------------------------------------------------- Aktionen

def apply_move(d: Level, state, dx):
    w = W(state)
    if w.dead or w.won:
        return None
    if d.sprouts:
        w.tops = _bamboo_tops(d, w)
    t = (w.player[0] + dx, w.player[1])
    if not d.in_bounds(t):
        return None
    w.act = "m"
    if w.dark and t in w.dark:
        w.player = t            # Schritt ins Dunkel (2.4)
        _dark_touch(d, w)
        return w.freeze()
    teleported = False
    kind = _obj_at(w, t)
    pushable = kind in ("w", "b", "o")
    if pushable:
        # In Gefahrzellen darf geschoben werden (das Objekt faellt hinein und
        # drop_object regelt sein Schicksal) — nur Festes/Rand blockt.
        target = (t[0] + dx, t[1])
        into_dark = kind != "w" and bool(w.dark) and target in w.dark \
            and d.in_bounds(target)
        if not into_dark and (is_solid(d, w, target) or target == w.player
                              or not d.in_bounds(target)):
            return None
        timer = w.wet.get(t, 0)
        _remove_obj(w, t)
        if kind == "o":
            _roll_boulder(d, w, target, dx)
        else:
            drop_object(d, w, target, kind, timer)
        w.player = t
    elif not is_solid(d, w, t):
        w.player = t
        if walk_kills(d, w, t):
            w.dead = True
            return w.freeze()
        if d.at(t) == "R":
            partner = d.rift_partner(t)
            if partner is not None and not is_solid(d, w, partner) \
                    and _obj_at(w, partner) is None:
                w.player = partner
                teleported = True
    else:
        above = (w.player[0], w.player[1] - 1)
        t_up = (t[0], t[1] - 1)
        if not d.in_bounds(t_up):
            return None
        if t in w.wet:
            return None  # auf ein nasses Echo steigt man nicht
        over_dark = bool(w.dark) and above in w.dark
        up_dark = bool(w.dark) and t_up in w.dark
        if (is_solid(d, w, above) and not over_dark) \
                or (is_solid(d, w, t_up) and not up_dark):
            return None
        # Lauf T7, B1.1: Die Stufe fuehrt durch die Zelle direkt ueber Inky
        # (erst hoch, dann seitlich). Ist sie toedlich, stirbt er dort, wie
        # wenn er hineinliefe; sonst loest sie nichts aus.
        if over_dark:
            w.player = above
            _dark_touch(d, w)
            return w.freeze()
        if walk_kills(d, w, above):
            w.player = above
            w.dead = True
            return w.freeze()
        w.player = t_up
        if up_dark:
            _dark_touch(d, w)   # Stufe ins Dunkel (2.4)
            return w.freeze()
        if walk_kills(d, w, t_up):
            w.dead = True
            return w.freeze()
    _enter_cell_effects(d, w)
    if w.dead:
        return w.freeze()
    if d.has_new:
        _after_step(d, w, dx, teleported)
        if w.dead:
            return w.freeze()
    end_of_action(d, w)
    return w.freeze()


def apply_climb(d: Level, state, dy):
    """Leiter: eine Zelle hoch/runter, wenn Start- oder Zielzelle Leiter ist."""
    w = W(state)
    if w.dead or w.won:
        return None
    if d.sprouts:
        w.tops = _bamboo_tops(d, w)
    t = (w.player[0], w.player[1] + dy)
    if not d.in_bounds(t):
        return None
    if not (is_ladder(d, w, w.player) or is_ladder(d, w, t)):
        return None
    if w.dark and t in w.dark:
        w.player = t            # Leiter ins Dunkel (2.4)
        _dark_touch(d, w)
        return w.freeze()
    if is_solid(d, w, t):
        return None
    w.player = t
    if walk_kills(d, w, t):
        w.dead = True
        return w.freeze()
    if d.at(t) == "R":
        partner = d.rift_partner(t)
        if partner is not None and not is_solid(d, w, partner) \
                and _obj_at(w, partner) is None:
            w.player = partner
    _enter_cell_effects(d, w)
    if w.dead:
        return w.freeze()
    if d.has_new:
        _after_step(d, w, 0, False)
        if w.dead:
            return w.freeze()
    end_of_action(d, w)
    return w.freeze()


def _enter_cell_effects(d: Level, w: W):
    """Betreten-Effekte: Tintenfass, Tintensauger."""
    cell = w.player
    ch = d.at(cell)
    w.collect_drop(d)
    if ch == "i" and (cell, "i") not in w.used:
        w.used.add((cell, "i"))
    elif ch == "V" and (cell, "V") not in w.used:
        if w.spent >= budget_of(d, w.used):
            w.dead = True  # R2: nichts mehr herzugeben -> Inky loest sich auf
            return
        w.used.add((cell, "V"))
        w.spent += 1


def _roll_boulder(d: Level, w: W, start, dx):
    """Der Brocken rollt in Schubrichtung, bis ihn etwas aufhaelt. Lauf R1, A9:
    Er rollt nur auf Boden. Hat eine Zelle, die er rollend erreicht, keinen
    Boden unter sich (auch die Zelle einer eben zerschlagenen rissigen Wand, und
    die, in die der Stoss ihn schiebt), faellt er dort senkrecht, bis er landet
    oder verschwindet (x/^/~/a/Dunkel/Rand), und bleibt liegen. Boden ist, was
    einen Brocken traegt (drop_object): alles Feste, Inkys Kopf, der Faltboden
    unter seiner eigenen Platte."""
    pos = start
    guard = 0
    w.smashed = False
    while guard < 200:
        guard += 1
        status, rest = drop_object(d, w, pos, "o")
        if status != "rest":
            return
        if w.fell:
            return  # gefallen: Er bleibt liegen, wo er landet (Lauf R1, A9)
        under = (rest[0], rest[1] + 1)
        if d.soft and d.at(under) == "u" and (under, "ug") not in w.used:
            # Lauf T3, A1.3: Der rollende Brocken reisst das Weichpapier, auf das
            # er rollt, und faellt hinein (Lauf R1, A9: und bleibt liegen).
            w.used.discard((under, "ua"))
            w.used.add((under, "ug"))
            _remove_obj(w, rest)
            pos = rest
            continue
        nxt = (rest[0] + dx, rest[1])
        if w.dark and nxt in w.dark:
            _remove_obj(w, rest)    # rollt ins Dunkel und ist weg (2.4)
            return
        if d.has_crack and d.at(nxt) == "%" and (nxt, "cr") not in w.used:
            # Lauf T4, A2.2: Der rollende Brocken zerschlaegt die rissige Wand
            # und rollt in die Luecke und weiter. Je Stoss eine: Eine zweite
            # haelt ihn auf, er bleibt davor liegen.
            if w.smashed:
                return
            w.used.add((nxt, "cr"))
            w.smashed = True
        if not d.in_bounds(nxt) or is_solid(d, w, nxt) or nxt == w.player \
                or _obj_at(w, nxt) is not None:
            return
        _remove_obj(w, rest)
        pos = nxt


def throw_outcome(d: Level, state, t):
    out = _throw_outcome(d, state, t, None)
    return None if out is None else out[:3]


def throw_preview(d: Level, state, t):
    """Wurfvorschau (reine Regelfunktion, gespiegelt in PuzzleRules
    .throw_preview). Lauf R1, A10: Sie rechnet ohne Wind, wie ueberall; wohin
    das Echo wirklich faellt, sagt throw_outcome. Gueltig sind beide fuer
    dieselben Zellen. None = ungueltig, sonst ein dict
      kind    'fill' | 'rest' | 'jam' | 'lost'
      cell    wo die Tinte am Ende liegt (auch nach Froschspruengen)
      entry   Zelle, in der der Wurf ankommt (hier immer das Ziel selbst)
      flings  Froschspruenge des Echos als [(von, nach), ...]
      stroke  nur bei kind 'rest' auf einem Pinselpunkt: die Strichzellen,
              die das Echo ziehen wuerde (auch [] = kein Platz)
      stroke_wet  True, wenn der Strich erst beim Trocknen kommt"""
    flings = []
    out = _throw_at(d, state, t, flings, 0)
    if out is None:
        return None
    kind, cell, entry, probe = out
    res = {"kind": kind, "cell": cell, "entry": entry, "flings": flings}
    if kind == "rest" and d.at(cell) in BRUSH:
        res["stroke"] = stroke_cells(d, probe, cell)
        res["stroke_wet"] = d.wet_on
    return res


def _throw_outcome(d: Level, state, t, flings):
    """Was aus dem Wurf auf `t` wird (siehe _throw_at). Lauf R1, A10: Gueltig
    ist ein Wurf genau dann, wenn er ohne Wind gueltig waere: Sonst verriete
    die Vorschau, die ohne Wind rechnet, die Drift, oder sie widerspraeche der
    Regel. Dann traegt der Wind das Echo eine Zelle weit. Er traegt es nie in
    einen Ausgang und nie auf Inky: Fiele es von der verschobenen Zelle aus in
    einen Ausgang oder auf Inky, weht er nicht, und es faellt gerade (so war
    es schon, wenn die verschobene Zelle selbst nicht frei, ein Ausgang oder
    Inkys Zelle ist)."""
    calm_flings = [] if flings is not None else None
    calm = _throw_at(d, state, t, calm_flings, 0)
    if d.wind != 0 and calm is not None:
        blown_flings = [] if flings is not None else None
        blown = _throw_at(d, state, t, blown_flings, d.wind)
        if blown is not None:
            calm, calm_flings = blown, blown_flings
    if flings is not None:
        flings.extend(calm_flings)
    return calm


def _throw_at(d: Level, state, t, flings, wind):
    """None = ungueltig, sonst ('fill'|'rest'|'jam'|'lost', zelle, entry,
    Probezustand); `wind` verschiebt den Einwurf um so viele Zellen (0: nicht).
    Runde 6: Ein Wurf ohne verfuegbare Tinte ist gueltig und toetet (R2,
    siehe apply_throw); ein Wurf, der nichts hinterlaesst, ist gueltig und
    kostet die Tinte fuer immer ('lost', R3). Ungueltig bleiben nur echte
    Regelgrenzen: Reichweite, Sichtlinie, festes oder besetztes Ziel,
    Ausgang, Platte, eigene Zelle, Punkte-Regel."""
    w = W(state)
    if w.dead or w.won:
        return None
    if not d.in_bounds(t) or t == w.player:
        return None
    ch = cell_at(d, w, t)
    if ch == "j" and (t, "j") not in w.used:
        # Zahnluecke: gueltiges Ziel, obwohl fest
        if manhattan(w.player, t) > d.radius:
            return None
        if not line_of_sight(d, w, w.player, t):
            return None
        return ("jam", t, t, w)
    if is_solid(d, w, t) or _obj_at(w, t) is not None:
        return None
    if is_exit_char(ch):
        return None
    if plate_group(ch) >= 0:
        return None
    if d.has_o and ch not in ("o", "~") and ch not in BRUSH:
        return None  # ein Pinselpunkt ist immer ein Wurfziel, wie ein Ring
    if manhattan(w.player, t) > d.radius:
        return None
    if not line_of_sight(d, w, w.player, t):
        return None
    # Wind: Drift um eine Zelle, wenn frei
    entry = t
    if wind != 0:
        drift = (t[0] + wind, t[1])
        if d.in_bounds(drift) and not is_solid(d, w, drift) \
                and _obj_at(w, drift) is None and not is_exit_char(d.at(drift)) \
                and drift != w.player:
            entry = drift
    ech = cell_at(d, w, entry)
    if ech == "~" and entry not in w.filled:
        return ("fill", entry, entry, w)
    kind = "w" if d.wet_on else "s"
    timer = d.wet_actions + 1 if d.wet_on else 0
    probe = W(state)
    status, rest = drop_object(d, probe, entry, kind, timer, throw_probe=True,
                               flings=flings)
    if status == "fill":
        return ("fill", rest, entry, probe)
    if status == "gone":
        return ("lost", rest, entry, probe)
    if status != "rest":
        return None  # Ausgang beruehrt oder Landung auf dem Player
    return ("rest", rest, entry, probe)


def apply_throw(d: Level, state, t):
    flings = [] if d.frog_uses else None
    out = _throw_outcome(d, state, t, flings)
    if out is None:
        return None
    out = out[:3]
    if (d.end_dark or d.free) and state[9] >= budget_of(d, state[6]):
        # Lauf T2, 2.5: im Abschlussraum wirft Inky sein letztes Stueck nicht.
        # Lauf T5, 1.2: im offenen Blatt (`free`) auch nicht: Dort kann nichts toeten.
        return None
    w = W(state)
    if d.sprouts:
        w.tops = _bamboo_tops(d, w)
    kind, cell, entry = out
    w.act = "t"
    dissolve = w.spent >= budget_of(d, w.used)
    w.spent += 1
    if kind == "jam":
        w.used.add((cell, "j"))
    elif kind == "fill":
        w.filled.add(cell)
    elif kind == "rest":
        okind = "w" if d.wet_on else "s"
        timer = d.wet_actions + 1 if d.wet_on else 0
        drop_object(d, w, entry, okind, timer)
    # kind == "lost": nichts bleibt, die Tinte ist fuer immer verbraucht
    if flings and kind in ("fill", "lost"):
        # Lauf T4 B: Ein Wurf, der in Wasser/Sand endet oder verloren geht, wird
        # nicht noch einmal fallen gelassen; seine Froschwuerfe aus der Probe
        # zaehlen hier fuer ihren Frosch (ein Huepfer hat von == nach).
        for (a, b) in flings:
            if a != b:
                _frog_count(d, w, (a[0], a[1] + 1))
    if d.has_brush:
        _strokes_update(d, w)   # trockenes Echo auf einem Pinselpunkt: Strich sofort
    if dissolve:
        w.dead = True  # R2: das letzte Stueck geworfen
        return w.freeze()
    end_of_action(d, w)
    return w.freeze()


def can_suck(d: Level, state, t):
    w = W(state)
    if w.dead or w.won:
        return False
    if t not in w.statues and t not in w.wet:
        return False
    if (t, OLD) in w.used:
        return False  # Lauf T5: ein altes Echo laesst sich nicht zurueckholen
    if d.at(t) in "tv":
        return False  # Klebestreifen: festgeklebt; Loeschblatt: gebunden
    if manhattan(w.player, t) > d.radius:
        return False
    return line_of_sight(d, w, w.player, t)


def apply_suck(d: Level, state, t):
    if not can_suck(d, state, t):
        return None
    w = W(state)
    if d.sprouts:
        w.tops = _bamboo_tops(d, w)
    _remove_obj(w, t)
    w.spent -= 1
    if d.has_brush:
        _strokes_update(d, w)   # Pinsel-Echo zurueckgeholt: der Strich ist sofort weg
    end_of_action(d, w)
    return w.freeze()


# ---------------------------------------------------------------- Suche

def successors(d: Level, state, budget_cap=None):
    """Alle (aktion, folgezustand). aktion:
    ('m',dx) | ('c',dy) | ('t',cell) | ('s',cell).
    budget_cap deckelt den PEAK-Verbrauch (par-Suche): Folgezustaende mit
    spent > cap werden verworfen — auch wenn der Tintensauger sie erzeugt."""
    out = []
    cap = budget_cap if budget_cap is not None else 10**9

    def keep(action, nxt):
        if nxt is not None and not nxt[10] and nxt[9] <= cap:
            out.append((action, nxt))

    for dx in (-1, 1):
        keep(("m", dx), apply_move(d, state, dx))
    for dy in (-1, 1):
        keep(("c", dy), apply_climb(d, state, dy))
    statues, wet, spent = state[1], state[2], state[9]
    if spent < cap:
        for r in range(d.rows):
            for c in range(d.cols):
                keep(("t", (c, r)), apply_throw(d, state, (c, r)))
    for t in list(statues) + [cell for (cell, _tm) in wet]:
        keep(("s", t), apply_suck(d, state, t))
    return out


def all_actions(d: Level, state):
    """ALLE gueltigen Aktionen mit Folgezustand, auch die toedlichen
    (Runde 6: fuer den Paritaetscheck und check_challenge)."""
    out = []
    if state[10] or state[11]:
        return out
    for dx in (-1, 1):
        nxt = apply_move(d, state, dx)
        if nxt is not None:
            out.append((("m", dx), nxt))
    for dy in (-1, 1):
        nxt = apply_climb(d, state, dy)
        if nxt is not None:
            out.append((("c", dy), nxt))
    for r in range(d.rows):
        for c in range(d.cols):
            nxt = apply_throw(d, state, (c, r))
            if nxt is not None:
                out.append((("t", (c, r)), nxt))
    statues, wet = state[1], state[2]
    for t in sorted(statues, key=lambda p: (p[1], p[0])) \
            + sorted((cell for (cell, _tm) in wet), key=lambda p: (p[1], p[0])):
        nxt = apply_suck(d, state, t)
        if nxt is not None:
            out.append((("s", t), nxt))
    return out


def start_state(d: Level):
    w = W(initial_state(d))
    w.collect_drop(d)
    settle(d, w)
    if not w.dead and at_exit(d, w.player):
        w.won = True
    return w.freeze()


# ---------------------------------------------------------------- Ziele
#
# Ein gewonnener Zustand (won) ist immer terminal. Welche Siege als Loesung
# ZAEHLEN, bestimmt das Ziel: Der normale Ausgang 'E' definiert par, Laenge
# und alle Metriken; 'X' und der Tropfen haben eigene Suchen.

def goal_main(d, state):
    """Raum ueber den normalen Ausgang 'E' beendet."""
    return state[11] and (d.end_dark or state[0] == d.exit_cell)


def goal_secret(d, state):
    """Raum ueber den geheimen Ausgang 'X' beendet."""
    return state[11] and state[0] == d.secret_cell


def goal_drop(d, state):
    """Raum ueber 'E' beendet UND den Tropfen eingesammelt. Bewusst nur
    'E': drop_extra vergleicht mit der Minimalloesung ueber 'E'. Im Spiel
    zaehlt ein Tropfen auch dann, wenn man ueber 'X' geht."""
    return state[11] and state[12] and state[0] == d.exit_cell


def bfs(d: Level, budget, max_states=400_000, collect=True, goal=goal_main):
    start = start_state(d)
    if start[10]:
        return None, {}, 0
    if start[11]:
        if goal(d, start):
            return 0, {key_of(start): 0}, 1
        return None, {}, 1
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
            if nxt[11]:
                if best is None and goal(d, nxt):
                    best = dcur + 1
                continue
            k = key_of(nxt)
            if k not in dist:
                dist[k] = dcur + 1
                q.append(nxt)
    return best, (dist if collect else {}), len(dist)


def count_min_solutions(d: Level, budget, length, dist, cap=4,
                        max_visits=200_000, goal=goal_main):
    """Zahl der verschiedenen Endlagen (Statuen, Nasses, Gefuelltes; mit Glut
    oder rissiger Wand auch Geloeschtes, Ausgebranntes, Zerschlagenes) unter allen
    Loesungen der Laenge `length`, hoechstens `cap`. Die Endlage haengt nur vom
    Zustand ab, nicht vom Weg dorthin: Jeder Zustand wird einmal besucht."""
    start = start_state(d)
    signatures = set()
    seen = set()
    visits = 0

    def dfs(state, depth):
        nonlocal visits
        if len(signatures) >= cap or visits > max_visits:
            return
        visits += 1
        for _action, nxt in successors(d, state, budget):
            if nxt[11]:
                if depth + 1 == length and goal(d, nxt):
                    sig = (nxt[1], nxt[2], nxt[3])
                    if d.has_ember or d.has_crack:
                        # Lauf T3: welche Glut geloescht oder ausgebrannt und
                        # welche rissige Wand zerschlagen ist, gehoert zur Endlage.
                        sig += (frozenset(m for m in nxt[6]
                                          if m[1] in ("gc", "gb", "cr")),)
                    signatures.add(sig)
                    if len(signatures) >= cap:
                        return
                continue
            if depth + 1 >= length:
                continue
            k = key_of(nxt)
            if k not in seen and dist.get(k) == depth + 1:
                seen.add(k)
                dfs(nxt, depth + 1)

    dfs(start, 0)
    return len(signatures)


def trace_solution(d: Level, budget, goal=goal_main):
    start = start_state(d)
    if start[10]:
        return None
    if start[11]:
        return [] if goal(d, start) else None
    dist = {key_of(start): (0, None, None)}
    q = deque([start])
    while q:
        state = q.popleft()
        dcur = dist[key_of(state)][0]
        for action, nxt in successors(d, state, budget):
            if nxt[11]:
                if not goal(d, nxt):
                    continue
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


# ---------------------------------------------------------------- Metriken

def metrics(d: Level, budget, length, dist, states):
    """depth/states/branch/slack fuer den Difficulty-Score (D4)."""
    start = start_state(d)
    # branch: durchschnittliche Zahl gueltiger Aktionen ueber eine Stichprobe
    sample = 0
    branch_sum = 0
    seen = {key_of(start)}
    q = deque([start])
    while q and sample < 400:
        state = q.popleft()
        succ = successors(d, state, budget)
        branch_sum += len(succ)
        sample += 1
        for _a, nxt in succ:
            if nxt[11]:
                continue
            k = key_of(nxt)
            if k not in seen:
                seen.add(k)
                q.append(nxt)
    branch = branch_sum / max(1, sample)
    # slack: wie viele Aktionen beliebig, ohne Loesbarkeit zu verlieren
    slack = 0
    frontier = [start]
    while slack < 5:
        nxt_frontier = []
        ok = True
        for state in frontier:
            for _a, nxt in successors(d, state, budget):
                if nxt[11]:
                    continue
                if not _solvable_from(d, nxt, budget):
                    ok = False
                    break
                nxt_frontier.append(nxt)
            if not ok:
                break
        if not ok or not nxt_frontier:
            break
        slack += 1
        # Stichprobe deckeln, sonst explodiert die Front
        frontier = nxt_frontier[:60]
    return {"depth": length, "states": states, "branch": round(branch, 2),
            "slack": slack}


def _alive_map(d: Level, budget, goal, max_states=120_000):
    """Schluessel -> loesbar? fuer ALLE vom Start erreichbaren Zustaende beim
    Budget, einmal je Raum gerechnet (rueckwaerts vom Ziel). Nur eine
    Beschleunigung von _solvable_from: dieselbe Antwort, statt einer Suche je
    Frage. None, wenn der Zustandsraum zu gross ist."""
    slot = (budget, goal)
    if slot in d._alive:
        return d._alive[slot]
    start = start_state(d)
    index = {key_of(start): 0}
    back = [[]]
    todo = []
    q = deque([start])
    if start[10] or start[11]:
        d._alive[slot] = None
        return None
    while q:
        if len(index) > max_states:
            d._alive[slot] = None
            return None
        cur = q.popleft()
        ci = index[key_of(cur)]
        for _a, nxt in successors(d, cur, budget):
            if nxt[11]:
                if goal(d, nxt):
                    todo.append(ci)
                continue
            k = key_of(nxt)
            j = index.get(k)
            if j is None:
                j = len(back)
                index[k] = j
                back.append([])
                q.append(nxt)
            back[j].append(ci)
    alive = [False] * len(back)
    for c in todo:
        alive[c] = True
    while todo:
        for p in back[todo.pop()]:
            if not alive[p]:
                alive[p] = True
                todo.append(p)
    d._alive[slot] = {k: alive[i] for (k, i) in index.items()}
    return d._alive[slot]


def _solvable_from(d: Level, state, budget, max_states=120_000,
                   goal=goal_main):
    if state[11]:
        return goal(d, state)
    known = _alive_map(d, budget, goal)
    if known is not None:
        hit = known.get(key_of(state))
        if hit is not None:
            return hit
    dist = {key_of(state)}
    q = deque([state])
    while q:
        if len(dist) > max_states:
            return True  # zu gross zum Widerlegen -> optimistisch
        cur = q.popleft()
        for _a, nxt in successors(d, cur, budget):
            if nxt[11]:
                if goal(d, nxt):
                    return True
                continue
            k = key_of(nxt)
            if k not in dist:
                dist.add(k)
                q.append(nxt)
    return False


def check_trap(d: Level, budget):
    """Mindfuck-Check: der naheliegende erste Zug (Header trap) macht das
    Level unloesbar oder kostet mindestens zwei Rettungs-Aktionen."""
    if d.trap is None:
        return None
    start = start_state(d)
    t = d.trap
    cand = None if d.trap_step else apply_throw(d, start, t)
    if cand is None:
        # Trap kann auch ein Lauf-/Kletterziel sein: bester Zug dorthin
        # der Schritt in Richtung der Zelle (auch wenn Inky danach faellt)
        step = (t[0] > start[0][0]) - (t[0] < start[0][0])
        # apply_move statt successors: Der Schritt darf toeten (Runde 6).
        for dx in (-1, 1):
            nxt = apply_move(d, start, dx)
            if nxt is not None and (nxt[0] == t or (d.trap_step and dx == step)):
                cand = nxt
                break
    if cand is None:
        return False
    if cand[10]:
        return True  # der Irrweg-Zug toetet
    if not _solvable_from(d, cand, budget):
        return True
    base_len, _dist, _n = bfs(d, budget, collect=False)
    trap_len = _shortest_from(d, cand, budget)
    return trap_len is not None and base_len is not None \
        and trap_len >= base_len + 1  # 1 Trap-Zug + >=2 Umweg


def _shortest_from(d: Level, state, budget, max_states=200_000,
                   goal=goal_main):
    dist = {key_of(state): 0}
    q = deque([state])
    while q:
        if len(dist) > max_states:
            return None
        cur = q.popleft()
        dc = dist[key_of(cur)]
        for _a, nxt in successors(d, cur, budget):
            if nxt[11]:
                if goal(d, nxt):
                    return dc + 1
                continue
            k = key_of(nxt)
            if k not in dist:
                dist[k] = dc + 1
                q.append(nxt)
    return None


# ---------------------------------------------------------------- CLI

def solve(path: str, with_metrics=False) -> dict:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    level_id = path.replace("\\", "/").rsplit("/", 1)[-1].rsplit(".", 1)[0]
    d = parse(text, level_id)
    result = {
        "id": d.id, "name": d.name, "par_header": d.par, "ink": d.ink,
        "end_dark": d.end_dark, "free": d.free,
        "radius": d.radius, "error": d.error, "solvable": False,
        "par_solver": None, "shortest": None, "min_solutions": None,
        "no_echo_solvable": None, "trap_ok": None,
        "has_drop": d.drop_cell[0] >= 0, "drop_reachable": None,
        "drop_extra": None, "drop_why": None, "drop_par": None, "drop_len": None,
        "has_secret": d.secret_cell[0] >= 0, "secret_reachable": None,
        "secret_par": None, "secret_len": None, "ink_max": d.ink,
    }
    if d.error:
        return result
    # Tintenfaesser 'i' heben das Budget ueber ink hinaus: der Peak (und damit
    # par) kann bis ink + Zahl der Faesser reichen.
    ink_max = d.ink + sum(row.count("i") for row in d.lines)
    result["ink_max"] = ink_max
    for budget in range(0, ink_max + 1):
        length, dist, states = bfs(d, budget)
        if budget == 0:
            result["no_echo_solvable"] = length is not None
        if length is not None:
            result["solvable"] = True
            result["par_solver"] = budget
            result["shortest"] = length
            result["min_solutions"] = count_min_solutions(d, budget, length, dist)
            if d.trap is not None:
                result["trap_ok"] = check_trap(d, budget)
            if with_metrics:
                result.update(metrics(d, budget, length, dist, states))
            break
    if result["solvable"]:
        _solve_extras(d, result)
    return result


def placement_sets(d: Level, budget, length, goal, cap=400, max_visits=300_000):
    """Fuer ALLE Loesungen der Laenge `length` (Budget `budget`): die Menge der
    Zellen, an denen im Lauf der Loesung Tinte abgelegt wurde (Ruhezelle
    jedes Wurfs, auch gefuellte Pfuetzen und Luecken). Rueckgabe: Menge von
    frozensets; None, wenn die Aufzaehlung abgebrochen wurde."""
    _best, dist, _n = bfs(d, budget, collect=True, goal=goal)
    start = start_state(d)
    if start[11]:
        return {frozenset()} if goal(d, start) else set()
    # Lauf T2: Die Suche laeuft ueber gleiche Zustaende zusammengefasst. Je
    # Zustand (Schluessel, Tiefe) wird einmal berechnet, welche Mengen von
    # Ablagezellen AB HIER bis zum Ziel moeglich sind. Vorher lief die Suche
    # jeden kuerzesten Weg einzeln ab; im Regen sind das sehr viele.
    memo = {}
    aborted = False
    visits = 0

    def tails(state, depth):
        nonlocal aborted, visits
        k = key_of(state)
        got = memo.get(k)
        if got is not None:
            return got
        visits += 1
        out_sets = set()
        if visits > max_visits:
            aborted = True
        if not aborted:
            for action, nxt in successors(d, state, budget):
                cell = None
                if action[0] == "t":
                    out = throw_outcome(d, state, action[1])
                    if out is not None:
                        cell = out[1]
                if nxt[11]:
                    if depth + 1 == length and goal(d, nxt):
                        out_sets.add(frozenset() if cell is None else frozenset((cell,)))
                    continue
                if depth + 1 >= length:
                    continue
                if dist.get(key_of(nxt)) == depth + 1:
                    for t in tails(nxt, depth + 1):
                        out_sets.add(t if cell is None else t | {cell})
                    if len(out_sets) > cap:
                        aborted = True
                if aborted:
                    break
        memo[k] = out_sets
        return out_sets

    found = tails(start, 0)
    return None if aborted else found


def _solve_extras(d: Level, result: dict) -> None:
    """Tropfen '*' und geheimer Ausgang 'X' (Runde 4, E1; verschaerft Runde 5).

    drop_reachable: es gibt mit dem ink des Raums eine Loesung, die den
      Tropfen einsammelt.
    drop_extra (Runde 5, B2): Der Tropfen ist nur dann verdient, wenn seine
      kuerzeste Loesung MEHR ECHOS braucht als die Hauptloesung
      (drop_par > par) ODER Tinte AN ANDEREN STELLEN ablegt als jede
      minimale Hauptloesung. Zusaetzliche Schritte allein zaehlen nicht:
      ein Umweg ist kein Fund.
    drop_why: 'echos' | 'stellen' | 'umweg' — der Grund fuer drop_extra.
    secret_reachable: es gibt mit dem ink des Raums eine Loesung ueber 'X'.
    """
    par, shortest = result["par_solver"], result["shortest"]
    ink_max = result["ink_max"]
    if result["has_drop"]:
        result["drop_reachable"] = False
        for budget in range(0, ink_max + 1):
            length, _dist, _n = bfs(d, budget, collect=False, goal=goal_drop)
            if length is None:
                continue
            result["drop_reachable"] = True
            result["drop_par"] = budget
            result["drop_len"] = length
            if budget > par:
                result["drop_extra"] = True
                result["drop_why"] = "echos"
            else:
                main_sets = placement_sets(d, par, shortest, goal_main)
                drop_sets = placement_sets(d, budget, length, goal_drop)
                differs = (main_sets is not None and drop_sets is not None
                           and bool(drop_sets)
                           and all(ds not in main_sets for ds in drop_sets))
                result["drop_extra"] = differs
                result["drop_why"] = "stellen" if differs else "umweg"
            break
    if result["has_secret"]:
        result["secret_reachable"] = False
        for budget in range(0, ink_max + 1):
            length, _dist, _n = bfs(d, budget, collect=False, goal=goal_secret)
            if length is None:
                continue
            result["secret_reachable"] = True
            result["secret_par"] = budget
            result["secret_len"] = length
            break


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    as_json = "--json" in sys.argv
    if not args:
        print(__doc__)
        sys.exit(2)
    r = solve(args[0], with_metrics="--metrics" in sys.argv)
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
            extra = ""
            if r.get("trap_ok") is not None:
                extra = f"  trap={'OK' if r['trap_ok'] else 'VERFEHLT'}"
            print(f"{r['id']}: loesbar  par={r['par_solver']} (Header {r['par_header']})  "
                  f"ink={r['ink']}  kuerzeste Loesung={r['shortest']} Aktionen  "
                  f"Minimalloesungen={r['min_solutions']}"
                  f"{'+' if r['min_solutions'] >= 4 else ''}  "
                  f"ohne Echos loesbar={r['no_echo_solvable']}{extra}")
            if r["has_drop"]:
                print(f"    Tropfen: erreichbar={r['drop_reachable']}  "
                      f"par={r['drop_par']}  Laenge={r['drop_len']}  "
                      f"extra={r['drop_extra']}")
            if r["has_secret"]:
                print(f"    Geheimer Ausgang: erreichbar={r['secret_reachable']}  "
                      f"par={r['secret_par']}  Laenge={r['secret_len']}")
    sys.exit(0)


if __name__ == "__main__":
    main()
