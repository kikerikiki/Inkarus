"""Lauf E, 7: Die Erklaerkarten 'block' und 'boulder' zeigen statt der alten
Kiste / des alten Steins den neuen Schiebeblock und Brocken aus Tusche.

Die alte Zeichnung wird mit Papier von weiter oben in derselben Spalte
ueberdeckt (die Karte hat nur Papierkorn, keinen Verlauf), dann werden die
Bilder der Streifen game/textures/objects/schiebeblock.png und brocken.png
eingesetzt, mit der Unterkante auf der Bodenlinie (Zeile 234 der Karte).
Der Loeschbereich deckt auch das neue Bild ab: wiederholbar.

Aufruf:  python tools/dev/compose_note_cards.py
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "textures")
NOTES = os.path.join(ROOT, "notes")
OBJ = os.path.join(ROOT, "objects")
FLOOR = 234          # Oberkante der Bodenlinie auf der Karte
FRAME = 144


def erase(card, box, shift):
    """box (x0, y0, x1, y1) mit Papier aus `shift` px weiter oben fuellen."""
    x0, y0, x1, y1 = box
    patch = card.crop((x0, y0 - shift, x1, y1 - shift))
    card.paste(patch, (x0, y0))


def frame(strip, i):
    im = Image.open(os.path.join(OBJ, strip + ".png")).convert("RGBA")
    return im.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME))


def put(card, img, size, cx, alpha=1.0):
    """Bild auf `size` px, waagrecht um cx, die unterste Zeile mit Inhalt auf FLOOR."""
    bottom = img.getbbox()[3]
    img = img.resize((size, size), Image.LANCZOS)
    if alpha < 1.0:
        a = img.getchannel("A").point(lambda v: int(v * alpha))
        img.putalpha(a)
    top = FLOOR - round(bottom * size / FRAME)
    card.alpha_composite(img, (round(cx - size / 2), top))


def block():
    path = os.path.join(NOTES, "block.png")
    card = Image.open(path).convert("RGBA")
    erase(card, (168, 140, 272, FLOOR), 100)
    put(card, frame("schiebeblock", 0), 92, 220)
    card.save(path)


def boulder():
    path = os.path.join(NOTES, "boulder.png")
    card = Image.open(path).convert("RGBA")
    erase(card, (82, 156, 178, FLOOR), 120)
    erase(card, (198, 156, 302, FLOOR), 120)
    put(card, frame("brocken", 0), 86, 129)
    put(card, frame("brocken", 2), 86, 250, 0.4)
    card.save(path)


if __name__ == "__main__":
    block()
    boulder()
