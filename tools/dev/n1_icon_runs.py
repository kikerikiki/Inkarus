"""Lauf N1/N2, Strang K: Welt-Icons der Weltkarte aus dem Auftragsordner ins Spiel.

    python -I tools/dev/n1_icon_runs.py <Quelle: .../weltkarte_icons> <Ziel: game/textures/map/icons>

Lauf N2: Jede Folge ist auf ihren sichtbaren Bereich zugeschnitten; Größe und Icon-Mitte je Folge
(und je Skizze) stehen in <Quelle>/icons.json und landen als SIZE/ORIGIN in world_icon_runs.gd.
Die .webp-Dateien der Quelle werden mit `compress/...` importiert; die .import-Dateien schreibt
tools/dev/n2_icon_import.py (Kompression einheitlich).

Gleiche Bilder (Pixel für Pixel) liegen nur einmal im Spiel; `game/scripts/ui/world_icon_runs.gd`
sagt, welche Datei wie viele Bilder lang steht: RUNS[Welt] = [[Datei, Länge], ...]
(eine .gd-Datei, damit der Export sie ohne Filter mitnimmt; Json unter textures/ nähme er nicht mit).
Das spart Speicher (die Haltezeit von Welt 1 wären 78 gleiche Bilder) und APK-Größe.
Die Quelle wird nur gelesen.

Lauf N6 (Strang G): Die Bildfolgen kommen in halber Auflösung. icons.json nennt je Folge/Skizze
`im_spiel_skalieren` (2,0): SIZE, ORIGIN, BODY stehen in Bildpunkten der Dateien, SCALE/SKETCH_SCALE
sagt, wie groß das Bild im Spiel gezeichnet wird (WorldIcon, OverviewCanvas.body_rect)."""
import glob, hashlib, json, os, shutil, sys
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
def body(im):
    """Sichtbarer Teil (Alpha >= 48 von 255): (x0, y0, x1, y1) im Bild."""
    return im.convert("RGBA").split()[3].point(lambda v: 255 if v >= 48 else 0).getbbox()

def union(a, b):
    if b is None:
        return a
    return b if a is None else (min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]))

table = {}
bodies = {}
sketches = {}
meta = json.load(open(os.path.join(src, "icons.json"), encoding="utf-8"))
for d in sorted(os.listdir(src)):
    if not os.path.isdir(os.path.join(src, d)):
        continue
    if d == "gesperrt":
        os.makedirs(os.path.join(dst, d), exist_ok=True)
        for f in sorted(glob.glob(os.path.join(src, d, "*.webp"))):
            shutil.copyfile(f, os.path.join(dst, d, os.path.basename(f)))
            sketches[int(os.path.basename(f)[4])] = body(Image.open(f))
        continue
    files = sorted(glob.glob(os.path.join(src, d, "*.webp")))
    out = os.path.join(dst, d)
    os.makedirs(out, exist_ok=True)
    first = {}
    runs = []
    box = None
    for i, f in enumerate(files):
        im = Image.open(f)
        box = union(box, body(im))
        h = hashlib.md5(im.convert("RGBA").tobytes()).hexdigest()
        if h not in first:
            first[h] = i
            shutil.copyfile(f, os.path.join(out, "%03d.webp" % i))
        k = first[h]
        if runs and runs[-1][0] == k:
            runs[-1][1] += 1
        else:
            runs.append([k, 1])
    table[int(d[4])] = runs
    bodies[int(d[4])] = box
    print(d, len(files), "Bilder,", len(first), "Dateien,", len(runs), "Läufe")

gd = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "scripts", "ui", "world_icon_runs.gd")
with open(gd, "w", encoding="utf-8", newline="\n") as fh:
    fh.write("class_name WorldIconRuns\nextends RefCounted\n\n")
    fh.write("## Erzeugt von tools/dev/n1_icon_runs.py (Lauf N1, Strang K). Nicht von Hand ändern.\n")
    fh.write("## RUNS[Welt] = [[Bild-Datei, Länge in Bildern], ...]; gleiche Bilder liegen nur einmal da.\n")
    fh.write("const RUNS := {\n")
    for w in sorted(table):
        fh.write("\t%d: %s,\n" % (w, json.dumps(table[w]).replace(" ", "")))
    fh.write("}\n")
    fh.write("## Bildgröße je Folge und der Punkt im Bild, der auf die Icon-Mitte der Karte gehört (icons.json).\n")
    fh.write("const SIZE := {\n")
    for w in sorted(table):
        g = meta[[k for k in meta if k.startswith("welt%d_" % w) and not k.endswith("skizze")][0]]["groesse"]
        fh.write("\t%d: Vector2(%s, %s),\n" % (w, g[0], g[1]))
    fh.write("}\nconst ORIGIN := {\n")
    for w in sorted(table):
        g = meta[[k for k in meta if k.startswith("welt%d_" % w) and not k.endswith("skizze")][0]]["icon_mitte_im_bild"]
        fh.write("\t%d: Vector2(%s, %s),\n" % (w, g[0], g[1]))
    fh.write("}\nconst SKETCH_SIZE := {\n")
    for w in sorted(sketches):
        g = meta["welt%d_skizze" % w]["groesse"]
        fh.write("\t%d: Vector2(%s, %s),\n" % (w, g[0], g[1]))
    fh.write("}\nconst SKETCH_ORIGIN := {\n")
    for w in sorted(sketches):
        g = meta["welt%d_skizze" % w]["icon_mitte_im_bild"]
        fh.write("\t%d: Vector2(%s, %s),\n" % (w, g[0], g[1]))
    fh.write("}\n")
    fh.write("## Wie groß die Bilder im Spiel gezeichnet werden (icons.json, im_spiel_skalieren; Lauf N6: Dateien in halber Auflösung).\n")
    fh.write("const SCALE := {\n")
    for w in sorted(table):
        k = [k for k in meta if k.startswith("welt%d_" % w) and not k.endswith("skizze")][0]
        fh.write("\t%d: %s,\n" % (w, float(meta[k].get("im_spiel_skalieren", 1.0))))
    fh.write("}\nconst SKETCH_SCALE := {\n")
    for w in sorted(sketches):
        fh.write("\t%d: %s,\n" % (w, float(meta["welt%d_skizze" % w].get("im_spiel_skalieren", 1.0))))
    fh.write("}\n")
    fh.write("## Sichtbarer Teil (Alpha >= 48) der ganzen Folge, als Rect2(x, y, Breite, Höhe) im Bild der Folge.\n")
    fh.write("const BODY := {\n")
    for w in sorted(bodies):
        b = bodies[w]
        fh.write("\t%d: Rect2(%d, %d, %d, %d),\n" % (w, b[0], b[1], b[2] - b[0], b[3] - b[1]))
    fh.write("}\n")
    fh.write("## Dasselbe für die Skizzen der gesperrten Welten.\n")
    fh.write("const SKETCH_BODY := {\n")
    for w in sorted(sketches):
        b = sketches[w]
        fh.write("\t%d: Rect2(%d, %d, %d, %d),\n" % (w, b[0], b[1], b[2] - b[0], b[3] - b[1]))
    fh.write("}\n")
