"""Lauf S2, B1: Welche Stücke des Bildes „Neuer Morgen“ liegen unter dem Kern eines Tränenlichts?

Ein Licht (`licht_je_level` in data/neuer_morgen.json) soll nur leuchten, wenn unter ihm
Farbe liegt, sonst glimmt es auf der blanken Vorzeichnung. Hier wird das einmal aus den
fertigen Stücken (PNG mit Alpha) bestimmt und in `data/bild_licht_deckung.json` festgehalten;
das Spiel liest nur diese Datei und lädt für die Frage kein einziges Stück.

Regel: Ein Stück deckt den Lichtpunkt, wenn sein Alpha innerhalb von RADIUS Blatteinheiten
um den Punkt irgendwo mindestens ALPHA (von 255) erreicht.

    python tools/dev/bild_licht_deckung.py
"""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
RADIUS = 40
ALPHA = 128
STEP = 8


def main() -> None:
    meta = json.loads((ROOT / "data/neuer_morgen.json").read_text(encoding="utf8"))
    pieces = meta["stuecke"]
    out = {}
    for level, (px, py) in sorted(meta["licht_je_level"].items()):
        hit = []
        for pid, (x, y, w, h) in pieces.items():
            if not (x - RADIUS <= px < x + w + RADIUS and y - RADIUS <= py < y + h + RADIUS):
                continue
            im = Image.open(ROOT / "textures/bild/stuecke" / f"{pid}.png").convert("RGBA")
            sx, sy = im.width / w, im.height / h
            best = 0
            for dx in range(-RADIUS, RADIUS + 1, STEP):
                for dy in range(-RADIUS, RADIUS + 1, STEP):
                    if dx * dx + dy * dy > RADIUS * RADIUS:
                        continue
                    qx, qy = px + dx - x, py + dy - y
                    if 0 <= qx < w and 0 <= qy < h:
                        best = max(best, im.getpixel((int(qx * sx), int(qy * sy)))[3])
            if best >= ALPHA:
                hit.append(pid)
        out[level] = sorted(hit)
    doc = {
        "hinweis": "Lauf S2, B1: Stücke, unter denen der Kern eines Tränenlichts liegt "
                   f"(Alpha >= {ALPHA} im Umkreis {RADIUS}). Erzeugt von tools/dev/bild_licht_deckung.py; "
                   "die eigenen Räume des Levels zählen immer dazu und stehen hier nicht.",
        "deckung": out,
    }
    (ROOT / "data/bild_licht_deckung.json").write_text(
        json.dumps(doc, indent=1, ensure_ascii=False) + "\n", encoding="utf8")
    for level, ids in out.items():
        print(level, ids)


if __name__ == "__main__":
    main()
