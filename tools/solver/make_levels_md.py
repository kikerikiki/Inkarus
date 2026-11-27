#!/usr/bin/env python3
"""Erzeugt docs/LEVELS.md aus den Manifesten und Solver-Kennzahlen: pro Level
die Ideenzeilen der Raeume, par, Laenge und der Tropfen-Raum.

Aufruf: python tools/solver/make_levels_md.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels  # noqa: E402
import rooms_lib  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "LEVELS.md")
WORLDS = {1: "Notizbuch", 2: "Wüste", 3: "Schreibtisch"}
TYPES = {"normal": "", "boss": " (Abschlusslevel)", "bonus": " (Bonuslevel)"}


def main() -> int:
    manifests = levels.all_manifests()
    lines = [
        "# Level-Katalog",
        "",
        "Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den",
        "Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`",
        "(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.",
        "",
    ]
    total_rooms = 0
    world = None
    for m in manifests:
        if m.world != world:
            world = m.world
            count = sum(len(x.room_ids) for x in manifests if x.world == world)
            lines += [f"## Welt {world} — {WORLDS.get(world, '')}", "",
                      f"{sum(1 for x in manifests if x.world == world)} Level, {count} Räume.", ""]
        lines.append(f"### {m.id} — {m.name}{TYPES.get(m.type, '')}")
        lines.append("")
        lines.append("| Raum | Idee | par | Länge | Mechaniken |")
        lines.append("|---|---|---|---|---|")
        drop_room = "-"
        secret_room = None
        for i, path in enumerate(m.room_paths()):
            r = rooms_lib.room_metrics(path)
            text = open(path, encoding="utf-8").read()
            mech = ", ".join(sorted(rooms_lib.technique_set(text, r))) or "Kern"
            lines.append(f"| {i + 1} | {m.ideas[i]} | {r['par_solver']} | {r['shortest']} | {mech} |")
            if r["has_drop"]:
                drop_room = (f"Raum {i + 1} (kostet "
                             + (f"{r['drop_par'] - r['par_solver']} Echo mehr"
                                if r["drop_par"] > r["par_solver"]
                                else f"{r['drop_len'] - r['shortest']} Aktionen mehr") + ")")
            if r["has_secret"]:
                secret_room = i + 1
            total_rooms += 1
        lines.append("")
        lines.append(f"Tropfen: {drop_room}."
                     + (f" Geheimer Ausgang: Raum {secret_room}." if secret_room else ""))
        lines.append("")
    rooms_lib.save_cache()
    lines.insert(5, f"Stand: {len(manifests)} Level, {total_rooms} Räume.")
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"{len(manifests)} Level, {total_rooms} Raeume -> {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
