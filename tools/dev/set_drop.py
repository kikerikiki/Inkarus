"""Setzt den Tropfen eines Levels im Bauplan: python tools/dev/set_drop.py w02_05_02 3,1 [...]
Entfernt jeden anderen Tropfen des Levels."""
import re, sys
pairs = list(zip(sys.argv[1::2], sys.argv[2::2]))
for rid, xy in pairs:
    world, level, room = rid[1:3], rid[:6], int(rid[7:9])
    x, y = (int(v) for v in xy.split(","))
    p = f"game/levels/plans/w{world}.txt"
    lines = open(p, encoding="utf-8").read().split("\n")
    cur_level, cur_room, grid_row = None, 0, 0
    done = False
    for i, line in enumerate(lines):
        if line.startswith("== "):
            cur_level, cur_room = line[3:9], 0
        elif line.startswith("-- "):
            cur_room += 1
        elif line.startswith("@"):
            grid_row = 0
        elif cur_level == level and line.startswith("#"):
            row = line.replace("*", ".")
            if cur_room == room and grid_row == y:
                assert row[x] == ".", (rid, xy, row)
                row = row[:x] + "*" + row[x + 1:]
                done = True
            lines[i] = row
            grid_row += 1
    assert done, (rid, xy)
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    print("Tropfen", rid, xy)
