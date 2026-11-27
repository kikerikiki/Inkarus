"""Wo kann in einem Raum ein verdienter Tropfen liegen? (Runde 5, B2)
Probiert jede leere Zelle als Tropfen und nennt die, an denen der Solver
drop_extra bestaetigt, mit Grund (echos | stellen), Echo-Zahl und Laenge.
Aufruf: python tools/dev/drop_lab.py <raum-id oder pfad>... [--ink+1]"""
import os, sys, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "solver"))
import solver

ROOMS = os.path.join(os.path.dirname(__file__), "..", "..", "game", "levels", "rooms")
more_ink = "--ink+1" in sys.argv
for arg in [a for a in sys.argv[1:] if not a.startswith("--")]:
    path = arg if os.path.exists(arg) else os.path.join(ROOMS, arg + ".txt")
    lines = open(path, encoding="utf-8").read().split("\n")
    head = [l for l in lines if l.startswith("# ") and ":" in l]
    grid = [l.replace("*", ".") for l in lines if l and not (l.startswith("# ") and ":" in l)]
    if more_ink:
        head = [("# ink: %d" % (int(l.split(":")[1]) + 1)) if l.startswith("# ink:") else l for l in head]
    found = []
    for r, row in enumerate(grid):
        for c, ch in enumerate(row):
            if ch != ".":
                continue
            g = list(grid)
            g[r] = row[:c] + "*" + row[c + 1:]
            with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False, encoding="utf-8") as f:
                f.write("\n".join(head + g) + "\n")
                tmp = f.name
            try:
                res = solver.solve(tmp)
            except Exception as e:  # noqa: BLE001
                res = {"error": str(e)}
            os.unlink(tmp)
            if res.get("drop_extra"):
                found.append((c, r, res["drop_why"], res["drop_par"], res["drop_len"], res["shortest"]))
    name = os.path.basename(path)[:-4]
    print(name, "par", res.get("par_solver"), "kuerzeste", res.get("shortest"),
          "|", " ".join(f"({c},{r}):{why[0]}{p}/L{l}" for c, r, why, p, l, s in found) or "-", flush=True)
