"""Lauf S1, Strang 2: Pruefung der Halsschnitte des Frosches auf den Quellbildern, mit derselben
Rechnung wie frosch.gdshader (Schnitt, weicher Rand `soft`).
Je Bild (68), je Blickrichtung (links/rechts, der Schnitt liegt in Texturkoordinaten, die Spiegelung
macht nur der Sprite: beide Richtungen rechnen gleich; es wird trotzdem das gespiegelte Bild geprueft)
und je soft 0 / 1,5 gilt:
  Rest     Koerperpixel oberhalb der Halslinie, die sichtbar bleiben (ausser Geschossflaechen: rechts der
           Wand `hi`, wenn der Eintrag kr < 0 hat)
  Kante    Laenge der frei liegenden Schnittkante: Koerperpixel neben ausgeblendeten Koerperpixeln, die der
           Kopf nicht verdeckt (Pixel, 1 Pixel = 1 Einheit)
Aufruf:  python tools/dev/frosch_hals_check.py [--max-kante 3] [--bild anim:n]
Rueckgabe 1, wenn ein Bild Rest > 0 oder Kante > Grenze hat.
Eintrag je Bild: [x, y, rot, lo, hi, s, an, kl, kr]; kl/kr (optional, Standard 0) = Steigung des
Fluegels links/rechts der Strecke [lo, hi]: der Schnitt faellt dort mit dieser Steigung unter die Linie
ab (0 = flach weiter); negativ = Wand (dahinter bleibt alles stehen, nur fuer Geschossflaechen).
"""
import json
import math
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, gaussian_filter  # noqa: F401

import make_frosch_hals as M

Z = 4
FW = M.FW
DEBUG = None


def cut_value(px, py, rec):
    """Dieselbe Rechnung wie frosch_cut in frosch.gdshader (px, py in 96er-Einheiten)."""
    x, y, rot, lo, hi, s, an = [float(v) for v in rec[:7]]
    kl = float(rec[7]) if len(rec) > 7 else 0.0
    kr = float(rec[8]) if len(rec) > 8 else 0.0
    th = math.radians(rot)
    n = (math.sin(th), -math.cos(th))
    tg = (-n[1], n[0])
    dx, dy = px - x, py - y
    d = dx * n[0] + dy * n[1]
    t = dx * tg[0] + dy * tg[1]
    on = np.ones_like(d)
    lim = np.zeros_like(d)
    left = t < lo
    right = t > hi
    if kl < 0:
        on = np.where(left, 0.0, on)
    else:
        lim = np.where(left, -(lo - t) * kl, lim)
    if kr < 0:
        on = np.where(right, 0.0, on)
    else:
        lim = np.where(right, -(t - hi) * kr, lim)
    u = np.clip((d - (lim - 0.3)) / 0.6, 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u) * on * an, d, t


# Lauf S2, A4: Streifen der Echos (Quellbilder, Blick nach rechts): Name -> (Datei, Bildbreite).
# Die 144er Streifen der Objekte werden fuer die Messung auf das 96er Mass gebracht (alle Eintraege
# der Echos stehen in 96er Einheiten, wie die des Inky).
ECHO_STRIPS = {
    "echo_spawn": (M.ROOT + "echo_spawn.png", 96),
    "echo_dry": (M.ROOT + "echo_dry.png", 96),
    "echo_dissolve": (M.ROOT + "echo_dissolve.png", 96),
    "echo_nass_form": ("game/textures/objects/echo_nass_form.png", 144),
    "echo_verlaeuft": ("game/textures/objects/echo_verlaeuft.png", 144),
    "altes_echo": ("game/textures/objects/altes_echo.png", 144),
}


def strip_image(name, i):
    """Bild i des Streifens `name` als RGBA im 96er Mass."""
    path, fw = ECHO_STRIPS.get(name, (M.ROOT + name + ".png", FW))
    im = Image.open(path).convert("RGBA").crop((i * fw, 0, (i + 1) * fw, fw))
    return im if fw == 96 else im.resize((96, 96), Image.LANCZOS)


def frame_alpha(name, i, mirror):
    im = strip_image(name, i)
    if mirror:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    a = im.getchannel("A").resize((96 * Z, 96 * Z), Image.BILINEAR)
    return np.array(a, dtype=np.float32) / 255.0


def soft_alpha(a, soft):
    if soft <= 0:
        return a
    r = int(round(soft * Z))
    s = a * 2.0
    for dx, dy in [(1, 0), (.7071, .7071), (0, 1), (-.7071, .7071), (-1, 0), (-.7071, -.7071), (0, -1), (.7071, -.7071)]:
        s = s + np.roll(np.roll(a, int(round(dy * soft * Z)), axis=0), int(round(dx * soft * Z)), axis=1)
    return s / 10.0


def head_rgba(rec, kopf=None):
    """Froschkopf im 96er-Bild (Z-fach) als RGBA-Bild, gleiche Platzierung wie frosch_fx.gd."""
    x, y, rot, lo, hi, s, an = [float(v) for v in rec[:7]]
    ov = float(rec[9]) if len(rec) > 9 else 1.0
    out = Image.new("RGBA", (96 * Z, 96 * Z), (0, 0, 0, 0))
    if not an:
        return out
    if kopf is None:
        kopf = Image.open("game/textures/player/skins/frosch/frosch_kopf.png").convert("RGBA").crop((0, 0, 256, 200))
    k = M.KOPF_S * s * Z
    kk = kopf.resize((max(1, int(256 * k)), max(1, int(200 * k))), Image.LANCZOS)
    ax, ay = M.KOPF_ANKER[0] * k, M.KOPF_ANKER[1] * k
    W = kk.width * 3
    cv = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    cv.alpha_composite(kk, (int(W / 2 - ax), int(W / 2 - ay)))
    cv = cv.rotate(-rot, resample=Image.BICUBIC, center=(W / 2, W / 2))
    th = math.radians(rot)
    n = (math.sin(th), -math.cos(th))
    ox, oy = int(round((x - n[0] * ov) * Z - W / 2)), int(round((y - n[1] * ov) * Z - W / 2))
    big = Image.new("RGBA", (96 * Z + 2 * W, 96 * Z + 2 * W), (0, 0, 0, 0))
    big.alpha_composite(cv, (ox + W, oy + W))
    return big.crop((W, W, W + 96 * Z, W + 96 * Z))


def head_alpha(rec):
    return np.array(head_rgba(rec).getchannel("A"), dtype=np.float32) / 255.0


def bullet_wall(name, i, rec):
    """Wand fuer Geschossflaechen: (+1 | -1, t) in der Luecke zwischen Kopf und abgesetzter Flaeche
    oberhalb der Halslinie (Tintenkugel, Zunge), sonst None."""
    from scipy.ndimage import label
    a0 = frame_alpha(name, i, False)
    yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
    px = (xx + 0.5) / Z
    py = (yy + 0.5) / Z
    r = list(rec[:7])
    r[3], r[4] = -60.0, 60.0
    _, d, t = cut_value(px, py, r)
    lab, n = label((a0 > 0.03) & (d > 0.3), structure=np.ones((3, 3)))
    if n < 2:
        return None
    sizes = np.bincount(lab.ravel())[1:]
    head = int(np.argmax(sizes)) + 1
    ht = t[lab == head]
    best = None
    for k in range(1, n + 1):
        if k == head or sizes[k - 1] < 3 * Z * Z:
            continue
        tk = t[lab == k]
        if tk.min() > ht.max():
            cand = (1, (ht.max() + tk.min()) / 2.0)
        elif tk.max() < ht.min():
            cand = (-1, (ht.min() + tk.max()) / 2.0)
        else:
            continue
        if best is None or abs(cand[1]) < abs(best[1]):
            best = cand
    return best


def check_frame(name, i, rec, mirror, soft):
    a0 = frame_alpha(name, i, mirror)
    a = soft_alpha(a0, soft)
    yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
    px = (xx + 0.5) / Z
    py = (yy + 0.5) / Z
    r = list(rec)
    if mirror:
        r[0] = 96.0 - r[0]
        r[2] = -r[2]
        r[3], r[4] = -r[4], -r[3]
        if len(r) > 8:
            r[7], r[8] = r[8], r[7]
    cut, d, t = cut_value(px, py, r)
    vis = a * (1.0 - cut)
    above = d > 0.5
    hi = float(r[4])
    kr = float(r[8]) if len(r) > 8 else 0.0
    kl = float(r[7]) if len(r) > 7 else 0.0
    lo = float(r[3])
    bullet = np.zeros_like(above)
    if kr < 0:
        bullet |= t > hi
    if kl < 0:
        bullet |= t < lo
    rest = (vis > 0.04) & above & ~bullet
    # Streifen an der Wand: sichtbare Geschossflaeche, die an ausgeblendetes Koerperpixel grenzt
    hidden_body = (a0 > 0.5) & (cut > 0.5)
    near_hidden = binary_dilation(hidden_body, iterations=int(1.5 * Z))
    streak = (vis > 0.04) & above & bullet & near_hidden
    body = (a0 > 0.5) & (cut < 0.5)
    its = int(1.5 * Z) // 2 + 1
    edge = body & binary_dilation(hidden_body, iterations=its)
    # gespiegelt: der Kopf des unveraenderten Eintrags, waagerecht gespiegelt (wie der Sprite es tut)
    ha = head_alpha(rec)
    head = binary_dilation((np.fliplr(ha) if mirror else ha) > 0.3, iterations=Z)
    exposed = edge & ~head
    if DEBUG is not None:
        img = np.full((96 * Z, 96 * Z, 3), 235, dtype=np.uint8)
        img[(vis > 0.5)] = (40, 60, 50)
        hm = head_alpha(rec) > 0.3
        img[hm] = (150, 210, 160)
        img[exposed] = (255, 0, 0)
        img[rest] = (0, 0, 255)
        DEBUG.append(img)
    return rest.sum() / (Z * Z), streak.sum() / (Z * Z), exposed.sum() / (Z * its)


def baked_path(name):
    path, fw = ECHO_STRIPS[name]
    if fw == 96:
        return "game/textures/player/skins/frosch/echo/%s.png" % name
    return "game/textures/objects/%s_frosch.png" % name


def baked_rest(name, i, rec):
    """Am fertigen Frosch-Streifen: Pixel oberhalb der Halslinie (mehr als 0,5 Einheiten), die nicht zum Kopf
    gehoeren (Kopf 2 Pixel aufgeweitet) = Kapuzenrest. Einheiten: Pixel im 96er Mass."""
    path, fw = ECHO_STRIPS[name]
    im = Image.open(baked_path(name)).convert("RGBA").crop((i * fw, 0, (i + 1) * fw, fw))
    a = np.array(im.getchannel("A").resize((96 * Z, 96 * Z), Image.BILINEAR), dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
    _, d, _ = cut_value((xx + 0.5) / Z, (yy + 0.5) / Z, rec)
    # verlaeuft: Der Kopf zerlaeuft nach oben und unten (Spitzen), dafuer mehr Spielraum
    head = binary_dilation(head_alpha(rec) > 0.05, iterations=(7 if name == "echo_verlaeuft" else 2) * Z)
    rest = (a > 0.15) & (d > 0.5) & ~head
    n = rest.sum() / (Z * Z)
    return 0.0 if n < 1.0 else n   # unter 1 Einheit: Rauschen des Verkleinerns (Lanczos)


def body_left(name, i, rec):
    """Anteil der Figur, der nach dem Schnitt stehen bleibt. Faellt er unter 0,25, liegt die Halslinie
    unter dem Koerper: keine freie Kante, aber auch kein Koerper mehr (so geschehen bei death 3)."""
    a = frame_alpha(name, i, False)
    yy, xx = np.mgrid[0:96 * Z, 0:96 * Z]
    cut, _, _ = cut_value((xx + 0.5) / Z, (yy + 0.5) / Z, rec)
    return float((a * (1.0 - cut)).sum() / max(a.sum(), 1.0))


def exposure(name, i, rec, soft=0.0):
    return check_frame(name, i, rec, False, soft)[2]


def fit(anims, only=None, thresh=0.5):
    """Sucht fuer jedes Bild mit frei liegender Schnittkante Lage (x, y), Neigung, Groesse und Tiefe
    (`ov`: wie weit der Kopf in den Koerper reicht, die Schnittkante liegt dann im breiteren Teil des
    Kopfes) so, dass der Kopf die Kante verdeckt, mit moeglichst kleiner Abweichung vom Ausgangswert.
    Schreibt tools/dev/frosch_hals_fit/<anim>.json (wird von make_frosch_hals.py gelesen)."""
    global Z
    import os
    data = json.load(open("game/data/frosch_hals.json"))
    os.makedirs("tools/dev/frosch_hals_fit", exist_ok=True)
    for name in anims:
        fn = "tools/dev/frosch_hals_fit/%s.json" % name
        res = json.load(open(fn)) if os.path.exists(fn) else {}
        for i, rec in enumerate(data[name]):
            if rec is None or (only and only != "%s:%d" % (name, i)):
                continue
            Z = 2
            start = list(rec)
            while len(start) < 10:
                start.append(0.0 if len(start) < 9 else 1.0)
            e0 = exposure(name, i, start)
            if e0 <= thresh:
                Z = 4
                continue
            base = [float(start[0]), float(start[1]), float(start[2]), float(start[5]), float(start[9])]

            def cost(v):
                r = list(start)
                r[0], r[1], r[2], r[5], r[9] = v
                if v[3] > 1.3 or v[3] < 0.6 or abs(v[2] - base[2]) > 30 or abs(v[0] - base[0]) > 8 \
                        or abs(v[1] - base[1]) > 8 or v[4] < 0.5 or v[4] > 12.0:
                    return 1e9
                dev = abs(v[0] - base[0]) * 0.3 + abs(v[1] - base[1]) * 0.3 + abs(v[2] - base[2]) * 0.06 \
                    + abs(v[3] - base[3]) * 12.0 + max(0.0, v[4] - 1.0) * 0.35
                return exposure(name, i, r) + dev
            cur = list(base)
            cc = cost(cur)
            for dx in (-4, -2, 0, 2, 4):
                for dy in (-2, 0, 2):
                    for dr in (-18, -12, -6, 0, 6, 12, 18):
                        for sc in (0.9, 1.0, 1.1, 1.2):
                            for ov in (1.0, 3.0, 5.0, 7.0, 9.0):
                                v = [base[0] + dx, base[1] + dy, base[2] + dr, sc, ov]
                                c = cost(v)
                                if c < cc:
                                    cur, cc = v, c
            steps = [1.0, 1.0, 3.0, 0.05, 1.0]
            for _ in range(3):
                improved = True
                while improved:
                    improved = False
                    for k in range(5):
                        for sgn in (-1, 1):
                            v = list(cur)
                            v[k] += sgn * steps[k]
                            c = cost(v)
                            if c < cc - 1e-6:
                                cur, cc, improved = v, c, True
                steps = [x / 2.0 for x in steps]
            r = list(start)
            r[0], r[1], r[2], r[5], r[9] = cur
            Z = 4
            print("%-6s %2d  Kante %5.1f -> %5.1f   %s -> %s" % (name, i, e0, exposure(name, i, r), [round(x, 2) for x in base], [round(x, 2) for x in cur]), flush=True)
            res[str(i)] = [round(x, 2) for x in cur]
            json.dump(res, open(fn, "w"))


def main():
    if "--fit" in sys.argv:
        anims = sys.argv[sys.argv.index("--anims") + 1].split(",") if "--anims" in sys.argv else M.ANIMS
        fit(anims, sys.argv[sys.argv.index("--bild") + 1] if "--bild" in sys.argv else None)
        return 0
    data = json.load(open("game/data/frosch_hals.json"))
    limit = 2.5
    only = None
    if "--max-kante" in sys.argv:
        limit = float(sys.argv[sys.argv.index("--max-kante") + 1])
    if "--bild" in sys.argv:
        only = sys.argv[sys.argv.index("--bild") + 1]
    bad = 0
    total = 0
    names = [] if "--nur-echo" in sys.argv else list(M.ANIMS)
    if "--nur-inky" not in sys.argv:
        names += [n for n in ECHO_STRIPS if n in data]
    for name in names:
        for i, rec in enumerate(data[name]):
            if rec is None:
                continue
            if only and only != "%s:%d" % (name, i):
                continue
            worst = (0.0, 0.0, 0.0)
            if "--png" in sys.argv:
                global DEBUG
                DEBUG = []
            for mirror in (False, True):
                for soft in (0.0, 1.5):
                    res = check_frame(name, i, rec, mirror, soft)
                    worst = tuple(max(w, v) for w, v in zip(worst, res))
            if DEBUG:
                Image.fromarray(DEBUG[1]).save(sys.argv[sys.argv.index("--png") + 1].replace("%", "%s_%d" % (name, i)))
            total += 1
            flag = worst[0] > 0.0 or worst[1] > 0.0 or worst[2] > limit
            left = body_left(name, i, rec)
            flag = flag or left < 0.25
            tail = ""
            if name in ECHO_STRIPS:
                # Frosch-Streifen (gebacken): Rest ueber der Linie, den der Kopf nicht deckt
                baked = baked_rest(name, i, rec)
                flag = flag or baked > 0.0
                tail = "  gebacken %5.1f" % baked
            bad += flag
            print("%-14s %2d  Rest %5.1f  Wand %5.1f  Kante %5.1f  Koerper %3.0f %%%s %s" % (name, i, worst[0], worst[1], worst[2], left * 100, tail, "<--" if flag else ""))
    print("%d Bilder, %d ausserhalb der Grenzen" % (total, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
