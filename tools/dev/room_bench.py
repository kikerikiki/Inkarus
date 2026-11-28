"""Werkbank fuer Raumentwuerfe (Runde 6, Phase 4), erweitert pilot_lab:
  python tools/dev/room_bench.py <datei> [nummern...]
      misst Bloecke (Bauplan-Format, durch Leerzeilen getrennt). Beginnt der
      Titel mit einer Raum-ID (-- w01_04_02 ...), werden die Zielwerte des
      Levels fuer die Bloecke der Datei mitgeprueft.
  python tools/dev/room_bench.py --mut <datei> <nr> [palette]
      alle Varianten mit EINER geaenderten Zelle (Palette z. B. ".#~x"):
      der Solver als Suchmaschine. Auswahl von Hand und nach Aussehen."""
import os, sys, re
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import check_challenge as cc
import solver, rooms_lib

def blocks_of(path):
    out = []
    for b in open(path, encoding="utf-8").read().split("\n\n"):
        if not b.strip():
            continue
        lines = [l for l in b.strip("\n").split("\n") if not l.startswith("! ")]
        name = lines[0][3:] if lines[0].startswith("-- ") else "?"
        head = [l for l in lines if l.startswith("@ ")][0].split()[1:]
        grid = [l for l in lines if not l.startswith(("-- ", "@ "))]
        out.append((name, head, grid))
    return out

def text_of(head, grid):
    out, k = ["# name: lab"], 0
    while k < len(head):
        if head[k] == "wet":
            out.append("# wet: on"); k += 1
        elif head[k] == "hint":
            k += 3
        else:
            out.append(f"# {head[k]}: {head[k + 1]}"); k += 2
    return "\n".join(out + grid) + "\n"

def measure(name, head, grid, n):
    m = re.match(r"(w\d\d_\d\d_\d\d)", name)
    rid = m.group(1) if m else f"w09_09_{n:02d}"
    return cc.measure(text_of(head, grid), rid)

def line(r):
    if r.get("error"):
        return f"FEHLER {r['error']} par {r.get('par')}"
    return (f"{r['size']} par {r['par']} ink {r['ink']} L {r['length']} min {r['min_solutions']} | "
            f"Z {r['states']} tS {r['deadly_steps']} rd {r['route_danger']} "
            f"Sg {r['dead_ends']:.2f} verl {r['lost_ink_actions']} Falle {r['trap_kind']} H {r['heights']}")

def main():
    if sys.argv[1] == "--mut":
        bl = blocks_of(sys.argv[2]); n = int(sys.argv[3])
        pal = sys.argv[4] if len(sys.argv) > 4 else ".#"
        name, head, grid = bl[n - 1]
        base = measure(name, head, grid, n)
        print("BASIS", line(base))
        for y in range(1, len(grid) - 0):
            for x in range(1, len(grid[0]) - 1):
                for ch in pal:
                    if grid[y][x] == ch or grid[y][x] in "SE":
                        continue
                    g = [list(r) for r in grid]; g[y][x] = ch
                    g = ["".join(r) for r in g]
                    try:
                        r = measure(name, head, g, n)
                    except Exception as e:
                        continue
                    if r.get("error"):
                        continue
                    print(f"({x},{y})={ch} {line(r)}")
                    print("      ", r["solution"])
        return
    bl = blocks_of(sys.argv[1])
    only = [int(a) for a in sys.argv[2:]]
    rows = []
    for n, (name, head, grid) in enumerate(bl, 1):
        if only and n not in only:
            continue
        r = measure(name, head, grid, n)
        rows.append(r)
        print(f"[{n}] {name}\n    {line(r)}")
        if not r.get("error"):
            print(f"    {r['solution']}")
    lv = [r for r in rows if not r["id"].startswith("w09")]
    if lv:
        for lid, miss in cc.targets(lv):
            print(lid, "getroffen" if not miss else "VERFEHLT " + "; ".join(miss))

if __name__ == "__main__":
    main()
