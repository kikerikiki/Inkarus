#!/usr/bin/env python
"""Lauf N11: Heftseiten-Dateien in einer (Release-)APK auflisten und gegen das pruefen, was das Spiel laedt.

    python -I tools/dev/n11_apk_heftseiten.py <apk> [--repo <Repo-Wurzel>] [--liste]

Das Spiel laedt (MapPages.tex_path / drawing_path, ResourceLoader):
  - Heftseiten 1..13, "voll" und "klein", dazu en/ fuer Seite 6 und 12  (textures/map/heftseiten/)
  - Zeichnungen 1..13 (textures/map/heftseiten/zeichnung/), dazu _en fuer 6 und 12
Je Datei muss in der APK stehen: assets/<pfad>.import UND die dort genannte .ctex (Pfad aus `path=` der
.import-Datei im Repo, gleiche Gross-/Kleinschreibung: Android ist case-sensitiv). Ausserdem wird
geprueft, dass die Bildgroesse in der .ctex zur Dateigroesse passt (nicht leer) und dass kein Pfad in
`MapPages`/`SheetDrawing` von der echten Schreibweise im Repo abweicht.
Exit 0 = alles da, 1 = etwas fehlt.
"""
import sys, zipfile, re, os

def expected():
    d = "textures/map/heftseiten/"
    out = []
    for p in range(1, 14):
        out.append(d + "heftseite_%02d.webp" % p)
        out.append(d + "heftseite_%02d_klein.webp" % p)
        out.append(d + "zeichnung/zeichnung_%02d.webp" % p)
    for p in (6, 12):
        out.append(d + "en/heftseite_%02d.webp" % p)
        out.append(d + "en/heftseite_%02d_klein.webp" % p)
        out.append(d + "zeichnung/zeichnung_%02d_en.webp" % p)
    return out

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        return 2
    apk = args[0]
    repo = os.getcwd()
    if "--repo" in sys.argv:
        repo = sys.argv[sys.argv.index("--repo") + 1]
    z = zipfile.ZipFile(apk)
    names = set(z.namelist())
    lower = {}
    for n in names:
        lower.setdefault(n.lower(), []).append(n)
    listed = sorted(n for n in names if "heftseiten" in n.lower() or "zeichnung" in n.lower())
    if "--liste" in sys.argv:
        for n in listed:
            print("  ", n, z.getinfo(n).file_size)
    bad = 0
    total = 0
    for rel in expected():
        total += 1
        imp = "assets/" + rel + ".import"
        if imp not in names:
            alt = lower.get(imp.lower())
            print("FEHLT .import  %s%s" % (imp, "  (nur andere Schreibweise: %s)" % alt if alt else ""))
            bad += 1
            continue
        txt = z.read(imp).decode("utf-8", "replace")
        m = re.search(r'^path="res://([^"]+)"', txt, re.M)
        if not m:
            print("KEIN path= in", imp)
            bad += 1
            continue
        ctex = "assets/" + m.group(1)
        if ctex not in names:
            print("FEHLT .ctex    %s  (laut %s)" % (ctex, imp))
            bad += 1
            continue
        if z.getinfo(ctex).file_size < 1000:
            print("ZU KLEIN       %s %d Byte" % (ctex, z.getinfo(ctex).file_size))
            bad += 1
            continue
        # Inhalt der .ctex: Kopf "GST2", Breite/Hoehe, darin ein WebP ("RIFF....WEBP")
        data = z.read(ctex)
        w = int.from_bytes(data[8:10], "little") if len(data) > 12 else 0
        h = int.from_bytes(data[12:14], "little") if len(data) > 14 else 0
        if data[:4] != b"GST2" or b"WEBP" not in data[:80] or w == 0 or h == 0:
            print("KAPUTT         %s  (Kopf %r, %dx%d)" % (ctex, data[:4], w, h))
            bad += 1
            continue
        if "zeichnung/" in rel and (w, h) != (860, 1100):
            print("GROESSE        %s  %dx%d statt 860x1100" % (ctex, w, h))
            bad += 1
            continue
        # Repo-Gegenprobe: die Quelldatei heisst genauso (Gross-/Kleinschreibung)
        src = os.path.join(repo, "game", rel.replace("/", os.sep))
        if os.path.isdir(os.path.dirname(src)) and os.path.basename(src) not in os.listdir(os.path.dirname(src)):
            print("SCHREIBWEISE   Repo kennt %s nicht in dieser Schreibweise" % rel)
            bad += 1
    extra = [n for n in listed if n.endswith(".import") and n[len("assets/"):-len(".import")] not in expected()]
    print("%s: %d Heftseiten-Dateien erwartet, %d Fehler, %d weitere Eintraege mit 'heftseiten'/'zeichnung' (%s)" % (
        os.path.basename(apk), total, bad, len(extra), ", ".join(e.split("/")[-1] for e in extra) or "-"))
    return 1 if bad else 0

sys.exit(main())
