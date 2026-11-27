"""Doku-Screenshots als JPG (Qualitaet 80), laengste Seite hoechstens 1280 px
(Kontaktboegen unter rooms/ behalten ihre Groesse).
Aufruf: python tools/dev/shrink_shots.py"""
import glob, os
from PIL import Image

root = os.path.join(os.path.dirname(__file__), "..", "..", "docs", "screenshots")
before = after = n = 0
for f in glob.glob(os.path.join(root, "**", "*.png"), recursive=True):
    before += os.path.getsize(f)
    im = Image.open(f).convert("RGB")
    w, h = im.size
    is_sheet = os.sep + "rooms" in f
    if max(w, h) > 1280 and not is_sheet:
        k = 1280 / max(w, h)
        im = im.resize((int(w * k), int(h * k)), Image.LANCZOS)
    out = f[:-4] + ".jpg"
    im.save(out, "JPEG", quality=80, optimize=True)
    after += os.path.getsize(out)
    os.remove(f)
    n += 1
print(n, "Bilder", round(before / 1e6, 1), "MB ->", round(after / 1e6, 1), "MB")
