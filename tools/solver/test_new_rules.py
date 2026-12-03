#!/usr/bin/env python3
"""Regeltests Lauf A, A2: die neuen Mechaniken von Welt 3 (Origami) und
Welt 4 (Tuschebild). Je Mechanik Grundfall, Grenzfall und Zusammenspiel,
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
SHIPS, KOI, BAMBOO, STROKES = 13, 14, 15, 16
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
check("Objekt auf dem Schiff: Inky steigt auf das Objekt, das Schiff faehrt nicht",
      at(s, (2, 1)) and s[SHIPS] == frozenset({(2, 3)}))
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
check("Zusammenspiel Schere: bei ungeradem Takt ist sie zu, die Fahrt haelt davor",
      at(s, (4, 1)) and s[SHIPS] == frozenset({(4, 2)}))
s = run(lvl("""
##########
#S..L...E#
##b~~~~###
##########
"""), [R])
check("bei geradem Takt ist die Schere offen, die Fahrt geht hindurch",
      at(s, (6, 1)) and s[SHIPS] == frozenset({(6, 2)}))
s = run(lvl("""
##########
#S..L#..E#
##b~~~~###
##########
"""), [R])
check("endet die Fahrt IN der offenen Schere, schnappt sie in derselben Aktion zu", dead(s))
s = run(lvl("""
##########
#S...D..E#
##b~~~~###
##########
"""), [R])
check("Schiff unter einer geschlossenen Tuer: die Fahrt haelt davor", at(s, (4, 1)))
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
check("blockierter Bogen (Echo in der Bahn): nichts passiert, der Frosch ist eine Stufe",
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
check("blockiertes Ziel: nichts passiert", at(run(tgt, [T(5, 2), L]), (2, 2)))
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
check("danach landet Inky selbst auf dem Frosch: Ziel vom Block belegt, er bleibt stehen",
      at(run(push, [R, R]), (3, 2)))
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
check("Ziel ist Inkys Zelle: Bogen belegt, das Echo bleibt auf dem Frosch",
      solver.throw_outcome(onme, solver.start_state(onme), (2, 2)) == ("rest", (2, 2), (2, 2)))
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
check("Echo in die offene Schere geschleudert: es landet und wird in derselben Aktion zerschnitten",
      s is not None and not s[STATUES] and s[SPENT] == 1)
check("Inky in die offene Schere geschleudert: sie schnappt in derselben Aktion zu", dead(run(scis, [R])))
scis2 = lvl("""
##########
#........#
#.S...L.E#
###)######
""")
s = run(scis2, [L, T(3, 2)])
check("geschlossene Schere im Ziel (ungerader Takt): Bogen belegt, das Echo bleibt auf dem Frosch",
      s is not None and s[STATUES] == frozenset({(3, 2)}))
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
check("offen (gerader Takt) betreten: sie schnappt mit diesem Schritt zu, Inky stirbt",
      dead(run(lvl("""
######
#SL.E#
######
"""), [R])))
one = lvl("""
#######
#S.L.E#
#######
""")
check("zu (ungerader Takt) ist sie fest: kein Schritt hinein, kein Tod", run(one, [R, R]) is None)
check("BEFUND: ein Gang mit einer Schere ist zu Fuss nie passierbar (beide Takte, unloesbar)",
      solver.bfs(one, 3)[0] is None and solver.bfs(lvl("""
########
#S..L.E#
########
"""), 3)[0] is None)
s = run(lvl("""
#######
#....E#
#S.L.##
#######
""", ink=1), [T(3, 2)])
check("ein Echo in der offenen Schere wird beim Zuschnappen zerschnitten, die Tinte ist weg",
      s is not None and not s[STATUES] and s[SPENT] == 1)
drop_l = lvl("""
#####
#S.##
##L##
##.E#
#####
""", ink=1)
check("auf der geschlossenen Schere steht man; oeffnet sie sich, faellt Inky hindurch (senkrecht geht es)",
      at(run(drop_l, [R]), (2, 1)) and at(run(drop_l, [R, T(1, 1)]), (2, 3)))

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
check("Strich geht durch Leiter, Sand und Kaffeefleck",
      stroke_len("H") == 6 and stroke_len("a") == 6 and stroke_len("c") == 6)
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
invs = lvl("""
##########
#........#
#....e.SE#
##########
""", extra="# stroke: inverse\n")
s = run(invs, [T(5, 2)])
check("stroke: inverse: 'e' liegt links vom Echo (der Strich laeuft auf das Echo zu)",
      s is not None and strokes(s)[(5, 2)] == ((4, 2), (3, 2), (2, 2), (1, 2)))
invn = lvl("""
#########
#S.n...E#
###.#####
###.#####
###.#####
#########
""", extra="# stroke: inverse\n")
s = run(invn, [T(3, 1)])
check("stroke: inverse: 'n' zieht die Leiter nach unten",
      s is not None and strokes(s)[(3, 1)] == ((3, 2), (3, 3), (3, 4)))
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
check("nur was DIREKT auf dem Koi steht, faehrt mit: ein zweites Echo obenauf faellt ins Wasser",
      s is not None and s[STATUES] == frozenset({(5, 3)}) and s[FILLED] == frozenset({(4, 4)}))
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


def heights(d, n, pre=(), first=R):
    """Bambushoehe nach jeder von n Aktionen, in denen Inky hin und her geht."""
    st = run(d, list(pre))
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
s = run(wide, [R, L, R, L, R])
check("gewachsene Zellen sind fest", solid(wide, s, (4, 4)) and solid(wide, s, (4, 2))
      and not solid(wide, s, (4, 1)))
check("Header bamboo: 1 begrenzt die Hoehe",
      heights(lvl(WIDE, extra="# bamboo: 1\n"), 6) == [1, 1, 1, 1, 1, 1])
check("Header bamboo: 0: er waechst nie", heights(lvl(WIDE, extra="# bamboo: 0\n"), 4) == [0] * 4)
s = run(wide, [T(4, 4)])
check("ein Echo auf dem Spross haelt ihn klein",
      s is not None and s[STATUES] == frozenset({(4, 4)}) and heights(wide, 6, [T(4, 4)]) == [0] * 6)
check("ist er schon gewachsen, ist die Zelle fest: kein Wurfziel mehr",
      solver.throw_outcome(wide, run(wide, [R]), (4, 4)) is None)
doorb = lvl("""
#########
#.......#
#SP.D..E#
####Y####
""")
check("AUSLEGUNG: er waechst in eine offene Tuerzelle hinein und versperrt sie fuer immer",
      bamboo(run(doorb, [R])) == {(4, 3): 1} and solid(doorb, run(doorb, [R, R]), (4, 2)))
xb = lvl("""
#########
#.......#
#S..x..E#
####Y####
""")
check("AUSLEGUNG: er waechst auch in Radiergummi und andere nicht feste Zellen (nur E, X, * sind tabu)",
      bamboo(run(xb, [R])) == {(4, 3): 1} and solid(xb, run(xb, [R]), (4, 2)))
check("nimmt man das Echo weg, waechst er wieder (im naechsten ungeraden Takt)",
      bamboo(run(wide, [T(4, 4), R, S(4, 4)])) == {(4, 5): 1}
      and heights(wide, 4, [T(4, 4), R, S(4, 4)], first=L) == [1, 2, 2, 3])
near = lvl("""
#########
#.......#
#.......#
#.......#
#..S...E#
####Y####
""")
s = run(near, [R, T(2, 4), S(2, 4)])
check("steht Inky auf dem Spross, waechst er nicht", at(s, (4, 4)) and bamboo(s) == {})
s = run(wide, [R, R, R, T(2, 3), T(1, 3)])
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
s = run(bs, [T(2, 3)])
check("der Strich deckelt den Bambus: er stoppt unter dem Strich",
      s is not None and (4, 3) in strokes(s)[(2, 3)] and bamboo(s) == {(4, 5): 1}
      and heights(bs, 4, [T(2, 3)]) == [1] * 4)
s = run(bs, [R, L, R, T(2, 3)])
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
s = run(blockb, [R])
check("ein Block auf dem Spross haelt ihn klein",
      s is not None and s[BLOCKS] == frozenset({(4, 3)}) and heights(blockb, 4, [R], first=L) == [0] * 4)
check("Bambus wird zur Stufe: gewachsen laesst er sich besteigen", at(run(wide, [R, R, R]), (4, 3)))
LOW = """
#########
#{}...E#
####Y####
#########
"""
check("er waechst zu: wer zu spaet kommt, steht vor einer Wand (unloesbar)",
      solver.bfs(lvl(LOW.format("S..")), 0)[0] is None)
check("schnell hindurch: wer im ersten Takt auf dem Spross steht, kommt durch",
      solver.bfs(lvl(LOW.format("..S")), 0)[0] == 4)
lid2 = lvl("""
#########
#.......#
#S.....E#
####Y####
#########
""", ink=1)
check("zwei Zellen hoher Gang: der Bambus wird hoechstens zur Stufe, wenn ein Echo ihn deckelt",
      solver.bfs(lid2, 1)[0] is not None)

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
