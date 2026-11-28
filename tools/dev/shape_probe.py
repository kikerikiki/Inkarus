"""Formpruefung fuer Entwuerfe, bevor sie im Bauplan stehen (Runde 6, Phase 4):
G1 (Duplikat < 15 %), S2 (gleiche Form < 20 %) und S1 (Nachbarraum < 40 %)
gegen alle Raeume auf der Platte. Der Titel jedes Blocks muss mit der
Raum-ID beginnen, die der Entwurf ersetzen soll.
Aufruf: python tools/dev/shape_probe.py <datei> [nummern...]"""
import glob, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import room_bench as rb

files = sorted(glob.glob(os.path.join(rb.ROOT, "game", "levels", "rooms", "w0*.txt")))
allr = [(os.path.basename(f)[:-4], rb.rooms_lib.grid_of(open(f, encoding="utf-8").read())) for f in files]
ids = [a for a, _ in allr]
only = [int(a) for a in sys.argv[2:]]
for n, (name, head, grid) in enumerate(rb.blocks_of(sys.argv[1]), 1):
    if only and n not in only:
        continue
    rid = name.split()[0]
    print(f"[{n}] {name}: {rb.line(rb.measure(name, head, grid, n))}")
    i = ids.index(rid) if rid in ids else -1
    for k, (other, g) in enumerate(allr):
        if other == rid:
            continue
        d = rb.rooms_lib.difference(grid, g)
        if d < 0.15:
            print(f"   G1 {other} {d:.0%}")
        if other[:3] != rid[:3]:
            continue
        sd = rb.rooms_lib.silhouette_distance(grid, g)
        if i >= 0 and abs(k - i) == 1:
            if sd < 0.40:
                print(f"   S1 {other} {sd:.0%}")
        elif sd < 0.20:
            print(f"   S2 {other} {sd:.0%}")
