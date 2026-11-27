# Offen

Stand: Runde 5 (27.11.2026), Branch `redo/rooms`. Erledigtes steht in
`REBUILD_LOG.md`, Begründungen in `DECISIONS.md` (Abschnitt „Runde 5“), die
Fragen für den Gerätetest in `PLAYTEST.md`.

## Wartet auf Kiki

1. **Gerätetest.** `build/inkarus-story.apk`. Es war kein Gerät
   angeschlossen; **nichts ist am Handy gelaufen.**
2. **14 Bilder für die Geschichte.** Liste mit Dateinamen und Beschreibung in
   `ART_INVENTORY.md`. Bis dahin zeigt jede Bildfolge Platzhalter.
3. **Ansehen:** die Nachher-Kontaktbögen unter `docs/screenshots/rooms/` und
   `docs/ELEMENT_SHEET.md`. Meine Sichtprüfung war grob (siehe unten).
4. **Entscheidungen, die du kippen kannst** (`DECISIONS.md`, Runde 5):
   - Der erste Fetzen (Welt 1, Level 1) braucht ein Echo, das man dort noch
     nicht werfen kann.
   - Drei Fetzen-Texte liegen in einem anderen Level derselben Welt.
   - Das Abschlusslevel von Welt 1 ist jetzt schwerer als das von Welt 2.
   - Altgold wurde zu Petrol.
   - Bonuslevel drehen keine Regel um.
   - Aus Runde 4 weiter offen: die Lampen-Ausnahme in der Prüfregel G2, die
     Silhouetten-Schwellen, Sackgassen im Raum, der Zurückholen lehrt.

## Nicht erfüllt oder nur teilweise erfüllt

- **Teil C:** Die geheimen Ausgänge sind die aus Runde 4. Ich halte ihren
  Gedanken für eigen (Welt 1: in die Grube, die man meidet; Welt 2: den Sand
  füllen statt hindurchzufallen; Welt 3: das Papier nicht einreißen), aber
  der in Welt 3 kostet kein Echo und ist im Vorbeigehen zu finden. Keine
  Regel wird in einem Bonuslevel umgedreht.
- **Teil D:** Im Finale teilen sich Raum 1 und 2 einen Gedanken; der Sprung
  zu Raum 5 ist groß (Solver-Wert 71 nach 54).
- **Teil F1:** Türen und Falltüren sind weiter pro Zelle gezeichnet.
  Radiergummi, Druckplatte, Riss, Zettel, Tintenfass und Ausgang sind weiter
  Sprites. `ELEMENT_SHEET.md` hat zwei Bilder pro Welt, nicht eines pro
  Element.
- **Teil F2:** Kein Skill benutzt, keine SVG-Dateien.
- **Teil F4:** Bewertet nach sechs Kontaktbögen und einer festen Regel, nicht
  Raum für Raum im Vollbild. Kein Raum wurde wegen seiner Form umgebaut;
  „kein Raum mehr hässlich“ gilt nur im Sinn dieser Regel. Keine
  Randkritzeleien. Der Levelname ist auf dem Holz von Welt 3 schlecht
  lesbar.
- **Tropfen:** Alle sind nach der neuen Regel verdient, aber die meisten
  nach demselben Muster (eine Zelle über dem Boden).

## Bekannte Schwächen im Inhalt

- Die Presse bleibt die schwächste Mechanik; ihre Räume hängen jetzt an
  „nur Werfen und Zurückholen drehen den Takt“.
- Zeitzünder-Räume: Die Karte „Nass auf der Platte“ erklärt die Regel jetzt,
  die Räume selbst sind unverändert.
- Level 7 von Welt 2 (Flugsand) ist weiter das schwächste Level der Welt.
- Der Wind hat keine Anzeige im Raum, nur die Zeile im HUD und die
  Wurfvorschau.

## Nicht am Gerät geprüft

Alles. Neu und besonders unsicher: ob die Kletter-Animation flüssig wirkt;
ob der Daumen bei wechselnder Vergrößerung trifft; ob die HUD-Zeile mit den
Raumregeln gesehen wird; ob die Platzhalter-Bildfolgen den Fluss stören. Die
lokale `export_presets.cfg` ist nicht versioniert und braucht
`permissions/vibrate=true` und `data/*.json` im `include_filter`.

## Vor der Veröffentlichung

- **Release-Build mit Größenmessung.** Solange getestet wird, bleibt das
  Debug-Template (APK rund 31 MB, davon 27 MB Engine). Das Ziel heißt
  „Spielinhalt unter 5 MB“. Vor einer Veröffentlichung ist ein Build mit
  Release-Template fällig, dessen Größe gemessen und berichtet wird.
- **Sperrzone, Tintenfresser, Lichtfalle** haben keine eigene
  Todes-Animation. `check_rooms` (D1) verbietet sie in Räumen, bis sie eine
  haben.

## Kiki muss liefern

- **14 Story-Bilder** (siehe oben).
- **Ton.** 21 Slots, alle leer: `SOUND_SLOTS.md`.
- **Grafik.** Karte, Knoten, Symbole und der Abspann sind gezeichnete
  Behelfe. Offen ist weiter, ob im Level-Ende Pokale oder Sterne stehen
  sollen.

## Bekannte Schwächen im Code

- Es gibt kein Redo.
- „Zur Karte“ im Pausemenü behält den Checkpoint.
- Einstellungen sind aus dem Pausemenü nicht erreichbar.
- Tests mit Bildern (`flow_test` für Screenshots, `skin_check`, `room_shot`,
  `contact_sheets`, `element_sheet`, `climb_shot`) brauchen ein Fenster.
- Die Aufzählung der Ablagestellen für `drop_extra` macht den ersten Lauf
  von `check_rooms` langsam (rund 15 Minuten ohne Cache).
- Die Bildfolge nach einem Abschlusslevel hängt am ersten Abschluss; mit
  einem alten Spielstand sieht man sie nur im Reiter „Geschichte“, und dort
  erst, wenn sie einmal lief.
- `FINISHING.md`, `GESTURE_TEST.md`, `TOUCH_TEST.md`, `QUIRK_MAPPING.md` und
  `INVENTORY.md` sind Protokolle früherer Runden.
