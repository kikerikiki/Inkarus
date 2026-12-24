#!/usr/bin/env python3
"""Qualitaetsregeln fuer Raeume, Level und Welten (Runde 4, F2 bis F5).

Diese Regeln sind Tests, keine Empfehlungen. Gruen heisst nur: kein Raum
verstoesst gegen sie. Ob ein Raum GUT ist, sagt dieser Test nicht.

Pro Raum
  R1  parst, loesbar, par im Header == Solver, ink in {par, par+1}
  R2  Minimalloesung 4 bis 16 Aktionen (seit Runde 6, Phase 3)
  R3  hoechstens 3 unterschiedliche Minimalloesungen
  R4  ohne Echos nicht loesbar (ausser Welt 1, Level 1 Raum 1 und 3, und
      Level 2). Lauf R1, A2: Level 1 Raum 2 braucht ein Echo
Pro Level
  L1  Raumzahl: normal 3, boss 5, bonus 3; jede Ideenzeile ist gesetzt
  L2  genau ein Tintentropfen, erreichbar (drop_reachable) und nicht auf dem
      Weg (drop_extra)
Pro Welt
  W1  11 normale Level, 1 Abschlusslevel, 1 Bonuslevel = 41 Raeume
  W2  genau ein geheimer Ausgang, in einem normalen Level, erreichbar
  G5  (Lauf D) Bonuslevel nur mit Mechaniken, die bis zum oeffnenden Level
      erklaert sind; die Header-Umkehrung (falt_verkehrt) ist erlaubt
  G6  (Lauf D) geheimer Ausgang: secret_par > par, oder gleiches par und
      laengerer Weg
  W3  Ideenzeilen eindeutig
  W4  (entfallen mit Runde 6, Phase 4: Die Zielwerte der Regie verlangen
      ink == par, also das Gegenteil von "selten slack 0")
  W5  kein Mechanik-Set oefter als 4-mal (rooms_lib.technique_set)
  W6  (neu gefasst, Runde 6, Phase 4) Gemessen wird nicht mehr der alte
      Score, sondern das GEWICHT eines Levels: der Median der Zustaende ohne
      Tropfen seiner Raeume, Lehrraeume ausgenommen (challenge.json, die
      Kennzahl, an der die Zielwerte der Regie haengen).
      W6  WARNUNG (seit Lauf F, 1.4; vorher FEHLER): Der Median der Zustaende
          aller Raeume steigt von Welt zu Welt. Kein Raum wird nur dafuer
          angefasst.
      W6d WARNUNG: Innerhalb einer Welt faellt das mittlere Gewicht der
          Level 1-4, 5-8, 9-12 nicht.
      A1, A2 und die Vergleiche in A3 rechnen ebenfalls mit dem Gewicht
      (A3: Zustaende des Raums). Sie bleiben WARNUNG, solange die drei
      Abschlusslevel sie verfehlen (Bericht R6_phase4.md, Frage an die Regie).
      Seit Lauf C rechnen A2 und A3 mit den Zustaenden bei par-Tinte
      (`states_par` aus challenge.json), nicht bei der Tinte des Raums.
Ueber alles
  G1  keine Duplikate: zwei Raeume mit weniger als 15 % abweichenden Zellen
      (auch gespiegelt) sind eines zu viel
  G2  jede Mechanik wird isoliert eingefuehrt: der erste Raum, in dem sie
      vorkommt, enthaelt keine andere Mechanik
  G3  (entfallen mit Runde 5)
Tutorial und Form (Nachtrag Runde 4)
  T1  Erklaerkarten existieren in game/data/notes.json, hoechstens 12 Woerter
      (seit Lauf A: PLAN.md 5.4 erlaubt zwoelf)
  T2  (Runde 6) Im Einfuehrungsraum einer Gefahr ist der Tod angesagt und
      echt: Der Raum traegt die Karte der Gefahr, und man KANN dort an ihr
      sterben (danach kommt die Karte wieder). Die alte Regel "keine
      Sackgasse im Einfuehrungsraum" ist entfallen.
  I1  (Runde 6, Phase 4) Ein vom Irrweg her gebautes Level nennt fuer JEDEN
      Raum im Manifest irrweg, gedanke, strafe und art; art ist eine aus ARTEN
  I2  innerhalb eines Levels kommt keine Irrweg-Art zweimal vor (nie derselbe
      Reflex zweimal)
  I3  keine Irrweg-Art oefter als 8-mal pro Welt
  I4  jedes Level ausser Welt 1, Level 1 bis 3 ist vom Irrweg her gebaut
      (seit dem Ende von Phase 4 FEHLER)
  D1  jede toedliche Mechanik in einem Raum hat eine eigene Todes-Animation
      (level_animator.gd, DEATH_OWN); die Sperrzone hat keine und darf deshalb
      in keinem Raum stehen. Der Tintenfresser steht seit Lauf R1 in Welt 1,
      dort verblasst Inky bei jedem Tod ("fade").
      Die Schere von Welt 3 IST die Lichtfalle 'L' (Todesart "light"): Sie
      bleibt gesperrt, bis A3 ihr die Animation gibt und "light" in DEATH_OWN
      eintraegt. Schiff 'b' und Koi 'C' stehen in Wasser (Todesart "puddle").
  T3  jede Mechanik hat dort, wo sie zuerst vorkommt, ihre Erklaerkarte; der
      erste Tropfen ebenso; die Grundlagen stehen in Welt 1, Level 1 bis 3
  F1  (Lauf D, 1.3) Frosch fliegt nicht durch Waende: Bei jedem Frosch, der in
      der Loesung (auch Tropfen- und Geheim-Loesung) oder im Fallen-Zug
      (Header `trap`) wirft, ist die Zelle (P.x+2fd, P.y) in diesem Moment
      nicht fest (P = Zelle ueber dem Frosch, fd seine Richtung). Gemessen an
      den Loesungen, die der Solver ausgibt (je eine), und am ersten Zug der
      Falle, nicht an allen Minimalloesungen und nicht am Weg nach der Falle.
      Lauf F, 1.3: F1 gilt nur fuer Fluege, die die zweite Bahnzelle
      erreichen (kurze Fluege und Huepfer duerfen an einer Wand enden).
  F2  (Lauf F, 3.2) In einem Raum mit `fold: inverse` liegt keine Platte auf
      einem Faltboden ihrer eigenen Gruppe (sonst faellt, wer die Platte
      betritt, in derselben Aktion durch den Boden, den sie oeffnet).
  L3  (Lauf T4 B) Raumkopf `fold_of: w01_LL_RR`: der nachgefaltete Raum. Gleicher
      Grundriss heisst: gleiche Groesse; jede Wand `#` des Welt-1-Raums ist Wand
      oder Faltboden `U`/`W`; keine neue Wand; ausser Faltboden, Platte, Tuer,
      Start, Ausgang und Tropfen aendern sich hoechstens FOLD_OF_FREE Zellen.
      Der Raum braucht Faltboden auf altem Boden und eine Platte seiner Gruppe.
      Nur in Welt 3. WARNUNG, wenn er nicht der erste Raum seines Levels ist
      oder sein Vorbild nicht aus Level 1 bis 4 stammt. Gegen das Vorbild gilt
      G1 nicht.
  L4  (Lauf T4 B) `frog_mood` in Welt 3: steigt ueber die Welt (Level, dann
      Raum) und faellt nie (FEHLER). Jeder Raum mit Frosch hat ihn (bis die
      Raum-Bauer von T4 fertig sind WARNUNG, siehe MOOD_MISSING_IS_ERROR).
      Ausserhalb von Welt 3 kein `frog_mood`.
  L5  (Lauf T4 B) `frog_uses` nur im Abschlusslevel (type boss) von Welt 3.
  L6  (Lauf T4 B) `skin: n`: n in 1..5, nicht die eigene Welt, nicht zusammen
      mit `look`.
  L7  (Lauf T4 B) Leere Stelle `_`: darunter liegt fester Boden (der Fleck
      liegt auf ihm).
  F1-F6 (Lauf T5, 1.2) Der letzte Raum, Raumkopf `free: true` (das offene Blatt):
      Statt R3 (Eindeutigkeit) gilt fuer ihn:
      F1  loesbar und mindestens FREE_MIN_IMAGES verschiedene Strichbilder beim
          Sieg (solver.stroke_images: Strichbild = Menge der Striche (Startzelle,
          Richtung, Laenge, Art); gesucht wird im ganzen Zustandsraum bei der
          Tinte des Raums, nicht nur unter den kuerzesten Loesungen)
      F2  keine Loesung ohne Strich (verlangt die vollstaendige Suche; bricht sie
          bei FREE_MAX_STATES ab, ist das ein Fehler)
      F3  keine toedliche Zelle (FREE_LETHAL), kein Regen, kein Dunkel, und kein
          erreichbarer toedlicher Zug
      F4  kein Tropfen, kein geheimer Ausgang
      F5  ink > par (mehr Tinte als noetig) statt ink in {par, par+1}
      F6  `free` nur im letzten Raum des Abschlusslevels der letzten Welt
          (w05_12, Raum 5); jeder andere Raum damit ist ein Fehler
      Er zaehlt nicht ins Gewicht seines Levels (W6, W6d, A1, A2) und nicht in
      die Finalregeln A3 (Median, schwerster Raum, slack 0); A4 (Lampe) gilt
      nicht fuer ihn.
  S1  zwei Raeume hintereinander haben nicht dieselbe Silhouette
  S2  keine zwei Raeume einer Welt haben dieselbe Form

Unvollstaendige Welten (Lauf A; seit T1.0 fuenf Welten, Welt 4 im Bau)
  Die Welten in levels.WORLDS_IN_PROGRESS duerfen Luecken haben, solange sie
  im Bau sind: W1, W2, die Kurvenregeln (W6, W6d, A1) und die Regeln des
  Finales (A2 bis A4, sie gelten dem Abschlusslevel der LETZTEN Welt) werden
  fuer sie nicht erzwungen, sondern als "HINWEIS Welt N unvollstaendig"
  gemeldet. Alle Regeln pro Raum und pro Level gelten dort trotzdem. Jede
  andere Welt wird ohne Abstriche geprueft. Sobald eine Welt ihre 13 Level
  hat, gelten fuer sie von selbst wieder alle Regeln.

Aufruf: python tools/solver/check_rooms.py [--report] [--partial]
  --report   Tabelle aller Raeume
  --partial  Welt-Vollstaendigkeit (W1, W2) und G3 fuer KEINE Welt erzwingen
             — fuer die Arbeit an einer unfertigen Welt. Nie fuer die Abnahme.
"""

from __future__ import annotations

import os
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402
import solver  # noqa: E402

ROOM_COUNT = {"normal": 3, "boss": 5, "bonus": 3}
# Lauf N15 E: Das Bonuslevel von Welt 5 hat fuenf Raeume, Welt 5 damit 43.
BONUS_ROOMS_BY_WORLD = {5: 5}
WORLD_ROOMS_BY_WORLD = {5: 43}
# Lauf T4 B, L3: Zellen eines nachgefalteten Raums, die sich ausser zu Faltboden,
# Platte, Tuer, Start, Ausgang, Tropfen aendern duerfen (Echo-Ausstattung,
# kleine Umbauten), und die Zeichen, die frei wechseln.
FOLD_OF_FREE = 4
FOLD_OF_KIT = set("UWPQDFSEX*")
# Lauf T4 B, L4: Solange die Raum-Bauer die Welt-3-Raeume mit Frosch noch nicht
# mit `frog_mood` versehen haben, ist ein fehlender Kopf nur eine Warnung.
MOOD_MISSING_IS_ERROR = True
MAX_SLACK0 = 0.20
# Lauf T5, 1.2: der letzte Raum (`free: true`)
FREE_MIN_IMAGES = 5
FREE_MAX_STATES = 300_000
FREE_LETHAL = "~x^zfLVkbCdg"
MAX_SET_USES = 4
DUP_THRESHOLD = 0.15
WORLD_STEP = 4.0
# Silhouette (Wand gegen Nicht-Wand, ueber jede Lage und gespiegelt): Zwei
# Raeume hintereinander muessen sich klar unterscheiden, zwei beliebige einer
# Welt duerfen nicht dieselbe Form haben.
CONSECUTIVE_SILHOUETTE = 0.40
WORLD_SILHOUETTE = 0.20
BASICS = ["laufen", "fallen", "werfen", "steigen", "saugen", "budget", "undo",
          "tropfen", "sterne"]
NOTE_OF_MECHANIC = {
    "platte": "platte", "tuer": "platte", "pfuetze": "pfuetze", "radierer": "radierer",
    "leiter": "leiter", "block": "block", "punkte": "punkte", "rift": "riss",
    "notiz": "notiz", "fass": "fass", "fresser": "fresser",
    "sand": "sand", "boulder": "boulder", "spikes": "spikes", "wind": "wind",
    "waage": "waage", "nass": "nass", "lampe": "lampe", "papier": "papier",
    "presse": "presse", "kaffee": "kaffee", "zahnrad": "zahnrad",
    "zahnluecke": "zahnluecke", "sperrzone": "sperrzone", "sauger": "sauger",
    # Welt 3 und 5 (PLAN.md 5.4; das Tuschebild war bis T1.0 Welt 4). Die Technik-Karten schiff_stopp,
    # frosch_wurf, pinsel_weg und pinsel_nass haengen an keinem Zellzeichen.
    "faltboden": "faltboden", "schiff": "schiff", "frosch": "frosch",
    "lichtfalle": "schere", "pinsel": "pinsel", "pinsel_hoch": "pinsel_hoch",
    "koi": "koi", "bambus": "bambus",
    # Lauf D, 3.5: die Header-Umkehrung hat ihre eigene Karte
    "falt_verkehrt": "falt_verkehrt",
    # Welt 4 (Regen), Lauf T1
    "regen": "regen", "weichpapier": "weichpapier", "wolke": "wolke",
    "loeschblatt": "loeschblatt", "dunkel": "dunkel",
    # Lauf T2
    "haken": "haken",
    # Lauf T3: Welt 2 als Wut
    "glut": "glut", "risswand": "risswand",
    # Lauf T5
    "altes_echo": "altes_echo",
}
NOTES_JSON = os.path.join(levels.ROOT, "game", "data", "notes.json")
MAX_NOTE_WORDS = 12
NOTE_IDS = set()
# Karten, die eine Gefahr einfuehren: In ihrem Raum muss man sterben koennen.
HAZARD_NOTES = {"pfuetze", "radierer", "spikes", "presse", "fresser",
                "sperrzone", "letztes", "schere", "regen", "wolke", "dunkel", "glut"}
# Todesart je Zellzeichen (puzzle_rules.gd, cause_at). Fuer D1.
CAUSE_OF_CHAR = {"~": "puddle", "x": "eraser", "^": "spikes", "z": "press",
                 "f": "zone", "k": "eater", "L": "light", "V": "dissolve",
                 "b": "puddle", "C": "puddle", "d": "dark", "g": "ember"}


def death_own() -> set:
    """Todesarten mit eigener Animation, direkt aus dem Animator gelesen."""
    import re
    src = open(os.path.join(levels.ROOT, "game", "scripts", "puzzle",
                            "level_animator.gd"), encoding="utf-8").read()
    m = re.search(r"const DEATH_OWN := \[([^\]]*)\]", src)
    return set(re.findall(r'"(\w+)"', m.group(1))) if m else set()


def end_dark_problems(text: str, rid: str) -> list:
    """Lauf T2, 2.5: Pruefungen E1 bis E3 fuer den Abschlussraum `end: dark`.
    E1: Jede Zelle, die Inky erreichen kann, erreicht auch die Dunkelheit.
    E2: In keinem erreichbaren Zustand ist Inky ohne moeglichen Zug.
    E3: Kein erreichbarer Zustand ist tot."""
    import solver
    d = solver.parse(text, rid)
    out = []
    start = solver.start_state(d)
    seen = {start}
    todo = [start]
    cells = {start[0]}
    stuck = dead = 0
    while todo:
        s = todo.pop()
        if s[11]:
            continue
        succ = solver.all_actions(d, s)   # auch Wuerfe ueber das Budget
        if not succ:
            stuck += 1
        for _a, n in succ:
            if n[10]:
                dead += 1
                continue
            cells.add(n[0])
            if n not in seen:
                seen.add(n)
                todo.append(n)
        if len(seen) > 400_000:
            out.append("E Zustandsraum ueber 400000, Pruefung abgebrochen")
            break
    dark = set(d.start_dark)
    flood = list(dark)
    while flood:
        x, y = flood.pop()
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if d.in_bounds(n) and n not in dark and d.at(n) not in "#h":
                dark.add(n)
                flood.append(n)
    miss = sorted(cells - dark)
    if miss:
        out.append(f"E1 die Dunkelheit erreicht {len(miss)} Zellen nicht, die Inky erreicht: {miss[:6]}")
    if stuck:
        out.append(f"E2 {stuck} erreichbare Zustaende ohne moeglichen Zug")
    if dead:
        out.append(f"E3 {dead} toedliche Zuege")
    return out


def free_room_problems(text: str, rid: str, max_states: int = FREE_MAX_STATES) -> list:
    """Lauf T5, 1.2: Pruefungen F1 bis F4 fuer den letzten Raum (`free: true`).
    Rueckgabe: Liste der Befunde (leer = gut)."""
    d = solver.parse(text, rid)
    if d.error:
        return [f"F parst nicht: {d.error}"]
    out = []
    grid = rooms_lib.grid_of(text)
    bad = sorted({ch for row in grid for ch in row if ch in FREE_LETHAL})
    if bad:
        out.append(f"F3 toedliche Zellen im Raum: {bad}")
    if d.rain or d.dark_k or d.end_dark:
        out.append("F3 Regen oder Dunkel im Raum")
    if d.drop_cell[0] >= 0 or d.secret_cell[0] >= 0:
        out.append("F4 Tropfen oder geheimer Ausgang im letzten Raum")
    res = solver.stroke_images(d, max_states=max_states, deadly=True)
    imgs = res["images"]
    if not res["complete"]:
        out.append(f"F2 {res['message']}")
    if not imgs and res["complete"]:
        out.append("F1 unloesbar")
    if frozenset() in imgs:
        out.append(f"F2 Loesung ohne Strich: {imgs[frozenset()]}")
    n = sum(1 for img in imgs if img)
    if n < FREE_MIN_IMAGES and (res["complete"] or n == 0):
        out.append(f"F1 nur {n} Strichbilder beim Sieg (mindestens {FREE_MIN_IMAGES})")
    if res.get("deadly"):
        out.append(f"F3 {res['deadly']} toedliche Zuege erreichbar, etwa {res['deadly_example']}")
    return out


def free_room_cached(text: str, rid: str) -> list:
    """free_room_problems mit dem Zwischenspeicher von rooms_lib (Schluessel:
    Raumtext). Die vollstaendige Suche kostet bei grossen Blaettern Minuten."""
    import hashlib
    cache = rooms_lib._load_cache()
    key = "free:" + hashlib.sha1(text.encode("utf-8")).hexdigest()
    if key not in cache:
        # als dict mit "id" wie die Raum-Eintraege (rule_diff liest alle Werte)
        cache[key] = {"id": "free:" + rid, "problems": free_room_problems(text, rid)}
    return list(cache[key]["problems"])


def wall_like_old_echo(text: str, rid: str, r: dict) -> bool:
    """Lauf R1, B6: Ersetzt man jedes alte Echo `A` durch Wand `#`, muss sich die
    Loesung aendern (Zugfolge oder Loesbarkeit). Geprueft an der gezeichneten
    Zelle und an der, in der es vor dem ersten Zug zur Ruhe kommt.
    True = in einem der beiden Faelle aendert sich nichts."""
    import hashlib
    import json
    import tempfile
    import solver
    grid = rooms_lib.grid_of(text)
    if not any("A" in row for row in grid):
        return False
    cache = rooms_lib._load_cache()
    key = "altwand3:" + hashlib.sha1(text.encode("utf-8")).hexdigest()
    if key not in cache:
        head = [ln for ln in text.splitlines() if ln.startswith("# ") and ":" in ln]
        rest = {cell for cell, ch in solver.start_state(solver.parse(text, rid))[6] if ch == "A"}
        bare = [list(row.replace("A", ".")) for row in grid]
        for (c, y) in rest:
            bare[y][c] = "#"
        same = False
        for rows in ([row.replace("A", "#") for row in grid], ["".join(x) for x in bare]):
            with tempfile.TemporaryDirectory() as tmp:
                path = os.path.join(tmp, rid + ".txt")
                with open(path, "w", encoding="utf-8") as f:
                    f.write("\n".join(head + rows) + "\n")
                res = rooms_lib.room_metrics(path)
            same = same or (not res["error"] and bool(res["solvable"])
                            and json.dumps(res["actions"]) == json.dumps(r["actions"]))
        cache[key] = {"id": "altwand:" + rid, "same": same}
    return bool(cache[key]["same"])


def can_die(text: str, rid: str) -> bool:
    """Gibt es im Raum einen erreichbaren toedlichen Zug? (alle Aktionen,
    auch Wuerfe ueber das Budget)"""
    import solver
    d = solver.parse(text, rid)
    start = solver.start_state(d)
    seen = {solver.key_of(start)}
    todo = [start]
    while todo and len(seen) < 20000:
        state = todo.pop()
        for _a, nxt in solver.all_actions(d, state):
            if nxt[10]:
                return True
            k = solver.key_of(nxt)
            if k not in seen:
                seen.add(k)
                todo.append(nxt)
    return False
def plates_on_own_fold(text: str, rid: str) -> list:
    """F2 (Lauf F, 3.2): Platten, die in einem Raum mit 'fold: inverse' auf
    einem Faltboden ihrer eigenen Gruppe liegen. Rueckgabe: [(Platte, Boden)]."""
    import solver
    d = solver.parse(text, rid)
    if d.error or not d.fold_inverse:
        return []
    out = []
    for g in (0, 1):
        for (c, r) in d.plate_cells(g):
            below = (c, r + 1)
            if d.in_bounds(below) and solver.fold_group(d.at(below)) == g:
                out.append(((c, r), below))
    return out


def frog_wall_throws(text: str, rid: str, r: dict) -> list:
    """F1 (Lauf D, 1.3): Froschwuerfe in den Loesungen des Solvers und im
    Fallen-Zug, bei denen die Zelle (P.x+2fd, P.y) fest ist. Rueckgabe: Liste
    (P, fd, Linie, Zahl der durchflogenen Bahnzellen). Spielt die Zuege nach und zeichnet jeden Aufruf von
    solver.frog_path auf (er kommt genau dann, wenn etwas auf einem Frosch
    landet)."""
    import solver
    d = solver.parse(text, rid)
    if d.error or not d.has_frog:
        return []
    hits = []
    line = [""]
    orig = solver.frog_path

    def rec(dd, w, pos, fd):
        flight = orig(dd, w, pos, fd)
        under = (pos[0] + 2 * fd, pos[1])
        if len(flight) >= 2 and dd.in_bounds(under) and solver.is_solid(dd, w, under):
            if not any(h[:3] == (pos, fd, line[0]) for h in hits):
                hits.append((pos, fd, line[0], len(flight)))
        return flight

    def apply(state, a):
        k, v = a[0], a[1]
        if k == "m":
            return solver.apply_move(d, state, v)
        if k == "c":
            return solver.apply_climb(d, state, v)
        if k == "t":
            return solver.apply_throw(d, state, tuple(v))
        return solver.apply_suck(d, state, tuple(v))

    solver.frog_path = rec
    try:
        for name in ("actions", "drop_actions", "secret_actions"):
            line[0] = {"actions": "Loesung", "drop_actions": "Tropfen",
                       "secret_actions": "Geheim"}[name]
            state = solver.start_state(d)
            for a in r.get(name) or []:
                state = apply(state, a)
                if state is None:
                    break
        if d.trap is not None:
            # dieselbe Zugwahl wie check_challenge.trap_kind
            line[0] = "Falle"
            start = solver.start_state(d)
            cand = None if getattr(d, "trap_step", False) \
                else solver.apply_throw(d, start, d.trap)
            if cand is None:
                step = (d.trap[0] > start[0][0]) - (d.trap[0] < start[0][0])
                for dx in (-1, 1):
                    nxt = solver.apply_move(d, start, dx)
                    if nxt is not None and (nxt[0] == d.trap or dx == step):
                        break
    finally:
        solver.frog_path = orig
    return hits


# Mechaniken, die nur zusammen mit einer anderen etwas tun.
G2_REQUIRES = {"lampe": {"nass"}, "faltboden": {"platte"},
               # Lauf T5: ein altes Echo, das nichts traegt oder bewegt, rechnet
               # wie eine Wand (Kulisse, drei Pruefer-Befunde). Es darf darum
               # mit schon bekannten Traegern eingefuehrt werden.
               "altes_echo": {"block", "pfuetze", "tuer", "platte",
                              "faltboden", "koi", "pinsel", "pinsel_hoch"},
               "schiff": {"pfuetze"}, "koi": {"pfuetze"},
               # Lauf R1, B2: Allein kann der Tintenfresser nur schaden. Als Helfer
               # nimmt er ein Echo von einer Platte, dazu braucht er Platte und Tuer.
               "fresser": {"platte", "tuer"},
               # Lauf B: die Umkehrung gibt es nur mit Faltboden und Platte
               "falt_verkehrt": {"faltboden", "platte"},
               # Lauf C (Befund 8): die Tuer ist eine eigene Mechanik und
               # braucht ihre Platte
               "tuer": {"platte"},
               # Lauf T1: In Welt 4 regnet es in jedem Raum. Wolke,
               # Weichpapier und Loeschblatt kommen deshalb mit dem Regen.
               "wolke": {"regen"}, "weichpapier": {"regen"},
               "loeschblatt": {"regen"},
               # Lauf T2: Haken und Dunkelheit kommen ebenfalls mit dem Regen
               "haken": {"regen"}, "dunkel": {"regen"},
               # Lauf T3: Die rissige Wand bricht nur unter einem Brocken.
               # Lauf T7: Kikis Idee fuer w02_02_02 legt eine Tuer unter die Wand,
               # die der Brocken ueber eine Platte oeffnet (beide aus Welt 1 bekannt).
               "risswand": {"boulder", "platte", "tuer"}}
# Irrweg-Arten (Runde 6, Phase 4, Regel A). Neue Arten hier eintragen.
ARTEN = {
    "reihenfolge": "Zwei Dinge sind zu tun, und nur eine Reihenfolge geht",
    "nicht_zurueckholen": "Etwas nicht zurueckholen duerfen, obwohl man es gewohnt ist",
    "opfern": "Etwas absichtlich opfern",
    "gefahr_als_werkzeug": "Die Gefahr ist das Werkzeug",
    "knappheit": "Die Tinte reicht genau, wenn man sie richtig einteilt",
    "stoeren": "Zwei Mechaniken stoeren sich",
    "umdeutung": "Eine Mechanik gegen ihren gelernten Zweck",
    "sicherer_weg_falsch": "Der sichere Weg ist der falsche",
    "zeit": "Zu frueh oder zu spaet: ein Zeitzuender",
    "richtung": "Die falsche Seite oder Richtung",
    "stuetze": "Die eigene Stuetze wegnehmen oder behalten",
}
MAX_ART_PER_WORLD = 8
OWN = death_own()


def fold_of_checks(rooms, grids, fail, warn) -> dict:
    """L3 (Lauf T4 B): der nachgefaltete Raum (`fold_of: w01_LL_RR`). Rueckgabe:
    Raum -> Vorbild (gegen das G1 nicht gilt)."""
    twins = {}
    by_id = dict(grids)
    for (m, i, rid, text, r) in rooms:
        src = rooms_lib.header_of(text).get("fold_of")
        if src is None:
            continue
        if m.world != 3:
            fail(f"{rid}: L3 fold_of nur in Welt 3")
            continue
        if not src.startswith("w01_") or src not in by_id:
            fail(f"{rid}: L3 fold_of {src}: kein Raum von Welt 1")
            continue
        twins[rid] = src
        if i != 0:
            warn(f"{rid}: L3 der nachgefaltete Raum ist nicht der erste seines Levels")
        if int(src[4:6]) > 4:
            warn(f"{rid}: L3 Vorbild {src} stammt nicht aus Level 1 bis 4 von Welt 1")
        old, new = by_id[src], rooms_lib.grid_of(text)
        if len(old) != len(new) or any(len(a) != len(b) for a, b in zip(old, new)):
            fail(f"{rid}: L3 fold_of {src}: andere Groesse")
            continue
        walls_gone, walls_new, other, folded = [], [], [], 0
        for y, (ra, rb) in enumerate(zip(old, new)):
            for x, (a, b) in enumerate(zip(ra, rb)):
                if a == "#" and b in "UW":
                    folded += 1
                elif a == "#" and b != "#":
                    walls_gone.append((x, y))
                elif a != "#" and b == "#":
                    walls_new.append((x, y))
                elif a != b and not (a in FOLD_OF_KIT or b in FOLD_OF_KIT):
                    other.append((x, y))
        if walls_gone:
            fail(f"{rid}: L3 fold_of {src}: Wand weg bei {walls_gone} (nur Faltboden darf sie ersetzen)")
        if walls_new:
            fail(f"{rid}: L3 fold_of {src}: neue Wand bei {walls_new}")
        if len(other) > FOLD_OF_FREE:
            fail(f"{rid}: L3 fold_of {src}: {len(other)} Zellen anders (hoechstens {FOLD_OF_FREE} "
                 f"ausser Faltboden, Platte, Tuer, Start, Ausgang, Tropfen): {other}")
        cells = "".join(new)
        if not any(ch in "UW" for ch in cells) or not any(ch in "PQ" for ch in cells):
            fail(f"{rid}: L3 fold_of {src}: kein Faltboden oder keine Platte")
        elif not (("U" in cells and "P" in cells) or ("W" in cells and "Q" in cells)):
            fail(f"{rid}: L3 fold_of {src}: der Faltboden hat keine Platte seiner Gruppe")
        elif not folded:
            fail(f"{rid}: L3 fold_of {src}: kein alter Boden ist Faltboden geworden")
    return twins


def frog_head_checks(rooms, fail, warn) -> None:
    """L4 bis L7 (Lauf T4 B): frog_mood, frog_uses, skin, leere Stelle."""
    last = None   # (Raum, mood) des letzten Welt-3-Raums mit frog_mood
    for (m, i, rid, text, r) in rooms:
        head = rooms_lib.header_of(text)
        grid = rooms_lib.grid_of(text)
        has_frog = any(ch in "()" for row in grid for ch in row)
        mood = head.get("frog_mood")
        if mood is not None and m.world != 3:
            fail(f"{rid}: L4 frog_mood gibt es nur in Welt 3")
        elif mood is not None:
            if mood not in ("0", "1", "2"):
                fail(f"{rid}: L4 frog_mood {mood}: gueltig sind 0, 1, 2")
            else:
                if last is not None and int(mood) < last[1]:
                    fail(f"{rid}: L4 frog_mood {mood} faellt (vorher {last[0]}: {last[1]})")
                last = (rid, int(mood))
        elif m.world == 3 and has_frog:
            (fail if MOOD_MISSING_IS_ERROR else warn)(f"{rid}: L4 Raum mit Frosch ohne frog_mood")
        if "frog_uses" in head and not (m.world == 3 and m.type == "boss"):
            fail(f"{rid}: L5 frog_uses nur im Abschlusslevel von Welt 3")
        if "skin" in head:
            sk = head["skin"]
            if "look" in head:
                fail(f"{rid}: L6 skin und look zusammen")
            elif not sk.isdigit() or not 1 <= int(sk) <= 5 or int(sk) == m.world:
                fail(f"{rid}: L6 skin {sk}: eine andere Welt 1 bis 5")
        if any("_" in row for row in grid):
            d = solver.parse(text, rid)
            if not d.error:
                w0 = solver.W(solver.start_state(d))
                for (x, y) in d.empty_spots:
                    if not solver.is_solid(d, w0, (x, y + 1)):
                        fail(f"{rid}: L7 leere Stelle bei {x},{y} liegt auf nichts Festem")


def main() -> int:
    report = "--report" in sys.argv
    partial = "--partial" in sys.argv
    problems: list[str] = []

    def fail(msg: str) -> None:
        problems.append(msg)

    # Kurvenregeln: seit Runde 6, Phase 4 mit dem Gewicht (Zustaende ohne
    # Tropfen aus challenge.json) statt dem alten Score. Siehe Kopf, W6.
    warnings: list[str] = []

    def warn(msg: str) -> None:
        warnings.append(msg)

    # Hinweise zu Welten im Bau (levels.WORLDS_IN_PROGRESS): kein Fehler.
    notes: list[str] = []

    import json
    import statistics
    challenge = {}
    cpath = os.path.join(os.path.dirname(os.path.abspath(__file__)), "challenge.json")
    if os.path.exists(cpath):
        cdata = json.load(open(cpath, encoding="utf-8"))
        for row in (cdata["rooms"] if isinstance(cdata, dict) else cdata):
            challenge[row["id"]] = row

    def states_of(rid: str):
        row = challenge.get(rid)
        return row["states"] if row and not row.get("error") else None

    def weight(rids, key: str = "states") -> float | None:
        """Gewicht eines Levels: Median der Zustaende, Lehrraeume ausgenommen.
        key "states_par": bei par-Tinte (Lauf C, fuer A2, A3)."""
        rows = [challenge[r] for r in rids if r in challenge and not challenge[r].get("error")
                and not challenge[r].get("free")]   # Lauf T5: das offene Blatt wiegt nichts
        vals = [r.get(key, r["states"]) for r in rows if not r.get("teaching")]             or [r.get(key, r["states"]) for r in rows]
        return statistics.median(vals) if vals else None

    def top_two(rids) -> float:
        """Lauf R1, B8: Mittel der zwei schwersten Raeume (Zustaende), Lehrraeume
        ausgenommen, sofern das Level andere hat."""
        rows = [challenge[r] for r in rids if r in challenge and not challenge[r].get("error")
                and not challenge[r].get("free")]
        vals = [r["states"] for r in rows if not r.get("teaching")] or [r["states"] for r in rows]
        return statistics.mean(sorted(vals)[-2:]) if vals else 0.0

    def states_par(rid: str):
        row = challenge.get(rid)
        return row.get("states_par", row["states"]) if row and not row.get("error") else None

    for note in json.load(open(NOTES_JSON, encoding="utf-8"))["notes"]:
        NOTE_IDS.add(note["id"])
        if len(note["text"].split()) > MAX_NOTE_WORDS:
            fail(f"T1 Erklaerkarte '{note['id']}' hat mehr als {MAX_NOTE_WORDS} Woerter")
        if len(note.get("tip", "").split()) > MAX_NOTE_WORDS:
            fail(f"T1 Tipp der Karte '{note['id']}' hat mehr als {MAX_NOTE_WORDS} Woerter")
    manifests = levels.all_manifests()
    if not manifests:
        print("keine Level gefunden")
        return 1
    rooms = []  # (manifest, index, id, text, metrics)
    end_dark_rooms = []
    free_rooms = []   # Lauf T5, 1.2
    for m in manifests:
        if m.error:
            fail(f"{m.id}: Manifest: {m.error}")
            continue
        need_rooms = ROOM_COUNT[m.type]
        if m.type == "bonus":
            need_rooms = BONUS_ROOMS_BY_WORLD.get(m.world, need_rooms)
        if len(m.room_ids) != need_rooms:
            fail(f"{m.id}: L1 {len(m.room_ids)} Raeume, Typ {m.type} braucht {need_rooms}")
        drops = []
        for i, path in enumerate(m.room_paths()):
            rid = m.room_ids[i]
            if not m.ideas[i]:
                fail(f"{rid}: L1 Ideenzeile fehlt")
            if not os.path.exists(path):
                fail(f"{rid}: Raumdatei fehlt")
                continue
            text = open(path, encoding="utf-8").read()
            r = rooms_lib.room_metrics(path)
            rooms.append((m, i, rid, text, r))
            if r["error"]:
                fail(f"{rid}: R1 Parse: {r['error']}")
                continue
            if not r["solvable"]:
                fail(f"{rid}: R1 unloesbar mit ink={r['ink']}")
                continue
            if r["par_solver"] != r["par_header"]:
                fail(f"{rid}: R1 par Header {r['par_header']} != Solver {r['par_solver']}")
            head = rooms_lib.header_of(text)
            free = bool(r.get("free"))
            if free:
                if r["ink_max"] <= r["par_solver"]:
                    fail(f"{rid}: F5 ink {r['ink_max']} nicht ueber par {r['par_solver']} "
                         "(das offene Blatt hat mehr Tinte als noetig)")
            elif r["ink_max"] not in (r["par_solver"], r["par_solver"] + 1):
                fail(f"{rid}: R1 ink {r['ink_max']} (mit Faessern) nicht in {{par, par+1}}")
            note_ids = [n.strip() for n in head.get("note", "").split(",") if n.strip()]
            for n in note_ids:
                if n not in NOTE_IDS:
                    fail(f"{rid}: T1 unbekannte Erklaerkarte '{n}'")
            # T2 (Runde 6): Wo eine Gefahr eingefuehrt wird, ist der Tod
            # echt. Die Karte sagt ihn an; nach dem ersten Tod kommt sie
            # wieder (puzzle_level.gd, on_death).
            hazard = sorted(set(note_ids) & HAZARD_NOTES)
            if hazard and not can_die(text, rid):
                fail(f"{rid}: T2 fuehrt {hazard} ein, aber man kann hier nicht sterben")
            # D1: keine toedliche Mechanik ohne eigene Todes-Animation
            # Kopfzeilen beginnen mit "# ", Rasterzeilen auch mit "#": Bis Lauf R1
            # fiel hier das ganze Raster weg, die Pruefung lief leer.
            grid = "".join(ln for ln in text.splitlines() if not ln.startswith("# "))
            for ch, cause in CAUSE_OF_CHAR.items():
                if ch in grid and cause not in OWN:
                    fail(f"{rid}: D1 '{ch}' toetet mit '{cause}', dafuer gibt es keine eigene Todes-Animation")
            if rooms_lib.header_of(text).get("rain") is not None and "rain" not in OWN:
                fail(f"{rid}: D1 Regen toetet mit 'rain', dafuer gibt es keine eigene Todes-Animation")
            # Lauf T2, 2.5: Der Abschlussraum `end: dark` hat eigene Pruefungen
            # (E1 bis E4) und ist von R2, R3, R4, Falle und Tropfen befreit.
            end_dark = head.get("end") == "dark"
            if end_dark:
                end_dark_rooms.append(rid)
                for msg in end_dark_problems(text, rid):
                    fail(f"{rid}: {msg}")
                if r["par_solver"] != 0:
                    fail(f"{rid}: E par {r['par_solver']} (der Abschlussraum hat par 0)")
                if r["has_drop"] or r["has_secret"]:
                    fail(f"{rid}: E Tropfen oder geheimer Ausgang im Abschlussraum")
                continue
            longest = 16  # Runde 6: Zielwerte bis 16 Aktionen (vorher 12, Abschluss 16)
            if not 4 <= r["shortest"] <= longest:
                fail(f"{rid}: R2 Minimalloesung {r['shortest']} Aktionen (erlaubt 4 bis {longest})")
            if free:
                # Lauf T5, 1.2: statt der Eindeutigkeit F1 bis F4
                free_rooms.append(rid)
                for msg in free_room_cached(text, rid):
                    fail(f"{rid}: {msg}")
            elif r["min_solutions"] > 3:
                fail(f"{rid}: R3 {r['min_solutions']}+ Minimalloesungen")
            # Lauf R1, A2: In Level 1 bleibt nur Raum 2 nicht ohne Echo loesbar.
            tutorial = m.world == 1 and (m.number == 2 or (m.number == 1 and i != 1))
            if r["no_echo_solvable"] and not tutorial:
                fail(f"{rid}: R4 ohne Echos loesbar")
            if wall_like_old_echo(text, rid, r):
                fail(f"{rid}: B6 das alte Echo rechnet wie eine Wand (gleiche Loesung mit '#')")
            if r["has_drop"]:
                drops.append(rid)
                if not r["drop_reachable"]:
                    fail(f"{rid}: L2 Tropfen nicht erreichbar")
                elif not r["drop_extra"]:
                    fail(f"{rid}: L2 Tropfen liegt auf dem Weg (Laenge {r['drop_len']} "
                         f"bei {r['shortest']}, par {r['drop_par']} bei {r['par_solver']})")
            if r["has_secret"] and not r["secret_reachable"]:
                fail(f"{rid}: W2 geheimer Ausgang nicht erreichbar")
            for plate, below in plates_on_own_fold(text, rid):
                fail(f"{rid}: F2 Platte {plate[0]},{plate[1]} liegt auf dem verkehrten "
                     f"Faltboden {below[0]},{below[1]}, den sie selbst oeffnet")
            for pos, fd, line, flown in frog_wall_throws(text, rid, r):
                fail(f"{rid}: F1 Frosch unter {pos[0]},{pos[1]} wirft ({line}, Flug {flown} von 3 "
                     f"Bahnzellen), Zelle {pos[0] + 2 * fd},{pos[1]} ist fest")
        if len(drops) != 1:
            fail(f"{m.id}: L2 {len(drops)} Tintentropfen (genau einer verlangt): {drops}")
    rooms_lib.save_cache()

    # E4 (Lauf T2, 2.5): genau ein Raum mit `end: dark`, der letzte von w04_12
    if any(m.id == "w04_12" for m in manifests) or end_dark_rooms:
        last = [m.room_ids[-1] for m in manifests if m.id == "w04_12" and m.room_ids]
        if end_dark_rooms != last:
            fail(f"E4 `end: dark` in {end_dark_rooms}, verlangt genau im letzten Raum von w04_12 {last}")

    # F6 (Lauf T5, 1.2): `free` nur im letzten Raum des Abschlusses der letzten Welt
    last_boss = [m.room_ids[-1] for m in manifests if not m.error and m.room_ids
                 and m.world == levels.WORLD_COUNT and m.type == "boss"]
    for rid in free_rooms:
        if rid not in last_boss:
            fail(f"{rid}: F6 `free` nur im letzten Raum des Abschlusses von Welt "
                 f"{levels.WORLD_COUNT} {last_boss}")

    solved = [x for x in rooms if not x[4]["error"] and x[4]["solvable"]]
    worlds = sorted({m.world for m in manifests if not m.error}
                    | set(range(1, levels.WORLD_COUNT + 1)))
    world_means = {}
    building = set()   # Welten im Bau, die noch nicht alle 13 Level haben
    for w in worlds:
        wm = [m for m in manifests if not m.error and m.world == w]
        wr = [x for x in solved if x[0].world == w]
        kinds = Counter(m.type for m in wm)
        if w in levels.WORLDS_IN_PROGRESS and not levels.world_complete(manifests, w):
            building.add(w)
            have_n = ", ".join(str(m.number) for m in wm) or "keine"
            notes.append(f"Welt {w} unvollstaendig: {len(wm)} von {levels.LEVELS_PER_WORLD} "
                         f"Level (Nummern: {have_n}), {len([x for x in rooms if x[0].world == w])} "
                         "von 41 Raeumen. W1, W2, W6 und A1 nicht erzwungen.")
        if not partial and w not in building:
            if (kinds["normal"], kinds["boss"], kinds["bonus"]) != (11, 1, 1):
                fail(f"Welt {w}: W1 {kinds['normal']} normale, {kinds['boss']} Abschluss-, "
                     f"{kinds['bonus']} Bonuslevel (verlangt 11, 1, 1)")
            need_world = WORLD_ROOMS_BY_WORLD.get(w, 41)
            if len([x for x in rooms if x[0].world == w]) != need_world:
                fail(f"Welt {w}: W1 {len([x for x in rooms if x[0].world == w])} Raeume (verlangt {need_world})")
        secrets = [x for x in wr if x[4]["has_secret"]]
        if len(secrets) > 1 or (len(secrets) != 1 and not partial and w not in building):
            fail(f"Welt {w}: W2 {len(secrets)} geheime Ausgaenge (genau einer verlangt)")
        for x in secrets:
            if x[0].type != "normal":
                fail(f"{x[2]}: W2 geheimer Ausgang liegt in einem {x[0].type}-Level")
            # Lauf D, 3.6 (G6): der geheime Ausgang ist schwerer als das Ziel:
            # mehr Tinte, oder bei gleicher Tinte ein laengerer Weg.
            r = x[4]
            if r.get("secret_par") is not None and r.get("par_solver") is not None:
                harder = r["secret_par"] > r["par_solver"] or (
                    r["secret_par"] == r["par_solver"]
                    and (r.get("secret_len") or 0) > (r.get("shortest") or 0))
                if not harder:
                    fail(f"{x[2]}: G6 geheimer Ausgang nicht schwerer (secret_par "
                         f"{r['secret_par']}, Laenge {r.get('secret_len')} bei par "
                         f"{r['par_solver']}, Laenge {r.get('shortest')})")
            # Lauf D, 3.5 (G5): das Bonuslevel enthaelt nur Mechaniken, die bis
            # zu dem Level erklaert sind, das es oeffnet (Welten davor
            # eingeschlossen). Die Header-Umkehrung ist seine eine neue Idee.
            opener = x[0]
            known = set()
            for y in rooms:
                if y[0].world < opener.world or (y[0].world == opener.world
                                                 and y[0].type == "normal"
                                                 and y[0].number <= opener.number):
                    known |= set(rooms_lib.mechanics_of(y[3]))
            for y in rooms:
                if y[0].world == w and y[0].type == "bonus":
                    extra = set(rooms_lib.mechanics_of(y[3])) - known - {"falt_verkehrt", "geheim"}
                    if extra:
                        fail(f"{y[2]}: G5 Bonuslevel (geoeffnet von {opener.id}) enthaelt "
                             f"noch nicht erklaerte Mechaniken {sorted(extra)}")
        ideas = Counter(" ".join(m.ideas[i].lower().split())
                        for m in wm for i in range(len(m.ideas)) if m.ideas[i])
        for idea, n in ideas.items():
            if n > 1:
                fail(f"Welt {w}: W3 Ideenzeile {n}-mal: {idea}")
        sets = Counter(rooms_lib.technique_set(x[3], x[4]) for x in wr)
        for s, n in sets.items():
            if n > MAX_SET_USES:
                users = [x[2] for x in wr if rooms_lib.technique_set(x[3], x[4]) == s]
                fail(f"Welt {w}: W5 Mechanik-Set {sorted(s) or ['kern']} {n}-mal: {users}")
        # W6: Kurve ueber die Level 1..12 (Bonus zaehlt nicht mit)
        level_score = {}
        for m in wm:
            if m.type == "bonus":
                continue
            g = weight([x[2] for x in wr if x[0].id == m.id])
            if g is not None:
                level_score[m.number] = g
        st_all = [states_of(x[2]) for x in wr if not x[4].get("free")]
        if any(v is None for v in st_all):
            fail(f"Welt {w}: W6 challenge.json fehlt oder ist unvollstaendig "
                 "(erst tools/solver/check_challenge.py laufen lassen)")
        elif st_all and w not in building:
            world_means[w] = statistics.median(st_all)
        if w in building:
            continue  # die Kurve einer Welt mit Luecken sagt nichts
        thirds = []
        for lo, hi in ((1, 4), (5, 8), (9, 12)):
            vals = [v for n, v in level_score.items() if lo <= n <= hi]
            thirds.append(sum(vals) / len(vals) if vals else None)
        have = [t for t in thirds if t is not None]
        if any(b < a for a, b in zip(have, have[1:])):
            warn(f"Welt {w}: W6d Gewicht faellt: Drittel-Mittel "
                 + ", ".join(f"{t:.0f}" for t in have))

    # W6: Der Median der Zustaende steigt von Welt zu Welt.
    ws = sorted(world_means)
    for a_, b_ in zip(ws, ws[1:]):
        if world_means[b_] <= world_means[a_]:
            warn(f"W6 Welt {b_} (Median {world_means[b_]:.0f} Zustaende) liegt nicht ueber "
                 f"Welt {a_} ({world_means[a_]:.0f})")

    # G1: Duplikate ueber alle Raeume
    grids = [(x[2], rooms_lib.grid_of(x[3])) for x in rooms]
    # Lauf T3, B2: Ein Raum mit Kopfzeile `look: n` ist der Rueckfall in Welt n:
    # sein Grundriss ist der eines Raums von Welt n, unveraendert (L1). Gegen
    # diesen einen Raum gilt G1 nicht.
    look_twin = {}
    for x in rooms:
        look = rooms_lib.header_of(x[3]).get("look")
        if look is None:
            continue
        ga = rooms_lib._norm(rooms_lib.grid_of(x[3]))   # Start und Tropfen zaehlen nicht
        twins = [idb for idb, gb in grids
                 if idb.startswith(f"w{int(look):02d}_") and rooms_lib._norm(gb) == ga]
        if len(twins) != 1:
            fail(f"{x[2]}: L1 look {look}: der Grundriss ist nicht der eines Raums von Welt {look}")
        else:
            look_twin[x[2]] = twins[0]
    fold_twin = fold_of_checks(rooms, grids, fail, warn)
    for i, (ida, ga) in enumerate(grids):
        for idb, gb in grids[:i]:
            if look_twin.get(ida) == idb or look_twin.get(idb) == ida:
                continue
            if fold_twin.get(ida) == idb or fold_twin.get(idb) == ida:
                continue
            diff = rooms_lib.difference(ga, gb)
            if diff < DUP_THRESHOLD:
                fail(f"G1 Duplikat: {ida} und {idb} unterscheiden sich in {diff:.0%} der Zellen")
    frog_head_checks(rooms, fail, warn)
    # S1/S2: Silhouetten
    masks = [(x[2], x[0].world, rooms_lib.grid_of(x[3])) for x in rooms]
    for i, (ida, wa, ga) in enumerate(masks):
        for j in range(i):
            idb, wb, gb = masks[j]
            if wa != wb:
                continue
            dist = rooms_lib.silhouette_distance(ga, gb)
            if j == i - 1 and dist < CONSECUTIVE_SILHOUETTE:
                fail(f"S1 {idb} und {ida} folgen aufeinander und haben fast dieselbe "
                     f"Silhouette ({dist:.0%}, verlangt {CONSECUTIVE_SILHOUETTE:.0%})")
            elif dist < WORLD_SILHOUETTE:
                fail(f"S2 {idb} und {ida} haben dieselbe Form ({dist:.0%}, "
                     f"verlangt {WORLD_SILHOUETTE:.0%})")
    # T3: Grundlagen und Mechaniken haben eine Erklaerkarte, wo sie zuerst vorkommen
    noted: set[str] = set()
    for (m, i, rid, text, r) in rooms:
        head = rooms_lib.header_of(text)
        here = {n.strip() for n in head.get("note", "").split(",") if n.strip()}
        for mech in sorted(set(rooms_lib.mechanics_of(text)) - {"geheim"}):
            card = NOTE_OF_MECHANIC.get(mech)
            if card and card not in noted and card not in here:
                fail(f"{rid}: T3 fuehrt '{mech}' ein, hat aber keine Erklaerkarte '{card}'")
        if r.get("has_drop") and "tropfen" not in noted and "tropfen" not in here:
            fail(f"{rid}: T3 erster Tropfen des Spiels ohne Erklaerkarte 'tropfen'")
        noted |= here
        for mech in rooms_lib.mechanics_of(text):
            if NOTE_OF_MECHANIC.get(mech):
                noted.add(NOTE_OF_MECHANIC[mech])
    if not partial or 1 in worlds:
        early = set()
        for (m, i, rid, text, r) in rooms:
            if m.world == 1 and m.number <= 3:
                early |= {n.strip() for n in rooms_lib.header_of(text).get("note", "").split(",")}
        for basic in BASICS:
            if basic not in early:
                fail(f"T3 Grundlage '{basic}' hat in Welt 1, Level 1 bis 3 keinen Raum")
    # G2: isolierte Einfuehrung
    seen: set[str] = set()
    for (m, i, rid, text, r) in rooms:
        mechs = set(rooms_lib.mechanics_of(text)) - {"geheim"}
        new = mechs - seen
        # Eine Mechanik, die ohne eine andere nichts tut, darf mit ihr
        # zusammen eingefuehrt werden, wenn die andere schon bekannt ist
        # (die Lampe trocknet nur nasse Tinte). Siehe DECISIONS.md.
        allowed = set()
        for n in new:
            allowed |= G2_REQUIRES.get(n, set()) & seen
        rest = mechs - new - allowed
        # Platte und Tuer kommen in Welt 1 gemeinsam (eine Karte "platte"):
        # fuer G2 eine Einfuehrung.
        if {"platte", "tuer"} <= new:
            new = new - {"tuer"}
        if len(new) > 1:
            fail(f"{rid}: G2 fuehrt mehrere Mechaniken zugleich ein: {sorted(new)}")
        elif new and rest:
            fail(f"{rid}: G2 fuehrt {sorted(new)} ein, enthaelt aber auch {sorted(rest)}")
        seen |= mechs
    # G3 (Weltmittel + 4) ist mit Runde 5 entfallen: Qualitaet schlaegt Kurve.
    # An seiner Stelle (Runde 5, Teil C und D):
    #   A1  jedes Abschlusslevel ist das schwerste Level seiner Welt
    #   A2  das Abschlusslevel von Welt 3 ist das schwerste Level des Spiels
    #   A3  Finale: kein Raum leichter als der mittlere Raum von Welt 3, Raum 5
    #       der schwerste, hoechstens 2 Raeume mit slack 0, Tropfen in Raum 4,
    #       jede Mechanik der Welt kommt vor
    #   A4  Finale Raum 5: ohne ein im Lampenlicht getrocknetes, zurueck-
    #       gelassenes Echo gibt es keine Loesung
    #   A5  (entfallen, Lauf T4 A2.4: ein Bonuslevel darf leichter sein)
    if not partial:
        import statistics
        means = {}      # level id -> Mittel
        kind = {}
        by_level = {}
        for (m, i, rid, text, r) in rooms:
            if r["error"] or not r["solvable"]:
                continue
            by_level.setdefault(m.id, []).append((i, rid, text, r))
            kind[m.id] = (m.world, m.type)
        means_par = {}  # Lauf C: Gewicht bei par-Tinte fuer A2
        for lid, rs in by_level.items():
            g = weight([x[1] for x in rs])
            if g is not None:
                means[lid] = g
                means_par[lid] = weight([x[1] for x in rs], "states_par")
        for w in sorted({k[0] for k in kind.values()} - building):
            ids = [lid for lid in means if kind[lid][0] == w]
            boss = [lid for lid in ids if kind[lid][1] == "boss"]
            if boss:
                b = boss[0]
                # Lauf R1, B8: In Welt 3 zaehlen die zwei schwersten Raeume des Levels
                # (Mittel), weil der Median dort an den Frosch-Raeumen haengt.
                a1 = means if w != 3 else {lid: top_two([x[1] for x in by_level[lid]])
                                           for lid in ids}
                for lid in ids:
                    if lid != b and a1[lid] >= a1[b]:
                        warn(f"A1 {b} (Gewicht {a1[b]:.0f}) ist nicht das schwerste Level "
                             f"von Welt {w}: {lid} hat {a1[lid]:.0f}")
            # A5 ist mit Lauf T4 (A2.4) entfallen: Ein Bonuslevel darf leichter
            # sein als die normalen Level. G6 fuer den geheimen Ausgang bleibt.
        # Das Finale ist das Abschlusslevel der LETZTEN Welt des Spiels, nicht
        # der letzten, die gerade Level hat.
        last = levels.WORLD_COUNT
        finale = [lid for lid in means if kind[lid] == (last, "boss")]
        if not levels.world_complete(manifests, last):
            if last in levels.WORLDS_IN_PROGRESS:
                notes.append(f"Welt {last} unvollstaendig: Regeln des Finales (A2, A3, A4) "
                             "nicht geprueft.")
            else:
                fail(f"Welt {last}: A2 das Finale fehlt")
        elif finale:
            f = finale[0]
            for lid in means:
                if lid != f and means_par[lid] >= means_par[f]:
                    warn(f"A2 Finale {f} (Gewicht bei par {means_par[f]:.0f}) ist nicht das "
                         f"schwerste Level des Spiels: {lid} hat {means_par[lid]:.0f}")
            world_scores = [states_par(x[2]) or 0 for x in rooms
                            if x[0].world == last and not x[4]["error"] and x[4]["solvable"]]
            median = statistics.median(world_scores)
            frs_all = sorted(by_level[f])
            # Lauf T5, 1.2: Das offene Blatt (`free`) zaehlt nicht fuer A3 (Median,
            # schwerster Raum, slack 0) und nicht fuer A4. Tropfen und Mechaniken
            # pruefen weiter alle Raeume.
            frs = [x for x in frs_all if not x[3].get("free")]
            last_free = bool(frs_all) and bool(frs_all[-1][3].get("free"))
            for (i, rid, text, r) in frs:
                if challenge.get(rid, {}).get("teaching"):
                    continue
                if (states_par(rid) or 0) < median:
                    warn(f"A3 {rid} ({states_par(rid)} Zustaende bei par) ist leichter als der "
                         f"mittlere Raum von Welt {last} ({median:.0f})")
            top = max(states_par(x[1]) or 0 for x in frs)
            if not last_free and (states_par(frs[-1][1]) or 0) < top:
                warn(f"A3 {frs[-1][1]} ist nicht der schwerste Raum des Finales "
                     f"({states_par(frs[-1][1])} gegen {top} Zustaende bei par)")
            if sum(1 for x in frs if x[3]["slack"] == 0) > 2:
                fail(f"A3 {f}: mehr als 2 Raeume mit slack 0")
            if len(frs_all) >= 4 and not frs_all[3][3]["has_drop"]:
                fail(f"A3 {f}: der Tropfen liegt nicht in Raum 4")
            seen_mechs = set()
            for (i, rid, text, r) in frs_all:
                seen_mechs |= set(rooms_lib.mechanics_of(text))
            world_mechs = set()
            for x in rooms:
                if x[0].world == last and x[0].type == "normal" and x[0].number <= 6 and x[1] == 0:
                    world_mechs |= set(rooms_lib.mechanics_of(x[3]))
            missing = sorted(world_mechs - seen_mechs - {"geheim"})
            if missing:
                fail(f"A3 {f}: Mechaniken der Welt fehlen im Finale: {missing}")
            import solver
            path5 = os.path.join(levels.ROOT, "game", "levels", "rooms", frs_all[-1][1] + ".txt")
            d5 = solver.parse(open(path5, encoding="utf-8").read(), frs[-1][1])

            def lit_cells(state):
                w5 = solver.W(state)
                out = set()
                for lamp in d5.lamps:
                    cur = (lamp[0], lamp[1] + 1)
                    while d5.in_bounds(cur):
                        out.add(cur)
                        if cur in w5.statues or cur in w5.wet or solver.is_solid(d5, w5, cur):
                            break
                        cur = (cur[0], cur[1] + 1)
                return out

            def goal_without(dd, state):
                return solver.goal_main(dd, state) and not (set(state[1]) & lit_cells(state))

            for budget in range(0, frs_all[-1][3]["ink_max"] + 1):
                if last_free:
                    break   # A4 gilt nicht fuer das offene Blatt (Lauf T5)
                length, _d, _n = solver.bfs(d5, budget, collect=False, goal=goal_without)
                if length is not None:
                    fail(f"A4 {frs[-1][1]}: loesbar, ohne dass ein Echo im Licht trocknet und bleibt "
                         f"(Budget {budget}, Laenge {length})")
                    break


    if report:
        print(f"{'Raum':<12} {'par':>3} {'ink':>3} {'Lae':>3} {'min':>3} {'sl':>2} {'sc':>3} "
              f"{'Tropfen':<10} Mechanik-Set | Idee")
        for (m, i, rid, text, r) in rooms:
            if r["error"] or not r["solvable"]:
                print(f"{rid:<12} -- nicht loesbar --")
                continue
            drop = ""
            if r["has_drop"]:
                drop = f"*p{r['drop_par']}/L{r['drop_len']}"
            if r["has_secret"]:
                drop += f" Xp{r['secret_par']}"
            tset = ",".join(sorted(rooms_lib.technique_set(text, r))) or "kern"
            print(f"{rid:<12} {r['par_solver']:>3} {r['ink']:>3} {r['shortest']:>3} "
                  f"{r['min_solutions']:>3} {r['slack']:>2} {r['score']:>3} {drop:<10} "
                  f"{tset} | {m.ideas[i]}")
        for w in sorted(world_means):
            print(f"Welt {w}: Median Zustaende {world_means[w]:.0f}")

    # I1 bis I4: Irrweg-Angaben im Manifest
    art_count: dict = {}
    for m in manifests:
        if not m.id.startswith("w0"):
            continue
        if not m.thoughts:
            if not (m.world == 1 and m.number <= 3):
                fail(f"{m.id}: I4 noch nicht vom Irrweg her gebaut (keine Irrweg-Zeilen im Manifest)")
            continue
        seen_art = {}
        for rid in m.room_ids:
            t = m.thoughts.get(rid, {})
            for key in ("irrweg", "gedanke", "strafe", "art"):
                if not t.get(key):
                    fail(f"{rid}: I1 '{key}' fehlt im Manifest")
            art = t.get("art", "")
            if art and art not in ARTEN:
                fail(f"{rid}: I1 unbekannte Irrweg-Art '{art}'")
            if art in seen_art:
                fail(f"{rid}: I2 Irrweg-Art '{art}' kommt im Level schon in {seen_art[art]} vor")
            seen_art[art] = rid
            if art:
                art_count.setdefault((m.world, art), []).append(rid)
    for (w, art), rids in sorted(art_count.items()):
        if len(rids) > MAX_ART_PER_WORLD:
            fail(f"Welt {w}: I3 Irrweg-Art '{art}' {len(rids)}-mal (hoechstens {MAX_ART_PER_WORLD})")

    for p in warnings:
        print("WARN", p)
    for p in notes:
        print("HINWEIS", p)
    for p in problems:
        print("FAIL", p)
    print(f"{len(manifests)} Level, {len(rooms)} Raeume, {len(problems)} Fehler, "
          f"{len(warnings)} Warnungen, {len(notes)} Hinweise"
          + (" (PARTIAL: Vollstaendigkeit nicht geprueft)" if partial else ""))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
