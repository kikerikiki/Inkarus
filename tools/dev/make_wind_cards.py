"""Lauf E, 4: Die Erklärkarten zum Wind zeigen Windwellen statt Pfeilen.

Liest die Kartenbilder aus dem Stand vor Lauf E (git, REV), nimmt die drei
grauen Wellenpfeile heraus (Papier von daneben eingesetzt) und setzt an ihre
Stelle je eine Windwelle (Streifen windwelle.png, Bild 4), für wind_links
gespiegelt. Schreibt game/textures/notes/wind*.png.

    python tools/dev/make_wind_cards.py
"""
import io
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
REV = "7c9908e"
CARDS = {"wind": 1, "wind_rechts": 1, "wind_links": -1}
WAVE_FRAME = 3
WAVE_SCALE = 0.85


def load_rev(rel: str) -> Image.Image:
    data = subprocess.run(["git", "show", f"{REV}:{rel}"], cwd=ROOT, check=True,
                          capture_output=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def arrow_mask(im: Image.Image) -> list:
    """Graue Pfeilpixel im oberen Bereich (über Inky und den Wurfbögen)."""
    w, h = im.size
    flat = Image.new("RGBA", im.size, (255, 255, 255, 255))
    flat.alpha_composite(im)
    px = flat.load()
    out = []
    for y in range(10, 140):
        for x in range(60, w - 20):
            r, g, b, a = px[x, y]
            if a > 0 and max(r, g, b) - min(r, g, b) < 14 and 70 < (r + g + b) / 3 < 190:
                out.append((x, y))
    return out


def components(points: list) -> list:
    todo = set(points)
    comps = []
    while todo:
        start = todo.pop()
        stack = [start]
        comp = [start]
        while stack:
            x, y = stack.pop()
            for dx in (-2, -1, 0, 1, 2):
                for dy in (-2, -1, 0, 1, 2):
                    q = (x + dx, y + dy)
                    if q in todo:
                        todo.remove(q)
                        stack.append(q)
                        comp.append(q)
        if len(comp) > 40:
            comps.append(comp)
    return comps


def main() -> int:
    wave_strip = Image.open(ROOT / "game/textures/objects/windwelle.png").convert("RGBA")
    wave = wave_strip.crop((WAVE_FRAME * 144, 0, WAVE_FRAME * 144 + 144, 144))
    wave = wave.crop(wave.getbbox())
    if WAVE_SCALE != 1.0:
        wave = wave.resize((round(wave.width * WAVE_SCALE), round(wave.height * WAVE_SCALE)),
                           Image.LANCZOS)
    for name, direction in CARDS.items():
        rel = f"game/textures/notes/{name}.png"
        im = load_rev(rel)
        pts = arrow_mask(im)
        comps = components(pts)
        x0 = min(p[0] for p in pts) - 6
        x1 = max(p[0] for p in pts) + 6
        span = x1 - x0 + 4
        # Maske etwas weiten, dann Papier von links oder rechts daneben einsetzen
        mask = set()
        for x, y in pts:
            for dx in range(-4, 5):
                for dy in range(-4, 5):
                    mask.add((x + dx, y + dy))
        src = im.copy()
        dst = im.load()
        sp = src.load()
        for x, y in mask:
            sx = x - span if x - span >= 24 else x + span
            if sx >= im.width - 24:
                sx = x - span // 2
            dst[x, y] = sp[sx, y]
        tile = wave if direction > 0 else wave.transpose(Image.FLIP_LEFT_RIGHT)
        for comp in comps:
            cx = (min(p[0] for p in comp) + max(p[0] for p in comp)) // 2
            cy = (min(p[1] for p in comp) + max(p[1] for p in comp)) // 2
            im.alpha_composite(tile, (cx - tile.width // 2, cy - tile.height // 2))
        im.save(ROOT / rel)
        print(name, "Pfeile:", len(comps))
    return 0


if __name__ == "__main__":
    sys.exit(main())
