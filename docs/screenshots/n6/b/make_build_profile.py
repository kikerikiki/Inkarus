"""Erzeugt tools/template/build_profile.gdbuild (Godot-Build-Profil) aus dem Projekt.

Nachbau der Editor-Funktion "Detect from Project" (editor/settings/editor_build_profile.cpp),
die es in Godot 4.6.1 nur im Editor-Fenster gibt. Bewusst vorsichtiger als der Editor:
- Nur Klassen unter Node oder Resource werden je abgeschaltet; alles andere (Server,
  Singletons, RefCounted-Helfer wie JSON, RegEx, Thread) bleibt.
- Als "benutzt" gilt jedes Wort, das irgendwo in einer Text- oder Binärdatei des Projekts
  (game/ und die importierten Dateien in game/.godot/imported) als Klassenname vorkommt,
  dazu Eltern und Eigenschaftstypen (bis zum Fixpunkt; der Editor nimmt nur Eltern und
  ausdrücklich gemeldete Abhängigkeiten).
- Ganze Familien bleiben immer (FORCE_SUBSTR), ebenso die Editor-Pflichtklassen
  InputEvent, MainLoop, StyleBox samt Erben.

Aufruf (Repo-Wurzel):
  "$G" --headless --dump-extension-api    (im Ordner build/n6/b/api)
  python docs/screenshots/n6/b/make_build_profile.py build/n6/b/api/extension_api.json game tools/template/build_profile.gdbuild game/.godot/imported
  (Profil liegt bewusst nicht in game/: sonst meldet export_vollstaendig_test.py es als fehlend)
"""
import json, os, re, sys

api_path, game_dir, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
extra_dirs = sys.argv[4:]
api = json.load(open(api_path, encoding="utf-8"))
classes = {c["name"]: c for c in api["classes"]}
parent = {n: c.get("inherits") for n, c in classes.items()}

def ancestors(n):
    while n:
        yield n
        n = parent.get(n)

def under(n, base):
    return base in ancestors(n)

WORD = re.compile(rb"[A-Z][A-Za-z0-9_]+")
tokens = set()
scan = [game_dir] + extra_dirs
for root_dir in scan:
    for root, dirs, files in os.walk(root_dir):
        dirs[:] = [d for d in dirs if d not in (".git", ".godot")]  # Editor-Caches nicht; importierte Dateien als eigener Scan-Ordner
        for f in files:
            if f == "build_profile.gdbuild":
                continue  # eigene Ausgabe nicht mitlesen
            p = os.path.join(root, f)
            if os.path.getsize(p) > 64 * 1024 * 1024:
                continue
            ext = f.rsplit(".", 1)[-1].lower()
            # Bild-/Ton-/Videodaten enthalten keine Klassennamen
            if ext in ("png", "webp", "jpg", "ogg", "ogv", "ttf", "otf", "ctex"):
                continue
            try:
                data = open(p, "rb").read()
            except OSError:
                continue
            for m in WORD.findall(data):
                tokens.add(m.decode("ascii", "ignore"))

FORCE_SUBSTR = ["Font", "TextServer", "Audio", "Video", "Texture", "Image", "Shader", "Material",
                "Translation", "Theme", "StyleBox", "Tween", "Gradient", "Curve", "Noise", "Animation",
                "Input", "Viewport", "Window", "World", "Environment", "Canvas", "Placeholder", "Missing",
                "PackedScene", "Label", "Button", "Container", "Timer", "Script", "Atlas", "Camera2D",
                "Particles", "Mesh2D", "Polygon2D", "Line2D", "Sprite2D", "BitMap"]
HARDCODED = ["InputEvent", "MainLoop", "StyleBox"]
# Im Zweifel drin: Engine-Innereien, die nicht über Projektdateien sichtbar werden
FORCE_NAMES = ["GDExtension", "CryptoKey", "X509Certificate", "ResourcePreloader", "BackBufferCopy", "MultiMesh"]

# GUI-Klassen benutzen einander intern (ScrollContainer -> VScrollBar, OptionButton -> PopupMenu,
# Signale werden über ClassDB nachgeschlagen). Darum bleibt alles unter Control/Window/Viewport
# und alle Meshes, bis auf eigenständige Editor-artige Widgets, die nichts anderes braucht.
KEEP_UNDER = ["Control", "Viewport", "Window", "Mesh"]
GUI_DROP = ["CodeEdit", "CodeHighlighter", "GraphEdit", "GraphElement", "FileDialog", "ColorPicker",
            "ColorPickerButton", "ColorPalette", "SpinBox", "MenuBar", "ItemList"]
used = set(t for t in tokens if t in classes)
for n in classes:
    if n not in GUI_DROP and any(under(n, k) for k in KEEP_UNDER):
        used.add(n)
    if any(s in n for s in FORCE_SUBSTR):
        used.add(n)
    if n in FORCE_NAMES or any(under(n, h) for h in HARDCODED):
        used.add(n)

def type_names(t):
    if not t:
        return []
    out = []
    for part in re.split(r"[,:/ ]", t.replace("typedarray::", "").replace("enum::", "")):
        if part in classes:
            out.append(part)
    return out

changed = True
while changed:
    changed = False
    for n in list(used):
        c = classes.get(n)
        if not c:
            continue
        deps = set(ancestors(n))
        for pr in c.get("properties", []):
            deps.update(type_names(pr.get("type")))
        new = deps - used
        if new:
            used |= new
            changed = True

disabled = []
for n, c in sorted(classes.items()):
    if c.get("api_type") != "core" or n.startswith("Editor") or n in used:
        continue
    if not (under(n, "Node") or under(n, "Resource")):
        continue
    p = parent.get(n)
    if any(g in ancestors(n) for g in GUI_DROP) and n not in GUI_DROP:
        continue  # Erbe einer abgeschalteten GUI-Wurzel: fällt mit ihr weg
    if p is None or p in used:
        disabled.append(n)

profile = {
    "type": "build_profile",
    "disabled_classes": disabled,
    "disabled_build_options": {
        "disable_3d": True,
        "disable_navigation_2d": True,
        "disable_navigation_3d": True,
        "disable_physics_2d": True,
        "disable_physics_3d": True,
        "disable_xr": True,
        "module_openxr_enabled": False,
        "module_godot_physics_2d_enabled": False,
        "module_godot_physics_3d_enabled": False,
        "module_jolt_physics_enabled": False,
        "module_text_server_fb_enabled": False,
        "module_msdfgen_enabled": False,
        "brotli": False,
        "graphite": False,
    },
}
out = OUT
with open(out, "w", encoding="utf-8", newline="\n") as fh:
    json.dump(profile, fh, indent="\t", sort_keys=False)
    fh.write("\n")
print(f"{len(classes)} Klassen, {len(used & set(classes))} benutzt/behalten, {len(disabled)} Wurzeln abgeschaltet -> {out}")
