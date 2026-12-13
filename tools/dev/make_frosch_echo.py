"""Lauf S2, A4: Echos mit Froschkopf (Skin Frosch).

Die Echos sind fertige Streifen in Inkys Kapuze (echo_spawn, echo_dry, echo_dissolve, echo_nass_form,
echo_verlaeuft, altes_echo). Das Spiel faerbt sie je Skin ueber Material und Modulation. Fuer den Frosch
gibt es deshalb eigene Streifen, in denen die Kapuze ueber der Halslinie weg und der Origami-Kopf
(frosch_kopf.png) in der Tonlage des Echos aufgesetzt ist (grau, das Spiel faerbt nass wie trocken wie
bei jedem Echo). Nichts davon laeuft zur Laufzeit: Zelle, Treffer und Regeln aendern sich nicht.

Eintraege: game/data/frosch_hals.json, Schluessel echo_spawn, echo_dry, echo_dissolve, echo_nass_form,
echo_verlaeuft, altes_echo; Aufbau je Bild wie bei Inky ([x, y, rot, lo, hi, s, an, kl, kr, ov], 96er
Einheiten, auch fuer die 144er Streifen). Die Messung ist halb Rechnung (engste Stelle unter der Kapuze),
halb Hand (HAND unten, nach den Kontrollbildern). Die Inky-Eintraege werden nicht angefasst.

Aufruf aus dem Repo-Wurzelordner:
  python tools/dev/make_frosch_echo.py [--sheet-dir docs/screenshots/s2/a4]
Schreibt die Eintraege, die Streifen nach textures/player/skins/frosch/echo/ (96er) und textures/objects/
(*_frosch.png, 144er) und auf Wunsch die Kontrollbilder hals_echo_<streifen>.png.
Pruefung: python tools/dev/frosch_hals_check.py (misst Inky und die Echos).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frosch_hals_check as C  # noqa: E402
import make_frosch_hals as M  # noqa: E402

OUT96 = "game/textures/player/skins/frosch/echo/"
OUT144 = "game/textures/objects/"
SUFFIX144 = "_frosch"
# welche Bilder Kopf bekommen (Rest: Lache, Tropfen, Ausfluss ohne Gestalt)
HEAD_FRAMES = {
    "echo_spawn": range(1, 12),
    "echo_dry": range(0, 1),
    "echo_dissolve": range(0, 5),
    "echo_nass_form": range(0, 4),
    "echo_verlaeuft": range(0, 3),
    "altes_echo": range(0, 1),
}
# Zustand der Tonlage: "dunkel" (Tinte, grau bei Trocknung), "weiss" (Nassform: weiss, durchscheinend)
MODE = {"echo_nass_form": "weiss"}
# durchscheinende Streifen: der Kopf traegt die Deckkraft des Koerpers (kein Doppeln im Hals)
TRANSLUCENT = {"echo_nass_form", "altes_echo"}
# Zerlaufen des Kopfes (Staerke je Bild 0..1)
SMEAR = {"echo_verlaeuft": [0.0, 0.45, 0.9]}
# Messung von Hand: {streifen: {bild: (x, y, rot, s, ov)}}; ueberschreibt die Rechnung.
HAND = {}
try:
    exec(open("tools/dev/frosch_echo_hand.py", encoding="utf-8").read())
except FileNotFoundError:
    pass


def frame_arr(name, i):
    return np.array(C.strip_image(name, i), dtype=np.float32) / 255.0


def lum(rgb):
    return rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114


def measure(name, i):
    """Halspunkt und Groesse aus Umriss: Oberkante, Unterkante, engste Stelle bei 50 bis 62 % der Hoehe."""
    a = frame_arr(name, i)[..., 3] > 0.4
    ys, xs = np.nonzero(a)
    top, bot = ys.min(), ys.max()
    h = float(bot - top + 1)
    if name == "echo_verlaeuft":
        # Unterkante ist die Lache; die Gestalt steht darueber
        h = min(h, 80.0)
    lo, hi = int(top + 0.46 * h), int(top + 0.62 * h)
    best = None
    for y in range(lo, hi + 1):
        row = np.nonzero(a[y])[0]
        if len(row) == 0:
            continue
        w = row.max() - row.min() + 1
        if best is None or w < best[0] - 0.01:
            best = (w, y, (row.min() + row.max()) / 2.0)
    s = min(1.0, h / 81.0)
    return [round(best[2] + 0.5, 1), round(best[1] + 0.5, 1), 0.0, s]


def build():
    out = {}
    for name, frames in HEAD_FRAMES.items():
        path, fw = C.ECHO_STRIPS[name]
        n = Image.open(path).width // fw
        recs = []
        for i in range(n):
            if i not in frames:
                recs.append(None)
                continue
            x, y, rot, s = measure(name, i)
            ov = 1.0
            hand = HAND.get(name, {}).get(i)
            if hand is not None:
                x, y, rot, s, ov = hand
            recs.append([round(x, 2), round(y, 2), round(rot, 2), -60.0, 60.0, round(s, 2), 1, 0.0, 0.0, round(ov, 2)])
        out[name] = recs
    return out


# ----------------------------------------------------------------- Streifen backen

KOPF = None


def kopf_img():
    global KOPF
    if KOPF is None:
        KOPF = Image.open("game/textures/player/skins/frosch/frosch_kopf.png").convert("RGBA").crop((0, 0, 256, 200))
    return KOPF


def head_gray(body_lum, mode, dryness):
    """Kopfbild (256 x 200) in die Tonlage des Echos: Helligkeit des Frosches ueber eine Kennlinie
    (dunkle Facetten, helle Augen, dunkles Kinn) auf den Grundton des Koerpers gesetzt."""
    a = np.array(kopf_img(), dtype=np.float32) / 255.0
    L = lum(a[..., :3])
    g = 0.02 + 0.42 * np.clip(L - 0.2, 0, None) ** 1.25      # Facetten
    # Augen (grosses und kleines, Kopfbild): helle Flaeche hell, Pupille dunkel
    yy, xx = np.mgrid[0:L.shape[0], 0:L.shape[1]]
    eye = (((xx - 119.0) ** 2 + (yy - 59.0) ** 2) < 22.0 ** 2) | (((xx - 171.0) ** 2 + (yy - 62.0) ** 2) < 15.0 ** 2)
    sclera = (eye & (L > 0.45)).astype(np.float32)
    g = g * (1 - sclera) + 0.72 * sclera
    chin = np.clip((L - 0.86) / 0.07, 0, 1) * (1 - sclera)    # helles Kinn unten: dunkel, wie Schatten
    g = g * (1 - chin) + 0.10 * chin
    if mode == "weiss":
        g = 0.72 + 0.28 * np.clip((g - 0.02) / 0.45, 0, 1)
        g = np.clip(g, 0, 1)
    else:
        # getrocknet: etwas dunkler als der Koerper und flacher (der Kopf muss auf dem Papier lesbar bleiben, skin_check)
        g = np.clip(body_lum * (1.0 - 0.3 * dryness) + (g - 0.04) * (1.0 - 0.5 * dryness), 0, 1)
    out = np.dstack([g, g, g, a[..., 3]])
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def body_stats(arr, rec):
    """Grundton (Median im Koerper) und Rand (Helligkeit der Randpixel) des Bildes."""
    a = arr[..., 3]
    m = a > 0.8 * float(np.median(a[a > 0.05])) if (a > 0.05).any() else a > 0.8
    L = lum(arr[..., :3])
    if m.sum() < 20:
        return 0.05, 0.05
    ys = np.nonzero(m.any(axis=1))[0]
    lowrows = m.copy()
    lowrows[: int(ys.min() + 0.55 * (ys.max() - ys.min())), :] = False
    base = float(np.median(L[lowrows])) if lowrows.sum() > 20 else float(np.median(L[m]))
    from scipy.ndimage import binary_erosion
    ring = m & ~binary_erosion(m, iterations=2)
    rim = float(np.percentile(L[ring], 85)) if ring.sum() else base
    return base, rim


def cracks(shape, rec, k, dark):
    """Risse auf dem Kopf (dunkle Linien), fest je Bild, nur wo getrocknet."""
    im = Image.new("L", (shape[1], shape[0]), 0)
    d = ImageDraw.Draw(im)
    x, y, s = rec[0], rec[1], rec[5]
    # Linien im Kopfbild (96er Einheiten, relativ zum Halspunkt, Blick nach rechts)
    lines = [[(-8, -4), (-3, -9), (-4, -14), (1, -19)], [(6, -8), (10, -13), (9, -17)], [(-14, -2), (-10, -7)]]
    for ln in lines:
        pts = [((x + px * s) * k, (y + py * s) * k) for px, py in ln]
        d.line(pts, fill=255, width=max(1, int(round(0.9 * k / 4.0))))
    return np.array(im, dtype=np.float32) / 255.0 * dark


def bake(name, i, rec, recs_all):
    path, fw = C.ECHO_STRIPS[name]
    arr = frame_arr(name, i)                      # 96er Mass
    full = np.array(Image.open(path).convert("RGBA").crop((i * fw, 0, (i + 1) * fw, fw)), dtype=np.float32) / 255.0
    k = fw / 96.0
    if rec is None:
        return full
    mode = MODE.get(name, "dunkel")
    base, rim = body_stats(arr, rec)
    dryness = float(np.clip((base - 0.08) / 0.3, 0, 1)) if mode == "dunkel" else 0.0
    # Schnitt (96er Einheiten, auf Bildpixel des Streifens)
    yy, xx = np.mgrid[0:fw, 0:fw]
    cut, _, _ = C.cut_value((xx + 0.5) / k, (yy + 0.5) / k, rec)
    body = full.copy()
    body[..., 3] = full[..., 3] * (1.0 - cut)
    # Kopf mit Z-facher Aufloesung im 96er Mass, auf das Streifenmass verkleinert
    hz = C.head_rgba(rec, head_gray(base, mode, dryness))
    graya = np.array(hz, dtype=np.float32) / 255.0
    # Kopf zerlaeuft (Verlaufen): Spitzen oben, Schleier nach unten
    sm = SMEAR.get(name, [0] * 99)[i] if name in SMEAR else 0.0
    if sm > 0:
        graya = smear(graya, sm, i)
    # Rand wie am Koerper (getrocknete Bilder haben einen hellen Rand): Kopf zuerst gross, dann Rand
    gz = graya.copy()
    Z = C.Z
    if mode == "dunkel" and rim - base > 0.12:
        from scipy.ndimage import binary_dilation
        ha = gz[..., 3] > 0.3
        ring = binary_dilation(ha, iterations=max(1, int(round(1.2 * Z)))) & ~ha
        # unterhalb des Halses liegt der Koerper: dort kein Rand quer ueber den Koerper
        ny = int((rec[1] + 1.0) * Z)
        ring[ny:, :] = False
        gz[ring, :3] = rim
        gz[ring, 3] = 1.0
    if dryness > 0.15:
        cr = cracks(gz.shape, rec, Z, 0.55 * dryness)
        gz[..., :3] = gz[..., :3] * (1 - cr[..., None]) + (base * 0.35) * cr[..., None]
    # auf Streifenmass
    himg = Image.fromarray((np.clip(gz, 0, 1) * 255).astype(np.uint8), "RGBA").resize((fw, fw), Image.LANCZOS)
    h = np.array(himg, dtype=np.float32) / 255.0
    return composite(body, h, name in TRANSLUCENT, float(np.median(full[..., 3][full[..., 3] > 0.05])) if name in TRANSLUCENT else 1.0)


def smear(g, strength, seed):
    """Spitzen oben und senkrecht verwischt, nach unten ausgeblutet (Kopf zerlaeuft)."""
    rng = np.random.RandomState(7 + seed)
    H, W = g.shape[:2]
    a = g[..., 3]
    ys, xs = np.nonzero(a > 0.2)
    if len(ys) == 0:
        return g
    top, bot = ys.min(), ys.max()
    out = g.copy()
    # senkrechter Verlauf (Bewegungsunschaerfe nach unten)
    L = int((bot - top) * 0.35 * strength)
    if L > 1:
        acc = np.zeros_like(out)
        for d in range(L):
            acc += np.roll(out, d, axis=0)
        out = acc / L
    # Spitzen: Spalten unterschiedlich weit abgeschnitten
    colh = rng.rand(W)
    for x in range(W):
        cutrow = int(top + (bot - top) * strength * 0.5 * colh[x])
        out[:cutrow, x, 3] = 0.0
    out[..., 3] *= (1.0 - 0.25 * strength)
    return out


def composite(body, head, translucent, body_alpha):
    ba, ha = body[..., 3], head[..., 3]
    if translucent:
        ha = ha * body_alpha
        use_head = ha >= ba
        oa = np.maximum(ba, ha)
        rgb = np.where(use_head[..., None], head[..., :3], body[..., :3])
        return np.dstack([rgb, oa])
    oa = ha + ba * (1 - ha)
    rgb = (head[..., :3] * ha[..., None] + body[..., :3] * (ba * (1 - ha))[..., None]) / np.maximum(oa, 1e-6)[..., None]
    return np.dstack([rgb, oa])


def write_strips(data):
    os.makedirs(OUT96, exist_ok=True)
    for name in HEAD_FRAMES:
        path, fw = C.ECHO_STRIPS[name]
        n = Image.open(path).width // fw
        C.Z = 4
        sheet = np.zeros((fw, fw * n, 4), dtype=np.float32)
        for i in range(n):
            sheet[:, i * fw:(i + 1) * fw] = bake(name, i, data[name][i], data[name])
        img = Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
        dest = (OUT96 + name + ".png") if fw == 96 else (OUT144 + name + SUFFIX144 + ".png")
        img.save(dest)
        print("Streifen:", dest)


def sheets(data, sdir):
    os.makedirs(sdir, exist_ok=True)
    kopf_dir = OUT96
    for name in HEAD_FRAMES:
        path, fw = C.ECHO_STRIPS[name]
        n = Image.open(path).width // fw
        dest = (OUT96 + name + ".png") if fw == 96 else (OUT144 + name + SUFFIX144 + ".png")
        baked = Image.open(dest).convert("RGBA")
        Z = 4
        per = min(n, 6)
        rows = (n + per - 1) // per
        sh = Image.new("RGBA", (96 * Z * per, 96 * Z * rows * 2), (200, 190, 170, 255))
        for i in range(n):
            rec = data[name][i]
            for r, src in enumerate((Image.open(path).convert("RGBA"), baked)):
                fr = src.crop((i * fw, 0, (i + 1) * fw, fw)).resize((96 * Z, 96 * Z), Image.NEAREST if fw == 96 else Image.LANCZOS)
                c = Image.new("RGBA", fr.size, (200, 190, 170, 255))
                c.alpha_composite(fr)
                d = ImageDraw.Draw(c)
                if rec is not None:
                    x, y = rec[0], rec[1]
                    d.line([((x - 50) * Z, y * Z), ((x + 50) * Z, y * Z)], fill=(255, 0, 0, 255), width=2)
                    d.ellipse([x * Z - 5, y * Z - 5, x * Z + 5, y * Z + 5], outline=(0, 160, 0, 255), width=2)
                d.text((4, 4), "%s #%d %s" % (name, i, "Quelle" if r == 0 else "Frosch"), fill=(0, 0, 0, 255))
                sh.alpha_composite(c, ((i % per) * 96 * Z, ((i // per) * 2 + r) * 96 * Z))
        sh.save("%s/hals_echo_%s.png" % (sdir, name))


def main():
    data = json.load(open("game/data/frosch_hals.json"))
    old = {k: v for k, v in data.items() if k not in HEAD_FRAMES}
    new = build()
    out = {**old, **new}
    json.dump(out, open("game/data/frosch_hals.json", "w"), separators=(",", ":"))
    print("Eintraege:", sum(1 for v in new.values() for r in v if r is not None), "Bilder mit Kopf")
    write_strips(new)
    if "--sheet-dir" in sys.argv:
        sheets(new, sys.argv[sys.argv.index("--sheet-dir") + 1])


if __name__ == "__main__":
    main()
