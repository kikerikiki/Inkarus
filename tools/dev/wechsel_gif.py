"""Lauf T7, B5: Bilder der Messung (NNN.png + zeiten.txt) zu einem GIF in echtem Tempo.
   python tools/dev/wechsel_gif.py <Ordner> <aus.gif> [Breite=240] [Farben=64] [max_fps=25]"""
import sys, glob, os
from PIL import Image
d = sys.argv[1]
w = int(sys.argv[3]) if len(sys.argv) > 3 else 240
cols = int(sys.argv[4]) if len(sys.argv) > 4 else 64
fps = float(sys.argv[5]) if len(sys.argv) > 5 else 25.0
files = sorted(glob.glob(d + "/[0-9][0-9][0-9].png"))
times = [float(t) for t in open(d + "/zeiten.txt").read().split()]
keep, last = [], -1e9
for f, t in zip(files, times):
    if t - last >= 1000.0 / fps - 1:
        keep.append((f, t)); last = t
ims, durs = [], []
for i, (f, t) in enumerate(keep):
    im = Image.open(f).convert("RGB")
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    ims.append(im.quantize(cols, dither=Image.Dither.NONE))
    nxt = keep[i + 1][1] if i + 1 < len(keep) else t + 200
    durs.append(max(20, int(round((nxt - t) / 10.0)) * 10))
durs[-1] = 700
ims[0].save(sys.argv[2], save_all=True, append_images=ims[1:], duration=durs, loop=0, optimize=True)
print(len(ims), "Bilder", os.path.getsize(sys.argv[2]) // 1024, "KB")
