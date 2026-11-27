"""Probiert in einem Raum jede freie Zelle als Platz fuer den Tropfen und
zeigt, wo er verdient waere (drop_extra). Aufruf: python tools/dev/drop_scan.py <raumdatei>"""
import os, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "solver"))
import solver
text = open(sys.argv[1], encoding="utf-8").read().replace("*", ".")
lines = text.splitlines()
n_head = sum(1 for l in lines if l.startswith("# "))
grid = lines[n_head:]
tmp = os.path.join(tempfile.gettempdir(), "w09_09_09.txt")
for y, row in enumerate(grid):
    for x, ch in enumerate(row):
        if ch != ".":
            continue
        g = [list(r) for r in grid]
        g[y][x] = "*"
        open(tmp, "w", encoding="utf-8").write("\n".join(lines[:n_head] + ["".join(r) for r in g]) + "\n")
        r = solver.solve(tmp)
        if r["drop_reachable"]:
            print(f"({x},{y}) extra={r['drop_extra']} warum={r['drop_why']} par={r['drop_par']} Laenge={r['drop_len']}")
