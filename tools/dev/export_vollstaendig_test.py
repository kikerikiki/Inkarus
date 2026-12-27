#!/usr/bin/env python3
"""Lauf N4: Ist alles, was das Spiel laedt, im Release-Export (APK) drin, und wird nichts Ausgeschlossenes geladen?
Drei Pruefungen gegen die gebaute APK:
  1. Jede Datei des Projekts, die nicht per include/exclude_filter ausgeschlossen ist, steht in der APK
     (roh `assets/<pfad>`, importiert `.import` oder Skript/Szene `.remap`; Ordner mit .gdignore zaehlen nicht).
  2. Jeder Pfad, den Code, Szenen, Themen und Daten wortwoertlich nennen (`res://...` oder `textures/...`,
     `audio/...`, `data/...`, `levels/...`), steht - sofern die Datei existiert - in der APK.
  3. Keine ausgeschlossene Datei wird geladen: ihr voller Pfad, bei gebauten Namen (`%s`, `%02d`) ihr Ordnerpfad
     mit Dateiname, kommt in keiner mitgepackten Quelle vor. Ausnahme: der alte Teil `sequences` in story.json
     (wird nicht mehr gespielt) und Werkzeuge unter tools/.
Aufruf: python tools/dev/export_vollstaendig_test.py <apk|aab> [presets.cfg]   (Standard: game/export_presets.example.cfg)
Exit 0 = alles gut."""
import fnmatch, json, os, re, sys, zipfile
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(REPO, "game")
apk = sys.argv[1]
cfg = sys.argv[2] if len(sys.argv) > 2 else os.path.join(G, "export_presets.example.cfg")
# Bewusst ausgeschlossen, im Code nur als Editor-Rueckfall genannt (puzzle_level.gd: fallback_level_path)
ERLAUBT = {"levels/test_basic.txt", "levels/LEGEND.md",
           # Lauf N17: Vorzeichnung nur in PictureSheet, das seit N13 nichts mehr zeichnet
           "textures/bild/vorzeichnung.png"}
ERLAUBTE_ORDNER = {"textures/bild"}
names = set(zipfile.ZipFile(apk).namelist())
# AAB (Lauf N15): die Spieldateien liegen in einem Asset-Paket, `assetPackInstallTime/assets/...`
names |= {n[n.index("/assets/") + 1:] for n in names if n.split("/", 1)[0] in ("base", "assetPackInstallTime") and "/assets/" in n}

def filt(key):
    m = re.search(r'^%s="([^"]*)"' % key, open(cfg, encoding="utf-8").read(), re.M)
    return [x for x in m.group(1).split(",") if x]

inc, exc = filt("include_filter"), filt("exclude_filter")
def excluded(rel):
    return any(fnmatch.fnmatchcase(rel, p) for p in exc)   # der Ausschluss gewinnt (so exportiert Godot)

SKIP_SUFFIX = (".import", ".uid", ".md", ".aseprite")
SKIP_NAMES = {"project.godot", "plugin.cfg", "patchnotes.ini", ".gitattributes", ".gitignore", "export_presets.cfg", "export_presets.ci.cfg", "export_presets.example.cfg", "kiki_Feedback.txt"}
files, ignored_dirs = [], []
for d, ds, fs in os.walk(G):
    ds[:] = [x for x in ds if x != ".godot" and not (d == G and x == "android")]   # android/: Gradle-Bauordner
    if ".gdignore" in fs:
        ds[:] = []
        continue
    for f in fs:
        rel = os.path.relpath(os.path.join(d, f), G).replace("\\", "/")
        if f.endswith(SKIP_SUFFIX) or f in SKIP_NAMES or f == ".gdignore" or rel.startswith("levels/plans/"):
            continue
        files.append(rel)

def in_apk(rel):
    return any(("assets/" + rel + s) in names for s in ("", ".import", ".remap"))

fails = []
# 1. alles Nicht-Ausgeschlossene ist drin
missing = [r for r in files if not excluded(r) and not in_apk(r)]
for r in missing[:40]:
    fails.append("fehlt in der APK: " + r)
print("1. Dateien im Projekt (ohne Ausschluss): %d, davon fehlen: %d" % (sum(1 for r in files if not excluded(r)), len(missing)))

# Quellen, die mitgepackt werden und etwas laden koennen
def source_text(rel):
    p = os.path.join(G, rel)
    t = open(p, encoding="utf-8", errors="ignore").read()
    if rel.endswith((".gd", ".gdshader")):   # Kommentarzeilen laden nichts
        t = "\n".join(l for l in t.split("\n") if not l.lstrip().startswith(("#", "//")))
    if rel == "data/story.json":
        try:
            d = json.load(open(p, encoding="utf-8"))
            for k in ("sequences", "scraps", "order", "_hinweis"):
                d.pop(k, None)
            if isinstance(d.get("bildfolgen"), dict):
                d["bildfolgen"].pop("_hinweis", None)
            t = json.dumps(d, ensure_ascii=False)
        except ValueError:
            pass
    return t

blob = []
for r in files:
    if excluded(r) or not r.endswith((".gd", ".tscn", ".tres", ".json", ".gdshader", ".cfg", ".csv")):
        continue
    if r.startswith("levels/") or r.startswith("addons/"):
        continue
    blob.append(source_text(r))
blob = "\n".join(blob) + "\n" + open(os.path.join(G, "project.godot"), encoding="utf-8", errors="ignore").read()

# 2. wortwoertlich genannte Pfade
pat = re.compile(r'(?:res://)?((?:textures|audio|data|levels|fonts|themes|scenes|shaders|scripts|i18n)/[A-Za-z0-9_./\-]+\.[A-Za-z0-9]+)')
refs = set(m.group(1) for m in pat.finditer(blob))
nref = nmiss = 0
for ref in sorted(refs):
    if os.path.isfile(os.path.join(G, ref)):
        nref += 1
        if ref in ERLAUBT:
            continue
        if excluded(ref):
            fails.append("wird genannt, ist aber ausgeschlossen: " + ref)
        elif not in_apk(ref):
            nmiss += 1
            fails.append("genannt, fehlt in der APK: " + ref)
print("2. Wortwoertlich genannte Pfade, die es im Projekt gibt: %d, davon fehlen/ausgeschlossen: %d" % (nref, nmiss))

# 3. Ausgeschlossenes wird nirgends geladen
exc_files = [r for r in files if excluded(r)]
hits = 0
for r in exc_files:
    base = os.path.basename(r)
    d = os.path.dirname(r)
    if r in ERLAUBT:
        continue
    if r in blob or ("res://" + r) in blob:
        fails.append("ausgeschlossen, aber genannt: " + r); hits += 1
        continue
    gleichnamig = any(os.path.basename(o) == base and not excluded(o) for o in files)
    if base in blob and not gleichnamig and not base.startswith("test_"):
        # nur Namen ab 6 Zeichen zaehlen (kurze Namen wie 01.ogv treffen immer)
        if len(os.path.splitext(base)[0]) >= 6:
            fails.append("ausgeschlossen, Dateiname kommt in geladenem Code vor: " + r); hits += 1
# ausgeschlossene Ordner als Ganzes
exc_dirs = sorted(set(os.path.dirname(r) for r in exc_files))
ganz = [d for d in sorted(set(exc_dirs)) if not any((not excluded(r)) and r.startswith(d + "/") for r in files)
        and not any(o == d or d.startswith(o + "/") for o in [])]
top = [d for d in ganz if not any(d.startswith(o + "/") for o in ganz)]
for d in top:
    if (d + "/") in blob and d not in ERLAUBTE_ORDNER:
        fails.append("Ordner ausgeschlossen, aber im Code genannt: " + d + "/"); hits += 1
print("3. Ausgeschlossene Dateien: %d in %d Ordnern, Treffer im Code: %d" % (len(exc_files), len(top), hits))
print("   Ausgeschlossene Ordner:", ", ".join(top))

if fails:
    print("\nFEHLER (%d):" % len(fails))
    for f in fails[:80]:
        print("  FAIL", f)
    sys.exit(1)
print("OK: alles, was geladen wird, ist in der APK; nichts Geladenes ist ausgeschlossen.")
