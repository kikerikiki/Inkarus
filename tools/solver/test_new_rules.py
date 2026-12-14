#!/usr/bin/env python3
"""Regeltests Lauf A, A2 und Lauf B, Teil 0: die neuen Mechaniken von Welt 3 (Origami) und
Welt 5 (Tuschebild). Je Mechanik Grundfall, Grenzfall und Zusammenspiel,
dazu die Faelle aus PLAN.md 2.4 und die ausgelegten Zweifelsfaelle.
Exit-Code 0 nur, wenn alle Erwartungen stimmen.

Aufruf: python tools/solver/test_new_rules.py [--export]
  --export  schreibt jeden hier benutzten Testraum nach
            tools/solver/parity/new_rule_cases.txt. parity_dump.gd und
            parity_check.py vergleichen ueber diese Raeume den Zustandsraum
            von Spiel und Solver (Spuren "case_NNN#voll").
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402

PLAYER, STATUES, WET, FILLED, BLOCKS, BOULDERS = 0, 1, 2, 3, 4, 5
TICK, SPENT, DEAD, WON, DROP = 8, 9, 10, 11, 12
SHIPS, KOI, BAMBOO, STROKES, AWAKE = 13, 14, 15, 16, 17
fails = 0
count = 0
section = ""
per_section: dict = {}


CASES: list = []


def lvl(text, ink=3, extra=""):
    full = f"# par: 0\n# ink: {ink}\n{extra}{text.strip()}\n"
    d = solver.parse(full, "t")
    assert not d.error, d.error
    if full not in CASES:
        CASES.append(full)
    return d


def run(d, actions, start=None):
    """Fuehrt Aktionen aus; None, sobald eine ungueltig ist."""
    s = solver.start_state(d) if start is None else start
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


def reach(d, cap=3000):
    """Alle erreichbaren, nicht beendeten Zustaende (hoechstens `cap`)."""
    start = solver.start_state(d)
    seen = {solver.key_of(start)}
    todo = [start]
    for q in todo:
        if len(todo) > cap:
            break
        for _a, n in solver.all_actions(d, q):
            if not n[DEAD] and not n[WON] and solver.key_of(n) not in seen:
                seen.add(solver.key_of(n))
                todo.append(n)
    return todo


def head(name):
    global section
    section = name
    per_section[name] = 0
    print(name)


def check(name, ok):
    global fails, count
    count += 1
    per_section[section] += 1
    print(("OK   " if ok else "FAIL ") + name)
    if not ok:
        fails += 1


def dead(s):
    return s is not None and s[DEAD]


def alive(s):
    return s is not None and not s[DEAD]


def won(s):
    return s is not None and bool(s[WON])


def at(s, cell):
    return s is not None and not s[DEAD] and s[PLAYER] == cell


def solid(d, s, cell):
    return solver.is_solid(d, solver.W(s), cell)


def fold(d, s, cell):
    return solver.fold_solid(d, solver.W(s), cell)


def strokes(s):
    return dict(s[STROKES])


def bamboo(s):
    return dict(s[BAMBOO])


def awake(s):
    return s is not None and set(s[AWAKE])


def T(x, y):
    return ("t", (x, y))


def S(x, y):
    return ("s", (x, y))


R, L, UP, DN = ("m", 1), ("m", -1), ("c", -1), ("c", 1)

# ====================================================================== W3
head("Faltboden U/W")
FOLD = """
#########
#.......#
#S.P...E#
#####U###
#####x###
#########
"""
f = lvl(FOLD)
s = run(f, [R, R])
check("Grundfall: Inky auf der Platte faltet den Boden auf", fold(f, s, (5, 3)) and solid(f, s, (5, 3)))
check("Platte frei: der Boden ist Luft, Inky faellt hindurch und stirbt",
      not fold(f, run(f, [R, R, R]), (5, 3)) and dead(run(f, [R, R, R, R])))
s = run(f, [T(3, 1)])
check("ein Echo auf der Platte haelt den Boden: Inky geht hinueber und gewinnt",
      s is not None and (3, 2) in s[STATUES] and fold(f, s, (5, 3))
      and won(run(f, [T(3, 1), R, R, R, R, R, R])))
check("fester Faltboden ist kein Wurfziel", solver.throw_outcome(f, run(f, [R, R]), (5, 3)) is None)
check("offener Faltboden ist Luft: der Wurf faellt hindurch (hier in den Radiergummi, R3)",
      solver.throw_outcome(f, run(f, [R, R, R]), (5, 3)) == ("lost", (5, 4), (5, 3)))
f2 = lvl("""
#########
#.......#
#S.P...E#
#####U###
#####.###
#########
""")
check("Wuerfe gehen durch offenen Faltboden hindurch",
      solver.throw_outcome(f2, run(f2, [R, R, R]), (5, 2)) == ("rest", (5, 4), (5, 2)))
check("auf festem Faltboden bleibt das Echo liegen",
      solver.throw_outcome(f2, run(f2, [R, R]), (5, 2)) == ("rest", (5, 2), (5, 2)))
s = run(f2, [R, R, T(5, 2), R])
check("Platte frei: der Boden klappt weg, das Echo darauf faellt",
      s is not None and s[STATUES] == frozenset({(5, 4)}))
INTO = """
#########
#.......#
#S.U.P.E#
#########
"""
g = lvl(INTO)
s = run(g, [R, R, T(5, 1)])
check("Grenzfall: er faltet sich nicht in Inky hinein (Platte gedrueckt, Inky in der Zelle: offen)",
      s is not None and (5, 2) in s[STATUES] and s[PLAYER] == (3, 2) and not fold(g, s, (3, 2)))
s = run(g, [R, R, T(5, 1), R])
check("Inky geht hinaus: die Zelle ist frei, der Boden faltet sich auf",
      at(s, (4, 2)) and fold(g, s, (3, 2)) and solid(g, s, (3, 2)))
s = run(g, [T(3, 2), R, R, R, R])
check("er faltet sich nicht in ein Echo hinein (Echo in der Zelle, Inky auf der Platte)",
      at(s, (5, 2)) and (3, 2) in s[STATUES] and not fold(g, s, (3, 2)))
s2 = run(g, [T(3, 2), R, R, R, R, S(3, 2)])
check("Echo zurueckgeholt: der Boden faltet sich auf", s2 is not None and fold(g, s2, (3, 2)))
WETROOM = "# wet: on\n# wet_actions: 2\n"
PLATE_NEAR = """
#########
#.......#
#S.P.U.E#
#########
"""
gw = lvl(PLATE_NEAR, extra=WETROOM)
s = run(gw, [T(3, 1), R])
check("nasses Echo auf der Platte faltet nichts auf",
      s is not None and (3, 2) in dict(s[WET]) and not fold(gw, s, (5, 2)))
s = run(gw, [T(3, 1), R, L])
check("getrocknet drueckt es die Platte: der Boden ist fest",
      s is not None and (3, 2) in s[STATUES] and fold(gw, s, (5, 2)))
both = lvl("""
#########
#.......#
#S.P.D.E#
####U####
####x####
#########
""")
s = run(both, [R, R])
check("Zusammenspiel: dieselbe Platte oeffnet die Tuer und faltet den Boden",
      fold(both, s, (4, 3)) and solver.door_open(both, solver.W(s), (5, 2)))
check("verlaesst Inky die Platte, klappt der Boden unter ihm weg (beides zugleich ist falsch)",
      dead(run(both, [R, R, R])))
two = lvl("""
#########
#.......#
#SP.Q..E#
###U#W###
###x#x###
#########
""")
s = run(two, [R])
check("zwei Gruppen: P faltet nur U, Q nur W", fold(two, s, (3, 3)) and not fold(two, s, (5, 3)))
blockf = lvl("""
#########
#SBP...E#
#####U###
#####x###
#########
""")
check("ein Block auf der Platte haelt den Faltboden", fold(blockf, run(blockf, [R]), (5, 2)))
s = run(blockf, [R, R, R])
check("der Block auf dem Faltboden faellt, sobald die Platte frei wird (hier in den Radiergummi)",
      at(s, (4, 1)) and not s[BLOCKS] and not fold(blockf, s, (5, 2)))
inv = lvl(FOLD, extra="# fold: inverse\n")
check("fold: inverse: ohne gedrueckte Platte fest", fold(inv, solver.start_state(inv), (5, 3)))
check("fold: inverse: Platte gedrueckt klappt ihn WEG", not fold(inv, run(inv, [R, R]), (5, 3)))
check("fold: inverse: ein Echo auf der Platte macht den Boden zur Falle (Inky stirbt)",
      dead(run(inv, [T(3, 1), R, R, R, R])))
ginv = lvl(INTO, extra="# fold: inverse\n")
check("fold: inverse: fest ist er eine Wand (Schritt hinauf statt hinein)",
      at(run(ginv, [R, R]), (3, 1)))
s = run(ginv, [R, R, T(5, 1)])
check("fold: inverse: Echo auf die Platte, der Boden klappt unter Inky weg, er steht in der Zelle",
      at(s, (3, 2)) and not fold(ginv, s, (3, 2)))
s = run(ginv, [R, R, T(5, 1), S(5, 2)])
check("fold: inverse: Platte wieder frei, aber Inky steht in der Zelle: sie bleibt offen",
      at(s, (3, 2)) and not fold(ginv, s, (3, 2)))
check("fold: inverse: geht er hinaus, faltet sich der Boden wieder auf",
      fold(ginv, run(ginv, [R, R, T(5, 1), S(5, 2), R]), (3, 2)))
LOSROOM = """
#########
#S.U.P.E#
#########
"""
check("offener Faltboden sperrt die Sichtlinie nicht",
      solver.throw_outcome(lvl(LOSROOM), solver.start_state(lvl(LOSROOM)), (4, 1)) is not None)
check("fester Faltboden sperrt die Sichtlinie wie eine Wand",
      solver.throw_outcome(lvl(LOSROOM, extra="# fold: inverse\n"),
                           solver.start_state(lvl(LOSROOM, extra="# fold: inverse\n")), (4, 1)) is None)

OWNT = """
#########
#.......#
#S......#
###.....#
###P...E#
###U#####
###x#####
#########
"""
own = lvl(OWNT)
s = run(own, [T(3, 2)])
check("0.8: ein fallendes Echo landet auf der Platte ueber ihrem Faltboden und haelt ihn",
      s is not None and s[STATUES] == frozenset({(3, 4)}) and fold(own, s, (3, 5)))
check("0.8: die Vorschau nennt die Plattenzelle als Endzelle",
      solver.throw_outcome(own, solver.start_state(own), (3, 2)) == ("rest", (3, 4), (3, 2)))
ownw = lvl(OWNT, extra=WETROOM)
s = run(ownw, [T(3, 2)])
check("0.8: ein nasses Echo drueckt keine Platte und faellt hindurch (hier in den Radiergummi)",
      s is not None and not s[WET] and not s[STATUES] and s[SPENT] == 1)
ownq = lvl(OWNT.replace("P", "Q"))
check("0.8: fremde Gruppe: durch den Boden der anderen Platte faellt es weiter",
      solver.throw_outcome(ownq, solver.start_state(ownq), (3, 2)) == ("lost", (3, 6), (3, 2)))
owni = lvl(OWNT, extra="# fold: inverse\n")
check("0.8: fold: inverse: das Gewicht auf der Platte OEFFNET den Boden, es faellt hindurch",
      solver.throw_outcome(owni, solver.start_state(owni), (3, 2)) == ("rest", (3, 4), (3, 2))
      and not run(owni, [T(3, 2)])[STATUES])
ownf = lvl("""
#########
#S......#
##......#
###P...E#
###U#####
#########
""")
s = run(ownf, [R, R])
check("0.8: Inky faellt auf die Platte und steht (wie bisher); geht er, klappt der Boden weg",
      at(s, (3, 3)) and fold(ownf, s, (3, 4)) and not fold(ownf, run(ownf, [R, R, R]), (3, 4)))
ownb = lvl("""
#########
#SB.....#
###.....#
###P...E#
###U#####
###x#####
#########
""")
s = run(ownb, [R])
check("0.8: ein hinuntergeschobener Block landet auf der Platte und haelt den Boden",
      s is not None and s[BLOCKS] == frozenset({(3, 3)}) and fold(ownb, s, (3, 4)))
owno = lvl("""
#########
#SO.....#
###....##
###P....#
###U####E
###x#####
#########
""")
s = run(owno, [R])
check("0.8 mit R1 A9: ein Brocken faellt in der ersten Zelle ohne Boden und bleibt liegen, auch neben einer Platte",
      s is not None and s[BOULDERS] == frozenset({(3, 3)}))
ownr = lvl("""
#########
#SO.P...#
####U#.##
####x###E
#########
""")
s = run(ownr, [R])
check("R1 A9: er rollt ueber seine Platte, ihr Faltboden traegt ihn; hinter ihr faellt er in die Grube",
      s is not None and s[BOULDERS] == frozenset({(6, 2)}))
owng = lvl("""
##########
#........#
#S...P..E#
##)##U####
#####x####
##########
""")
s = run(owng, [T(2, 2)])
check("0.8: auch ein geschleudertes Echo landet auf der Platte und haelt ihren Boden",
      s is not None and s[STATUES] == frozenset({(5, 2)}) and fold(owng, s, (5, 3)))
check("0.8: Inky vom Frosch auf dieselbe Platte geschleudert: er steht",
      at(run(owng, [R]), (5, 2)))
cross = lvl("""
##########
#........#
#S.P.Q..E#
###W#U####
###x#x####
##########
""")
s = run(cross, [T(3, 1)])
check("0.8: zwei Platten ueber den Boeden der anderen: allein faellt das Echo durch den fremden Boden",
      s is not None and not s[STATUES])
check("0.8: auch Inky faellt durch den fremden Boden (tot im Radiergummi)", dead(run(cross, [R, R])))
double = lvl("""
#########
#S......#
##......#
###P....#
###P...E#
###U#####
###x#####
#########
""")
s = run(double, [T(3, 2)])
check("0.8: zwei Platten uebereinander: es landet auf der unteren", s is not None
      and s[STATUES] == frozenset({(3, 4)}) and fold(double, s, (3, 5)))
held = lvl("""
##########
#........#
#.S.P...E#
#Q##W#####
####x#####
##########
""", extra="# radius: 6\n")
s = run(held, [L, T(4, 1)])
check("0.8: haelt Inky die fremde Platte gedrueckt, traegt der Boden das Echo auf der Platte darueber; "
      "geht er, faellt es", s is not None and (4, 2) in s[STATUES] and fold(held, s, (4, 3))
      and not run(held, [L, T(4, 1), R])[STATUES])

# ---------------------------------------------------------------------
head("Papierschiff b")
SHIP = """
##########
#S......E#
##b~~~~###
##########
"""
sh = lvl(SHIP)
s = run(sh, [R])
check("Grundfall: aufsteigen, das Schiff faehrt bis ans Ende des Wassers (eine Aktion)",
      at(s, (6, 1)) and s[SHIPS] == frozenset({(6, 2)}) and s[TICK] == 1)
check("absteigen und zum Ausgang: 3 Aktionen", solver.bfs(sh, 0)[0] == 3)
s = run(sh, [R, R, L])
check("Rueckfahrt: vom anderen Ufer wieder aufsteigen faehrt zurueck",
      at(s, (2, 1)) and s[SHIPS] == frozenset({(2, 2)}))
s = run(sh, [T(4, 1), R])
check("Fahrt endet an gefuelltem Wasser", at(s, (3, 1)) and s[SHIPS] == frozenset({(3, 2)})
      and (4, 2) in s[FILLED])
check("vom Schiff auf das gefuellte Wasser gehen, dahinter ertrinken",
      at(run(sh, [T(4, 1), R, R]), (4, 1)) and dead(run(sh, [T(4, 1), R, R, R])))
s = run(lvl("""
##########
#S......E#
##b~~b~###
##########
"""), [R])
check("Fahrt endet an einem zweiten Schiff", at(s, (4, 1)) and s[SHIPS] == frozenset({(4, 2), (5, 2)}))
s = run(lvl("""
##########
#S...#..E#
##b~~~~###
##########
"""), [R])
check("Fahrt endet an einer Wand ueber dem Wasser (Zelle darueber nicht frei)",
      at(s, (4, 1)) and s[SHIPS] == frozenset({(4, 2)}))
s = run(lvl("""
##########
#S...x..E#
##b~~~~###
##########
"""), [R])
check("Fahrt in eine toedliche Zelle toetet (R1)", dead(s) and s[PLAYER] == (5, 1)
      and s[SHIPS] == frozenset({(5, 2)}))
s = run(lvl("""
##########
#S..^...E#
##b~~~~###
##########
"""), [R])
check("Fahrt in Dornen toetet", dead(s) and s[PLAYER] == (4, 1))
fallship = lvl("""
##########
#S.......#
##......E#
##b~~~####
##########
""")
s = run(fallship, [R])
check("kein Start bei Fall von oben: Inky landet auf dem Schiff, es faehrt nicht",
      at(s, (2, 2)) and s[SHIPS] == frozenset({(2, 3)}))
cargo = lvl("""
##########
#........#
#S......E#
##b~~~~###
##########
""")
s = run(cargo, [T(2, 2)])
check("Tinte auf dem Schiff bleibt obenauf und fuellt das Wasser nicht",
      s is not None and (2, 2) in s[STATUES] and not s[FILLED])
s = run(cargo, [T(2, 2), R])
check("0.5: Schritt auf ein Echo auf dem Schiff startet die Fahrt mit Echo und Inky",
      at(s, (6, 1)) and s[STATUES] == frozenset({(6, 2)}) and s[SHIPS] == frozenset({(6, 3)})
      and s[TICK] == 2)
check("0.5: ein Echo allein auf dem Schiff ist kein Anker mehr: Fracht hinueber, absteigen, zurueckholen",
      at(run(cargo, [T(2, 2), R, R, S(6, 2)]), (7, 2)) and won(run(cargo, [T(2, 2), R, R, S(6, 2), R])))
s = run(cargo, [T(2, 2), R, R, L])
check("0.5: vom anderen Ufer wieder aufsteigen faehrt mit der Fracht zurueck",
      at(s, (2, 1)) and s[STATUES] == frozenset({(2, 2)}) and s[SHIPS] == frozenset({(2, 3)}))
check("Wurf auf die Schiffszelle selbst ist ungueltig (fest)",
      solver.throw_outcome(cargo, solver.start_state(cargo), (2, 3)) is None)
s = run(lvl("""
##########
#S..*E...#
##b~~~~###
##########
"""), [R])
check("ueberfahrener Tropfen wird eingesammelt, der Ausgang beendet die Fahrt mit Sieg",
      won(s) and s[DROP] and s[PLAYER] == (5, 1) and s[SHIPS] == frozenset({(5, 2)}))
s = run(lvl("""
########
#......#
#Sb~~#E#
########
"""), [R])
check("Aufsteigen ueber eine Stufe startet die Fahrt auch (das Schiff ist nicht schiebbar)",
      at(s, (4, 1)) and s[SHIPS] == frozenset({(4, 2)}))
s = run(lvl("""
##########
#SO....#E#
###b######
##########
"""), [R])
check("ein Brocken rollt ueber das Schiff wie ueber Boden",
      s is not None and s[BOULDERS] == frozenset({(6, 1)}))
s = run(lvl("""
##########
#S.B....E#
###b~~~###
##########
"""), [R, R])
check("Block vom Schiff geschoben (er versinkt), Inky steht mit dem Schritt auf dem Schiff und faehrt",
      at(s, (6, 1)) and not s[BLOCKS] and s[SHIPS] == frozenset({(6, 2)}))
s = run(lvl("""
##########
#S...L..E#
###b~~~###
##########
"""), [R, R])
check("0.1: die Schere ist nie fest: auch bei ungeradem Takt geht die Fahrt hindurch",
      at(s, (6, 1)) and s[SHIPS] == frozenset({(6, 2)}))
s = run(lvl("""
##########
#S..L...E#
##b~~~~###
##########
"""), [R])
check("0.1: Fahrt durch die Schere in einer Aktion, die ungerade endet: durchgefahren ist frei",
      at(s, (6, 1)) and s[SHIPS] == frozenset({(6, 2)}))
s = run(lvl("""
##########
#S..L#..E#
##b~~~~###
##########
"""), [R])
check("0.1: endet die Fahrt IN der Schere und die Aktion ungerade, stirbt Inky", dead(s))
s = run(lvl("""
##########
#S...D..E#
##b~~~~###
##########
"""), [R])
check("Schiff unter einer geschlossenen Tuer: die Fahrt haelt davor", at(s, (4, 1)))
low = lvl("""
##########
#...#....#
#S......E#
##b~~~~###
##########
""")
s = run(low, [T(2, 2), R])
check("0.5: die ganze Saeule braucht Platz: Inkys Zelle waere Wand, die Fahrt haelt davor",
      at(s, (3, 1)) and s[STATUES] == frozenset({(3, 2)}) and s[SHIPS] == frozenset({(3, 3)}))
check("0.5: ohne Fracht faehrt das Schiff unter derselben Wand hindurch", at(run(low, [R]), (6, 2)))
tall = lvl("""
##########
#........#
#S.......#
##......E#
##b~~~~###
##########
""")
s = run(tall, [T(2, 3), T(2, 2), R])
check("0.5: jede Hoehe der Saeule zaehlt: Echo auf Echo auf dem Schiff, Stufe hinauf, alles faehrt",
      at(s, (6, 1)) and s[STATUES] == frozenset({(6, 3), (6, 2)}) and s[SHIPS] == frozenset({(6, 4)}))
s = run(tall, [T(2, 3), R])
check("0.5: ebener Schritt auf die Saeule startet auch",
      at(s, (6, 2)) and s[STATUES] == frozenset({(6, 3)}) and s[SHIPS] == frozenset({(6, 4)}))
s = run(tall, [R])
check("0.5: wer von oben auf das Schiff faellt, faehrt nicht", at(s, (2, 3)) and s[SHIPS] == frozenset({(2, 4)}))
fallc = lvl("""
##########
#S.......#
##.......#
##......E#
##b~~~~###
##########
""")
s = run(fallc, [T(2, 2), R])
check("0.5: wer von oben auf die Fracht faellt, faehrt auch nicht",
      at(s, (2, 2)) and s[STATUES] == frozenset({(2, 3)}) and s[SHIPS] == frozenset({(2, 4)}))
blockc = lvl("""
##########
#........#
#S.B....E#
###b~~~###
##########
""")
s = run(blockc, [R, R])
check("0.5: etwas vom Schiff geschoben (es versinkt im Wasser) und selbst gefahren: zaehlt als Aufsteigen",
      at(s, (6, 2)) and not s[BLOCKS] and s[SHIPS] == frozenset({(6, 3)}))
headc = lvl("""
##########
#........#
#........#
#S......E#
##b~~~~###
##########
""")
s = run(headc, [R])
check("0.5: ohne Fracht wie bisher", at(s, (6, 3)) and s[SHIPS] == frozenset({(6, 4)}))
for ch, name in (("x", "Radiergummi"), ("^", "Dornen")):
    dc = lvl(f"""
##########
#........#
#S..{ch}...E#
##b~~~~###
##########
""")
    s = run(dc, [T(2, 2), R])
    check(f"0.5: Fracht, die durch {name} faehrt, geht verloren; Inkys Stuetze fehlt, die Fahrt endet, er faellt in die Zelle und stirbt",
          dead(s) and not s[STATUES] and s[PLAYER] == (4, 2) and s[SHIPS] == frozenset({(4, 3)}))
upx = lvl("""
##########
#...x....#
#S......E#
##b~~~~###
##########
""")
s = run(upx, [T(2, 2), R])
check("0.5: Inkys Zelle toedlich: er stirbt auf der Fahrt (R1), die Fracht ist mitgekommen",
      dead(s) and s[PLAYER] == (4, 1) and (4, 2) in s[STATUES])
dropc = lvl("""
##########
#...*E...#
#S.......#
##b~~~~###
##########
""")
s = run(dropc, [T(2, 2), R])
check("0.5: auf der Fracht: Tropfen und Ausgang gelten fuer Inky wie bisher",
      won(s) and s[DROP] and s[PLAYER] == (5, 1) and s[SHIPS] == frozenset({(5, 3)}))
gluec = lvl("""
##########
#........#
#S..e...E#
##b~~~~###
##########
""")
s = run(gluec, [T(2, 2), R])
check("0.5: Fracht klebt an einem Pinselpunkt fest, die Saeule reisst ab, die Fahrt endet dort; der Strich entsteht",
      at(s, (4, 1)) and s[STATUES] == frozenset({(4, 2)}) and s[SHIPS] == frozenset({(4, 3)})
      and len(strokes(s)[(4, 2)]) > 0)
glue0 = lvl("""
##########
#........#
#Sc.....E#
##b~~~~###
##########
""")
s = run(glue0, [T(2, 2), R])
check("0.5: festgeklebte Tinte ueber dem Schiff ist keine Fracht: kein Start",
      at(s, (2, 1)) and s[SHIPS] == frozenset({(2, 3)}))
platc = lvl("""
##########
#........#
#S....P.D#
##b~~~~##E
##########
""")
s = run(platc, [T(2, 2), R])
check("0.5: Fracht auf einer Platte drueckt sie (Tuer offen)",
      at(s, (6, 1)) and (6, 2) in s[STATUES] and solver.door_open(platc, solver.W(s), (8, 2)))
scic = lvl("""
##########
#........#
#S....L.E#
##b~~~~###
##########
""")
s = run(scic, [T(2, 2), R])
check("0.1 mit 0.5: Fahrt endet gerade (Takt 2): Fracht und Inky ueberstehen die Schere",
      at(s, (6, 1)) and (6, 2) in s[STATUES])
s = run(scic, [T(2, 2), R, R])
check("0.1 mit 0.5: die naechste Aktion schnappt: die Fracht in der Schere ist weg",
      s is not None and not s[STATUES])
wetc = lvl("""
##########
#........#
#S......E#
##b~~~~###
##########
""", extra=WETROOM)
s = run(wetc, [T(2, 2), R])
check("0.5: ein nasses Echo wird vom Schiff geschoben (fuellt das Wasser), das zaehlt als Aufsteigen, die Fahrt haelt sofort",
      at(s, (2, 2)) and (3, 3) in s[FILLED] and s[SHIPS] == frozenset({(2, 3)}))
check("das Schiff ist nicht saugbar (kein Objekt)",
      not solver.can_suck(sh, run(sh, [R]), (6, 2)))
shipfrog = lvl("""
##########
#........#
#E......S#
####(~~b##
##########
""")
check("Zusammenspiel Frosch: die Fahrt endet neben dem Frosch",
      at(run(shipfrog, [L]), (5, 2)))
check("umsteigen auf den Frosch: Inky fliegt in den Ausgang",
      won(run(shipfrog, [L, L])) and run(shipfrog, [L, L])[PLAYER] == (1, 2))

# ---------------------------------------------------------------------
head("Faltfrosch ( )")
FROG = """
##########
#........#
#S......E#
##)#######
"""
fr = lvl(FROG)
s = run(fr, [R])
check("Grundfall: Inky landet auf dem Frosch und fliegt drei Zellen weit (eine Aktion)",
      at(s, (5, 2)) and s[TICK] == 1)
gap = lvl("""
##########
#........#
#S......E#
##)xx#####
""")
check("ueber die Luecke, die sonst ein Echo braeuchte", at(run(gap, [R]), (5, 2)))
left = lvl("""
##########
#........#
#E.....S.#
######(###
""")
check("'(' schleudert nach links", at(run(left, [L]), (3, 2)))
BUMP = """
##########
#........#
#S.#....E#
##)#######
"""
bump = lvl(BUMP)
check("der Bogen geht ueber eine Stufe hinweg", at(run(bump, [R]), (5, 2)))
s = run(bump, [T(3, 1), R])
check("Lauf D 1.2: erste Bahnzelle belegt (Echo): Inky huepft nur und bleibt auf dem Frosch",
      at(s, (2, 2)) and (3, 1) in s[STATUES])
s = run(bump, [T(3, 1), R, S(3, 1)])
check("wird der Bogen spaeter frei, springt nichts nach: nur das LANDEN loest aus", at(s, (2, 2)))
check("neu landen (herunter und wieder hinauf) loest den Sprung aus",
      at(run(bump, [T(3, 1), R, S(3, 1), L, R]), (5, 2)))
tgt = lvl("""
##########
#........#
#..S....E#
##)#######
""")
check("Lauf D 1.2: Ziel belegt: der Flug endet in der zweiten Bahnzelle, Inky faellt davor",
      at(run(tgt, [T(5, 2), L]), (4, 2)))
chain = lvl("""
##########
#........#
#S......E#
##)##)####
""")
s = run(chain, [R])
check("Kettensprung: der zweite Frosch schleudert weiter, Inky landet im Ausgang",
      won(s) and s[PLAYER] == (8, 2))
pingpong = lvl("""
##########
#........#
#S.....#E#
##)##(####
""")
check("zwei Froesche gegeneinander: Abbruch nach acht Spruengen, Inky steht wieder am Anfang",
      at(run(pingpong, [R]), (2, 2)))
s = run(pingpong, [T(2, 2)])
check("dasselbe fuer ein Echo: nach acht Spruengen bleibt es auf dem Frosch liegen",
      s is not None and s[STATUES] == frozenset({(2, 2)}))
puddle = lvl("""
##########
#........#
#S......E#
##)##~####
""")
check("Sprung in die Pfuetze: Inky stirbt", dead(run(puddle, [R])))
s = run(puddle, [T(2, 2)])
check("Wurf direkt auf den Frosch: das Echo fliegt und fuellt die Pfuetze",
      s is not None and (5, 3) in s[FILLED] and not s[STATUES]
      and solver.throw_outcome(puddle, solver.start_state(puddle), (2, 2)) == ("fill", (5, 3), (2, 2)))
plate = lvl("""
##########
#........#
#S...PD.E#
##)#######
""")
s = run(plate, [T(2, 2)])
check("Sprung auf die Platte: das geschleuderte Echo drueckt sie",
      s is not None and (5, 2) in s[STATUES] and solver.door_open(plate, solver.W(s), (6, 2)))
check("die Platte ist kein direktes Wurfziel, ueber den Frosch geht es",
      solver.throw_outcome(plate, solver.start_state(plate), (5, 2)) is None)
spike = lvl("""
##########
#........#
#S...^..E#
##)#######
""")
check("Sprung in Stacheln: Inky stirbt", dead(run(spike, [R])))
s = run(spike, [T(2, 2)])
check("Sprung in Stacheln: das Echo geht verloren (R3)",
      s is not None and not s[STATUES] and s[SPENT] == 1
      and solver.throw_outcome(spike, solver.start_state(spike), (2, 2)) == ("lost", (5, 2), (2, 2)))
far = lvl("""
##########
#........#
#S...#..E#
###)######
""", extra="# radius: 2\n")
s0 = solver.start_state(far)
check("ein geschleudertes Echo braucht weder Reichweite noch Sichtlinie",
      solver.throw_outcome(far, s0, (6, 2)) is None
      and solver.throw_outcome(far, s0, (3, 2)) == ("rest", (6, 2), (3, 2)))
pv = solver.throw_preview(far, s0, (3, 2))
check("Wurfvorschau nennt Endzelle und Sprung", pv is not None and pv["cell"] == (6, 2)
      and pv["flings"] == [((3, 2), (6, 2))] and pv["kind"] == "rest" and "stroke" not in pv)
windy = lvl("""
##########
#........#
#S......E#
###)######
""", extra="# wind: 1\n")
s0 = solver.start_state(windy)
check("Wind verschiebt den Wurf auf den Frosch (eine Zelle frueher zielen), der Sprung driftet nicht",
      solver.throw_outcome(windy, s0, (2, 2)) == ("rest", (6, 2), (3, 2)))
check("Wind traegt den Wurf am Frosch vorbei",
      solver.throw_outcome(windy, s0, (3, 2)) == ("rest", (4, 2), (4, 2)))
wetfrog = lvl(FROG, extra="# wet: on\n# wet_actions: 3\n")
s = run(wetfrog, [T(2, 2)])
check("ein nasses Echo wird geschleudert und behaelt seinen Trockentimer",
      s is not None and dict(s[WET]) == {(5, 2): 3})
push = lvl("""
##########
#........#
#SB.....E#
###)######
""")
s = run(push, [R])
check("ein auf den Frosch geschobener Block wird geschleudert",
      s is not None and s[BLOCKS] == frozenset({(6, 2)}) and s[PLAYER] == (2, 2))
check("Lauf D 1.2: danach landet Inky selbst auf dem Frosch: Ziel vom Block belegt, er faellt davor",
      at(run(push, [R, R]), (5, 2)))
wetpush = lvl("""
##########
#........#
#S......E#
###)######
""", extra="# wet: on\n# wet_actions: 3\n")
s = run(wetpush, [T(2, 2), R])
check("ein auf den Frosch geschobenes nasses Echo wird geschleudert",
      s is not None and dict(s[WET]) == {(6, 2): 2} and s[PLAYER] == (2, 2))
bould = lvl("""
##########
#........#
#SO....#E#
###)######
""")
s = run(bould, [R])
check("Brocken werden nicht geschleudert, sie rollen ueber den Frosch",
      s is not None and s[BOULDERS] == frozenset({(6, 2)}))
fallfrog = lvl("""
##########
#S.......#
##......E#
##)#######
""")
check("Fall auf den Frosch loest den Sprung aus", at(run(fallfrog, [R]), (5, 2)))
deep = lvl("""
##########
#........#
#S.......#
##)##....#
#####...E#
#####)####
""")
check("nach dem Sprung faellt Inky normal weiter und landet auf dem naechsten Frosch (Kette ueber Fall)",
      won(run(deep, [R])) and run(deep, [R])[PLAYER] == (8, 4))
exitfrog = lvl("""
##########
#........#
#S...E...#
##)#######
""")
check("Sprung in den Ausgang gewinnt", won(run(exitfrog, [R])))
check("ein Wurf, den der Frosch in den Ausgang schleudern wuerde, ist ungueltig",
      solver.throw_outcome(exitfrog, solver.start_state(exitfrog), (2, 2)) is None)
onme = lvl("""
##########
#........#
#....S..E#
##)#######
""")
check("Lauf D 1.2: Ziel ist Inkys Zelle: das Echo fliegt bis vor Inky und faellt dort",
      solver.throw_outcome(onme, solver.start_state(onme), (2, 2)) == ("rest", (4, 2), (2, 2)))
arcx = lvl("""
##########
#...x....#
#S......E#
##)#######
""")
check("toedliche Zelle im Bogen toetet Inky (durchflogen wie durchfallen)",
      dead(run(arcx, [R])) and run(arcx, [R])[PLAYER] == (4, 1))
check("und zerstoert ein Echo",
      solver.throw_outcome(arcx, solver.start_state(arcx), (2, 2)) == ("lost", (4, 1), (2, 2)))
arcdrop = lvl("""
##########
#..*.....#
#S......E#
##)#######
""")
s = run(arcdrop, [R])
check("ein Tropfen im Bogen wird eingesammelt", at(s, (5, 2)) and s[DROP])
check("Echos fliegen durch den Tropfen hindurch",
      solver.throw_outcome(arcdrop, solver.start_state(arcdrop), (2, 2)) == ("rest", (5, 2), (2, 2)))
scis = lvl("""
##########
#........#
#S...L..E#
##)#######
""")
s = run(scis, [T(2, 2)])
check("Echo in die Schere geschleudert, Aktion endet ungerade: es wird in derselben Aktion zerschnitten",
      s is not None and not s[STATUES] and s[SPENT] == 1)
check("Inky in die Schere geschleudert, Aktion endet ungerade: tot", dead(run(scis, [R])))
scis2 = lvl("""
##########
#........#
#.S...L.E#
###)######
""")
s = run(scis2, [L, T(3, 2)])
check("0.1: Schere im Ziel, Wurf endet gerade: das Echo landet in ihr und ueberlebt diese Aktion",
      s is not None and s[STATUES] == frozenset({(6, 2)}))
check("0.1: die naechste (ungerade) Aktion zerschneidet es", not run(scis2, [L, T(3, 2), R])[STATUES])
over = lvl("""
##########
#........#
#S..L...E#
##)#######
""")
check("ueber die Schere hinweg: der Bogen liegt eine Reihe hoeher", at(run(over, [R]), (5, 2)))
glue = lvl("""
##########
#........#
#Sc.....E#
##)#######
""")
check("festgeklebte Tinte (Kaffeefleck ueber dem Frosch) wird nicht geschleudert",
      solver.throw_outcome(glue, solver.start_state(glue), (2, 2)) == ("rest", (2, 2), (2, 2)))
ladderfrog = lvl("""
##########
#S.H.....#
###H....E#
###)######
""")
check("von der Leiter herab auf den Frosch gestiegen: Inky fliegt",
      at(run(ladderfrog, [R, R]), (3, 1)) and at(run(ladderfrog, [R, R, DN]), (6, 2)))
paperfrog = lvl("""
##########
#........#
#S......E#
##)##p####
#........#
#........#
##########
""")
s = run(paperfrog, [T(2, 2)])
check("Zusammenspiel Seidenpapier: das geschleuderte Echo landet auf dem Papier und bricht durch",
      s is not None and s[STATUES] == frozenset({(5, 5)}) and ((5, 3), "p") in s[6])
check("Inky traegt das Papier nach dem Sprung", at(run(paperfrog, [R]), (5, 2)))
foldfrog = lvl("""
##########
#........#
#SP.....E#
###)##U###
######x###
##########
""")
check("Zusammenspiel Faltboden: Inky verlaesst mit dem Sprung die Platte, das Ziel klappt weg",
      dead(run(foldfrog, [R, R])))
check("mit einem Echo auf der Platte traegt der Faltboden am Ziel",
      at(run(foldfrog, [T(2, 1), R, R]), (6, 2)))

# ---------------------------------------------------------------------
head("Schere (Lichtfalle L)")
check("0.1: betreten, Aktion endet ungerade: Inky stirbt in der Zelle (R1: begehbar, toedlich)",
      dead(run(lvl("""
######
#SL.E#
######
"""), [R])) and run(lvl("""
######
#SL.E#
######
"""), [R])[PLAYER] == (2, 1))
one = lvl("""
#######
#S.L.E#
#######
""")
s = run(one, [R])
check("0.1: sie ist nie fest, auch bei ungeradem Takt", not solid(one, s, (3, 1))
      and not solid(one, solver.start_state(one), (3, 1)))
check("0.1: betreten, Aktion endet gerade: Inky steht unversehrt in ihr", at(run(one, [R, R]), (3, 1)))
check("0.1: bleibt er eine Aktion laenger darin (Wurf), schnappt sie", dead(run(one, [R, R, T(2, 1)])))
check("0.1 (frueher BEFUND, unloesbar): #S.L.E# geht zu Fuss, vier Aktionen, kein Echo",
      solver.bfs(one, 0)[0] == 4)
odd = lvl("""
########
#S..L.E#
########
""")
check("0.1: im falschen Takt zu Fuss: tot, und Hin und Her aendert nichts (ohne Wurf unloesbar)",
      dead(run(odd, [R, R, R])) and dead(run(odd, [R, L, R, R, R])) and solver.bfs(odd, 0)[0] is None)
check("0.1: ein Wurf dreht den Takt: loesbar mit einem Echo", solver.bfs(odd, 1)[0] is not None)
s = run(lvl("""
#######
#....E#
#S.L.##
#######
""", ink=1), [T(3, 2)])
check("0.1: Wurf in die Schere ist erlaubt; endet er ungerade, ist das Echo weg und die Tinte auch",
      s is not None and not s[STATUES] and s[SPENT] == 1)
check("0.1: Sichtlinie und Wurf gehen durch die Schere hindurch (beide Takte)",
      solver.throw_outcome(one, solver.start_state(one), (4, 1)) == ("rest", (4, 1), (4, 1))
      and solver.throw_outcome(one, run(one, [R]), (4, 1)) == ("rest", (4, 1), (4, 1)))
evn = lvl("""
#######
#....E#
#S.L.##
#######
""", ink=1)
s = run(evn, [R, T(3, 2)])
check("0.1: Wurf, der gerade endet: das Echo steht in der Schere, eine Aktion lang, und ist dann weg",
      s is not None and s[STATUES] == frozenset({(3, 2)}) and not run(evn, [R, T(3, 2), L])[STATUES])
shaft = """
#####
#S.##
##L##
##.##
##E##
#####
"""
sf = lvl(shaft)
check("0.1: durch die Schere fallen ist frei (Aktion endet ungerade)", won(run(sf, [R])))
rest = lvl("""
######
#S..##
##L#E#
######
""")
check("0.1: in die Schere fallen und darin liegen bleiben, Aktion endet ungerade: tot", dead(run(rest, [R])))
rest2 = lvl("""
######
#.S.E#
#..L##
######
""")
check("0.1: dasselbe, Aktion endet gerade: unversehrt", at(run(rest2, [T(1, 2), R]), (3, 2)))
air = lvl("""
######
#S...#
##L..#
##...#
##..E#
######
""")
check("0.1: durch eine Schere im freien Fall stuerzen: frei", at(run(air, [R]), (2, 4)))
side = lvl("""
######
#.####
#SL..#
##...#
##..E#
######
""")
check("0.1: seitlich in eine Schere ueber dem Abgrund treten: am Ende der Aktion ist Inky unten, frei",
      at(run(side, [R]), (2, 4)))
blk = lvl("""
########
#......#
#SBL..E#
########
""")
s = run(blk, [R])
check("0.1: ein Block in der Schere bleibt heil (ungerade)", s is not None and s[BLOCKS] == frozenset({(3, 2)}))
step = lvl("""
########
#......#
#S.L..E#
########
""")
s = run(step, [R, T(3, 2), R])
check("0.1: auf das Echo in der Schere gestiegen (ungerade): es wird zerschnitten, Inky faellt nach und stirbt",
      dead(s) and s[PLAYER] == (3, 2) and not s[STATUES])
stk = lvl("""
########
#......#
#......#
#S.L..E#
########
""")
s = run(stk, [R, T(3, 3), T(3, 2)])
check("0.1: zwei Echos uebereinander: das untere wird zerschnitten, das obere faellt nach und wird es auch",
      s is not None and not s[STATUES] and s[SPENT] == 2)
dbl = lvl("""
#######
#S....#
##....#
##L...#
##L..E#
#######
""", ink=2)
s = run(dbl, [T(2, 2)])
check("0.1: zwei Scheren uebereinander: was am Ende in einer liegt, ist weg", s is not None and not s[STATUES])
bl = lvl("""
#########
#.......#
#...L...#
#S..Y..E#
#########
""")
check("0.1: Bambus waechst nie in eine Schere", bamboo(run(bl, [R, R, L, R, L, R])) == {}
      and awake(run(bl, [R, R])) == {(4, 3)})
koiL = lvl("""
##########
#S..L...E#
##C~~~~###
##########
""")
check("0.1: vom Koi in die Schere getragen, Aktion endet gerade: frei; eine Aktion laenger faehrt er heraus",
      at(run(koiL, [R, T(1, 1)]), (4, 1)) and at(run(koiL, [R, T(1, 1), T(2, 1)]), (5, 1)))

# ====================================================================== W4
head("Pinselpunkt e w n")
BRIDGE = """
##########
#........#
#S......E#
##e~~~~###
##########
"""
br = lvl(BRIDGE)
s = run(br, [T(2, 3)])
check("Grundfall: ein Echo auf dem Pinselpunkt bleibt kleben und zieht sofort den Strich",
      s is not None and (2, 3) in s[STATUES]
      and strokes(s) == {(2, 3): ((3, 3), (4, 3), (5, 3), (6, 3))})
check("der Strich geht ueber Wasser und ist fest: eine Bruecke", solid(br, s, (4, 3))
      and won(run(br, [T(2, 3), R, R, R, R, R, R, R])))
check("ohne Strich ertrinkt Inky", dead(run(br, [R, R])))
s2 = run(br, [T(2, 3), R, R, S(2, 3)])
check("zuruecksaugen: der Strich verschwindet sofort, Inky faellt (hier ins Wasser)",
      dead(s2) and not strokes(s2) and s2[PLAYER] == (3, 3))
check("das Wasser unter dem Strich wird nicht gefuellt", not s[FILLED])
pv = solver.throw_preview(br, solver.start_state(br), (2, 3))
check("Wurfvorschau nennt den Strich, der entstehen wuerde",
      pv is not None and pv["stroke"] == [(3, 3), (4, 3), (5, 3), (6, 3)] and pv["stroke_wet"] is False)


def stroke_room(obstacle, extra=""):
    return lvl(f"""
##########
#.e..{obstacle}...#
#S......E#
##########
""", extra=extra)


def stroke_len(obstacle, extra=""):
    d = stroke_room(obstacle, extra)
    st = run(d, [T(2, 1)])
    return None if st is None else len(strokes(st).get((2, 1), ()))


for ch, name in (("#", "Wand"), ("D", "geschlossene Tuer"), ("Y", "Bambus-Spross"),
                 ("e", "anderer Pinselpunkt e"), ("w", "Pinselpunkt w"), ("n", "Pinselpunkt n"),
                 ("x", "Radiergummi"), ("^", "Dornen"), ("z", "Siegel"), ("L", "Schere"),
                 ("X", "geheimer Ausgang"), ("*", "Tropfen")):
    check(f"Strich endet vor: {name}", stroke_len(ch) == 2)
check("Strich endet vor: festem Faltboden (fold: inverse)", stroke_len("U", "# fold: inverse\n") == 2)
check("Strich geht durch offenen Faltboden", stroke_len("U") == 6)
pl = stroke_room("P")
check("Strich geht ueber eine Platte hinweg und drueckt sie nicht",
      stroke_len("P") == 6 and not solver.plate_pressed(pl, solver.W(run(pl, [T(2, 1)])), 0))
check("0.9: Strich endet vor: Leiter", stroke_len("H") == 2)
check("Strich geht durch Sand und Kaffeefleck", stroke_len("a") == 6 and stroke_len("c") == 6)
nH = lvl("""
#########
#.......#
#...H...#
#...H...#
#.......#
#S..n..E#
#########
""")
s = run(nH, [R, T(4, 5)])
check("0.9: auch der senkrechte Strich endet vor einer Leiter", s is not None and strokes(s)[(4, 5)] == ((4, 4),))
edge = lvl("""
##########
#e.......#
#S.....#E#
##########
""")
s = run(edge, [T(1, 1)])
check("hoechstens sechs Zellen", s is not None and strokes(s)[(1, 1)] == tuple((x, 1) for x in range(2, 8)))
ex = lvl("""
#########
#.e..E..#
#S......#
#########
""")
s = run(ex, [T(2, 1)])
check("Strich endet vor: Ausgang", s is not None and strokes(s)[(2, 1)] == ((3, 1), (4, 1)))
room_edge = lvl("""
########
#ES.e...
########
""")
s = run(room_edge, [T(4, 1)])
check("Strich endet am Raumrand", s is not None and strokes(s)[(4, 1)] == ((5, 1), (6, 1), (7, 1)))
objs = lvl("""
##########
#........#
#S.......#
#.e..B..E#
##########
""")
s = run(objs, [T(2, 3)])
check("Strich endet vor: Block (jedes Objekt)", s is not None and strokes(s)[(2, 3)] == ((3, 3), (4, 3)))
s = run(objs, [T(4, 3), T(2, 3)])
check("Strich endet vor: Echo", s is not None and strokes(s)[(2, 3)] == ((3, 3),))
s = run(lvl("""
##########
#........#
#S.......#
#.e..O..E#
##########
"""), [T(2, 3)])
check("Strich endet vor: Brocken", s is not None and strokes(s)[(2, 3)] == ((3, 3), (4, 3)))
s = run(lvl("""
##########
#........#
#S......E#
##e~b~~###
##########
"""), [T(2, 3)])
check("Strich endet vor: Schiff", s is not None and strokes(s)[(2, 3)] == ((3, 3),))
s = run(lvl("""
##########
#........#
#S......E#
##e~~~~###
##########
"""), [T(4, 2), T(2, 3)])
check("Strich endet vor: gefuelltem Wasser (fester Boden)",
      s is not None and (4, 3) in s[FILLED] and strokes(s)[(2, 3)] == ((3, 3),))
nup = lvl("""
#########
#.......#
#...B...#
#..###..#
#.......#
#S..n..E#
#########
""")
s = run(nup, [R, T(4, 5)])
check("senkrechter Strich endet vor einer Wand", s is not None and strokes(s)[(4, 5)] == ((4, 4),))
inky = lvl("""
##########
#........#
#.e.S...E#
##########
""")
s = run(inky, [T(2, 2)])
check("Strich endet vor: Inky", s is not None and strokes(s)[(2, 2)] == ((3, 2),))
s = run(objs, [T(4, 3), T(2, 3), R, R, S(4, 3)])
check("der Strich waechst nicht nach, wenn das Hindernis verschwindet",
      s is not None and strokes(s)[(2, 3)] == ((3, 3),))
tight = lvl("""
##########
#........#
#S.e#...E#
##########
""")
s = run(tight, [T(3, 2)])
check("kein Platz: der Strich bleibt leer und ist trotzdem festgelegt",
      s is not None and strokes(s) == {(3, 2): ()})
west = lvl("""
##########
#........#
#....w.SE#
##########
""")
s = run(west, [T(5, 2)])
check("'w' zieht nach links", s is not None and strokes(s)[(5, 2)] == ((4, 2), (3, 2), (2, 2), (1, 2)))
LADDER = """
#########
#....#E##
#....####
#....####
#S.n.####
#########
"""
la = lvl(LADDER)
s = run(la, [T(3, 4)])
check("'n' zieht nach oben: Leiterzellen, nicht fest",
      s is not None and strokes(s)[(3, 4)] == ((3, 3), (3, 2), (3, 1))
      and not solid(la, s, (3, 2)) and solver.is_ladder(la, solver.W(s), (3, 2)))
check("Inky steigt auf das Echo in die Leiter und klettert", at(run(la, [T(3, 4), R, R, UP, UP]), (3, 1)))
check("in der Leiter das Echo zurueckholen: die Leiter ist weg, Inky faellt",
      at(run(la, [T(3, 4), R, R, UP, S(3, 4)]), (3, 4)))
check("durch die Leiter hindurch werfen geht (nicht fest)",
      solver.throw_outcome(la, run(la, [T(3, 4), R]), (3, 3)) == ("rest", (3, 3), (3, 3)))
check("eine Leiter aus Tusche loest den Raum (ohne sie nicht)", solver.bfs(lvl("""
#########
#.....E##
#...#####
#...#####
#S.n#####
#########
"""), 1)[0] is not None and solver.bfs(lvl("""
#########
#.....E##
#...#####
#...#####
#S..#####
#########
"""), 1)[0] is None)
wetb = lvl(BRIDGE, extra="# wet: on\n# wet_actions: 2\n")
s = run(wetb, [T(2, 3)])
check("nasser Raum: das Echo klebt, zieht aber noch keinen Strich",
      s is not None and (2, 3) in dict(s[WET]) and not strokes(s))
check("nach einer weiteren Aktion noch nass, kein Strich", not strokes(run(wetb, [T(2, 3), R])))
s = run(wetb, [T(2, 3), R, L])
check("der Strich entsteht beim Trocknen (zwei Aktionen ohne Bruecke)",
      s is not None and (2, 3) in s[STATUES] and len(strokes(s)[(2, 3)]) == 4)
pv = solver.throw_preview(wetb, solver.start_state(wetb), (2, 3))
check("Wurfvorschau im nassen Raum: Strich angekuendigt, als 'kommt beim Trocknen' markiert",
      pv is not None and pv["stroke_wet"] is True and len(pv["stroke"]) == 4)
lamp = lvl("""
##########
#.l......#
#S......E#
##e~~~~###
##########
""", extra="# wet: on\n# wet_actions: 2\n")
s = run(lamp, [T(2, 3)])
check("unter der Laterne ist der Strich sofort da",
      s is not None and (2, 3) in s[STATUES] and len(strokes(s)[(2, 3)]) == 4)
forever = lvl(BRIDGE, extra="# wet: forever\n")
check("wet: forever ohne Laterne: nie ein Strich",
      not strokes(run(forever, [T(2, 3), R, L, R, L])))
pushw = lvl("""
##########
#........#
#S.e....E#
##########
""", extra="# wet: on\n# wet_actions: 3\n")
s = run(pushw, [T(2, 2), R])
check("nasses Echo in den Pinselpunkt geschoben: es bleibt dort kleben",
      s is not None and (3, 2) in dict(s[WET]) and s[PLAYER] == (2, 2))
s = run(pushw, [T(2, 2), R, R])
check("ein nasses Pinsel-Echo laesst sich vom Punkt schieben (wie vom Kaffeefleck)",
      s is not None and (4, 2) in dict(s[WET]) and s[PLAYER] == (3, 2) and not strokes(s))
s = run(pushw, [T(2, 2), R, L, R])
check("hineingeschoben und getrocknet zieht es den Strich",
      s is not None and (3, 2) in s[STATUES] and strokes(s)[(3, 2)] == ((4, 2), (5, 2), (6, 2), (7, 2)))
check("trocken ist das Pinsel-Echo nicht mehr schiebbar: Inky steigt darauf",
      at(run(pushw, [T(2, 2), R, L, R, R]), (3, 1)))
dots = lvl("""
##########
#o.......#
#S.e....E#
##########
""")
s0 = solver.start_state(dots)
check("mit Ringen im Raum bleibt der Pinselpunkt ein gueltiges Wurfziel",
      solver.throw_outcome(dots, s0, (3, 2)) is not None and solver.throw_outcome(dots, s0, (2, 2)) is None)
fallin = lvl("""
##########
#S.......#
##.......#
##e.....E#
##########
""")
s = run(fallin, [T(2, 1)])
check("ein Echo, das in den Pinselpunkt FAELLT, bleibt kleben und zeichnet",
      s is not None and (2, 3) in s[STATUES] and strokes(s)[(2, 3)] == tuple((x, 3) for x in range(3, 8)))
hang = lvl("""
##########
#S.......#
##e......#
##......E#
##########
""")
s = run(hang, [T(2, 2)])
check("das Pinsel-Echo faellt nicht (klebt in der Luft), der Strich traegt Inky",
      s is not None and (2, 2) in s[STATUES] and at(run(hang, [T(2, 2), R, R, R]), (4, 1)))
magnet = lvl("""
##########
#.m......#
#.e......#
#S......E#
##########
""")
s = run(magnet, [T(2, 2)])
check("wird das Pinsel-Echo zerstoert (Magnet), verschwindet der Strich in derselben Aktion",
      s is not None and not s[STATUES] and not strokes(s) and s[SPENT] == 1)
lid = lvl("""
##########
#........#
#S.......#
##e.....E#
##########
""")
s = run(lid, [T(2, 3), T(4, 2)])
check("ein Echo ruht AUF dem Strich", s is not None and (4, 2) in s[STATUES])
s = run(lid, [T(2, 3), T(4, 2), S(2, 3)])
check("Strich weg: was darauf stand, faellt", s is not None and s[STATUES] == frozenset({(4, 3)}))
check("ein waagerechter Strich ist fest: kein Wurfziel",
      solver.throw_outcome(lid, run(lid, [T(2, 3)]), (4, 3)) is None)
losb = lvl("""
##########
#........#
#.e......#
#S......E#
##########
""")
check("ein waagerechter Strich sperrt die Sichtlinie",
      solver.line_of_sight(losb, solver.W(run(losb, [R, R, R])), (4, 3), (4, 1))
      and not solver.line_of_sight(losb, solver.W(run(losb, [T(2, 2), R, R, R])), (4, 3), (4, 1)))
check("0.10: 'stroke: inverse' gibt es nicht mehr (Header wird ignoriert)",
      strokes(run(lvl("""
##########
#........#
#.e......#
#S......E#
##########
""", extra="# stroke: inverse\n"), [T(2, 2)]))[(2, 2)] == tuple((x, 2) for x in range(3, 9)))
two = lvl("""
##########
#........#
#.e......#
#S..n...E#
##########
""")
s = run(two, [T(4, 3), T(2, 2)])
check("ein zweiter Strich kreuzt keinen ersten (jede Strichzelle ist Hindernis)",
      s is not None and strokes(s)[(4, 3)] == ((4, 2), (4, 1))
      and strokes(s)[(2, 2)] == ((3, 2),))
plb = lvl("""
##########
#........#
#S.......#
#.e..P.DE#
##########
""")
s = run(plb, [T(2, 3)])
check("ein Strich in der Plattenzelle versperrt sie, die Tuer bleibt zu",
      s is not None and (5, 3) in strokes(s)[(2, 3)] and solid(plb, s, (5, 3))
      and not solver.door_open(plb, solver.W(s), (7, 3)))

# ---------------------------------------------------------------------
head("Koi C")
KOIROOM = """
##########
#S......E#
##C~~~~###
##########
"""
ko = lvl(KOIROOM)
check("Startrichtung rechts", solver.start_state(ko)[KOI] == (((2, 2), 1),))


def koi_trace(d, n):
    """Koi-Stellungen ueber n Aktionen, in denen Inky nur hin und her geht."""
    st = solver.start_state(d)
    out = [st[KOI]]
    moves = [R, L]
    for i in range(n):
        st = run(d, [moves[i % 2]], st)
        assert st is not None
        out.append(st[KOI])
    return out


def pond(row):
    """Teich, an dem Inky unbeteiligt auf einem Sims hin und her geht."""
    return lvl(f"""
##########
#E....#S.#
##########
{row}
##########
""")


tr = koi_trace(pond("##C~~~####"), 8)
check("er schwimmt nach jeder Aktion eine Zelle",
      tr[:4] == [(((2, 3), 1),), (((3, 3), 1),), (((4, 3), 1),), (((5, 3), 1),)])
check("Wenden am rechten Ende: er dreht um und schwimmt sofort eine Zelle zurueck",
      tr[4] == (((4, 3), -1),))
check("Wenden am linken Ende", tr[6] == (((2, 3), -1),) and tr[7] == (((3, 3), 1),))
tr = koi_trace(pond("###C######"), 3)
check("eingeklemmter Koi: er dreht jede Aktion um und bleibt stehen",
      [k[0] for k in tr] == [((3, 3), 1), ((3, 3), -1), ((3, 3), 1), ((3, 3), -1)])
s = run(ko, [R])
check("Tragen: Inky tritt auf den Koi und wird in derselben Aktion mitgenommen",
      at(s, (3, 1)) and s[KOI] == (((3, 2), 1),))
check("er traegt Inky weiter, waehrend der etwas anderes tut", at(run(ko, [R, T(1, 1)]), (4, 1)))
check("mitfahren und am anderen Ufer absteigen: der Teich ist ohne Echo loesbar",
      solver.bfs(ko, 0)[0] is not None)
ceiling = lvl("""
##########
#S...#..E#
##C~~~~###
##########
""")
check("an die Decke getragen: Zielzelle belegt, der Koi schwimmt allein, Inky faellt ins Wasser",
      at(run(ceiling, [R, T(1, 1)]), (4, 1)) and dead(run(ceiling, [R, T(1, 1), T(2, 1)]))
      and run(ceiling, [R, T(1, 1), T(2, 1)])[PLAYER] == (4, 2))
echo = lvl("""
##########
#........#
#.S..#..E#
###C~~~###
##########
""")
s = run(echo, [T(3, 2)])
check("Tinte auf dem Koi bleibt obenauf und wird getragen",
      s is not None and s[STATUES] == frozenset({(4, 2)}) and not s[FILLED])
s = run(echo, [T(3, 2), L])
check("unter der Decke wird das Echo abgestreift und fuellt das Wasser",
      s is not None and not s[STATUES] and s[FILLED] == frozenset({(4, 3)}) and s[SPENT] == 1)
s = run(echo, [T(3, 2), L, R, L, R])
check("das gefuellte Wasser verkuerzt seine Bahn (Wenden am gefuellten Wasser)",
      s is not None and s[KOI] == (((6, 3), 1),))
free = lvl("""
##########
#........#
#.S.....E#
###C~~~###
##########
""")
s = run(free, [T(3, 2), L, R])
check("das Echo faehrt als Fracht mit bis ans Ende",
      s is not None and s[STATUES] == frozenset({(6, 2)}) and s[KOI] == (((6, 3), 1),))
check("und wieder zurueck", run(free, [T(3, 2), L, R, L])[STATUES] == frozenset({(5, 2)}))
s = run(free, [T(3, 2), S(4, 2)])
check("ein Echo vom Koi zuruecksaugen geht", s is not None and not s[STATUES] and s[SPENT] == 0)
check("Wurf auf die Koi-Zelle selbst ist ungueltig (fest)",
      solver.throw_outcome(free, solver.start_state(free), (3, 3)) is None)
wetk = lvl("""
##########
#........#
#.S.....E#
###C~~~###
##########
""", extra="# wet: on\n# wet_actions: 2\n")
s = run(wetk, [T(3, 2), L])
check("ein nasses Echo wird getragen", s is not None and dict(s[WET]) == {(5, 2): 1})
s = run(wetk, [T(3, 2), L, R])
check("und trocknet unterwegs", s is not None and s[STATUES] == frozenset({(6, 2)}))
killk = lvl("""
##########
#S..x...E#
##C~~~~###
##########
""")
check("vom Koi in eine toedliche Zelle getragen: tot (R1)", dead(run(killk, [R, T(1, 1)])))
exitk = lvl("""
##########
#S...E...#
##C~~~~###
##########
""")
check("vom Koi in den Ausgang getragen: Sieg", won(run(exitk, [R, T(1, 1), T(2, 1)])))
tr = koi_trace(pond("##C~b~~###"), 3)
check("Zusammenspiel Schiff: der Koi wendet vor dem Schiff",
      [k[0] for k in tr] == [((2, 3), 1), ((3, 3), 1), ((2, 3), -1), ((3, 3), 1)])
s = run(lvl("""
##########
#S......E#
##b~~C~###
##########
"""), [R])
check("das Schiff haelt vor dem Koi (der danach in derselben Aktion weiterschwimmt)",
      at(s, (4, 1)) and s[SHIPS] == frozenset({(4, 2)}) and s[KOI] == (((6, 2), 1),))
strokek = lvl("""
##########
#........#
#E.....S.#
##C~~~w###
##########
""")
s = run(strokek, [T(8, 2), T(6, 3)])
check("Zusammenspiel Strich: der Strich endet vor dem Koi, der Koi wendet vor dem Strich",
      s is not None and strokes(s)[(6, 3)] == ((5, 3), (4, 3)) and s[KOI] == (((2, 3), -1),))
tr = koi_trace(pond("##C~~~C###"), 3)
check("zwei Koi (Reihenfolge nach Zeile, dann Spalte) wenden voreinander",
      tr[1] == (((3, 3), 1), ((5, 3), -1)) and tr[2] == (((4, 3), 1), ((6, 3), 1))
      and tr[3] == (((5, 3), 1), ((6, 3), -1)))
stack = lvl("""
##########
#........#
#........#
#.S.....E#
###C~~~###
##########
""")
s = run(stack, [T(3, 3), T(4, 2)])
check("0.4: der Koi traegt den Stapel: zwei Echos uebereinander fahren beide",
      s is not None and s[STATUES] == frozenset({(5, 3), (5, 2)}) and not s[FILLED])
kl = lvl("""
##########
#S.......#
##......E#
##C~~~~###
##########
""")
s = run(kl, [R])
check("0.3: Sprung auf den Koi direkt darunter: Inky landet auf ihm und wird getragen",
      at(s, (3, 2)) and s[KOI] == (((3, 3), 1),))
deepk = lvl("""
##########
#S.......#
##.......#
##.......#
##......E#
##C~~~~###
##########
""")
check("0.3: auch aus grosser Hoehe (der Weg bis auf den Koi ist frei)", at(run(deepk, [R]), (3, 4)))
aside = lvl("""
##########
#..S.....#
####.....#
##C~~~~#E#
##########
""")
check("0.3: neben dem Koi faellt Inky wie bisher ins Wasser", dead(run(aside, [R])))
later = lvl("""
##########
#.S......#
###......#
###.....E#
##C~~~~###
##########
""")
s = run(later, [R])
check("Bestand: ein Koi, der unter den Fallenden SCHWIMMT, faengt ihn (ohne ihn in dieser Aktion weiterzutragen)",
      at(s, (3, 3)) and s[KOI] == (((3, 4), 1),))
echok = lvl("""
##########
#........#
#S.......#
##......E#
##C~~~~###
##########
""")
s = run(echok, [T(2, 1)])
check("0.3: ein geworfenes Echo faellt auf den Koi und wird getragen",
      s is not None and s[STATUES] == frozenset({(3, 3)}) and not s[FILLED])
pushk = lvl("""
##########
#SB......#
###......#
###.....E#
###C~~~###
##########
""")
s = run(pushk, [R])
check("0.3: ein hinuntergeschobener Block landet auf dem Koi und wird getragen",
      s is not None and s[BLOCKS] == frozenset({(4, 3)}) and s[KOI] == (((4, 4), 1),))
foldk = lvl("""
##########
#........#
#.SP.....#
####.U...#
####...E##
####C~~###
##########
""")
s = run(foldk, [R, T(5, 2), T(1, 2), L])
check("0.3: ein Echo, dessen Faltboden wegklappt, landet auf dem Koi darunter und faehrt sofort mit",
      s is not None and s[STATUES] == frozenset({(1, 2), (4, 4)}) and not s[FILLED])
s = run(foldk, [R, T(5, 2), T(5, 1), L])
check("0.3 mit 0.4: ein fallender Stapel landet als Saeule und faehrt als Saeule",
      s is not None and s[STATUES] == frozenset({(4, 4), (4, 3)}) and not s[FILLED])
strk = lvl("""
##########
#........#
#Se......#
##......E#
##C~######
##########
""")
s = run(strk, [T(2, 2), R, R, S(2, 2)])
check("0.3: der Strich unter Inky verschwindet, er landet auf dem Koi darunter und faehrt mit",
      at(s, (2, 3)) and s[KOI] == (((2, 4), -1),))
ladk = lvl("""
##########
#S.H.....#
###H....E#
###C~~~###
##########
""")
check("0.3: an der Leiter faellt niemand: Inky haengt ueber dem Teich", at(run(ladk, [R, R]), (3, 1)))
killf = lvl("""
##########
#S.......#
##x......#
##......E#
##C~~~~###
##########
""")
s = run(killf, [R])
check("0.3: Toedliches auf dem Weg toetet vor der Landung", dead(s) and s[PLAYER] == (2, 2))
zk = lvl("""
##########
#S.......#
##.z....E#
##C~~~~###
##########
""")
s = run(zk, [R])
check("0.3 mit Siegel: getragen wird in ein Siegel bei ungeradem Takt nicht (fest): abgestreift, Inky faellt",
      dead(s) and s[PLAYER] == (2, 3))
Lk = lvl("""
##########
#S.......#
##.L....E#
##C~~~~###
##########
""")
s = run(Lk, [R])
check("0.3 mit 0.1: gelandet, in die Schere getragen, ungerade: tot in der Schere", dead(s) and s[PLAYER] == (3, 2))
BACK = """
##########
#........#
#....{}...#
#.S.....E#
###C~~~###
##########
"""
WAIT = [T(3, 3), L, R, L, R, T(1, 3)]
inkyk = lvl(BACK.format("."))
s = run(inkyk, WAIT + [R])
check("0.4: Inky auf einem Echo auf dem Koi: beide fahren",
      at(s, (4, 2)) and (4, 3) in s[STATUES] and s[KOI] == (((4, 4), 1),))
s = run(inkyk, WAIT + [R, T(3, 2)])
check("0.4: und weiter", at(s, (5, 2)) and (5, 3) in s[STATUES])
inkyw = lvl(BACK.format("#"))
s = run(inkyw, WAIT + [R, T(3, 2)])
check("0.4: Inkys Zelle am Ziel ist Wand: er wird abgestreift und faellt ins Wasser, das Echo faehrt weiter",
      dead(s) and s[PLAYER] == (4, 4) and (5, 3) in s[STATUES])
twoh = lvl("""
##########
#........#
#.....#..#
#.S......#
###C~~~#E#
##########
""")
s = run(twoh, [T(3, 3), T(4, 2), L])
check("0.4: das obere Echo trifft auf eine Wand und wird abgestreift (es fuellt das Wasser), das untere faehrt weiter",
      s is not None and s[STATUES] == frozenset({(6, 3)}) and s[FILLED] == frozenset({(5, 4)}))
lowb = lvl("""
##########
#........#
#........#
#.S...#..#
###C~~~#E#
##########
""")
s = run(lowb, [T(3, 3), T(4, 2), L])
check("0.4: trifft das unterste Stueck auf Festes, bleibt die ganze Saeule: es fuellt, das obere landet darauf",
      s is not None and s[FILLED] == frozenset({(5, 4)}) and s[STATUES] == frozenset({(5, 3)}))
xk = lvl("""
##########
#........#
#.S..x...#
###C~~~#E#
##########
""")
s = run(xk, [T(3, 2), L])
check("0.4: Fracht, die der Koi in den Radiergummi traegt, geht verloren (wie beim Hineinfallen)",
      s is not None and not s[STATUES] and s[SPENT] == 1 and s[KOI] == (((5, 3), 1),))
wetst = lvl("""
##########
#........#
#........#
#.S.....E#
###C~~~###
##########
""", extra="# wet: on\n# wet_actions: 4\n")
s = run(wetst, [T(3, 3), T(4, 2)])
check("0.4: auch nasse Stapel fahren und behalten ihren Trockentimer",
      s is not None and dict(s[WET]) == {(5, 3): 3, (5, 2): 4})
blst = lvl("""
##########
#........#
#........#
#SB.....E#
###C~~~###
##########
""")
s = run(blst, [R, T(4, 2)])
check("0.4: ein Echo auf einem Block auf dem Koi: beide fahren",
      s is not None and s[BLOCKS] == frozenset({(5, 3)}) and s[STATUES] == frozenset({(5, 2)}))
glst = lvl("""
##########
#........#
#...e....#
#.S.....E#
###C~~~###
##########
""")
s = run(glst, [T(3, 3), T(4, 2), L])
check("0.4: klebt das obere Stueck (Pinselpunkt), bleibt es haengen, das untere faehrt allein",
      s is not None and (4, 2) in s[STATUES] and (6, 3) in s[STATUES] and not s[FILLED])
s = run(lvl("""
##########
#SO....#E#
###C######
##########
"""), [R])
check("ein Brocken rollt ueber den Koi wie ueber Boden",
      s is not None and s[BOULDERS] == frozenset({(6, 1)}))
tr = koi_trace(pond("##C~~Y####"), 3)
check("Zusammenspiel Bambus: der Koi wendet vor dem Spross",
      [k[0] for k in tr] == [((2, 3), 1), ((3, 3), 1), ((4, 3), 1), ((3, 3), -1)])
gluek = lvl("""
##########
#........#
#.S.e...E#
###C~~~###
##########
""")
s = run(gluek, [T(3, 2)])
check("Fracht in einen Pinselpunkt getragen: das Echo klebt dort und zieht den Strich",
      s is not None and s[STATUES] == frozenset({(4, 2)}) and strokes(s)[(4, 2)] == ((5, 2), (6, 2), (7, 2)))
s = run(gluek, [T(3, 2), L])
check("festgeklebte Tinte traegt der Koi nicht weiter",
      s is not None and s[STATUES] == frozenset({(4, 2)}) and s[KOI] == (((5, 3), 1),))
blockk = lvl("""
##########
#SB.....E#
###C~~~###
##########
""")
s = run(blockk, [R])
check("ein Block auf dem Koi faehrt mit", s is not None and s[BLOCKS] == frozenset({(4, 1)}))

# ---------------------------------------------------------------------
head("Bambus Y")


def up(d):
    """Startzustand mit wachem Bambus (fuer die Wachstumsregeln)."""
    st = solver.start_state(d)
    return st[:AWAKE] + (frozenset(d.sprouts),) + st[AWAKE + 1:]


def runw(d, actions):
    return run(d, actions, up(d))


def heights(d, n, pre=(), first=R):
    """Bambushoehe nach jeder von n Aktionen, in denen Inky hin und her geht
    (der Bambus ist von Anfang an wach)."""
    st = runw(d, list(pre))
    out = []
    moves = [first, L if first == R else R]
    for i in range(n):
        st = run(d, [moves[i % 2]], st)
        assert st is not None
        out.append(bamboo(st).get(d.sprouts[0], 0))
    return out


WIDE = """
#########
#.......#
#.......#
#.......#
#S.....E#
####Y####
"""
wide = lvl(WIDE)
check("Grundfall: waechst nur bei ungeradem Takt (jede zweite Aktion), hoechstens drei",
      heights(wide, 8) == [1, 1, 2, 2, 3, 3, 3, 3])
s = runw(wide, [R, L, R, L, R])
check("gewachsene Zellen sind fest", solid(wide, s, (4, 4)) and solid(wide, s, (4, 2))
      and not solid(wide, s, (4, 1)))
check("Header bamboo: 1 begrenzt die Hoehe",
      heights(lvl(WIDE, extra="# bamboo: 1\n"), 6) == [1, 1, 1, 1, 1, 1])
check("Header bamboo: 0: er waechst nie", heights(lvl(WIDE, extra="# bamboo: 0\n"), 4) == [0] * 4)
s = runw(wide, [T(4, 4)])
check("ein Echo auf dem Spross haelt ihn klein",
      s is not None and s[STATUES] == frozenset({(4, 4)}) and heights(wide, 6, [T(4, 4)]) == [0] * 6)
check("ist er schon gewachsen, ist die Zelle fest: kein Wurfziel mehr",
      solver.throw_outcome(wide, runw(wide, [R]), (4, 4)) is None)
doorb = lvl("""
#########
#.......#
#SP.D..E#
####Y####
""")
check("AUSLEGUNG: er waechst in eine offene Tuerzelle hinein und versperrt sie fuer immer",
      bamboo(runw(doorb, [R])) == {(4, 3): 1} and solid(doorb, runw(doorb, [R, R]), (4, 2)))
xb = lvl("""
#########
#.......#
#S..x..E#
####Y####
""")
check("AUSLEGUNG: er waechst auch in Radiergummi und andere nicht feste Zellen (nur E, X, * sind tabu)",
      bamboo(runw(xb, [R])) == {(4, 3): 1} and solid(xb, runw(xb, [R]), (4, 2)))
check("nimmt man das Echo weg, waechst er wieder (im naechsten ungeraden Takt)",
      bamboo(runw(wide, [T(4, 4), R, S(4, 4)])) == {(4, 5): 1}
      and heights(wide, 4, [T(4, 4), R, S(4, 4)], first=L) == [1, 2, 2, 3])
near = lvl("""
#########
#.......#
#.......#
#.......#
#..S...E#
####Y####
""")
s = runw(near, [R, T(2, 4), S(2, 4)])
check("steht Inky auf dem Spross, waechst er nicht", at(s, (4, 4)) and bamboo(s) == {})
s = runw(wide, [R, R, R, T(2, 3), T(1, 3)])
check("steht Inky auf der Spitze, waechst er nicht weiter",
      at(s, (4, 3)) and bamboo(s) == {(4, 5): 1})
bs = lvl("""
#########
#.......#
#.......#
#.e.....#
#S.....E#
####Y####
""")
s = runw(bs, [T(2, 3)])
check("der Strich deckelt den Bambus: er stoppt unter dem Strich",
      s is not None and (4, 3) in strokes(s)[(2, 3)] and bamboo(s) == {(4, 5): 1}
      and heights(bs, 4, [T(2, 3)]) == [1] * 4)
s = runw(bs, [R, L, R, T(2, 3)])
check("der Strich endet vor gewachsenem Bambus",
      s is not None and bamboo(s)[(4, 5)] == 2 and strokes(s)[(2, 3)] == ((3, 3),))
check("waechst nicht in den Tropfen",
      heights(lvl("""
#########
#.......#
#...*...#
#S.....E#
####Y####
"""), 6) == [1] * 6)
check("waechst nicht in den Ausgang",
      heights(lvl("""
#########
#.......#
#...E...#
#S......#
####Y####
"""), 6) == [1] * 6)
zb = lvl("""
#########
#.......#
#S..z..E#
####Y####
""")
check("Siegel im selben Takt: das Siegel ist dann fest, der Bambus waechst nie hinein",
      heights(zb, 6) == [0] * 6)
blockb = lvl("""
#########
#.......#
#.......#
#.SB...E#
####Y####
""")
s = runw(blockb, [R])
check("ein Block auf dem Spross haelt ihn klein",
      s is not None and s[BLOCKS] == frozenset({(4, 3)}) and heights(blockb, 4, [R], first=L) == [0] * 4)
check("Bambus wird zur Stufe: gewachsen laesst er sich besteigen", at(runw(wide, [R, R, R]), (4, 3)))
FLUSH = """
#########
#{}...E#
####Y####
#########
"""
check("0.6: ein bodengleicher Spross hat keine Nachbarzelle: Hinuebergehen weckt ihn erst beim Verlassen",
      not run(lvl(FLUSH.format("S..")), [R, R])[AWAKE]
      and awake(run(lvl(FLUSH.format("S..")), [R, R, R, R])) == {(4, 2)})
check("0.6: (frueher unloesbar) man kommt hinueber; hinter einem waechst der Gang zu",
      solver.bfs(lvl(FLUSH.format("S..")), 0)[0] == 6
      and bamboo(run(lvl(FLUSH.format("S..")), [R, R, R, R, R])) == {(4, 2): 1})
lid2 = lvl("""
#########
#.......#
#S.....E#
####Y####
#########
""", ink=1)
check("zwei Zellen hoher Gang: loesbar", solver.bfs(lid2, 1)[0] is not None)
STAND = """
#########
#.......#
#.......#
#.......#
#.......#
#S..Y..E#
#########
"""
st = lvl(STAND)
check("0.6: er startet schlafend und waechst nie, solange niemand ihn weckt",
      not solver.start_state(st)[AWAKE] and bamboo(run(st, [R, L, R, L, R, L])) == {}
      and not run(st, [R, L, R, L, R, L])[AWAKE])
s = run(st, [R, R])
check("0.6: Inky in der Zelle links neben dem Spross weckt ihn (am Ende der Aktion)",
      at(s, (3, 5)) and awake(s) == {(4, 5)} and bamboo(s) == {})
check("0.6: wach waechst er bei der naechsten ungeraden Aktion und immer weiter, auch wenn Inky geht",
      bamboo(run(st, [R, R, L])) == {(4, 5): 1} and bamboo(run(st, [R, R, L, L, R])) == {(4, 5): 2})
near2 = lvl(STAND.replace("S..Y", ".S.Y"))
s = run(near2, [R])
check("0.6: geweckt in einer ungeraden Aktion: er waechst nicht in derselben, sondern zwei spaeter",
      awake(s) == {(4, 5)} and bamboo(s) == {} and bamboo(run(near2, [R, L])) == {}
      and bamboo(run(near2, [R, L, R])) == {(4, 5): 1})
right = lvl("""
#########
#.......#
#.......#
#E..Y..S#
#########
""")
check("0.6: auch von rechts", awake(run(right, [L, L])) == {(4, 3)})
high = lvl(STAND.replace("#.......#\n#S..Y..E#", "#..S....#\n####Y..E#"))
check("0.6: eine Zelle hoeher daneben (auf der Stufe neben ihm) weckt nicht: gezaehlt wird die Hoehe des obersten Stuecks",
      not run(high, [L, R])[AWAKE])
spawn = lvl(STAND.replace("S..Y", "..SY"))
check("0.6: beim Raumstart schlaeft er immer, auch neben Inky; die erste Aktion, an deren Ende Inky noch dort steht, weckt ihn",
      not solver.start_state(spawn)[AWAKE] and awake(run(spawn, [T(2, 4)])) == {(4, 5)}
      and not run(spawn, [L])[AWAKE])
s = run(st, [R, T(4, 4)])
check("0.6: ein Echo auf ihm weckt nicht", s is not None and (4, 4) in s[STATUES] and not s[AWAKE])
s = run(st, [R, T(4, 4), S(4, 4)])
check("0.6: das Echo auf ihm zurueckgeholt: er wacht auf", s is not None and awake(s) == {(4, 5)} and bamboo(s) == {})
st4 = lvl(STAND, extra="# radius: 5\n")
s = run(st4, [R, T(4, 4), T(4, 3), S(4, 4)])
check("0.6: das untere von zwei Echos weg, das obere faellt nach: verlassen ist verlassen",
      s is not None and (4, 4) in s[STATUES] and awake(s) == {(4, 5)})
s = run(st4, [R, T(4, 4), T(4, 3), S(4, 3)])
check("0.6: nur das obere weg: er schlaeft weiter", s is not None and not s[AWAKE])
blkb = lvl("""
#########
#.......#
#SB.....#
##Y....E#
#########
""")
s = run(blkb, [R])
check("0.6: ein Block, der auf ihm stand, wird heruntergeschoben und Inky steht nun auf ihm: geweckt",
      at(s, (2, 2)) and awake(s) == {(2, 3)})
walk = lvl("""
#########
#.......#
#S.....E#
##Y######
#########
""")
check("0.6: Inky steht auf ihm: schlaeft; geht herunter: wach",
      not run(walk, [R])[AWAKE] and awake(run(walk, [R, R])) == {(2, 3)})
wetk2 = lvl(STAND, extra="# wet: on\n# wet_actions: 1\n")
s = run(wetk2, [R, T(4, 4), L])
check("0.6: ein Echo, das auf ihm trocknet, hat ihn nicht verlassen", s is not None and (4, 4) in s[STATUES] and not s[AWAKE])
eatb = lvl("""
##########
#........#
#......SE#
#.k....###
####Y#####
##########
""", extra="# radius: 4\n")
s = run(eatb, [T(4, 3), T(6, 3)])
check("0.6: der Fresser frisst das Echo auf ihm: verlassen, er wacht auf",
      s is not None and s[STATUES] == frozenset({(6, 3)}) and awake(s) == {(4, 4)})
presb = lvl("""
#########
#.......#
#...L...#
#S..Y..E#
#########
""")
s = run(presb, [R, T(4, 2), L])
check("0.6: ein Echo auf ihm wird von der Schere zerschnitten: verlassen, er wacht auf",
      s is not None and not s[STATUES] and awake(s) == {(4, 3)})
two = lvl("""
##########
#........#
#........#
#S..Y.Y.E#
##########
""")
s = run(two, [R, R])
check("0.6: jeder Spross schlaeft fuer sich", awake(s) == {(4, 3)})
mid = lvl("""
##########
#........#
#........#
#S..Y.Y.E#
##########
""")
s = run(mid, [R, R, R, R])
check("0.6: zwischen zwei Sprossen weckt Inky beide", at(s, (5, 3)) and awake(s) == {(4, 3), (6, 3)})
LIFT = """
#########
#..E....#
#..#....#
#..#....#
#S...#..#
####Y####
"""
check("0.7: der Aufzug ist erlaubt: ab- und wieder aufsteigen hebt Inky bis zum Ausgang, ohne Echo",
      solver.bfs(lvl(LIFT), 0)[0] is not None and solver.bfs(lvl(LIFT, extra="# bamboo: 1\n"), 0)[0] is None)
tipn = lvl(STAND, extra="# bamboo: 1\n")
check("0.6: einmal wach, immer wach", awake(run(tipn, [R, R, L, L, R, L])) == {(4, 5)})
s = run(near2, [R])
check("0.6: wach und schlafend sind verschiedene Zustaende (Schluessel)",
      solver.key_of(s) != solver.key_of(s[:AWAKE] + (frozenset(),) + s[AWAKE + 1:]))

# ---------------------------------------------------------------------
head("Lauf D, Teil 1: Ecken und Frosch")
# 1.1 Sichtlinie: Diagonalschritt zwischen zwei festen Eckzellen ist zu.
cor = lvl("""
#######
#.....#
#..#..#
#.#S.E#
#..#..#
#.....#
#######
""")
s0 = solver.start_state(cor)
check("1.1: Wurf schraeg zwischen zwei Waenden hindurch ist ungueltig",
      s0[PLAYER] == (3, 3) and not solver.line_of_sight(cor, solver.W(s0), (3, 3), (2, 2))
      and solver.throw_outcome(cor, s0, (2, 2)) is None
      and solver.throw_outcome(cor, s0, (2, 4)) is None)
check("1.1: ist nur eine Eckzelle fest, bleibt der Wurf schraeg gueltig",
      solver.throw_outcome(cor, s0, (4, 2)) == ("rest", (4, 5), (4, 2))
      and solver.throw_outcome(cor, s0, (4, 4)) == ("rest", (4, 5), (4, 4)))
cor1 = lvl("""
#######
#.....#
#..#..#
#..S.E#
#.###.#
#.....#
#######
""")
s0 = solver.start_state(cor1)
check("1.1: nur eine Eckzelle fest (Wand): der Wurf geht schraeg vorbei und faellt auf den Sims",
      solver.throw_outcome(cor1, s0, (2, 2)) == ("rest", (2, 3), (2, 2)))
s = run(cor1, [T(2, 2)])
check("1.1: ein liegendes Echo zaehlt als Eckzelle: mit der Wand ist die Ecke zu",
      s is not None and solver.throw_outcome(cor1, s, (2, 2)) is None)
suck = lvl("""
#######
#S....#
##.#..#
#.#..E#
#######
""")
s = run(suck, [T(2, 2)])
check("1.1: Zurueckholen von dort, wo die Ecke offen ist: gueltig",
      s is not None and (2, 2) in s[STATUES] and run(suck, [T(2, 2), S(2, 2)]) is not None)
s = run(suck, [T(2, 2), R, R, R, L])
check("1.1: Zurueckholen durch eine geschlossene Ecke ist ungueltig",
      at(s, (3, 3)) and not solver.can_suck(suck, s, (2, 2))
      and run(suck, [T(2, 2), R, R, R, L, S(2, 2)]) is None)
lg = lvl("""
#########
#.......#
#.......#
#..#....#
#.#.....#
#...S...#
#E..#...#
#########
""")
check("1.1: auch ein langer Wurf (Diagonalschritt mitten in der Linie) wird gesperrt",
      not solver.line_of_sight(lg, solver.W(solver.start_state(lg)), (4, 5), (1, 2))
      and solver.line_of_sight(lg, solver.W(solver.start_state(lg)), (4, 5), (1, 5)))
# 1.2 Frosch wirft immer, Flug endet am Hindernis.
imp = lvl("""
##########
#...#....#
#S......E#
##)#######
""")
check("1.2: zweite Bahnzelle fest: Inky fliegt in die erste und faellt davor",
      at(run(imp, [R]), (3, 2)))
imp2 = lvl("""
##########
#..#.....#
#S......E#
##)#######
""")
check("1.2: erste Bahnzelle fest: Inky huepft nur und bleibt auf dem Frosch",
      at(run(imp2, [R]), (2, 2)))
check("1.2: der Huepfer ist kein neuer Wurf: weitergehen geht normal",
      at(run(imp2, [R, R]), (3, 2)))
s = run(imp, [T(2, 2)])
check("1.2: dasselbe fuer ein Echo: es faellt vor die Wand",
      s is not None and s[STATUES] == frozenset({(3, 2)})
      and solver.throw_outcome(imp, solver.start_state(imp), (2, 2)) == ("rest", (3, 2), (2, 2)))
pv = solver.throw_preview(imp, solver.start_state(imp), (2, 2))
check("1.2: Wurfvorschau nennt den verkuerzten Flug", pv is not None
      and pv["flings"] == [((2, 2), (3, 1))] and pv["cell"] == (3, 2))
pv = solver.throw_preview(imp2, solver.start_state(imp2), (2, 2))
check("1.2: Huepfer in der Vorschau: von == nach, das Echo liegt auf dem Frosch",
      pv is not None and pv["flings"] == [((2, 2), (2, 2))] and pv["cell"] == (2, 2))
impb = lvl("""
##########
#........#
#SB...#.E#
###)######
""")
s = run(impb, [R])
check("1.2: ein geschobener Block fliegt bis vor das Hindernis (Ziel fest)",
      s is not None and s[BLOCKS] == frozenset({(5, 2)}) and s[PLAYER] == (2, 2))
pit = lvl("""
##########
#..*.....#
#S...#..E#
##)#.#####
####x#####
##########
""")
s = run(pit, [R])
check("1.2: durchflogene Bahnzelle sammelt den Tropfen, vom Ende faellt Inky normal (hier in den Tod)",
      dead(s) and s[DROP] and s[PLAYER] == (4, 4))
check("1.2: ein Echo faellt vom Ende genauso und geht verloren",
      solver.throw_outcome(pit, solver.start_state(pit), (2, 2)) == ("lost", (4, 4), (2, 2)))
c2 = lvl("""
##########
#........#
#S...#..E#
##)#(#####
""")
check("1.2: der kurze Flug faellt auf einen zweiten Frosch: die Kette geht weiter",
      at(run(c2, [R]), (1, 2)))
s = run(lvl("""
##########
#........#
#S...#..E#
##)#######
"""), [R])
check("1.2: Ziel fest: Inky endet in der zweiten Bahnzelle und faellt davor", at(s, (4, 2)))
arcx2 = lvl("""
##########
#..x.....#
#S...#..E#
##)#######
""")
check("1.2: toedliche Zelle vor dem Ende toetet weiter (durchflogen)",
      dead(run(arcx2, [R])) and run(arcx2, [R])[PLAYER] == (3, 1))
edge = lvl("""
######
#....#
#.S..#
#E#)##
""")
check("1.2: Bahn an der Aussenwand: der Flug endet in der ersten Bahnzelle", at(run(edge, [R]), (4, 2)))

# ---------------------------------------------------------------------
head("Lauf F, 1.2: Froschbahn prueft Ecken")
fc1 = lvl("""
##########
#.#......#
#S.#....E#
##)#######
""")
check("F1.2: erster Bahnschritt zwischen zwei festen Ecken: Inky huepft nur",
      at(run(fc1, [R]), (2, 2)))
check("F1.2: dasselbe fuer ein Echo: es bleibt auf dem Frosch liegen",
      solver.throw_outcome(fc1, solver.start_state(fc1), (2, 2)) == ("rest", (2, 2), (2, 2)))
fc1b = lvl("""
##########
#........#
#S.#....E#
##)#######
""")
check("F1.2: ist beim ersten Schritt nur eine Ecke fest, fliegt er wie bisher",
      at(run(fc1b, [R]), (5, 2)))
fc2 = lvl("""
##########
#....#...#
#S..#...E#
##)#######
""")
check("F1.2: letzter Schritt zwischen zwei festen Ecken: der Flug endet davor (Wandkopf)",
      at(run(fc2, [R]), (4, 1)))
fc2b = lvl("""
##########
#........#
#S..#...E#
##)#######
""")
check("F1.2: ist beim letzten Schritt nur eine Ecke fest, landet er im Ziel",
      at(run(fc2b, [R]), (5, 2)))
fc3 = lvl("""
##########
#....#...#
#S......E#
##)#######
""")
check("F1.2: ohne Echo landet er im Ziel (Ecke oben fest, unten frei)", at(run(fc3, [R]), (5, 2)))
s = run(fc3, [T(4, 2)])
check("F1.2: ein liegendes Echo zaehlt als Ecke: mit der Wand ist der letzte Schritt zu",
      s is not None and (4, 2) in s[STATUES] and at(run(fc3, [T(4, 2), R]), (4, 1)))
pv = solver.throw_preview(fc2, solver.start_state(fc2), (2, 2))
check("F1.2: Wurfvorschau nennt den an der Ecke verkuerzten Flug", pv is not None
      and pv["flings"] == [((2, 2), (4, 1))] and pv["cell"] == (4, 1))

# ---------------------------------------------------------------------
head("R1 bis R3 mit den neuen Mechaniken")
check("R1: vom Schiff ins offene Wasser treten ist gueltig und toetet", dead(run(sh, [R, L])))
r2 = lvl(BRIDGE, ink=0)
s = run(r2, [T(2, 3)])
check("R2: Wurf ohne Tinte auf den Pinselpunkt ist gueltig, das Echo landet, Inky loest sich auf",
      dead(s) and (2, 3) in s[STATUES])
r2f = lvl(FROG, ink=0)
s = run(r2f, [T(2, 2)])
check("R2: Wurf ohne Tinte auf den Frosch ist gueltig (das Echo fliegt), Inky loest sich auf",
      dead(s) and s[STATUES] == frozenset({(5, 2)}))
check("R3: ein Wurf, den der Frosch in die Dornen schleudert, ist erlaubt und kostet die Tinte",
      solver.throw_outcome(spike, solver.start_state(spike), (2, 2))[0] == "lost")
check("R3: ein Wurf durch den offenen Faltboden in den Radiergummi ist erlaubt",
      solver.throw_outcome(f, run(f, [R, R, R]), (5, 2)) == ("lost", (5, 4), (5, 2)))
check("die Loesungssuche liefert auch hier nie einen toten Zustand",
      all(not n[DEAD] for d in (f, sh, fr, br, ko, wide)
          for _a, n in solver.successors(d, solver.start_state(d))))

# ====================================================================== W4 Regen
RN = 18


def wet(s):
    return dict(s[WET])


def rain(d, s, cell):
    return solver.in_rain(d, solver.W(s), cell)


RAIN3 = "# rain: 3\n"
head("Lauf T1: Regen")
ra = lvl("""
###....#
#......#
#S....E#
########
""", extra=RAIN3)
s0 = solver.start_state(ra)
check("T1 Regen: unter der Wand ist es trocken, unter offenem Himmel regnet es",
      not rain(ra, s0, (1, 2)) and not rain(ra, s0, (2, 2)) and rain(ra, s0, (3, 2))
      and rain(ra, s0, (3, 0)))
check("T1 Regen: ohne `rain` regnet es nie und der Zustand hat keinen Zusatz",
      solver.start_state(fc3)[RN] is None and s0[RN] == (3, -99, frozenset(), -1))
s = run(ra, [T(4, 2)])
check("T2 Regen: ein Echo im Regen ist nass, nach dem Wurf steht sein Zaehler auf n (2.2)",
      s is not None and wet(s) == {(4, 2): 3} and not s[STATUES] and s[SPENT] == 1)
s = run(ra, [T(4, 2), R])
check("T1 Regen: jede Aktion, die es im Regen beendet, kostet eins", wet(s) == {(4, 2): 2})
check("T2 Regen: es haelt drei volle Zuege nach dem Wurf", wet(run(ra, [T(4, 2), R, L])) == {(4, 2): 1})
s = run(ra, [T(4, 2), R, L, R])
check("T1 Regen: bei null verlaeuft es, die Tinte ist sofort wieder bei Inky",
      s is not None and not wet(s) and not s[STATUES] and s[SPENT] == 0 and alive(s))
s = run(ra, [T(2, 2)])
check("T1 Regen: ein Echo unter einem Dach ist sofort trocken und fest, ohne Zaehler",
      s is not None and s[STATUES] == frozenset({(2, 2)}) and not wet(s))
check("T1 Regen: es bleibt dort beliebig lange",
      run(ra, [T(2, 2), T(2, 1), S(2, 1), T(2, 1), S(2, 1)])[STATUES] == frozenset({(2, 2)}))
check("T1 Regen: auf ein nasses Echo steigt man nicht, man schiebt es",
      wet(run(ra, [R, T(3, 2), R])) == {(4, 2): 2})
s = run(ra, [R, R])
check("T1 Inky: eine Aktion im Regen kostet eins", at(s, (3, 2)) and s[RN][0] == 2)
check("T1 Inky: zwei Aktionen im Regen ueberlebt er", alive(run(ra, [R, R, R])) and run(ra, [R, R, R])[RN][0] == 1)
check("T1 Inky: die dritte Aktion im Regen laesst ihn zerfliessen", dead(run(ra, [R, R, R, R])))
check("T1 Inky: unter einem Dach steht der Zaehler sofort wieder auf n",
      run(ra, [R, R, R, L, L]) is None and run(ra, [R, R, L])[RN][0] == 3
      and run(ra, [R, R, L, R])[RN][0] == 2)
check("T1 Inky: auch ein Wurf im Regen zaehlt als Aktion",
      run(ra, [R, R, T(5, 2)])[RN][0] == 1 and dead(run(ra, [R, R, T(5, 2), S(5, 2)])))
rb = lvl("""
###...##
#.....##
#S...E##
########
""", extra=RAIN3)
check("T1 Inky: wer mit der dritten Aktion im Ausgang steht, hat gewonnen (Sieg vor dem Regen)",
      won(run(rb, [R, R, R, R])))
rc = lvl("""
#..#####
#......#
#S....E#
########
""", extra=RAIN3)
s = run(rc, [T(2, 2), R])
check("T1 Regen: ein Echo, das im selben Zug unter ein Dach geschoben wird, verliert nichts und ist trocken",
      s is not None and s[STATUES] == frozenset({(3, 2)}) and not wet(s) and s[SPENT] == 1)
s = run(ra, [T(3, 2), T(3, 1)])
check("T1 Dach: ein Echo ist Dach ueber einem Echo: das untere ist sofort trocken",
      s is not None and s[STATUES] == frozenset({(3, 2)}) and wet(s) == {(3, 1): 3})
s = run(ra, [T(3, 2), T(3, 1), R, L, R])
check("T1 Dach: verlaeuft das obere, ist das untere wieder nass mit Zaehler n",
      s is not None and wet(s) == {(3, 2): 3} and not s[STATUES] and s[SPENT] == 1)
rd = lvl("""
#......#
#SB....#
###....#
#.....E#
########
""", extra=RAIN3)
s = run(rd, [T(3, 0)])
check("T1 Dach: Vorlauf, das Echo liegt nass im Regen", wet(s) == {(3, 3): 3})
s = run(rd, [T(3, 0), R])
check("T1 Dach: ein Block ist Dach: faellt er auf das Echo, ist es trocken",
      s is not None and s[BLOCKS] == frozenset({(3, 2)}) and s[STATUES] == frozenset({(3, 3)}))
check("T1 Dach: Inky ist kein Dach", wet(run(ra, [R, T(3, 2), T(3, 1)])) == {(3, 1): 3})
rf = lvl("""
####.###
#...U..#
#SP...E#
########
""", extra=RAIN3)
check("T1 Dach: der offene Faltboden ist kein Dach", wet(run(rf, [T(4, 2)])) == {(4, 2): 3})
s = run(rf, [T(4, 2), R])
check("T1 Dach: der feste Faltboden ist ein Dach auf Zeit: das Echo darunter ist trocken",
      s is not None and s[STATUES] == frozenset({(4, 2)}) and not wet(s))
check("T1 Dach: geht der Faltboden wieder auf, ist das Echo nass mit Zaehler n (und zaehlt gleich eins)",
      wet(run(rf, [T(4, 2), R, L])) == {(4, 2): 2})
rs = lvl("""
#......#
#S.b~.E#
##....##
########
""", extra=RAIN3)
s0 = solver.start_state(rs)
check("T1 Dach: das Schiff ist ein Dach, offenes Wasser nicht",
      not rain(rs, s0, (3, 2)) and rain(rs, s0, (4, 2)))
rp = lvl("""
#......#
#S.....#
##pD..E#
##...P##
########
""", extra=RAIN3)
s0 = solver.start_state(rp)
check("T1 Dach: heiles Seidenpapier und die geschlossene Tuer sind Daecher",
      not rain(rp, s0, (2, 3)) and not rain(rp, s0, (3, 3)) and rain(rp, s0, (4, 3)))

head("Lauf T1: Weichpapier")
so = lvl("""
########
#......#
#S....E#
##uu####
##..####
########
""")
s0 = solver.start_state(so)
check("T1 Weichpapier: fest, bevor zum ersten Mal etwas darauf stand", solid(so, s0, (2, 3)))
s = run(so, [R])
check("T1 Weichpapier: fest, solange Inky darauf steht", at(s, (2, 2)) and solid(so, s, (2, 3)))
s = run(so, [R, R])
check("T1 Weichpapier: verlaesst Inky es, reisst es und ist Luft",
      at(s, (3, 2)) and not solid(so, s, (2, 3)) and solid(so, s, (3, 3)))
check("T1 Weichpapier: wer zurueckgeht, faellt durch das Loch", at(run(so, [R, R, L]), (2, 4)))
sot = lvl("""
#######
#S....E
##u####
#######
""")
s = run(sot, [R, R, R, T(2, 1)])
check("T2 Weichpapier: ein Echo in der gerissenen Zelle ist fest (Fehler aus T1 behoben)",
      s is not None and (2, 2) in s[STATUES] and solid(sot, s, (2, 2)))
check("T2 Weichpapier: Inky geht ueber das Echo im Loch und faellt nicht hinein", at(run(sot, [R, R, R, T(2, 1), L, L]), (2, 1)))
s = run(so, [T(2, 2)])
check("T1 Weichpapier: ein Echo traegt es", s[STATUES] == frozenset({(2, 2)}) and solid(so, s, (2, 3)))
s = run(so, [T(2, 2), S(2, 2)])
check("T1 Weichpapier: wird das Echo zurueckgeholt, reisst es", not solid(so, s, (2, 3)))
s = run(so, [T(2, 2), T(2, 1)])
check("T1 Weichpapier: unter zwei Echos uebereinander reisst es sofort, beide fallen",
      s is not None and s[STATUES] == frozenset({(2, 4), (2, 3)}) and solid(so, s, (2, 3)))  # T2: das Echo im Loch ist fest
s = run(so, [T(2, 2), R])
check("T1 Weichpapier: unter Inky auf einem Echo reisst es sofort, beide fallen",
      at(s, (2, 3)) and s[STATUES] == frozenset({(2, 4)}))
sb = lvl("""
########
#SB...E#
###u####
###.####
########
""")
s = run(sb, [R])
check("T1 Weichpapier: unter einem Block reisst es sofort",
      at(s, (2, 1)) and s[BLOCKS] == frozenset({(3, 3)}) and not solid(sb, s, (3, 2)))
sr = lvl("""
###..###
#S....E#
###u####
###.####
########
""", extra=RAIN3)
s0 = solver.start_state(sr)
check("T1 Weichpapier: es ist ein Dach", not rain(sr, s0, (3, 3)))
s = run(sr, [T(3, 1), R])
check("T1 Weichpapier unter einem nassen Echo: es traegt", wet(s) == {(3, 1): 2} and solid(sr, s, (3, 2)))
s = run(sr, [T(3, 1), R, L, R])
check("T1 Weichpapier unter einem verlaufenden Echo: verlaeuft das Echo, reisst es",
      s is not None and not wet(s) and s[SPENT] == 0 and not solid(sr, s, (3, 2)))

head("Lauf T1: Loeschblatt")
bl = lvl("""
###..###
#S.v..E#
########
""", extra=RAIN3)
s = run(bl, [T(3, 1)])
check("T1 Loeschblatt: ein Echo, das dort zur Ruhe kommt, ist im Regen sofort trocken",
      s is not None and s[STATUES] == frozenset({(3, 1)}) and not wet(s))
s = run(bl, [T(3, 1), R, L, R, L, R])
check("T1 Loeschblatt: es verlaeuft nie", s[STATUES] == frozenset({(3, 1)}) and s[SPENT] == 1)
check("T1 Loeschblatt: es laesst sich nie mehr zurueckholen",
      not solver.can_suck(bl, run(bl, [T(3, 1)]), (3, 1)) and run(bl, [T(3, 1), S(3, 1)]) is None)
check("T1 Loeschblatt: daneben verlaeuft ein Echo wie sonst",
      wet(run(bl, [T(4, 1)])) == {(4, 1): 3})
check("T1 Loeschblatt: Inky geht darueber wie ueber Luft ueber Boden", at(run(bl, [R, R]), (3, 1)))
check("T1 Loeschblatt: das gebundene Echo ist fest und nicht schiebbar (hier versperrt es den Gang)",
      solid(bl, run(bl, [T(3, 1), R]), (3, 1)) and run(bl, [T(3, 1), R, R]) is None)

head("Lauf T1: Wolke")
cl = lvl("""
#...K....#
#........#
#....S..E#
##########
""", extra=RAIN3)
s0 = solver.start_state(cl)
check("T1 Wolke: es regnet nur in den drei Spalten unter ihr",
      s0[RN][1] == 4 and rain(cl, s0, (3, 2)) and rain(cl, s0, (5, 2))
      and not rain(cl, s0, (2, 2)) and not rain(cl, s0, (6, 2)))
check("T1 Wolke: in ihrer Reihe und darueber regnet es nicht", not rain(cl, s0, (4, 0)))
s = run(cl, [T(3, 2)])
check("T2 Wolke: sie zieht nur, wenn Inky geht; ein Wurf bewegt sie nicht (2.3)",
      s is not None and s[RN][1] == 4 and wet(s) == {(3, 2): 3} and run(cl, [R])[RN][1] == 5)
s = run(cl, [T(3, 2), R])
check("T1 Wolke: was sie zuruecklaesst, trocknet sofort",
      s[RN][1] == 5 and s[STATUES] == frozenset({(3, 2)}) and not wet(s) and s[RN][0] == 1)
s = run(cl, [T(3, 2), T(7, 2)])
check("T2 Wolke: auch der zweite Wurf bewegt sie nicht; ein Echo neben ihr bleibt trocken",
      s[RN][1] == 4 and wet(s) == {(3, 2): 2} and s[STATUES] == frozenset({(7, 2)}) and s[RN][0] == 1)
check("T2 Wolke: Zurueckholen bewegt sie nicht", run(cl, [T(7, 2), S(7, 2)])[RN][1] == 4)
check("T1 Wolke: sie folgt Schritt fuer Schritt, Inky entkommt ihr im Gehen nicht",
      run(cl, [R, R])[RN][:2] == (1, 6) and rain(cl, run(cl, [R, R]), (7, 2))
      and dead(run(cl, [R, R, T(4, 2)])))
cs = lvl("""
#...K..I.#
#........#
#....S..E#
##########
""", extra=RAIN3)
s = run(cs, [R, R])
check("T1 Wolke: ein Wolken-Stopper haelt sie auf, dahinter ist Inky trocken",
      at(s, (7, 2)) and s[RN][1] == 5 and s[RN][0] == 3)
cw = lvl("""
#...K.#..#
#........#
#....S..E#
##########
""", extra=RAIN3)
s = run(cw, [R, R])
check("T1 Wolke und Wand: eine feste Zelle in ihrer Reihe haelt sie auf",
      at(s, (7, 2)) and s[RN][1] == 4 and s[RN][0] == 3)
ce = lvl("""
#.K......#
#........#
#S......E#
##########
""", extra=RAIN3)
s = run(ce, [T(4, 2)])
check("T1 Wolke und Wand: am Raumrand bleibt sie stehen (drei Zellen breit)",
      s is not None and s[RN][1] == 2 and s[STATUES] == frozenset({(4, 2)}))
check("T1 Wolke: ohne `rain` im Raumkopf ist der Raum ungueltig",
      solver.parse("# par: 0\n# ink: 1\n#.K.#\n#S.E#\n#####\n", "t").error != "")

head("Lauf T1: Dunkelheit")
dk = lvl("""
##########
#S.....d.#
########E#
##########
""", extra="# dark: 2\n")
s0 = solver.start_state(dk)
check("T1 Dunkelheit: Startzustand", s0[RN] == (-1, -99, frozenset({(7, 1)}), 0))
s = run(dk, [R])
check("T1 Dunkelheit: vor dem k-ten Zug breitet sie sich nicht aus",
      s[RN][2] == frozenset({(7, 1)}) and s[RN][3] == 1)
s = run(dk, [R, L])
check("T1 Dunkelheit: alle k Aktionen nimmt sie jede Nachbarzelle, die keine Wand ist",
      s[RN][2] == frozenset({(6, 1), (7, 1), (8, 1)}) and s[RN][3] == 0)
s = run(dk, [R, R, L, R, R, R])
check("T2 Dunkelheit: wer in eine dunkle Zelle laeuft, stirbt dort (2.4)",
      at(run(dk, [R, R, L, R, R]), (4, 1)) and s is not None and dead(s) and s[PLAYER] == (5, 1))
check("T1 Dunkelheit: wird Inkys Zelle dunkel, zerfliesst er",
      dead(run(dk, [R, R, R, R])))
d1 = lvl("""
##########
#S.....d.#
########E#
##########
""", extra="# dark: 1\n")
s = run(d1, [T(4, 1), R, L])
check("T1 Dunkelheit und Echo: sie frisst das Echo und nimmt die Zelle in diesem Schritt nicht",
      s is not None and not s[STATUES] and (4, 1) not in s[RN][2] and (5, 1) in s[RN][2])
check("T1 Dunkelheit und Echo: die Tinte ist fuer den Raum verloren", s[SPENT] == 1)
check("T1 Dunkelheit und Echo: im naechsten Schritt nimmt sie die Zelle",
      (4, 1) in run(d1, [T(4, 1), R, L, R])[RN][2])
db = lvl("""
##########
#S...B.d.#
########E#
##########
""", extra="# dark: 1\n")
s = run(db, [L])
s = run(db, [T(2, 1), S(2, 1)])
check("T1 Dunkelheit: ein Block in einer geschluckten Zelle ist weg",
      s is not None and not s[BLOCKS] and (5, 1) in s[RN][2])
check("T1 Dunkelheit: ohne `dark` im Raumkopf ist eine dunkle Zelle ungueltig",
      solver.parse("# par: 0\n# ink: 1\n#####\n#SdE#\n#####\n", "t").error != "")
dr = lvl("""
###....#
#d.....#
#S....E#
########
""", extra=RAIN3 + "# dark: 9\n")
s0 = solver.start_state(dr)
check("T1 Dunkelheit: sie ist fest, also auch ein Dach",
      solid(dr, s0, (1, 1)) and s0[RN] == (3, -99, frozenset({(1, 1)}), 0))

# ====================================================================== Lauf T2
head("Lauf T2: Haken")
hk = lvl("""
#......#
#..J...#
#S....E#
########
""", extra=RAIN3)
s0 = solver.start_state(hk)
check("T2 Haken: der leere Haken ist nicht fest und kein Dach",
      not solid(hk, s0, (3, 1)) and rain(hk, s0, (3, 2)))
s = run(hk, [T(3, 1)])
check("T2 Haken: ein Echo, das in die Hakenzelle geworfen wird, bleibt haengen",
      s is not None and wet(s) == {(3, 1): 3} and s[SPENT] == 1)
check("T2 Haken: das haengende Echo ist Dach fuer alles darunter",
      not rain(hk, s, (3, 2)) and rain(hk, s, (4, 2)))
s = run(hk, [T(3, 1), R, R])
check("T2 Haken: unter dem haengenden Echo ist Inky trocken", at(s, (3, 2)) and s[RN][0] == 3)
s = run(hk, [T(3, 1), R, R, R])
check("T2 Haken: verlaeuft das Echo, ist das Dach weg und die Tinte zurueck",
      not wet(s) and s[SPENT] == 0 and rain(hk, s, (3, 2)) and s[RN][0] == 2)
s = run(hk, [T(3, 1), S(3, 1)])
check("T2 Haken: das haengende Echo laesst sich zurueckholen", s is not None and not wet(s) and s[SPENT] == 0)
check("T2 Haken: ein Echo, das von oben in die Hakenzelle faellt, bleibt haengen",
      wet(run(hk, [R, T(3, 0)])) == {(3, 1): 3})
check("T2 Haken: zwei Wuerfe auf denselben Haken: der zweite ist ungueltig (er haelt genau ein Echo)",
      run(hk, [T(3, 1), T(3, 1)]) is None)
hd = lvl("""
###.####
#..J...#
#S....E#
########
""", extra=RAIN3)
check("T2 Haken: im Regen nass", wet(run(hd, [T(3, 1)])) == {(3, 1): 3})
he = lvl("""
########
#..J...#
#S....E#
########
""", extra=RAIN3)
s = run(he, [T(3, 1), R, L, R, L])
check("T2 Haken: unter einem Dach haengt es trocken und bleibt", s[STATUES] == frozenset({(3, 1)}) and not wet(s))
hn = lvl("""
########
#..J...#
#S....E#
########
""")
check("T2 Haken: er haelt auch ohne Regen", run(hn, [T(3, 1)])[STATUES] == frozenset({(3, 1)}))
hp = lvl("""
#......#
#S.J...#
###...E#
########
""", extra=RAIN3)
s = run(hp, [R, R])
check("T2 Haken: Inky laeuft in die Hakenzelle und faellt hindurch", at(s, (3, 2)))
hq = lvl("""
###....#
#S.J...#
###...E#
########
""", extra=RAIN3)
s = run(hq, [T(3, 1), R, R])
check("T2 Haken: ein nasses haengendes Echo ist schiebbar, es verlaesst den Haken und faellt",
      s is not None and wet(s) == {(4, 2): 1} and at(s, (3, 2)))
s = run(hp, [T(2, 1), R])
check("T2 Haken: ein nasses Echo, das in die Hakenzelle geschoben wird, bleibt haengen",
      s is not None and wet(s) == {(3, 1): 2} and at(s, (2, 1)))
hb = lvl("""
#......#
#SBJ...#
###...E#
########
""", extra=RAIN3)
s = run(hb, [R])
check("T2 Haken: ein Block haengt nicht", s is not None and s[BLOCKS] == frozenset({(3, 2)}))
hs = lvl("""
########
#S.....#
##J...E#
##.....#
########
""")
s = run(hs, [T(2, 2), R])
check("T2 Haken: auf dem haengenden trockenen Echo kann Inky stehen", at(s, (2, 1)) and s[STATUES] == frozenset({(2, 2)}))

head("Lauf T2: Zaehler nach dem Wurf")
r1 = lvl("""
###....#
#......#
#S....E#
########
""", extra="# rain: 1\n")
s = run(r1, [T(4, 2)])
check("T2 Zaehler: bei rain 1 hat das Echo nach dem Wurf 1", wet(s) == {(4, 2): 1})
s = run(r1, [T(4, 2), R])
check("T2 Zaehler: bei rain 1 haelt es genau einen Zug", not wet(s) and s[SPENT] == 0)
check("T2 Zaehler: fuer Inky zaehlt der Wurf im Regen weiter als Aktion",
      run(ra, [R, R, T(5, 2)])[RN][0] == 1)

head("Lauf T2: Dunkelheit toetet")
df = lvl("""
##########
#S.......#
##.#####E#
##d#######
##########
""", extra="# dark: 9\n")
s = run(df, [R])
check("T2 Dunkelheit: wer hineinfaellt, stirbt", s is not None and dead(s) and s[PLAYER] == (2, 3))
s = run(df, [T(2, 1)])
check("T2 Dunkelheit: ein fallendes Echo bleibt auf dem Dunkel liegen wie auf einer Wand",
      s is not None and s[STATUES] == frozenset({(2, 2)}))
dl = lvl("""
##########
#S..d...E#
##########
""", extra="# dark: 9\n")
s0 = solver.start_state(dl)
check("T2 Dunkelheit: der Flug eines Echos endet vor dem Dunkel wie vor einer Wand",
      solver.throw_outcome(dl, s0, (5, 1)) is None and solver.throw_outcome(dl, s0, (4, 1)) is None
      and solver.throw_outcome(dl, s0, (3, 1)) is not None)
dp = lvl("""
##########
#S.Bd...E#
##########
""", extra="# dark: 9\n")
s = run(dp, [R, R])
check("T2 Dunkelheit: ein Block, der hineingeschoben wird, ist weg", s is not None and not s[BLOCKS] and at(s, (3, 1)))
do = lvl("""
##########
#SO..d..E#
##########
""", extra="# dark: 9\n")
s = run(do, [R])
check("T2 Dunkelheit: ein Brocken, der hineinrollt, ist weg", s is not None and not s[5] and at(s, (2, 1)))
dq = lvl("""
##########
#S.B....E#
####.#####
####d#####
##########
""", extra="# dark: 9\n")
s = run(dq, [R, R])
check("T2 Dunkelheit: ein Block, der hineinfaellt, ist weg", s is not None and not s[BLOCKS])
dw = lvl("""
###..#####
#S..d...E#
##########
""", extra=RAIN3 + "# dark: 9\n")
s = run(dw, [T(3, 1), R, R])
check("T2 Dunkelheit: ein nasses Echo laesst sich nicht hineinschieben",
      run(dw, [T(3, 1), R, R]) is None and wet(run(dw, [T(3, 1), R])) == {(3, 1): 2})
dh = lvl("""
##########
#..d.....#
#S#.....E#
##########
""", extra="# dark: 9\n")
s = run(dh, [R])
check("T2 Dunkelheit: liegt ueber der Stufe eine dunkle Zelle neben Inkys Kopf nicht im Weg, stirbt er auf der Stufe nicht",
      s is not None and alive(s) and at(s, (2, 1)))
check("T2 Dunkelheit: der naechste Schritt fuehrt hinein", dead(run(dh, [R, R])))

head("Lauf T2: end: dark")
ED = "# dark: 2\n# end: dark\n"
ed = lvl("""
##########
#d..S...d#
##########
""", extra=ED)
check("T2 end: dark: der Raum ist ohne Ausgang gueltig", ed.error == "")
s = run(ed, [R, L, R, L])
check("T2 end: dark: solange das Dunkel Inky nicht hat, geht der Raum weiter",
      s is not None and alive(s) and not won(s) and s[RN][2] == frozenset({(1, 1), (2, 1), (3, 1), (6, 1), (7, 1), (8, 1)}))
s = run(ed, [R, L, R, L, R, L])
check("T2 end: dark: erreicht es Inky, ist der Raum geschafft, nicht verloren",
      s is not None and won(s) and not dead(s) and solver.goal_main(ed, s))
s = run(ed, [L, L])
check("T2 end: dark: geht Inky selbst hinein, ist der Raum geschafft", s is not None and won(s) and not dead(s))
s = run(ed, [T(2, 1), R])
check("T2 end: dark: ein Echo kauft auch hier einen Schritt",
      s is not None and not s[STATUES] and (2, 1) not in s[RN][2] and (7, 1) in s[RN][2])
ed1 = lvl("""
##########
#d..S...d#
##########
""", ink=1, extra=ED)
s = run(ed1, [T(3, 1)])
check("T2 end: dark: das letzte Stueck wirft Inky hier nicht (kein Tod im Abschlussraum)",
      s is not None and solver.apply_throw(ed1, s, (5, 1)) is None
      and not any(n[DEAD] for _a, n in solver.all_actions(ed1, s)))
r = solver.bfs(ed, 3)
check("T2 end: dark: die Suche findet den kuerzesten Weg ins Dunkel", r[0] == 2)
def perr(text):
    return solver.parse("# par: 0\n# ink: 1\n" + text, "t").error
check("T2 end: dark mit Ausgang ist ungueltig", perr(ED + "#####\n#dSE#\n#####\n") != "")
check("T2 end: dark mit Regen ist ungueltig", perr(ED + "# rain: 3\n#####\n#dS.#\n#####\n") != "")
check("T2 end: dark ohne Dunkelheit ist ungueltig", perr("# dark: 2\n# end: dark\n#####\n#.S.#\n#####\n") != "")
check("T2 end: dark ohne dark im Kopf ist ungueltig", perr("# end: dark\n#####\n#dS.#\n#####\n") != "")
check("T2 end: dark mit toedlicher Zelle ist ungueltig", perr(ED + "#####\n#dS~#\n#####\n") != "")

head("Lauf T3, A1.3: rollender Brocken und Weichpapier")
bs = lvl("""
#########
#SO....E#
###u#u###
###.#...#
#########
""")
s = run(bs, [R])
check("T3 Brocken: er reisst das erste Weichpapier, ueber das er rollt, und faellt hinein",
      s is not None and s[BOULDERS] == frozenset({(3, 3)}) and not solid(bs, s, (3, 2))
      and solid(bs, s, (5, 2)))
bs2 = lvl("""
#########
#SO....E#
###u#####
###.....#
#########
""")
s = run(bs2, [R])
check("R1 A9 Brocken: unten bleibt er liegen, er rollt nicht weiter",
      s is not None and s[BOULDERS] == frozenset({(3, 3)}) and not solid(bs2, s, (3, 2)))
bs3 = lvl("""
#########
#SO....E#
###uu####
###..####
#########
""")
s = run(bs3, [R])
check("T3 Brocken: zwei Weichpapiere nebeneinander, nur das erste reisst (er faellt hinein und bleibt liegen)",
      s is not None and s[BOULDERS] == frozenset({(3, 3)}) and solid(bs3, s, (4, 2)))
bs4 = lvl("""
#########
#S.O...E#
####u####
####.####
####u####
####.####
#########
""")
s = run(bs4, [R, R])
check("T3 Brocken: er faellt durch zwei Weichpapiere uebereinander",
      s is not None and s[BOULDERS] == frozenset({(4, 5)}) and not solid(bs4, s, (4, 2))
      and not solid(bs4, s, (4, 4)))
bs5 = lvl("""
#########
#SB....E#
###uu####
###..####
#########
""")
s = run(bs5, [R])
check("T3 Block: fuer den Block bleibt es beim Alten (reisst, wo er liegen bleibt)",
      s is not None and s[BLOCKS] == frozenset({(3, 3)}) and solid(bs5, s, (4, 2)))
bs6 = lvl("""
#########
#S.O...E#
####u####
####~####
#########
""")
s = run(bs6, [R, R])
check("T3 Brocken: unter dem Weichpapier Wasser, er versinkt",
      s is not None and s[BOULDERS] == frozenset() and not solid(bs6, s, (4, 2)))

head("Lauf T3, B1: rissige Wand")
cw = lvl("""
##########
#SO..%.%.#
#########E
""")
s0 = solver.start_state(cw)
check("T3 Riss: die rissige Wand ist fest", solid(cw, s0, (5, 1)) and solid(cw, s0, (7, 1)))
s = run(cw, [R])
check("T4 Riss: der rollende Brocken zerschlaegt sie, sie ist Luft, er rollt in die Luecke und weiter",
      s is not None and s[BOULDERS] == frozenset({(6, 1)}) and not solid(cw, s, (5, 1)))
check("T3 Riss: zwei hintereinander, ein Stoss zerschlaegt nur die erste, vor der zweiten bleibt er liegen",
      solid(cw, s, (7, 1)))
check("T4 Riss: er liegt jetzt direkt vor der zweiten, gegen sie laesst er sich nicht schieben",
      run(cw, [R, R, R, R, R]) is None)
s = run(cw, [R, R, R, R])
check("T3 Riss: die zerschlagene Wand bleibt fuer immer Luft, Inky geht hindurch", at(s, (5, 1)))
cw2 = lvl("""
########
#SO%..E#
########
""")
check("T3 Riss: ein Brocken, der direkt davor liegt, rollt nicht: kein Zug", run(cw2, [R]) is None)
cw3 = lvl("""
########
#S.%..E#
########
""")
check("T3 Riss: Inky zerschlaegt sie nicht", run(cw3, [R, R]) is None)
check("T3 Riss: kein Wurfziel, sie sperrt die Sicht",
      solver.apply_throw(cw3, solver.start_state(cw3), (3, 1)) is None
      and solver.apply_throw(cw3, solver.start_state(cw3), (4, 1)) is None)
cw4 = lvl("""
########
#SB.%.E#
########
""")
s = run(cw4, [R])
check("T3 Riss: ein Block zerschlaegt sie nicht", s is not None and s[BLOCKS] == frozenset({(3, 1)}) and solid(cw4, s, (4, 1)))
check("T3 Riss: der Block steht dann davor fest", run(cw4, [R, R]) is None)
cw5 = lvl("""
########
#SO...E#
###.####
###%####
###.####
###%####
###.####
########
""")
s = run(cw5, [R])
check("T7 Riss: der fallende Brocken zerschlaegt sie und faellt weiter, bis er auf der zweiten liegt",
      s is not None and ((3, 3), "cr") in s[6] and s[BOULDERS] == frozenset({(3, 4)}))
check("T3 Riss: zwei uebereinander, ein Sturz zerschlaegt nur die obere", solid(cw5, s, (3, 5)))
cw6 = lvl("""
########
#S.O..#E
####%###
####.###
########
""")
s = run(cw6, [R, R])
check("T3 Riss: wer ueber sie rollt, zerschlaegt sie nicht",
      s is not None and solid(cw6, s, (4, 2)) and s[BOULDERS] == frozenset({(5, 1)}))
cw7 = lvl("""
########
#S....E#
#.#P####
#.#D####
#O#.####
#%#.####
#.#.####
########
""")
check("T3 Riss: ein ruhender Brocken auf ihr zerschlaegt sie nicht", solid(cw7, solver.start_state(cw7), (1, 5)))
cw8 = lvl("""
########
#S.O..E#
####.###
####%###
####~###
########
""")
s = run(cw8, [R, R])
check("T7 Riss: unter der zerschlagenen Wand Wasser, der Brocken versinkt",
      s is not None and s[BOULDERS] == frozenset() and s[FILLED] == frozenset() and ((4, 3), "cr") in s[6])
cw9 = lvl("""
########
#S.B..E#
####.###
####%###
####.###
########
""")
s = run(cw9, [R, R])
check("T3 Riss: ein fallender Block zerschlaegt sie nicht",
      s is not None and s[BLOCKS] == frozenset({(4, 2)}) and solid(cw9, s, (4, 3)))

head("Lauf T4, A2: Brocken in der rissigen Wand, Ausgang ohne Boden")
s = run(cw5, [R, R])
check("T7 Riss: der Brocken liegt auch in den naechsten Aktionen auf der zweiten, Inky steht auf ihm in der Luecke",
      at(s, (3, 3)) and s[BOULDERS] == frozenset({(3, 4)}) and solid(cw5, s, (3, 5)))
k1 = lvl("""
#########
#.SO..E.#
#.##.####
#...%.###
####..###
#########
""")
s = run(k1, [R])
check("T7 Riss: der Brocken liegt unter der Luecke auf dem Boden", s is not None and s[BOULDERS] == frozenset({(4, 4)}))
s = run(k1, [R, L, L, R, R])
check("T7 Riss: Inky kommt neben die Luecke", at(s, (3, 3)) and s[BOULDERS] == frozenset({(4, 4)}))
s = run(k1, [R, L, L, R, R, R])
check("T7 Riss: in der Luecke ist nichts mehr zu schieben, Inky geht ueber den Brocken",
      at(s, (4, 3)) and s[BOULDERS] == frozenset({(4, 4)}))
s = run(k1, [R, L, L, R, R, R, R])
check("T7 Riss: und faellt dahinter hinunter", at(s, (5, 4)))
k2 = lvl("""
#########
#SO.%..E#
####.####
####.####
#########
""")
s = run(k2, [R])
check("T4 Riss: rollend zerschlagen, in die Luecke und hinab wie ohne Wand",
      s is not None and s[BOULDERS] == frozenset({(4, 3)}) and not solid(k2, s, (4, 1)))
k3 = lvl("""
#########
#SO.%..E#
####.####
####%####
####.####
#########
""")
s = run(k3, [R])
check("T4 Riss: nach dem rollenden Bruch faellt er auf eine zweite, sie haelt (je Stoss eine)",
      s is not None and s[BOULDERS] == frozenset({(4, 2)}) and solid(k3, s, (4, 3)))
k4 = lvl("""
##########
#SO.%%..E#
##########
""")
s = run(k4, [R])
check("T4 Riss: zwei direkt nebeneinander, die erste bricht, er rollt hinein und bleibt vor der zweiten",
      s is not None and s[BOULDERS] == frozenset({(4, 1)}) and ((4, 1), "cr") in s[6] and solid(k4, s, (5, 1)))
k5 = lvl("""
##########
#S.O....E#
####.#####
####%#####
####.#####
####%#####
####.#####
##########
""")
s = run(k5, [R, R])
check("T7 Riss: rollt von der Kante, faellt durch die erste und liegt auf der zweiten",
      s is not None and s[BOULDERS] == frozenset({(4, 4)}) and solid(k5, s, (4, 5)))
ex1 = lvl("""
#######
#S.E..#
###.###
###.###
#######
""")
s = run(ex1, [R, R])
check("T4 Ausgang: Schritt in den Ausgang ohne Boden, gewonnen", won(s) and s[PLAYER] == (3, 1))
ex2 = lvl("""
######
#S...#
##E###
##.###
######
""")
s = run(ex2, [R])
check("T4 Ausgang: wer durch den Ausgang hindurchfaellt, hat nicht gewonnen", at(s, (2, 3)) and not won(s))
ex3 = lvl("""
#######
#..E..#
#S.H..#
#######
""")
s = run(ex3, [R, R])
check("T4 Ausgang: vorher stand Inky in der Leiter unter dem Ausgang", at(s, (3, 2)) and not won(s))
s = run(ex3, [R, R, UP])
check("T4 Ausgang: von der Leiter in den Ausgang darueber, ohne Boden, gewonnen", won(s) and s[PLAYER] == (3, 1))
ex4 = lvl("""
########
#S.X..E#
###.####
###.####
########
""")
s = run(ex4, [R, R])
check("T4 Ausgang: auch der geheime Ausgang zaehlt ohne Boden", won(s) and s[PLAYER] == (3, 1))
ex5 = lvl("""
########
#S.....#
##.#####
##E#####
##.#####
########
""")
s = run(ex5, [R])
check("T4 Ausgang: Sturz durch den Ausgang auf Boden darunter, kein Sieg", at(s, (2, 4)) and not won(s))

head("Lauf T3, B1: Glut")
def burn(d, s):
    return solver.burning_cells(d, solver.W(s))
def used(s, cell, tag):
    return (cell, tag) in s[6]
em = lvl("""
##########
#........#
#S.......E
####g#####
##########
""")
s0 = solver.start_state(em)
check("T3 Glut: die Glutzelle ist fest und brennt", solid(em, s0, (4, 3)) and burn(em, s0) == [(4, 3)])
s = run(em, [R])
check("T3 Glut: nach der ersten Aktion frisst sie noch nicht", burn(em, s) == [(4, 3)])
s = run(em, [R, L])
check("T3 Glut: nach zwei Aktionen brennen die Bodenzellen links und rechts",
      burn(em, s) == [(3, 3), (5, 3)])
check("T3 Glut: die Zelle, die gebrannt hat, ist Luft", not solid(em, s, (4, 3)))
s = run(em, [R, L, R])
check("T3 Glut: zwischen zwei Schritten ruht sie", burn(em, s) == [(3, 3), (5, 3)])
s = run(em, [R, L, R, L])
check("T3 Glut: nach vier Aktionen ist sie zwei Zellen weit", burn(em, s) == [(2, 3), (6, 3)]
      and not solid(em, s, (3, 3)) and not solid(em, s, (5, 3)))
em0 = lvl("""
######
#S..E#
##g###
######
""")
s = run(em0, [R])
check("T3 Glut: wer auf ihr steht, stirbt", s is not None and s[DEAD] and s[PLAYER] == (2, 1))
s = run(em, [R, R])
check("T3 Glut: neben ihr steht Inky sicher, wenn sie nicht frisst", not run(em, [R])[DEAD])
check("T3 Glut: frisst sie sich unter Inky, stirbt er", s is not None and s[DEAD] and s[PLAYER] == (3, 2))
s = run(em, [T(4, 2)])
check("T3 Glut: ein Echo, das auf ihr landet, loescht sie und ist verloren",
      s is not None and s[STATUES] == frozenset() and s[SPENT] == 1 and burn(em, s) == [])
check("T3 Glut: die geloeschte Zelle bleibt fest und verkohlt", solid(em, s, (4, 3)) and used(s, (4, 3), "gc"))
s = run(em, [T(4, 2), R, R, R, R])
check("T3 Glut: ueber Verkohltes geht Inky gefahrlos", at(s, (5, 2)) and not s[DEAD])
s = run(em, [R, T(4, 1)])
check("T3 Glut: auch ein Echo, das von oben auf sie faellt, loescht sie", s[STATUES] == frozenset() and burn(em, s) == [])
s = run(em, [R, L, T(3, 2)])
check("T3 Glut: zwei Fronten, ein Echo loescht nur eine", burn(em, s) == [(5, 3)] and solid(em, s, (3, 3)))
s = run(em, [R, L, T(3, 2), R])
check("T3 Glut: Verkohltes haelt sie auf, die andere Front frisst weiter",
      burn(em, s) == [(6, 3)] and solid(em, s, (3, 3)) and solid(em, s, (2, 3)))
em1 = lvl("""
##########
#........#
#S.......E
######g###
##########
""")
s = run(em1, [R, T(5, 2)])
check("T3 Glut: ein Echo auf der Nachbarzelle wird verzehrt, wenn das Feuer kommt, die Zelle verkohlt",
      s is not None and s[STATUES] == frozenset() and used(s, (5, 3), "gc") and burn(em1, s) == [(7, 3)])
em2 = lvl("""
##########
#........#
#S.B.O...E
###g#g####
###.#.####
##########
""")
s0 = solver.start_state(em2)
check("T3 Glut unter Block und Brocken: sie verbrennen nicht", s0[BLOCKS] == frozenset({(3, 2)}) and s0[BOULDERS] == frozenset({(5, 2)}))
s = run(em2, [T(2, 2), S(2, 2)])
check("T3 Glut unter Block: ist der Boden weg, faellt der Block",
      s is not None and s[BLOCKS] == frozenset({(3, 4)}))
check("T3 Glut unter Brocken: ist der Boden weg, faellt der Brocken", s[BOULDERS] == frozenset({(5, 4)}))
check("T3 Glut unter Block: das Feuer frisst unter dem Block weiter in die Nachbarzellen",
      burn(em2, s) == [(2, 3), (4, 3), (6, 3)])
em3 = lvl("""
##########
#........#
#.SB.....E
####g#####
##########
""")
s = run(em3, [R])
check("T3 Glut: Inky schiebt den Block auf die Glut, er verbrennt nicht",
      s is not None and s[BLOCKS] == frozenset({(4, 2)}) and not s[DEAD] and burn(em3, s) == [(4, 3)])
s = run(em3, [R, L])
check("T3 Glut: brennt der Boden unter dem Block weg, faellt er in die Luecke und ist dort Boden",
      s is not None and s[BLOCKS] == frozenset({(4, 3)}) and burn(em3, s) == [(3, 3), (5, 3)] and not s[DEAD])
em4 = lvl("""
##########
#........#
#S.......E
###a#g#a##
##########
""", extra="# radius: 6\n")
s = run(em4, [T(7, 2), R])
check("T3 Glut neben Sand: sie frisst sich in den Boden bis an den Sand", burn(em4, s) == [(4, 3), (6, 3)])
s = run(em4, [T(7, 2), R, L, R])
check("T3 Glut neben Sand: offener Sand ist kein Boden, sie frisst sich nicht hinein",
      s is not None and burn(em4, s) == [] and not used(s, (3, 3), "gi"))
check("T3 Glut neben Sand: gefuellter Sand brennt nicht",
      solid(em4, s, (7, 3)) and (7, 3) in s[FILLED] and not used(s, (7, 3), "gi"))
em5 = lvl("""
##########
#........#
#S...#...E
####g##~##
##########
""")
s = run(em5, [R, L])
check("T3 Glut: Wand ohne freie Zelle darueber haelt sie auf", burn(em5, s) == [(3, 3)])
em6 = lvl("""
##########
#........#
#S.......E
###g~#####
##########
""")
s = run(em6, [R, L])
check("T3 Glut: Wasser haelt sie auf", burn(em6, s) == [(2, 3)])
em7 = lvl("""
##########
#........#
#S.......E
###g%#####
##########
""")
s = run(em7, [R, L])
check("T3 Glut: rissige Wand brennt nicht", burn(em7, s) == [(2, 3)] and solid(em7, s, (4, 3)))
emw = lvl("""
##########
#........#
#S.......E
####g#####
##########
""", extra="# wind: 1\n")
s = run(emw, [T(3, 2)])
check("T3 Glut und Wind: der Wind traegt das Echo eine Zelle weiter auf die Glut, es loescht",
      s is not None and s[STATUES] == frozenset() and burn(emw, s) == [])
s = run(emw, [T(4, 2)])
check("T3 Glut und Wind: wer auf die Glut zielt, trifft daneben, sie brennt weiter",
      s is not None and s[STATUES] == frozenset({(5, 2)}) and burn(emw, s) == [(4, 3)])
s = run(emw, [T(4, 2), R])
check("T3 Glut und Wind: das Echo daneben wird verzehrt, wenn das Feuer kommt",
      s[STATUES] == frozenset() and used(s, (5, 3), "gc") and burn(emw, s) == [(3, 3)])
em8 = lvl("""
##########
#S.......#
###%g%####
####E#####
##########
""")
s = run(em8, [R, R, R])
check("T3 Glut als Werkzeug: sie frisst den Boden ueber dem Ausgang weg, Inky faellt hinein",
      s is not None and s[WON])
em9 = lvl("""
##########
#........#
#.S.E....#
####g#####
##########
""")
s = run(em9, [R, R])
check("T3 Glut: wer die Aktion im Ausgang beendet, hat gewonnen, auch ueber der Glut", s is not None and s[WON] and not s[DEAD])
em10 = lvl("""
########
#S....E#
#g######
#.######
########
""")
s0 = solver.start_state(em10)
s = run(em10, [R])
check("T3 Glut: Inky startet auf der Glut und geht weg, er lebt", s is not None and not s[DEAD])
em11 = lvl("""
##########
#........#
#S.O.....E
#####g####
#####.####
##########
""")
s = run(em11, [R, R])
check("T3 Glut: ein Brocken rollt ueber die Glut hinweg", s is not None and (5, 2) not in s[BOULDERS] and burn(em11, s) == [(4, 3), (6, 3)])

# ====================================================================== T4 B
head("Lauf T4, B: frog_uses (der Frosch taucht ab), frog_mood, leere Stelle")


def fl(d, s, cell):
    return solver.frog_left(d, solver.W(s), cell)


def sol(d):
    best, dist, n = solver.bfs(d, 3)
    return best, sorted(dist.values()), n


def ftags(s):
    return sorted(tag for (_c, tag) in s[6] if tag[0] == "f")


U3 = "# frog_uses: 3\n"
fu = lvl("""
##########
#........#
#S.......#
##)~~~~#E#
##########
""", ink=4, extra=U3)
s0 = solver.start_state(fu)
check("frog_uses: beim Start hat der Frosch 3 Wuerfe", fl(fu, s0, (2, 3)) == 3 and ftags(s0) == [])
s1 = run(fu, [T(2, 2)])
check("frog_uses: ein Echo auf dem Frosch ist ein Wurf (2 bleiben), das Echo fuellt das Wasser drueben",
      fl(fu, s1, (2, 3)) == 2 and (5, 3) in s1[FILLED] and solid(fu, s1, (2, 3)))
s2 = run(fu, [T(2, 2), T(2, 2)])
check("frog_uses: zweiter Wurf, 1 bleibt", fl(fu, s2, (2, 3)) == 1 and ftags(s2) == ["f2"])
s3 = run(fu, [T(2, 2), T(2, 2), T(2, 2)])
check("frog_uses: nach dem dritten Wurf taucht er ab, seine Zelle ist Wasser",
      fl(fu, s3, (2, 3)) == 0 and ftags(s3) == ["fg"] and not solid(fu, s3, (2, 3))
      and solver.cell_at(fu, solver.W(s3), (2, 3)) == "~")
check("frog_uses: der dritte Wurf fliegt noch (kurzer Flug ueber die Statue, fuellt (4,3))",
      (4, 3) in s3[FILLED])
check("frog_uses: wer nach dem Abtauchen auf die Stelle tritt, faellt ins Wasser und stirbt",
      dead(run(fu, [T(2, 2), T(2, 2), T(2, 2), R])))
s4 = run(fu, [T(2, 2), T(2, 2), T(2, 2), T(2, 2)])
check("frog_uses: ein Echo in die Froschzelle fuellt das Wasser zu festem Boden",
      s4 is not None and (2, 3) in s4[FILLED] and solid(fu, s4, (2, 3)))
check("frog_uses: danach geht Inky darueber", alive(run(fu, [T(2, 2), T(2, 2), T(2, 2), T(2, 2), R]))
      and at(run(fu, [T(2, 2), T(2, 2), T(2, 2), T(2, 2), R]), (2, 2)))
check("frog_uses: die Froschzelle selbst ist nach dem Abtauchen ein Wurfziel (Wasser)",
      solver.throw_outcome(fu, s3, (2, 3)) == ("fill", (2, 3), (2, 3))
      and solver.throw_outcome(fu, s2, (2, 3)) is None)
fnone = lvl("""
##########
#........#
#S.......#
##)~~~~#E#
##########
""")
s = run(fnone, [T(2, 2), T(2, 2), T(2, 2)])
check("ohne frog_uses: unbegrenzt, keine Zahl (-1), keine Marke im Zustand, der Frosch bleibt",
      fl(fnone, s, (2, 3)) == -1 and ftags(s) == [] and solid(fnone, s, (2, 3)))

walk = lvl("""
##########
#........#
#S.......E
##)#######
""", extra=U3)
s = run(walk, [R])
check("Inkys Flug ist ein Wurf", at(s, (5, 2)) and fl(walk, s, (2, 3)) == 2)
s = run(walk, [R, L, L, L])
check("zweiter Flug: 1 bleibt", at(s, (5, 2)) and fl(walk, s, (2, 3)) == 1)
s = run(walk, [R, L, L, L, L, L, L])
check("dritter Flug: Inky kommt an, der Frosch taucht hinter ihm ab", at(s, (5, 2)) and fl(walk, s, (2, 3)) == 0)
check("zurueck an die Stelle: Inky faellt ins Wasser und stirbt", dead(run(walk, [R, L, L, L, L, L, L, L, L, L])))
check("bis vor die Stelle ist der Boden heil", alive(run(walk, [R, L, L, L, L, L, L, L, L])))
mixw = lvl("""
##########
#........#
#S.......E
##)#######
""", extra=U3 + "# radius: 4\n")
s = run(mixw, [T(2, 2), R])
check("Echo und Inky zaehlen beim selben Frosch zusammen", fl(mixw, s, (2, 3)) == 1 and alive(s))

hop = lvl("""
##########
#..#.....#
#S.......E
##)#######
""", extra=U3)
s = run(hop, [R])
check("ein Huepfer (erste Bahnzelle fest) ist kein Wurf", at(s, (2, 2)) and fl(hop, s, (2, 3)) == 3 and ftags(s) == [])
short = lvl("""
##########
#........#
#S...#...E
##)#######
""", extra=U3)
s = run(short, [R])
check("ein kurzer Flug (endet am Hindernis) ist ein Wurf", at(s, (4, 2)) and fl(short, s, (2, 3)) == 2)
lost = lvl("""
##########
#........#
#S.......E
##)##x####
""", extra=U3)
s = run(lost, [T(2, 2)])
check("ein Wurf, dessen Echo danach verloren geht, zaehlt", s is not None and s[STATUES] == frozenset()
      and fl(lost, s, (2, 3)) == 2)
chain = lvl("""
##########
#........#
#S.......E
##)##)####
""", extra=U3)
s = run(chain, [R])
check("Kette: jeder Frosch zaehlt seine eigenen Wuerfe", at(s, (8, 2))
      and fl(chain, s, (2, 3)) == 2 and fl(chain, s, (5, 3)) == 2)
s = run(chain, [T(2, 2)])
check("Kette mit Echo: beide Froesche zaehlen", s is not None and (8, 2) in s[STATUES]
      and fl(chain, s, (2, 3)) == 2 and fl(chain, s, (5, 3)) == 2)
PING = """
##########
#........#
#S......E#
##)##(####
##########
"""
for n, ok_tags in ((1, ["fg", "fg"]), (2, ["fg", "fg"]), (3, ["fg", "fg"])):
    pd = lvl(PING, extra=f"# frog_uses: {n}\n")
    s = run(pd, [R])
    check(f"Rueckflug in derselben Aktion (frog_uses {n}): der Frosch ist schon Wasser, Inky faellt hinein und stirbt",
          dead(s) and ftags(s) == ok_tags)
pd = lvl(PING)
s = run(pd, [R])
check("Rueckflug ohne frog_uses: nach acht Spruengen bleibt Inky auf dem Frosch stehen",
      alive(s) and s[PLAYER] in ((2, 2), (5, 2)))
blk = lvl("""
##########
#........#
#SB......E
###)######
""", extra="# frog_uses: 1\n")
s = run(blk, [R])
check("ein geschobener Block ist ein Wurf; mit frog_uses 1 taucht der Frosch sofort ab",
      s is not None and (6, 2) in s[BLOCKS] and fl(blk, s, (3, 3)) == 0)
check("der Block-Wurf: wer danach auf die Stelle tritt, stirbt", dead(run(blk, [R, R])))
wetf = lvl("""
##########
#........#
#S.......#
##)~~~~#E#
##########
""", extra=U3 + "# wet: on\n")
s = run(wetf, [T(2, 2)])
check("ein nasses Echo auf dem Frosch ist ein Wurf", fl(wetf, s, (2, 3)) == 2)
shipf = lvl("""
##########
#...E....#
#.......S#
##(~~~b###
##########
""", extra="# frog_uses: 1\n# radius: 8\n")
s = run(shipf, [L, L])
check("Schiff: vor dem Abtauchen faehrt es bis an den Frosch", s is not None and s[SHIPS] == frozenset({(3, 3)}))
s = run(shipf, [T(2, 2), L, L])
check("Schiff: das Froschwasser ist offenes Wasser, das Schiff faehrt hinein",
      s is not None and s[SHIPS] == frozenset({(2, 3)}) and at(s, (2, 2)))
check("Schiff: open_water nach dem Abtauchen", solver.open_water(shipf, solver.W(run(shipf, [T(2, 2)])), (2, 3)))
mood = lvl("""
##########
#........#
#S.......E
##)#######
""", extra="# frog_mood: 2\n")
check("frog_mood ist reine Darstellung: gleicher Zustandsraum wie ohne",
      mood.frog_mood == 2 and sol(mood) == sol(lvl("""
##########
#........#
#S.......E
##)#######
""")))
bad = solver.parse("# par: 0\n# ink: 1\n# frog_mood: 3\n######\n#S..E#\n#(####\n", "t")
check("frog_mood gilt nur 0 bis 2", bool(bad.error))
bad = solver.parse("# par: 0\n# ink: 1\n# frog_uses: 3\n######\n#S..E#\n######\n", "t")
check("frog_uses ohne Frosch ist ein Fehler", bool(bad.error))
spot = lvl("""
##########
#........#
#S.._...E#
##########
""")
plain = lvl("""
##########
#........#
#S......E#
##########
""")
check("leere Stelle '_': Luft wie '.', liegt in empty_spots",
      spot.empty_spots == ((4, 2),) and spot.at((4, 2)) == "."
      and sol(spot) == sol(plain))
spot2 = lvl("""
##########
#........#
#S..._..E#
#####.####
#####.####
##########
""", extra="# radius: 4\n")
check("leere Stelle: Inky faellt durch sie hindurch wie durch Luft", at(run(spot2, [R, R, R, R]), (5, 4)))
s = run(spot2, [T(5, 2)])
check("leere Stelle: ein Echo faellt durch sie wie durch Luft", s is not None and (5, 4) in s[STATUES])

# ====================================================================== Lauf T5
head("Lauf T5, 1.1: altes Echo A")
OLDS = 6   # Index von `used` im Zustand


def old(s, cell):
    return s is not None and cell in s[STATUES] and (cell, "A") in s[OLDS]


def marks(s):
    return sorted(c for (c, tag) in s[OLDS] if tag == "A")


step = lvl("""
#########
#.......#
#S..A..E#
#########
""")
s = solver.start_state(step)
check("parst: 'A' ist ein altes Echo, die Zelle ist Luft", step.start_old == frozenset({(4, 2)})
      and step.at((4, 2)) == "." and old(s, (4, 2)) and s[SPENT] == 0)
check("Stufe: Inky steigt auf das alte Echo", at(run(step, [R, R, R]), (4, 1)))
s = run(step, [R, R, R, R, R, R])
check("traegt und laesst gehen: Sieg ohne Tinte, spent bleibt 0", won(s) and s[SPENT] == 0)
s = run(step, [R, R])
check("nicht zurueckholbar: can_suck nein, apply_suck ungueltig, kein Saug-Zug",
      not solver.can_suck(step, s, (4, 2)) and solver.apply_suck(step, s, (4, 2)) is None
      and all(a[0] != "s" for a, _n in solver.all_actions(step, s)))
check("is_old_echo", solver.is_old_echo(solver.W(s), (4, 2))
      and not solver.is_old_echo(solver.W(s), (3, 2)))
check("fest (is_solid) wie ein trockenes Echo", solid(step, s, (4, 2)))
check("Wurf auf das alte Echo ist ungueltig (besetzt)", solver.apply_throw(step, s, (4, 2)) is None)
budget = lvl("""
#########
#.......#
#S..A..E#
#########
""", ink=1)
s = run(budget, [T(2, 2)])
check("zaehlt nicht zur Tinte: mit ink 1 geht ein Wurf, spent 1", alive(s) and s[SPENT] == 1)
check("... der zweite Wurf ist das letzte Stueck (Inky loest sich auf)", dead(run(budget, [T(2, 2), T(3, 1)])))
sight = lvl("""
#########
#.......#
#S.A...E#
#########
""", extra="# radius: 5\n")
sight_free = lvl("""
#########
#.......#
#S.....E#
#########
""", extra="# radius: 5\n")
check("Hindernis fuer die Sichtlinie: hinter dem alten Echo kein Wurf",
      solver.apply_throw(sight, solver.start_state(sight), (5, 2)) is None
      and solver.apply_throw(sight_free, solver.start_state(sight_free), (5, 2)) is not None)
ow = lvl("""
#########
#.......#
#S..A..E#
#########
""", extra="# wet: on\n")
s = run(ow, [R, R, R])
check("frische Tusche (wet on): das alte Echo ist trocken, Inky steigt hinauf statt zu schieben",
      at(s, (4, 1)) and old(s, (4, 2)) and not s[WET])
s = run(ow, [T(2, 1)])
check("frische Tusche: ein geworfenes Echo ist nass, das alte bleibt trocken",
      s is not None and (2, 2) in dict(s[WET]) and old(s, (4, 2)))
# Strich
brush = lvl("""
#########
#.......#
#S.....E#
##e..A..#
#########
""")
s = run(brush, [T(2, 3)])
check("Hindernis fuer den Strich: der Strich endet vor dem alten Echo",
      s is not None and strokes(s).get((2, 3)) == ((3, 3), (4, 3)))
onb = lvl("""
#########
#.A.....#
#S.....E#
##e~~~###
#########
""")
s = solver.start_state(onb)
check("altes Echo faellt auf den Pinselpunkt und klebt dort", old(s, (2, 3)))
check("ein altes Echo auf einem Pinselpunkt zieht keinen Strich", s[STROKES] == frozenset())
s2 = run(onb, [T(3, 1)])
check("... auch nicht, wenn danach Striche nachgezogen werden (Wurf ins Wasser)",
      s2 is not None and s2[STROKES] == frozenset() and (3, 3) in s2[FILLED])
check("... und der Weg ueber das Wasser bleibt zu: Inky faellt hinein", dead(run(onb, [R, R])))
check("Pinselpunkt mit altem Echo ist besetzt: kein Wurf darauf", solver.apply_throw(onb, s, (2, 3)) is None)
check("strokes_of: kein Strich", solver.strokes_of(onb, solver.W(s)) == [])
# Bewegung: das alte Echo bleibt alt
fold_old = lvl("""
#########
#.......#
#S.P.A.E#
#####U###
#####.###
#########
""", extra="# fold: inverse\n")
s = solver.start_state(fold_old)
check("faellt (Faltboden klappt weg): vorher auf dem Boden", old(s, (5, 2)))
s = run(fold_old, [R, R])
check("... danach unten, und immer noch alt (Marke wandert mit)", old(s, (5, 4)) and marks(s) == [(5, 4)])
koi = lvl("""
##########
#.......E#
#S.A.....#
###C~~~###
##########
""")
s = run(koi, [R])
check("vom Koi mitgenommen bleibt es alt", old(s, (4, 2)) and marks(s) == [(4, 2)]
      and not solver.can_suck(koi, s, (4, 2)))
belt = lvl("""
#########
#..A....#
#S.A...E#
###]#####
#########
""")
s = run(belt, [R])
check("vom Foerderband geschoben bleibt es alt (das obere zweier alter Echos)",
      old(s, (4, 2)) and old(s, (3, 3)) and marks(s) == [(3, 3), (4, 2)])
frog = lvl("""
##########
#.A.....E#
#.......S#
##)#######
##########
""")
s = solver.start_state(frog)
check("vom Frosch geworfen bleibt es alt", old(s, (5, 2)) and marks(s) == [(5, 2)])
mag = lvl("""
#########
#.......#
#S.A..mE#
#########
""")
s = run(mag, [R])
check("vom Magnet gezogen bleibt es alt", s is not None and old(s, (4, 2)) and marks(s) == [(4, 2)])
# Faellen, Wasser, Sand
pud = lvl("""
#########
#...A...#
#S.....E#
####~####
#########
""")
s = solver.start_state(pud)
check("Pfuetze: ein hineinfallendes altes Echo fuellt sie (fester Boden)",
      (4, 3) in s[FILLED] and not s[STATUES] and marks(s) == [])
check("... Inky geht darueber und gewinnt ohne Tinte", won(run(pud, [R, R, R, R, R, R])))
sand = lvl("""
#########
#...A...#
#S.....E#
####a####
#########
""")
s = solver.start_state(sand)
check("Sand: ein altes Echo versinkt und macht die Zelle fest", (4, 3) in s[FILLED] and not s[STATUES])
ers = lvl("""
#########
#...A...#
#S.....E#
####x####
#########
""")
s = solver.start_state(ers)
check("Radierer x: das alte Echo ist verloren, keine Marke bleibt", not s[STATUES] and marks(s) == [] and s[SPENT] == 0)
spk = lvl("""
#########
#...A...#
#S.....E#
####^####
#########
""")
check("Dornen ^: das alte Echo ist verloren", not solver.start_state(spk)[STATUES])
seal = lvl("""
#########
#...A...#
#S..z..E#
#########
""")
s = solver.start_state(seal)
check("Siegel z: bei geradem Takt liegt das alte Echo in der offenen Presse", old(s, (4, 2)))
s = run(seal, [R])
check("... bei ungeradem Takt zerstoert die Presse es (spent bleibt 0)", s is not None and not s[STATUES]
      and marks(s) == [] and s[SPENT] == 0)
sci = lvl("""
#########
#...A...#
#S..L..E#
#########
""")
s = run(sci, [R])
check("Schere L: schnappt bei ungeradem Takt und zerstoert das alte Echo", s is not None and not s[STATUES])
emb = lvl("""
#########
#.......#
#S..A..E#
####g####
#########
""")
s = run(emb, [R])
check("Glut: ein altes Echo loescht sie und ist verloren (spent bleibt 0)",
      s is not None and not s[STATUES] and ((4, 3), "gc") in s[OLDS] and s[SPENT] == 0)
plate = lvl("""
##########
#...A....#
#S..P.D.E#
##########
""")
s = solver.start_state(plate)
check("Platte: ein altes Echo darauf drueckt sie, die Tuer ist offen",
      old(s, (4, 2)) and solver.door_open(plate, solver.W(s), (6, 2)))
check("... Inky steigt darueber und geht durch die Tuer", won(run(plate, [R, R, R, R, R, R, R])))
hook = lvl("""
#...A...#
#...J...#
#.......#
#S.....E#
#########
""", extra="# rain: 3\n")
s = solver.start_state(hook)
check("Haken J: das alte Echo bleibt haengen", old(s, (4, 1)))
w0 = solver.W(s)
check("Dach im Regen: unter dem alten Echo regnet es nicht",
      not solver.in_rain(hook, w0, (4, 3)) and solver.in_rain(hook, w0, (3, 3)))
s = run(hook, [R, R, R])
check("Inky unter dem alten Echo: sein Regenzaehler steht wieder voll", at(s, (4, 3)) and s[18][0] == 3)
s = run(hook, [R, R])
check("... ohne Dach zaehlt er herunter", at(s, (3, 3)) and s[18][0] == 1)
rain = lvl("""
###.....#
#.......#
#S...A.E#
#########
""", extra="# rain: 3\n")
s = run(rain, [R, L, R, L, R, L, R])
check("Regen: das alte Echo wird nicht nass und verlaeuft nie (Inky unter dem Dach)",
      alive(s) and old(s, (5, 2)) and not s[WET] and s[SPENT] == 0
      and solver.in_rain(rain, solver.W(s), (5, 2)))
s = run(rain, [T(4, 2), R, L, R])
check("... ein geworfenes Echo daneben verlaeuft nach drei Zuegen", alive(s) and old(s, (5, 2))
      and not s[WET] and (4, 2) not in s[STATUES] and s[SPENT] == 0)
dark = lvl("""
#########
#.......#
#S..Ad.E#
#########
""", extra="# dark: 1\n")
s = run(dark, [R])
check("Dunkel: frisst das alte Echo und nimmt die Zelle in diesem Schritt nicht",
      s is not None and not s[STATUES] and (4, 2) not in s[18][2] and s[SPENT] == 0)
ring = lvl("""
#########
#....A..#
#S.o.o.E#
#########
""")
s = solver.start_state(ring)
check("Ring o: ein altes Echo im Ring belegt ihn, Wurf nur noch auf den freien Ring",
      old(s, (5, 2)) and solver.apply_throw(ring, s, (5, 2)) is None
      and solver.apply_throw(ring, s, (3, 2)) is not None
      and solver.apply_throw(ring, s, (2, 2)) is None)
lamp = lvl("""
#########
#...l...#
#.......#
#S..A..E#
#########
""", extra="# wet: on\n")
s = run(lamp, [R])
check("Laterne: aendert am alten Echo nichts", old(s, (4, 3)) and not s[WET])
blot = lvl("""
#########
#.......#
#S..A..E#
#########
""")
check("Zustand: alte Echos stehen in statues und als Marke (Zelle, 'A') in used",
      solver.start_state(blot)[STATUES] == frozenset({(4, 2)})
      and solver.start_state(blot)[OLDS] == frozenset({((4, 2), "A")}))
nob = lvl("""
#########
#.......#
#S.....E#
#########
""")
check("ohne altes Echo: Zustand wie vorher (keine Marke)", solver.start_state(nob)[OLDS] == frozenset())

head("Lauf T5, 1.2: free und Strichbilder")
fr = solver.parse("# par: 1\n# ink: 2\n# free: true\n######\n#S..E#\n######\n", "t")
check("free: true wird gelesen", fr.free and not fr.error)
check("free fehlt: False", not solver.parse("# par: 1\n# ink: 2\n######\n#S..E#\n######\n", "t").free)
check("free: false: False", not solver.parse("# par: 1\n# ink: 2\n# free: false\n######\n#S..E#\n######\n", "t").free)
last = lvl("""
#########
#.......#
#S.....E#
#########
""", ink=1, extra="# free: true\n")
plain = lvl("""
#########
#.......#
#S.....E#
#########
""", ink=1)
check("free: das letzte Stueck wirft Inky nicht (nichts kann toeten)",
      run(last, [T(2, 2), T(2, 1)]) is None and dead(run(plain, [T(2, 2), T(2, 1)])))
sb = lvl("""
##########
#.......E#
#S.......#
##e~~~~~##
##.......#
###n#....#
#........#
##########
""")
s = run(sb, [T(2, 3)])
imgs = solver.strokes_of(sb, solver.W(s))
check("strokes_of: waagerechter Strich als (Startzelle, Richtung, Laenge, Art)",
      imgs == [((3, 3), (1, 0), 5, "waagerecht")])
check("stroke_image ist die Menge davon", solver.stroke_image(sb, s) == frozenset(imgs))
lad = lvl("""
#######
#....E#
#.....#
#.....#
#S.n..#
#######
""")
s = run(lad, [T(3, 4)])
check("strokes_of: Leiter nach oben, Art 'leiter', Richtung (0, -1)",
      solver.strokes_of(lad, solver.W(s)) == [((3, 3), (0, -1), 3, "leiter")])
zero = lvl("""
#########
#.......#
#S.....E#
##e#....#
#########
""")
s = run(zero, [T(2, 3)])
check("ein Strich der Laenge 0 ist kein Strich", s is not None and strokes(s).get((2, 3)) == ()
      and solver.strokes_of(zero, solver.W(s)) == [])
OPEN = """
##########
#........#
#S.......#
##e......#
####.....#
#e.......#
##.......#
#e......E#
##########
"""
op = lvl(OPEN, ink=3, extra="# free: true\n")
res = solver.stroke_images(op, deadly=True)
check("stroke_images: vollstaendig, mehrere Bilder, Meldung", res["complete"] and len(res["images"]) >= 2
      and "Strichbilder" in res["message"])
ok_paths = all(won(run(op, p)) and solver.stroke_image(op, run(op, p)) == img
               for img, p in res["images"].items())
check("stroke_images: jede Zugfolge fuehrt zu ihrem Bild", ok_paths)
small = solver.stroke_images(op, max_states=50)
check("stroke_images: Abbruch mit klarer Meldung", not small["complete"] and "ABBRUCH" in small["message"])

import check_rooms  # noqa: E402  (Lauf T5: F1 bis F4)
LADDERS = """# par: 1
# ink: INK
# free: true
##########
#...E....#
#........#
#........#
#........#
#S.n.n.n.#
##########
"""
good = LADDERS.replace("INK", "2")
check("check_rooms F: das offene Blatt mit drei Leitern (ink 2) hat 5 Strichbilder und keinen Befund",
      check_rooms.free_room_problems(good, "t") == [])
few = LADDERS.replace("INK", "1")
check("F1: mit ink 1 nur 2 Strichbilder",
      any(m.startswith("F1 nur 2") for m in check_rooms.free_room_problems(few, "t")))
nostroke = "# par: 0\n# ink: 3\n# free: true\n" + OPEN.strip() + "\n"
check("F2: eine Loesung ohne Strich (Echo-Stufen) wird gefunden",
      any(m.startswith("F2 Loesung ohne Strich") for m in check_rooms.free_room_problems(nostroke, "t")))
deadly = good.replace("#........#\n#S.n", "#........#\n#Sxn", 1)
check("F3: eine toedliche Zelle im Raum",
      any(m.startswith("F3 toedliche Zellen") for m in check_rooms.free_room_problems(deadly, "t")))
drop = good.replace("#...E....#", "#...E...*#")
check("F4: ein Tropfen im letzten Raum", any(m.startswith("F4") for m in check_rooms.free_room_problems(drop, "t")))
check("F2: Abbruch der Suche ist ein Befund mit Meldung",
      any("ABBRUCH" in m for m in check_rooms.free_room_problems(good, "t", max_states=100)))
fall = good.replace("##########\n#...E", "##########\n#...E", 1).replace("#S.n.n.n.#\n##########",
                                                                          "#S.n.n.n.#\n####.#####")
check("F3: ein Sturz aus dem Raum ist ein toedlicher Zug",
      any(m.startswith("F3") and "toedliche Zuege" in m for m in check_rooms.free_room_problems(fall, "t")))

head("Lauf T5, 2.3: Regen im Bonus von Welt 5")
BONUS = """
#.........
#.........
#S.P......
###U~~~~E#
###x#e####
##########
"""
rb = lvl(BONUS, ink=2, extra="# rain: 3\n# skin: 4\n# fold: inverse\n")
rb0 = lvl(BONUS, ink=2, extra="# rain: 3\n# fold: inverse\n")
check("rain 3 + skin 4 + fold inverse + Pinselpunkt parst", rb.rain == 3 and rb.skin == 4
      and rb.fold_inverse and rb.has_brush)
check("skin ist reine Darstellung: gleicher Zustandsraum wie ohne", sol(rb) == sol(rb0))
check("Regen wie in Welt 4: Inky zerfliesst nach drei Zuegen im Regen",
      alive(run(rb, [R, L])) and dead(run(rb, [R, L, R])))
s = run(rb, [T(2, 1)])
check("ein Echo im Regen ist nass mit Zaehler 3 (der Wurf zaehlt nicht)",
      s is not None and dict(s[WET]).get((2, 2)) == 3)
check("fold inverse wie in Welt 3: Inky auf der Platte oeffnet den Boden darunter und faellt",
      fold(rb, solver.start_state(rb), (3, 3)) and dead(run(rb, [R, R])))
rbr = lvl("""
#.........
#.........
#S.......E
##e~~~~~##
##########
""", ink=1, extra="# rain: 3\n# skin: 4\n")
s = run(rbr, [T(2, 3)])
check("Pinsel-Echo im Regen: nass, kein Strich", s is not None and (2, 3) in dict(s[WET])
      and s[STROKES] == frozenset())
roof = lvl("""
#.##......
#.........
#S.......E
##e~~~~~##
##########
""", ink=1, extra="# rain: 3\n# skin: 4\n")
s = run(roof, [T(2, 3)])
check("Pinsel-Echo unter einem Dach: trocken, der Strich liegt", s is not None
      and strokes(s).get((2, 3)) == ((3, 3), (4, 3), (5, 3), (6, 3), (7, 3)))
ok_mech = set(check_rooms.rooms_lib.mechanics_of("# rain: 3\n# skin: 4\n# fold: inverse\n" + BONUS.strip()))
check("Mechaniken des Bonusraums: regen und falt_verkehrt aus den Kopfzeilen",
      {"regen", "falt_verkehrt", "pinsel", "faltboden", "platte"} <= ok_mech)
found = []


class _M:
    world, type, number, id = 5, "bonus", 13, "w05_13"


check_rooms.frog_head_checks([(_M(), 0, "w05_13_01", "# skin: 4\n" + BONUS.strip(), {})],
                             found.append, found.append)
check("L6: skin 4 in Welt 5 ist erlaubt", found == [])
found = []
check_rooms.frog_head_checks([(_M(), 0, "w05_13_01", "# skin: 5\n" + BONUS.strip(), {})],
                             found.append, found.append)
check("L6: skin 5 in Welt 5 (die eigene) bleibt ein Fehler", len(found) == 1)
check("D1: Regen hat eine eigene Todes-Animation", "rain" in check_rooms.OWN)

head("Lauf R1, A9: der Brocken rollt nur auf Boden")


def pit(ch, extra="", under="#"):
    """Schacht mit `ch` auf seiner zweiten Zelle: Der Stoss schiebt den Brocken
    ueber den Schacht, er faellt hinein."""
    return lvl(f"#########\n#SO.....#\n###.#####\n###{ch}#####\n###{under}####E\n", extra=extra)


def lands(ch, cell, extra=""):
    s = run(pit(ch, extra), [R])
    return alive(s) and s[BOULDERS] == (frozenset({cell}) if cell else frozenset())


edge = lvl("""
#########
#SO.....#
####....#
######..#
########E
""")
s = run(edge, [R])
check("R1 A9: die erste Zelle ohne Boden haelt ihn auf: eine Stufe tief, er rollt unten nicht weiter",
      s is not None and s[BOULDERS] == frozenset({(4, 2)}))
gap = lvl("""
##########
#SO......#
#####.####
#####.###E
##########
""")
s = run(gap, [R])
check("R1 A9: er rollt nicht ueber ein Loch von einer Zelle, er faellt hinein",
      s is not None and s[BOULDERS] == frozenset({(5, 3)}))
check("R1 A9: auch die Zelle, in die der Stoss ihn schiebt, braucht Boden", lands(".", (3, 3)))
for ch, name in (("~", "Wasser"), ("a", "Sand"), ("x", "Radiergummi"), ("^", "Spikes")):
    s = run(pit(ch), [R])
    check(f"R1 A9: Landung in {name}: er ist weg, nichts wird gefuellt",
          alive(s) and not s[BOULDERS] and not s[FILLED])
s = run(lvl("#########\n#SO.....#\n###.#####\n###.####E\n"), [R])
check("R1 A9: unten aus dem Raum: er ist weg", alive(s) and not s[BOULDERS])
s = run(pit(".", "# dark: 9\n", "d"), [R])
check("R1 A9: faellt er ins Dunkel, ist er weg", alive(s) and not s[BOULDERS])
for ch, name in (("b", "Schiff"), ("C", "Koi"), ("(", "Frosch nach links"), (")", "Frosch nach rechts"),
                 ("g", "Glut"), ("p", "duennes Papier"), ("N", "Sticky Note"), ("D", "geschlossene Tuer")):
    check(f"R1 A9: Landung auf {name}: er bleibt darauf liegen", lands(ch, (3, 2)))
for ch, name in (("P", "Platte"), ("L", "Schere"), ("c", "Kaffeefleck"), ("J", "Haken"), ("f", "Sperrzone"),
                 ("U", "offener Faltboden"), ("u", "Weichpapier, es reisst")):
    check(f"R1 A9: Landung in der Zelle {name}: er liegt auf dem Boden darunter", lands(ch, (3, 3)))
check("R1 A9: auf dem Foerderband bleibt er liegen, das Band schiebt ihn erst am Ende der Aktion",
      lands("]", (3, 3)) or lands("]", (3, 2)))
for grid, name, extra in (("e", "nasses Echo", "# wet: on\n"), ("t", "trockenes Echo", ""), ("a", "altes Echo", "")):
    text = "#########\n#SO.....#\n###%s#####\n########E\n" % ("A" if grid == "a" else ".")
    d = lvl(text, extra=extra)
    if grid != "a":
        d = lvl("#########\n#S.O....#\n####.####\n########E\n", extra=extra)
        s = run(d, [T(2, 1)])
    fill = lvl("##########\n#SO......#\n####.#####\n#########E\n", extra=extra)
    if grid == "a":
        fill = lvl("##########\n#SO......#\n####A#####\n#########E\n")
        s = run(fill, [R])
        check("R1 A9: ein altes Echo im Loch ist Boden, er rollt darueber",
              s is not None and s[BOULDERS] == frozenset({(8, 1)}))
        continue
    start = lvl("##########\n#........#\n#S.O.....#\n#####.####\n#########E\n", extra=extra + "# radius: 9\n")
    s = run(start, [T(5, 1), R, R])
    check(f"R1 A9: ein {name} im Loch ist Boden, er rollt darueber",
          s is not None and s[BOULDERS] == frozenset({(8, 2)}))
s = run(lvl("""
#########
#.O.....#
#.#.....#
#S#....E#
#########
"""), [R])
check("R1 A9: gegen die Wand unter ihm geht kein Zug, der Brocken oben bleibt", s is None)
head1 = lvl("""
#########
#.SO....#
####.####
####....#
#######E#
""")
s = run(head1, [R, R])
check("R1 A9: Inky faellt ihm nach und steht auf ihm", at(s, (4, 2)) and s[BOULDERS] == frozenset({(4, 3)}))
ex = lvl("""
#########
#SO..E..#
#####.###
#####.###
#########
""")
s = run(ex, [R])
check("R1 A9: ein Ausgang ohne Boden haelt ihn nicht, er faellt hindurch",
      s is not None and s[BOULDERS] == frozenset({(5, 3)}))
ex2 = lvl("#########\n#SO..E..#\n#########\n")
s = run(ex2, [R])
check("R1 A9: ueber einen Ausgang mit Boden rollt er wie bisher hinweg",
      s is not None and s[BOULDERS] == frozenset({(7, 1)}))
cr1 = lvl("""
##########
#SO.%....#
####.#####
####....E#
##########
""")
s = run(cr1, [R])
check("R1 A9 Riss: die eben zerschlagene Zelle braucht auch Boden, sonst faellt er dort",
      s is not None and s[BOULDERS] == frozenset({(4, 3)}) and not solid(cr1, s, (4, 1)))
cr2 = lvl("""
##########
#SO.%....#
######.###
######..E#
##########
""")
s = run(cr2, [R])
check("R1 A9 Riss: mit Boden rollt er hindurch und faellt dahinter ins erste Loch",
      s is not None and s[BOULDERS] == frozenset({(6, 3)}))
cr3 = lvl("""
##########
#SO.%....#
####.#####
####%#####
########E#
##########
""")
s = run(cr3, [R])
check("R1 A9 Riss: je Stoss nur eine: nach der rollend zerschlagenen haelt die zweite seinen Fall",
      s is not None and s[BOULDERS] == frozenset({(4, 2)}) and solid(cr3, s, (4, 3)))
doors = lvl("""
##########
#SO......#
####D#####
####.#####
##P.....E#
##########
""")
check("R1 A9: ueber eine geschlossene Tuer im Boden rollt er",
      run(doors, [R])[BOULDERS] == frozenset({(8, 1)}))
koir = lvl("#########\n#SO.....#\n###~C~###\n#######E#\n")
s = run(koir, [R])
check("R1 A9: neben dem Koi ist offenes Wasser kein Boden, er versinkt", alive(s) and not s[BOULDERS])
rift = lvl("""
#########
#SO.R...#
#########
#..R...E#
#########
""")
s = run(rift, [R])
check("R1 A9: ein Riss versetzt ihn, auf Boden rollt er dort weiter",
      s is not None and s[BOULDERS] == frozenset({(7, 3)}))
panb = lvl("""
##########
#SO......#
####<#.>##
####.#..##
####.#..E#
##########
""")
s = run(panb, [R])
check("R1 A9: die Waagschale in Ruhe ist Boden, er rollt ueber sie ins Loch dahinter",
      s is not None and s[BOULDERS] == frozenset({(6, 4)}))

head("Lauf R1, A16: Holen in Saeulen von Koi und Schiff")
K_ = "##########\n#.......E#\n#........#\n#S.......#\n###~C~####\n##########\n"
KA = K_.replace("#........#", "#...A....#")
KJ = K_.replace("#........#", "#..JJJ...#")
WET_ = "# wet: on\n"
# Name, Raum, Kopf, Zugfolge, dann holbar und nicht holbar (Zellen)
LAGEN = [
    ("Koi: Inky darauf, Echo am linken Ufer", K_, "", [T(2, 1), R, R], [(2, 3)], []),
    ("Koi: Inky darauf, Echo am rechten Ufer", K_, "", [R, T(6, 3), R], [(6, 3)], []),
    ("Koi: Echo darauf, Inky am linken Ufer", K_, "", [R, T(1, 1), T(4, 1)], [(1, 3), (3, 3)], []),
    ("Koi: Echo darauf, Inky am rechten Ufer", K_, "", [R, L, R, R, T(3, 1), R, T(4, 1)], [(5, 3)], []),
    ("Koi: Inky auf dem Echo", K_, "", [R, T(1, 1), T(4, 1), R], [(1, 3), (4, 3)], []),
    ("Koi: Inky auf zwei Echos, das untere ist verdeckt", K_, "", [T(2, 1), R, T(4, 1), T(3, 1), T(5, 1), R],
     [(2, 3), (4, 2)], [(4, 3)]),
    ("Koi: zwei Echos darauf, Inky daneben", K_, "", [R, T(5, 2), T(4, 1)], [(3, 2), (3, 3)], []),
    ("Koi: nasses Echo darauf", K_, WET_, [R, T(5, 2)], [(4, 3)], []),
    ("Koi: Inky darauf, nasses Echo am Ufer", K_, WET_, [R, T(6, 3), R], [(6, 3)], []),
    ("Koi: Inky auf dem alten Echo", KA, "", [T(2, 1), R, R], [(2, 3)], [(3, 3)]),
    ("Koi: Inky auf eigenem auf altem Echo", KA, "", [T(2, 1), R, T(4, 1), R], [(2, 3), (4, 2)], [(4, 3)]),
    ("Koi: altes Echo darauf, Inky am Ufer", KA, "", [R, L, R], [], [(3, 3)]),
    ("Koi: Echo am Haken ueber Inky", KJ, "", [R, T(3, 1), R], [(3, 2)], []),
    ("Schiff: Inky darauf, Echo am linken Ufer", K_, "b", [R, T(3, 1), R, R, T(2, 2)], [(2, 3)], []),
    ("Schiff: Inky darauf, Echo am rechten Ufer", K_, "b", [R, T(3, 1), R, R, T(6, 1)], [(6, 3)], []),
    ("Schiff: Echo darauf, Inky am rechten Ufer", K_, "b", [R, T(3, 1), R, R, R, T(5, 1)], [(5, 3)], []),
    ("Schiff: Inky auf dem Echo", K_, "b", [R, T(3, 1), R, T(4, 1), R], [(5, 3)], []),
    ("Schiff: Inky auf zwei Echos, das untere ist verdeckt", K_, "b",
     [R, T(3, 1), T(3, 1), R, T(4, 1), T(4, 1), R], [(3, 3), (5, 2)], [(5, 3)]),
    ("Schiff: zwei Echos darauf, Inky daneben", K_, "b", [R, T(3, 1), R, T(4, 1), T(4, 1)], [(4, 2), (4, 3)], []),
    ("Schiff: nasses Echo darauf, Inky am Ufer", K_, "b" + WET_, [R, T(4, 1)], [(4, 3)], []),
    ("Schiff: Inky auf dem alten Echo", KA, "b", [R, T(3, 1), R, R], [], [(5, 3)]),
    ("Schiff: Echo am Haken ueber Inky", KJ, "b", [R, T(4, 1), T(3, 3), R, R], [(5, 2)], []),
]
for name, text, extra, acts, yes, no in LAGEN:
    if extra[:1] == "b":
        text, extra = text.replace("C", "b"), extra[1:]
    d = lvl(text, ink=4, extra="# radius: 4\n" + extra)
    s = run(d, acts)
    ok = alive(s) and set(s[STATUES]) | set(dict(s[WET])) == set(yes) | set(no)
    for c in yes if ok else []:
        n = solver.apply_suck(d, s, c)
        ok = ok and solver.can_suck(d, s, c) and n is not None and n[SPENT] == s[SPENT] - 1
    check(f"A16 {name}", ok and not any(solver.can_suck(d, s, c) for c in no))
K62 = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "levels", "rooms",
                        "w05_06_02.txt"), encoding="utf-8").read()
k62 = solver.parse(K62, "w05_06_02")
s = run(k62, [L, R, T(1, 3), R, R])
check("A16 w05_06_02: Inky in der Tuer auf dem Koi holt das Echo von der Platte",
      at(s, (4, 4)) and solver.can_suck(k62, s, (1, 4)))

head("Lauf R1, B5: die Waage wiegt, was auf ihr steht")
SC = "##########\n#........#\n#........#\n#S......E#\n##<##.>###\n##.##..###\n##########\n"
FAR = "# radius: 9\n"


def pans(d, s):
    """Lage der Schalen gegen ihre Ruhelage: (links, rechts), + = tiefer."""
    a, b = solver.scale_pans(d, solver.W(s))
    return a[1] - d.scale_l[1], b[1] - d.scale_r[1]


sc = lvl(SC, 4, FAR)
check("B5: leer haengen beide in Ruhe", pans(sc, solver.start_state(sc)) == (0, 0))
s = run(sc, [R])
check("B5: Inky tritt auf die Schale in Ruhe: sie sinkt mit ihm, die andere steigt",
      at(s, (2, 4)) and pans(sc, s) == (1, -1))
s = run(sc, [R, R])
check("B5: er geht, beide haengen wieder in Ruhe", at(s, (3, 3)) and pans(sc, s) == (0, 0))
s = run(sc, [T(6, 3)])
check("B5: ein Echo rechts: die rechte sinkt mit ihm, die linke ist gehoben",
      (6, 4) in s[STATUES] and pans(sc, s) == (-1, 1))
s = run(sc, [T(6, 3), R])
check("B5: Inky auf der gehobenen Schale zaehlt: sie sinkt, Gleichstand, das Echo faehrt mit hinauf",
      at(s, (2, 3)) and (6, 3) in s[STATUES] and pans(sc, s) == (0, 0))
s = run(sc, [T(6, 3), T(2, 2), R])
check("B5: gestapelte Last zaehlt ganz: Inky auf einem Echo (2) gegen ein Echo (1)",
      at(s, (2, 3)) and s[STATUES] == frozenset({(2, 4), (6, 2)}) and pans(sc, s) == (1, -1))
TWO = [R, R, T(6, 3), T(6, 1)]   # Inky steht zwischen den Schalen, rechts liegen zwei Echos
s = run(sc, TWO)
check("B5: zwei Echos uebereinander auf der gesenkten Schale",
      s[STATUES] == frozenset({(6, 3), (6, 4)}) and pans(sc, s) == (-1, 1))
s = run(sc, TWO + [L])
check("B5: eins gegen zwei: Inky bleibt auf der gehobenen Schale oben",
      at(s, (2, 2)) and pans(sc, s) == (-1, 1))
s = run(sc, [R, T(6, 1)])
check("B5: Inky unten, rechts faellt ein Echo auf die gehobene Schale: Gleichstand, sie hebt Inky",
      at(s, (2, 3)) and (6, 3) in s[STATUES] and pans(sc, s) == (0, 0))
s = run(sc, [R, T(6, 1), ("s", (6, 3))])
check("B5: das Echo zurueckgeholt: Inky sinkt wieder", at(s, (2, 4)) and pans(sc, s) == (1, -1))
s = run(sc, TWO + [L, ("s", (6, 3))])
check("B5: das untere von zwei Echos geholt: das obere liegt danach auf der Schale",
      alive(s) and at(s, (2, 3)) and s[STATUES] == frozenset({(6, 3)}) and pans(sc, s) == (0, 0))
wets = lvl(SC, 4, FAR + WET_)
s = run(wets, [T(6, 3)])
check("B5: ein nasses Echo wiegt wie ein trockenes", dict(s[WET]).get((6, 4)) and pans(wets, s) == (-1, 1))
s = run(wets, [T(6, 3), R])
check("B5: ein nasses Echo faehrt mit hinauf und behaelt seinen Zaehler",
      dict(s[WET]).get((6, 3)) == 1 and pans(wets, s) == (0, 0))
alt = lvl(SC.replace("#S......E#", "#S....A.E#"), 4, FAR)
s = run(alt, [R])
check("B5: ein altes Echo wiegt wie jedes andere und bleibt alt",
      at(s, (2, 3)) and (6, 3) in s[STATUES] and ((6, 3), solver.OLD) in s[6] and pans(alt, s) == (0, 0))
blo = lvl(SC.replace("#S......E#", "#S....B.E#"), 4, FAR)
s = run(blo, [R])
check("B5: ein Block wiegt eins und faehrt mit", s[BLOCKS] == frozenset({(6, 3)}) and pans(blo, s) == (0, 0))
bou = lvl(SC.replace("#S......E#", "#S....O.E#"), 4, FAR)
s = run(bou, [R])
check("B5: ein Brocken wiegt eins und faehrt mit", s[BOULDERS] == frozenset({(6, 3)}) and pans(bou, s) == (0, 0))
lad = lvl(SC.replace("#S......E#", "#SH.....E#"), 4, FAR)
check("B5: Inky an einer Leiter steht nicht auf der Schale",
      at(run(lad, [R]), (2, 3)) and pans(lad, run(lad, [R])) == (0, 0))
s = run(lad, [R, T(6, 1)])
check("B5: in eine Zelle, in der sich Inky an der Leiter haelt, steigt die Schale nicht",
      at(s, (2, 3)) and pans(lad, s) == (0, 0))
cof = lvl(SC.replace("#S......E#", "#S....c.E#"), 4, FAR)
s = run(cof, [T(6, 3)])
check("B5: ein Echo, das am Kaffeefleck klebt, wiegt nicht", (6, 3) in s[STATUES] and pans(cof, s) == (0, 0))
hook = lvl(SC.replace("#S......E#", "#S....J.E#"), 4, FAR)
s = run(hook, [T(6, 3)])
check("B5: ein Echo am Haken wiegt nicht", (6, 3) in s[STATUES] and pans(hook, s) == (0, 0))
spk = lvl(SC.replace("#........#\n#S", "#.x......#\n#S"), 4, FAR)
check("B5: hebt die Schale Inky in eine toedliche Zelle, stirbt er",
      alive(run(spk, [R, T(6, 1)])) and dead(run(spk, [R, T(6, 1), T(6, 1)])))
cei = lvl(SC.replace("#........#\n#S", "#.#......#\n#S"), 4, FAR)
s = run(cei, [R, T(6, 1), T(6, 1)])
check("B5: ist ueber der Last kein Platz, klemmt die Waage, niemand wird zerdrueckt",
      at(s, (2, 3)) and s[STATUES] == frozenset({(6, 2), (6, 3)}) and pans(cei, s) == (0, 0))
s = run(sc, [R, R, R, T(6, 5)])
check("B5: ein Echo unter der Schale wiegt nicht", (6, 5) in s[STATUES] and pans(sc, s) == (0, 0))
s = run(sc, [R, R, R, T(6, 5), T(6, 1)])
check("B5: liegt etwas unter der Schale, sinkt sie nicht",
      s[STATUES] == frozenset({(6, 5), (6, 3)}) and pans(sc, s) == (0, 0))


low = lvl(SC.replace("##.##..###", "##.##.####"), 4, FAR)
s = run(low, [R, R, T(2, 1), R, R])
check("B5: Inky steht im Graben neben der gehobenen Schale", at(s, (5, 5)) and pans(low, s) == (1, -1))
s = run(low, [R, R, T(2, 1), R, R, R])
check("B5: wer in die Ruhezelle unter der gehobenen Schale tritt, gilt als auf ihr (wie bisher), sie hebt ihn",
      at(s, (6, 3)) and pans(low, s) == (0, 0))


def scale_rest(d, cap=4000):
    """In keinem erreichbaren Zustand steckt etwas in einer Schale oder haengt
    die Last in der Luft."""
    todo = [solver.start_state(d)]
    seen = {solver.key_of(todo[0])}
    while todo and len(seen) < cap:
        st = todo.pop()
        w = solver.W(st)
        if not st[DEAD]:
            for home, pan in zip((d.scale_l, d.scale_r), solver.scale_pans(d, w)):
                load = solver.scale_load(d, w, home)
                if pan == st[PLAYER] or solver._obj_at(w, pan) or (load and load[0][0][1] != pan[1] - 1):
                    return False
        if st[DEAD] or st[WON]:
            continue
        for _a, n in solver.successors(d, st, d.ink):
            if solver.key_of(n) not in seen:
                seen.add(solver.key_of(n))
                todo.append(n)
    return True


for d, name in ((sc, "Echos"), (wets, "nasse Echos"), (alt, "altes Echo"), (blo, "Block"), (bou, "Brocken"),
                (lad, "Leiter"), (cei, "niedrige Decke")):
    check(f"B5: die Last liegt immer auf ihrer Schale ({name})", scale_rest(d))

head("Lauf R1, A10: der Wind verraet sich nicht")


def calm(d):
    """Derselbe Raum ohne Wind."""
    import copy
    c = copy.copy(d)
    c.wind = 0
    return c


def same_preview(d, cap=400):
    """Vorschau und Gueltigkeit aller Wuerfe sind in jedem Zustand dieselben wie
    im selben Raum ohne Wind."""
    c = calm(d)
    todo = [solver.start_state(d)]
    seen = {solver.key_of(todo[0])}
    while todo and len(seen) < cap:
        st = todo.pop(0)
        for y in range(d.rows):
            for x in range(d.cols):
                a, b = solver.throw_preview(d, st, (x, y)), solver.throw_preview(c, st, (x, y))
                if a != b or (a is None) != (solver.throw_outcome(d, st, (x, y)) is None):
                    return False
        if st[DEAD] or st[WON]:
            continue
        for _a, n in solver.successors(d, st, d.ink):
            if solver.key_of(n) not in seen:
                seen.add(solver.key_of(n))
                todo.append(n)
    return True


wi = lvl("""
##########
#........#
#........#
#S......E#
#####.####
#####x####
""", extra="# wind: 1\n")
s0 = solver.start_state(wi)
check("A10: die Vorschau zeigt die Zelle unter dem Finger", solver.throw_preview(wi, s0, (3, 2))["cell"] == (3, 3)
      and solver.throw_preview(wi, s0, (3, 2))["entry"] == (3, 2))
check("A10: das Echo landet, wo der Wind es hintraegt", solver.throw_outcome(wi, s0, (3, 2)) == ("rest", (4, 3), (4, 2)))
check("A10: auch ein Verlust durch den Wind steht nicht in der Vorschau",
      solver.throw_preview(wi, run(wi, [R]), (4, 2))["kind"] == "rest"
      and solver.throw_outcome(wi, run(wi, [R]), (4, 2))[0] == "lost")
check("A10: Vorschau und Gueltigkeit wie ohne Wind, in jedem Zustand", same_preview(wi))
wl = lvl("""
#########
#.......#
#.......#
#.S..#.E#
#########
""", extra="# wind: 1\n")
s0 = solver.start_state(wl)
check("A10: eine Wand sperrt den Wind, das Echo faellt gerade",
      solver.throw_outcome(wl, s0, (4, 3)) == ("rest", (4, 3), (4, 3)))
check("A10: am Raumrand ebenso", solver.throw_outcome(lvl("....\n....\nS..E\n####\n", extra="# wind: -1\n"),
      solver.start_state(lvl("....\n....\nS..E\n####\n", extra="# wind: -1\n")), (0, 0)) is None)
check("A10: der Wind traegt nie auf Inky: Der Wurf gilt und faellt gerade",
      solver.throw_outcome(wl, s0, (1, 1)) == ("rest", (1, 3), (1, 1)))
check("A10: ueber Inky geworfen bleibt ungueltig, auch wenn der Wind vorbeitruege",
      solver.throw_outcome(wl, s0, (2, 1)) is None)
wx = lvl("""
#########
#.......#
#.......#
#S...E..#
#########
""", extra="# wind: 1\n# radius: 6\n")
s0 = solver.start_state(wx)
check("A10: der Wind traegt nie in den Ausgang: Das Echo faellt gerade",
      solver.throw_outcome(wx, s0, (4, 2)) == ("rest", (4, 3), (4, 2)))
check("A10: ueber den Ausgang geworfen bleibt ungueltig", solver.throw_outcome(wx, s0, (5, 1)) is None)
check("A10: Waende, Ausgang, Inky: nichts verraet den Wind", same_preview(wl) and same_preview(wx) and same_preview(windy))
check("A10: ohne Wind sind Vorschau und Ergebnis dasselbe",
      all((solver.throw_outcome(far, solver.start_state(far), (x, y)) or (None, None))[1]
          == (solver.throw_preview(far, solver.start_state(far), (x, y)) or {"cell": None})["cell"]
          for y in range(far.rows) for x in range(far.cols)))

# ====================================================================== Lauf T7
head("Lauf T7, B1.1: Stufe hinauf durch die Zelle ueber Inky")


def via(ch, right=".", extra="", ink=3):
    """Inky steht in (1, 2), rechts eine Stufe, ueber ihm `ch`, ueber der Stufe
    `right`."""
    return lvl(f"""
######
#{ch}{right}.E#
#S####
######
""", ink=ink, extra=extra)


def killed(d, s, cell):
    return dead(s) and s[PLAYER] == cell


for ch, name in (("x", "Radiergummi"), ("^", "Dornen"), ("~", "offenes Wasser"), ("f", "Sperrzone")):
    d = via(ch)
    check(f"T7 Stufe: {name} ueber Inky toetet in dieser Zelle", killed(d, run(d, [R]), (1, 1)))
d = via("d", extra="# dark: 9\n")
check("T7 Stufe: Dunkel ueber Inky toetet (vorher kein Zug)", killed(d, run(d, [R]), (1, 1)))
d = via("k")
check("T7 Stufe: ein Fresser ueber Inky toetet", killed(d, run(d, [R]), (1, 1)))
d = via(".")
check("T7 Stufe: Grundfall, freie Zelle darueber, Inky steigt", at(run(d, [R]), (2, 1)))
d = via("*")
s = run(d, [R])
check("T7 Stufe: der Tropfen in der Zwischenzelle wird nicht eingesammelt", at(s, (2, 1)) and not s[DROP])
d = via("i", ink=1)
s = run(d, [R])
check("T7 Stufe: das Tintenfass in der Zwischenzelle wirkt nicht", at(s, (2, 1)) and s[6] == frozenset())
d = via("V", ink=0)
s = run(d, [R])
check("T7 Stufe: der Tintensauger in der Zwischenzelle wirkt nicht, auch ohne Tinte", at(s, (2, 1)) and s[SPENT] == 0)
d = lvl("""
######
#E..##
#S####
######
""")
s = run(d, [R])
check("T7 Stufe: der Ausgang in der Zwischenzelle zaehlt nicht", at(s, (2, 1)) and not won(s))
d = lvl("""
#######
#R..RE#
#S#####
#######
""")
check("T7 Stufe: ein Riss in der Zwischenzelle versetzt nicht", at(run(d, [R]), (2, 1)))
d = lvl("""
######
#L..E#
#S####
######
""")
check("T7 Stufe: die Schere in der Zwischenzelle toetet nicht (nur der Stand am Ende zaehlt)", at(run(d, [R]), (2, 1)))
d = lvl("""
######
#z..E#
#S####
######
""")
check("T7 Stufe: die offene Presse laesst durch", at(run(d, [R]), (2, 1)))
d = lvl("""
#######
#.z..E#
#S.####
#######
""")
s = run(d, [R])
check("T7 Stufe: die geschlossene Presse sperrt die Stufe weiter, kein Tod",
      at(s, (2, 2)) and solver.apply_move(d, s, 1) is None)
d = via("x", "#")
check("T7 Stufe: ist oben kein Platz, gibt es keine Stufe und keinen Tod", run(d, [R]) is None)
d = via("d", "#", extra="# dark: 9\n")
check("T7 Stufe: dasselbe unter dem Dunkel", run(d, [R]) is None)
d = via("#", "x")
check("T7 Stufe: Wand ueber Inky, die Stufe bleibt zu, auch wenn oben etwas Toedliches liegt", run(d, [R]) is None)
d = via("#", "d", extra="# dark: 9\n")
check("T7 Stufe: Wand ueber Inky und Dunkel oben: kein Zug", run(d, [R]) is None)
d = via("x", "d", extra="# dark: 9\n")
check("T7 Stufe: Radiergummi auf dem Weg, Dunkel am Ziel: er stirbt am ersten", killed(d, run(d, [R]), (1, 1)))
d = via(".", "d", extra="# dark: 9\n")
check("T7 Stufe: ins Dunkel hinauf stirbt er wie bisher am Ziel", killed(d, run(d, [R]), (2, 1)))
d = via(".", "x")
check("T7 Stufe: in den Radiergummi hinauf stirbt er wie bisher am Ziel", killed(d, run(d, [R]), (2, 1)))
d = via("d", "d", extra="# dark: 9\n")
check("T7 Stufe: alles dunkel: er stirbt in der Zelle ueber sich", killed(d, run(d, [R]), (1, 1)))
d = lvl("""
#####
#d..#
#S###
#####
""", extra="# dark: 9\n# end: dark\n")
s = run(d, [R])
check("T7 Stufe: im Raum end: dark ist er damit geschafft", won(s) and not s[DEAD] and s[PLAYER] == (1, 1))
d = lvl("""
#######
#.x...#
#S..E.#
#######
""")
s = run(d, [T(3, 2), R])
check("T7 Stufe: auf das eigene Echo unter dem Radiergummi stirbt er", s is not None and (3, 2) in s[STATUES]
      and killed(d, solver.apply_move(d, s, 1), (2, 1)))
check("T7 Stufe: nach links ebenso", killed(d, run(lvl("""
#######
#E..x.#
#.##S##
#######
"""), [L]), (4, 1)))
d = lvl("""
#######
#.x...#
#S..E.#
#######
""", extra="# wet: on\n")
s = run(d, [T(3, 2), R])
check("T7 Stufe: ein nasses Echo ist keine Stufe: Schieben, kein Tod", at(s, (2, 2)) and at(solver.apply_move(d, s, 1), (3, 2)))
d = lvl("""
#######
#.x...#
#S.B#E#
#######
""")
check("T7 Stufe: ein Block, der klemmt, ist keine Stufe: kein Zug, kein Tod", run(d, [R, R]) is None)
d = lvl("""
########
#x....E#
#Sb~~~##
########
""")
s = run(d, [R])
check("T7 Stufe: aufs Schiff hinauf unter dem Radiergummi: tot, das Schiff faehrt nicht",
      killed(d, s, (1, 1)) and s[SHIPS] == frozenset({(2, 2)}))
d = lvl("""
########
#.....E#
#Sb~~~##
########
""")
check("T7 Stufe: ohne Radiergummi faehrt es wie bisher", won(run(d, [R])) or at(run(d, [R]), (5, 1)))
d = lvl("""
########
#x...E##
#S).####
########
""")
s = run(d, [R])
check("T7 Stufe: auf den Frosch hinauf unter dem Radiergummi: tot, er wirft nicht", killed(d, s, (1, 1)))
d = lvl("""
######
#x...#
#H#E##
#S#.##
######
""")
check("T7 Stufe: die Leiter hinauf in den Radiergummi toetet wie bisher", killed(d, run(d, [UP, UP]), (1, 1)))
check("T7 Stufe: von der Leiter seitlich hinauf unter dem Radiergummi: tot", killed(d, run(d, [UP, R]), (1, 1)))
d = lvl("""
######
#~..E#
#S####
######
""")
check("T7 Stufe: gefuelltes Wasser ueber Inky ist fest: kein Zug",
      solver.apply_move(d, (lambda q: q[:3] + (frozenset({(1, 1)}),) + q[4:])(solver.start_state(d)), 1) is None)
d = lvl("""
########
#(....E#
#x######
#S######
########
""")
check("T7 Stufe: zwei Zellen ueber Inky zaehlt nicht mit", run(d, [R]) is None)
d = lvl("""
########
#x....E#
#.S#####
########
""")
check("T7 Stufe: nur die Zelle direkt ueber Inky zaehlt, nicht die Nachbarn", at(run(d, [R]), (3, 1)))
d = lvl("""
#######
#.d...#
#...#E#
#S#####
#######
""", extra="# dark: 1\n")
s = run(d, [R])
check("T7 Stufe: das Dunkel waechst erst nach der Stufe", s is not None and s[PLAYER] == (2, 2) and dead(s))
d = lvl("""
########
#x.x...#
#..#...#
#S##..E#
########
""")
s = run(d, [R])
check("T7 Stufe: unter dem Radiergummi der zweiten Reihe steigt er frei", at(s, (2, 2)))
check("T7 Stufe: Todeszug gilt als Zug (all_actions), aber nicht als Nachfolger der Suche",
      any(a == R and n[DEAD] for a, n in solver.all_actions(via("x"), solver.start_state(via("x"))))
      and all(a != R for a, _n in solver.successors(via("x"), solver.start_state(via("x")))))

head("Lauf T7, B4.1: der Brocken faellt durch die rissige Wand weiter")


def shaft(below, floor="#", extra="", ink=2):
    """Brocken faellt in Spalte 3 eine Zelle tief auf die rissige Wand (3, 3);
    darunter die Zeichen von `below`, dann `floor`."""
    rows = "\n".join(f"###{ch}####" for ch in below)
    return lvl(f"""
########
#SO...E#
###.####
###%####
{rows}
###{floor}####
""", ink=ink, extra=extra)


def broke(s, cell):
    return s is not None and (cell, "cr") in s[6]


d = shaft("..")
s = run(d, [R])
check("T7 Riss: er faellt weiter und liegt unten auf dem Boden", broke(s, (3, 3)) and s[BOULDERS] == frozenset({(3, 5)}))
check("T7 Riss: im Zustand steht nur die zerschlagene Wand", s is not None and {t for (_c, t) in s[6]} == {"cr"})
d = lvl("""
########
#SO...E#
###.####
###%####
########
""")
check("T7 Riss: ist darunter Boden, liegt er in der Luecke wie bisher",
      run(d, [R])[BOULDERS] == frozenset({(3, 3)}))
check("T7 Riss: auf ihm geht Inky hinueber wie ueber jeden Brocken", at(run(d, [R, R]), (3, 2)))
d = lvl("""
########
#SO...E#
###%####
###.####
########
""")
s = run(d, [R])
check("T7 Riss: ohne Sturz (er rollt darueber) haelt sie weiter", s is not None and solid(d, s, (3, 2))
      and s[BOULDERS] == frozenset({(6, 1)}))
for ch, name in (("~", "Wasser"), ("a", "Sand"), ("x", "Radiergummi"), ("^", "Dornen")):
    d = shaft("." + ch)
    s = run(d, [R])
    check(f"T7 Riss: darunter {name}: er ist weg, gefuellt wird nichts",
          broke(s, (3, 3)) and s[BOULDERS] == frozenset() and s[FILLED] == frozenset())
d = shaft(".d", extra="# dark: 9\n")
s = run(d, [R])
check("T7 Riss: darunter Dunkel: er ist weg", broke(s, (3, 3)) and s[BOULDERS] == frozenset())
d = lvl("""
########
#SO...E#
###.####
###%####
###.####
""")
s = run(d, [R])
check("T7 Riss: unter dem Raumrand ist er weg", broke(s, (3, 3)) and s[BOULDERS] == frozenset())
d = shaft("...%..")
s = run(d, [R])
check("T7 Riss: eine zweite darunter haelt, er liegt auf ihr", s[BOULDERS] == frozenset({(3, 6)}) and solid(d, s, (3, 7)))
d = lvl("""
########
#SO...E#
###.####
###%####
###%####
###.####
########
""")
s = run(d, [R])
check("T7 Riss: zwei direkt uebereinander: die obere bricht, er liegt in der Luecke auf der unteren",
      s[BOULDERS] == frozenset({(3, 3)}) and solid(d, s, (3, 4)))
d = lvl("""
##########
#SO.%...E#
####.#####
####%#####
####.#####
##########
""")
s = run(d, [R])
check("T7 Riss: rollend eine zerschlagen, im Sturz danach haelt die zweite (je Stoss eine)",
      s[BOULDERS] == frozenset({(4, 2)}) and broke(s, (4, 1)) and solid(d, s, (4, 3)))
d = lvl("""
#########
#.SO...E#
#.##.####
#.##%####
#.....#.#
#########
""")
s = run(d, [R, L, L, R, R, R])
check("T7 Riss: unten liegt er wie jeder Brocken, Inky schiebt ihn weiter",
      at(s, (4, 4)) and s[BOULDERS] == frozenset({(5, 4)}))
d = lvl("""
########
#.S.E.O#
#P####D#
######.#
######%#
######.#
########
""")
s = run(d, [L])
check("T7 Riss: auch ohne Stoss: die Tuer geht auf, er faellt, zerschlaegt sie und faellt weiter",
      broke(s, (6, 4)) and s[BOULDERS] == frozenset({(6, 5)}))
d = lvl("""
########
#.S.E.O#
#P####D#
######%#
######.#
########
""")
s = run(d, [L])
check("T7 Riss: die Tuerzelle zaehlt als gefallene Zelle", broke(s, (6, 3)) and s[BOULDERS] == frozenset({(6, 4)}))
d = lvl("""
########
#SO...E#
###.####
###%####
###.####
###P####
####D###
########
""")
s = run(d, [R])
check("T7 Riss: er landet auf der Platte darunter und drueckt sie",
      s[BOULDERS] == frozenset({(3, 5)}) and solver.plate_pressed(d, solver.W(s), 0))
d = lvl("""
########
#SO...E#
###.####
###%####
###.####
###P####
###U####
###.####
########
""")
check("T7 Riss: auf der eigenen Platte ueber dem Faltboden bleibt er liegen", run(d, [R])[BOULDERS] == frozenset({(3, 5)}))
d = shaft(".D.")
check("T7 Riss: eine geschlossene Tuer darunter haelt ihn", run(d, [R])[BOULDERS] == frozenset({(3, 4)}))
d = shaft("..)")
s = run(d, [R])
check("T7 Riss: der Frosch wirft ihn nicht", s[BOULDERS] == frozenset({(3, 5)}))
d = shaft("..b")
check("T7 Riss: er landet auf dem Schiff", run(d, [R])[BOULDERS] == frozenset({(3, 5)}))
d = shaft("..C")
check("T7 Riss: er landet auf dem Koi", run(d, [R])[BOULDERS] == frozenset({(3, 5)}))
d = lvl("""
########
#SO...E#
###.####
###%####
##.....#
#..C~~~#
########
""")
s = run(d, [R])
check("T7 Riss: er landet auf dem Koi, der unter ihm schwimmt, und faehrt mit",
      broke(s, (3, 3)) and s[BOULDERS] == frozenset({(s[KOI][0][0][0], 4)}))
d = shaft("..g")
s = run(d, [R])
check("T7 Riss: auf der Glut liegt er, sie brennt weiter", s[BOULDERS] == frozenset({(3, 5)}))
d = shaft("..A")
s = run(d, [R])
check("T7 Riss: auf einem alten Echo bleibt er liegen", s[BOULDERS] == frozenset({(3, 5)}) and (3, 6) in s[STATUES])
d = shaft("J.")
check("T7 Riss: am Haken haengt kein Brocken", run(d, [R])[BOULDERS] == frozenset({(3, 5)}))
d = shaft("H.")
check("T7 Riss: die Leiter haelt ihn nicht", run(d, [R])[BOULDERS] == frozenset({(3, 5)}))
d = lvl("""
########
#SO...E#
###.####
###%####
###R##R#
######.#
######.#
########
""")
check("T7 Riss: ein Riss R darunter versetzt ihn, er faellt dort weiter", run(d, [R])[BOULDERS] == frozenset({(6, 6)}))
d = lvl("""
########
#SO...E#
###.####
###%####
###.####
###u####
###.####
###%####
###.####
########
""")
s = run(d, [R])
check("T7 Riss: unter ihm reisst das Weichpapier, die zweite Wand haelt in derselben Aktion",
      s[BOULDERS] == frozenset({(3, 6)}) and solid(d, s, (3, 7)) and ((3, 5), "ug") in s[6])
check("T7 Riss: er bleibt auch danach auf ihr liegen", run(d, [R, L])[BOULDERS] == frozenset({(3, 6)}))
d = lvl("""
#########
#P.SO..E#
#####.###
#####%###
#####.###
#####D###
#####.###
#####%###
#####.###
#########
""")
s = run(d, [R])
check("T7 Riss: nach dem Sturz durch die erste haelt ihn die geschlossene Tuer",
      s[BOULDERS] == frozenset({(5, 4)}) and solid(d, s, (5, 7)))
s = run(d, [R, L, L, L])
check("T7 Riss: geht sie spaeter auf, beginnt ein neuer Sturz, und er zerschlaegt auch die zweite",
      broke(s, (5, 7)) and s[BOULDERS] == frozenset({(5, 8)}))
d = lvl("""
########
#.....E#
#SO.####
###.####
###%####
###.####
#...####
########
""")
q = solver.start_state(d)
q = ((3, 6),) + q[1:]
w = solver.W(q)
solver._remove_obj(w, (2, 2))
solver._roll_boulder(d, w, (3, 2), 1)
check("T7 Riss: steht Inky darunter, bleibt er auf seinem Kopf liegen", w.boulders == {(3, 5)} and not w.dead)
d = lvl("""
########
#.....E#
#.#####S
#O######
#.######
#%######
#.######
#.######
########
""")
check("T7 Riss: auch beim Start faellt er ganz hinunter", solver.start_state(d)[BOULDERS] == frozenset({(1, 7)}))
d = lvl("""
#########
#SO....E#
###.#####
###%#####
###.###.#
###.###.#
###<###>#
###.###.#
#########
""")
s = run(d, [R])
check("T7 Waage: der Brocken faellt durch die Wand auf die Schale und wiegt",
      s[BOULDERS] == frozenset({(3, 6)}) and solver.scale_pans(d, solver.W(s)) == ((3, 7), (7, 5)))
d = lvl("""
#########
#SO....E#
###.#####
###%###.#
###<###>#
###.###.#
#########
""")
s = run(d, [R])
check("T7 Waage: in der Luecke direkt auf der Schale wiegt er (frueher steckte er und wog nicht) und sinkt mit ihr",
      s[BOULDERS] == frozenset({(3, 4)}) and solver.scale_pans(d, solver.W(s)) == ((3, 5), (7, 3)))
d = shaft(".")
check("T7 Riss: kein Brocken liegt je in der Luft (ganzer Zustandsraum)", all(
      all(solver.is_solid(d, solver.W(q), (c[0], c[1] + 1)) or q[PLAYER] == (c[0], c[1] + 1) for c in q[BOULDERS])
      for q in reach(d)))

if "--export" in sys.argv:
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "parity", "new_rule_cases.txt")
    with open(out, "w", encoding="utf-8", newline="\n") as fh:
        for i, text in enumerate(CASES):
            fh.write(f"=== case_{i + 1:03d}\n{text}")
    print(f"{len(CASES)} Testraeume -> {out}")
print()
print(f"== {count} Faelle, {fails} Fehler ==")
for name, n in per_section.items():
    print(f"   {name}: {n}")
sys.exit(1 if fails else 0)
