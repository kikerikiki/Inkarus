# Runde 6, Phase 4: Alle drei Welten vom Irrweg her

Branch `redo/rooms`, 29.11.2026, nach 8fc81ee. Zwischenstände: `R6_phase4_welt1.md` bis `_welt3.md`.
Alle 123 Räume mit Raster, Irrweg, Gedanke, Strafe, Art, Kennzahlen und Lösung:
`R6_phase4_welt1_raeume.md` bis `_welt3_raeume.md`. Spieltest-Liste: `docs/PLAYTEST.md`. APK:
`build/inkarus-r6-komplett.apk`.

## 1. Was fertig ist
- **Alle 36 Level ab Welt 1, Level 4 sind vom Irrweg her gebaut.** Alle 114 Räume tragen Irrweg,
  Gedanke, Strafe, Art und eine Falle von Hand; die meisten sind neu im Raster. Welt 1, Level 1 bis
  3 sind unverändert sanft.
- **Die Welten steigen:** Median der Zustände (ohne Tropfen) 137 / 332 / 498; vor Phase 4 waren es
  96 / 133 / 129.
- **In 97 der 114 Räume kann ein Schritt töten.** Die 17 ohne sind 15 Lehrräume, w01_06_02 und
  w01_09_03.
- **Erste Züge, die sofort töten:** einer in Welt 1 (w01_05_02), einer in Welt 2 (w02_06_02), keiner
  in Welt 3. Erlaubt waren zwei pro Welt.
- **Irrweg-Vielfalt:** keine Art zweimal im Level, keine öfter als achtmal pro Welt (`check_rooms`
  I2, I3, als Fehler).
- **Ersetzt wie verlangt:** w02_06_01 (jetzt ohne Brocken, Boden auf fünf Höhen) und die vier
  Dornen-Räume w02_03_01, w02_03_02, w02_07_02, w02_09_03. Keine Gefahr hängt mehr in der Luft;
  Decken-Dornen werden hängend gezeichnet.
- **Presse bleibt in Welt 3** (Regel G): Sie trägt in Level 5 zwei Räume mit echtem Irrweg und im
  Finale einen dritten. Keine alte Mechanik kam zurück.
- **Finale w03_12:** fünf neue Räume um einen Gedanken, der nur dort vorkommt (Papier, Tür, Presse
  und Lücke als Lampenschirm). Der letzte Raum endet mit einem Echo, das im Licht zurückbleibt (A4
  grün).
- **Eure Bitte zu `check_trap`:** Der Verdacht stimmte: Die Prüfung suchte den Irrweg-Schritt nur
  unter den nicht tödlichen Zügen. Behoben; w02_06_02 liefert `trap_ok = True`.

| Zielwerte je Level | Welt 1 | Welt 2 | Welt 3 |
|---|---|---|---|
| Level geprüft (ab Level 4 in Welt 1) | 10 | 13 | 13 |
| **alle Zielwerte getroffen** | **6** | **4** | **4** |
| verfehlt: Zustände, kleinster Raum | 2 | 2 | 3 |
| verfehlt: Zustände, Median | 2 | 6 | 4 |
| verfehlt: Räume mit route_danger ≥ 2 | 1 | 2 | 5 |
| verfehlt: ein Raum mit route_danger ≥ 3 | 3 | 5 | 3 |
| verfehlt: Falle tot oder unlösbar | 1 | 1 | 5 |
| verfehlt: verlierbare Tinte | 0 | 1 | 2 |
| verfehlt: Sackgassen, par, Länge | 0 | 0 | 3 |
| verfehlt: ein Raum mit Boden auf drei Höhen | 0 | 0 | 0 |

Getroffen: W1 Level 4, 6, 7, 8, 11, 12; W2 Level 2 bis 5; W3 Level 1, 2, 6, 9 (`check_challenge.py --targets`).
**Tests, alle grün auf dem Endstand:** `check_rooms` (0 Fehler), Parität, `verify_all`,
`test_death`, `test_extras`, `death_test`, `replay_all`, `playthrough_all`, `smoke_test`,
`room_flow_test`, `gesture_test`, `story_test`, `flow_test`.

## 2. Was nicht fertig ist
- **22 von 36 Leveln verfehlen mindestens einen Zielwert.** Am häufigsten den Zustands-Median und
  `route_danger`. Der Grund ist überall derselbe: Räume, deren Tinte in Pfützen, Sand oder der Lücke
  gebunden wird, bleiben klein, und die neuen Räume strafen meist mit einer Sackgasse statt mit
  einem tödlichen Schritt am Lösungsweg. Mehr gab es nur über Nischen oder Gefahren ohne Aufgabe;
  die habe ich nicht gebaut.
- **Regel E ist nicht überall erfüllt.** Welt 2, Level 7 bis 12 liegen in den Zuständen nicht über
  Level 2 bis 5. Das Finale ist nicht das schwerste Level des Spiels: Sein Gewicht (Median der
  Zustände) ist 770, Welt 3 Level 1 hat 1777. In keiner Welt ist das Abschlusslevel das
  gewichtigste.
- **Das Finale verfehlt vier Werte:** route_danger ≥ 2 nur in einem von vier Räumen, zwei von vier
  Fallen, w03_12_04 hat 195 Zustände und 7 Züge.
- **Welt 3, Level 5 und 11 sind schwach** (Presse: 114 und 158 Zustände; Level 11: 112 und 266, ein
  Raum ohne echten Irrweg).
- **Gedanken wiederholen sich.** Welt 1: „Tür als Stufe“ dreimal, „Falltür öffnet sich unter etwas“
  in fünf Leveln. Welt 2: „Echo als Stufe über den Brocken, zurückholen“ in vier Räumen, „Brocken
  ist Köder“ dreimal. Welt 3: „der Block fällt, weil sein Boden nachgibt“ in sechs Räumen.
- **Kein Mensch hat einen der Räume gespielt.** Dass der Irrweg der erste Versuch ist, ist Augenmaß.
  Platten sind im Bild klein, unter einem Dach kaum zu sehen.
- **Nicht geprüft:** Ein nasses Echo in offener Türzelle lässt sich durch die geschlossene Tür schieben;
  ob ältere nasse Räume so zu umgehen sind, weiß ich nicht (neue Räume sind darum herum gebaut).

**Die zehn schwächsten Räume des Spiels**

| Raum | Zustände | Warum |
|---|---|---|
| w03_11_02 | 266 | kein echter Irrweg, keine Sackgasse, Falle „nein“ |
| w03_11_03 | 112 | Verwandter von w03_06_03 und w03_10_02 |
| w03_05_02 | 114 | Buchführung über den Takt der Presse |
| w03_12_04 | 195 | Finale; 7 Züge, Irrweg ist ein Wurf im falschen Takt |
| w03_05_03 | 158 | par 1, Falle „nein“ |
| w01_10_03 | 66 | route_danger 0, nach dem einen Gedanken läuft er von selbst |
| w01_09_02 | 61 | Irrweg nur ein Umweg, eine Luftzeile nur für die Form |
| w01_08_03 | 143 | löst sich aus Versehen, wenn man achtlos losläuft |
| w02_07_03 | 194 | fast eine Linie, kein ehrlicher Ausbau gefunden |
| w02_11_03 | 191 | Start an der Wand, fast eine Linie |

## 3. Abweichungen vom Plan
1. **Eure Nachricht bricht am Ende ab** („…neu fassen und wieder al“). Ich habe „wieder als Fehler
   schalten“ gelesen. Falls danach noch Punkte kamen, fehlen sie.
2. **Kurvenregeln nur zum Teil als Fehler.** Neu gefasst auf das Gewicht eines Levels (Median der
   Zustände ohne Tropfen, Lehrräume ausgenommen). Fehler sind jetzt W6 (der Median steigt von Welt
   zu Welt) und I4 (jedes Level ist vom Irrweg her gebaut). A1, A2, A3, A5 und der Verlauf innerhalb
   einer Welt (W6d) bleiben Warnungen, weil die drei Abschlusslevel sie verfehlen (38 Warnungen). W4
   ist gestrichen: Die Regel wollte selten ink == par, eure Zielwerte wollen es fast immer.
3. **Welt 2 und Welt 3 brauchten mehrere Durchgänge** (Welt 2 zwei, Welt 3 vier, jeder in frischem
   Kontext). Ich habe nach Welt 2 nicht angehalten, obwohl nur 4 von 13 Leveln trafen: Zwei
   Durchgänge fanden keinen ehrlichen Weg zu den fehlenden Werten.
4. **Lehrräume:** „2 von 3“ zähle ich bei einem Level mit Lehrraum als 1 von 2. Ein Lehrraum muss
   nur töten können, wenn er eine Gefahr lehrt.
5. **Regelkonflikt im Finale:** A3 erlaubt höchstens zwei Räume ohne Spielraum, jede Falle „unlösbar“
   beim ersten Zug hat keinen. Vorschlag: A3 an dieser Stelle streichen.
6. **Verschoben:** Der alte Pilot-Raum w02_06_01 steht als w02_13_03 im Bonuslevel. w03_08_03 ist
   ersetzt (sein Zünder war durch w03_01_03 und w03_04_03 überholt). Der geheime Ausgang von Welt 1
   liegt jetzt in w01_07_03, der von Welt 3 in w03_02_02.
7. **Außerhalb der Räume geändert:** `element_run.gd` (Decken-Dornen hängend), `room_view.gd`
   (Tropfen am nassen Echo; ein Tippfehler von mir dort ist behoben), `check_trap` in `solver.py`,
   `check_rooms.py`, `check_challenge.py`, fünf neue Werkzeuge in `tools/dev/`. Keine Spielregel,
   keine Karte, kein Fetzen geändert; alle Fetzen passen weiter.

## 4. Fragen an die Regie
1. **Kurvenregeln A1, A2, A3, A5 als Fehler?** Dann müssen die drei Abschlusslevel und das
   Bonuslevel von Welt 2 neu. *Vorschlag:* erst nach Kikis Spieltest entscheiden; die Zustände
   messen Breite, nicht Härte.
2. **Zustands-Median 400 und 550:** In Welt 2 treffen ihn 7 von 13 Leveln, in Welt 3 9 von 13.
   *Vorschlag:* Median senken auf 300 und 450 oder Räume mit gebundener Tinte ausnehmen.
3. **route_danger im Finale:** Die Lampenschirm-Räume strafen mit Sackgassen. Gefahr am Weg
   nachrüsten oder so lassen? *Vorschlag:* nach dem Spieltest; wenn das Finale zu zahm wirkt, Raum 4
   ersetzen.
4. **Welt 3, Level 11:** beide schwachen Räume neu, mit einer Mechanik aus Welt 1 als Störer?
   *Vorschlag:* ja, als kleine Nacharbeit.

