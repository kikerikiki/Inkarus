"""Lauf T6, B2: Lage von Inkys Auge in jedem Bild jeder Animation.
Das Auge ist die helle, runde Scheibe in der Kapuze. Gesucht wird sie je Bild in
game/textures/player/anim (alle Skins haben dieselben Posen). Ergebnis:
game/data/inky_eye.json  {anim: [[x, y, r] | null, ...]}  in Bildpixeln (96 x 96,
Blick nach rechts). null = Auge nicht zu sehen (z. B. Tod, am Boden).
Mit --sheet <png> ein Kontrollbild mit den gefundenen Punkten.
Aufruf aus dem Repo-Wurzelordner: python tools/dev/make_inky_eye.py [--sheet x.png]
"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = "game/textures/player/anim/"
meta = json.load(open(ROOT + "meta.json"))
FW = meta["frame_w"]
out = {}
sheet_rows = []
for name in ["idle", "run", "jump", "fall", "land", "death", "throw", "suck"]:
    info = meta["anims"][name]
    im = Image.open(ROOT + name + ".png").convert("RGBA")
    a = np.array(im).astype(float)
    lum = (a[..., 0] * .299 + a[..., 1] * .587 + a[..., 2] * .114) / 255.0
    solid = a[..., 3] > 200
    frames = []
    row = im.copy()
    d = ImageDraw.Draw(row)
    for i in range(info["frames"]):
        ys0, xs0 = np.nonzero(solid[:, i * FW:(i + 1) * FW])
        best = None
        # Auge: im oberen Teil der Figur; die Scheibe ist je nach Pose heller oder matter
        for thr in (0.42, 0.30, 0.22):
            bright = solid & (lum > thr)
            sub = bright[:, i * FW:(i + 1) * FW]
            lab, n = ndimage.label(sub)
            score = 0
            for k in range(1, n + 1):
                ys, xs = np.nonzero(lab == k)
                area = len(xs)
                if area < 12:
                    continue
                w = xs.max() - xs.min() + 1
                h = ys.max() - ys.min() + 1
                round_ = min(w, h) / max(w, h)
                fill = area / (w * h)
                s = area * round_ * fill
                top = len(ys0) and ys.mean() < ys0.min() + 0.55 * (ys0.max() - ys0.min())
                if round_ > 0.6 and fill > 0.62 and top and s > score:
                    score = s
                    best = [round(float(xs.mean()), 1), round(float(ys.mean()), 1),
                            round(float((w + h) / 4), 1)]
            if best:
                break
        frames.append(best)
    # Lücken: das Bild davor (sonst das danach) übernehmen; am Boden liegend
    # (death ab Bild 4) und im Bruchstück (land 0) bleibt das Auge verborgen.
    hidden = set()
    if name == "death":
        hidden = {4, 5, 6, 7}
    if name == "land":
        hidden = {0}
    for i in hidden:
        frames[i] = None
    if name == "land":
        frames[1] = [52.5, 47.0, 4.0]   # Aufschlag, Auge matt: von Hand gemessen
    if name == "fall":
        # Im Fall ist das Auge nur eine halbe Scheibe (Lid): von Hand gemessen,
        # in allen acht Bildern an derselben Stelle.
        frames = [[51.0, 35.0, 4.0] for _ in frames]
    for i in range(len(frames)):
        if frames[i] is None and i not in hidden:
            near = [frames[j] for j in list(range(i - 1, -1, -1)) + list(range(i + 1, len(frames)))
                    if frames[j] is not None and j not in hidden]
            frames[i] = near[0] if near else None
    for i, best in enumerate(frames):
        if best:
            x = i * FW + best[0]
            d.ellipse([x - 2, best[1] - 2, x + 2, best[1] + 2], outline=(255, 0, 0, 255))
    miss = [i for i, f in enumerate(frames) if f is None]
    print(name, "fehlt in", miss)
    out[name] = frames
    sheet_rows.append(row)
json.dump(out, open("game/data/inky_eye.json", "w"), separators=(",", ":"))
if "--sheet" in sys.argv:
    p = sys.argv[sys.argv.index("--sheet") + 1]
    W = max(r.width for r in sheet_rows)
    H = sum(r.height for r in sheet_rows)
    s = Image.new("RGBA", (W, H), (255, 255, 255, 255))
    y = 0
    for r in sheet_rows:
        s.paste(r, (0, y), r)
        y += r.height
    s.resize((W * 2, H * 2), Image.NEAREST).save(p)
