"""Setzt in den Bauplaenen fuer jeden Raum ab Level 4 den Eintrag `trap x,y`
(Runde 6, Phase 2). Der Eintrag nennt die naheliegendste erste Aktion; der
Solver prueft, ob sie falsch ist (check_trap -> first_move_trap).

Regel fuer den Bestand (mechanisch, keine Handarbeit): Naheliegend ist der
Wurf vom Start aus, dessen Echo dem Ausgang am naechsten zu liegen kommt
(Manhattan; bei Gleichstand naeher an Inky, dann oben vor unten, links vor
rechts). Wuerfe, bei denen das Echo verloren geht, zaehlen nicht. Ist vom
Start aus kein Wurf moeglich, ist es der Schritt in Richtung Ausgang.
Raeume, die in Phase 3 und 4 neu gebaut werden, bekommen ihren Eintrag von
Hand: dort ist der Irrweg bekannt.

Aufruf: python tools/dev/set_traps.py [--dry]"""
import glob, os, re, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "solver"))
import solver


def trap_of(text, rid):
    d = solver.parse(text, rid)
    s = solver.start_state(d)
    ex = [(c, r) for r, row in enumerate(d.lines) for c, ch in enumerate(row) if ch == "E"][0]
    best = None
    for r in range(d.rows):
        for c in range(d.cols):
            out = solver.throw_outcome(d, s, (c, r))
            if out is None or out[0] == "lost":
                continue
            rest = out[1]
            key = (solver.manhattan(rest, ex), solver.manhattan((c, r), s[0]), r, c)
            if best is None or key < best[0]:
                best = (key, (c, r))
    if best is not None and d.ink > 0:
        return best[1]
    dx = 1 if ex[0] >= s[0][0] else -1
    return (s[0][0] + dx, s[0][1])


n = 0
for plan in sorted(glob.glob(os.path.join(ROOT, "game", "levels", "plans", "w0*.txt"))):
    lines = open(plan, encoding="utf-8").read().split("\n")
    lid, room = None, 0
    for i, line in enumerate(lines):
        if line.startswith("== "):
            lid, room = line[3:].split("|")[0].strip(), 0
        elif line.startswith("@ "):
            room += 1
            rid = f"{lid}_{room:02d}"
            line = re.sub(r" trap \d+,\d+", "", line)
            if int(lid[4:6]) >= 4:
                text = open(os.path.join(ROOT, "game", "levels", "rooms", rid + ".txt"), encoding="utf-8").read()
                t = trap_of(text, rid)
                line += f" trap {t[0]},{t[1]}"
                n += 1
            lines[i] = line
    if "--dry" not in sys.argv:
        open(plan, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
print(f"{n} Raeume mit trap-Eintrag")
