#!/usr/bin/env python3
"""Regeltests Runde 6, Phase 1: R1 (toedliche Zellen sind begehbar),
R2 (der letzte Wurf loest Inky auf), R3 (schlechte Wuerfe sind erlaubt).
Je Regel mindestens zwei Positiv- und zwei Negativfaelle.
Exit-Code 0 nur, wenn alle Erwartungen stimmen.

Aufruf: python tools/solver/test_death.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

PLAYER, STATUES, FILLED, SPENT, DEAD, WON = 0, 1, 3, 9, 10, 11
fails = 0


def lvl(text, ink=1, extra=""):
    return solver.parse(f"# par: 0\n# ink: {ink}\n{extra}{text.strip()}\n", "t")


def run(d, actions):
    """Fuehrt Aktionen aus; None, sobald eine ungueltig ist."""
    s = solver.start_state(d)
    for a in actions:
        if a[0] == "m":
            s = solver.apply_move(d, s, a[1])
        elif a[0] == "c":
            s = solver.apply_climb(d, s, a[1])
        elif a[0] == "t":
            s = solver.apply_throw(d, s, a[1])
        else:
            s = solver.apply_suck(d, s, a[1])
        if s is None:
            return None
    return s


def check(name, ok):
    global fails
    print(("OK   " if ok else "FAIL ") + name)
    if not ok:
        fails += 1


def dead(s):
    return s is not None and s[DEAD]


def alive(s):
    return s is not None and not s[DEAD]


R, L = ("m", 1), ("m", -1)

# ------------------------------------------------------------------ R1
print("R1: toedliche Zellen sind begehbar")
puddle = lvl("""
######
#S~.E#
######
""")
check("+ Schritt in die ungefuellte Pfuetze ist gueltig und toetet", dead(run(puddle, [R])))
eraser = lvl("""
######
#Sx.E#
######
""")
check("+ Schritt in den Radiergummi ist gueltig und toetet", dead(run(eraser, [R])))
zone = lvl("""
######
#Sf.E#
######
""")
check("+ Schritt in die Sperrzone toetet", dead(run(zone, [R])))
press = lvl("""
#######
#S.z.E#
#######
""")
press1 = lvl("""
######
#Sz.E#
######
""")
check("+ Presse: beim Stempeltakt darunter toetet", dead(run(press1, [R])))
light = lvl("""
#######
#S.L.E#
#######
""")
light1 = lvl("""
######
#SL.E#
######
""")
check("+ Lichtfalle: im falschen Takt toetet", dead(run(light1, [R])))
check("- gesperrte Lichtfalle (ungerader Takt) ist fest: Schritt ungueltig, kein Tod", run(light, [R, R]) is None)
pit = lvl("""
#####
#S.E#
##.##
##x##
#####
""")
check("+ in den Schacht mit Radiergummi laufen toetet", dead(run(pit, [R])))
floor_puddle = lvl("""
######
#S..E#
##~###
######
""")
check("+ in die Pfuetze im Boden fallen toetet", dead(run(floor_puddle, [R])))
check("- gefuellte Pfuetze traegt und ist harmlos", alive(run(floor_puddle, [("t", (2, 1)), R, R])))
check("- Schritt in die Wand bleibt ungueltig", run(puddle, [L]) is None)
spikes = lvl("""
######
#S^.E#
######
""")
check("+ Dornen seitlich betreten toetet", dead(run(spikes, [R])))
check("- ein Echo auf den Dornen... gibt es nicht: der Wurf geht verloren, Dornen bleiben toedlich",
      dead(run(lvl("""
######
#S^.E#
######
""", ink=2), [("t", (2, 1)), R])))
check("- Presse unten (ungerader Takt) ist fest: Schritt ungueltig, kein Tod", run(press, [R, R]) is None)
check("- die Loesungssuche liefert nie einen toten Zustand",
      all(not n[DEAD] for d in (puddle, eraser, zone, press, pit)
          for _a, n in solver.successors(d, solver.start_state(d))))
check("- all_actions enthaelt den toedlichen Schritt, successors nicht",
      any(n[DEAD] for _a, n in solver.all_actions(eraser, solver.start_state(eraser))))

# ------------------------------------------------------------------ R2
print("R2: der letzte Wurf loest Inky auf")
room = lvl("""
#######
#.....#
#S...E#
#######
""", ink=1)
s = run(room, [("t", (3, 2)), ("t", (2, 2))])
check("+ Wurf ueber das Budget ist gueltig und toetet", dead(s))
check("+ das Echo landet trotzdem (zwei Echos stehen)", s is not None and len(s[STATUES]) == 2)
zero = lvl("""
#######
#S...E#
#######
""", ink=0)
check("+ Budget 0: schon der erste Wurf loest auf", dead(run(zero, [("t", (2, 1))])))
sauger = lvl("""
#######
#SV..E#
#######
""", ink=0)
check("+ Tintensauger ohne verfuegbare Tinte loest auf", dead(run(sauger, [R])))
check("- Wurf innerhalb des Budgets toetet nicht", alive(run(room, [("t", (2, 2))])))
check("- werfen, zurueckholen, wieder werfen toetet nicht",
      alive(run(room, [("t", (2, 2)), ("s", (2, 2)), ("t", (3, 2))])))
check("- ausser Reichweite bleibt ungueltig, auch ohne Tinte",
      run(lvl("""
#########
#S.....E#
#########
""", ink=0), [("t", (6, 1))]) is None)
check("- par bleibt: die Suche wirft nie ueber das Budget",
      all(n[SPENT] <= 1 for _a, n in solver.successors(room, run(room, [("t", (2, 2))]), 1)))

# ------------------------------------------------------------------ R3
print("R3: schlechte Wuerfe sind erlaubt")
bad = lvl("""
#######
#S.x.E#
#######
""", ink=2)
s = run(bad, [("t", (3, 1))])
check("+ Wurf direkt auf den Radiergummi: gueltig, Echo weg, Tinte verbraucht",
      alive(s) and len(s[STATUES]) == 0 and s[SPENT] == 1)
check("+ die verlorene Tinte kommt nicht zurueck (nichts zum Zurueckholen)",
      s is not None and not any(a[0] == "s" for a, _n in solver.all_actions(bad, s)))
shaft = lvl("""
#######
#S...E#
###.###
###^###
#######
""", ink=2)
s = run(shaft, [("t", (3, 1))])
check("+ Wurf in den Schacht auf Dornen: Echo verloren", alive(s) and len(s[STATUES]) == 0 and s[SPENT] == 1)
hole = lvl("""
#######
#S...E#
###.###
""", ink=2)
s = run(hole, [("t", (3, 1))])
check("+ Wurf, der aus dem Raum faellt: Echo verloren", alive(s) and len(s[STATUES]) == 0 and s[SPENT] == 1)
check("+ verlorener Wurf mit dem letzten Stueck loest auf",
      dead(run(lvl("""
#######
#S.x.E#
#######
""", ink=1), [("t", (4, 1)), ("t", (3, 1))])))
check("+ verlorener Wurf dreht den Takt", s is not None and s[8] == 1)
check("- Wurf auf den Ausgang bleibt ungueltig", run(bad, [("t", (5, 1))]) is None)
check("- Wurf auf die eigene Zelle bleibt ungueltig", run(bad, [("t", (1, 1))]) is None)
check("- Wurf in die Wand bleibt ungueltig", run(bad, [("t", (2, 0))]) is None)
plate = lvl("""
#######
#S.P.E#
#######
""", ink=2)
check("- Platte als direktes Ziel bleibt ungueltig", run(plate, [("t", (3, 1))]) is None)
wall = lvl("""
#######
#S#x.E#
#######
""", ink=2)
check("- ohne Sichtlinie bleibt ungueltig", run(wall, [("t", (3, 1))]) is None)
dots = lvl("""
#######
#S.xoE#
#######
""", ink=2)
check("- Punkte-Regel: mit 'o' im Raum ist 'x' kein Ziel", run(dots, [("t", (3, 1))]) is None)

# ------------------------------------------------------------------ T
# Runde 6, Phase 5a: Eine Tuer schliesst nie auf etwas (solver.door_open).
print("T: eine Tuer bleibt verklemmt offen, solange etwas in ihr steckt")


def door_open_at(d, s, cell):
    return solver.door_open(d, solver.W(s), cell)


def with_obj(s, index, cell, value=None):
    """Zustand mit einem zusaetzlichen Objekt (1 Statue, 4 Block, 5 Brocken)."""
    t = list(s)
    t[index] = frozenset(set(t[index]) | {cell if value is None else (cell, value)})
    return tuple(t)


WETROOM = "# wet: on\n# wet_actions: 4\n"
door = lvl("""
#########
#S.P.D.E#
#########
""", extra=WETROOM)
DOOR = (5, 1)
s = run(door, [R, R])
check("- Platte gedrueckt: Tuer offen", door_open_at(door, s, DOOR))
check("- Platte verlassen, Tuerzelle leer: Tuer zu und fest",
      not door_open_at(door, run(door, [R, R, R]), DOOR)
      and run(door, [R, R, R, R]) is None)
s = run(door, [R, R, ("t", (4, 1)), R])
check("+ nasses Echo von der Platte aus in die Tuer geschoben: die Tuer bleibt offen",
      s is not None and DOOR in dict(s[2]) and s[PLAYER] == (4, 1)
      and door_open_at(door, s, DOOR))
s2 = run(door, [R, R, ("t", (4, 1)), R, R])
check("+ das Echo laesst sich aus der verklemmten Tuer schieben, Inky steht dann in ihr",
      s2 is not None and s2[PLAYER] == DOOR and (6, 1) in dict(s2[2])
      and door_open_at(door, s2, DOOR))
s3 = run(door, [R, R, ("t", (4, 1)), R, R, L])
check("- Inky geht aus der Tuer zurueck: Zelle frei, Tuer faellt zu",
      s3 is not None and not door_open_at(door, s3, DOOR)
      and solver.apply_move(door, s3, 1) is None)
s = run(door, [R, R, ("t", (5, 1)), R])
check("+ nasses Echo direkt in die offene Tuer geworfen: verklemmt sie genauso",
      s is not None and door_open_at(door, s, DOOR)
      and solver.apply_move(door, s, 1) is not None)
s4 = run(door, [R, R, ("t", (5, 1)), R, ("s", (5, 1))])
check("- Echo aus der Tuer zurueckgeholt: Tuer faellt zu",
      s4 is not None and not door_open_at(door, s4, DOOR)
      and solver.apply_move(door, s4, 1) is None)
dry = lvl("""
#########
#S.P.D.E#
#########
""", extra="# wet: on\n# wet_actions: 1\n")
s = run(dry, [R, R, ("t", (5, 1)), R])
check("- getrocknetes Echo in der Tuer: Tuer offen, aber das Echo versperrt sie (nicht schiebbar)",
      s is not None and DOOR in s[STATUES] and door_open_at(dry, s, DOOR)
      and solver.is_solid(dry, solver.W(s), DOOR)
      and solver.apply_move(dry, s, 1) is None)
check("- eine geschlossene Tuer ist kein Schiebeziel: nichts geht in sie hinein",
      run(lvl("""
##########
#S.P..D.E#
##########
""", extra=WETROOM), [R, R, R, ("t", (5, 1)), R]) is None)
plain = lvl("""
#########
#S.P.D.E#
#########
""")
base = run(plain, [R, R, R])  # Inky auf (4,1), Platte frei
for index, word in ((4, "Block"), (5, "Brocken")):
    s = with_obj(base, index, DOOR)
    n = solver.apply_move(plain, s, 1)
    check(f"+ {word} in der Tuerzelle haelt sie offen und laesst sich hinausschieben; Inky folgt",
          door_open_at(plain, s, DOOR) and n is not None and n[PLAYER] == DOOR
          and DOOR not in n[index])
s = with_obj(base, 1, DOOR)
check("- trockenes Echo in der Tuerzelle: offen gezeichnet, fuer Inky versperrt",
      door_open_at(plain, s, DOOR) and solver.apply_move(plain, s, 1) is None)
blockroom = lvl("""
##########
#SBP.D..E#
##########
""")
s = run(blockroom, [R, R, R, R])
check("+ Block ueber die Platte in die Tuer geschoben und hindurch: gueltig",
      s is not None and s[PLAYER] == DOOR and (6, 1) in s[4])
check("- ohne etwas in der Tuerzelle fuehrt kein Weg hindurch (Raum ohne Block unloesbar)",
      solver.bfs(plain, 1)[0] is None)
check("+ Raum mit nasser Tinte ist nur ueber die verklemmte Tuer loesbar (8 Aktionen)",
      solver.bfs(door, 1)[0] == 8)

print(f"== {fails} Fehler ==")
sys.exit(1 if fails else 0)
