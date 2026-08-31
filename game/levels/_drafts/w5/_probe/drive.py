#!/usr/bin/env python3
"""Mini-Treiber: wendet eine Aktionsfolge auf ein Level an und druckt Zustand."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "..", "tools", "solver"))
import solver

def show(d, st):
    (player, statues, wet, filled, blocks, boulders, used, eaters, tick, spent, dead, won) = st
    print(f"player={player} spent={spent} tick={tick} dead={dead} won={won}")
    print(f"  statues={sorted(statues)} wet={sorted(wet)} filled={sorted(filled)}")
    print(f"  blocks={sorted(blocks)} boulders={sorted(boulders)} used={sorted(used)}")

def main():
    path = sys.argv[1]
    d = solver.parse(open(path, encoding="utf-8").read(), "probe")
    if d.error:
        print("PARSE:", d.error); return
    st = solver.start_state(d)
    show(d, st)
    for spec in sys.argv[2:]:
        kind, _, rest = spec.partition(":")
        if kind == "m":
            nxt = solver.apply_move(d, st, int(rest))
        elif kind == "c":
            nxt = solver.apply_climb(d, st, int(rest))
        elif kind == "t":
            x, y = rest.split(",")
            nxt = solver.apply_throw(d, st, (int(x), int(y)))
        elif kind == "s":
            x, y = rest.split(",")
            nxt = solver.apply_suck(d, st, (int(x), int(y)))
        else:
            print("?", spec); return
        if nxt is None:
            print(f"{spec}: UNGUELTIG")
            return
        st = nxt
        print(spec)
        show(d, st)

if __name__ == "__main__":
    main()
