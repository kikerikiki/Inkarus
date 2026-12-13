"""Lauf S1, Strang 3: Brustanker von Inky in jedem Bild jeder Animation (Skin Brief:
Briefmarke und Siegel sitzen auf der Brust und folgen dem Körper).
Ergebnis: game/data/inky_brust.json  {anim: [[x, y, drehung] | null, ...]}
in Bildpixeln des 96er-Bilds, Blick nach rechts, Index = Bild im Quellstreifen.
Messung je Bild: Auge (data/inky_eye.json) und Schwerpunkt des Körpers (nur der
Teil der Figur im Umkreis von 40 px ums Auge, damit das Geschoss in throw/suck nicht
zählt). Körperachse u = Auge - Schwerpunkt. Brust = Schwerpunkt - 0,2 * u, ein Stück
vorwärts (zur Blickseite, senkrecht zur Achse). Drehung = Winkel der Achse gegen die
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
FORWARD = 3.0   # Pixel zur Blickseite
UP = -0.2       # Anteil der Strecke Schwerpunkt -> Auge (negativ: unter dem Schwerpunkt)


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


com0, u0 = axis("idle", 0)
a0 = math.atan2(u0[0], -u0[1])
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
        n = u / max(np.linalg.norm(u), 1e-6)
        right = np.array([-n[1], n[0]]) * -1.0   # rechts der Achse (y nach unten)
        right = np.array([-n[1], n[0]])
        p = com + u * UP + right * FORWARD
        rot = math.atan2(u[0], -u[1]) - a0
        frames.append([round(float(p[0]), 1), round(float(p[1]), 1), round(rot, 3)])
    out[an] = frames
with open("game/data/inky_brust.json", "w") as fh:
    json.dump(out, fh, separators=(",", ":"))
print("geschrieben:", sum(len(v) for v in out.values()), "Bilder,",
      sum(1 for v in out.values() for x in v if x is None), "ohne Anker")
