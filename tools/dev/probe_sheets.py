"""Schnelle Frameraster-Analyse der Spritesheets (Basis fuer make_player_anim.py).

Erkennt pro Sheet die Frame-Zellgroesse: probiert Teiler der Bildmasse und
bewertet, wie sauber die Zellgrenzen auf leere (transparente) Spalten/Zeilen
fallen. Gibt pro Sheet Raster, belegte Frames und Inhalts-Bounding-Box aus.
"""
from pathlib import Path
from PIL import Image
import numpy as np

SHEETS = sorted(Path("game/textures/sprites").glob("*.png")) + [
    Path("game/textures/player/test-run-v1.png")
]

def grid_score(alpha: np.ndarray, fw: int, fh: int) -> float:
    """Anteil der Zellgrenzlinien, die (fast) leer sind — hoch = sauberes Raster."""
    h, w = alpha.shape
    lines = []
    for x in range(fw, w, fw):
        lines.append(alpha[:, max(0, x - 1):x + 1].mean())
    for y in range(fh, h, fh):
        lines.append(alpha[max(0, y - 1):y + 1, :].mean())
    if not lines:
        return 0.0
    return float(np.mean([1.0 if v < 2.0 else 0.0 for v in lines]))

for path in SHEETS:
    img = Image.open(path)
    img.load()
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    a = np.asarray(img)[:, :, 3]
    h, w = a.shape
    candidates = []
    for n_cols in range(1, 33):
        if w % n_cols:
            continue
        for n_rows in range(1, 33):
            if h % n_rows:
                continue
            fw, fh = w // n_cols, h // n_rows
            if fw < 64 or fh < 64:
                continue
            score = grid_score(a, fw, fh)
            cells = n_cols * n_rows
            if cells > 1:
                candidates.append((score, cells, n_cols, n_rows, fw, fh))
    candidates.sort(key=lambda t: (-t[0], -t[1]))
    print(f"\n{path.name}  {w}x{h}")
    for score, cells, n_cols, n_rows, fw, fh in candidates[:3]:
        # belegte Frames zaehlen
        used = 0
        for r in range(n_rows):
            for c in range(n_cols):
                if a[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw].max() > 8:
                    used += 1
        print(f"  raster {n_cols}x{n_rows} frame {fw}x{fh} score {score:.2f} belegt {used}/{cells}")
