#!/usr/bin/env python3
"""Lauf N17, Strang b: aus den Aufnahmen von n17_shot.gd die Blätter und Videos machen.
  python tools/dev/n17_blatt.py <Lauf-Ordner (mit bilder/)>
Schreibt <Lauf>/animationen/<skin>_<animation>.png (jedes Einzelbild in der Größe im Spiel, mit Grund- und
Mittellinie), <Lauf>/animationen/<skin>.mp4 (alle Animationen nebeneinander im eigenen Takt) und
<Lauf>/kontakt/*.jpg (Übersichtsblätter zum Ansehen)."""
import json, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image, ImageDraw

PAPIER = (244, 238, 221)
LINIE = (150, 170, 200)
SCHRIFT = (26, 23, 20)


def blaetter(bilder: Path, ziel: Path):
    info = json.loads((bilder / "blatt" / "blatt.json").read_text(encoding="utf-8"))
    ziel.mkdir(parents=True, exist_ok=True)
    for skin, d in info.items():
        w, h = d["feld"]
        alle = {}
        for anim, a in d["anims"].items():
            fr = [Image.open(bilder / "blatt" / f"{skin}__{anim}__{i:02d}.png").convert("RGB") for i in range(a["frames"])]
            alle[anim] = (fr, a["fps"])
            spalten = min(a["frames"], 6)
            zeilen = (a["frames"] + spalten - 1) // spalten
            blatt = Image.new("RGB", (spalten * w, zeilen * h + 28), PAPIER)
            z = ImageDraw.Draw(blatt)
            z.text((6, 8), f"{skin} / {anim}: {a['frames']} Bilder, {a['fps']:g} fps, Feld {w}x{h} px", fill=SCHRIFT)
            for i, b in enumerate(fr):
                x, y = (i % spalten) * w, (i // spalten) * h + 28
                blatt.paste(b, (x, y))
                z.text((x + 4, y + 2), str(i), fill=SCHRIFT)
            for i in range(a["frames"]):   # Hilfslinien: Mitte und Fußlinie, in jedem Feld an derselben Stelle
                x, y = (i % spalten) * w, (i // spalten) * h + 28
                z.line([(x + w // 2, y), (x + w // 2, y + 6)], fill=LINIE)
                z.line([(x + w // 2, y + h - 7), (x + w // 2, y + h - 1)], fill=LINIE)
                z.line([(x, y + h - 1), (x + w, y + h - 1)], fill=LINIE)
                z.line([(x, y), (x, y + h)], fill=LINIE)
            blatt.save(ziel / f"{skin}_{anim}.png")
        video(alle, w, h, ziel / f"{skin}.mp4")


def video(alle, w, h, pfad: Path, sekunden=6, fps=60):
    spalten = 4
    zeilen = (len(alle) + spalten - 1) // spalten
    zw, zh = (w + 1) // 2 * 2, (h + 24 + 1) // 2 * 2
    with tempfile.TemporaryDirectory() as tmp:
        for n in range(sekunden * fps):
            bild = Image.new("RGB", (spalten * zw, zeilen * zh), PAPIER)
            z = ImageDraw.Draw(bild)
            for k, (anim, (fr, a_fps)) in enumerate(alle.items()):
                x, y = (k % spalten) * zw, (k // spalten) * zh
                i = int(n / fps * a_fps) % len(fr)
                bild.paste(fr[i], (x, y + 24))
                z.text((x + 6, y + 6), f"{anim} {i + 1}/{len(fr)}", fill=SCHRIFT)
                z.line([(x, y + 24 + h - 1), (x + w, y + 24 + h - 1)], fill=LINIE)
            bild.save(Path(tmp) / f"{n:05d}.png")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(fps), "-i", str(Path(tmp) / "%05d.png"),
                        "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", str(pfad)], check=True)


def kontakt(bilder: Path, ziel: Path, spalten=8, je=40, breite=216):
    ziel.mkdir(parents=True, exist_ok=True)
    for js in sorted(bilder.glob("motive_*.json")):
        namen = sorted(json.loads(js.read_text(encoding="utf-8")))
        gruppe = js.stem.split("_", 1)[1]
        for s in range(0, len(namen), je):
            teil = namen[s:s + je]
            hoehe = breite * 16 // 9 + 16
            blatt = Image.new("RGB", (spalten * breite, ((len(teil) + spalten - 1) // spalten) * hoehe), (60, 60, 60))
            z = ImageDraw.Draw(blatt)
            for i, name in enumerate(teil):
                b = Image.open(bilder / f"{name}.png").convert("RGB")
                b.thumbnail((breite - 4, hoehe - 16), Image.LANCZOS)
                x, y = (i % spalten) * breite, (i // spalten) * hoehe
                blatt.paste(b, (x + 2, y + 14))
                z.text((x + 3, y + 2), name[:34], fill=(255, 255, 255))
            blatt.save(ziel / f"{gruppe}_{s // je + 1}.jpg", quality=85)


if __name__ == "__main__":
    lauf = Path(sys.argv[1])
    kontakt(lauf / "bilder", lauf / "kontakt")
    if (lauf / "bilder" / "blatt" / "blatt.json").exists():
        blaetter(lauf / "bilder", lauf / "animationen")
    print("Blätter und Videos:", lauf)
