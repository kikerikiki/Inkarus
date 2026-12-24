#!/usr/bin/env python3
"""Lauf N16, Strang a: Pixelvergleich zweier Bilderordner von n16_a_shot.gd (gleiche Dateinamen).
  python tools/dev/n16_a_vergleich.py <vorher> <nachher> [<bilder-ordner fuer nebeneinander.jpg>]
Je Bild: Anteil der Bildpunkte mit Abweichung > 8/255 in einem Kanal, groesste Abweichung, Umriss."""
import os, sys
from PIL import Image, ImageChops, ImageDraw
a, b = sys.argv[1], sys.argv[2]
side = sys.argv[3] if len(sys.argv) > 3 else None
for name in sorted(os.listdir(a)):
    if not os.path.exists(os.path.join(b, name)):
        print(name, 'FEHLT im zweiten Ordner'); continue
    x = Image.open(os.path.join(a, name)).convert('RGB'); y = Image.open(os.path.join(b, name)).convert('RGB')
    if x.size != y.size:
        print(name, 'GROESSE', x.size, y.size); continue
    r, g, bl = ImageChops.difference(x, y).split()
    m = ImageChops.lighter(ImageChops.lighter(r, g), bl)
    h = m.histogram()
    px = x.size[0] * x.size[1]
    over = sum(h[9:])
    top = max(i for i, n in enumerate(h) if n)
    box = m.point(lambda v: 255 if v > 8 else 0).getbbox()
    print(f'{name:36s} {100.0 * over / px:7.3f} %  max {top:3d}  {box or ""}')
    if side:
        os.makedirs(side, exist_ok=True)
        w, hh = x.size
        im = Image.new('RGB', (1080 * 2 // 2 + 6, hh // 2), (255, 0, 255))
        im.paste(x.resize((w // 2, hh // 2), Image.LANCZOS), (0, 0))
        im.paste(y.resize((w // 2, hh // 2), Image.LANCZOS), (w // 2 + 6, 0))
        im.save(os.path.join(side, 'vorher_nachher_' + name[:-4] + '.jpg'), quality=88)
