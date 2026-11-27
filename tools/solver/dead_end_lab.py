#!/usr/bin/env python3
"""Zeigt Beispiele fuer Sackgassen-Zustaende eines Raums (rooms_lib.dead_ends):
wohin man sich festspielen kann. Aufruf: python tools/solver/dead_end_lab.py <raum.txt> [n]"""
import os
import sys
from collections import deque

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import solver  # noqa: E402


def main() -> int:
    path = sys.argv[1]
    limit = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    d = solver.parse(open(path, encoding="utf-8").read(), "x")
    budget = d.ink + sum(row.count("i") for row in d.lines)
    start = solver.start_state(d)
    index = {solver.key_of(start): 0}
    states = [start]
    preds = [[]]
    wins = set()
    q = deque([start])
    while q:
        cur = q.popleft()
        ci = index[solver.key_of(cur)]
        for _a, nxt in solver.successors(d, cur, budget):
            if nxt[11]:
                if solver.goal_main(d, nxt):
                    wins.add(ci)
                continue
            k = solver.key_of(nxt)
            if k not in index:
                index[k] = len(states)
                states.append(nxt)
                preds.append([])
                q.append(nxt)
            preds[index[k]].append(ci)
    good = set(wins)
    stack = list(wins)
    while stack:
        i = stack.pop()
        for p in preds[i]:
            if p not in good:
                good.add(p)
                stack.append(p)
    bad = [i for i in range(len(states)) if i not in good]
    print(f"{len(states)} Zustaende, {len(bad)} Sackgassen")
    for i in bad[:limit]:
        s = states[i]
        print(f"  Player {s[0]} Statuen {sorted(s[1])} gefuellt {sorted(s[3])} "
              f"Bloecke {sorted(s[4])} used {sorted(s[6])} spent {s[9]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
