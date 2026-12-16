#!/usr/bin/env python3
"""Lauf N5, Strang M: macht aus dem Weltbild von Welt 2 (w2_1_hinten.jpg) eine kleine Maske der
vorhandenen Brandlöcher (dunkle Stellen): game/textures/map/w2_brandloecher.png, 161 x 350,
8 Bit, 255 = Loch. MapBurn rechnet damit, von wo aus es brennt.
  python tools/dev/n5_loecher.py"""
import os
import numpy as np
from PIL import Image
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
im = Image.open(os.path.join(R, "game/textures/worlds/w2_1_hinten.jpg")).convert("L")
a = (np.asarray(im).astype(float) < 75).astype(np.uint8) * 255
m = Image.fromarray(a).resize((161, 350), Image.BOX)
m.save(os.path.join(R, "game/textures/map/w2_brandloecher.png"))
print("Löcher:", round(float((np.asarray(m) > 127).mean()) * 100, 1), "% der Fläche")
