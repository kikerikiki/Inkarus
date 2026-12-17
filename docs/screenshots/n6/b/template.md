# Lauf N6, Strang B: eigenes Android-Template (arm64, Release)

## Ergebnis

| | Standard-Template 4.6.1 | eigenes Template | Unterschied |
|---|---|---|---|
| `lib/arm64-v8a/libgodot_android.so` entpackt | 69 225 840 B (69,2 MB) | 38 097 920 B (38,1 MB) | −31,1 MB (−45 %) |
| dieselbe Datei gepackt in der APK | 23 256 725 B (23,3 MB) | 13 004 085 B (13,0 MB) | −10,3 MB |
| Release-APK (`Android Release`, gleicher Stand `99d1047f`) | 105 341 601 B (105,3 MB) | 95 089 313 B (95,1 MB) | −10,3 MB (−9,7 %) |

Beide APKs wurden mit demselben Preset, denselben Filtern und derselben Signatur gebaut, nur
`custom_template/release` war verschieden (`build/n6/b/b_std.apk` und `build/n6/b/b_test.apk`).

Das Template liegt unter `C:\dev\Inkarus\build\n6\b\template\android_release.apk` (15,4 MB, nur arm64).
`build/` ist gitignored: das Template ist nicht im Repo.

## Wichtig: ohne Swappy

Godot 4.6.1 verlangt für Android-Bauten die Bibliothek **Swappy** (Frame-Pacing von Google). Sie wird mit
`python misc/scripts/install_swappy_android.py` von `github.com/godotengine/godot-swappy/releases` geladen. Dieser
Download war nicht erlaubt, deshalb ist das Template mit `swappy=no` gebaut. Godot warnt dazu: ohne Swappy ruckelt
die Bildrate auf Android eher. Im Emulator war das nicht zu beurteilen (Software-Grafik). **Vor einer Veröffentlichung
mit diesem Template sollte Kiki den Swappy-Download erlauben und neu bauen** (`SWAPPY=yes bash build_android.sh`,
vorher das Swappy-Skript). Das ändert die Größe kaum (Swappy ist klein).

## Schalter

Aufruf: `docs/screenshots/n6/b/build_android.sh` (im Godot-Quellordner ausführen bzw. Pfad anpassen).

```
scons platform=android target=template_release arch=arm64 production=yes
  disable_3d=yes optimize=size lto=full debug_symbols=no swappy=no
  build_profile=tools/template/build_profile.gdbuild
  module_{bmp,camera,csg,dds,enet,fbx,gltf,gridmap,hdr,interactive_music,jsonrpc,ktx,
          lightmapper_rd,mobile_vr,mp3,multiplayer,navigation_2d,navigation_3d,objectdb_profiler,
          raycast,tga,tinyexr,upnp,vhacd,webrtc,websocket,webxr,xatlas_unwrap,zip,meshoptimizer,
          cvtt,betsy}_enabled=no
```

Das Profil schaltet zusätzlich ab: `disable_navigation_2d/3d`, `disable_physics_2d/3d`, `disable_xr`, OpenXR,
Godot-Physik 2D/3D, Jolt, den Fallback-Textserver, msdfgen, brotli (nur für WOFF2), graphite.

**Bleibt drin:** gdscript, Theora, Ogg/Vorbis, WebP, JPG, SVG (Textserver nutzt es für Farb-Emoji), ASTC
(astcenc), Basis Universal (351 Texturen mit `compress/mode=4`), bcdec, etcpak, freetype, **Advanced-Textserver**
(HarfBuzz/ICU, für die Handschriften und Ligaturen; Fallback wäre kleiner, aber im Zweifel drin), glslang
(Vulkan-Shader zur Laufzeit), mbedtls, noise (`FastNoiseLite`), regex, Vulkan **und** OpenGL (Rückfall auf Geräten
ohne Vulkan), Mobile-Renderer, die ganze 2D-GUI (`RichTextLabel`, `OptionButton` brauchen die „advanced GUI“).

Warum Physik 2D weg darf: Kein Skript, keine Szene benutzt `Area2D`, `*Body2D`, `CollisionShape2D`, `RayCast2D`
oder den Physik-Server (die Ebenennamen in `project.godot` sind Reste). Der Emulator-Durchlauf lief ohne Fehler.

## Build-Profil

`tools/template/build_profile.gdbuild` (JSON wie aus dem Editor), erzeugt mit
`docs/screenshots/n6/b/make_build_profile.py`. Begründung für das Skript: Godots „Detect from Project“
(`Projekt → Werkzeuge → Engine-Kompilierungskonfiguration`) gibt es in 4.6.1 nur im Editor-Fenster, nicht auf der
Kommandozeile; das Fenster hätte Kikis Projekt im Editor geöffnet. Das Skript bildet die Editor-Erkennung nach und ist
vorsichtiger:

- Klassenliste aus `godot --dump-extension-api` (4.6.1 offiziell).
- Jedes Wort in allen Projektdateien (`game/`, ohne `.godot`) und in den importierten Dateien
  (`game/.godot/imported`), das ein Klassenname ist, gilt als benutzt; dazu Eltern und Eigenschaftstypen.
- Abgeschaltet werden nur Klassen unter `Node` oder `Resource`; Server, Singletons und Helfer bleiben immer.
- Immer drin: alle `Control`-, `Window`-, `Viewport`- und `Mesh`-Klassen (GUI-Klassen benutzen sich intern, z. B.
  `ScrollContainer → VScrollBar`, `OptionButton → PopupMenu`), alle Klassen mit Font, TextServer, Audio, Video,
  Texture, Image, Shader, Material, Translation, Theme, StyleBox, Tween, Animation, Input usw. im Namen, die
  Editor-Pflichtklassen `InputEvent`, `MainLoop`, `StyleBox` samt Erben, und `GDExtension`, `CryptoKey`,
  `X509Certificate`, `ResourcePreloader`, `BackBufferCopy`, `MultiMesh`.
- Ausdrücklich weg aus der GUI: `CodeEdit`, `CodeHighlighter`, `GraphEdit`, `GraphElement`, `FileDialog`,
  `ColorPicker`, `ColorPalette`, `SpinBox`, `MenuBar`, `ItemList`.

Ergebnis: 1023 Klassen, 558 behalten, 140 Wurzelklassen abgeschaltet (Liste in der Datei: vor allem 3D, Physik,
Navigation, TileMap, Skelette, GLTF, OpenXR, Netzwerk-Knoten). Geprüft: die Liste ist dieselbe wie in
`core/disabled_classes.gen.h` des gebauten Templates.

## Prüfungen

| Prüfung | Wie | Ergebnis |
|---|---|---|
| Testexport | Kopie von Kikis `export_presets.cfg` im Worktree, nur `custom_template/release` geändert, Signatur über `GODOT_ANDROID_KEYSTORE_RELEASE_*`, danach gelöscht | ok, signiert, 95,1 MB |
| `export_vollstaendig_test.py` | gegen `b_test.apk` | 2 Fehler, **gleich beim Standard-Template**: `textures/player/skins/tusche/tusche_bahnen.png`, `tusche_borsten.png` (seit N5 unbenutzt, darum nicht exportiert) |
| Windows-Gegenprobe | — | **nicht möglich**: kein C++-Compiler da (Visual Studio 2022 Community ohne „Desktopentwicklung mit C++“, kein MinGW) |
| Emulator | AVD `Playtest_API_36` (x86_64 mit arm64-Übersetzung), gestartet mit `-read-only` (nichts wird ins AVD zurückgeschrieben), App dort deinstalliert und `b_test.apk` frisch installiert | läuft, siehe unten |
| `start_rauchtest`, `story_test`, `titel_view_test` | mit dem offiziellen Editor auf demselben Stand (`APPDATA=build/n6/b/appdata`, `INKARUS_LANG=de`) | Rauchtest ok, `story_test` 68 OK, `titel_view_test` 126 OK, 3 FAIL (siehe unten) |

**Emulator-Durchlauf** (Vulkan über SwiftShader, Mobile-Renderer): Titel mit Intro-Video und Schleife (Theora),
Schrift und Shader richtig → Antippen → Bildfolge „intro“ (1/4, Video) → Überspringen → Weltkarte Welt 1 → Raum
„First Steps“ gestartet, Inky per Antippen bewegt, Raum gelöst, nächster Raum geladen → Pause → Karte →
Einstellungen → Sprache DE → App beendet und neu gestartet: Titel jetzt deutsch (Speichern geht, Umlaute da).
`adb logcat`: keine Fehlerzeilen von Godot, kein Absturz. Bilder: `emu_*.jpg` in diesem Ordner. Ton nicht hörbar
geprüft (Emulator ohne Audio gestartet); Vorbis/Theora sind im Template.

**Die drei Tests laufen nicht gegen das Template**, sondern wie immer gegen den Editor: Das Template hat keinen
Editor und lässt sich unter Android nicht mit `--script` starten; ein Windows-Template wäre der Weg dafür gewesen,
aber ohne Compiler ging das nicht. Die Tests zeigen also nur, dass der Stand gleich ist; das Template selbst ist nur
im Emulator geprüft. Die 3 FAIL in `titel_view_test` (Intro-Video endet bei 25,77 s statt 26,2 s, Standbild am Ende
0,43 s, Abstand Musik/Bild in der Schleife 0,10 s) betreffen die Videodatei bzw. die Zeitmessung im Editor, nicht das
Template (Stand `99d1047f`, unverändert; vgl. N3/N4 „Intro-Datei fehlerhaft, Titeltest instabil“).

## Preset

Geändert nur in `game/export_presets.example.cfg`, Preset `[preset.1]` „Android Release“, Abschnitt
`[preset.1.options]`, Zeile 102:

```
custom_template/release="C:/dev/Inkarus/build/n6/b/template/android_release.apk"
```

`game/export_presets.ci.cfg` enthält nur das iOS-Preset (Codemagic baut kein Android): dort gibt es keine
Android-Zeile, darum unverändert. Kikis `game/export_presets.cfg` ist nicht angefasst: **Kiki muss dieselbe Zeile in
ihrer Datei unter `[preset.1.options]` eintragen** (oder im Editor: Export → Android Release → Eigene Vorlage →
Release). Das Debug-Preset „Android“ bleibt beim Standard-Template.

## Was Kiki zum Nachbauen braucht

Installiert in diesem Lauf (mit Erlaubnis): Godot-Quellen 4.6.1-stable unter `C:\dev\godot-4.6.1-src`
(`git clone --depth 1 --branch 4.6.1-stable https://github.com/godotengine/godot.git`), SCons 4.11.1
(`pip install scons`), NDK `28.1.13356709` (`sdkmanager --install "ndk;28.1.13356709"`, keine neue Lizenz nötig).
JDK 17 und Gradle 8.11.1 waren schon da.

```bash
# 1. Profil neu erzeugen (nur wenn sich Klassen im Spiel ändern)
cd /c/dev/Inkarus/build/n6/b/api && APPDATA="C:\dev\Inkarus\build\n6\b\appdata" "$G" --headless --dump-extension-api
cd /c/dev/Inkarus && python docs/screenshots/n6/b/make_build_profile.py build/n6/b/api/extension_api.json game tools/template/build_profile.gdbuild game/.godot/imported
# 2. (empfohlen, braucht Download-Erlaubnis) Swappy
cd /c/dev/godot-4.6.1-src && python misc/scripts/install_swappy_android.py
# 3. Engine bauen (~13 min bei -j4 nur Nachbau; voller Bau mit -j12 etwa 25 min; LTO-Link braucht ~4 GB RAM)
SWAPPY=yes JOBS=8 bash /c/dev/Inkarus/docs/screenshots/n6/b/build_android.sh arm64
# 4. Template packen (scons.exe muss im PATH sein, sonst bricht Gradle ab)
cd /c/dev/godot-4.6.1-src/platform/android/java
export PATH="/c/Users/07080/AppData/Local/Python/pythoncore-3.14-64/Scripts:$PATH"
export JAVA_HOME="C:/Users/07080/AppData/Local/Programs/Eclipse Adoptium/jdk-17.0.18.8-hotspot"
export ANDROID_HOME="C:/Users/07080/AppData/Local/Android/Sdk"
./gradlew.bat generateGodotTemplates
cp /c/dev/godot-4.6.1-src/bin/android_release.apk /c/dev/Inkarus/build/n6/b/template/
```

Für eine Windows-Gegenprobe müsste Kiki im Visual-Studio-Installer die Arbeitslast „Desktopentwicklung mit C++“
(MSVC + Windows SDK) nachinstallieren; dann
`scons platform=windows target=template_release arch=x86_64` mit denselben Schaltern (ohne `swappy`).

Fallen: Der erste Bau brach beim LTO-Link ab (Sitzungsabbruch, Fehler 0x40010004); erneutes `scons` mit `-j4`
baute nach und linkte sauber, `lto=thin` war nicht nötig. Ohne `swappy=no` bricht scons sofort ab, wenn Swappy fehlt.

## iOS (nur Notiz, nichts gebaut)

Codemagic bräuchte für ein gleiches iOS-Template:

- **Xcode:** Godots eigene CI baut 4.6.1-iOS-Templates mit **Xcode 26.0.1**
  (`.github/workflows/ios_builds.yml`). Der Workflow nutzt `xcode: latest`; für einen reproduzierbaren Bau fest
  `xcode: 26.0` (bzw. die passende Codemagic-Version) setzen.
- **Werkzeuge:** `pip3 install scons`; Godot-Quellen `4.6.1-stable` (wie oben, flach klonen). Für Vulkan/MoltenVK das
  Vulkan-SDK über `misc/scripts/install_vulkan_sdk_macos.sh` (lädt aus dem Netz, also eigene Erlaubnis), oder
  `vulkan=no` und nur Metal (4.6 hat einen Metal-Treiber). Nicht geprüft, welche Variante Codemagic schneller baut.
- **scons:** `scons platform=ios target=template_release arch=arm64 production=yes disable_3d=yes optimize=size
  lto=full debug_symbols=no build_profile=tools/template/build_profile.gdbuild` + dieselben `module_*_enabled=no`
  (ohne `swappy`). Danach wie in `misc/dist/apple_embedded_xcode` beschrieben das xcframework bauen
  (`lipo`/`xcodebuild -create-xcframework` für `libgodot.ios.release.xcframework`) und mit den übrigen Dateien aus
  `misc/dist/apple_embedded_xcode` zu `ios.zip` packen.
- **Einhängen:** im Schritt „Godot und Export-Templates laden“ nach dem Entpacken der `.tpz` das eigene `ios.zip`
  über `$TPL/ios.zip` legen, oder im CI-Preset `custom_template/release` auf den Pfad setzen. Dauer: der Engine-Bau
  kostet auf `mac_mini_m2` grob 20–30 min; `max_build_duration: 45` müsste hoch (z. B. 90), oder das Template wird
  einmal gebaut und als Artefakt/Cache wiederverwendet.
- Das Profil gilt auch für iOS; die Android-spezifischen Schalter (`swappy`) fallen weg.
