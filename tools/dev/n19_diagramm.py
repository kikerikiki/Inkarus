"""Lauf N19: ein Diagramm je Folge aus den CSV von n19_takt.gd, oben vorher, unten nachher, gleiche Achsen.
  python tools/dev/n19_diagramm.py <Ordner vorher> <Ordner nachher> <Zielordner>
Jeder Punkt ist ein Filmbild: wie viele Bilder der Anzeige (60 Hz) es stand. Gleichmäßig sind 2 (30 Bilder/s), beim Abspann 2 und 3."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).parent))
from n19_auswertung import lese, auswerten, FPS

A, B, Z = map(Path, sys.argv[1:4])
Z.mkdir(parents=True, exist_ok=True)
S = 2
FL, TXT, TXT2, GRID, BLAU, ORANGE = "#fcfcfb", "#0b0b0b", "#52514e", "#e1e0d9", "#2a78d6", "#eb6834"
F = lambda n, fett=False: ImageFont.truetype("C:/Windows/Fonts/" + ("segoeuib.ttf" if fett else "segoeui.ttf"), n * S)
W, PH, L, R, TOP = 1100, 170, 64, 24, 92
DOPPELT = {"welt4": 46, "finale": 2, "abspann": 63, "titel": 35}   # leere Pakete im Theora-Strom (ffprobe, packet=size 0)
NAMEN = {"intro": "Intro", "titel": "Titel (Vorspann und Schleife)", "abspann": "Abspann"}


def punkte(z):
    aus, seit, t0, start = [], 0, None, z[0]["t"]
    marken = []
    for r in z:
        if r["e"]:
            marken.append(((r["t"] - start) / 1000, r["e"]))
            seit, t0 = 0, None
        if r["e"].startswith("film") and r["pos"] <= 0.0:
            r["neu"] = 1
        if r["neu"]:
            if t0 is not None:
                aus.append(((t0 - start) / 1000, seit))
            seit, t0 = 0, r["t"]
        seit += 1
    return aus, marken


for p in sorted(B.glob("*.csv")):
    if not (A / p.name).exists():
        continue
    soll = 60.0 / FPS.get(p.stem, 30.0)
    paar = [("vorher", A / p.name), ("nachher", p)]
    daten = [(n, *punkte(lese(q)), auswerten(q)) for n, q in paar]
    xmax = max(d[1][-1][0] for d in daten)
    ymax = 8
    H = TOP + 2 * (PH + 46) + 26
    im = Image.new("RGB", (W * S, H * S), FL)
    d = ImageDraw.Draw(im)
    t = lambda x, y, s, f, c=TXT, a="la": d.text((x * S, y * S), s, fill=c, font=f, anchor=a)
    t(L, 12, f"{NAMEN.get(p.stem, p.stem.replace('welt', 'Nach Welt ').replace('finale', 'Finale'))}: wie lange jedes Filmbild steht", F(17, True))
    t(L, 38, "Bilder der Anzeige bei 60 Hz je Filmbild. Gleichmäßig sind " + ("2 und 3 im Wechsel (24 Bilder/s)." if soll != 2 else "2 (30 Bilder/s).")
      + (f" {DOPPELT[p.stem]} Bilder sind im Film selbst doppelt, sie stehen deshalb länger." if p.stem in DOPPELT else ""), F(12), TXT2)
    for i, (c, s) in enumerate(((BLAU, "gleichmäßig"), (ORANGE, "zu kurz oder zu lang"))):
        x = L + 5 + i * 130
        d.ellipse([(x - 4) * S, 65 * S, (x + 4) * S, 73 * S], fill=c)
        t(x + 10, 69, s, F(12), TXT2, "lm")
    for k, (name, pts, marken, aw) in enumerate(daten):
        o = TOP + 22 + k * (PH + 46)
        X = lambda v: L + v / xmax * (W - L - R)
        Y = lambda v: o + PH - min(v, ymax) / ymax * PH
        t(L, o - 6, f"{name}: {aw['gleichmaessig']:.1f} % gleichmäßig".replace(".", ","), F(13, True), TXT, "ls")
        for v in range(0, ymax + 1, 2):
            d.line([L * S, Y(v) * S, (W - R) * S, Y(v) * S], fill=GRID, width=S)
            t(L - 8, Y(v), f"{v}+" if v == ymax else str(v), F(11), TXT2, "rm")
        for tm, e in marken:
            if tm > 1.0 and (e.startswith("film") or e == "schleife"):
                d.line([X(tm) * S, o * S, X(tm) * S, (o + PH) * S], fill="#c3c2b7", width=S)
                t(X(tm) + 4, o + 2, "Schleife" if e == "schleife" else "Wechsel", F(10), TXT2)
        for gut in (True, False):
            for x, v in pts:
                if (abs(v - soll) < 1.0) == gut:
                    q = 2 if gut else 4
                    d.ellipse([(X(x) - q) * S, (Y(v) - q) * S, (X(x) + q) * S, (Y(v) + q) * S], fill=BLAU if gut else ORANGE, outline=None if gut else FL)
        if k == 1:
            schritt = 10 if xmax > 40 else 5
            for v in range(0, int(xmax) + 1, schritt):
                t(X(v), o + PH + 6, f"{v} s", F(11), TXT2, "ma")
    im.resize((W * 3 // 2, H * 3 // 2), Image.LANCZOS).save(Z / f"{p.stem}.png")
    print(p.stem, [round(x[3]["gleichmaessig"], 1) for x in daten])
