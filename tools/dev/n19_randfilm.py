"""Lauf N19: der weiche Rand (hohe Schirme) als kleiner Film, fuer Filme, deren Bildrand sich stark veraendert. Bisher
stand dort durchgehend der Rand des Standbilds: in welt4/02 blieb er im Dunkeln hellbraun, in finale/04 am Anfang blau.
Liest nur den Film, schreibt NN_randfilm.webp: 12 Spalten, 8 Raender je Sekunde, jeder 54 x 94 (gleiche Weichzeichnung wie
StorySequence.Slot.blurred).   python tools/dev/n19_randfilm.py"""
import subprocess
from pathlib import Path
import numpy as np
from PIL import Image

W, H, FPS, SPALTEN = 54, 94, 8, 12
GESCHICHTE = Path(__file__).resolve().parents[2] / "game/textures/geschichte"


def weich(a):
    for _ in range(3):
        for achse in (1, 0):
            idx = [np.clip(np.arange(a.shape[achse]) + k, 0, a.shape[achse] - 1) for k in range(-2, 3)]
            a = sum(np.take(a, i, axis=achse) for i in idx) / 5.0
    return a


for name in ("welt4/02", "finale/04"):
    roh = subprocess.run(["ffmpeg", "-v", "error", "-i", str(GESCHICHTE / f"{name}.ogv"), "-vf", f"scale={W}:{H}:flags=area", "-f", "rawvideo",
                          "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    alle = np.frombuffer(roh, np.uint8).reshape(-1, H, W, 3).astype(np.float32)
    n = int(len(alle) / 30 * FPS) + 1
    zeilen = -(-n // SPALTEN)
    blatt = np.zeros((zeilen * H, SPALTEN * W, 3), np.uint8)
    for i in range(SPALTEN * zeilen):
        z, s = divmod(i, SPALTEN)
        blatt[z * H:(z + 1) * H, s * W:(s + 1) * W] = np.round(weich(alle[min(round(i * 30 / FPS), len(alle) - 1)])).astype(np.uint8)
    p = GESCHICHTE / f"{name}_randfilm.webp"
    Image.fromarray(blatt).save(p, quality=92, method=6)
    print(p.name, blatt.shape, n, p.stat().st_size)
