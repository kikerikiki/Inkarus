"""Inky fuer den Titelscreen: DIESELBEN Bilder wie im Spiel, nur groesser.

Auf dem Titel steht Inky rund 820 Design-Pixel hoch. Die Strips des Spiels
(game/textures/player/anim, 96 px) waeren dort neun- bis zehnfach vergroessert
und unscharf. Dieses Skript schneidet aus denselben Quellsheets dieselben
Bilder mit derselben Ausduennung und derselben gemeinsamen Box wie
make_player_anim.py, rechnet sie aber auf 384 px statt 96 px herunter, und nur
fuer die Animationen, die der Titel braucht (idle, jump, fall, land).

Ziel: game/textures/title/inky/<name>.png + meta.json (gleiches Format).
Aufruf (Quellsheets liegen im Archiv neben dem Repo):
  python tools/dev/make_title_inky.py [../Inkarus_archiv/game/textures/sprites]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import make_player_anim as base  # noqa: E402

FACTOR = 4
WANTED = ["idle", "jump", "fall", "land"]
OUT = Path("game/textures/title/inky")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    per_anim = {}
    for name, (src, max_frames, _fps, _loop) in base.ANIMS.items():
        per_anim[name] = base.thin(base.cut_frames(base.SRC / src), max_frames)
    cell = base.CELL
    x0, y0, x1, y1 = cell, cell, 0, 0
    for frames in per_anim.values():
        for f in frames:
            ys, xs = np.nonzero(f[:, :, 3] > 8)
            x0, y0 = min(x0, int(xs.min())), min(y0, int(ys.min()))
            x1, y1 = max(x1, int(xs.max()) + 1), max(y1, int(ys.max()) + 1)
    target_h = base.TARGET_H * FACTOR
    scale = target_h / (y1 - y0)
    fw, fh = max(1, round((x1 - x0) * scale)), target_h
    iy0, iy1 = cell, 0
    for f in per_anim["idle"]:
        ys, _xs = np.nonzero(f[:, :, 3] > 8)
        iy0, iy1 = min(iy0, int(ys.min())), max(iy1, int(ys.max()) + 1)
    char_h = round((iy1 - iy0) * scale)
    meta = {}
    for name in WANTED:
        frames = per_anim[name]
        strip = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            crop = Image.fromarray(f[y0:y1, x0:x1], "RGBA").resize((fw, fh), Image.LANCZOS)
            strip.alpha_composite(crop, (i * fw, 0))
        strip.save(OUT / f"{name}.png")
        _src, _max, fps, loop = base.ANIMS[name]
        meta[name] = {"frames": len(frames), "fps": fps, "loop": loop}
    (OUT / "meta.json").write_text(json.dumps(
        {"frame_w": fw, "frame_h": fh, "char_h": char_h, "anims": meta}, indent=1))
    print(f"frame {fw}x{fh}, char_h {char_h} ->", OUT)


if __name__ == "__main__":
    main()
