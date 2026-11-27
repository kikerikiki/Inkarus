"""Rettet die Player-Animationen aus den Riesensheets (bis 9728x9728 px).

Alle Quellsheets unter game/textures/sprites/ liegen auf einem exakten
512x512-Raster (verifiziert via probe_sheets.py; Frames teils ohne Luecke,
deshalb schlaegt reine Leerzeilen-Segmentierung fehl). Vorgehen:

1. Sheet in 512er-Zellen schneiden, leere Zellen ueberspringen (row-major).
2. Frames pro Animation gleichmaessig auf eine handliche Anzahl ausduennen
   (345 Idle-Frames sind Wahnsinn, 8-12 reichen fuer 60-fps-Kosmetik).
3. Gemeinsame Bounding-Box UEBER ALLE Animationen bestimmen (ein Charakter,
   eine Basislinie -> kein Zappeln zwischen Zustaenden) und auf
   Zielhoehe 96 px herunterrechnen (Zellgroesse im Spiel: 72 px).
4. Pro Animation ein kompakter horizontaler Strip nach
   game/textures/player/anim/<name>.png plus meta.json (Framegroesse,
   Frameanzahl, fps, loop) fuer den SpriteFrames-Aufbau im Spiel.

Die Originale bleiben liegen und bleiben vom Export ausgeschlossen.
Deterministisch: gleiche Eingabe -> gleiche Ausgabe.
"""
import sys
from pathlib import Path
import json

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None  # IDLE.png ist 94 MPx — bewusst zulassen

# Die Quellsheets (IDLE.png mit 9728 x 9728 px und die anderen) liegen seit
# Runde 6 im Archiv neben dem Repo. Anderer Ort: als erstes Argument angeben.
#   python tools/dev/make_player_anim.py [../Inkarus_archiv/game/textures/sprites]
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("../Inkarus_archiv/game/textures/sprites")
OUT = Path("game/textures/player/anim")
CELL = 512
TARGET_H = 96

# name -> (quelldatei, max frames, fps, loop)
ANIMS = {
    "idle": ("IDLE.png", 10, 6, True),
    "run": ("RUN.png", 10, 14, True),
    "jump": ("JUMP.png", 8, 20, False),
    "fall": ("FALL.png", 8, 14, True),
    "land": ("LAND.png", 6, 20, False),
    "death": ("DEATH.png", 8, 16, False),
}


def cut_frames(path: Path) -> list[np.ndarray]:
    img = Image.open(path)
    img.load()
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    a = np.asarray(img)
    frames = []
    for r in range(a.shape[0] // CELL):
        for c in range(a.shape[1] // CELL):
            cell = a[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]
            if cell[:, :, 3].max() > 8:
                frames.append(cell)
    return frames


def thin(frames: list, count: int) -> list:
    if len(frames) <= count:
        return frames
    idx = [round(i * (len(frames) - 1) / (count - 1)) for i in range(count)]
    return [frames[i] for i in idx]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    per_anim: dict[str, list[np.ndarray]] = {}
    for name, (src, max_frames, _fps, _loop) in ANIMS.items():
        frames = thin(cut_frames(SRC / src), max_frames)
        if not frames:
            raise SystemExit(f"keine Frames in {src}")
        per_anim[name] = frames
        print(f"{name}: {len(frames)} Frames aus {src}")

    # Gemeinsame Bounding-Box ueber alle Frames aller Animationen
    x0, y0, x1, y1 = CELL, CELL, 0, 0
    for frames in per_anim.values():
        for f in frames:
            ys, xs = np.nonzero(f[:, :, 3] > 8)
            x0 = min(x0, int(xs.min()))
            y0 = min(y0, int(ys.min()))
            x1 = max(x1, int(xs.max()) + 1)
            y1 = max(y1, int(ys.max()) + 1)
    box_w, box_h = x1 - x0, y1 - y0
    scale = TARGET_H / box_h
    fw, fh = max(1, round(box_w * scale)), TARGET_H
    print(f"union-box {box_w}x{box_h} -> frame {fw}x{fh}")

    # Figurhoehe: die Union-Box enthaelt auch den breiten DEATH-Splatter —
    # fuer die Skalierung im Spiel zaehlt die tatsaechliche Idle-Figur
    # (C5: Inky soll rund eine volle Zellhoehe einnehmen).
    iy0, iy1 = CELL, 0
    for f in per_anim["idle"]:
        ys, _xs = np.nonzero(f[:, :, 3] > 8)
        iy0 = min(iy0, int(ys.min()))
        iy1 = max(iy1, int(ys.max()) + 1)
    char_h = round((iy1 - iy0) * scale)
    print(f"idle-figur {iy1 - iy0}px -> char_h {char_h}px im Strip")

    meta: dict[str, dict] = {}
    for name, frames in per_anim.items():
        strip = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            crop = Image.fromarray(f[y0:y1, x0:x1], "RGBA").resize((fw, fh), Image.LANCZOS)
            strip.alpha_composite(crop, (i * fw, 0))
        strip.save(OUT / f"{name}.png")
        _src, _max, fps, loop = ANIMS[name]
        meta[name] = {"frames": len(frames), "fps": fps, "loop": loop}
    (OUT / "meta.json").write_text(json.dumps(
        {"frame_w": fw, "frame_h": fh, "char_h": char_h, "anims": meta}, indent=1))
    print("ok ->", OUT)


if __name__ == "__main__":
    main()
