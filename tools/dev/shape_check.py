"""Schnellpruefung der Formregeln (G1, S1, S2) ohne Solver.
Aufruf: python tools/dev/shape_check.py [welt]"""
import glob, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "solver"))
import rooms_lib

world = sys.argv[1] if len(sys.argv) > 1 else None
files = sorted(glob.glob("game/levels/rooms/w*.txt"))
rooms = [(os.path.basename(f)[:-4], rooms_lib.grid_of(open(f, encoding="utf-8").read())) for f in files]
bad = 0
for i, (a, ga) in enumerate(rooms):
    for j in range(i):
        b, gb = rooms[j]
        if world and world not in (a[:3], b[:3]):
            continue
        d = rooms_lib.difference(ga, gb)
        if d < 0.15:
            print(f"G1 {b} {a} {d:.0%}"); bad += 1
        if a[:3] != b[:3]:
            continue
        s = rooms_lib.silhouette_distance(ga, gb)
        if j == i - 1 and s < 0.40:
            print(f"S1 {b} {a} {s:.0%}"); bad += 1
        elif s < 0.20:
            print(f"S2 {b} {a} {s:.0%}"); bad += 1
print(bad, "Formfehler")
