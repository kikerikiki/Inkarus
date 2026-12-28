"""Lauf N18b: zeichnet `throw` und `suck` für die Skins mit eigenen Streifen (Neun Leben `katze`, Gefaltete Hoffnung
`origami`) und das Geschoss `ink_shot` für Origami.

Bis N18 hatten beide Skins diese Blätter nicht; InkySprite.fill_frames zeigte stattdessen das erste Ruhebild.

Bewegung: die von Standard-Inky, Bild für Bild an textures/player/anim/throw.png und suck.png ausgemessen
(BEWEGUNG). Jedes Bild ist eine Verformung der Ruhepose mit festem Fußpunkt: Neigung (Verschiebung wächst mit der
Höhe), Stauchung und Streckung in Breite und Höhe. Gerechnet wird in der Auflösung der gelieferten Blätter
(Katze 320 x 288, Origami 256 x 256 je Bild), erst danach mit demselben Filter verkleinert wie idle.png; darum sind
die Bilder so scharf wie die Ruhepose. Erstes und letztes Bild SIND idle Bild 0, Pixel für Pixel.
Katze: der Schwanz ist eine eigene Ebene hinter dem Körper und schwingt nach (SCHWANZ).
Origami: nur die geraden Anteile der Bewegung, damit die Kanten Geraden bleiben.

Tropfen: Lage und Größe wie beim Standard (TROPFEN). Katze: schwarze Tinte mit Licht. Origami: gefaltetes Papier in den
Farben des Skins. Sein Geschoss `ink_shot` hat genau die Deckkraft des Standard-Geschosses (ArcMask plant die Flugbögen
nach dieser Form), nur die Füllung ist neu.

Aufruf (aus dem Repo-Wurzelordner):
  python tools/dev/n18b_wurf_anim.py [skin_katze] [skin_origami]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

KATZE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("C:/dev/Inkarus/build/n6/auftrag/skin_katze")
ORIGAMI = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("C:/dev/Inkarus/build/n14/auftrag/skin_origami")
SKINS = Path("game/textures/player/skins")
BASIS = Path("game/textures/player/anim")
FX, FY = 42.0, 95.5          # Fußpunkt im 96er Bild
SS = 4                       # Tropfen werden viermal größer gezeichnet und verkleinert

# Je Bild: Neigung, Neigung quadratisch, Scherung mit der Breite, Breite, Höhe, Höhe quadratisch, Kippen.
# Umkehrabbildung Ziel -> Ruhepose, mit X = (x - FX) / 50 und H = (FY - y) / 80.
BEWEGUNG = {
    "throw": [None,
              (0.099, 0.012, 0.004, -0.034, 0.040, 0.000, -0.009),
              (0.172, 0.026, 0.001, -0.059, 0.083, -0.002, -0.015),
              (0.229, 0.045, 0.006, -0.079, 0.109, 0.008, -0.015),
              (0.254, 0.050, 0.004, -0.077, 0.113, 0.001, -0.019),
              (-0.061, 0.027, -0.013, 0.009, -0.028, 0.004, -0.013),
              (-0.254, 0.016, -0.023, 0.056, -0.067, 0.008, -0.007),
              (-0.181, 0.008, -0.016, 0.028, -0.045, 0.011, 0.002),
              (-0.105, 0.014, -0.009, -0.010, -0.008, 0.025, 0.011),
              None],
    "suck": [None,
             (-0.085, 0.007, 0.003, 0.006, -0.014, 0.003, -0.007),
             (-0.156, 0.030, 0.008, 0.005, -0.030, 0.009, -0.019),
             (0.133, 0.046, 0.008, -0.098, 0.047, 0.011, -0.017),
             (0.049, 0.053, -0.001, -0.107, 0.031, 0.005, -0.017),
             (-0.073, 0.023, -0.026, 0.060, -0.057, 0.006, -0.011),
             (-0.024, 0.017, -0.004, -0.019, 0.004, 0.002, -0.010),
             None],
}
# Bild -> (Mitte x, y, Halbachse x, y, Spitze oder None), im 96er Bild
TROPFEN = {
    "throw": {1: (68.8, 56.5, 2.9, 2.9, None), 2: (70.4, 53.4, 4.9, 4.9, None), 3: (71.5, 49.8, 6.7, 6.7, None),
              4: (71.9, 47.0, 8.1, 8.1, None), 5: (75.4, 41.8, 8.6, 7.8, None), 6: (87.0, 36.7, 7.6, 6.7, (74.8, 35.5))},
    "suck": {1: (77.0, 51.8, 9.2, 6.9, (92.6, 51.2)), 2: (64.4, 54.0, 7.0, 6.3, (75.9, 53.6)), 3: (47.4, 57.2, 4.0, 4.0, None)},
}
# Schwanz der Katze in Grad (plus: die Spitze schwingt nach hinten), kommt der Bewegung einen Schritt nach
SCHWANZ = {"throw": [0, -5, -9, -11, -8, 9, 15, 9, 3, 0], "suck": [0, 5, 9, -6, -10, 4, 5, 0]}
SCHWANZ_FORM = [(50, 140), (97, 140), (97, 214), (93, 220), (92, 226), (84, 232), (50, 232)]   # in der 320er Zelle
SCHWANZ_FUSS = (90.0, 223.0)

UMRISS = (30, 64, 80)
KANTE = (62, 92, 108)
PAPIER = [(232, 221, 243), (203, 180, 215), (152, 178, 191), (138, 110, 168), (118, 98, 156), (186, 162, 204), (222, 208, 236), (168, 190, 201)]


def vor(a):
    a = np.asarray(a.convert("RGBA")).astype(float) / 255.0
    a[..., :3] *= a[..., 3:]
    return a


def zurueck(a):
    al = np.clip(a[..., 3:], 0, 1)
    rgb = np.where(al > 1e-3, a[..., :3] / np.maximum(al, 1e-3), 0)
    return Image.fromarray((np.concatenate([np.clip(rgb, 0, 1), al], -1) * 255 + 0.5).astype("uint8"), "RGBA")


def ueber(unten, oben):
    return oben + unten * (1 - oben[..., 3:])


def abtasten(a, y, x):
    out = np.stack([nd.map_coordinates(a[..., c], [y, x], order=3, mode="constant") for c in range(4)], -1)
    out[..., 3] = np.clip(out[..., 3], 0, 1)
    out[..., :3] = np.clip(out[..., :3], 0, out[..., 3:])
    return out


class Skin:
    """`k`: Pixel der Quelle je Pixel im 96er Bild; `pad`: Rand der Zelle im 96er Maß."""

    def __init__(self, name, quelle, zelle, pad, gerade):
        self.dir = SKINS / name
        self.name, self.zelle, self.pad, self.gerade = name, zelle, pad, gerade
        self.cell = 96 + 2 * pad
        self.k = zelle[0] / self.cell
        self.src = vor(Image.open(quelle).convert("RGBA").crop((0, 0) + zelle))
        self.ruhe = Image.open(self.dir / "idle.png").convert("RGBA").crop((0, 0, self.cell, self.cell))

    def px(self, x, y):
        return (x + self.pad) * self.k, (y + self.pad) * self.k

    def verformt(self, a, p):
        h, w = a.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w].astype(float)
        X = ((xx + 0.5) / self.k - self.pad - FX) / 50
        H = (FY - ((yy + 0.5) / self.k - self.pad)) / 80
        a0, a1, a2, a3, a4, a5, a6 = p
        if self.gerade:      # Papier: dieselbe Bewegung ohne krumme Anteile
            a0, a1, a2, a3, a4, a5 = a0 + 0.9 * a1, 0, 0, a3 + 0.5 * a2, a4 + 0.9 * a5, 0
            a6 = 0
        qx = FX + 50 * (X + a0 * H + a1 * H * H + a2 * X * H + a3 * X)
        qy = FY - 80 * (H + a4 * H + a5 * H * H + a6 * X * H)
        return abtasten(a, (qy + self.pad) * self.k - 0.5, (qx + self.pad) * self.k - 0.5)

    def figur(self, p, grad):
        if self.name != "katze":
            return self.verformt(self.src, p)
        m = Image.new("L", self.zelle, 0)
        ImageDraw.Draw(m).polygon(SCHWANZ_FORM, fill=255)
        m = np.asarray(m)[..., None] / 255.0
        h, w = self.src.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w].astype(float)
        g = math.radians(grad)
        dx, dy = xx - SCHWANZ_FUSS[0], yy - SCHWANZ_FUSS[1]
        schwanz = abtasten(self.src * m, SCHWANZ_FUSS[1] + dy * math.cos(g) + dx * math.sin(g),
                           SCHWANZ_FUSS[0] + dx * math.cos(g) - dy * math.sin(g))
        return self.verformt(ueber(schwanz, self.src * (1 - m)), p)

    def tropfen(self, d):
        """Eine Ebene in Quellgröße mit dem Tropfen."""
        s = self.k * SS
        w, h = self.zelle[0] * SS, self.zelle[1] * SS
        cx, cy = ((v + self.pad) * s for v in d[:2])
        rx, ry = d[2] * s, d[3] * s
        spitze = None if d[4] is None else tuple((v + self.pad) * s for v in d[4])
        lage = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        z = ImageDraw.Draw(lage)
        if self.name == "katze":
            rund = [(cx + rx * math.cos(t), cy + ry * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 73)[:-1]]
            form = huelle(rund + ([spitze] if spitze else []))
            z.polygon(form, fill=(16, 16, 22, 255))
            # Licht oben links am Rand, wie beim Standard, und ein heller Glanzpunkt wie auf dem Fell
            m = Image.new("L", (w, h), 0)
            q = ImageDraw.Draw(m)
            q.polygon([(x + 0.05 * rx, y + 0.05 * ry) for x, y in form], fill=255)
            q.polygon([(cx + (x - cx) * 0.98 + 0.13 * rx, cy + (y - cy) * 0.96 + 0.2 * ry) for x, y in form], fill=0)
            innen = Image.new("L", (w, h), 0)
            ImageDraw.Draw(innen).polygon([(cx + (x - cx) * 0.9, cy + (y - cy) * 0.9) for x, y in form], fill=255)
            m = Image.fromarray(np.minimum(np.asarray(m), np.asarray(innen)))
            lage.paste((92, 92, 100, 255), (0, 0), m)
            if d[3] > 4.5:
                z.ellipse((cx - 0.5 * rx, cy - 0.5 * ry, cx - 0.16 * rx, cy - 0.24 * ry), fill=(176, 176, 180, 255))
        else:
            n = 5 if d[3] < 3.5 else 7
            ecken = [(cx + rx * math.cos(t), cy + ry * math.sin(t)) for t in [0.35 + 2 * math.pi * i / n for i in range(n)]]
            falten(z, huelle(ecken + ([spitze] if spitze else [])), (cx - 0.12 * rx, cy - 0.16 * ry), s, d[3])
        return vor(lage.resize(self.zelle, Image.BOX))

    def bild(self, anim, i):
        p = BEWEGUNG[anim][i]
        if p is None:
            return self.ruhe.copy()
        a = self.figur(p, SCHWANZ[anim][i])
        d = TROPFEN[anim].get(i)
        if d:
            a = ueber(a, self.tropfen(d))
        w = self.cell
        klein = zurueck(a).resize((w, round(self.zelle[1] / self.k)), Image.LANCZOS)
        out = Image.new("RGBA", (w, w), (0, 0, 0, 0))
        out.paste(klein, (0, 0))
        return out

    def bauen(self):
        meta = json.loads((self.dir / "meta.json").read_text(encoding="utf-8"))
        basis = json.loads((BASIS / "meta.json").read_text(encoding="utf-8"))["anims"]
        for anim, schritte in BEWEGUNG.items():
            assert len(schritte) == basis[anim]["frames"]
            speichern([self.bild(anim, i) for i in range(len(schritte))], self.dir / f"{anim}.png")
            meta["anims"][anim] = dict(basis[anim])
        if self.name == "origami":
            geschoss(self.dir / "ink_shot.png")
            meta["echo"]["ink_shot"] = dict(basis["ink_shot"])
        (self.dir / "meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8", newline="\n")


def huelle(pts):
    """Konvexe Hülle (Andrew)."""
    pts = sorted(set(pts))

    def halb(ps):
        h = []
        for p in ps:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(p)
        return h[:-1]
    return halb(pts) + halb(pts[::-1])


def falten(z, ecken, mitte, s, r, umriss=True, farben=None):
    """Fächer aus Papierfacetten: Farbe nach der Richtung, das Licht kommt von oben links wie bei der Figur."""
    n = len(ecken)
    for i in range(n):
        a, b = ecken[i], ecken[(i + 1) % n]
        w = math.atan2((a[1] + b[1]) / 2 - mitte[1], (a[0] + b[0]) / 2 - mitte[0])
        f = PAPIER[[1, 0, 6, 7, 2, 5, 3, 4][int((w + math.pi) / (2 * math.pi) * 8 + 0.5) % 8]]
        z.polygon([a, b, mitte], fill=(PAPIER[farben[i]] if farben else f) + (255,))
    if r > 3.5:
        for e in ecken:
            z.line([e, mitte], fill=KANTE + (255,), width=max(1, round(0.5 * s)))
    if umriss:
        b = max(1, round((0.8 if r < 3.5 else 1.1) * s))
        z.line(ecken + ecken[:2], fill=UMRISS + (255,), width=b, joint="curve")


def geschoss(ziel):
    """ink_shot aus Papier: Deckkraft Pixel für Pixel vom Standard, Füllung gefaltet, Rand dunkel."""
    std = Image.open(BASIS / "ink_shot.png").convert("RGBA")
    bilder, s = [], 8
    for i in range(std.width // 96):
        al = np.asarray(std.crop((i * 96, 0, i * 96 + 96, 96)))[..., 3]
        ys, xs = np.nonzero(al > 127)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        ry = (y1 - y0) / 2
        cx, cy = (x1 - ry) * s, (y0 + ry) * s
        lage = Image.new("RGBA", (96 * s, 96 * s), UMRISS + (255,))
        # In jedem Bild dieselben Ecken in derselben Folge: Spitze, dann im Uhrzeigersinn oben herum. So wechselt keine
        # Facette die Farbe, während das Geschoss fliegt.
        ecken = [(x0 * s, cy)] + [(cx + ry * s * 1.12 * math.cos(t), cy + ry * s * 1.12 * math.sin(t))
                                  for t in np.radians([-112, -58, -10, 38, 84, 124])]
        falten(ImageDraw.Draw(lage), ecken, (cx - 0.12 * ry * s, cy - 0.16 * ry * s), s * 2, ry, umriss=False,
               farben=[0, 6, 7, 2, 5, 3, 1])
        # dunkler Rand entlang der wirklichen Form (im Spiel ist das Geschoss halb so groß wie im Streifen)
        gross = np.asarray(Image.fromarray(al).resize((96 * s, 96 * s), Image.BICUBIC)) > 127
        tief = nd.distance_transform_edt(gross) / s
        a = np.asarray(lage).copy()
        a[tief < 2.2] = UMRISS + (255,)
        rgb = np.asarray(Image.fromarray(a, "RGBA").resize((96, 96), Image.BOX)).copy()
        rgb[..., 3] = al
        rgb[al == 0] = 0
        bilder.append(Image.fromarray(rgb, "RGBA"))
    speichern(bilder, ziel)


def speichern(bilder, ziel):
    w, h = bilder[0].size
    b = Image.new("RGBA", (w * len(bilder), h), (0, 0, 0, 0))
    for i, f in enumerate(bilder):
        b.paste(f, (i * w, 0))
    b.save(ziel, optimize=True)
    print(ziel, b.size, ziel.stat().st_size, "Byte")


if __name__ == "__main__":
    Skin("katze", KATZE / "IDLE.png", (320, 288), 12, False).bauen()
    Skin("origami", ORIGAMI / "IDLE.png", (256, 256), 0, True).bauen()
