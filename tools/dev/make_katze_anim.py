"""Baut die Streifen des Skins „Neun Leben“ (Katze) aus den fertigen Blättern der Regie (Lauf N6).

Die Katzenblätter (skin_katze/IDLE.png ...) haben dasselbe Raster wie die 512er Inky-Blätter, aber halbe
Auflösung und eine größere Zelle: 320 x 288 je Bild, das 256er Inky-Bild liegt darin bei (32, 32). Das Spiel
zeichnet Inky aus den 96er Streifen von make_player_anim.py. Hier gilt dieselbe Auswahl (gleiche Zellen, gleiche
Ausdünnung `thin`, dieselbe Zelle als Box: die Union-Box aller Animationen ist die ganze 512er Zelle) und
derselbe Maßstab (96 / 512). Eine Katzenzelle deckt damit im 96er Maß x -12 .. 108 und y -12 .. 96 ab: Der
Streifen hat 120 x 120 je Bild, das ursprüngliche 96er Bild liegt darin bei (12, 12), also in der Mitte.
Mittelpunkt, Fußlinie und Maßstab bleiben damit die von Inky (meta.json: frame_w/frame_h/char_h = 96/96/81,
dazu `cell_w`/`cell_h` = 120/120 und `pad` = 12).

Echo-Streifen (echo_spawn, echo_dry, echo_dissolve; meta.json, Schlüssel `echo`): Die Figur ist das erste Bild von
IDLE. Die Lachen (Entstehen Bild 1 und 2, Zerfließen Bild 5 bis 8) sind die der Echo-Streifen von Inky (reine Lachen,
keine Figur); dazwischen wächst und schrumpft das IDLE-Bild vom Boden her (Stauchen und Strecken), alles andere ist
das IDLE-Bild; das Trocknen färbt das Spiel (echo_tint). Nichts ist neu gezeichnet.

Quelle der Auswahl: die Archiv-Blätter (Standard ../Inkarus_archiv/game/textures/sprites), Katze:
build/n6/auftrag/skin_katze.
Wurf und Einsaugen (throw, suck) zeichnet danach n18b_wurf_anim.py (Lauf N18b); dieses Werkzeug schreibt meta.json ohne sie.
Aufruf:
  python tools/dev/make_katze_anim.py [archiv_sprites] [katze_blaetter]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None

ARCHIV = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("../Inkarus_archiv/game/textures/sprites")
KATZE = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("../Inkarus/build/n6/auftrag/skin_katze")
OUT = Path("game/textures/player/skins/katze")
BASIS = Path("game/textures/player/anim/meta.json")
O_CELL = 512
K_W, K_H = 320, 288
BOX = 96            # logisches Bild (96er Maß)
PAD = 12            # 32 Pixel der Katzenzelle bei halber Auflösung = 12 im 96er Maß
CELL = BOX + 2 * PAD

# name -> (Blatt, Bilder, fps, Schleife): wie ANIMS in make_player_anim.py
ANIMS = {
    "idle": ("IDLE", 10, 6, True),
    "run": ("RUN", 10, 14, True),
    "jump": ("JUMP", 8, 20, False),
    "fall": ("FALL", 8, 14, True),
    "land": ("LAND", 6, 20, False),
    "death": ("DEATH", 8, 16, False),
}


def nonempty_cells(path: Path) -> list[tuple[int, int]]:
    img = Image.open(path)
    img.load()
    a = np.asarray(img.convert("RGBA"))[:, :, 3]
    out = []
    for r in range(a.shape[0] // O_CELL):
        for c in range(a.shape[1] // O_CELL):
            if a[r * O_CELL:(r + 1) * O_CELL, c * O_CELL:(c + 1) * O_CELL].max() > 8:
                out.append((r, c))
    return out


def thin(frames: list, count: int) -> list:
    if len(frames) <= count:
        return frames
    idx = [round(i * (len(frames) - 1) / (count - 1)) for i in range(count)]
    return [frames[i] for i in idx]


def pad_cell(img: Image.Image) -> Image.Image:
    """Ein 96er Bild von Inky in eine Zelle mit Rand (BOX liegt bei PAD, PAD)."""
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    out.alpha_composite(img, (PAD, PAD))
    return out


def squash(cell: Image.Image, sx: float, sy: float) -> Image.Image:
    """Die Zelle um den Fußpunkt (Mitte, Fußlinie) in x und y gestreckt."""
    w, h = max(1, round(CELL * sx)), max(1, round(CELL * sy))
    big = cell.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    out.alpha_composite(big, (round(CELL / 2 - CELL / 2 * sx), round((PAD + BOX) - (PAD + BOX) * sy)))
    return out


def greyed(img: Image.Image) -> Image.Image:
    """Das trockene Echo des Originals ist grau gebacken (Helligkeit um 134, Lichter bleiben hell); der Farbton kommt später aus dem Material."""
    a = np.array(img.convert("RGBA")).astype(float)
    lum = a[..., :3] @ np.array([0.299, 0.587, 0.114])
    new = np.minimum(250.0, 134.0 + (lum - 21.0) * 0.9)
    new = np.clip(new, 60.0, 250.0)
    a[..., :3] = new[..., None]
    return Image.fromarray(a.astype("uint8"), "RGBA")


def mixed(a: Image.Image, b: Image.Image, t: float) -> Image.Image:
    return Image.blend(a.convert("RGBA"), b.convert("RGBA"), t)


def echo_strips(base_meta: dict, idle_first: Image.Image) -> dict:
    spawn_src = Image.open("game/textures/player/anim/echo_spawn.png").convert("RGBA")
    dissolve_src = Image.open("game/textures/player/anim/echo_dissolve.png").convert("RGBA")

    def orig(strip: Image.Image, i: int) -> Image.Image:
        return pad_cell(strip.crop((i * BOX, 0, (i + 1) * BOX, BOX)))

    full = idle_first
    grey = greyed(full)
    # Wie beim Original: Bild 8 bis 11 des Auswackelns trocknen von dunkel zu grau, Bild 11 = das trockene Echo,
    # das Zerfließen beginnt grau und wird dunkel (Bild 0 grau, 1 halb).
    spawn = ([orig(spawn_src, 0), orig(spawn_src, 1), squash(full, 1.15, 0.55), squash(full, 0.94, 1.12)] + [full] * 4
             + [mixed(full, grey, t) for t in (0.25, 0.5, 0.75, 1.0)])
    dry = [grey]
    dissolve = [grey, mixed(grey, full, 0.45), squash(full, 1.07, 0.85), squash(full, 1.15, 0.55)] + [orig(dissolve_src, i) for i in range(4, 8)]
    info = {}
    for name, frames in (("echo_spawn", spawn), ("echo_dry", dry), ("echo_dissolve", dissolve)):
        strip = Image.new("RGBA", (CELL * len(frames), CELL), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.alpha_composite(f, (i * CELL, 0))
        strip.save(OUT / f"{name}.png", optimize=True)
        b = base_meta["anims"][name]
        info[name] = {"frames": len(frames), "fps": b["fps"], "loop": b["loop"]}
        print(name, len(frames), "Bilder")
    return info


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    base = json.loads(BASIS.read_text())
    meta = {"frame_w": base["frame_w"], "frame_h": base["frame_h"], "char_h": base["char_h"],
            "cell_w": CELL, "cell_h": CELL, "pad": PAD, "anims": {}}
    for name, (sheet, count, fps, loop) in ANIMS.items():
        cells = thin(nonempty_cells(ARCHIV / f"{sheet}.png"), count)
        kimg = Image.open(KATZE / f"{sheet}.png").convert("RGBA")
        strip = Image.new("RGBA", (CELL * len(cells), CELL), (0, 0, 0, 0))
        for i, (r, c) in enumerate(cells):
            cell = kimg.crop((c * K_W, r * K_H, (c + 1) * K_W, (r + 1) * K_H))
            # 320 x 288 -> 120 x 108: eine Katzenzelle deckt x -12..108, y -12..96 des 96er Maßes ab
            small = cell.resize((CELL, CELL - PAD), Image.LANCZOS)
            strip.alpha_composite(small, (i * CELL, 0))
        strip.save(OUT / f"{name}.png", optimize=True)
        meta["anims"][name] = {"frames": len(cells), "fps": fps, "loop": loop}
        print(name, len(cells), "Bilder", strip.size)
    idle_first = Image.open(OUT / "idle.png").convert("RGBA").crop((0, 0, CELL, CELL))
    meta["echo"] = echo_strips(base, idle_first)
    (OUT / "meta.json").write_text(json.dumps(meta, indent=1))
    print("ok ->", OUT)


if __name__ == "__main__":
    main()
