"""Lauf R1, Teil C: Platz der Knoten in der Levelauswahl von Welt 5.

Rechnet aus dem fertigen Bild (`neuer_morgen_fertig.png`) und den Stuecken,
wohin je Level ein Knoten (mit seinen drei Sternen darunter) kommt, so dass er
nichts Wichtiges verdeckt, und schreibt `game/data/bild_knoten.json`.

"Wichtig" ist alles, was im fertigen Bild eine Kante hat (Linien, Gegenstaende,
Scheibenrand), nicht der weiche Dunst. Dazu zaehlen die Bleistiftlinien der
Vorzeichnung (mit weniger Gewicht). Ein Knoten sitzt neben den Stuecken seines
Levels (nicht weiter als MAX_DIST vom Rechteck ihrer Vereinigung) und so nah wie
moeglich am Lichtpunkt des Levels.

  python tools/dev/bild_knoten.py            -> schreibt game/data/bild_knoten.json
  python tools/dev/bild_knoten.py --pruefe   -> prueft die Datei (Exit 1 bei Verdeckung)

Masse in Schirmpixeln wie in world_map.gd (PIC_NODE usw.), umgerechnet mit K.
"""
import json, math, sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
GAME = os.path.join(ROOT, "game")
META = os.path.join(GAME, "data", "neuer_morgen.json")
OUT = os.path.join(GAME, "data", "bild_knoten.json")
FERTIG = os.path.join(ROOT, "docs", "auftraege", "r1_bild", "neuer_morgen_fertig.png")
VORZ = os.path.join(GAME, "textures", "bild", "vorzeichnung.png")

K = 720.0 / 1290.0            # Schirmpixel je Blatteinheit (Breite 720)
PIC_NODE, PIC_NODE_BOSS, PIC_NODE_BONUS = 60.0, 76.0, 62.0
PIC_STAR, PIC_STAR_GAP = 24.0, 22.0
EDGE_PX = 62.0                # Mittelpunkt mindestens so weit vom Schirmrand
MAX_DIST = 330.0              # Blatteinheiten vom Rechteck des Levels
GRAD_T = 3.0
MAX_COVER = 0.04              # hoechstens 4 % des Fussabdrucks auf Wichtigem


def kind_px(level, meta):
    n = int(level.split("_")[1])
    return PIC_NODE_BOSS if n == 12 else PIC_NODE_BONUS if n == 13 else PIC_NODE


def masks():
    a = np.asarray(Image.open(FERTIG).convert("L")).astype(np.float32)
    g = ndi.gaussian_filter(a, 1.5)
    m = np.hypot(ndi.sobel(g, 1), ndi.sobel(g, 0)) / 8.0 > GRAD_T
    m = ndi.binary_dilation(m, iterations=2)
    v = np.asarray(Image.open(VORZ).convert("RGBA"))
    pencil = ndi.binary_dilation(v[..., 3] > 15, iterations=1) if v[..., 3].max() > 0 else np.zeros_like(m)
    return m, pencil


def footprint(level, meta):
    """Rechtecke und Kreis des Knotens samt Sternen, in Blatteinheiten, bezogen auf
    den Mittelpunkt: (kreis_radius, [ (x0, y0, x1, y1) ])"""
    px = kind_px(level, meta)
    r = px * 0.5 + 2.0
    stars = (-(PIC_STAR_GAP + PIC_STAR * 0.5), px * 0.5 + 8.0,
             (PIC_STAR_GAP + PIC_STAR * 0.5), px * 0.5 + 8.0 + PIC_STAR)
    return r / K, [tuple(v / K for v in stars)]


def shape_mask(level, meta):
    r, rects = footprint(level, meta)
    ri = int(math.ceil(r)) + 2
    x0 = -int(math.ceil(max(r, rects[0][2]))) - 2
    x1 = -x0
    y0 = -ri
    y1 = int(math.ceil(rects[0][3])) + 2
    h, w = y1 - y0 + 1, x1 - x0 + 1
    yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
    m = (xx * xx + yy * yy) <= r * r
    for (a, b, c, d) in rects:
        m |= (xx >= a) & (xx <= c) & (yy >= b) & (yy <= d)
    return m, x0, y0


def cover(level, meta, c, important, pencil, at):
    sm, dx, dy = shape_mask(level, meta)
    x, y = int(at[0]), int(at[1])
    H, W = important.shape
    ys, xs = y + dy, x + dx
    h, w = sm.shape
    if ys < 0 or xs < 0 or ys + h > H or xs + w > W:
        return 1.0, 1.0, sm.sum()
    win = (slice(ys, ys + h), slice(xs, xs + w))
    n = float(sm.sum())
    return float((important[win] & sm).sum()) / n, float((pencil[win] & sm).sum()) / n, n


def level_rects(meta):
    out = {}
    for pid, (x, y, w, h) in meta["stuecke"].items():
        lv = pid[:6]
        r = out.get(lv)
        out[lv] = (x, y, x + w, y + h) if r is None else (
            min(r[0], x), min(r[1], y), max(r[2], x + w), max(r[3], y + h))
    return out


def rect_dist(p, r):
    dx = max(r[0] - p[0], 0, p[0] - r[2])
    dy = max(r[1] - p[1], 0, p[1] - r[3])
    return math.hypot(dx, dy)


def cover_maps(level, meta, important, pencil):
    """Anteil des Fussabdrucks auf Wichtigem / Bleistift, fuer jeden Mittelpunkt."""
    from scipy.signal import fftconvolve
    sm, dx, dy = shape_mask(level, meta)
    h, w = sm.shape
    ker = sm[::-1, ::-1].astype(np.float32)
    n = float(sm.sum())
    P = 300
    out = []
    for m in (important, pencil):
        H, W = m.shape
        pm = np.pad(m.astype(np.float32), P)
        F = fftconvolve(pm, ker, mode="full")
        y0, x0 = P + dy + h - 1, P + dx + w - 1
        out.append(np.clip(F[y0:y0 + H, x0:x0 + W] / n, 0.0, 1.0))
    return out


def place():
    meta = json.load(open(META, encoding="utf-8"))
    important, pencil = masks()
    W, H = meta["blatt"]
    rects = level_rects(meta)
    small = {}
    for pid, (x, y, w, h) in meta["stuecke"].items():
        if w * h < 0.35 * W * 900:
            small.setdefault(pid[:6], []).append((x, y, x + w, y + h))
    placed, taken, report = {}, [], {}
    ys, xs = np.mgrid[0:H, 0:W]
    for lv in sorted(rects):
        light = meta["licht_je_level"][lv]
        px = kind_px(lv, meta)
        lo = max(px * 0.5, EDGE_PX) / K
        c1, c2 = cover_maps(lv, meta, important, pencil)
        dist = np.full((H, W), 1e9, np.float32)
        for r in (small.get(lv) or [rects[lv]]):
            ddx = np.maximum(np.maximum(r[0] - xs, 0), xs - r[2])
            ddy = np.maximum(np.maximum(r[1] - ys, 0), ys - r[3])
            dist = np.minimum(dist, np.hypot(ddx, ddy))
        cost = c1 * 4000.0 + c2 * 600.0 + dist * 0.6 + np.hypot(xs - light[0], ys - light[1]) * 0.25
        fp_bottom = shape_mask(lv, meta)[2] + shape_mask(lv, meta)[0].shape[0]
        for maxd in (MAX_DIST, MAX_DIST + 120, MAX_DIST + 270):
            bad = (dist > maxd) | (xs < lo) | (xs > W - lo) | (ys < 40) | (ys > H - fp_bottom - 4)
            for tx, ty in taken:
                bad |= (np.abs(xs - tx) < 150) & (np.abs(ys - ty) < 190)
            cost_m = np.where(bad, 1e18, cost)
            iy, ix = np.unravel_index(np.argmin(cost_m), cost_m.shape)
            if c1[iy, ix] <= 0.004:
                break
        placed[lv] = (int(ix), int(iy))
        taken.append((int(ix), int(iy)))
        report[lv] = (float(c1[iy, ix]), float(c2[iy, ix]))
        print(lv, placed[lv], "wichtig %.3f  bleistift %.3f" % report[lv])
    return meta, placed, report


def rand_color(row):
    """Mittelfarbe der untersten (-6) oder obersten (0) sechs Zeilen des fertigen Bildes: Mit ihr
    laeuft das Blatt in der Levelauswahl ueber seinen Rand hinaus (unter dem Wasser, ueber dem
    Himmel), damit keine harte Kante unter Level 1 steht."""
    a = np.asarray(Image.open(FERTIG).convert("RGB")).astype(np.float32)
    rows = a[row:] if row < 0 else a[:6]
    return rows.mean(axis=(0, 1))


def main():
    if "--pruefe" in sys.argv:
        meta = json.load(open(META, encoding="utf-8"))
        data = json.load(open(OUT, encoding="utf-8"))
        important, pencil = masks()
        bad = 0
        for lv, p in data["knoten"].items():
            c1, c2, _ = cover(lv, meta, None, important, pencil, p)
            ok = c1 <= MAX_COVER
            bad += 0 if ok else 1
            print("%s %s wichtig %.3f bleistift %.3f %s" % (lv, p, c1, c2, "OK" if ok else "VERDECKT"))
        sys.exit(1 if bad else 0)
    meta, placed, report = place()
    json.dump({"k": K, "mass": {"knoten": PIC_NODE, "abschluss": PIC_NODE_BOSS, "bonus": PIC_NODE_BONUS,
                                 "stern": PIC_STAR, "sterne_abstand": PIC_STAR_GAP},
               "knoten": {k: list(v) for k, v in placed.items()},
               "rand": {"unten": [int(round(v)) for v in rand_color(-6)], "oben": [int(round(v)) for v in rand_color(0)]},
               "verdeckt": {k: [round(v[0], 4), round(v[1], 4)] for k, v in report.items()}},
              open(OUT, "w", encoding="utf-8"), indent=1)


if __name__ == "__main__":
    main()
