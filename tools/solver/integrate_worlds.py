#!/usr/bin/env python3
"""Integration der Welt-Bauer-Ergebnisse (Runde 3, D7):

1. Verschiebt die bisherigen Runde-2-Level (game/levels/w*_*.txt) nach
   game/levels/_rejected/runde2/ (Begruendungszeile wird eingefuegt).
2. Kopiert alle _drafts/w<N>/final/w<N>_XX.txt nach game/levels/.
3. Verschiebt alle _drafts/w<N>/_rejected/* nach game/levels/_rejected/.
4. Baut docs/LEVELS.md aus den ideen.md-Dateien der Welten.

Aufruf: python tools/solver/integrate_worlds.py [--dry]
"""

from __future__ import annotations

import glob
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
DRAFTS = os.path.join(LEVELS, "_drafts")
REJECTED = os.path.join(LEVELS, "_rejected")


def main() -> int:
    dry = "--dry" in sys.argv
    os.makedirs(os.path.join(REJECTED, "runde2"), exist_ok=True)

    # 1. Alt-Level parken
    for path in sorted(glob.glob(os.path.join(LEVELS, "w*_*.txt"))):
        name = os.path.basename(path)
        target = os.path.join(REJECTED, "runde2", name)
        print(f"park {name} -> _rejected/runde2/")
        if not dry:
            text = open(path, encoding="utf-8").read()
            with open(target, "w", encoding="utf-8", newline="\n") as f:
                f.write("# verworfen: Runde-2-Bestand — von der Runde-3-"
                        "Weltordnung (5 Welten, neues Mechanik-Set) abgeloest\n"
                        + text)
            os.remove(path)

    # 2./3. Finals + Rejects einsammeln
    missing = []
    ideas_parts = []
    for world in (1, 2, 3, 4, 5):
        final_dir = os.path.join(DRAFTS, f"w{world}", "final")
        finals = sorted(glob.glob(os.path.join(final_dir, f"w{world}_*.txt")))
        if len(finals) != 20:
            missing.append(f"Welt {world}: {len(finals)}/20 Finals")
        for path in finals:
            name = os.path.basename(path)
            print(f"final {name}")
            if not dry:
                shutil.copyfile(path, os.path.join(LEVELS, name))
        rej_dir = os.path.join(DRAFTS, f"w{world}", "_rejected")
        for path in sorted(glob.glob(os.path.join(rej_dir, "*.txt"))):
            name = f"w{world}_" + os.path.basename(path)
            if not dry:
                shutil.copyfile(path, os.path.join(REJECTED, name))
        ideen = os.path.join(DRAFTS, f"w{world}", "ideen.md")
        if os.path.exists(ideen):
            ideas_parts.append((world, open(ideen, encoding="utf-8").read()))
        else:
            missing.append(f"Welt {world}: ideen.md fehlt")

    # 4. LEVELS.md
    if not dry and ideas_parts:
        with open(os.path.join(ROOT, "docs", "LEVELS.md"), "w",
                  encoding="utf-8", newline="\n") as f:
            f.write("# Level-Katalog — Runde 3 (5 Welten, 100 Level)\n\n"
                    "Format je Zeile: `id | die EINE Idee | Mechaniken | "
                    "Kennzahlen [| Mindfuck: kontraintuitive Handlung]`.\n"
                    "Erzwungen durch tools/solver/check_variety.py "
                    "(keine doppelte Idee pro Welt) und check_curve.py.\n")
            world_names = {1: "Notizbuch", 2: "Wüste", 3: "Schreibtisch",
                           4: "Maschine", 5: "Leuchtturm"}
            for world, text in ideas_parts:
                f.write(f"\n## Welt {world} — {world_names[world]}\n\n")
                f.write(text.strip() + "\n")

    if missing:
        print("UNVOLLSTAENDIG:")
        for m in missing:
            print("  -", m)
        return 1
    print("Integration ok.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
