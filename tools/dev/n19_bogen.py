"""Lauf N19: Kontaktboegen aus den Bildern von n19_wechsel_shot.gd: eine Zeile vor, zwei Zeilen nach dem Wechsel.
  python tools/dev/n19_bogen.py <Bilderordner> <Zielordner> <Breite je Bild> [Folge ...]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

src, ziel, b = Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3])
ziel.mkdir(parents=True, exist_ok=True)
gruppen = {}
for p in sorted(src.glob("*.png")):
    folge, name, n = p.stem.split("_")
    if len(sys.argv) > 4 and folge not in sys.argv[4:]:
        continue
    gruppen.setdefault((folge, name), {})[n] = p
for (folge, name), g in gruppen.items():
    zeilen = [[k for k in sorted(g) if k[0] == "a"], [k for k in sorted(g) if k[0] == "b"][:10], [k for k in sorted(g) if k[0] == "b"][10:]]
    zeilen = [z for z in zeilen if z]
    w, h = Image.open(next(iter(g.values()))).size
    hh = round(h * b / w)
    blatt = Image.new("RGB", (10 * (b + 4) + 4, len(zeilen) * (hh + 18) + 4), "white")
    d = ImageDraw.Draw(blatt)
    for y, z in enumerate(zeilen):
        for x, k in enumerate(z):
            o = (4 + x * (b + 4), 4 + y * (hh + 18))
            blatt.paste(Image.open(g[k]).convert("RGB").resize((b, hh), Image.LANCZOS), (o[0], o[1] + 14))
            i = int(k[1:])
            d.text(o, f"-{len(z) - i}" if k[0] == "a" else f"+{i}", fill="black")
    blatt.save(ziel / f"{folge}_{name}.jpg", quality=88)
    print(ziel / f"{folge}_{name}.jpg", blatt.size)
