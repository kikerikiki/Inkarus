"""Zeichnet game/textures/objects/brocken.png neu (Korrektur C6): ein glatter,
kreisrunder Stein, 6 Bilder zu 144 px, ein Umlauf im Uhrzeigersinn.
Licht und Schatten stehen still, nur die wenigen Flecken rollen mit.
    python tools/dev/make_boulder.py
Die Oberkante (erste gedeckte Zeile) steht als BOULDER_DROP in puzzle_level.gd."""
import math
import os
from PIL import Image, ImageChops, ImageDraw

N, S, F = 144, 8, 6                 # Bildgröße, Überabtastung, Bilder
CX, CY, R = 72.0, 79.5, 62.5        # liegt auf der Zelle auf (unten 142)
EDGE = 6.0
INK, STONE = (21, 19, 23), (128, 128, 132)
DARK, LIGHT = (108, 108, 113), (168, 168, 172)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "textures", "objects", "brocken.png")


def disc(d, x, y, r, fill):
    d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=fill)


def polar(r, deg):
    a = math.radians(deg)
    return CX + r * math.cos(a), CY + r * math.sin(a)


def frame(k):
    turn = 360.0 * k / F
    big = N * S
    body = Image.new("L", (big, big), 0)
    disc(ImageDraw.Draw(body), CX, CY, R - EDGE, 255)
    img = Image.new("RGB", (big, big), INK)
    d = ImageDraw.Draw(img)
    disc(d, CX, CY, R - EDGE, DARK)
    # Schattensichel unten rechts: der helle Körper ist versetzt
    lit = Image.new("L", (big, big), 0)
    disc(ImageDraw.Draw(lit), CX - 9, CY - 9, R - EDGE, 255)
    img.paste(STONE, (0, 0), ImageChops.multiply(lit, body))
    # rollende Marken: ein heller Fleck und zwei kurze, ungleiche Rillen
    x, y = polar(30, turn - 125)
    disc(d, x, y, 10, LIGHT)
    for r, a, b in ((40, 8, 62), (20, -5, 40)):
        box = [(CX - r) * S, (CY - r) * S, (CX + r) * S, (CY + r) * S]
        d.arc(box, turn + a, turn + b, INK, int(4.5 * S))
        for deg in (a, b):
            x, y = polar(r - 2.25, turn + deg)
            disc(d, x, y, 2.25, INK)
    alpha = Image.new("L", (big, big), 0)
    disc(ImageDraw.Draw(alpha), CX, CY, R, 255)
    img = img.resize((N, N), Image.LANCZOS)
    img.putalpha(alpha.resize((N, N), Image.LANCZOS))
    return img


sheet = Image.new("RGBA", (N * F, N))
for k in range(F):
    sheet.paste(frame(k), (N * k, 0))
sheet.save(OUT)
print("Oberkante Zeile", sheet.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox())
