#!/usr/bin/env python
"""Lauf N1, Strang H: Heftseiten von Welt 1 (Teil 1A).

Zwei Schritte, beide nur Vorberechnung (nichts davon läuft im Spiel):

  python -I tools/dev/n1_heftseiten_lage.py webp  <Quellordner> <Spielordner>
      Wandelt die 13 Seiten in WebP (Qualität 90, mit Alpha) nach
      game/textures/map/heftseiten/heftseite_NN.webp (und die kleine Fassung). Optional als
      weitere Argumente die Seitennummern, die neu erzeugt werden sollen (Lauf N2: nur 13).
      Seite 13 hat seit Lauf N2 dieselbe Bildgröße wie die anderen, ihre deckende Fläche ist
      nur 271 Bildpunkte breit (BODY_13); einen Ausschnitt gibt es nicht mehr.

  python -I tools/dev/n1_heftseiten_lage.py lage <Quellordner> <lage_dump.json> <Ausgabe.gd> [Tabelle.md]
      Rechnet je Level EINMAL die feste Lage der Seite (Versatz, Drehung, Seitenbreite):
      Erlaubt sind Versatz <= 12 % der Seitenbreite, Drehung <= 8 Grad, und die Bedingung aus
      Lauf W1 (Klecks, Zahl, Haken, Sterne, Inky mit >= 24 px Rand ganz auf der opaken Fläche,
      gerechnet für alle drei Seitenverhältnisse mit dem größten möglichen Inhalt). Lauf N2:
      Die "3." oben links auf Seite 13 (FREI_13) bleibt frei von Klecks, Zahl, Haken, Sternen und
      Inky (eigene und Nachbarn), sonst ist die Lage unzulässig. Mit `nur=w01_13` (als letztes
      Argument) wird nur dieses Level gerechnet und die Zeile in der .gd ersetzt. Unter diesen
      Lagen gewinnt die, bei der am wenigsten Zeichnung (`NN_name_inhalt.png`) verdeckt ist: vom
      eigenen Inhalt des Levels (Gewicht 1) und, mit Gewicht 0,6, von den Klecksen der
      Nachbarn und den Seiten der höheren Level (die liegen obenauf). Von oben nach unten
      gerechnet, damit die höheren Seiten schon feststehen. `lage_dump.json` schreibt
      tools/dev/n1_lage_dump.gd.

Die Zahlen in BODY unten müssen mit game/scripts/ui/map_pages.gd übereinstimmen (der Test
tools/dev/w1_karte_view_test.gd prüft sie gegen die Bilder).
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

NAMES = ["01_erste_skizze", "02_storyboard_1", "03_entwuerfe", "04_storyboard_2", "05_daten",
         "06_wegradiert", "07_nachgezeichnet", "08_neue_figur", "09_kalender", "10_hergegeben",
         "11_abgebrochen", "12_letzte_seite", "13_herausgerissen"]
# Opake Fläche der Seiten 1 bis 12 (Alpha >= 250), in Bildpixeln.
BODY_NORMAL = (102, 102, 656, 876)
SPRITE = (860, 1100)
OFFSET_MAX = 0.12
ROT_MAX = 8.0
MARGIN = 24.0
REF_WIDTH = 720.0
START_FRACTION = 0.37
MAX_FRACTION = 0.40
W_OTHER = 0.6
KLEIN = 0.7
# Seite 13 (Lauf N2): deckende Fläche an der engsten Stelle 271 breit (x 102..372, y 102..977).
BODY_13 = (102, 102, 271, 876)
# Die "3." im Bild (Rechteck x0, y0, x1, y1), mit Luft: dieses Rechteck muss frei bleiben.
FREI_13 = (153 - 14, 168 - 14, 176 + 14, 189 + 14)


# ------------------------------------------------------------------ Schritt 1: WebP

def cmd_webp(src_dir, game_dir, only=None):
    out_dir = os.path.join(game_dir, "textures", "map", "heftseiten")
    os.makedirs(out_dir, exist_ok=True)
    for i, name in enumerate(NAMES, 1):
        if only and i not in only:
            continue
        im = Image.open(os.path.join(src_dir, name + ".png")).convert("RGBA")
        assert im.size == SPRITE, (name, im.size)
        im.save(os.path.join(out_dir, "heftseite_%02d.webp" % i), "WEBP", quality=90, method=6)
        # Kleine Fassung (0,7): Levelkarte, Zettel im Raum und Vorschau in den Notizen. Die große
        # Fassung wird nur geladen, solange eine Seite groß geöffnet ist (Speicher).
        small = im.resize((round(im.width * KLEIN), round(im.height * KLEIN)), Image.LANCZOS)
        small.save(os.path.join(out_dir, "heftseite_%02d_klein.webp" % i), "WEBP", quality=90, method=6)
    for i in range(1, 14):
        p = os.path.join(out_dir, "heftseite_%02d.webp" % i)
        print(os.path.basename(p), os.path.getsize(p) // 1024, "KB")


# ------------------------------------------------------------------ Schritt 2: Lage

def quads_of(points):
    """Die Eckpunkte (vier je Rechteck) als Array (Q, 4, 2)."""
    p = np.array(points, dtype=float)
    return p.reshape(-1, 4, 2)


def inside_quads(pts, quads):
    """Maske der Punkte (N, 2), die in mindestens einem der (konvexen) Vierecke liegen."""
    if len(quads) == 0:
        return np.zeros(len(pts), bool)
    out = np.zeros(len(pts), bool)
    for q in quads:
        ok = np.ones(len(pts), bool)
        sign = None
        for k in range(4):
            a = q[k]
            b = q[(k + 1) % 4]
            e = b - a
            cr = e[0] * (pts[:, 1] - a[1]) - e[1] * (pts[:, 0] - a[0])
            if sign is None:
                # Drehsinn aus dem Viereck selbst
                area = 0.0
                for j in range(4):
                    u, v = q[j], q[(j + 1) % 4]
                    area += u[0] * v[1] - v[0] * u[1]
                sign = 1.0 if area >= 0 else -1.0
            ok &= cr * sign >= 0
        out |= ok
    return out


def rot_mat(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return np.array([[c, -s], [s, c]])


def margin_of(points, body_wh, offset, rot_deg, fraction, width):
    """Wie MapPages.margin_of: kleinster Abstand der Punkte zum Rand der opaken Fläche (px bei 720)."""
    s = fraction * width / body_wh[0]
    hw, hh = body_wh[0] * s * 0.5, body_wh[1] * s * 0.5
    q = (np.array(points) - offset) @ rot_mat(-rot_deg).T      # Vektor.rotated(-rot): Zeile mal R(-rot)^T
    d = np.minimum.reduce([q[:, 0] + hw, hw - q[:, 0], q[:, 1] + hh, hh - q[:, 1]])
    return float(d.min()) * REF_WIDTH / width


class Page:
    """Zeichnungspunkte einer Seite (Bildpixel relativ zur Mitte der opaken Fläche) mit Gewicht."""

    def __init__(self, ink_img, body, step=3):
        x, y, w, h = body
        sub = ink_img[y:y + h:step, x:x + w:step].astype(float)
        # Zeichnung ist dünn: ein wenig weichzeichnen, damit der Schnitt mit dem Rand nicht daneben liegt
        ys, xs = np.nonzero(sub > 24)
        self.w = sub[ys, xs] / 255.0
        self.xy = np.stack([xs * step + step / 2.0 - w / 2.0, ys * step + step / 2.0 - h / 2.0], 1)
        self.body = (x, y, w, h)
        self.total = float(self.w.sum())


def load_ink(src_dir, page_no):
    return np.array(Image.open(os.path.join(src_dir, NAMES[page_no - 1] + "_inhalt.png")).convert("L"))


def cost_of(page, scale, offset, rot, own, others, above, width_scale_unused=None):
    """Anteil verdeckter Zeichnung (eigener Inhalt zählt voll, der Rest mit W_OTHER)."""
    pts = (page.xy * scale) @ rot_mat(rot).T + offset
    m_own = inside_quads(pts, own)
    m_oth = inside_quads(pts, others)
    for (c, rdeg, hw, hh) in above:
        q = (pts - c) @ rot_mat(-rdeg).T
        m_oth |= (np.abs(q[:, 0]) <= hw) & (np.abs(q[:, 1]) <= hh)
    m_oth &= ~m_own
    return (page.w[m_own].sum() + W_OTHER * page.w[m_oth].sum()) / max(page.total, 1e-9), \
        page.w[m_own].sum() / max(page.total, 1e-9), \
        1.0 - (page.w[m_own | m_oth].sum() / max(page.total, 1e-9))


def frei_points(body, step=3):
    """Raster über dem freizuhaltenden Rechteck (FREI_13), Bildpixel relativ zur Mitte der deckenden Fläche."""
    x0, y0, x1, y1 = FREI_13
    cx, cy = body[0] + body[2] / 2.0, body[1] + body[3] / 2.0
    xs = np.arange(x0, x1 + 0.1, step)
    ys = np.arange(y0, y1 + 0.1, step)
    return np.array([[x - cx, y - cy] for y in ys for x in xs])


def cmd_lage(src_dir, dump_path, out_gd, table_md=None, nur=None):
    dump = json.load(open(dump_path))
    path = dump["path"]
    bonus = dump["bonus"]
    widths = [720, 960]
    wweight = {720: 2.0, 960: 1.0}          # 9:16 und 9:22 haben die Breite 720, 3:4 die Breite 960
    views = {int(k): v for k, v in dump["views"].items()}
    order = list(reversed(path)) + [bonus]    # von oben (höchstes Level) nach unten
    if nur:
        order = [nur]
    pages = {}
    bodies = {}
    for lid in path + [bonus]:
        no = int(lid.split("_")[1])
        if no == 13:
            body = BODY_13
        else:
            body = BODY_NORMAL
        bodies[lid] = body
        if not nur or lid == nur:
            pages[lid] = Page(load_ink(src_dir, no), body)
    chosen = {}
    report = []

    def level_data(w, lid):
        v = views[w]
        return np.array(v[lid]["center"]), quads_of(v[lid]["content"])

    for lid in order:
        body = bodies[lid]
        pg = pages[lid]
        frei = frei_points(body)
        best = None
        # Die schmale Seite 13 darf breiter werden (bis 0,5, siehe DECISIONS), die anderen bis 0,40.
        top_fraction = MAX_FRACTION
        for fraction in np.arange(START_FRACTION, top_fraction + 1e-9, 0.01):
            fraction = round(float(fraction), 2)
            per_w = {}
            for w in widths:
                c_i, q_own = level_data(w, lid)
                own_pts = q_own.reshape(-1, 2)
                bw = fraction * w
                s = bw / body[2]
                # Nachbarn und höhere Seiten, nur was in Reichweite ist
                others = []
                for oid in path:
                    if oid == lid:
                        continue
                    c_j, q_j = level_data(w, oid)
                    if np.abs(c_j - c_i).max() < 420:
                        others.append(q_j + (c_j - c_i))
                others = np.concatenate(others) if others else np.zeros((0, 4, 2))
                # Für die freie "3." zählen alle Level in Reichweite der ganzen (hohen) Seite.
                far = []
                for oid in path:
                    if oid != lid:
                        c_j, q_j = level_data(w, oid)
                        if np.abs(c_j - c_i).max() < 1000:
                            far.append(q_j + (c_j - c_i))
                far = np.concatenate(far) if far else np.zeros((0, 4, 2))
                above = []
                if lid != bonus:
                    for oid in path:
                        if int(oid.split("_")[1]) <= int(lid.split("_")[1]):
                            continue
                        c_j, _ = level_data(w, oid)
                        if np.abs(c_j - c_i).max() > 520 or oid not in chosen:
                            continue
                        ox, oy, rot_j, f_j = chosen[oid]
                        bw_j = f_j * w
                        s_j = bw_j / bodies[oid][2]
                        off_j = np.array([ox, oy]) * bw_j
                        above.append((c_j - c_i + off_j, rot_j,
                                      bodies[oid][2] * s_j * 0.5, bodies[oid][3] * s_j * 0.5))
                per_w[w] = (own_pts, q_own, others, above, bw, s, far)

            def evaluate(ox, oy, rot):
                total = 0.0
                detail = {}
                for w in widths:
                    own_pts, q_own, others, above, bw, s, far = per_w[w]
                    off = np.array([ox, oy]) * bw
                    m = margin_of(own_pts, body[2:], off, rot, fraction, w)
                    if m < MARGIN:
                        return None
                    if lid == bonus:
                        # Die "3." oben links muss frei bleiben (eigener Inhalt und Nachbarn).
                        fp = (frei * s) @ rot_mat(rot).T + off
                        if inside_quads(fp, q_own).any() or inside_quads(fp, far).any():
                            return None
                    cst, own_cov, vis = cost_of(pg, s, off, rot, q_own, others, above)
                    total += wweight[w] * cst
                    detail[w] = (m, own_cov, vis)
                total /= sum(wweight.values())
                total += 0.004 * (abs(ox) / OFFSET_MAX + abs(oy) / OFFSET_MAX + abs(rot) / ROT_MAX)
                return total, detail

            cand = []
            for ox in np.linspace(-OFFSET_MAX, OFFSET_MAX, 7):
                for oy in np.linspace(-OFFSET_MAX, OFFSET_MAX, 7):
                    for rot in np.linspace(-ROT_MAX, ROT_MAX, 5):
                        r = evaluate(float(ox), float(oy), float(rot))
                        if r is not None:
                            cand.append((r[0], float(ox), float(oy), float(rot), r[1]))
            if not cand:
                continue
            cand.sort(key=lambda t: t[0])
            # Verfeinern um die drei besten
            top = cand[:3]
            for (_, bx, by, br, _) in top:
                for st in (0.02, 0.01, 0.005):
                    for _ in range(2):
                        improved = False
                        for dx in (-st, 0, st):
                            for dy in (-st, 0, st):
                                for dr in (-st / OFFSET_MAX * ROT_MAX * 0.5, 0, st / OFFSET_MAX * ROT_MAX * 0.5):
                                    nx, ny, nr = bx + dx, by + dy, br + dr
                                    if abs(nx) > OFFSET_MAX or abs(ny) > OFFSET_MAX or abs(nr) > ROT_MAX:
                                        continue
                                    r = evaluate(nx, ny, nr)
                                    if r is not None and r[0] < min(c[0] for c in cand) - 1e-12:
                                        cand.append((r[0], nx, ny, nr, r[1]))
                                        bx, by, br = nx, ny, nr
                                        improved = True
                        if not improved:
                            break
            cand.sort(key=lambda t: t[0])
            best = (fraction,) + cand[0]
            break      # kleinste Seitenbreite, bei der es geht
        if best is None:
            sys.exit("keine zulässige Lage für " + lid)
        fraction, cost, ox, oy, rot, detail = best
        # auf Tausendstel runden und noch einmal prüfen
        ox, oy, rot = round(ox, 4), round(oy, 4), round(rot, 2)
        chosen[lid] = (ox, oy, rot, fraction)
        row = {"id": lid, "ox": ox, "oy": oy, "rot": rot, "fraction": fraction}
        for w in widths:
            row["margin%d" % w], row["own%d" % w], row["vis%d" % w] = detail[w]
        report.append(row)
        print("%s  ox %+.4f oy %+.4f rot %+.2f f %.2f | Rand %s | eigener Inhalt verdeckt %s %% | sichtbar %s %%" % (
            lid, ox, oy, rot, fraction,
            "/".join("%.1f" % detail[w][0] for w in widths),
            "/".join("%.1f" % (detail[w][1] * 100) for w in widths),
            "/".join("%.0f" % (detail[w][2] * 100) for w in widths)))

    ids = path + [bonus]
    if nur:
        ox, oy, rot, fr = chosen[nur]
        txt = open(out_gd, encoding="utf-8").read()
        import re as _re
        new = '\t"%s": [%s, %s, %s, %s],' % (nur, repr(ox), repr(oy), repr(rot), repr(fr))
        txt, n = _re.subn(r'\t"%s": \[[^\]]*\],' % nur, new.replace("\\", "\\\\"), txt)
        assert n == 1
        open(out_gd, "w", encoding="utf-8", newline="\n").write(txt)
        print("Zeile ersetzt in", out_gd)
        return report
    with open(out_gd, "w", encoding="utf-8", newline="\n") as f:
        f.write("class_name MapPagesLage\nextends RefCounted\n\n")
        f.write("## ERZEUGT von tools/dev/n1_heftseiten_lage.py (Lauf N1, Strang H): feste Lage der Heftseite\n")
        f.write("## je Level von Welt 1, einmal gerechnet, nichts davon zur Laufzeit.\n")
        f.write("## [Versatz x, Versatz y (Anteile der Seitenbreite, hoechstens 0,12), Drehung (Grad,\n")
        f.write("## hoechstens 8), Breite der opaken Flaeche als Anteil der Bildschirmbreite].\n\n")
        f.write("const LAGE := {\n")
        for lid in ids:
            ox, oy, rot, fr = chosen[lid]
            f.write('\t"%s": [%s, %s, %s, %s],\n' % (lid, repr(ox), repr(oy), repr(rot), repr(fr)))
        f.write("}\n")
    print("geschrieben:", out_gd)
    if table_md:
        with open(table_md, "w", encoding="utf-8", newline="\n") as f:
            f.write("| Level | Seite | Versatz x | Versatz y | Drehung (Grad) | Breite (% Schirm) | kleinster Rand 720/960 (px) | eigener Inhalt deckt Zeichnung (%) 720/960 | Zeichnung sichtbar (%) 720/960 |\n")
            f.write("|---|---|---|---|---|---|---|---|---|\n")
            for r in report:
                no = int(r["id"].split("_")[1])
                f.write("| %s | %d | %+.1f %% | %+.1f %% | %+.1f | %.0f | %.1f / %.1f | %.1f / %.1f | %.0f / %.0f |\n" % (
                    r["id"], no, r["ox"] * 100, r["oy"] * 100, r["rot"], r["fraction"] * 100,
                    r["margin720"], r["margin960"], r["own720"] * 100, r["own960"] * 100,
                    r["vis720"] * 100, r["vis960"] * 100))
        print("Tabelle:", table_md)


if __name__ == "__main__":
    if len(sys.argv) >= 4 and sys.argv[1] == "webp":
        cmd_webp(sys.argv[2], sys.argv[3], [int(x) for x in sys.argv[4:]] or None)
    elif len(sys.argv) >= 5 and sys.argv[1] == "lage":
        extra = sys.argv[5:]
        nur = None
        if extra and extra[-1].startswith("nur="):
            nur = extra.pop().split("=", 1)[1]
        cmd_lage(sys.argv[2], sys.argv[3], sys.argv[4], extra[0] if extra else None, nur)
    else:
        print(__doc__)
        sys.exit(2)
