"""Welche Dateien unter game/textures/ laedt das Spiel? (Runde 6, Phase 0)
Durchsucht Szenen, Scripts, Themes, Ressourcen und Daten nach Pfaden und
kennt die zur Laufzeit zusammengesetzten: die Animations-Strips eines Skins
(<anim_dir>/<anim>.png, Namen aus meta.json) und die Story-Bilder.
Aufruf: python tools/dev/texture_usage.py [--list]"""
import glob, json, os, re, sys

GAME = os.path.join(os.path.dirname(__file__), "..", "..", "game")
TEX = os.path.join(GAME, "textures")
files = []
for root, _dirs, names in os.walk(TEX):
    for n in names:
        if n.endswith(".import"):
            continue
        files.append(os.path.relpath(os.path.join(root, n), GAME).replace(os.sep, "/"))

text = ""
for root, dirs, names in os.walk(GAME):
    dirs[:] = [d for d in dirs if d not in (".godot", "textures", "android")]
    for n in names:
        if n.endswith((".gd", ".tscn", ".tres", ".json", ".godot", ".cfg", ".gdshader", ".txt", ".level")):
            try:
                text += open(os.path.join(root, n), encoding="utf-8", errors="replace").read() + "\n"
            except OSError:
                pass

used = set()
for m in re.finditer(r'res://(textures/[^"\r\n]+?)(?=")', text):
    used.add(m.group(1))
# Laufzeit: Skin-Strips
for meta in glob.glob(os.path.join(TEX, "**", "meta.json"), recursive=True):
    d = os.path.relpath(os.path.dirname(meta), GAME).replace(os.sep, "/")
    used.add(d + "/meta.json")
    try:
        for anim in json.load(open(meta, encoding="utf-8")).get("anims", {}):
            used.add(f"{d}/{anim}.png")
    except ValueError:
        pass

# Lauf S1: Texturen und Effekt-Streifen der Skins bindet Skins/SkinFx zur Laufzeit nach Namen
for f in files:
    if f.startswith("textures/player/skins/"):
        used.add(f)

unused = sorted((f for f in files if f not in used), key=lambda f: -os.path.getsize(os.path.join(GAME, f)))
size = lambda fs: sum(os.path.getsize(os.path.join(GAME, f)) for f in fs)
print(f"{len(files)} Dateien, {size(files)/1e6:.1f} MB; benutzt {len(files)-len(unused)}, "
      f"unbenutzt {len(unused)} mit {size(unused)/1e6:.1f} MB")
missing = sorted(u for u in used if u not in files and not u.endswith("/"))
if missing:
    print("VERWIESEN, ABER NICHT DA:", missing[:12])
if "--list" in sys.argv:
    for f in unused:
        print(f"{os.path.getsize(os.path.join(GAME, f))/1e3:8.0f} KB  {f}")
    print("--- benutzt")
    for f in sorted((f for f in files if f in used), key=lambda f: -os.path.getsize(os.path.join(GAME, f))):
        print(f"{os.path.getsize(os.path.join(GAME, f))/1e3:8.0f} KB  {f}")
