"""Uebergabepaket fuer die Regie (Runde 6): handoff/r6_phase<N>.zip, unter 10 MB.
Inhalt: Bericht, game/levels/ (ohne Archive), tools/solver/, puzzle_rules.gd,
docs/LEVELS.md, challenge.json (wenn vorhanden) und JPGs aus build/handoff_shots/.
Aufruf: python tools/dev/make_handoff.py <N>"""
import glob, os, sys, zipfile

n = sys.argv[1]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
os.chdir(root)
os.makedirs("handoff", exist_ok=True)
out = f"handoff/r6_phase{n}.zip"
want = glob.glob(f"docs/reports/R6_phase{n}*.md") + ["docs/LEVELS.md", "game/scripts/puzzle/puzzle_rules.gd"]
for base in ("game/levels", "tools/solver"):
    for r, dirs, names in os.walk(base):
        dirs[:] = [d for d in dirs if not d.startswith("_") and d != "__pycache__"]
        for name in names:
            if name.endswith((".pyc",)) or name.startswith(".rooms_cache") or name.startswith(".curve_cache"):
                continue
            want.append(os.path.join(r, name).replace(os.sep, "/"))
for extra in ("build/challenge.json", "tools/solver/challenge.json"):
    if os.path.exists(extra):
        want.append(extra)
want += [p.replace(os.sep, "/") for p in glob.glob("build/handoff_shots/*.jpg")]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for p in sorted(set(want)):
        if os.path.exists(p):
            z.write(p)
size = os.path.getsize(out) / 1e6
print(f"{out}: {len(set(want))} Dateien, {size:.2f} MB")
assert size < 10, "Paket ueber 10 MB"
