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
LINE_ALPHA = 0.82      # Deckkraft der Linien
FILL_R = 10.0           # Breiter als ca. 2 x FILL_R Bildpunkte = Flaeche
INK_LOW = 0.03         # unter dieser Tintenstaerke ist es Papier
INK_PEAK = 0.11        # ein Fleck zaehlt nur, wenn er irgendwo mindestens so stark ist
MIN_AREA = 5           # kleinere Flecken (in Bildpunkten der Datei) nur, wenn sie kraeftig sind
STRONG = 0.45
BLOB_RATIO = 2.6      # Flaeche / (Mittellinie x Strichbreite): darueber ist es ein Fleck, keine Linie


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

    # 2. Flaechen (breit) und Linien (schmal)
    thick = ndi.binary_opening(mask_abs, structure=disk(FILL_R * SS))
    fill = ndi.binary_dilation(thick, structure=disk(2.5 * SS)) & mask_abs
    fill = ndi.binary_closing(fill, structure=disk(2 * SS))
    lines = mask & ~ndi.binary_erosion(fill, structure=disk(2.5 * SS))

    # 2b. kleine, kompakte Flaechen (Inky-Haekchen in Seite 5, Punkte): zu dick fuer eine Linie -> Flaeche
    lab2, n2 = ndi.label(lines, structure=np.ones((3, 3)))
    if n2:
        sk_all = thin(lines)
        idx2 = np.arange(1, n2 + 1)
        a2 = ndi.sum(lines, lab2, idx2)
        l2 = np.maximum(ndi.sum(sk_all, lab2, idx2), 1.0)
        blob = (a2 / (l2 * LINE_W * SS)) > BLOB_RATIO
        isblob = np.concatenate([[False], blob])[lab2]
        fill = fill | ndi.binary_closing(isblob, structure=disk(1.5 * SS))
        lines = lines & ~isblob
    # 3. Linien: Mittellinie, dann mit einheitlicher Staerke neu gezogen
    skel = thin(lines)
    skel = prune(skel, 2 * SS)
    dist = ndi.distance_transform_edt(~skel)
    r = LINE_W * SS / 2.0
    line_a = np.clip(r + 0.5 - dist, 0.0, 1.0)
    line_a = ndi.gaussian_filter(line_a, 0.4 * SS)
    line_a = np.clip((line_a - 0.15) / 0.7, 0.0, 1.0)
    # Gewicht: kraeftige Striche voll, helle Hilfslinien halb (Abstufung bleibt, Farbe und Staerke nicht)
    near = ndi.maximum_filter(np.where(skel, ndi.maximum_filter(blur, size=3 * SS), 0.0), footprint=disk(r + 2))
    weight = 0.5 + 0.5 * np.clip((near - 0.08) / 0.25, 0.0, 1.0)
    line_a = line_a * weight * LINE_ALPHA

    # 4. Flaechen: glatte Kante, Toenung aus der Tintenstaerke
    edge = ndi.gaussian_filter(fill.astype(np.float32), 1.2 * SS)
    edge = np.clip((edge - 0.25) / 0.5, 0.0, 1.0)
    tone_src = ndi.gaussian_filter(np.where(fill, ink, 0.0), 2.0 * SS)
    norm = ndi.gaussian_filter(fill.astype(np.float32), 2.0 * SS) + 1e-4
    tone = np.clip(tone_src / norm * 1.25, 0.14, 1.0)
    fill_a = edge * tone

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
        out = process(arr)
        dst = os.path.join(DST, "zeichnung_%s.webp" % n)
        save(dst, out)
        print("%s  %d -> %d Byte" % (n, os.path.getsize(src), os.path.getsize(dst)))
        if folder:
            vergleich(folder, n, arr, out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
