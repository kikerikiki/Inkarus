"""Werkbank fuer neue Raeume (Runde 6, Phase 3): misst Raumentwuerfe aus einer
Datei mit check_challenge, ohne sie ins Spiel zu schreiben.
Datei: Bloecke im Bauplan-Format, getrennt durch Leerzeilen:
    -- Name oder Notiz (frei)
    @ par 1 ink 1 trap 3,2        (wie im Bauplan; par wird nachgerechnet)
    #####
    ...
Aufruf: python tools/dev/pilot_lab.py <datei> [nummer]"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "solver"))
import check_challenge as cc

blocks = [b for b in open(sys.argv[1], encoding="utf-8").read().split("\n\n") if b.strip()]
only = int(sys.argv[2]) if len(sys.argv) > 2 else None
for n, b in enumerate(blocks, 1):
    if only and n != only:
        continue
    lines = [l for l in b.strip("\n").split("\n")]
    name = lines[0][3:] if lines[0].startswith("-- ") else f"Raum {n}"
    head = [l for l in lines if l.startswith("@ ")][0].split()[1:]
    grid = [l for l in lines if not l.startswith(("-- ", "@ "))]
    out, k = ["# name: lab"], 0
    while k < len(head):
        if head[k] == "wet":
            out.append("# wet: on"); k += 1
        elif head[k] == "wetlock":
            out.append("# wet: forever"); k += 1
        else:
            out.append(f"# {head[k]}: {head[k + 1]}"); k += 2
    r = cc.measure("\n".join(out + grid) + "\n", f"w09_09_{n:02d}")
    print(f"[{n}] {name}")
    if r.get("error"):
        print("    FEHLER:", r["error"], "| par", r.get("par"))
        continue
    print(f"    {r['size']} par {r['par']} ink {r['ink']} Laenge {r['length']} min {r['min_solutions']} | "
          f"Zustaende {r['states']} toedl.Schritte {r['deadly_steps']} route_danger {r['route_danger']} "
          f"Sackg. {r['dead_ends']:.2f} verloren {r['lost_ink_actions']} Falle {r['trap_kind']}")
    print(f"    {r['solution']}")
