"""Lauf T7: Bildfolge build/t7/t/frames/<fall>/NNN.png (30 B/s) -> GIF unter 3 MB.
  python tools/dev/t7_gif.py <fall> [<aus.gif> [Breite]]"""
import sys, glob, os
from PIL import Image
name = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else f"docs/screenshots/t7/{name}.gif"
w = int(sys.argv[3]) if len(sys.argv) > 3 else 300
dur = int(sys.argv[4]) if len(sys.argv) > 4 else 33   # ms je Bild
files = sorted(glob.glob(f"build/t7/t/frames/{name}/*.png"))
stride = int(sys.argv[5]) if len(sys.argv) > 5 else 1   # jedes n-te Bild
ims = []
for f in files[::stride]:
    im = Image.open(f).convert("RGB")
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    ims.append(im.quantize(96))
os.makedirs(os.path.dirname(out), exist_ok=True)
ims[0].save(out, save_all=True, append_images=ims[1:], duration=dur, loop=0, optimize=True)
print(len(ims), "Bilder,", os.path.getsize(out) // 1024, "KB")
