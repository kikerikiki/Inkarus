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
  python tools/solver/check_challenge.py --root <checkout> [--no-json]
      misst einen anderen Stand des Repos mit DESSEN Regeln und Raeumen
      (Gegenprobe gegen einen alten Commit per git worktree)
  python tools/solver/check_challenge.py --room <datei>   ein einzelner Raum
"""

from __future__ import annotations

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

DEADLY_CELLS = "x^~fkLz"
MAX_STATES = 400_000
OUT = os.path.join(HERE, "challenge.json")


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


def measure(text: str, rid: str) -> dict:
    d = solver.parse(text, rid)
    grid = rooms_lib.grid_of(text)
    r = {
        "id": rid, "world": int(rid[1:3]), "level": int(rid[4:6]),
        "room": int(rid[7:9]), "size": f"{d.cols}x{d.rows}",
        "cells": sum(1 for row in grid for ch in row if ch != "#"),
        "mechanics": sorted(rooms_lib.mechanics_of(text)),
        "ink": d.ink, "error": d.error,
        "deadly_cells": sum(row.count(ch) for row in grid for ch in DEADLY_CELLS),
    }
    if d.error:
        return r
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


def summary(rows: list) -> list:
    out = []
    for w in sorted({r["world"] for r in rows}):
        rs = [r for r in rows if r["world"] == w and not r.get("error")]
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


def main() -> int:
    if "--room" in sys.argv:
        path = sys.argv[sys.argv.index("--room") + 1]
        r = measure(open(path, encoding="utf-8").read(), os.path.basename(path)[:-4])
        print(json.dumps(r, ensure_ascii=False, indent=1))
        return 0
    rows = [measure(text, rid) for rid, text in all_rooms()]
    if "--summary" not in sys.argv:
        print(f"{'Raum':<10} {'Groesse':>7} {'par':>3} {'ink':>3} {'Lae':>3} {'min':>3} "
              f"{'Zust.':>6} {'toedl.':>6} {'Schr.':>5} {'Anteil':>6} {'Sackg.':>6} {'verl.':>5} Falle      Mechaniken")
        for r in rows:
            if r.get("error"):
                print(f"{r['id']:<10} FEHLER {r['error']}")
                continue
            trap = r["trap_kind"] or "-"
            print(f"{r['id']:<10} {r['size']:>7} {r['par']:>3} {r['ink']:>3} {r['length']:>3} "
                  f"{r['min_solutions']:>3} {r['states']:>6} {r['deadly_actions']:>6} {r['deadly_steps']:>5} "
                  f"{r['deadly_share']:>6.2f} {r['dead_ends']:>6.2f} {r['lost_ink_actions']:>5} "
                  f"{trap:<9}  {','.join(r['mechanics']) or 'kern'}")
    summ = summary(rows)
    print()
    keys = [k for k in summ[0] if k != "world"]
    print(f"{'Kennzahl':<26}" + "".join(f"{'Welt ' + str(s['world']):>9}" for s in summ))
    for k in keys:
        print(f"{k:<26}" + "".join(f"{s[k]:>9}" for s in summ))
    if "--no-json" not in sys.argv and "--root" not in sys.argv:
        with open(OUT, "w", encoding="utf-8", newline="\n") as f:
            json.dump({"summary": summ, "rooms": rows}, f, ensure_ascii=False, indent=1)
        print(f"\n{len(rows)} Raeume -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
