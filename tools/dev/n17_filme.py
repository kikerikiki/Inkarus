#!/usr/bin/env python3
"""Lauf N17: vergleicht Filme alt gegen neu, Bild für Bild, mit Godots Decoder (n17_film_dump.gd).
Aufruf: python tools/dev/n17_filme.py <ordner alt> <ordner neu> <arbeitsordner> [bahnen]
Verglichen wird jede .ogv unter <ordner neu>, die unter demselben Pfad in <ordner alt> liegt.
Gemessen auf 16 x 16 gemittelten Flächen (0 bis 255): größte Abweichung, 99-%-Wert im schlechtesten Bild,
größte Verschiebung der Bildhelligkeit. Rot, wenn Länge, Maße oder Bildrate abweichen oder eine Fläche über 24 liegt."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
G = os.environ.get("G", "C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe")
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ALT, NEU, ARB = (os.path.abspath(x) for x in sys.argv[1:4])
BAHNEN = int(sys.argv[4]) if len(sys.argv) > 4 else 5
GRENZE = 24

def info(f):
    o = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
        "stream=width,height,r_frame_rate:format=duration", "-of", "default=nw=1:nk=1", f], capture_output=True, text=True).stdout.split()
    w, h, r, d = int(o[0]), int(o[1]), o[2], float(o[3])
    fps = int(r.split("/")[0]) // int(r.split("/")[1])
    return w, h, fps, round(d * fps)

def dump(f, tag):
    w, h, fps, n = info(f)
    ziel = os.path.join(ARB, tag + ".raw")
    if not os.path.exists(ziel) or os.path.getmtime(ziel) < os.path.getmtime(f):
        ap = os.path.join(ARB, "ap", tag)
        os.makedirs(ap, exist_ok=True)
        subprocess.run([G, "--resolution", "200x200", "--fixed-fps", str(fps * 4), "--path", os.path.join(R, "game"), "--script",
            os.path.join(R, "tools", "dev", "n17_film_dump.gd"), "--", ziel, f, str(fps), str(n)],
            env={**os.environ, "APPDATA": ap}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    return np.fromfile(ziel, np.uint8).reshape(-1, h // 16, w // 16, 3).astype(np.float32), (w, h, fps, n)

def eins(rel):
    tag = rel.replace("/", "_")[:-4]
    a, ia = dump(os.path.join(ALT, rel), "alt_" + tag)
    b, ib = dump(os.path.join(NEU, rel), "neu_" + tag)
    n = min(len(a), len(b))
    d = np.abs(a[:n] - b[:n])
    je = d.max((1, 2, 3))
    p99 = np.percentile(d.reshape(n, -1), 99, axis=1).max()
    hell = np.abs(a[:n].mean((1, 2, 3)) - b[:n].mean((1, 2, 3))).max()
    A, B = os.path.getsize(os.path.join(ALT, rel)), os.path.getsize(os.path.join(NEU, rel))
    ok = ia == ib and len(a) == len(b) and je.max() <= GRENZE
    return ok, A, B, "%s %-32s %9d %9d %3d%%  max=%3d p99=%2d hell=%.1f median=%d schlechtestes Bild=%d %s" % ("OK  " if ok else "ROT ", rel, A, B,
        100 * B / A, je.max(), p99, hell, np.median(je), je.argmax(), "%dx%d %d fps %d Bilder" % ib + ("" if ia == ib else " statt %s" % (ia,)))

rels = sorted(os.path.relpath(os.path.join(d, f), NEU).replace("\\", "/") for d, _, fs in os.walk(NEU) for f in fs if f.endswith(".ogv") and "_archive" not in d and "_unbenutzt" not in d)
rels = [r for r in rels if os.path.exists(os.path.join(ALT, r))]
os.makedirs(ARB, exist_ok=True)
rels.sort(key=lambda r: -info(os.path.join(ALT, r))[3])
with ThreadPoolExecutor(BAHNEN) as ex:
    erg = list(ex.map(eins, rels))
for e in sorted(erg, key=lambda e: e[3][5:]):
    print(e[3])
print("%d Filme, %d rot, %d -> %d Bytes" % (len(erg), sum(not e[0] for e in erg), sum(e[1] for e in erg), sum(e[2] for e in erg)))
sys.exit(any(not e[0] for e in erg))
