#!/usr/bin/env python3
"""Lauf N12, Strang B1: zeichnet den Radiergummi von Welt 1 im Stil von N7 neu.

Ein rosa Block mit blauer Banderole, Rand in `dunkel` der Welt 1 (aus game/data/n7_stil.json),
gemalte Flaechen mit leicht wackliger Kante und etwas Koernung, 192 x 192 wie die anderen Elementbilder
(die Zelle ist das mittlere Feld 128 x 128, der Block steht auf deren Unterkante).
Ausgabe: game/textures/n7/elemente/welt1/radiergummi.png (das alte Bild liegt in
game/textures/_archive/n12_radiergummi_alt.png).

    python tools/dev/n12_radiergummi.py
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "game", "textures", "n7", "elemente", "welt1", "radiergummi.png")
STIL = os.path.join(ROOT, "game", "data", "n7_stil.json")

N = 192
SS = 4
ROSA = np.array([236, 148, 162], np.float32)
ROSA_HELL = np.array([248, 190, 196], np.float32)
ROSA_DUNKEL = np.array([208, 118, 138], np.float32)
BLAU = np.array([92, 120, 196], np.float32)
BLAU_HELL = np.array([132, 156, 222], np.float32)
BLAU_DUNKEL = np.array([64, 88, 160], np.float32)
PAPIER = np.array([246, 240, 226], np.float32)


def dunkel() -> np.ndarray:
    with open(STIL, encoding="utf-8") as f:
        h = json.load(f)["welten"]["1"]["dunkel"].lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def noise(shape, sigma, seed):
    rng = np.random.default_rng(seed)
    n = ndi.gaussian_filter(rng.standard_normal(shape), sigma)
    return n / (np.abs(n).max() + 1e-6)


def rounded_box(w, h, x0, y0, x1, y1, r):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    dx = np.maximum(np.abs(xx - cx) - hx, 0)
    dy = np.maximum(np.abs(yy - cy) - hy, 0)
    return np.sqrt(dx * dx + dy * dy) - r   # < 0 innen


def main() -> None:
    W = N * SS
    k = SS
    wob = noise((W, W), 5 * k, 1) * 1.5 * k + noise((W, W), 1.5 * k, 2) * 0.5 * k
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)

    # Block: 112 x 62, steht auf der Unterkante der Zelle (y = 160), leicht kantig-rund
    bx0, bx1, by0, by1 = 40 * k, 152 * k, 98 * k, 160 * k
    sd = rounded_box(W, W, bx0, by0, bx1, by1, 7 * k) + wob
    body = sd < 0
    # Banderole: Band quer ueber die Mitte, ragt oben und unten ueber den Block hinaus nicht heraus
    sx0, sx1 = 78 * k, 114 * k
    band = body & (xx + wob * 0.6 > sx0) & (xx + wob * 0.6 < sx1)

    grain = noise((W, W), 0.9 * k, 3) * 0.5 + noise((W, W), 3 * k, 4) * 0.5
    col = np.zeros((W, W, 3), np.float32)
    # Rosa Flaeche mit Licht oben links, Schatten unten
    t = np.clip((yy - by0) / (by1 - by0), 0, 1)[..., None]
    base = ROSA * (1 - t * 0.55) + ROSA_DUNKEL * (t * 0.55)
    light = np.clip(1 - np.hypot((xx - bx0) / (bx1 - bx0), (yy - by0) / (by1 - by0)) * 1.6, 0, 1)[..., None]
    base = base * (1 - light * 0.45) + ROSA_HELL * (light * 0.45)
    col[:] = base
    # Blaue Banderole
    tb = np.clip((yy - by0) / (by1 - by0), 0, 1)[..., None]
    bb = BLAU * (1 - tb * 0.5) + BLAU_DUNKEL * (tb * 0.5)
    bb = bb * (1 - light * 0.4) + BLAU_HELL * (light * 0.4)
    col[band] = bb[band]
    # helle Kante der Banderole (Papierstreifen) und dunkle Naht
    edge_l = band & (xx + wob * 0.6 < sx0 + 3.2 * k)
    edge_r = band & (xx + wob * 0.6 > sx1 - 3.2 * k)
    col[edge_l | edge_r] = col[edge_l | edge_r] * 0.55 + PAPIER * 0.45
    # Korn
    col += grain[..., None] * 9.0
    # Rand: dunkel, ca. 3,4 px breit, Breite schwankt leicht
    rim_w = (3.4 + noise((W, W), 3 * k, 5) * 0.9) * k
    rim = body & (sd > -rim_w)
    rim |= band & (np.abs(xx + wob * 0.6 - sx0) < 1.2 * k) | band & (np.abs(xx + wob * 0.6 - sx1) < 1.2 * k)
    d = dunkel()
    col[rim] = col[rim] * 0.12 + d * 0.88
    # Schatten auf dem Boden (weich, ohne Rand)
    sh = np.exp(-(((xx - 98 * k) / (62 * k)) ** 2 + ((yy - 161 * k) / (4.5 * k)) ** 2))
    alpha = np.maximum(body.astype(np.float32), 0)
    alpha = ndi.gaussian_filter(alpha, 0.5 * k)
    shadow = np.clip(sh * 0.22 * (1 - alpha), 0, 1)
    rgb = col * alpha[..., None] + d * shadow[..., None] * (1 - alpha[..., None])
    a = np.clip(alpha + shadow, 0, 1)
    rgb = rgb / np.maximum(a[..., None], 1e-4)
    out = np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8)
    img = Image.fromarray(out, "RGBA").resize((N, N), Image.LANCZOS)
    img.save(OUT)
    print("geschrieben:", OUT, os.path.getsize(OUT), "Byte")


if __name__ == "__main__":
    main()
