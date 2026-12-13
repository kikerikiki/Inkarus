"""Bildreihe (NNN.png, 12 B/s) zu einem GIF: python tools/dev/frames_to_gif.py <Ordner> <aus.gif> [Breite]"""
import sys, glob
from PIL import Image
files = sorted(glob.glob(sys.argv[1] + "/*.png"))
w = int(sys.argv[3]) if len(sys.argv) > 3 else 360
ims = []
for f in files:
    im = Image.open(f).convert("RGB")
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    ims.append(im.quantize(128))
ims[0].save(sys.argv[2], save_all=True, append_images=ims[1:], duration=83, loop=0, optimize=True)
print(len(ims), "Bilder")
