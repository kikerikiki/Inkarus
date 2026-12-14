"""Lauf T7, B2: Schrittlänge im Laufstreifen `run`.

Misst an den Pixeln des Streifens, wie weit der Fuß in einem Laufzyklus relativ zum
Körper reist: vom vordersten bis zum hintersten Fußpunkt (untere 7 Pixelzeilen jedes
Bildes). Ein Zyklus hat zwei Schritte, also ist die Schrittlänge je Zyklus das Doppelte.
Gegen diese Strecke wird in t7_tempo_view_test.gd der Weg verglichen, den Inky in der
Zeit eines Zyklus zurücklegt (ist er gleich, rutscht kein Fuß).
  python tools/dev/t7_fuesse.py
"""
import json
import sys
from PIL import Image
import numpy as np

base = "game/textures/player/anim/"
meta = json.load(open(base + "meta.json", encoding="utf-8"))
info = meta["anims"]["run"]
n, fps, w = info["frames"], info["fps"], meta["frame_w"]
im = np.array(Image.open(base + "run.png").convert("RGBA"))
lo, hi = 999, -1
for i in range(n):
    f = im[:, i * w:(i + 1) * w, 3] > 128
    ys = np.nonzero(f)[0]
    bottom = ys.max()
    xs = np.nonzero(f[bottom - 6:bottom + 1].any(axis=0))[0]
    lo, hi = min(lo, xs.min()), max(hi, xs.max())
step = hi - lo
cycle_px = 2 * step
print(f"Bilder {n}, {fps} fps, Zyklus {n / fps:.3f} s")
print(f"Fuß reist {lo}..{hi} = {step} px je Schritt, {cycle_px} px je Zyklus (Streifen-Pixel)")
print(f"Szene: {cycle_px * 72 * 0.8 / meta['char_h']:.1f} px je Zyklus (Zelle 72 px)")
