"""Lauf N3, Strang B: Sichtbarkeit der Heftseiten-Zeichnung in allen Räumen von Welt 1.

Eingabe: Ordner mit messung.json und je Raum <tag>_mit.png / <tag>_ohne.png (tools/dev/n3_b_shot.gd messung).
Für jeden Raum:
  strichpixel   deckende Zeichnungspixel (Alpha >= 128) auf dem Schirm (Zeichnung auf Schirmgröße skaliert)
  sichtbar      davon die, an denen sich das Bild mit/ohne Zeichnung unterscheidet (nicht von Wand/Objekt/Kopfzeile
                verdeckt): größter Kanalunterschied >= SCHWELLE
  anteil        sichtbar / strichpixel
  boden_*       dasselbe nur im Feld des Raums (35 %), Kontrast = mittlerer Helligkeitsunterschied dort
  blatt_*       dasselbe außerhalb des Felds (80 %)
Ausgabe: Markdown-Tabelle (Argument 2), Liste der Räume mit fast nichts sichtbar.
"""
import json, sys, os
import numpy as np
from PIL import Image

SCHWELLE = 6
FAST_NICHTS = 0.12   # Anteil sichtbarer Strichpixel darunter: "fast nichts"

def main(folder, out_md, draw_dir):
    info = json.load(open(os.path.join(folder, "messung.json"), encoding="utf-8"))
    rows = []
    cache = {}
    for it in info:
        a = np.asarray(Image.open(os.path.join(folder, it["tag"] + "_mit.png")).convert("RGB")).astype(int)
        b = np.asarray(Image.open(os.path.join(folder, it["tag"] + "_ohne.png")).convert("RGB")).astype(int)
        H, W = a.shape[:2]
        sx = it["px"][0] / it["view"][0]
        sy = it["px"][1] / it["view"][1]
        x0, y0, w, h = it["drawing_rect"]
        page = it["page"]
        lang = "de"
        path = os.path.join(draw_dir, "zeichnung_%02d.webp" % page)
        d = Image.open(path).convert("RGBA")
        # Zeichnung auf den Schirm: Rechteck in Schirmpixeln
        rx0, ry0, rw, rh = x0 * sx, y0 * sy, w * sx, h * sy
        alpha_full = np.zeros((H, W), dtype=np.uint8)
        dr = d.resize((max(1, round(rw)), max(1, round(rh))), Image.BILINEAR)
        al = np.asarray(dr)[:, :, 3]
        ix, iy = round(rx0), round(ry0)
        # in den Schirm einsetzen (beschneiden)
        sx0, sy0 = max(ix, 0), max(iy, 0)
        sx1, sy1 = min(ix + al.shape[1], W), min(iy + al.shape[0], H)
        if sx1 > sx0 and sy1 > sy0:
            alpha_full[sy0:sy1, sx0:sx1] = al[sy0 - iy:sy1 - iy, sx0 - ix:sx1 - ix]
        strokes = alpha_full >= 128
        diff = np.abs(a - b).max(axis=2)
        vis = strokes & (diff >= SCHWELLE)
        lum = lambda im: im[:, :, 0] * 0.299 + im[:, :, 1] * 0.587 + im[:, :, 2] * 0.114
        dl = np.abs(lum(a) - lum(b))
        fx, fy, fw, fh = it["field"]
        fm = np.zeros((H, W), dtype=bool)
        fm[max(0, round(fy * sy)):min(H, round((fy + fh) * sy)), max(0, round(fx * sx)):min(W, round((fx + fw) * sx))] = True
        def stat(mask):
            n = int((strokes & mask).sum())
            v = int((vis & mask).sum())
            c = float(dl[vis & mask].mean()) if v else 0.0
            return n, v, c
        tn, tv, tc = stat(np.ones((H, W), dtype=bool))
        bn, bv, bc = stat(fm)
        on, ov, oc = stat(~fm)
        rows.append({"tag": it["tag"], "id": it["id"], "room": it["room"], "aspect": it["aspect"],
                     "total": tn, "vis": tv, "anteil": tv / tn if tn else 0.0, "kontrast": tc,
                     "boden_n": bn, "boden_v": bv, "boden_k": bc, "blatt_n": on, "blatt_v": ov, "blatt_k": oc})
    lines = ["| Raum | Format | Strichpixel | sichtbar | Anteil | Kontrast (Helligkeit 0-255) | Boden: sichtbar/Strich | Blatt: sichtbar/Strich |",
             "|---|---|---|---|---|---|---|---|"]
    for r in rows:
        lines.append("| %s_%02d | %s | %d | %d | %.0f %% | %.0f | %d/%d | %d/%d |" % (
            r["id"], r["room"], r["aspect"], r["total"], r["vis"], r["anteil"] * 100, r["kontrast"],
            r["boden_v"], r["boden_n"], r["blatt_v"], r["blatt_n"]))
    weak = [r for r in rows if r["anteil"] < FAST_NICHTS]
    lines += ["", "Räume mit fast nichts sichtbar (Anteil < %d %% der deckenden Strichpixel):" % int(FAST_NICHTS * 100), ""]
    for r in weak:
        lines.append("- %s_%02d (%s): %.0f %% sichtbar (%d von %d Strichpixeln)" % (r["id"], r["room"], r["aspect"], r["anteil"] * 100, r["vis"], r["total"]))
    if not weak:
        lines.append("- keine")
    open(out_md, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    json.dump(rows, open(out_md.replace(".md", ".json"), "w", encoding="utf-8"), indent=1)
    print("\n".join(lines[-(len(weak) + 3):]))

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3])
