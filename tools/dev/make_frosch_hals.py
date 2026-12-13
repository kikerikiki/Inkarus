"""Lauf S1, Strang 2: Halslinie und Kopfanker des Frosch-Skins in jedem Bild jeder Animation.

Wie data/inky_eye.json (make_inky_eye.py): gemessen an game/textures/player/anim (alle Skins haben
dieselben Posen), in Pixeln des 96er-Bilds, Blick nach rechts. Ergebnis:
game/data/frosch_hals.json   {anim: [[x, y, rot, lo, hi, s, an] | null, ...]}   Index = Bild im Quellstreifen
  x, y   Halspunkt: Mitte der Halslinie (Unterkante der Kapuze), dort sitzt der Kopf
  rot    Neigung des Halses in Grad (im Uhrzeigersinn, 0 = Kopf steht senkrecht); die Halslinie steht
         senkrecht zur Kopfachse, der Kopf dreht um den Halspunkt
  lo, hi wie weit die Halslinie nach links/rechts gilt (Strecke entlang der Linie vom Halspunkt aus,
         Bildpixel): Was ausserhalb liegt (Tintenkugel beim Wurf, Umhang), bleibt stehen
  s      Groesse des Kopfes (1 = Standard, kleiner beim Saugen/Tod, wo er schrumpft)
  an     1 = Kopf zeigen, 0 = weg (Bild ohne Kopf)
null = Bild leer / beschaedigt (land 0).

Messung: Je Bild wird die Breite des Koerpers (Alpha) unterhalb des Auges verfolgt; der Hals ist die
zweite Einschnuerung (unter dem Kragen) im Fenster Auge + 16 bis 23 Zeilen, Halsmitte = Mitte des
Koerpers dort. Neigung aus der Lage des Auges zum Hals gegenueber dem ruhigen idle. Wo die Pose
verdreht ist (jump, fall, land 1-2, death) steht die Hand-Messung in HAND (Aufnahme mit --sheet).
Aufruf aus dem Repo-Wurzelordner:
  python tools/dev/make_frosch_hals.py [--sheet-dir build/frosch]
Das Kontrollbild je Animation (--sheet-dir) zeigt alle Bilder mit Halslinie (rot), Halspunkt (gruen),
Auge (blau) und dem Umriss des Kopfes (gelb).
"""
import json
import math
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = "game/textures/player/anim/"
meta = json.load(open(ROOT + "meta.json"))
FW = meta["frame_w"]
eye = json.load(open("game/data/inky_eye.json"))
ANIMS = ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]
# Kopf (frosch_kopf.png, 256 x 200): der Hals sitzt unten Mitte; ein Kopfpixel ist KOPF_S Einheiten
KOPF_ANKER = (110.5, 199.0)
KOPF_S = 0.205
KOPF_BOX = (9, 32, 243, 199)

# ruhiger Blick: Abstand Hals -> Auge im idle (wird unten aus idle gemessen)
REF = {}

# Hand-Messung: {anim: {bild: (x, y, rot, lo, hi, s, an)}}; ueberschreibt die Messung.
HAND = {}
try:
    exec(open("tools/dev/frosch_hals_hand.py").read())
except FileNotFoundError:
    pass


def masks(name):
    a = np.array(Image.open(ROOT + name + ".png").convert("RGBA"))
    return a[..., 3] > 128, a


def column_extent(f, ys, xcap=None):
    """Kleinstes und groesstes x des Koerpers in den Zeilen ys (bei xcap abgeschnitten)."""
    lo, hi = 999, -999
    for y in ys:
        if y < 0 or y >= f.shape[0]:
            continue
        row = np.nonzero(f[y, :xcap])[0]
        if len(row):
            lo = min(lo, row.min())
            hi = max(hi, row.max())
    return lo, hi


def neck_candidates(f, ex, ey):
    """Breite des Koerpers je Zeile unter dem Auge (ohne Tintenkugeln rechts vom Kopf)."""
    xmax = int(ex + 12)
    out = {}
    for y in range(int(ey) + 8, int(ey) + 26):
        row = np.nonzero(f[y, :xmax])[0] if y < f.shape[0] else []
        out[y] = (row.max() - row.min() + 1) if len(row) else 99
    return out


def argmin_offset(f, e, lo_off, hi_off):
    w = neck_candidates(f, e[0], e[1])
    best = None
    for y in w:
        if not (e[1] + lo_off <= y <= e[1] + hi_off):
            continue
        sm = np.mean([w.get(j, w[y]) for j in (y - 1, y, y + 1)])
        if best is None or sm < best[0] - 1e-6:
            best = (sm, y)
    return None if best is None else best[1] - e[1]


def build():
    out = {}
    for name in ANIMS:
        solid, a = masks(name)
        n = meta["anims"][name]["frames"]
        # Abstand Hals - Auge: Median der Einschnuerung im Fenster 16..23, dann je Bild
        # nur noch +-2,5 um den Median suchen (sonst springt der Hals zwischen zwei Einschnuerungen)
        offs = []
        for i in range(n):
            e = eye[name][i]
            if e is None or name in HAND_ANIMS:
                continue
            o = argmin_offset(solid[:, i * FW:(i + 1) * FW], e, 16, 23)
            if o is not None:
                offs.append(o)
        med = float(np.median(offs)) if offs else 20.0
        frames = []
        for i in range(n):
            if name == "land" and i == 0:
                frames.append(None)
                continue
            hand = HAND.get(name, {}).get(i)
            if hand is not None:
                frames.append([float(v) for v in hand])
                continue
            e = eye[name][i]
            f = solid[:, i * FW:(i + 1) * FW]
            if e is None:
                frames.append(None)
                continue
            if name in HAND_ANIMS:
                # Formel als Ausgangspunkt, die Hand-Tabelle ueberschreibt sie
                ny = e[1] + 21.0
                nx = e[0] - 2.5
                frames.append([round(nx, 1), round(ny, 1), 0.0, -30.0, 20.0, 1.0, 1])
                continue
            o = argmin_offset(f, e, med - 2.5, med + 2.5)
            ny = float(int(e[1]) + (o if o is not None else med))
            rows = np.nonzero(f[int(ny):int(ny) + 3, :int(e[0] + 12)].any(axis=0))[0]
            nx = (rows.min() + rows.max()) / 2.0
            # Ausdehnung der Kapuze ueber der Linie; rechts nur Kopfzeilen (die Tintenkugel
            # beim Wurf liegt tiefer), links alle Zeilen ueber dem Hals
            lo_x, _ = column_extent(f, range(0, int(ny)), int(e[0] + 14))
            _, hi_x = column_extent(f, range(0, int(e[1]) + 9), int(e[0] + 20))
            frames.append([round(float(nx), 1), ny, 0.0, round(lo_x - nx - 1.0, 1), round(hi_x - nx + 1.0, 1), 1.0, 1])
        out[name] = frames
    return out


HAND_ANIMS = {"jump", "fall", "death"}


def draw(out, sheet_dir):
    import os
    os.makedirs(sheet_dir, exist_ok=True)
    kopf = Image.open("game/textures/player/skins/frosch/frosch_kopf.png").convert("RGBA").crop((0, 0, 256, 200))
    Z = 4
    for name in ANIMS:
        im = Image.open(ROOT + name + ".png").convert("RGBA")
        n = meta["anims"][name]["frames"]
        per = 5
        rows = (n + per - 1) // per
        sheet = Image.new("RGBA", (96 * Z * per, 96 * Z * rows), (235, 230, 215, 255))
        for i in range(n):
            fr = im.crop((i * 96, 0, i * 96 + 96, 96)).resize((96 * Z, 96 * Z), Image.NEAREST)
            h = out[name][i]
            canvas = Image.new("RGBA", fr.size, (235, 230, 215, 255))
            if h is not None:
                x, y, rot, lo, hi, s, an = h
                th = math.radians(rot)
                u = (math.cos(th), math.sin(th))        # entlang der Linie
                nv = (math.sin(th), -math.cos(th))      # zum Kopf
                arr = np.array(fr)
                yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
                px = (xx + 0.5) / Z - x
                py = (yy + 0.5) / Z - y
                d = px * nv[0] + py * nv[1]
                t = px * u[0] + py * u[1]
                hide = (d > 0) & (t >= lo) & (t <= hi)
                ghost = arr.copy()
                ghost[..., 3] = (ghost[..., 3] * 0.0).astype(np.uint8)
                keep = arr.copy()
                keep[hide, 3] = 0
                canvas.alpha_composite(Image.fromarray(keep))
                gh = np.array(fr)
                gh[~hide, 3] = 0
                gh[hide, 3] = (gh[hide, 3] * 0.35).astype(np.uint8)
                gh[hide, 0] = 255
                canvas.alpha_composite(Image.fromarray(gh))
                if an:
                    k2 = kopf.resize((int(256 * KOPF_S * s * Z), int(200 * KOPF_S * s * Z)), Image.LANCZOS)
                    k2 = k2.rotate(-rot, resample=Image.BICUBIC, expand=True,
                                   center=(KOPF_ANKER[0] * KOPF_S * s * Z, KOPF_ANKER[1] * KOPF_S * s * Z))
                    # Mitte der Drehung ist der Anker: ueber eine groessere Leinwand
                    big = Image.new("RGBA", (k2.width * 3, k2.height * 3), (0, 0, 0, 0))
                    kk = kopf.resize((int(256 * KOPF_S * s * Z), int(200 * KOPF_S * s * Z)), Image.LANCZOS)
                    ax, ay = KOPF_ANKER[0] * KOPF_S * s * Z, KOPF_ANKER[1] * KOPF_S * s * Z
                    W = kk.width * 3
                    cv = Image.new("RGBA", (W, W), (0, 0, 0, 0))
                    cv.alpha_composite(kk, (int(W / 2 - ax), int(W / 2 - ay)))
                    cv = cv.rotate(-rot, resample=Image.BICUBIC, center=(W / 2, W / 2))
                    ov = Image.new("RGBA", fr.size, (0, 0, 0, 0))
                    ox, oy = int(x * Z - W / 2), int((y + 1.0 * s) * Z - W / 2)
                    ov.alpha_composite(cv, (max(ox, 0), max(oy, 0)), (max(-ox, 0), max(-oy, 0))) if (ox > -W and oy > -W) else None
                    canvas.alpha_composite(ov)
                d2 = ImageDraw.Draw(canvas)
                L = 30
                d2.line([((x + lo * u[0]) * Z, (y + lo * u[1]) * Z), ((x + hi * u[0]) * Z, (y + hi * u[1]) * Z)], fill=(255, 0, 0, 255), width=2)
                d2.line([(x * Z, y * Z), ((x + nv[0] * 6) * Z, (y + nv[1] * 6) * Z)], fill=(255, 0, 0, 255), width=1)
                d2.ellipse([x * Z - 4, y * Z - 4, x * Z + 4, y * Z + 4], outline=(0, 160, 0, 255), width=2)
                e = eye[name][i]
                if e:
                    d2.ellipse([e[0] * Z - 4, e[1] * Z - 4, e[0] * Z + 4, e[1] * Z + 4], outline=(0, 0, 255, 255), width=2)
            d3 = ImageDraw.Draw(canvas)
            d3.text((4, 4), "%s #%d" % (name, i), fill=(0, 0, 0, 255))
            sheet.alpha_composite(canvas, ((i % per) * 96 * Z, (i // per) * 96 * Z))
        sheet.save("%s/hals_%s.png" % (sheet_dir, name))


if __name__ == "__main__":
    out = build()
    json.dump({"_hinweis": "Lauf S1, Strang 2: Halslinie und Kopfanker je Bild (tools/dev/make_frosch_hals.py). Felder je Bild: [x, y, rot, lo, hi, s, an], siehe Werkzeug.",
               "kopf_anker": list(KOPF_ANKER), "kopf_s": KOPF_S, **out},
              open("game/data/frosch_hals.json", "w"), separators=(",", ":"))
    print("geschrieben:", sum(len(v) for v in out.values()), "Bilder")
    if "--sheet-dir" in sys.argv:
        draw(out, sys.argv[sys.argv.index("--sheet-dir") + 1])
