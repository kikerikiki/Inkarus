"""Baut die Streifen des Skins „Gefaltete Hoffnung“ (Origami) aus den fertigen Blättern der Regie (Lauf N14, B2).

Genau wie make_katze_anim.py (Lauf N6), nur ohne Rand: Die Origami-Blätter (skin_origami/IDLE.png ...) haben dasselbe
Raster wie die 512er Inky-Blätter bei halber Auflösung (Zelle 256 x 256, kein Versatz). Das Spiel zeichnet Inky aus den
96er Streifen von make_player_anim.py: gleiche Zellen, gleiche Ausdünnung `thin`, gleicher Maßstab (96 / 256). Ein
Origami-Bild liegt damit im 96er Maß genau dort, wo Inkys Bild liegt (Fußlinie, Mittelpunkt, Größe). Gemessen: Umriss
und Fußzeile weichen um höchstens 0,7 px ab (der Origami-Umriss ist dicker); der Test n14_b_view_test misst es im Spiel.

Die Zellen, die gebaut werden, kommen aus den Archiv-Blättern von Inky (nichtleere Zellen); das Werkzeug bricht ab,
wenn die Origami-Blätter andere nichtleere Zellen haben.

Echo-Streifen (echo_spawn, echo_dry, echo_dissolve; meta.json, Schlüssel `echo`): wie bei der Katze ist die Figur das
erste Bild von IDLE. Die Lachen (Entstehen Bild 1 und 2, Zerfließen Bild 5 bis 8) sind die der Echo-Streifen von Inky,
in die Skin-Farbe getönt (wie echo_tint.gdshader die nasse Tinte färbt); dazwischen wächst und schrumpft das IDLE-Bild
vom Boden her. Nass ist das Echo in vollen Farben, trocken ist dieselbe Figur mit 70 % Sättigung (das
Trocknen sind die letzten vier Bilder von echo_spawn). Der Skin hat dafür kein Material (skins.json `farbig`).
Das Spiel braucht JUMP2 und FLIP nicht; sie werden nicht gebaut. falt_knick.png wird unverändert übernommen.

Wurf und Einsaugen (throw, suck) zeichnet danach n18b_wurf_anim.py (Lauf N18b); dieses Werkzeug schreibt meta.json ohne sie.

Aufruf (aus dem Repo-Wurzelordner):
  python tools/dev/n14_b_origami_anim.py [archiv_sprites] [skin_origami]
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None

ARCHIV = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("C:/dev/Inkarus_archiv/game/textures/sprites")
ORIGAMI = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("C:/dev/Inkarus/build/n14/auftrag/skin_origami")
OUT = Path("game/textures/player/skins/origami")
BASIS = Path("game/textures/player/anim/meta.json")
O_CELL = 512      # Zelle der Inky-Blätter
S_CELL = 256      # Zelle der Origami-Blätter
BOX = 96
SKIN_COLOR = (0x1e, 0x40, 0x50)   # `color` des Skins in skins.json (Tinte der Lachen)

# name -> (Blatt, Bilder, fps, Schleife): wie ANIMS in make_player_anim.py
ANIMS = {
    "idle": ("IDLE", 10, 6, True),
    "run": ("RUN", 10, 14, True),
    "jump": ("JUMP", 8, 20, False),
    "fall": ("FALL", 8, 14, True),
    "land": ("LAND", 6, 20, False),
    "death": ("DEATH", 8, 16, False),
}


def nonempty_cells(path: Path, cell: int) -> list[tuple[int, int]]:
    img = Image.open(path)
    img.load()
    a = np.asarray(img.convert("RGBA"))[:, :, 3]
    out = []
    for r in range(a.shape[0] // cell):
        for c in range(a.shape[1] // cell):
            if a[r * cell:(r + 1) * cell, c * cell:(c + 1) * cell].max() > 8:
                out.append((r, c))
    return out


def thin(frames: list, count: int) -> list:
    if len(frames) <= count:
        return frames
    idx = [round(i * (len(frames) - 1) / (count - 1)) for i in range(count)]
    return [frames[i] for i in idx]


def squash(cell: Image.Image, sx: float, sy: float) -> Image.Image:
    """Die Zelle um den Fußpunkt (Mitte, Fußlinie) in x und y gestreckt."""
    w, h = max(1, round(BOX * sx)), max(1, round(BOX * sy))
    big = cell.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (BOX, BOX), (0, 0, 0, 0))
    out.alpha_composite(big, (round(BOX / 2 - BOX / 2 * sx), round(BOX - BOX * sy)))
    return out


DRY_SAT = 0.7


def dried(img: Image.Image) -> Image.Image:
    """Das trockene Echo (Lauf N15 A7): dieselbe Figur, nur etwas blasser, Sättigung 70 % (HSV), sonst unverändert."""
    a = np.array(img.convert("RGBA")).astype(float)
    # HSV-Sättigung mal 0,7: jeder Kanal rückt um 30 % an den hellsten heran (Farbton und Helligkeit V bleiben).
    top = a[..., :3].max(axis=-1, keepdims=True)
    a[..., :3] = np.clip(top - (top - a[..., :3]) * DRY_SAT, 0, 255)
    return Image.fromarray(a.astype("uint8"), "RGBA")


def mixed(a: Image.Image, b: Image.Image, t: float) -> Image.Image:
    return Image.blend(a.convert("RGBA"), b.convert("RGBA"), t)


def tinted_puddle(img: Image.Image) -> Image.Image:
    """Eine Lache von Inky in der Skin-Farbe: dunkel -> Skin-Farbe, hell bleibt hell (wie ink_tint / echo_tint)."""
    a = np.array(img.convert("RGBA")).astype(float)
    lum = (a[..., :3] @ np.array([0.299, 0.587, 0.114]) / 255.0)[..., None]
    ink = np.array(SKIN_COLOR, dtype=float)
    a[..., :3] = ink + (255.0 - ink) * lum
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"), "RGBA")


def save_strip(frames: list, path: Path) -> None:
    strip = Image.new("RGBA", (BOX * len(frames), BOX), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * BOX, 0))
    strip.save(path, optimize=True)


def echo_strips(base_meta: dict, idle_first: Image.Image) -> dict:
    spawn_src = Image.open("game/textures/player/anim/echo_spawn.png").convert("RGBA")
    dissolve_src = Image.open("game/textures/player/anim/echo_dissolve.png").convert("RGBA")

    def puddle(strip: Image.Image, i: int) -> Image.Image:
        return tinted_puddle(strip.crop((i * BOX, 0, (i + 1) * BOX, BOX)))

    full = idle_first
    dry = dried(full)
    # Wie bei Inky: Bild 8 bis 11 des Auswackelns trocknen, Bild 11 = das trockene Echo; das Zerfließen beginnt trocken.
    spawn = ([puddle(spawn_src, 0), puddle(spawn_src, 1), squash(full, 1.15, 0.55), squash(full, 0.94, 1.12)] + [full] * 4
             + [mixed(full, dry, t) for t in (0.25, 0.5, 0.75, 1.0)])
    dry_strip = [dry]
    dissolve = [dry, mixed(dry, full, 0.45), squash(full, 1.07, 0.85), squash(full, 1.15, 0.55)] + [puddle(dissolve_src, i) for i in range(4, 8)]
    info = {}
    for name, frames in (("echo_spawn", spawn), ("echo_dry", dry_strip), ("echo_dissolve", dissolve)):
        save_strip(frames, OUT / f"{name}.png")
        b = base_meta["anims"][name]
        info[name] = {"frames": len(frames), "fps": b["fps"], "loop": b["loop"]}
        print(name, len(frames), "Bilder")
    return info


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    base = json.loads(BASIS.read_text())
    meta = {"frame_w": base["frame_w"], "frame_h": base["frame_h"], "char_h": base["char_h"], "anims": {}}
    for name, (sheet, count, fps, loop) in ANIMS.items():
        cells = nonempty_cells(ARCHIV / f"{sheet}.png", O_CELL)
        if cells != nonempty_cells(ORIGAMI / f"{sheet}.png", S_CELL):
            sys.exit(f"{sheet}: Die Origami-Blätter haben andere nichtleere Zellen als die Blätter von Inky")
        cells = thin(cells, count)
        oimg = Image.open(ORIGAMI / f"{sheet}.png").convert("RGBA")
        frames = []
        for (r, c) in cells:
            cell = oimg.crop((c * S_CELL, r * S_CELL, (c + 1) * S_CELL, (r + 1) * S_CELL))
            frames.append(cell.resize((BOX, BOX), Image.LANCZOS))
        save_strip(frames, OUT / f"{name}.png")
        meta["anims"][name] = {"frames": len(cells), "fps": fps, "loop": loop}
        print(name, len(cells), "Bilder")
    idle_first = Image.open(OUT / "idle.png").convert("RGBA").crop((0, 0, BOX, BOX))
    meta["echo"] = echo_strips(base, idle_first)
    (OUT / "meta.json").write_text(json.dumps(meta, indent=1))
    shutil.copyfile(ORIGAMI / "falt_knick.png", OUT / "falt_knick.png")
    total = sum(p.stat().st_size for p in OUT.glob("*.png"))
    print("ok ->", OUT, total, "Bytes (png)")


if __name__ == "__main__":
    main()
