#!/usr/bin/env python3
"""Lauf N17, Strang b: Vorher und Nachher nebeneinander legen und messen.
  python tools/dev/n17_vergleich.py <vorher> <nachher> <ziel>
<vorher>/<nachher> = Lauf-Ordner von n17_lauf.sh (mit bilder/). Je Motiv <ziel>/<name>.jpg (JPG 88): links vorher,
rechts nachher, darunter ein 2-facher Ausschnitt um Inky (ohne Inky: um die Stelle der größten Abweichung).
Die Blätter der Animationen werden Bild für Bild verglichen (Verrutschen: Kasten und Schwerpunkt der Figur).
<ziel>/tabelle.md: größte und mittlere Abweichung (0 bis 255) und SSIM, schlechteste zuerst."""
import json, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont


def schrift(px):
    try:
        return ImageFont.truetype("arial.ttf", px)
    except OSError:
        return ImageFont.load_default()


def box(a, r=7):
    """Mittelwert im r x r Fenster (nur ganz im Bild liegende Fenster)."""
    s = np.zeros((a.shape[0] + 1, a.shape[1] + 1))
    s[1:, 1:] = a.cumsum(0).cumsum(1)
    return (s[r:, r:] - s[:-r, r:] - s[r:, :-r] + s[:-r, :-r]) / (r * r)


def ssim(a, b):
    w = np.array([0.299, 0.587, 0.114])
    x, y = a.astype(np.float64) @ w, b.astype(np.float64) @ w
    c1, c2 = (0.01 * 255) ** 2, (0.03 * 255) ** 2
    mx, my = box(x), box(y)
    vx, vy = box(x * x) - mx * mx, box(y * y) - my * my
    cxy = box(x * y) - mx * my
    m = ((2 * mx * my + c1) * (2 * cxy + c2)) / ((mx * mx + my * my + c1) * (vx + vy + c2))
    return float(m.mean())


def messen(a, b):
    d = np.abs(a.astype(np.int16) - b.astype(np.int16)).max(axis=2)
    return int(d.max()), float(np.abs(a.astype(np.int16) - b.astype(np.int16)).mean()), float((d > 8).mean() * 100.0), d


def lies(p):
    return np.asarray(Image.open(p).convert("RGB"))


def ausschnitt(d, inky, groesse):
    h, w = groesse
    if inky:
        x, y, iw, ih = inky
        seite = int(max(iw, ih) * 1.35)
        cx, cy = x + iw // 2, y + ih // 2
        titel = "Inky 2x"
    else:
        seite = 270
        grob = box(d.astype(np.float64), 60)
        cy, cx = np.unravel_index(int(grob.argmax()), grob.shape)
        cx, cy = int(cx) + 30, int(cy) + 30
        titel = "größte Abweichung 2x"
    seite = min(seite, 540, w, h)
    x0 = min(max(cx - seite // 2, 0), w - seite)
    y0 = min(max(cy - seite // 2, 0), h - seite)
    return (x0, y0, x0 + seite, y0 + seite), titel


def motiv(args):
    name, info, va, na, ziel = args
    a, b = lies(va), lies(na)
    if a.shape != b.shape:
        return {"motiv": name, "max": 255, "mittel": 255.0, "anteil": 100.0, "ssim": 0.0, "ssim_inky": None,
                "hinweis": f"Größe {a.shape[1]}x{a.shape[0]} gegen {b.shape[1]}x{b.shape[0]}"}
    gr, mi, anteil, d = messen(a, b)
    s = 1.0 if gr == 0 else ssim(a, b)
    rect, titel = ausschnitt(d, info.get("inky"), d.shape)
    s_inky = None
    if info.get("inky"):
        x0, y0, x1, y1 = rect
        s_inky = 1.0 if int(d[y0:y1, x0:x1].max()) == 0 else ssim(a[y0:y1, x0:x1], b[y0:y1, x0:x1])
    w, h = a.shape[1], a.shape[0]
    zoom = (rect[2] - rect[0]) * 2
    blatt = Image.new("RGB", (w * 2 + 20, h + 60 + zoom + 40), (60, 60, 60))
    z = ImageDraw.Draw(blatt)
    z.text((12, 12), f"{name}   VORHER   ({info.get('szene')}, {info.get('zeit')})", fill=(255, 255, 255), font=schrift(30))
    z.text((w + 32, 12), f"NACHHER   max {gr}  mittel {mi:.3f}  SSIM {s:.5f}", fill=(255, 255, 255), font=schrift(30))
    for i, bild in enumerate((a, b)):
        x = i * (w + 20)
        voll = Image.fromarray(bild)
        blatt.paste(voll, (x, 60))
        blatt.paste(voll.crop(rect).resize((zoom, zoom), Image.NEAREST), (x + (w - zoom) // 2 if zoom < w else x, h + 100))
        z.text((x + 12, h + 66), titel, fill=(255, 255, 255), font=schrift(26))
    blatt.save(ziel / f"{name}.jpg", quality=88)
    return {"motiv": name, "max": gr, "mittel": mi, "anteil": anteil, "ssim": s, "ssim_inky": s_inky, "hinweis": ""}


def figur(bild, papier):
    m = np.abs(bild.astype(np.int16) - papier).max(axis=2) > 40
    if not m.any():
        return None
    y, x = np.nonzero(m)
    return (int(x.min()), int(y.min()), int(x.max()), int(y.max()), float(x.mean()), float(y.mean()))


def animation(args):
    skin, anim, n, va, na, ziel = args
    zeilen, gr, mittel, s_min, anteil, rutsch, kasten, fehlt = [], 0, [], 1.0, 0.0, 0.0, 0, []
    for i in range(n):
        datei = f"{skin}__{anim}__{i:02d}.png"
        if not (va / datei).exists() or not (na / datei).exists():
            fehlt.append(i)
            continue
        a, b = lies(va / datei), lies(na / datei)
        if a.shape != b.shape:
            fehlt.append(i)
            continue
        g, mi, an, d = messen(a, b)
        gr, anteil = max(gr, g), max(anteil, an)
        mittel.append(mi)
        if g:
            s_min = min(s_min, ssim(a, b))
        papier = a[0, 0].astype(np.int16)
        fa, fb = figur(a, papier), figur(b, papier)
        if fa and fb:
            rutsch = max(rutsch, abs(fa[4] - fb[4]), abs(fa[5] - fb[5]))
            kasten = max(kasten, *[abs(fa[k] - fb[k]) for k in range(4)])
        elif fa or fb:
            fehlt.append(i)
        zeilen.append((i, a, b))
    name = f"blatt_{skin}_{anim}"
    if zeilen:
        h, w = zeilen[0][1].shape[:2]
        blatt = Image.new("RGB", (len(zeilen) * w * 2, h * 4 + 90), (60, 60, 60))
        z = ImageDraw.Draw(blatt)
        for k, (i, a, b) in enumerate(zeilen):
            for reihe, bild in enumerate((a, b)):
                y = 30 + reihe * (h * 2 + 30)
                blatt.paste(Image.fromarray(bild).resize((w * 2, h * 2), Image.NEAREST), (k * w * 2, y))
            z.text((k * w * 2 + 4, 34), str(i), fill=(0, 0, 0))
        z.text((8, 6), f"{name} VORHER (2x)", fill=(255, 255, 255), font=schrift(20))
        z.text((8, h * 2 + 36), "NACHHER", fill=(255, 255, 255), font=schrift(20))
        blatt.save(ziel / f"{name}.jpg", quality=88)
    hinweis = f"Figur: Schwerpunkt {rutsch:.2f} px, Kasten {kasten} px"
    if fehlt:
        hinweis += f"; FEHLT/anders groß: Bild {fehlt}"
    return {"motiv": name, "max": gr if not fehlt else 255, "mittel": float(np.mean(mittel)) if mittel else 255.0,
            "anteil": anteil, "ssim": s_min if not fehlt else 0.0, "ssim_inky": None, "hinweis": hinweis}


def bilder_ordner(p):
    p = Path(p)
    return p / "bilder" if (p / "bilder").is_dir() else p


def main():
    va, na, ziel = bilder_ordner(sys.argv[1]), bilder_ordner(sys.argv[2]), Path(sys.argv[3])
    ziel.mkdir(parents=True, exist_ok=True)
    info_v, info_n = {}, {}
    for ordner, info in ((va, info_v), (na, info_n)):
        for js in ordner.glob("motive_*.json"):
            info.update(json.loads(js.read_text(encoding="utf-8")))
    if not info_v:
        sys.exit("Keine motive_*.json in " + str(va))
    fehlend = sorted(set(info_v) ^ set(info_n))
    auftraege = [(n, info_v[n], va / f"{n}.png", na / f"{n}.png", ziel) for n in sorted(set(info_v) & set(info_n))]
    blatt = []
    if (va / "blatt" / "blatt.json").exists():
        for skin, d in json.loads((va / "blatt" / "blatt.json").read_text(encoding="utf-8")).items():
            for anim, a in d["anims"].items():
                blatt.append((skin, anim, a["frames"], va / "blatt", na / "blatt", ziel))
    with ProcessPoolExecutor(6) as pool:
        werte = list(pool.map(motiv, auftraege)) + list(pool.map(animation, blatt))
    werte.sort(key=lambda w: (w["ssim"], -w["mittel"], -w["max"], w["motiv"]))
    gleich = sum(1 for w in werte if w["max"] == 0)
    z = ["# Vergleich vorher / nachher", "",
         f"{len(werte)} Motive, davon {gleich} Pixel für Pixel gleich. Kleinste SSIM {werte[0]['ssim']:.5f} "
         f"({werte[0]['motiv']}), größte mittlere Abweichung {max(w['mittel'] for w in werte):.3f}.", ""]
    if fehlend:
        z += ["**Nur auf einer Seite:** " + ", ".join(fehlend), ""]
    z += ["| Motiv | größte Abw. | mittlere Abw. | Pixel > 8 in % | SSIM | SSIM Ausschnitt Inky | Hinweis |",
          "|---|---|---|---|---|---|---|"]
    for w in werte:
        si = "" if w["ssim_inky"] is None else f"{w['ssim_inky']:.5f}"
        z.append(f"| {w['motiv']} | {w['max']} | {w['mittel']:.3f} | {w['anteil']:.3f} | {w['ssim']:.5f} | {si} | {w['hinweis']} |")
    (ziel / "tabelle.md").write_text("\n".join(z) + "\n", encoding="utf-8")
    print("\n".join(z[:3]))
    print("Fehlend:", fehlend if fehlend else "nichts")
    print("Schlechteste:", [(w["motiv"], round(w["ssim"], 4)) for w in werte[:8]])


if __name__ == "__main__":
    main()
