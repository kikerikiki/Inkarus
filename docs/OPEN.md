# Offenes, Risiken, nächste Schritte

## Bewusst offen geblieben

- **Kein Ton.** Laut Auftrag (keine Vertonung). Die Ereignisliste der Regeln
  ist der natürliche Ort, später Sounds einzuhängen.
- **Achievements deaktiviert statt angepasst.** Die alten Definitionen maßen
  ein anderes Spiel. Eine saubere Neufassung (Sterne-Meilensteine,
  par-Serien, "Welt ohne Tod") wäre schnell gebaut — `GameState.changed`
  ist das Signal dafür — aber Halbgares sollte nicht mit.
- **Player-Sprite ist ein einzelner Frame** (`inky_idle.png`, aus dem alten
  IDLE-Spritesheet extrahiert) plus Squash/Stretch-Tweens. Die alten
  Animationssheets (RUN/JUMP/...) liegen weiter unter `textures/sprites/`,
  sind aber 9728×9728 px groß (allein IDLE importiert zu 90 MB!) und deshalb
  vom Export ausgeschlossen. Wer echte Animationen will, sollte die Sheets
  erst auf sinnvolle Größen bringen.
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
ist gitignored). Debug-Build wurde auf dieser Maschine erfolgreich gebaut:
`build/inkarus-debug.apk` (~28 MB, arm64), Toolchain: Android SDK unter
`%LOCALAPPDATA%\Android\Sdk`, JDK 17, Godot-Export-Templates 4.6.1,
Debug-Keystore unter `%APPDATA%\Godot\keystores\debug.keystore`.
Auf einem Gerät gelaufen ist er noch nicht (keins angeschlossen) —
`adb install build/inkarus-debug.apk` ist der nächste Handgriff.

## Die drei Dinge, die ich als nächstes machen würde

1. **Auf ein echtes Gerät** — APK installieren und die ersten fünf Level mit
   Daumen spielen. Das Abnahmekriterium ("ohne Erklärung durch L1-5") ist
   nur dort beweisbar. Insbesondere: fühlt sich die Tap-Kontextregel richtig
   an oder braucht es Drag-to-throw?
2. **Saug-Feedback polieren**: Reichweiten-Ring beim Antippen einer Statue
   außerhalb der Reichweite + dezenter Hinweis, WARUM ein Tap abgelehnt
   wurde (zu weit / keine Sichtlinie / kein Budget). Die Ablehnung ist
   aktuell nur ein rotes Blinken.
3. **Einen Level-Editor-Loop für Kiki**: `game/levels/*.txt` + `verify_all`
   ist schon fast ein Editor — ein `tools/solver/new_level.py`, das eine
   Vorlage anlegt, den Solver laufen lässt und par/ink einträgt, würde
   Levelbau ohne mich möglich machen.
