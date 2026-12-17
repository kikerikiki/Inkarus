"""Lauf N9, Strang K: Übersicht der Erklärkarten auf einem Bild, Kartenname unter jedem Bild.

  python tools/dev/n9_k_uebersicht.py <Ordner mit <id>.png> <Ausgabe.png> [--spalten=6] [--von=0 --bis=99] [--breite=320]

Die Reihenfolge ist die von game/data/notes.json. Karten ohne Bild bleiben als leeres Feld mit Namen
stehen (so fällt eine fehlende auf).
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    opt = {a.split("=")[0]: a.split("=")[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    src, dst = args[0], args[1]
    cols = int(opt.get("--spalten", 6))
    von, bis = int(opt.get("--von", 0)), int(opt.get("--bis", 999))
    bw = int(opt.get("--breite", 320))
    bh = bw * 300 // 480
    notes = json.load(open(os.path.join(ROOT, "game", "data", "notes.json"), encoding="utf8"))["notes"]
    notes = notes[von:bis]
    cap = 26
    rows = (len(notes) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (bw + 6) + 6, rows * (bh + cap + 6) + 6), (255, 255, 255))
    dr = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 17)
    except OSError:
        font = ImageFont.load_default()
    for k, n in enumerate(notes):
        x = 6 + (k % cols) * (bw + 6)
        y = 6 + (k // cols) * (bh + cap + 6)
        p = os.path.join(src, n["id"] + ".png")
        if os.path.exists(p):
            sheet.paste(Image.open(p).convert("RGB").resize((bw, bh), Image.LANCZOS), (x, y))
        else:
            dr.rectangle((x, y, x + bw, y + bh), outline=(200, 0, 0))
        dr.text((x + 3, y + bh + 3), "%d  %s" % (von + k, n["id"]), fill=(0, 0, 0), font=font)
    sheet.save(dst)
    print(dst, sheet.size)


main()
