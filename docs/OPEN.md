# Offen

Stand: Nachtrag zu Runde 4, Schritte 1 bis 5 fertig (27.11.2026), Branch
`redo/rooms`. **Hier wird angehalten: Welt 2 und 3 beginnen erst nach Kikis
Freigabe.** Erledigtes steht in `REBUILD_LOG.md`, Begründungen in
`DECISIONS.md`, die Fragen für den Gerätetest in `PLAYTEST.md`.

## Wartet auf Kiki

1. **Gerätetest von Welt 1.** `build/inkarus-w1-komplett.apk` installieren
   und nach `PLAYTEST.md` spielen. Es war kein Gerät angeschlossen; nichts
   in diesem Build ist am Handy gelaufen.
2. **Freigabe für Welt 2 und 3.**
3. **Drei Entscheidungen**, die ich getroffen habe und die du kippen kannst:
   - Der Raum, der Zurückholen lehrt, darf Sackgassen haben (wie der
     Undo-Raum). Siehe `DECISIONS.md`, „Nicht in eine Sackgasse spielbar“.
   - Der Fresser kommt in Welt 1 nicht vor.
   - Die Silhouetten-Schwellen (40 % hintereinander, 20 % in der Welt)
     stammen von mir.

## Schritt 6 (nach Freigabe)

- **Welt 2 Wüste und Welt 3 Schreibtisch**, je 41 Räume, mit Erklärkarte und
  Einführungsraum für jede neue Mechanik (Sand, Boulder, Waage, Wind, Spikes;
  nass und trocken, Lampe, Papier, Presse, Kaffee und Ausgewähltes aus den
  geparkten Welten) und mit der Silhouetten-Regel. Ideen: `ROOM_POOL.md`.
  `notes.json` braucht dafür rund zwölf weitere Karten.
- **Rest von Lauf G:** Abschlussmoment pro Welt, Feinschliff der Texte,
  finales APK.

Bis dahin zeigt die Weltkarte Welt 2 und 3 blass als „noch nicht gebaut“.
`check_rooms.py` ist grün, prüft aber nur eine Welt; die Regel „Schwierigkeit
steigt über die Welten“ hat noch nichts zu vergleichen.

## Bekannte Schwächen in Welt 1

Ausführlich in `ROOM_REVIEW_W1.md`. Kurz:

- Der Einführungsraum des Radiergummis hat ihn neben dem Weg.
- w01_12_01 und w01_11_03 sind schwach und nicht ersetzt.
- Drei Tropfen sind eher Umweg als andere Lösung.
- Das Abschlusslevel sagt nirgends an, dass die Reichweite dort 2 ist.
- Es gibt keinen Abschlussmoment für die Welt, nur den Hinweis „Welt
  geschafft!“ auf der Karte.

## Nicht am Gerät geprüft

Alles. Besonders unsicher: ob die Wurf-Geste aus Karte und Fingerring
verstanden wird, ob die Erklärkarte gelesen wird, bevor sie verschwindet,
Tempo, Undo neben Restart, Haptik, Lesbarkeit der Farben im Freien. Die
lokale `export_presets.cfg` ist nicht versioniert und braucht
`permissions/vibrate=true` und `data/*.json` im `include_filter` wie die
Vorlage.

## Kiki muss liefern

- **Ton.** 20 Slots, alle leer: `SOUND_SLOTS.md`.
- **Grafik.** Karte, Knoten, Symbole und Sterne sind gezeichnete Behelfe:
  `ART_INVENTORY.md`, Abschnitt Nachtrag Runde 4. Offen ist auch, ob im
  Level-Ende Pokale oder Sterne stehen sollen; im Moment Pokale dort, Sterne
  auf der Karte.

## Bekannte Schwächen im Code

- Es gibt kein Redo.
- „Zur Karte“ im Pausemenü behält den Checkpoint; ein Level beginnt erst
  nach dem Abschluss über „Nochmal“ wieder in Raum 1.
- Einstellungen sind aus dem Pausemenü nicht erreichbar, nur von Titel und
  Karte.
- `skin_check.gd` und die Screenshots von `flow_test.gd` brauchen ein
  Fenster.
- Die Karte nimmt rund 2 Sekunden keine Eingabe an, während Sterne anfliegen.
- `FINISHING.md`, `GESTURE_TEST.md`, `TOUCH_TEST.md`, `QUIRK_MAPPING.md` und
  `INVENTORY.md` sind Protokolle früherer Runden.
