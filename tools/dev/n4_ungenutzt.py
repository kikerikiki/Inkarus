#!/usr/bin/env python3
"""Lauf N4: Welche Dateien einer APK kommen im Spiel nirgends als Pfad vor? Sucht den vollen Pfad, den
Pfad ohne Endung (fuer Muster wie "%s_%02d") und den Dateinamen ohne Endung in allen .gd .tscn .tres .json .cfg .csv
.godot-freien Textdateien. Ausgabe: je Ordner Anzahl und Groesse der Treffer ohne jede Erwaehnung.
Aufruf: python tools/dev/n4_ungenutzt.py <apk> [min_kb]"""
import os, re, sys, zipfile, hashlib, collections
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
G = os.path.join(REPO, "game")
apk = sys.argv[1]
minkb = float(sys.argv[2]) if len(sys.argv) > 2 else 0
text = []
for d, ds, fs in os.walk(G):
    ds[:] = [x for x in ds if x != ".godot"]
    for f in fs:
        if f.endswith((".gd", ".tscn", ".tres", ".json", ".cfg", ".csv", ".gdshader", ".godot", ".txt", ".md")) and "levels/plans" not in d.replace("\\", "/"):
            if "/levels/rooms" in d.replace("\\", "/"):
                continue
            try:
                text.append(open(os.path.join(d, f), encoding="utf-8", errors="ignore").read())
            except OSError:
                pass
blob = "\n".join(text)
src = {}
for d, ds, fs in os.walk(G):
    ds[:] = [x for x in ds if x != ".godot"]
    for f in fs:
        if f.endswith(".import"):
            p = os.path.join(d, f[:-7]).replace("\\", "/")[len(G) + 1:]
            src[hashlib.md5(("res://" + p).encode()).hexdigest()] = p
z = zipfile.ZipFile(apk)
ents = []
for i in z.infolist():
    n = i.filename
    if n.startswith("assets/.godot/imported/"):
        m = re.search(r"-([0-9a-f]{32})\.", n)
        s = src.get(m.group(1)) if m else None
        if s: ents.append((s, i.compress_size))
        elif not n.endswith(("md5", "mp3str", "oggstr", ".fontdata", ".scn")): ents.append(("?" + n, i.compress_size))
    elif n.startswith("assets/") and not n.startswith("assets/.godot/") and not n.endswith((".import", ".uid", ".remap")):
        ents.append((n[len("assets/"):], i.compress_size))
agg = collections.defaultdict(lambda: [0, 0, []])
for p, sz in ents:
    stem = os.path.splitext(p)[0]
    base = os.path.splitext(os.path.basename(p))[0]
    used = p in blob or stem in blob
    if not used:
        k = os.path.dirname(p)
        dyn = (k + "/") in blob or ("res://" + k) in blob
        key = ("dyn " if dyn else "NIE ") + k
        agg[key][0] += 1; agg[key][1] += sz; agg[key][2].append((p, sz))
print("| Ordner (dyn = Ordnerpfad kommt im Code vor, Name wird gebaut; NIE = Ordner kommt nirgends vor) | Dateien ohne Pfadtreffer | gepackt (MB) |\n|---|---:|---:|")
for k, v in sorted(agg.items(), key=lambda x: -x[1][1]):
    if v[1] >= minkb * 1000:
        print("| `%s` | %d | %.2f |" % (k, v[0], v[1] / 1e6))
print("\nSumme ohne Pfadtreffer: %.1f MB in %d Dateien" % (sum(v[1] for v in agg.values()) / 1e6, sum(v[0] for v in agg.values())))
