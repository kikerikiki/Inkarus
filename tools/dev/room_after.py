"""Spielt eine Zugfolge in einem Raum des Spiels nach und sagt, was danach gilt:
TOT, GEWONNEN, loesbar oder UNLOESBAR. Damit laesst sich jeder Satz in
"irrweg" und "strafe" am Solver pruefen (Runde 6, Phase 4).
Zuege: R L (Schritt), U D (Leiter), Tx,y (Wurf), Sx,y (Zurueckholen).
Aufruf: python tools/dev/room_after.py w01_12_01 "T3,4" """
import sys, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import solver
rid = sys.argv[1]
d = solver.parse(open(os.path.join(ROOT, "game/levels/rooms", rid + ".txt"), encoding="utf-8").read(), rid)
s = solver.start_state(d)
def act(s, a):
    if a in "RL": return solver.apply_move(d, s, 1 if a == "R" else -1)
    if a in "UD": return solver.apply_climb(d, s, -1 if a == "U" else 1)
    x, y = a[1:].split(","); f = solver.apply_throw if a[0] == "T" else solver.apply_suck
    return f(d, s, (int(x), int(y)))
for a in sys.argv[2].split():
    n = act(s, a)
    if n is None: print("UNGUELTIG bei", a); sys.exit()
    s = n
budget = d.ink + sum(r.count("i") for r in d.lines)
print(rid, sys.argv[2], "->", "TOT" if s[10] else ("GEWONNEN" if s[11] else ("loesbar" if solver._solvable_from(d, s, budget) else "UNLOESBAR")), "| pos", s[0], "spent", s[9])
