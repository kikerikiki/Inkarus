#!/usr/bin/env python3
"""Die Messlatte (Runde 6, Phase 2): Wie viel Biss hat ein Raum?

Zaehlt pro Raum ueber den VOLLEN Zustandsraum beim Tintenbudget des Raums
(alle gueltigen Aktionen, auch die toedlichen und die schlechten Wuerfe):

  states            erreichbare, nicht beendete Zustaende
  deadly_actions    Aktionen, die toeten (Paare Zustand/Aktion)
  deadly_share      Anteil der Zustaende, in denen mindestens eine Aktion toetet
  dead_ends         Anteil der Zustaende, aus denen der Ausgang nicht mehr
                    erreichbar ist
  lost_ink_actions  Aktionen, die Tinte dauerhaft kosten, ohne etwas zu bauen
                    (ein Echo geht verloren; Pfuetze fuellen und Zahnluecke
                    stopfen zaehlen nicht, sie sind der Zweck)
  first_move_trap   Ist die naheliegendste erste Aktion falsch? (Header
                    `trap: x,y`, solver.check_trap; None ohne Eintrag)
  trap_kind         wie falsch: "tot" (der Zug toetet), "unloesbar" (danach
                    kein Weg mehr zum Ausgang), "umweg" (kostet mindestens
                    zwei Aktionen), "nein", None ohne Eintrag
  deadly_steps / deadly_throws   deadly_actions getrennt: Schritte und
                    Stuerze in Toedliches / Wuerfe, die toeten (praktisch
                    immer der letzte Wurf, R2)
  hazard_share      Anteil der Zustaende, in denen ein SCHRITT toetet
  route_danger      Zustaende entlang der Minimalloesung, in denen ein
                    toedlicher SCHRITT moeglich ist: Fuehrt die Loesung an
                    der Gefahr vorbei, oder steht die Gefahr nur im Raum?
                    (gemessen an der Minimalloesung, die der Solver ausgibt;
                    der Zielzustand zaehlt nicht mit)
  solution          diese Minimalloesung als Aktionsfolge
  par, length, min_solutions wie in check_rooms
  dazu: size, cells, mechanics, ink, ink_eq_par, deadly_cells, can_die

Ein Zustand ist "nicht beendet", solange Inky weder tot noch durch einen
Ausgang ist. Zustaende werden wie im Solver unterschieden (key_of: der Takt
zaehlt nur gerade/ungerade).

Aufruf:
  python tools/solver/check_challenge.py            Tabelle + challenge.json
  python tools/solver/check_challenge.py --summary  nur die Zusammenfassung
  python tools/solver/check_challenge.py --targets [w01] [--alle]
      Zielwerte der Regie pro Level (nur neu gebaute Level; --alle: alle)
  python tools/solver/check_challenge.py --root <checkout> [--no-json]
      misst einen anderen Stand des Repos mit DESSEN Regeln und Raeumen
      (Gegenprobe gegen einen alten Commit per git worktree)
  python tools/solver/check_challenge.py --room <datei>   ein einzelner Raum

Zwischenspeicher (Lauf B): Die Messung eines Raums haengt nur an seinem Text
und den Regeln. Sie liegt in tools/solver/.challenge_cache.json (nicht
versioniert), Schluessel = Raumtext, gueltig fuer rooms_lib.CACHE_VERSION (bei
Regelaenderungen erhoehen) und MEASURE_VERSION (bei Aenderungen an measure).
Nur geaenderte Raeume werden neu gerechnet; --fresh rechnet alles neu. --root
und --room benutzen ihn nicht.
"""

from __future__ import annotations

import hashlib
import json
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
if "--root" in sys.argv:
    ROOT = os.path.abspath(sys.argv[sys.argv.index("--root") + 1])
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import levels  # noqa: E402
import rooms_lib  # noqa: E402
import solver  # noqa: E402

# 'b' (Schiff) und 'C' (Koi) sind Wasserzellen, 'L' ist in Welt 3 die Schere.
DEADLY_CELLS = "x^~fkLzbC"
# Boden fuer heights_of: auch Frosch, Bambus-Spross, Faltboden, Schiff, Koi.
SOLID_STATIC = "#DFjph()YUWbC"

# Zielwerte der Regie (Antwort auf Phase 3). Zustaende OHNE Tropfen.
# "x von 3" ist als Anteil gefasst und gilt fuer die gezaehlten Raeume.
TARGETS = {
    1: dict(min_states=100, median_states=160, deadly=2 / 3, rd2=2 / 3, traps=2 / 3,
            lost=1 / 3, dead_ends=0.15, par_at=2, par_count=1, ink_eq=1 / 3, length=(6, 14)),
    2: dict(min_states=200, median_states=300, deadly=1.0, rd2=2 / 3, traps=2 / 3,
            lost=2 / 3, dead_ends=0.20, par_at=2, par_count=2, ink_eq=1.0, length=(8, 16)),
    # Welt 3 (Origami) und 5 (Tuschebild, bis T1.0 Welt 4): Freigabe Lauf B. Untergrenze 40
    # Zustaende (Raeume mit einem Echo); die Qualitaet misst die Falle: Jeder
    # Raum ausser dem Lehrraum hat eine (tot oder unloesbar). Der Median ist
    # Orientierung (Auftrag: 160 fuer Welt 3, 300 fuer das Tuschebild). In Pinsel-
    # Raeumen darf die Falle mitten im Raum liegen; dort meldet die Messung
    # des ersten Zugs "nein", der Bericht fuehrt diese Raeume einzeln.
    3: dict(min_states=40, median_states=160, deadly=1.0, rd2=2 / 3, traps=1.0,
            lost=2 / 3, dead_ends=0.18, par_at=2, par_count=1, ink_eq=2 / 3, length=(8, 16)),
    # Welt 4 (Regen, Masterplan Trauer): noch keine Zielwerte der Regie. Ihre
    # Level werden gemessen (challenge.json), aber nicht gegen Zielwerte geprueft.
    5: dict(min_states=40, median_states=300, deadly=1.0, rd2=2 / 3, traps=1.0,
            lost=2 / 3, dead_ends=0.25, par_at=2, par_count=1, ink_eq=2 / 3, length=(8, 16)),
}
# Welten, deren Zielwerte noch nicht von der Regie bestaetigt sind.
PROVISIONAL: set = set()
# Lauf C (Antwort 2 der Regie): In Welt 3 und 5 sind nur die Untergrenze der
# Zustaende und die Falle hart. Alle anderen Werte der Tabelle oben sind
# Auskunft. Bei Pinsel-Raeumen darf die Falle mitten im Raum liegen und muss
# im Raumtext belegt sein (das prueft kein Werkzeug, der Bericht listet sie).
HARD_ONLY = {3: ("Zustaende min", "Falle tot/unloesbar", "Fehler"),
             5: ("Zustaende min", "Falle tot/unloesbar", "Fehler")}
HAZARD_NOTES = {"pfuetze", "radierer", "spikes", "presse", "fresser", "sperrzone", "lichtfalle",
                "schere"}
MAX_FIRST_MOVE_DEATHS = 2  # pro Welt: erster Zug, der sofort toetet
MAX_STATES = 400_000
OUT = os.path.join(HERE, "challenge.json")
CACHE = os.path.join(HERE, ".challenge_cache.json")
MEASURE_VERSION = 3  # bei jeder Aenderung an measure() erhoehen


def actions_of(d, state):
    """Alle gueltigen Aktionen mit Folgezustand, auch toedliche. Eigene
    Aufzaehlung statt solver.all_actions, damit das Werkzeug auch gegen einen
    alten Stand laeuft (dort gibt es all_actions nicht)."""
    out = []
    for dx in (-1, 1):
        nxt = solver.apply_move(d, state, dx)
        if nxt is not None:
            out.append((("m", dx), nxt))
    for dy in (-1, 1):
        nxt = solver.apply_climb(d, state, dy)
        if nxt is not None:
            out.append((("c", dy), nxt))
    for r in range(d.rows):
        for c in range(d.cols):
            nxt = solver.apply_throw(d, state, (c, r))
            if nxt is not None:
                out.append((("t", (c, r)), nxt))
    for t in list(state[1]) + [cell for (cell, _tm) in state[2]]:
        nxt = solver.apply_suck(d, state, t)
        if nxt is not None:
            out.append((("s", t), nxt))
    return out


def bound_ink(state):
    """Tinte, die fuer immer weg ist: verbraucht, aber nicht zurueckholbar."""
    return state[9] - len(state[1]) - len(state[2])


def heights_of(grid) -> int:
    """Auf wie vielen verschiedenen Hoehen gibt es begehbaren Boden?
    (freie Zelle ueber Wand, Tuer, Papier, Zahnluecke oder Platte)"""
    ys = set()
    for y in range(len(grid) - 1):
        for x, ch in enumerate(grid[y]):
            if ch not in SOLID_STATIC and ch not in "~a^x" and grid[y + 1][x] in SOLID_STATIC:
                ys.add(y)
    return len(ys)


def measure(text: str, rid: str) -> dict:
    # Der Tropfen zaehlt nicht mit (Regie zu Phase 3): Mit ihm haette jeder
    # Raum rund doppelt so viele Zustaende, je nachdem, wo er liegt.
    has_drop = any("*" in ln for ln in text.splitlines() if not ln.startswith("# "))
    text = "\n".join(ln if ln.startswith("# ") else ln.replace("*", ".")
                     for ln in text.split("\n"))
    d = solver.parse(text, rid)
    grid = rooms_lib.grid_of(text)
    r = {
        "id": rid, "world": int(rid[1:3]), "level": int(rid[4:6]),
        "room": int(rid[7:9]), "size": f"{d.cols}x{d.rows}",
        "cells": sum(1 for row in grid for ch in row if ch != "#"),
        "mechanics": sorted(rooms_lib.mechanics_of(text)),
        "ink": d.ink, "error": d.error, "has_drop": has_drop,
        "heights": heights_of(grid), "teaching": "note:" in text,
        "notes": [n.strip() for n in rooms_lib.header_of(text).get("note", "").split(",") if n.strip()],
        "deadly_cells": sum(row.count(ch) for row in grid for ch in DEADLY_CELLS),
    }
    if d.error:
        return r
    if d.free:
        # Lauf T5, 1.2: der letzte Raum (das offene Blatt). Er zaehlt nicht ins
        # Gewicht (summary, targets, check_rooms) und darf viele Loesungen haben.
        r["free"] = True
    ink_max = d.ink + sum(row.count("i") for row in d.lines)
    par = length = minsol = None
    for budget in range(0, ink_max + 1):
        length, dist, _n = solver.bfs(d, budget)
        if length is not None:
            par = budget
            minsol = solver.count_min_solutions(d, budget, length, dist)
            break
    r.update(par=par, length=length, min_solutions=minsol,
             ink_eq_par=(par is not None and d.ink == par))
    if par is None:
        r["error"] = "unloesbar"
        return r

    start = solver.start_state(d)
    index = {solver.key_of(start): 0}
    order = [start]
    back: list[list[int]] = [[]]       # Vorgaenger je Zustand
    wins: list[int] = []               # Zustaende mit einer Aktion ins Ziel
    deadly_actions = lost = total_actions = deadly_throws = 0
    deadly_states = hazard_states = 0
    i = 0
    while i < len(order):
        if len(order) > MAX_STATES:
            if d.free:
                # Lauf T5: Das offene Blatt wird nicht gewogen; zu gross ist kein Fehler.
                r["states"] = None
                r["measure"] = f"free: Zustandsraum ueber {MAX_STATES}, nicht gemessen"
                return r
            r["error"] = "Zustandsraum zu gross"
            return r
        state = order[i]
        kills = step_kills = False
        for action, nxt in actions_of(d, state):
            total_actions += 1
            if nxt[10]:
                deadly_actions += 1
                kills = True
                if action[0] == "t":
                    deadly_throws += 1
                else:
                    step_kills = True
                continue
            # Tinte fuer immer weg, ohne dass sie etwas gebaut hat: gebundene
            # Tinte steigt staerker als gefuellte Pfuetzen/Sand und gestopfte
            # Zahnluecken (auch wenn ein Echo erst durch einen Sturz verschwindet).
            built = (len(nxt[3]) - len(state[3])) + (len(nxt[6]) - len(state[6]))
            if bound_ink(nxt) - bound_ink(state) > max(built, 0):
                lost += 1
            if nxt[11]:
                if solver.goal_main(d, nxt):
                    wins.append(i)
                continue
            k = solver.key_of(nxt)
            j = index.get(k)
            if j is None:
                j = len(order)
                index[k] = j
                order.append(nxt)
                back.append([])
            back[j].append(i)
        deadly_states += kills
        hazard_states += step_kills
        i += 1
    n = len(order)
    alive = [False] * n
    todo = list(set(wins))
    for w in todo:
        alive[w] = True
    while todo:
        cur = todo.pop()
        for p in back[cur]:
            if not alive[p]:
                alive[p] = True
                todo.append(p)
    stuck = n - sum(alive)
    r.update(
        states=n, actions=total_actions, deadly_actions=deadly_actions,
        deadly_share=round(deadly_states / n, 3),
        dead_ends=round(stuck / n, 3), dead_end_states=stuck,
        lost_ink_actions=lost, can_die=deadly_actions > 0,
        deadly_steps=deadly_actions - deadly_throws, deadly_throws=deadly_throws,
        hazard_share=round(hazard_states / n, 3),
        trap_kind=trap_kind(d, ink_max),
        route_danger=route(d, par)[0], solution=route(d, par)[1],
        first_move_trap=(solver.check_trap(d, ink_max) if d.trap is not None else None),
        trap=list(d.trap) if d.trap is not None else None,
    )
    # Lauf C (Befund 6): Zustaende bei par-Tinte. Ein Raum mit mehr Tinte als
    # par (fuer den Tropfen) bekommt sonst Gewicht nur aus der Extra-Tinte.
    # A2 und A3 in check_rooms messen damit.
    r["states_par"] = n
    if d.ink > par:
        import re
        sub = re.sub(r"(?m)^# ink: *\d+", f"# ink: {par}", text)
        if sub != text:
            r["states_par"] = measure(sub, rid).get("states", n)
    return r


def step_kills(d, state) -> bool:
    for dx in (-1, 1):
        nxt = solver.apply_move(d, state, dx)
        if nxt is not None and nxt[10]:
            return True
    for dy in (-1, 1):
        nxt = solver.apply_climb(d, state, dy)
        if nxt is not None and nxt[10]:
            return True
    return False


def route(d, par):
    """(route_danger, Loesung als Text) fuer die Minimalloesung des Solvers."""
    actions = solver.trace_solution(d, par)
    if actions is None:
        return None, None
    state = solver.start_state(d)
    danger = 0
    words = []
    for a in actions:
        danger += step_kills(d, state)
        if a[0] == "m":
            state = solver.apply_move(d, state, a[1])
            words.append("R" if a[1] > 0 else "L")
        elif a[0] == "c":
            state = solver.apply_climb(d, state, a[1])
            words.append("U" if a[1] < 0 else "D")
        elif a[0] == "t":
            state = solver.apply_throw(d, state, a[1])
            words.append(f"T{a[1][0]},{a[1][1]}")
        else:
            state = solver.apply_suck(d, state, a[1])
            words.append(f"S{a[1][0]},{a[1][1]}")
    return danger, " ".join(words)


def trap_kind(d, budget):
    """Wie falsch ist der Zug aus dem Header `trap`? Gleiche Zugwahl wie
    solver.check_trap (Wurf auf die Zelle, sonst Schritt dorthin)."""
    if d.trap is None:
        return None
    start = solver.start_state(d)
    cand = None if getattr(d, "trap_step", False) else solver.apply_throw(d, start, d.trap)
    if cand is None:
        step = (d.trap[0] > start[0][0]) - (d.trap[0] < start[0][0])
        for dx in (-1, 1):
            nxt = solver.apply_move(d, start, dx)
            if nxt is not None and (nxt[0] == d.trap or dx == step):
                cand = nxt
                break
    if cand is None:
        return "nein"
    if cand[10]:
        return "tot"
    if not solver._solvable_from(d, cand, budget):
        return "unloesbar"
    return "umweg" if solver.check_trap(d, budget) else "nein"


def all_rooms():
    for m in levels.all_manifests(os.path.join(ROOT, "game", "levels")):
        if not m.id.startswith("w0"):
            continue
        for path in m.room_paths():
            yield os.path.basename(path)[:-4], open(path, encoding="utf-8").read()


def measure_all(rooms) -> list:
    """measure() fuer viele Raeume, mit Zwischenspeicher (siehe Kopf)."""
    version = [getattr(rooms_lib, "CACHE_VERSION", 0), MEASURE_VERSION]
    use = "--root" not in sys.argv
    cache: dict = {}
    if use and "--fresh" not in sys.argv and os.path.exists(CACHE):
        try:
            data = json.load(open(CACHE, encoding="utf-8"))
            if data.get("version") == version:
                cache = data.get("rooms", {})
        except (OSError, ValueError):
            cache = {}
    rows, keep, fresh = [], {}, 0
    for text, rid in rooms:
        key = rid + ":" + hashlib.sha1(text.encode("utf-8")).hexdigest()
        row = cache.get(key)
        if row is None:
            row = measure(text, rid)
            fresh += 1
        keep[key] = row
        rows.append(row)
    if use:
        with open(CACHE, "w", encoding="utf-8") as f:
            json.dump({"version": version, "rooms": keep}, f)
        print(f"{len(rows)} Raeume, {fresh} neu gerechnet")
    return rows


def summary(rows: list) -> list:
    out = []
    for w in sorted({r["world"] for r in rows}):
        rs = [r for r in rows if r["world"] == w and not r.get("error")
              and not r.get("free")]   # Lauf T5: das offene Blatt zaehlt nicht
        med = lambda k: statistics.median(r[k] for r in rs)  # noqa: E731
        traps = [r for r in rs if r["first_move_trap"] is not None]
        out.append({
            "world": w, "rooms": len(rs),
            "no_deadly_action": sum(1 for r in rs if not r["can_die"]),
            "no_deadly_cell": sum(1 for r in rs if r["deadly_cells"] == 0),
            "states_median": med("states"), "states_min": min(r["states"] for r in rs),
            "states_max": max(r["states"] for r in rs),
            "length_median": med("length"),
            "deadly_actions_median": med("deadly_actions"),
            "deadly_share_median": round(med("deadly_share"), 3),
            "dead_ends_median": round(med("dead_ends"), 3),
            "lost_ink_actions_median": med("lost_ink_actions"),
            "rooms_with_lost_ink": sum(1 for r in rs if r["lost_ink_actions"] > 0),
            "par_le_1": sum(1 for r in rs if r["par"] <= 1),
            "par_ge_3": sum(1 for r in rs if r["par"] >= 3),
            "ink_eq_par": sum(1 for r in rs if r["ink_eq_par"]),
            "min_solutions_1": sum(1 for r in rs if r["min_solutions"] == 1),
            "trap_rooms": len(traps),
            "trap_true": sum(1 for r in traps if r["first_move_trap"]),
            "trap_tot": sum(1 for r in traps if r["trap_kind"] == "tot"),
            "trap_unloesbar": sum(1 for r in traps if r["trap_kind"] == "unloesbar"),
            "trap_umweg": sum(1 for r in traps if r["trap_kind"] == "umweg"),
            "no_deadly_step": sum(1 for r in rs if r["deadly_steps"] == 0),
            "deadly_steps_median": med("deadly_steps"),
            "hazard_share_median": round(med("hazard_share"), 3),
            "route_danger_ge_2": sum(1 for r in rs if (r["route_danger"] or 0) >= 2),
        })
    return out


def targets(rows: list) -> list:
    """Zielwerte pro Level. Rueckgabe: Liste (level, [verfehlt...]).
    Welt 1, Level 1 bis 3 sind ausgenommen (bleiben sanft). Raum 1 eines
    Levels mit Erklaerkarte ist ein Lehrraum: Fuer ihn gilt nur par >= 1 und
    dass man sterben kann; die Zielwerte gelten fuer die uebrigen Raeume."""
    import math
    out = []
    by_level: dict = {}
    for r in rows:
        if r.get("free"):
            continue  # Lauf T5, 1.2: das offene Blatt zaehlt nicht zu den Zielwerten
        by_level.setdefault(r["id"][:6], []).append(r)
    for lid in sorted(by_level):
        rs = by_level[lid]
        w, n = rs[0]["world"], rs[0]["level"]
        if w == 1 and n <= 3:
            continue
        if w not in TARGETS:
            continue  # Welt ohne Zielwerte (T1.0: Welt 4), siehe main()
        t, miss = TARGETS[w], []
        if any(r.get("error") for r in rs):
            out.append((lid, ["Fehler: " + ", ".join(r["id"] for r in rs if r.get("error"))]))
            continue
        counted = rs
        if rs[0]["teaching"]:
            counted = rs[1:]
            if rs[0]["par"] < 1:
                miss.append("Lehrraum par 0")
            # "man kann an ihr sterben" gilt, wenn der Raum eine GEFAHR lehrt
            if set(rs[0]["notes"]) & HAZARD_NOTES and rs[0]["deadly_steps"] == 0:
                miss.append("Lehrraum toetet nicht")
        k = len(counted)
        need = lambda frac: max(1, round(frac * k))  # noqa: E731  ("2 von 3" bei 2 Raeumen: 1)
        st = [r["states"] for r in counted]
        if min(st) < t["min_states"]:
            miss.append(f"Zustaende min {min(st)} < {t['min_states']}")
        if statistics.median(st) < t["median_states"]:
            miss.append(f"Zustaende Median {statistics.median(st):g} < {t['median_states']}")
        cnt = lambda f: sum(1 for r in counted if f(r))  # noqa: E731
        checks = [
            ("toedliche Schritte", cnt(lambda r: r["deadly_steps"] > 0), need(t["deadly"])),
            ("route_danger>=2", cnt(lambda r: (r["route_danger"] or 0) >= 2), need(t["rd2"])),
            ("route_danger>=3", cnt(lambda r: (r["route_danger"] or 0) >= 3), 1),
            ("Falle tot/unloesbar", cnt(lambda r: r["trap_kind"] in ("tot", "unloesbar")), need(t["traps"])),
            ("verlierbare Tinte", cnt(lambda r: r["lost_ink_actions"] > 0), need(t["lost"])),
            (f"par>={t['par_at']}", cnt(lambda r: r["par"] >= t["par_at"]), min(t["par_count"], k)),
            ("ink==par", cnt(lambda r: r["ink_eq_par"]), need(t["ink_eq"])),
        ]
        for name, have, want in checks:
            if have < want:
                miss.append(f"{name} {have}/{k}, verlangt {want}")
        de = statistics.median(r["dead_ends"] for r in counted)
        if de < t["dead_ends"]:
            miss.append(f"Sackgassen Median {de:.2f} < {t['dead_ends']}")
        lo, hi = t["length"]
        bad = [r["id"][-2:] for r in counted if not lo <= r["length"] <= hi]
        if bad:
            miss.append(f"Laenge ausserhalb {lo}-{hi}: Raum {','.join(bad)}")
        many = [r["id"][-2:] for r in rs if r["min_solutions"] > 2]
        if many:
            miss.append(f"mehr als 2 Minimalloesungen: Raum {','.join(many)}")
        if max(r["heights"] for r in rs) < 3:
            miss.append("kein Raum mit Boden auf drei Hoehen")
        out.append((lid, miss))
    for w in sorted({r["world"] for r in rows}):
        dead = [r["id"] for r in rows if r["world"] == w and r.get("trap_kind") == "tot"
                and not (w == 1 and r["level"] <= 3) and r["id"][:6] in HAND_TRAPS]
        if len(dead) > MAX_FIRST_MOVE_DEATHS:
            out.append((f"Welt {w}", [f"erster Zug toetet in {len(dead)} Raeumen (hoechstens "
                                      f"{MAX_FIRST_MOVE_DEATHS}): {', '.join(dead)}"]))
    return out


def hand_trap_levels() -> set:
    """Level, deren Fallen von Hand gesetzt sind (sie haben Irrweg-Zeilen)."""
    return {m.id for m in levels.all_manifests(os.path.join(ROOT, "game", "levels")) if m.thoughts}


HAND_TRAPS: set = set()


def main() -> int:
    global HAND_TRAPS
    HAND_TRAPS = hand_trap_levels()
    if "--room" in sys.argv:
        path = sys.argv[sys.argv.index("--room") + 1]
        r = measure(open(path, encoding="utf-8").read(), os.path.basename(path)[:-4])
        print(json.dumps(r, ensure_ascii=False, indent=1))
        return 0
    rows = measure_all((text, rid) for rid, text in all_rooms())
    if "--summary" not in sys.argv:
        print(f"{'Raum':<10} {'Groesse':>7} {'par':>3} {'ink':>3} {'Lae':>3} {'min':>3} "
              f"{'Zust.':>6} {'toedl.':>6} {'Schr.':>5} {'Anteil':>6} {'Sackg.':>6} {'verl.':>5} Falle      Mechaniken")
        for r in rows:
            if r.get("error"):
                print(f"{r['id']:<10} FEHLER {r['error']}")
                continue
            if r.get("measure"):
                print(f"{r['id']:<10} {r['size']:>7} {r['par']:>3} {r['ink']:>3} {r['length']:>3} "
                      f"{r['min_solutions']:>3} {r['measure']}")
                continue
            trap = r["trap_kind"] or "-"
            print(f"{r['id']:<10} {r['size']:>7} {r['par']:>3} {r['ink']:>3} {r['length']:>3} "
                  f"{r['min_solutions']:>3} {r['states']:>6} {r['deadly_actions']:>6} {r['deadly_steps']:>5} "
                  f"{r['deadly_share']:>6.2f} {r['dead_ends']:>6.2f} {r['lost_ink_actions']:>5} "
                  f"{trap:<9}  {','.join(r['mechanics']) or 'kern'}")
    if "--targets" in sys.argv:
        # Nur Level, die schon vom Irrweg her gebaut sind (mit --alle: alle).
        res = [(lid, miss) for lid, miss in targets(rows)
               if "--alle" in sys.argv or lid in HAND_TRAPS or lid.startswith("Welt")]
        only = [a for a in sys.argv[1:] if a.startswith("w0")]
        if only:
            res = [x for x in res if any(x[0].startswith(o) for o in only)]
        print()
        # Lauf C: In Welt 3 und 5 sind nur zwei Werte hart (HARD_ONLY), der
        # Rest ist Auskunft und zaehlt nicht als verfehlt.
        hard_res = []
        for lid, miss in res:
            w = int(lid[1:3])
            if w in HARD_ONLY:
                hard = [x for x in miss if x.startswith(HARD_ONLY[w])]
                info = [x for x in miss if x not in hard]
            else:
                hard, info = miss, []
            hard_res.append((lid, hard))
            print(f"{lid}: " + ("getroffen" if not hard else "VERFEHLT  " + "; ".join(hard))
                  + ("   (Auskunft: " + "; ".join(info) + ")" if info else ""))
        res = hard_res
        bad = sum(1 for _l, miss in res if miss)
        print(f"{len(res)} Level geprueft, {bad} mit verfehlten Zielwerten")
        # Welten im Bau: Die Zielwerte gelten fuer die Level, die es gibt; dass
        # Level fehlen, ist ein Hinweis und kein Fehler.
        manifests = levels.all_manifests(os.path.join(ROOT, "game", "levels"))
        for w in range(1, getattr(levels, "WORLD_COUNT", 0) + 1):  # --root: alter Stand ohne
            if levels.world_complete(manifests, w):
                continue
            have = sum(1 for m in manifests if not m.error and m.world == w)
            word = "HINWEIS" if w in levels.WORLDS_IN_PROGRESS else "FEHLER"
            print(f"{word} Welt {w} unvollstaendig: {have} von {levels.LEVELS_PER_WORLD} Level"
                  + (", Zielwerte vorlaeufig" if w in PROVISIONAL else "")
                  + (", noch keine Zielwerte (nicht geprueft)" if w not in TARGETS else ""))
    summ = summary(rows)
    print()
    keys = [k for k in summ[0] if k != "world"]
    print(f"{'Kennzahl':<26}" + "".join(f"{'Welt ' + str(s['world']):>9}" for s in summ))
    for k in keys:
        print(f"{k:<26}" + "".join(f"{s[k]:>9}" for s in summ))
    if "--no-json" not in sys.argv and "--root" not in sys.argv and "--room" not in sys.argv:
        with open(OUT, "w", encoding="utf-8", newline="\n") as f:
            json.dump({"summary": summ, "rooms": rows}, f, ensure_ascii=False, indent=1)
        print(f"\n{len(rows)} Raeume -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
