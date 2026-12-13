"""Lauf S1: Kapuzenspitze und Fußpunkt von Inky in jedem Bild jeder Animation
(für Effekte der Skins, SkinFx.hood_tip / foot_point).
Gemessen an game/textures/player/anim (alle Skins haben dieselben Posen).
Ergebnis: game/data/inky_anker.json  {anim: [[spitze_x, spitze_y, fuss_x, fuss_y] | null, ...]}
in Bildpixeln des 96er-Bilds, Blick nach rechts, Index = Bild im Quellstreifen.
Spitze = höchster Punkt der Figur (Mitte der obersten Zeilen), Fuß = unterste Kante
(Mitte der untersten Zeilen). null = Bild leer.
Aufruf aus dem Repo-Wurzelordner: python tools/dev/make_inky_anchor.py
"""
import json

import numpy as np
from PIL import Image

ROOT = "game/textures/player/anim/"
meta = json.load(open(ROOT + "meta.json"))
FW = meta["frame_w"]
out = {}
for name, info in meta["anims"].items():
    a = np.array(Image.open(ROOT + name + ".png").convert("RGBA"))[..., 3] > 128
    frames = []
    for i in range(info["frames"]):
        f = a[:, i * FW:(i + 1) * FW]
        ys, xs = np.nonzero(f)
        if len(xs) == 0:
            frames.append(None)
            continue
        top = ys.min()
        bot = ys.max()
        tx = xs[ys <= top + 1].mean()
        fx = xs[ys >= bot - 3].mean()
        frames.append([round(float(tx), 1), float(top), round(float(fx), 1), float(bot)])
    out[name] = frames
with open("game/data/inky_anker.json", "w") as fh:
    json.dump(out, fh, separators=(",", ":"))
print("geschrieben:", sum(len(v) for v in out.values()), "Bilder")
