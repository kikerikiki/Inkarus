# Offenes, Risiken, nächste Schritte

## WIEDERAUFNAHME Lauf D — Welt 5 (Stand 02.09.2026)
- Fertig & grün: Welt 1 (inkl. w1_20-Rift-Fix), 2, 3, 4 committed. Welt 5 liegt als 20 Rohfinals im WIP-Commit, ist aber inhaltlich durchgefallen.
- Durchgefallen nach neuen D4-Regeln: praktisch ALLE w5-Level sind `slack 0` (erlaubt: max 5) und die 12 schweren (w5_09–20, Score 87–88) beziehen Schwierigkeit fast nur aus depth-Serpentinen mit `minsol 1` (erlaubt depth-primär: max 4/12); w5_07 hat depth 45 (>40). Nur w5_04 (fass/sauger/klebe-Kombi) und die Mechanik-Lehrlevel (06 klebe, 10 zahnrad, 11 magnet) sind evtl. haltbar.
- Noch zu ersetzen: mind. 8 der 12 schweren Level müssen ihre Schwierigkeit aus minsol≤2 / Mechanik-Kombi / kontraintuitiver Handlung ziehen statt aus depth; slack 0 auf ≤5 Level drücken; alles auf depth≤40.
- Weitermachen HIER: exakte Verstoßliste aus `python tools/solver/check_world_draft.py 5 --report` ziehen (lief zuletzt, Ausgabe in `_w5report.txt`, nicht committed), Violatoren nach `_drafts/w5/_rejected/` schieben, Ersatz aus `_drafts/w5/work/` + neu bauen bis check GRUEN. NEUE Regeln stehen in docs/DIFFICULTY.md.
- Danach offen (Task 5): `integrate_worlds.py` → verify_all/check_curve/check_variety auf game/levels/ → docs/LEVELS.md, REBUILD_LOG.md, OPEN.md finalisieren.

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
- **Wände, Pfützen, Türen, Ringe und Icons werden seit Lauf C in der Engine
  gezeichnet** (wall_painter.gd, puddle_cell.gd, door_cell.gd, Board) —
  Stilparameter pro Welt in `game/themes/world_1..5.tres`. Wer einen Stil
  ändern will, ändert die .tres, nicht den Code.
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

## Nach Lauf C (Runde 3) offen

- **Weltkarten-Bilder für Welt 2 bis 5 fehlen** (Weltauswahl nutzt den
  levelbutton-Behelf) und **Welt 4 hat kein Hintergrund-Artwork**
  (Farbfläche + Papierblatt als Behelf) — Liste in `docs/ART_INVENTORY.md`.
- **Die heutigen w2-Level tragen den Wüsten-Stil**, obwohl sie inhaltlich
  die Pfützen-Welt aus Runde 2 sind — Runde 3 definiert die Weltordnung neu
  (2 = Wüste), Lauf D baut die Level neu. Akzeptierter Übergangszustand.
- Ablehnungs-Feedback sagt weiterhin nicht, WARUM ein Tap abgelehnt wurde
  (jetzt hübscher als Klecks, aber ohne Begründung) — unverändert.

## Die drei Dinge, die ich als nächstes machen würde

1. **Lauf D starten** (`content/five-worlds` auf diesem Stand):
   QUIRK_MAPPING über alle 42 Quirks, mindestens 22 Mechaniken doppelt
   implementieren (puzzle_rules.gd + solver.py, Paritätspflicht),
   Nass/Trocken als Regel, 5 Welten, ~150 bauen / 100 abgeben,
   check_curve mit beiden Kurven.
2. **Auf ein echtes Gerät** — APK bauen und die gezeichnete Optik auf
   kleinem Screen prüfen: Lesbarkeit der Füllmuster, 60 fps, Tap-Gefühl.
3. **Kikis Zeichenliste**: Weltkarten 2–5 und ein Maschinen-Hintergrund
   sind die letzten Behelfe mit sichtbarer Wirkung.
