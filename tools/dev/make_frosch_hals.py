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


# Ergebnis von frosch_hals_check.py --fit: {anim: {bild: [x, y, rot, s, ov]}} (Lage und Groesse des Kopfes,
# so gesucht, dass der Kopf die Schnittkante verdeckt); ueberschreibt Messung und HAND.
FIT = {}
for _a in ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]:
    try:
        FIT[_a] = json.load(open("tools/dev/frosch_hals_fit/%s.json" % _a))
    except FileNotFoundError:
        pass

# Wurf und Saugen: dort bleibt die Geschossflaeche (Tintenkugel, Zunge) rechts vom Kopf stehen
BULLET_ANIMS = {"throw", "suck"}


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
    finish(out)
    return out


def finish(out):
    """Fit einsetzen, Schnittbereich oeffnen (die Linie gilt ueber die ganze Breite: es bleibt keine
    Kapuze und kein weicher Rand an einer Grenze stehen), bei Wurf/Saugen die Wand vor die Geschossflaeche."""
    import frosch_hals_check as C
    for name, frames in out.items():
        for i, r in enumerate(frames):
            if r is None:
                continue
            fit = FIT.get(name, {}).get(str(i))
            ov = 1.0
            if fit is not None:
                r[0], r[1], r[2], r[5] = [float(v) for v in fit[:4]]
                ov = float(fit[4])
            del r[7:]
            if fit is None:
                ov = 1.0
            r[3], r[4] = -60.0, 60.0
            if name in BULLET_ANIMS and r[6]:
                wall = C.bullet_wall(name, i, r)
                if wall is not None:
                    side, t = wall
                    if side > 0:
                        r[4] = round(t, 2)
                        r += [0.0, -1.0]
                    else:
                        r[3] = round(t, 2)
                        r += [-1.0, 0.0]
            while len(r) < 9:
                r.append(0.0)
            r.append(ov)
            for j in range(len(r)):
                r[j] = round(float(r[j]), 2)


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
                import frosch_hals_check as C
                C.Z = Z
                x, y, rot, lo, hi, s, an = h[:7]
                th = math.radians(rot)
                u = (math.cos(th), math.sin(th))        # entlang der Linie
                nv = (math.sin(th), -math.cos(th))      # zum Kopf
                arr = np.array(fr)
                yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
                cutv, _, _ = C.cut_value((xx + 0.5) / Z, (yy + 0.5) / Z, h)
                hide = cutv > 0.5
                keep = arr.copy()
                keep[hide, 3] = 0
                canvas.alpha_composite(Image.fromarray(keep))
                gh = np.array(fr)
                gh[~hide, 3] = 0
                gh[hide, 3] = (gh[hide, 3] * 0.35).astype(np.uint8)
                gh[hide, 0] = 255
                canvas.alpha_composite(Image.fromarray(gh))
                if an:
                    canvas.alpha_composite(C.head_rgba(h))
                d2 = ImageDraw.Draw(canvas)
                L = 30
                d2.line([((x - 50 * u[0]) * Z, (y - 50 * u[1]) * Z), ((x + 50 * u[0]) * Z, (y + 50 * u[1]) * Z)], fill=(255, 0, 0, 255), width=2)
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
    # Lauf S2: Eintraege der Echos (make_frosch_echo.py) bleiben stehen
    try:
        for _k, _v in json.load(open("game/data/frosch_hals.json")).items():
            if _k not in out and _k not in ("_hinweis", "kopf_anker", "kopf_s"):
                out[_k] = _v
    except FileNotFoundError:
        pass
    json.dump({"_hinweis": "Lauf S1, Strang 2: Halslinie und Kopfanker je Bild (tools/dev/make_frosch_hals.py). Felder je Bild: [x, y, rot, lo, hi, s, an], siehe Werkzeug.",
               "kopf_anker": list(KOPF_ANKER), "kopf_s": KOPF_S, **out},
              open("game/data/frosch_hals.json", "w"), separators=(",", ":"))
    print("geschrieben:", sum(len(v) for v in out.values()), "Bilder")
    if "--sheet-dir" in sys.argv:
        draw(out, sys.argv[sys.argv.index("--sheet-dir") + 1])
