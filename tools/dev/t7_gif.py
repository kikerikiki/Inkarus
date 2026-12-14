"""Lauf T7: Bildfolge build/t7/t/frames/<fall>/NNN.png (30 B/s) -> GIF unter 3 MB.
  python tools/dev/t7_gif.py <fall> [<aus.gif> [Breite]]"""
import sys, glob, os
from PIL import Image
name = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else f"docs/screenshots/t7/{name}.gif"
w = int(sys.argv[3]) if len(sys.argv) > 3 else 300
files = sorted(glob.glob(f"build/t7/t/frames/{name}/*.png"))
ims = []
for f in files:
    im = Image.open(f).convert("RGB")
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    ims.append(im.quantize(96))
os.makedirs(os.path.dirname(out), exist_ok=True)
ims[0].save(out, save_all=True, append_images=ims[1:], duration=33, loop=0, optimize=True)
print(len(ims), "Bilder,", os.path.getsize(out) // 1024, "KB")
