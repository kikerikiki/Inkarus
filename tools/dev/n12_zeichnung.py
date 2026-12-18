#!/usr/bin/env python3
"""Lauf N12, Strang B2: bereitet die Geschichte-Zeichnungen von Welt 1 (Ebene `drawing`) auf.

Aus den Originalen (game/textures/_archive/zeichnung_original/*.webp, 860 x 1100, Farbe + Alpha) werden die
Bilder in game/textures/map/heftseiten/zeichnung/ neu erzeugt:

  - Tintenstaerke: aus Alpha und Dunkelheit je Pixel (`ink`), Papierreste (sehr schwache Flecken) fliegen raus.
  - Linien: bis auf eine Mittellinie ausgeduennt (Zhang-Suen) und mit EINER Strichstaerke neu gezogen,
    Kanten geglaettet, keine doppelten oder ausgefransten Raender.
  - Flaechen (breite Teile, z. B. Inkys Koerper, Himmel und Wiese in Seite 4): bleiben Flaechen, Kante
    geglaettet, Toenung aus der Tintenstaerke.
  - Eine Farbe: `ui_tinte` von Welt 1 (aus game/data/n7_stil.json), nur Alpha traegt die Abstufung.

Motive, Lage und Groesse bleiben (gleiche 860 x 1100). Aufruf aus dem Repo-Wurzelordner:
    python tools/dev/n12_zeichnung.py            # alle Seiten
    python tools/dev/n12_zeichnung.py 01 08 06_en # nur diese
Mit --vergleich <ordner> werden zusaetzlich Vorher/Nachher-Bilder (je auf dem Papierton) dorthin geschrieben.
Es wird nichts nachinstalliert: PIL, numpy, scipy.
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "game", "textures", "_archive", "zeichnung_original")
DST = os.path.join(ROOT, "game", "textures", "map", "heftseiten", "zeichnung")
STIL = os.path.join(ROOT, "game", "data", "n7_stil.json")

SS = 3                 # Hochrechnen (Zeichnen in doppelter Aufloesung, dann zurueck)
LINE_W = 2.6           # Strichstaerke in Bildpunkten der 860er Datei
LINE_ALPHA = 0.9       # Deckkraft der Linien
SOLID_THR = 0.60       # Vollflaeche: Tintenstaerke ...
SOLID_R = 2.5          # ... und dicker als 2 x so viele Bildpunkte
MIN_FILL = 1500        # Flaechen kleiner als das (Bildpunkte) sind Linienwerk (Gekritzel), keine Flaeche
FILL_THR = 0.12        # Flaechen brauchen mindestens diese (geglaettete) Tintenstaerke
FILL_KEEP = 4.0        # Rand der Flaeche (Bildpunkte), in dem die Umrisslinie erhalten bleibt
LV_FULL = 0.60         # Tintenstaerke ab der eine Flaeche Vollflaeche ist (Inky, Pupille)
LV_DARK = 0.27         # ab hier dunkle Flaeche
TONE_LIGHT = 0.22      # Deckkraft heller Flaechen
TONE_GREEN = 0.34      # gruenliche helle Flaeche (Wiese), damit sie neben blaeulichen (Himmel) unterscheidbar bleibt
TONE_DARK = 0.45       # Deckkraft dunkler Flaechen
PALE_LEN = 70          # Linien laenger als das (Bildpunkte) und blasser als PALE_PEAK sind Hilfslinien
PALE_PEAK = 0.15
PALE_W = 0.55
FILL_R = 10.0           # Breiter als ca. 2 x FILL_R Bildpunkte = Flaeche
INK_LOW = 0.03         # unter dieser Tintenstaerke ist es Papier
INK_PEAK = 0.11        # ein Fleck zaehlt nur, wenn er irgendwo mindestens so stark ist
MIN_AREA = 5           # kleinere Flecken (in Bildpunkten der Datei) nur, wenn sie kraeftig sind
STRONG = 0.45
BLOB_RATIO = 2.6      # Flaeche / (Mittellinie x Strichbreite): darueber ist es ein Fleck, keine Linie


# Seiten, bei denen die Aufbereitung schlechter waere als das Original (Lauf N12): bleiben unveraendert.
#   06 / 06_en: Inky ist dort ein hellgraues Papierstueck mit blassem Text; als Flaeche wird er ein dunkler Klumpen.
#   07: dicke, rauhe Pinselstriche (Rahmen, Strichliste) zerfallen in doppelte, gebrochene Linien.
KEEP_ORIGINAL = {"06", "06_en", "07"}


def tinte() -> tuple:
    with open(STIL, encoding="utf-8") as f:
        h = json.load(f)["welten"]["1"]["ui_tinte"].lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def disk(r: float) -> np.ndarray:
    n = int(np.ceil(r))
    y, x = np.mgrid[-n:n + 1, -n:n + 1]
    return (x * x + y * y) <= r * r


def ink_of(rgba: np.ndarray) -> np.ndarray:
    a = rgba[..., 3].astype(np.float32) / 255.0
    rgb = rgba[..., :3].astype(np.float32) / 255.0
    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    return a * (1.0 - lum)


def thin(mask: np.ndarray) -> np.ndarray:
    """Zhang-Suen-Ausduennung (vektorisiert)."""
    m = np.pad(mask.astype(np.uint8), 1)
    while True:
        changed = False
        for step in (0, 1):
            p2 = m[:-2, 1:-1]; p3 = m[:-2, 2:]; p4 = m[1:-1, 2:]; p5 = m[2:, 2:]
            p6 = m[2:, 1:-1]; p7 = m[2:, :-2]; p8 = m[1:-1, :-2]; p9 = m[:-2, :-2]
            c = m[1:-1, 1:-1]
            b = p2.astype(np.int16) + p3 + p4 + p5 + p6 + p7 + p8 + p9
            seq = [p2, p3, p4, p5, p6, p7, p8, p9, p2]
            a = np.zeros_like(b)
            for i in range(8):
                a += ((seq[i] == 0) & (seq[i + 1] == 1))
            if step == 0:
                cond = (p2 * p4 * p6 == 0) & (p4 * p6 * p8 == 0)
            else:
                cond = (p2 * p4 * p8 == 0) & (p2 * p6 * p8 == 0)
            kill = (c == 1) & (b >= 2) & (b <= 6) & (a == 1) & cond
            if kill.any():
                changed = True
                m[1:-1, 1:-1][kill] = 0
        if not changed:
            break
    return m[1:-1, 1:-1].astype(bool)


def prune(skel: np.ndarray, n: int) -> np.ndarray:
    """Kurze Staeumchen (Endstuecke bis n Punkte) abknipsen, ohne Linienenden zu fressen:
    nur Aeste, die an einer Verzweigung enden."""
    k = np.ones((3, 3), np.uint8)
    s = skel.copy()
    nb = ndi.convolve(s.astype(np.uint8), k, mode="constant") - s
    junction = s & (nb >= 3)
    # Endpunkte verfolgen
    ends = s & (nb == 1)
    ys, xs = np.nonzero(ends)
    h, w = s.shape
    for y, x in zip(ys, xs):
        path = [(y, x)]
        seen = {(y, x)}
        cy, cx = y, x
        hit = False
        for _ in range(n):
            nxt = None
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if dy == 0 and dx == 0:
                        continue
                    yy, xx = cy + dy, cx + dx
                    if 0 <= yy < h and 0 <= xx < w and s[yy, xx] and (yy, xx) not in seen:
                        if nxt is None or junction[yy, xx]:
                            nxt = (yy, xx)
            if nxt is None:
                break
            if junction[nxt]:
                hit = True
                break
            path.append(nxt); seen.add(nxt)
            cy, cx = nxt
        if hit:
            for p in path:
                s[p] = False
    return s


def process(rgba: np.ndarray) -> np.ndarray:
    h, w = rgba.shape[:2]
    big = np.array(Image.fromarray(rgba, "RGBA").resize((w * SS, h * SS), Image.LANCZOS))
    ink = ink_of(big)
    blur = ndi.gaussian_filter(ink, 0.45 * SS)

    # 1. Tinte gegen Papier: Flecken mit schwachem Maximum fliegen raus
    low = blur > INK_LOW
    lab, n = ndi.label(low, structure=np.ones((3, 3)))
    if n:
        idx = np.arange(1, n + 1)
        peak = ndi.maximum(blur, lab, idx)
        area = ndi.sum(low, lab, idx) / (SS * SS)
        keep = (peak >= INK_PEAK) & ((area >= MIN_AREA) | (peak >= STRONG))
        low = keep[lab - 1] & (lab > 0)
    lm = ndi.maximum_filter(blur, size=int(7 * SS) | 1)
    mask_abs = low
    mask = low & (blur > 0.5 * lm)

    # 2. Flaechen (breit) und Linien (schmal). Flaechen nur, wo wirklich Tinte liegt (FILL_THR): Gekritzel
    #    mit hellen Zwischenraeumen bleibt Linie.
    # Vollflaechen (Inky, Pupille): kraeftig dunkel und dicker als ein Strich -> 100 %, ohne Umrisslinie.
    dark = blur > SOLID_THR
    core = ndi.binary_opening(dark, structure=disk(SOLID_R * SS))
    solid = dark & ndi.binary_dilation(core, structure=disk((SOLID_R + 1.0) * SS))
    sl, ns0 = ndi.label(solid, structure=np.ones((3, 3)))
    if ns0:
        ar = ndi.sum(solid, sl, np.arange(1, ns0 + 1)) / (SS * SS)
        solid = (np.concatenate([[False], ar >= MIN_AREA]))[sl]
    solid_zone = ndi.binary_dilation(solid, structure=disk(1.5 * SS))
    thick = ndi.binary_opening(mask_abs & (blur > FILL_THR), structure=disk(FILL_R * SS))
    fill = ndi.binary_dilation(thick, structure=disk(2.5 * SS)) & mask_abs & (blur > FILL_THR * 0.6)
    fill = ndi.binary_closing(fill, structure=disk(2 * SS))
    fl, nf = ndi.label(fill)
    if nf:
        ar = ndi.sum(fill, fl, np.arange(1, nf + 1)) / (SS * SS)
        fill = (np.concatenate([[False], ar >= MIN_FILL]))[fl]
    lines = mask & ~ndi.binary_erosion(fill, structure=disk(FILL_KEEP * SS)) & ~solid_zone

    # 2b. kleine, kompakte Flaechen (Inky-Haekchen in Seite 5, Punkte): zu dick fuer eine Linie -> Flaeche
    lab2, n2 = ndi.label(lines, structure=np.ones((3, 3)))
    if n2:
        sk_all = thin(lines)
        idx2 = np.arange(1, n2 + 1)
        a2 = ndi.sum(lines, lab2, idx2)
        l2 = np.maximum(ndi.sum(sk_all, lab2, idx2), 1.0)
        blob = (a2 / (l2 * LINE_W * SS)) > BLOB_RATIO
        isblob = np.concatenate([[False], blob])[lab2]
        small = ndi.binary_closing(isblob, structure=disk(1.5 * SS))
        fill = fill | small
        lines = lines & ~isblob
    else:
        small = np.zeros_like(fill)
    # 3. Linien: Mittellinie, dann mit einheitlicher Staerke neu gezogen
    skel = thin(lines)
    skel = prune(skel, 2 * SS)
    dist = ndi.distance_transform_edt(~skel)
    r = LINE_W * SS / 2.0
    line_a = np.clip(r + 0.5 - dist, 0.0, 1.0)
    line_a = ndi.gaussian_filter(line_a, 0.4 * SS)
    line_a = np.clip((line_a - 0.15) / 0.7, 0.0, 1.0)
    # Gewicht je zusammenhaengender Linie: nur lange, blasse Hilfslinien (Achsenkreuz) bleiben duenner und
    # blasser; alles andere, auch kleine Zeichen, Ziffern und Punkte, hat volle Staerke.
    skl, ns = ndi.label(skel, structure=np.ones((3, 3)))
    wmap = np.zeros(skel.shape, np.float32)
    if ns:
        idx3 = np.arange(1, ns + 1)
        length = ndi.sum(skel, skl, idx3)
        peak3 = ndi.maximum(blur, skl, idx3)
        wcomp = np.where((length > PALE_LEN * SS) & (peak3 < PALE_PEAK), PALE_W, 1.0).astype(np.float32)
        wmap = np.where(skl > 0, wcomp[np.maximum(skl - 1, 0)], 0.0).astype(np.float32)
    weight = ndi.maximum_filter(wmap, footprint=disk(r + 2))
    line_a = line_a * weight * LINE_ALPHA

    # 4. Flaechen: je zusammenhaengender Flaeche EINE feste Deckkraft (Stufen), scharfe, glatte Kante.
    rgb = big[..., :3].astype(np.float32)
    warm = np.maximum(rgb[..., 0] - (rgb[..., 1] + rgb[..., 2]) / 2.0, 0.0)
    eff = ink + 0.004 * warm
    hue = rgb[..., 2] - rgb[..., 1]
    ff = fill.astype(np.float32)

    def mavg(x: np.ndarray, sg: float) -> np.ndarray:
        return ndi.gaussian_filter(np.where(fill, x, 0.0), sg) / (ndi.gaussian_filter(ff, sg) + 1e-4)

    eff_s = mavg(eff, 3 * SS)
    hue_s = mavg(hue, 3 * SS)
    # Farbton trennt Himmel (blaeulich) und Wiese (gruenlich); je zusammenhaengender Flaeche dann EINE Stufe.
    fill_f = fill & ~solid
    hue_s = mavg(hue, 4 * SS)
    tones = np.array([0.0, TONE_LIGHT, TONE_GREEN, TONE_DARK, 1.0], np.float32)
    label = np.zeros(fill.shape, np.int8)
    for hc in (1, 2):
        region = fill_f & ((hue_s < -8.0) == (hc == 2))
        rl, nr = ndi.label(region)
        if nr:
            idxr = np.arange(1, nr + 1)
            m = ndi.mean(eff, rl, idxr)
            lv = np.where(m >= LV_DARK, 3, hc).astype(np.int8)
            label = np.where(rl > 0, np.concatenate([[0], lv])[rl], label).astype(np.int8)
    label = np.where(small & fill, 4, label).astype(np.int8)
    fm = ndi.gaussian_filter(ff, 0.8 * SS)
    edge = np.clip((fm - 0.5) * 4.0 + 0.5, 0.0, 1.0)
    fill_a = edge * tones[label] * (label > 0)
    sm = ndi.gaussian_filter(solid.astype(np.float32), 0.8 * SS)
    fill_a = np.maximum(fill_a, np.clip((sm - 0.5) * 4.0 + 0.5, 0.0, 1.0))
    # duenne Linie zwischen zwei verschieden getoenten Nachbarflaechen (Himmel / Wiese)
    d1 = ndi.binary_dilation(label == 1, structure=np.ones((3, 3)))
    d2 = ndi.binary_dilation(label == 2, structure=np.ones((3, 3)))
    bnd = (d1 & (label == 2)) | (d2 & (label == 1))
    if bnd.any():
        bd = ndi.distance_transform_edt(~bnd)
        ba = np.clip(r * 0.8 + 0.5 - bd, 0.0, 1.0)
        line_a = np.maximum(line_a, ndi.gaussian_filter(ba, 0.4 * SS) * LINE_ALPHA)

    alpha = np.maximum(line_a, fill_a)
    out_a = np.array(Image.fromarray((alpha * 255).astype(np.uint8), "L").resize((w, h), Image.LANCZOS))
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.array(tinte(), np.uint8)
    out[..., 3] = out_a
    return out


def save(path: str, arr: np.ndarray) -> None:
    Image.fromarray(arr, "RGBA").save(path, "WEBP", quality=90, method=6)


def vergleich(folder: str, name: str, before: np.ndarray, after: np.ndarray) -> None:
    os.makedirs(folder, exist_ok=True)
    paper = (250, 246, 235, 255)
    tiles = []
    for arr in (before, after):
        bg = Image.new("RGBA", (arr.shape[1], arr.shape[0]), paper)
        bg.alpha_composite(Image.fromarray(arr, "RGBA"))
        tiles.append(bg)
    w, h = tiles[0].size
    both = Image.new("RGBA", (w * 2 + 20, h), (255, 255, 255, 255))
    both.paste(tiles[0], (0, 0))
    both.paste(tiles[1], (w + 20, 0))
    both.convert("RGB").save(os.path.join(folder, "zeichnung_%s_vergleich.jpg" % name), quality=88)


def main(argv: list) -> int:
    folder = None
    if "--vergleich" in argv:
        i = argv.index("--vergleich")
        folder = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    names = sorted(f[len("zeichnung_"):-len(".webp")] for f in os.listdir(SRC) if f.endswith(".webp"))
    if argv:
        names = [n for n in names if n in argv]
    for n in names:
        src = os.path.join(SRC, "zeichnung_%s.webp" % n)
        arr = np.array(Image.open(src).convert("RGBA"))
        out = arr if n in KEEP_ORIGINAL else process(arr)
        dst = os.path.join(DST, "zeichnung_%s.webp" % n)
        if n in KEEP_ORIGINAL:
            import shutil
            shutil.copyfile(src, dst)
        else:
            save(dst, out)
        print("%s  %d -> %d Byte" % (n, os.path.getsize(src), os.path.getsize(dst)))
        if folder:
            vergleich(folder, n, arr, out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
