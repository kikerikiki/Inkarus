#!/usr/bin/env python3
"""Lauf N5, Strang M: Randfarben der Karte von Welt 5 (textures/map/w5_karte.webp).
Ist die Karte höher als das Bild, geht oben der Himmel in seiner Farbe weiter und unten das
Wasser. Dafür ein kleines Bild (64 x 4): Zeilen 0 und 1 = oberer Rand, Zeilen 2 und 3 = unterer
Rand, je Mittel der äußersten 8 Zeilen, in der Breite geglättet (kein Korn, keine Streifen).
  python tools/dev/n5_karte_rand.py"""
import os
import numpy as np
from PIL import Image, ImageFilter
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
im = Image.open(os.path.join(R, "game/textures/map/w5_karte.webp")).convert("RGB")
a = np.asarray(im).astype(np.float32)
def profile(rows):
    p = rows.mean(axis=0)                                     # 1080 x 3
    p = np.asarray(Image.fromarray(np.clip(p[None, :, :].repeat(8, 0), 0, 255).astype(np.uint8))
                   .filter(ImageFilter.GaussianBlur(30)))[0]
    idx = np.linspace(0, p.shape[0] - 1, 64).astype(int)
    return p[idx]
top = profile(a[:8])
bot = profile(a[-8:])
out = np.stack([top, top, bot, bot]).astype(np.uint8)
Image.fromarray(out).save(os.path.join(R, "game/textures/map/w5_karte_rand.png"))
print("oben", top.mean(axis=0).round(1), "unten", bot.mean(axis=0).round(1))
