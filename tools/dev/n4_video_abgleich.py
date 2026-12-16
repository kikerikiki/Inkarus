#!/usr/bin/env python3
"""Lauf N4: Vergleicht je Bildfolgen-Video (neu, 720x1248) erstes Bild mit dem Standbild NN.png, letztes Bild
mit NN_ende.png (Einmal-Videos) bzw. dem ersten Bild (Schleifen: nahtlos), und gibt dieselben Werte fuer die
alten Videos (aus Git, Stand N3, 900x1560) aus. Wert = mittlere Abweichung 0..255 bei 90x156 Bildpunkten.
Aufruf: python tools/dev/n4_video_abgleich.py <Ordner fuer Bilder> [Basis-Commit]"""
import json, subprocess, sys, os, io
import numpy as np
from PIL import Image
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(REPO, "game")
W, H = 90, 156
out = sys.argv[1]
base = sys.argv[2] if len(sys.argv) > 2 else "bd8c5d4"
os.makedirs(out, exist_ok=True)
story = json.load(open(os.path.join(G, "data/story.json"), encoding="utf-8"))["bildfolgen"]

def frame(path, last):
    cmd = ["ffmpeg", "-v", "error"] + (["-sseof", "-0.2"] if last else []) + ["-i", path]
    cmd += ["-vf", "scale=%d:%d:flags=area" % (W, H), "-f", "image2pipe", "-vcodec", "png", "-"]
    data = subprocess.run(cmd, capture_output=True, check=True).stdout
    # bei sseof liefert ffmpeg mehrere Bilder hintereinander; das letzte zaehlt
    parts = data.split(b"\x89PNG\r\n\x1a\n")[1:]
    return Image.open(io.BytesIO(b"\x89PNG\r\n\x1a\n" + parts[-1] if last else b"\x89PNG\r\n\x1a\n" + parts[0])).convert("RGB")

def png(path):
    return Image.open(path).convert("RGB").resize((W, H), Image.AREA if hasattr(Image, "AREA") else Image.BOX)

def d(a, b):
    return float(np.abs(np.asarray(a, np.int16) - np.asarray(b, np.int16)).mean())

rows = []
tmp = os.path.join(out, "_alt")
os.makedirs(tmp, exist_ok=True)
for seq, v in story.items():
    if not isinstance(v, dict):
        continue
    for i, f in enumerate(v["folge"], 1):
        rel = "textures/geschichte/%s/%02d" % (seq, i)
        res = {}
        for tag in ("alt", "neu"):
            if tag == "alt":
                p = os.path.join(tmp, "%s_%02d.ogv" % (seq, i))
                with open(p, "wb") as fh:
                    fh.write(subprocess.run(["git", "-C", REPO, "show", "%s:game/%s.ogv" % (base, rel)], capture_output=True, check=True).stdout)
            else:
                p = os.path.join(G, rel + ".ogv")
            first, last = frame(p, False), frame(p, True)
            res[tag] = (first, last)
        poster = png(os.path.join(G, rel + ".png"))
        endp = os.path.join(G, rel + "_ende.png")
        row = {"folge": "%s/%02d" % (seq, i), "art": f["art"]}
        for tag in ("alt", "neu"):
            first, last = res[tag]
            row[tag + "_erstes_vs_standbild"] = d(first, poster)
            if f["art"] == "einmal":
                row[tag + "_letztes_vs_ende"] = d(last, png(endp))
            else:
                row[tag + "_letztes_vs_erstes"] = d(last, first)
        rows.append(row)
        # Gegenueberstellung: Standbild | erstes neu | letztes neu | Endbild/erstes
        n_first, n_last = res["neu"]
        tiles = [poster, n_first, n_last, png(endp) if f["art"] == "einmal" else res["alt"][1]]
        sheet = Image.new("RGB", (W * 4 * 2 + 30, H * 2), (255, 255, 255))
        for k, t in enumerate(tiles):
            sheet.paste(t.resize((W * 2, H * 2), Image.BILINEAR), (k * (W * 2 + 10), 0))
        sheet.save(os.path.join(out, "%s_%02d.png" % (seq, i)))
print("| Folge | Art | Prüfung | N3 (alt) | N4 (neu) |\n|---|---|---|---:|---:|")
for r in rows:
    print("| %s | %s | erstes Bild gegen Standbild | %.1f | %.1f |" % (r["folge"], r["art"], r["alt_erstes_vs_standbild"], r["neu_erstes_vs_standbild"]))
    if r["art"] == "einmal":
        print("| | | letztes Bild gegen Endbild | %.1f | %.1f |" % (r["alt_letztes_vs_ende"], r["neu_letztes_vs_ende"]))
    else:
        print("| | | letztes Bild gegen erstes (Schleife) | %.1f | %.1f |" % (r["alt_letztes_vs_erstes"], r["neu_letztes_vs_erstes"]))
import shutil
shutil.rmtree(tmp, ignore_errors=True)
