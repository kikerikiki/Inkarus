#!/usr/bin/env python3
"""Lauf N4: stellt die grossen flaechigen Bilder im Import auf Lossy (WebP, Qualitaet 0,85).
Aendert nur die .import-Dateien (compress/mode=1, compress/lossy_quality=0.85) der Ordner in REGELN und nur,
wo vorher Lossless (0) oder Lossy mit anderer Qualitaet (1) stand. VRAM-Texturen (2, 4), Sprites, Icons,
Effekte bleiben. Danach muss Godot neu importieren (`--headless --import`).
  python tools/dev/n4_lossy.py [--dry]     schreibt Tabelle vorher/nachher (Markdown) auf stdout"""
import os, re, sys, glob, collections
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(REPO, "game")
# (Ordner relativ zu game/, rekursiv?, nur diese Quelldateien (Glob) oder alle)
REGELN = [
    ("textures/map/weltkarte", False, "*"),
    ("textures/map/heftseiten", True, "*"),
    ("textures/bild/stuecke", False, "*"),
    ("textures/worlds", False, "*"),
    ("textures/geschichte", True, "*"),
    ("textures/titel", False, "*"),
    ("textures/map", False, "w1_karte_grund.png"),
    ("textures/map", False, "w5_karte.webp"),   # Lauf N5, M: Karte Welt 5 (1080 x 3840, unbewegt)
]
Q = "0.85"
dry = "--dry" in sys.argv

def ctex_size(t):
    m = re.search(r'dest_files=\[(.*?)\]', t, re.S)
    n = 0
    if m:
        for p in re.findall(r'"res://([^"]+)"', m.group(1)):
            fp = os.path.join(G, p)
            if os.path.exists(fp):
                n += os.path.getsize(fp)
    return n

rows = collections.OrderedDict()
for ordner, rek, pat in REGELN:
    base = os.path.join(G, ordner)
    files = glob.glob(os.path.join(base, "**" if rek else "", pat + ".import"), recursive=rek)
    for f in sorted(files):
        t = open(f, encoding="utf-8").read()
        if 'importer="texture"' not in t:
            continue
        mode = re.search(r"compress/mode=(\d)", t).group(1)
        q = re.search(r"compress/lossy_quality=([\d.]+)", t).group(1)
        if mode not in ("0", "1") or (mode == "1" and q == Q):
            continue
        key = os.path.relpath(os.path.dirname(f), G).replace("\\", "/")
        r = rows.setdefault(key, {"n": 0, "vor": 0, "alt": collections.Counter()})
        r["n"] += 1
        r["vor"] += ctex_size(t)
        r["alt"]["Lossless" if mode == "0" else "Lossy " + q] += 1
        if not dry:
            t2 = re.sub(r"compress/mode=\d", "compress/mode=1", t)
            t2 = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + Q, t2)
            open(f, "w", encoding="utf-8", newline="\n").write(t2)
import json
json.dump(rows, open(os.path.join(REPO, "build", "n4", "m", "lossy_vorher.json"), "w"), default=lambda o: dict(o))
for k, r in rows.items():
    print("%s: %d Dateien, vorher %.2f MB, alt %s" % (k, r["n"], r["vor"] / 1e6, dict(r["alt"])))
