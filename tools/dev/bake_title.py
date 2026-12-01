"""Backt die Hilfstexturen des animierten Titelscreens (einmalig, nicht zur Laufzeit).

Quelle: game/textures/title/quelle/ (Ebenen 02, 03, 04b, 05, 08; der Ordner hat
eine .gdignore und wird weder importiert noch exportiert).
Ziel:   game/textures/title/

  titel_masken.png  1290x2796 RGB  R = Tinte (Alpha von 03), G = Lasur (Alpha von 02),
                                   B = Wachstumskarte (05)
  titel_fluss.png    645x1398 RGB  R = Abstand zur Tintenmaske in Pixeln (0..255),
                                   G = Rauschen, B = Fliessgeschwindigkeit
                                   (Grenzen oben/unten und "nach unten weiter")
  titel_welt.png    1290x1500 RGB  der bemalte Teil von 04b (y 540..2040), der Rest
                                   von 04b ist einfarbig Tinte
  titel_schein.png   645x300  RGB  Leuchten hinter dem Schriftzug: R = enger Saum,
                                   G = weicher Schein, B = weiter Schein
  titel_lache.png    Ausschnitt von 08 (nur der belegte Bereich)

Aufruf:  python tools/dev/bake_title.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "textures", "title")
SRC = os.path.join(ROOT, "quelle")
W, H = 1290, 2796

# Grenzen des Weiterfliessens (Design-Pixel): darueber/darunter fliesst nichts.
FLOW_TOP_0, FLOW_TOP_1 = 640, 800       # unter der Unterzeile (endet bei y 580)
FLOW_BOT_0, FLOW_BOT_1 = 1800, 1940     # ueber der Lache (beginnt bei y 1978)
WORLD_Y0, WORLD_Y1 = 540, 2040
GLOW_Y0, GLOW_Y1 = 100, 700             # Bereich des Schriftzugs samt Schein
LACHE_BOX = (316, 1968, 996, 2512)


def alpha(name):
    return np.asarray(Image.open(os.path.join(SRC, name)).convert("RGBA"))[..., 3]


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def value_noise(w, h, cell, rng):
    gw, gh = w // cell + 3, h // cell + 3
    grid = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
    big = grid.resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(big, dtype=np.float32)[cell:cell + h, cell:cell + w] / 255.0


def main():
    ink = alpha("03_tinte_schwarz.png")
    lasur = alpha("02_lasur_grau.png")
    growth = np.asarray(Image.open(os.path.join(SRC, "05_wachstum_karte.png")).convert("L"))
    Image.fromarray(np.dstack([ink, lasur, growth])).save(os.path.join(ROOT, "titel_masken.png"))

    # --- Fliessen: Abstand, Rauschen, Geschwindigkeit (halbe Aufloesung)
    dist = ndimage.distance_transform_edt(ink < 128)
    dist_img = Image.fromarray(np.clip(dist, 0, 255).astype(np.uint8)).resize((W // 2, H // 2), Image.BILINEAR)
    rng = np.random.default_rng(7)
    hw, hh = W // 2, H // 2
    noise = (0.50 * value_noise(hw, hh, 96, rng) + 0.30 * value_noise(hw, hh, 40, rng)
             + 0.20 * value_noise(hw, hh, 14, rng))
    noise = (noise - noise.min()) / (noise.max() - noise.min())
    noise = np.clip((noise - 0.22) / 0.56, 0.0, 1.0)          # Kontrast: Stellen, die kaum laufen
    yy = (np.arange(hh, dtype=np.float32) * 2.0)[:, None] * np.ones((1, hw), dtype=np.float32)
    limit = smoothstep(FLOW_TOP_0, FLOW_TOP_1, yy) * (1.0 - smoothstep(FLOW_BOT_0, FLOW_BOT_1, yy))
    down = 0.55 + 0.45 * smoothstep(900.0, 1500.0, yy)        # nach unten weiter als nach oben
    speed = limit * down
    Image.fromarray(np.dstack([
        np.asarray(dist_img),
        (noise * 255).astype(np.uint8),
        (speed * 255).astype(np.uint8),
    ])).save(os.path.join(ROOT, "titel_fluss.png"))

    # --- Welt: nur der bemalte Streifen
    world = Image.open(os.path.join(SRC, "04b_welt_vollflaechig.jpg")).convert("RGB")
    rest = np.asarray(world)[:WORLD_Y0 - 10].reshape(-1, 3)
    print("Welt ausserhalb des Streifens: Mittel", rest.mean(0).round(1), "Streuung", rest.std(0).round(2))
    strip = np.asarray(world.crop((0, WORLD_Y0, W, WORLD_Y1))).copy()
    # Das Bild fuellt die Breite nicht ganz (rechts ein einfarbiger Rand). Damit
    # weitergeflossene Tinte dort keine senkrechte Kante zeigt, wird der bemalte
    # Teil an seinen Raendern gespiegelt fortgesetzt.
    painted = np.where(strip.reshape(strip.shape[0], W, 3).std(axis=(0, 2)) > 6.0)[0]
    left, right = int(painted.min()) + 2, int(painted.max()) - 2
    print("Welt bemalt von x", left, "bis", right)
    for x in range(right + 1, W):
        strip[:, x] = strip[:, max(left, 2 * right - x)]
    for x in range(left - 1, -1, -1):
        strip[:, x] = strip[:, min(right, 2 * left - x)]
    Image.fromarray(strip).save(os.path.join(ROOT, "titel_welt.png"))

    # --- Schein hinter dem Schriftzug
    text = Image.new("L", (W, H), 0)
    t1 = Image.open(os.path.join(ROOT, "06_schrift_inkarus.png")).convert("RGBA")
    t2 = Image.open(os.path.join(ROOT, "07_schrift_tales_of_ink.png")).convert("RGBA")
    text.paste(t1.getchannel("A"), (85, 230))
    text.paste(t2.getchannel("A"), (345, 497))
    text = text.crop((0, GLOW_Y0, W, GLOW_Y1))

    def glow(radius, grow, gain):
        g = text.filter(ImageFilter.MaxFilter(grow * 2 + 1)) if grow > 0 else text
        g = np.asarray(g.filter(ImageFilter.GaussianBlur(radius)), dtype=np.float32) / 255.0
        return np.clip(g * gain, 0.0, 1.0)

    tight = glow(5, 3, 1.5)
    soft = glow(26, 6, 1.5)
    wide = glow(58, 8, 1.7)
    sch = Image.fromarray((np.dstack([tight, soft, wide]) * 255).astype(np.uint8))
    sch.resize((W // 2, (GLOW_Y1 - GLOW_Y0) // 2), Image.LANCZOS).save(os.path.join(ROOT, "titel_schein.png"))

    # --- Lache: Ausschnitt
    lache = Image.open(os.path.join(SRC, "08_lache.png")).convert("RGBA")
    print("Lache belegt", lache.getchannel("A").getbbox(), "Ausschnitt", LACHE_BOX)
    lache.crop(LACHE_BOX).save(os.path.join(ROOT, "titel_lache.png"))
    print("fertig")


if __name__ == "__main__":
    main()
