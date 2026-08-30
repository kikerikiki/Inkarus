# Offenes, Risiken, nächste Schritte

## Bewusst offen geblieben

- **Kein Ton.** Laut Auftrag (keine Vertonung). Die Ereignisliste der Regeln
  ist der natürliche Ort, später Sounds einzuhängen.
- **Achievements deaktiviert statt angepasst.** Die alten Definitionen maßen
  ein anderes Spiel. Eine saubere Neufassung (Sterne-Meilensteine,
  par-Serien, "Welt ohne Tod") wäre schnell gebaut — `GameState.changed`
  ist das Signal dafür — aber Halbgares sollte nicht mit.
- **Player-Animationen kommen aus generierten Strips** (Lauf A):
  `tools/dev/make_player_anim.py` erzeugt `textures/player/anim/` aus den
  Riesensheets. Die Originale (9728×9728) bleiben im Repo, aber vom Export
  ausgeschlossen. Wer Frames/fps ändern will: Skript anpassen, neu laufen
  lassen — nicht die Strips von Hand editieren.
- **Die Wand-Autotiles sind Skript-Kompositionen** (`tools/dev/make_tiles.py`)
  aus Kuraz-Rändern + Schraffur/Blobs — ein Behelf, bis handgezeichnete
  16er-Atlanten existieren (siehe ART_INVENTORY "Fehlt").
- **Kein "Undo-Verlauf"** über den Sofort-Reset hinaus — Zurücksaugen deckt
  den Einzelfehler ab, Reset den Rest; beides fühlt sich im Test ausreichend
  an.
- Die Levelauswahl merkt sich die zuletzt gewählte Welt nur pro Sitzung
  (static var), nicht im Savefile.

## Risiken / was ich beobachten würde

1. **Tap-Kontextregel** (Saugen > Werfen > Laufen): Ein Tap auf eine leere
   Zelle in Wurfreichweite wirft IMMER, auch wenn der Spieler nur dorthin
   laufen wollte. Kurzstrecken-Laufen in Reichweite ist damit nicht direkt
   möglich (Workaround: weiter weg tippen; Fehlwurf kostet nur einen
   Saug-Tap). Der eigene Flow-Test ist genau darüber gestolpert. Wenn
   Playtests das bestätigen: Drag-to-throw (Ziehen vom Player zur Zelle)
   als Alternative testen — die Wurfgeste würde dann auch den Pillar
   "aus dir heraus" noch wörtlicher machen.
2. **Bresenham-Sichtlinie** ist bei Diagonalen für Spieler schwer
   vorherzusagen. Die Vorschau-Punkte kaschieren das (man sieht ja, was
   geht), aber beim Saugen gibt es keine Vorschau — ein "warum ging das
   nicht?"-Moment ist möglich. Ggf. Saug-Reichweite beim Antippen einer
   Statue kurz visualisieren.
3. **Schwierigkeitsspitzen**: w1_12 (par 4) und w2_19 (par 5) sind deutlich
   über ihren Nachbarn. Die par-Progression ist nicht monoton — bewusst
   (Aha-Momente vor Zahlenbändern), aber Playtest-Feedback über Kikis
   Formular sollte das validieren.
4. **`res://`-Schreiben des Feedback-Formulars** funktioniert nur im
   Desktop-Lauf aus dem Projektordner; exportierte Builds schreiben nach
   `user://` — Kiki muss die Datei dort abholen
   (`%APPDATA%/Godot/app_userdata/Inkarus - Tales of Ink/`).
5. **Coldrock-Addons** (api3/race/toolbox/theme) sind größtenteils toter
   Code im Repo; nur Theme/Fonts werden genutzt. Beim Export sind api3/race/
   Todo_Manager ausgeschlossen, im Editor erzeugt api3 gelegentlich
   Parse-Warnungen. Aufräumkandidat.
6. **Ein Durchgang von Menschenhand steht aus.** Der maschinelle Durchgang
   (alle 40 Solver-Lösungen durch die Spielregeln, UI-Flow-Test, visuelle
   Stichproben) ersetzt kein Gefühl für Feel/Lesbarkeit auf echtem Gerät.

## Android

Export-Preset liegt als `game/export_presets.example.cfg` (die aktive Datei
ist gitignored). Debug-Build nach Lauf A erneut gebaut:
`build/inkarus-debug.apk` (42,7 MB, arm64 — vorher 27,5; die jetzt
tatsächlich benutzte Grafik ist der Unterschied). Toolchain: Android SDK
unter `%LOCALAPPDATA%\Android\Sdk`, JDK 17, Godot-Export-Templates 4.6.1,
Debug-Keystore unter `%APPDATA%\Godot\keystores\debug.keystore`.
Auf einem Gerät gelaufen ist er noch nicht (keins angeschlossen) —
`adb install build/inkarus-debug.apk` ist der nächste Handgriff.
Achtung: Der include_filter der Vorlage enthält jetzt auch
`textures/player/anim/meta.json` — ohne die Datei hat der Player im Build
nur den Fallback-Frame.

## Nach Lauf A zusätzlich offen

- **W2-Weltkarte fehlt** (levelbutton-Behelf), ebenso handgezeichnete
  Wand-Atlanten und eine Pfützen-Grafik im Tusche-Stil — komplette Liste
  in `docs/ART_INVENTORY.md` unter "Fehlt".
- **wasser-Kacheln (20-px-Pixelart) beißen sich stilistisch** mit der
  Tusche-Optik; skaliert + getönt ist es tragbar, aber ein Kandidat für
  Kikis Zeichenliste.
- Saug-Feedback (WARUM wurde ein Tap abgelehnt) ist weiterhin nur das rote
  Blinken — unverändert aus Runde 1.

## Die drei Dinge, die ich als nächstes machen würde

1. **Auf ein echtes Gerät** — APK installieren, die ersten fünf Level mit
   Daumen spielen und explizit die NEUE Optik prüfen: 60 fps halten,
   Lesbarkeit der Schraffur-Wände auf kleinem Screen, Mini-Inkbar-Größe.
2. **Lauf B starten** (`content/worlds-expansion` auf diesem Stand):
   Nass/Trocken als Regel zurückholen, 12–14 Mechaniken doppelt
   implementieren (puzzle_rules.gd + solver.py, Paritätspflicht), Welten
   nach ART_INVENTORY aufbauen, 100 Level mit gemessener Kurve.
3. **Kikis Zeichenliste abarbeiten lassen**: die "Fehlt"-Sektion in
   ART_INVENTORY (W2-Karte, Wand-Atlanten, Pfütze, Wind-Anzeige) ist klein,
   konkret und würde die letzten Behelfe ersetzen.
