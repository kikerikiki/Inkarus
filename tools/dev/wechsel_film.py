import sys, glob
from PIL import Image
d, mark, out, w, cols, rate = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6])
_, name, rep, a, b = mark.split()[:5]
a, b = int(a), int(b)
step = max(1, round(60 / rate))
files = sorted(glob.glob(d + "/f*.png"))
ims = []
for i in range(max(0, a - 3), min(len(files), b + int(__import__("os").environ.get("TAIL", "6"))), step):
    im = Image.open(files[i]).convert("RGB")
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    ims.append(im.quantize(cols, dither=Image.Dither.NONE))
dur = int(1000 * step / 60)
ims[0].save(out, save_all=True, append_images=ims[1:], duration=[dur] * (len(ims) - 1) + [700], loop=0, optimize=True)
import os
print(len(ims), "Bilder", os.path.getsize(out) // 1024, "KB", "(Film-Bild", a, "bis", b, ")")
