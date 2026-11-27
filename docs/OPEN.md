# Offen

Stand: Runde 4 nach Lauf E (27.11.2026), Branch `redo/rooms`. Hier steht nur,
was wirklich offen ist. Erledigtes steht in `REBUILD_LOG.md`, Begründungen in
`DECISIONS.md`.

## Vor dem nächsten Lauf

1. **Lauf F: Content für 3 Welten.** Es gibt noch keinen einzigen echten
   Raum. Im Spiel laufen die 100 alten Level als Level mit je einem Raum
   durch die neue Szene; sie haben keinen Tropfen (der dritte Stern ist dort
   nicht erreichbar) und die bekannten Kopien in Welt 4 und 5. Lauf F parkt
   Welt 4 und 5 und ersetzt den Rest durch 39 Level mit 123 Räumen.
2. **Lauf G: Weltkarte, Abschlusslevel, Skins.** Bis dahin führt „Weiter“ im
   Level-Ende in die alte Level-Auswahl, und der geheime Ausgang wird zwar
   gespeichert, aber nirgends angezeigt.

## Nicht am Gerät geprüft

Alles in Lauf E ist über echte Touch-Ereignisse maschinell geprüft, aber kein
Mensch hat es am Handy gespielt. Unsicher bin ich bei:

- **Tempo.** Schritt 0,09 s mit Beschleunigung auf 0,058 s, Kamerafahrt
  0,35 s, Beschleunigung 1,7-fach bei vorgemerkter Eingabe. Am Desktop
  stimmig; ob es am Daumen zäh oder hektisch wirkt, ist offen.
- **Undo neben Restart.** Beide unten, 24 px Abstand. Ein Fehlgriff ist
  rücknehmbar, aber die Anordnung ist ungetestet.
- **Haptik.** Dauern (10 bis 45 ms) sind geschätzt. `Input.vibrate_handheld`
  braucht die Berechtigung VIBRATE; sie steht in
  `export_presets.example.cfg`, die lokale `export_presets.cfg` ist nicht
  versioniert und muss sie ebenfalls haben.
- **Tintenspritzer am geheimen Ausgang.** 16 % Deckung; vielleicht zu
  deutlich, vielleicht unsichtbar.
- **Raum-Punkte oben.** Klein (7 px Radius) und nahe an der Statusleiste.

Es gibt seit Lauf E **kein neues APK**. Der nächste Build entsteht in Lauf G.

## Kiki muss liefern

- **Ton.** 20 Slots, alle leer: `SOUND_SLOTS.md`.
- **Grafik.** Unverändert `ART_INVENTORY.md`. Die Weltkarten-Bilder entfallen
  mit Lauf G (Karte wird gezeichnet).

## Bekannte Schwächen im Code

- `touch_aspect_test.gd` läuft nur mit Fenster, nicht headless.
- Es gibt kein Redo. Ein Undo zu viel ist nur durch erneutes Spielen
  zurückzuholen.
- Wird ein Level mitten im Durchgang über das Menü verlassen, bleibt der
  Checkpoint bestehen. Es gibt keinen Weg, ein angefangenes Level bewusst von
  Raum 1 zu beginnen, außer es zu beenden und „Nochmal“ zu wählen. Die Karte
  in Lauf G braucht dafür eine Entscheidung.
- Sichtlinien bei Diagonalen (Bresenham) sind für Spieler schwer
  vorherzusagen. Die Wurfvorschau zeigt es, beim Saugen erst der
  Ablehnungsgrund.
- `FINISHING.md`, `GESTURE_TEST.md`, `TOUCH_TEST.md`, `DIFFICULTY.md`,
  `LEVELS.md` und `QUIRK_MAPPING.md` beschreiben den Stand vor Runde 4.
  `DIFFICULTY.md` und `LEVELS.md` werden in Lauf F ersetzt; die übrigen sind
  Testprotokolle ihres Datums.
