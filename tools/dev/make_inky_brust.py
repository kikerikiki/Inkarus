"""Lauf S1, Strang 3: Brustanker von Inky in jedem Bild jeder Animation (Skin Brief:
Briefmarke und Siegel sitzen auf der Brust und folgen dem Körper).
Ergebnis: game/data/inky_brust.json  {anim: [[x, y, drehung] | null, ...]}
in Bildpixeln des 96er-Bilds, Blick nach rechts, Index = Bild im Quellstreifen.
Messung je Bild: Auge (data/inky_eye.json) und Schwerpunkt des Körpers (nur der
Teil der Figur im Umkreis von 40 px ums Auge, damit das Geschoss in throw/suck nicht
zählt). Körperachse u = Auge - Schwerpunkt. Die Marke sitzt im Stand (STAMP, aus der Vorschau) fest im Körper:
ihre Lage in Achse und rechts davon (Brust, unter dem Hals) wird je Bild vom Schwerpunkt aus übernommen. Drehung = Winkel der Achse gegen die
Achse des Stands (idle, Bild 0), im Bogenmaß, positiv = im Uhrzeigersinn (y nach unten).
null = kein Auge gemessen (leeres oder beschädigtes Bild).
Aufruf aus dem Repo-Wurzelordner: python tools/dev/make_inky_brust.py
"""
import json
import math

import numpy as np
from PIL import Image

ROOT = "game/textures/player/anim/"
meta = json.load(open(ROOT + "meta.json"))
eye = json.load(open("game/data/inky_eye.json"))
FW = meta["frame_w"]
# Mitte der Briefmarke im Stand (idle, Bild 0, 96er-Bild), aus der Vorschau der Regie (brief.jpg):
# 51 px unter der Kapuzenspitze und 20 px rechts davon, Maßstab 3,3 (Figur 81 px = 267 px).
STAMP = (52.5, 66.9)


def axis(an, i):
    f = np.array(Image.open(ROOT + an + ".png").convert("RGBA"))[:, i * FW:(i + 1) * FW, 3] > 128
    e = eye.get(an, [None] * 99)[i] if i < len(eye.get(an, [])) else None
    if not f.any():
        return None
    ys, xs = np.nonzero(f)
    if e is None:
        if an != "death":
            return None
        # liegend, Auge verdeckt: Schwerpunkt des ganzen Körpers, Achse zum rechten Viertel (Kopf)
        # (Kopf liegt rechts): Achse vom Schwerpunkt zum Kopf = Mittel der rechten 25 % der Pixel
        com = np.array([xs.mean(), ys.mean()])
        right = xs >= np.percentile(xs, 75)
        return com, np.array([xs[right].mean(), ys[right].mean()]) - com
    # Geschoss in throw/suck: liegt weiter als die Kapuze vor dem Auge, zählt nicht
    near = (np.hypot(xs - e[0], ys - e[1]) < 40) & (xs < e[0] + 13)
    if near.sum() < 50:
        return None
    com = np.array([xs[near].mean(), ys[near].mean()])
    u = np.array([e[0], e[1]]) - com
    return com, u


def basis(u):
    n = u / max(np.linalg.norm(u), 1e-6)
    return n, np.array([-n[1], n[0]])       # Achse (zum Kopf), rechts davon (y nach unten)


com0, u0 = axis("idle", 0)
a0 = math.atan2(u0[0], -u0[1])
n0, r0 = basis(u0)
# Lage der Marke im Körper des Stands, in Achse und rechts: sie wandert mit Schwerpunkt und Achse.
D_UP = float(np.dot(np.array(STAMP) - com0, n0))
D_RIGHT = float(np.dot(np.array(STAMP) - com0, r0))
out = {}
for an, info in meta["anims"].items():
    frames = []
    for i in range(info["frames"]):
        r = axis(an, i) if an in eye else None
        if r is None:
            frames.append(None)
            continue
        com, u = r
        if u is None:
            prev = next((x for x in reversed(frames) if x is not None), None)
            frames.append([round(float(com[0]), 1), round(float(com[1]), 1), prev[2] if prev else 0.0])
            continue
        n, right = basis(u)
        p = com + n * D_UP + right * D_RIGHT
        # Liegt die Mitte nicht im Körper (Tod, flach am Boden), rückt sie zum Schwerpunkt, nie zum Kopf.
        body = np.array(Image.open(ROOT + an + ".png").convert("RGBA"))[:, i * FW:(i + 1) * FW, 3] > 128
        for t in np.linspace(0.0, 1.0, 11):
            q = p + (com - p) * t
            if 0 <= int(round(q[1])) < 96 and 0 <= int(round(q[0])) < 96 and body[int(round(q[1])), int(round(q[0]))]:
                p = q
                break
        rot = math.atan2(u[0], -u[1]) - a0
        frames.append([round(float(p[0]), 1), round(float(p[1]), 1), round(rot, 3)])
    out[an] = frames
with open("game/data/inky_brust.json", "w") as fh:
    json.dump(out, fh, separators=(",", ":"))
print("geschrieben:", sum(len(v) for v in out.values()), "Bilder,",
      sum(1 for v in out.values() for x in v if x is None), "ohne Anker")
