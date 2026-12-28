"""Lauf N18b: Bestandstabelle und Kontaktbögen aus den Bildern von n18b_bestand.gd.
  python tools/dev/n18b_bogen.py <Ordner neu> <Ordner alt> <Ziel>
Maß: mittlere Änderung je Pixel der Figur von Bild zu Bild (0 bis 255), gemittelt über alle Übergänge."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

NEU, ALT, ZIEL = (Path(p) for p in sys.argv[1:4])
F = 180
PAPIER = np.array([244, 238, 221.0])
SCHRIFT = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 18)
NAMEN = ["idle", "run", "jump", "fall", "land", "death", "throw", "suck", "echo_echo_spawn", "echo_echo_drying", "echo_echo_dissolve", "echo_ink_shot"]


def bilder(d, skin, anim, n):
    im = Image.open(d / f"{skin}__{anim}.png").convert("RGB")
    return [im.crop((i % 6 * F, i // 6 * F, i % 6 * F + F, i // 6 * F + F)) for i in range(n)]


def bewegung(bs):
    a = [np.asarray(b).astype(float) for b in bs]
    if len(a) < 2:
        return None
    werte = []
    for x, y in zip(a, a[1:]):
        figur = (np.abs(x - PAPIER).max(-1) > 12) | (np.abs(y - PAPIER).max(-1) > 12)
        werte.append(np.abs(x - y).mean(-1)[figur].mean())
    return float(np.mean(werte))


tab = {}
for name, d in (("neu", NEU), ("alt", ALT)):
    liste = json.loads((d / "liste.json").read_text(encoding="utf-8"))
    tab[name] = {s: {a: bewegung(bilder(d, s, a, int(v[0]))) for a, v in t.items()} for s, t in liste.items()}
kopf = "| Skin | " + " | ".join(n.replace("echo_echo", "echo").replace("echo_ink_shot", "ink_shot") for n in NAMEN) + " |"
zeilen = [kopf, "|" + "---|" * (len(NAMEN) + 1)]
for s in tab["neu"]:
    z = []
    for a in NAMEN:
        n, v = tab["neu"][s][a], tab["alt"][s][a]
        z.append(f"{n:.1f}" if abs(n - v) < 0.05 else f"**{v:.1f} → {n:.1f}**")
    zeilen.append(f"| `{s}` | " + " | ".join(z) + " |")
ZIEL.mkdir(parents=True, exist_ok=True)
(ZIEL / "bestand.md").write_text("\n".join(zeilen) + "\n", encoding="utf-8")
sys.stdout.reconfigure(encoding="utf-8")
print("\n".join(zeilen))

for skin in ("katze", "origami"):
    for anim, n in (("throw", 10), ("suck", 8), ("echo_ink_shot", 6)):
        if skin == "katze" and anim == "echo_ink_shot":
            continue
        reihen = [("alt", bilder(ALT, skin, anim, n)), ("neu", bilder(NEU, skin, anim, n)), ("Standard", bilder(NEU, "schwarz", anim, n))]
        b = Image.new("RGB", (100 + n * F, 34 + 3 * (F + 4)), "white")
        z = ImageDraw.Draw(b)
        z.text((8, 7), f"{skin} / {anim.replace('echo_', '')}: {n} Bilder, alt, neu und Standard-Inky", fill="black", font=SCHRIFT)
        for r, (t, bs) in enumerate(reihen):
            y = 34 + r * (F + 4)
            z.text((8, y + 80), t, fill="black", font=SCHRIFT)
            for i, x in enumerate(bs):
                b.paste(x, (100 + i * F, y))
                z.line((100 + i * F, y, 100 + i * F, y + F), fill=(190, 180, 160))
        b.save(ZIEL / f"{skin}_{anim.replace('echo_', '')}.png")
