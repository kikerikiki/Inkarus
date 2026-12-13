"""Lauf R1, A10: Die Erklaerkarte 'boulder' zeigt die neue Physik: Der Brocken
rollt auf dem Boden, faellt an der Luecke senkrecht und bleibt unten liegen.

Liest das Kartenbild (aus dem Stand vor diesem Lauf, git REV), nimmt den alten
Inhalt heraus (Papierkorn von weiter oben, gekachelt), zeichnet Boden mit Luecke
und setzt die Brocken aus dem Streifen objects/brocken.png ein.

    python tools/dev/make_r1_cards.py [Ausgabeordner]
"""
import io
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
NOTES = ROOT / "game" / "textures" / "notes"
OBJ = ROOT / "game" / "textures" / "objects"
REV = "da68e24"
SS = 4  # Ueberabtastung
INK = (20, 20, 20, 255)
HATCH = (150, 150, 140, 255)
FILL = (233, 229, 214, 255)


def load_rev(rel: str) -> Image.Image:
    data = subprocess.run(["git", "show", f"{REV}:{rel}"], cwd=ROOT, check=True,
                          capture_output=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def frame(strip: str, i: int) -> Image.Image:
    im = Image.open(OBJ / (strip + ".png")).convert("RGBA")
    return im.crop((i * 144, 0, (i + 1) * 144, 144))


def erase(card: Image.Image, box) -> None:
    x0, y0, x1, y1 = box
    src = card.crop((x0, 14, x1, 118))
    y = y0
    while y < y1:
        card.paste(src.crop((0, 0, x1 - x0, min(104, y1 - y))), (x0, y))
        y += 104


def poly(layer: Image.Image, pts, width=3):
    d = ImageDraw.Draw(layer)
    big = [(x * SS, y * SS) for x, y in pts]
    d.polygon(big, fill=FILL)
    # Schraffur: schraege Linien, an der Flaeche beschnitten
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).polygon(big, fill=255)
    hatch = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hatch)
    for k in range(-100, 500, 9):
        hd.line([(k * SS, 300 * SS), ((k + 100) * SS, 200 * SS)], fill=HATCH, width=SS)
    layer.alpha_composite(Image.composite(hatch, Image.new("RGBA", layer.size, (0, 0, 0, 0)), mask))
    d.line(big + [big[0]], fill=INK, width=width * SS, joint="curve")


def arrow(layer, a, b, width=3, head=14):
    d = ImageDraw.Draw(layer)
    (x0, y0), (x1, y1) = a, b
    import math
    ang = math.atan2(y1 - y0, x1 - x0)
    tip = (x1, y1)
    base = (x1 - head * math.cos(ang), y1 - head * math.sin(ang))
    d.line([(x0 * SS, y0 * SS), (base[0] * SS, base[1] * SS)], fill=INK, width=width * SS)
    l = (base[0] + head * 0.45 * math.sin(ang), base[1] - head * 0.45 * math.cos(ang))
    r = (base[0] - head * 0.45 * math.sin(ang), base[1] + head * 0.45 * math.cos(ang))
    d.polygon([(tip[0] * SS, tip[1] * SS), (l[0] * SS, l[1] * SS), (r[0] * SS, r[1] * SS)], fill=INK)


def put(card, img, size, cx, floor, alpha=1.0):
    bottom = img.getbbox()[3]
    img = img.resize((size, size), Image.LANCZOS)
    if alpha < 1.0:
        a = img.getchannel("A").point(lambda v: int(v * alpha))
        img.putalpha(a)
    card.alpha_composite(img, (round(cx - size / 2), floor - round(bottom * size / 144)))


def boulder(out: Path) -> None:
    card = load_rev("game/textures/notes/boulder.png")
    erase(card, (10, 108, 470, 288))
    w, h = card.size
    layer = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    # Boden mit Luecke: links die Kante, dazwischen die Grube, rechts wieder Boden
    poly(layer, [(20, 214), (292, 214), (292, 250), (398, 250), (398, 214), (460, 214),
                 (460, 282), (20, 282)])
    arrow(layer, (168, 160), (268, 160))
    arrow(layer, (345, 112), (345, 160), head=13)
    layer = layer.resize((w, h), Image.LANCZOS)
    card.alpha_composite(layer)
    put(card, frame("brocken", 2), 86, 118, 214, 0.45)   # davor: auf dem Boden
    put(card, frame("brocken", 0), 74, 345, 250)         # danach: unten liegen
    out.mkdir(parents=True, exist_ok=True)
    card.save(out / "boulder.png")


def geheimriss(out: Path) -> None:
    """Neue Karte 'geheimriss': Inky vor dem kleinen Riss im Papier."""
    card = load_rev("game/textures/notes/boulder.png")
    erase(card, (10, 108, 470, 288))
    w, h = card.size
    layer = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    poly(layer, [(20, 234), (460, 234), (460, 270), (20, 270)])
    arrow(layer, (176, 196), (292, 196))
    layer = layer.resize((w, h), Image.LANCZOS)
    card.alpha_composite(layer)
    inky = Image.open(ROOT / "game" / "textures" / "player" / "inky_idle.png").convert("RGBA")
    inky = inky.crop(inky.getbbox())
    ih = 104
    inky = inky.resize((round(inky.width * ih / inky.height), ih), Image.LANCZOS)
    card.alpha_composite(inky, (96, 234 - ih))
    cr = frame("ausgang_geheim", 0)
    cr = cr.crop(cr.getbbox())
    ch = 150
    cr = cr.resize((round(cr.width * ch / cr.height), ch), Image.LANCZOS)
    card.alpha_composite(cr, (348 - cr.width // 2, 234 - ch + 4))
    out.mkdir(parents=True, exist_ok=True)
    card.save(out / "geheimriss.png")


def letztes(out: Path) -> None:
    """Neue Kartenzeichnung 'letztes': Inky wirft sich selbst, ein blasses Abbild fliegt davon."""
    card = load_rev("game/textures/notes/boulder.png")
    erase(card, (10, 108, 470, 288))
    w, h = card.size
    layer = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    poly(layer, [(20, 234), (460, 234), (460, 270), (20, 270)])
    arrow(layer, (190, 170), (300, 170))
    layer = layer.resize((w, h), Image.LANCZOS)
    card.alpha_composite(layer)
    inky = Image.open(ROOT / "game" / "textures" / "player" / "inky_idle.png").convert("RGBA")
    inky = inky.crop(inky.getbbox())
    ih = 104
    inky = inky.resize((round(inky.width * ih / inky.height), ih), Image.LANCZOS)
    card.alpha_composite(inky, (96, 234 - ih))
    ghost = inky.copy()
    ghost.putalpha(ghost.getchannel("A").point(lambda v: int(v * 0.28)))
    card.alpha_composite(ghost, (340, 234 - ih))
    out.mkdir(parents=True, exist_ok=True)
    card.save(out / "letztes.png")


def frame_n(strip: str, i: int) -> Image.Image:
    return frame(strip, i)


def arrow_blue(layer, a, b, head=16):
    import math
    d = ImageDraw.Draw(layer)
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    base = (b[0] - head * math.cos(ang), b[1] - head * math.sin(ang))
    l = (base[0] + head * 0.5 * math.sin(ang), base[1] - head * 0.5 * math.cos(ang))
    r = (base[0] - head * 0.5 * math.sin(ang), base[1] + head * 0.5 * math.cos(ang))
    d.polygon([(b[0] * SS, b[1] * SS), (l[0] * SS, l[1] * SS), (r[0] * SS, r[1] * SS)], fill=(40, 80, 160, 255))


if __name__ == "__main__":
    dest = Path(sys.argv[1]) if len(sys.argv) > 1 else NOTES
    boulder(dest)
    geheimriss(dest)
    letztes(dest)
    print("boulder, geheimriss ->", dest)
