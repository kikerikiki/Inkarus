"""Lauf N18: Kontaktbögen und Zahlen zu den Aufnahmen von n18_folgen_shot.gd.
Aufruf: python tools/dev/n18_bogen.py <ordner mit png> <zielordner> [folge ...]
Je Bild einer Folge drei Zeilen: erste 10 (a), letzte 10 des Films (y), 10 danach (z). Die Zahlen: Abstand (0 bis 255) der
ersten Bilder zum letzten Filmbild und größter Sprung zwischen Nachbarn in jeder Zeile."""
import collections, glob, os, re, sys
import numpy as np
from PIL import Image, ImageDraw
quelle, ziel = sys.argv[1:3]
folgen = sys.argv[3:] or ["titel", "intro", "welt1", "welt2", "welt3", "welt4", "finale", "abspann"]
os.makedirs(ziel, exist_ok=True)
klein = lambda p: np.asarray(Image.open(p).convert("RGB").resize((90, 160), Image.BOX)).astype(float)
ab = lambda a, b: float(np.abs(a - b).mean())
for f in folgen:
    G = collections.OrderedDict()
    for p in sorted(glob.glob(os.path.join(quelle, f + "_*.png"))):
        m = re.match(re.escape(f) + r"_(.+)_([ayz])(\d\d)\.png", os.path.basename(p))
        G.setdefault(m[1], {}).setdefault(m[2], []).append(p)
    if not G:
        continue
    w0, h0 = Image.open(next(iter(next(iter(G.values())).values()))[0]).size
    H, L = 192, 150
    B = round(H * w0 / h0)
    zeilen = [(k, z, G[k][z]) for k in G for z in "ayz" if z in G[k]]
    bogen = Image.new("RGB", (L + 10 * (B + 4), len(zeilen) * (H + 4)), "white")
    d = ImageDraw.Draw(bogen)
    for r, (k, z, ps) in enumerate(zeilen):
        d.text((6, r * (H + 4) + 80), "%s %s\n%s" % (f, k, {"a": "erste 10", "y": "letzte 10", "z": "danach"}[z]), fill="black")
        for c, p in enumerate(ps):
            bogen.paste(Image.open(p).convert("RGB").resize((B, H), Image.BOX), (L + c * (B + 4), r * (H + 4)))
    bogen.save(os.path.join(ziel, f + ".png"))
    for k in G:
        a = [klein(p) for p in G[k].get("a", [])]; y = [klein(p) for p in G[k].get("y", [])]; e = [klein(p) for p in G[k].get("z", [])]
        spr = lambda s: max([ab(s[i], s[i + 1]) for i in range(len(s) - 1)] or [0])
        t = "%-8s %-12s" % (f, k)
        if a and y:
            t += " Anfang gegen Endbild min %5.1f" % min(ab(x, y[-1]) for x in a)
        t += "  Sprung erste %4.1f" % spr(a)
        if y and e:
            t += "  letzte %4.1f  Übergang %4.1f  danach %4.1f" % (spr(y), ab(y[-1], e[0]), spr(e))
        print(t)
