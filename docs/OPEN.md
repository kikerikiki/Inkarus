# Offen

Stand: Runde 4, Schritt 6 und der Rest von Lauf G sind fertig (27.11.2026),
Branch `redo/rooms`. Alle drei Welten sind gebaut. Erledigtes steht in
`REBUILD_LOG.md`, Begründungen in `DECISIONS.md`, die Fragen für den
Gerätetest in `PLAYTEST.md`.

## Wartet auf Kiki

1. **Gerätetest.** `build/inkarus-3-welten.apk` installieren und nach
   `PLAYTEST.md` spielen. Es war kein Gerät angeschlossen; **nichts in diesem
   Build ist am Handy gelaufen**, auch Welt 1 nicht.
2. **Vier Entscheidungen aus Schritt 6**, die du kippen kannst
   (`DECISIONS.md`, Abschnitt „Schritt 6“):
   - Die Prüfregel G2 erlaubt jetzt, die Lampe zusammen mit nasser Tinte
     einzuführen. Das ist die einzige Änderung an einer Prüfregel.
   - Welt 3 benutzt Zahnrad, Sperrzone, Sauger und Magnet nicht.
   - Das Abschlusslevel von Welt 3 hat eine neue Regel (Tinte trocknet nur im
     Licht), in Spiel und Solver.
   - Welt 3 wurde durch zweite Stufen schwerer gemacht, um über Welt 2 zu
     liegen. Ob das Spaß macht oder nur länger ist, kann nur ein Mensch
     sagen.
3. **Drei ältere Entscheidungen** stehen weiter zur Wahl: Der Raum, der
   Zurückholen lehrt, darf Sackgassen haben; der Fresser kommt in Welt 1
   nicht vor; die Silhouetten-Schwellen (40 % und 20 %) stammen von mir.

## Bekannte Schwächen im Inhalt

Ausführlich in `ROOM_REVIEW_W1.md`, `ROOM_REVIEW_W2.md`, `ROOM_REVIEW_W3.md`.

- **Welt 3 steigt flach an.** Das Abschlusslevel (Mittel 45,6) ist leichter
  als die Level 9 bis 11 davor.
- **Die Presse** ist ein Zählrätsel. Wer falsch zählt, stirbt.
- **Zeitzünder-Räume** in Welt 3 setzen voraus, dass man gemerkt hat: nasse
  Tinte drückt keine Platte. Das steht auf keiner Karte.
- **Tropfen sind oft Umwege**: 3 von 13 in Welt 2, 7 von 13 in Welt 3.
- **Level 7 von Welt 2** (Flugsand) ist das schwächste Level der Welt.
- **Abschlusslevel Welt 1** sagt nicht an, dass die Reichweite dort 2 ist.
  Der Einführungsraum der Presse (w03_05_01) hat ebenfalls Reichweite 2 und
  sagt es nicht.
- **Der Wind** hat keine Anzeige außer der Wurfvorschau.

## Nicht am Gerät geprüft

Alles. Neu und besonders unsicher: ob Kaffeefleck, Presse und Lichtkegel auf
einem Handy erkennbar sind (`ART_INVENTORY.md`, letzter Abschnitt); ob der
offene Boden in w03_03_01 und w03_05_01 als Abgrund gelesen wird; ob nasse
und trockene Echos unterscheidbar sind, wenn Tinte dauerhaft nass bleibt.
`skin_check.gd` ist für die Hintergründe von Welt 2 und 3 nicht gelaufen.
Die lokale `export_presets.cfg` ist nicht versioniert und braucht
`permissions/vibrate=true` und `data/*.json` im `include_filter`.

## Kiki muss liefern

- **Ton.** 21 Slots, alle leer: `SOUND_SLOTS.md` (neu: `world_done`).
- **Grafik.** Karte, Knoten, Symbole, Sterne und der Abschlussmoment sind
  gezeichnete Behelfe: `ART_INVENTORY.md`. Offen ist weiter, ob im Level-Ende
  Pokale oder Sterne stehen sollen.

## Bekannte Schwächen im Code

- Es gibt kein Redo.
- „Zur Karte“ im Pausemenü behält den Checkpoint; ein Level beginnt erst
  nach dem Abschluss über „Nochmal“ wieder in Raum 1.
- Einstellungen sind aus dem Pausemenü nicht erreichbar.
- `skin_check.gd`, `room_shot.gd` und die Screenshots von `flow_test.gd`
  brauchen ein Fenster.
- Die Karte nimmt rund 2 Sekunden keine Eingabe an, während Sterne anfliegen;
  nach einem Abschlusslevel kommt danach noch das Blatt.
- Der Abschlussmoment hängt am ersten Abschluss. Wer das Abschlusslevel
  schon geschafft hat (alter Spielstand), sieht ihn nicht mehr.
- `FINISHING.md`, `GESTURE_TEST.md`, `TOUCH_TEST.md`, `QUIRK_MAPPING.md` und
  `INVENTORY.md` sind Protokolle früherer Runden.
