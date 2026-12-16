#!/usr/bin/env python3
"""Lauf N4: liest das erste Bild aus einer importierten Godot-Textur (.ctex, Modus Lossless oder Lossy).
Aufruf als Modul: from n4_ctex import lade(res_pfad). Kommandozeile:
  python tools/dev/n4_ctex.py <res-Pfad ohne res://> <Ausgabe.png>"""
import hashlib, io, os, re, struct, sys
from PIL import Image
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(REPO, "game")

def ctex_pfad(res):
    t = open(os.path.join(G, res + ".import"), encoding="utf-8").read()
    m = re.search(r'path="res://([^"]+)"', t)
    return os.path.join(G, m.group(1)), t

def lade(res):
    p, _ = ctex_pfad(res)
    b = open(p, "rb").read()
    i = b.find(b"RIFF")
    j = b.find(b"\x89PNG\r\n\x1a\n")
    if j >= 0 and (i < 0 or j < i):
        return Image.open(io.BytesIO(b[j:])).convert("RGBA")
    size = struct.unpack("<I", b[i + 4:i + 8])[0] + 8
    return Image.open(io.BytesIO(b[i:i + size])).convert("RGBA")

if __name__ == "__main__":
    lade(sys.argv[1]).save(sys.argv[2])
