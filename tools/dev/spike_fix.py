"""Sucht fuer einen Raum die kleinste Versetzung der Dornen, die ihn wieder
loesbar macht (Runde 6, Regie zu Phase 1: Dornen toeten immer).
Aufruf: python tools/dev/spike_fix.py <raum-id> [max_treffer] [--boden]
--boden: nur Dornen, die auf festem Boden stehen"""
import itertools, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "solver"))
import solver

rid = sys.argv[1]
top = int(sys.argv[2]) if len(sys.argv) > 2 and sys.argv[2].isdigit() else 8
path = os.path.join(os.path.dirname(__file__), "..", "..", "game", "levels", "rooms", rid + ".txt")
lines = open(path, encoding="utf-8").read().splitlines()
n_head = sum(1 for l in lines if l.startswith("# "))
head, grid = lines[:n_head], [list(l) for l in lines[n_head:]]
par = int([l for l in head if l.startswith("# par:")][0].split(":")[1])
ink = int([l for l in head if l.startswith("# ink:")][0].split(":")[1])
spikes = [(x, y) for y, row in enumerate(grid) for x, c in enumerate(row) if c == "^"]
free = [(x, y) for y, row in enumerate(grid) for x, c in enumerate(row) if c == "."]
out = []
for combo in itertools.combinations(free + spikes, len(spikes)):
    if set(combo) == set(spikes):
        continue
    if "--wand" in sys.argv and any(all(grid[y + dy][x + dx] != "#" for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) for (x, y) in combo):
        continue
    if "--boden" in sys.argv and any(grid[y + 1][x] != "#" for (x, y) in combo):
        continue
    g = [row[:] for row in grid]
    for (x, y) in spikes:
        g[y][x] = "."
    for (x, y) in combo:
        g[y][x] = "^"
    text = "\n".join(head + ["".join(r) for r in g]) + "\n"
    d = solver.parse(text, rid)
    best, dist, _n = solver.bfs(d, par)
    if best is None or not (4 <= best <= 12):
        continue
    if par > 0 and solver.bfs(d, par - 1, collect=False)[0] is not None:
        continue
    # Wie oft liegt der Tod durch Dornen einen Zug entfernt?
    seen, todo, bite = {solver.key_of(solver.start_state(d))}, [solver.start_state(d)], 0
    while todo:
        s = todo.pop()
        for a, nx in solver.all_actions(d, s):
            if nx[10]:
                bite += a[0] in ("m", "c") and nx[9] <= ink
                continue
            k = solver.key_of(nx)
            if k not in seen and nx[9] <= ink:
                seen.add(k); todo.append(nx)
    moved = len(set(spikes) - set(combo))
    out.append((moved, -bite, best, text))
out.sort(key=lambda t: t[:3])
print(f"{rid}: {len(out)} loesbare Varianten")
for moved, bite, best, text in out[:top]:
    print(f"--- versetzt {moved}, Dornentod-Zuege {-bite}, Laenge {best}")
    print("\n".join(text.splitlines()[n_head:]))
