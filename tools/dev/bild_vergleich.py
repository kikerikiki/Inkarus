"""Lauf R1, Teil C: misst, wie weit das im Spiel aus den 41 Stuecken zusammengesetzte
Bild vom fertigen Bild der Regie (neuer_morgen_fertig.png) abweicht.
  python tools/dev/bild_vergleich.py [spiel.png] [soll.png]
Standard: docs/screenshots/r1/bild5/vergleich_fertig_aus_stuecken.png gegen
docs/auftraege/r1_bild/neuer_morgen_fertig.png. Schreibt ausserdem ein Abweichungsbild.
"""
import sys, os
import numpy as np
from PIL import Image
root = os.path.join(os.path.dirname(__file__), "..", "..")
a = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "docs/screenshots/r1/bild5/vergleich_fertig_aus_stuecken.png")
b = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "docs/auftraege/r1_bild/neuer_morgen_fertig.png")
x = np.asarray(Image.open(a).convert("RGB")).astype(np.float32)
y = np.asarray(Image.open(b).convert("RGB")).astype(np.float32)
assert x.shape == y.shape, (x.shape, y.shape)
d = np.abs(x - y)
m = d.mean(axis=2)
print("Mittlere Abweichung je Kanal: %.3f von 255 (%.3f %%)" % (d.mean(), d.mean() / 2.55))
print("Mittel der Abweichung des Grauwerts: %.3f, Median %.3f, 99. Perzentil %.2f, Maximum %.0f" % (m.mean(), np.median(m), np.percentile(m, 99), m.max()))
for t in (2, 4, 8, 16, 32):
    print("Pixel mit Abweichung > %2d: %.3f %%" % (t, 100.0 * (m > t).mean()))
out = os.path.join(root, "docs/screenshots/r1/bild5/vergleich_abweichung.png")
vis = np.clip(m * 8.0, 0, 255).astype(np.uint8)   # 8-fach verstaerkt
Image.fromarray(vis).resize((645, 2200), Image.LANCZOS).save(out)
print("Abweichungsbild (8-fach verstaerkt):", out)
