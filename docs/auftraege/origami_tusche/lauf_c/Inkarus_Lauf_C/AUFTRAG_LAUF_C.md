# Auftrag Lauf C: Abschluss von Welt 3 und Welt 4

Lauf B ist abgenommen. Die Regie hat alle 82 neuen Räume mit dem gelieferten `solver.py`
nachgerechnet: par, Länge, Eindeutigkeit, Tropfen und geheime Ausgänge stimmen mit dem
Bericht überein. Lauf C räumt auf, was offen ist. Danach spielt ein Mensch.

Branch `redo/rooms`, weiter nach dem Endstand von Lauf B. Reihenfolge: Teil 1 bis 6, kein
Halt dazwischen. Regeln (`puzzle_rules.gd`, `solver.py`) werden in diesem Lauf **nicht**
geändert. Welt 1 und 2 bleiben in Lösung, par, Länge und Zuständen unverändert.

## Antworten auf die Fragen aus Lauf B

1. **Fetzen 6 und 8 in Welt 3:** Der Tausch bleibt.
2. **Nebenzielwerte für Welt 3 und 4:** gestrichen. Hart bleiben nur: mindestens 40
   Zustände, und jeder Raum außer den Lehrräumen hat eine Falle (tot oder unlösbar; bei
   Pinsel-Räumen darf sie mitten im Raum liegen und muss dann im Raumtext belegt sein).
   Die übrigen Kennzahlen bleiben als Auskunft in `check_challenge`, ohne Fehler.
3. **Gewicht des Finales:** A2, A3 und A5 messen ab jetzt die Zustände bei par-Tinte, nicht
   bei Tropfen-Tinte (Befund 6). Danach muss gelten: w04_12 ist das schwerste Level des
   Spiels, w04_12_05 der schwerste Raum des Finales. Wenn nicht, w04_12_05 schwerer bauen.
4. **w04_12_01:** neu bauen (Teil 1).
5. **Geheimer Ausgang Welt 4:** strenger bauen (Teil 1).

Befunde 7, 8 und 9 aus Lauf B (G2 und Umkehrung, Tür als Mechanik, `set_drop.py`): wie
vorgeschlagen umsetzen.

## Teil 1: Räume

Jeder Raum zuerst als Bauplan (Idee, Irrweg, Gedanke, Strafe, Art), dann bauen, dann
ansehen. Von Hand bauen, nicht per Suchskript; ein per Skript gefundener Raum zählt nur,
wenn sich Irrweg und Gedanke in je einem Satz sagen lassen.

**Neu bauen (Pflicht):**

| Raum | Warum | Was der neue Raum können muss |
|---|---|---|
| w04_05_02 | Tiefe sehen ist Zellenzählen, par 3 nur durch die Grube | Eine Laternen-Idee, die man sieht: Licht und Schatten entscheiden, nicht die Tiefe. par 2 ist in Ordnung, wenn W6 hält. |
| w04_11_02 | Kammform, Auffüllen ist Routine, Falle lockt nicht | „Leere“ heißt: wenig im Raum, eine Entscheidung. Höchstens drei Mechaniken. |
| w04_08_02 | keine Falle, Echo-Turm neben Bambus kommt dreimal vor | Bambus anders nutzen als als Turm-Nachbar: Deckel, Aufzug oder Sperre. |
| w04_12_01 | Finale, nur Umweg als Strafe | Erster Raum des Finales mit echter Falle. Die Idee „Leiter als Wartezimmer“ darf bleiben. |
| w04_13_01 | 4 Züge, 82 Zustände | Lehrraum der Umkehrung mit mindestens 6 Zügen. |
| w04_07_02 (geheim) | Ausgang ohne Tinte erreichbar (secret_par 0) | secret_par mindestens 2. Der geheime Ausgang verlangt die Idee des Raums, nicht nur den Koi. |

**Wiederholungen auflösen:** je Gruppe einen Raum durch eine andere Idee ersetzen.

- „Flieg zuerst selbst“ dreimal in W3 Level 6: einen der drei Räume ersetzen.
- Echo-Treppe neben wachsendem Bambus (w04_08_02, w04_10_03, w04_11_03): mit dem Neubau
  von w04_08_02 erledigt, wenn dort keine Treppe mehr vorkommt.
- w04_07_03 teilt Idee und Irrweg mit w04_10_02 und w04_11_01: w04_07_03 ersetzen.

**Prüfen, nicht zwingend neu bauen:** w03_07_03 (42 Zustände), w04_09_02 (eine Idee in
einem Gang), w04_07_01 (Warten durch Hin- und Hergehen). Bleiben sie, im Bericht je einen
Satz, warum.

Nach Teil 1: Raumtexte, `LEVELS.md`, Erklärkarten und `solutions.json` nachziehen.

## Teil 2: Tintenleiste bei Inky entfernen

Die kleine Tintenanzeige unter Inky im Raum fällt weg, in allen vier Welten. Die Anzeige
oben im Kopf des Raums ist die einzige. Damit ist auch erledigt, dass die Leiste Schiff
und Koi verdeckt.

- Oben muss weiter klar sein: wie viele Echos frei sind, wie viele liegen, und ob eines
  nass ist. Was bisher nur die Leiste bei Inky gezeigt hat, wandert nach oben.
- `safe_area_test` und alle Bild-Tests anpassen. Kein Rest der Leiste in Tutorial,
  Erklärkarten oder Titelbild.

## Teil 3: Grafik aus diesem Paket

| Datei in `grafik/` | Wohin | Hinweis |
|---|---|---|
| `knoten/knoten_boss_4.png`, `knoten_bonus_4.png` | Knotenkarte Welt 4 | 200 px, wie Variante 1 bis 3. `meta.json` der Knoten auf boss 4 und bonus 4 stellen. |
| `story_welt3/01.png` bis `03.png` | `textures/story/welt3/` | 900 x 1560, ersetzen die Platzhalter der Bildfolge `welt3`. |
| `welt4_objekte/bambus.png`, `bambus_waechst_gleich.png` | wie bisher | Halm jetzt rund 30 von 72 px breit. Gleiche Bildzahl, `meta.json` bleibt. |
| `welt4_erklaerkarten/bambus.png` | ersetzt die alte Karte | zeigt: wächst, ein Deckel hält ihn klein. |
| `welt4_erklaerkarten/bambus_schlaf.png` | neue Karte | zeigt: schläft, wacht auf. Text: „Er schläft, bis du neben ihm stehst oder von ihm steigst.“ Erscheint im ersten Bambus-Raum vor der Wachsen-Karte. |

Die Bildfolgen `intro`, `welt1`, `welt2` und `finale` bleiben Platzhalter, die Regie
liefert sie später.

## Teil 4: Darstellungsfehler

- **Sterne auf der Weltkarte:** `weltkarte.png` aus Lauf B zeigt bei Origami und
  Tuschebild „9 von 9 Sternen“. Richtig sind 39 je Welt. Prüfen, ob der Zähler falsch ist
  oder nur der Test-Spielstand, und beheben. Gesamtzähler: 156.
- **Echo auf gefülltem Wasser** schwebt eine halbe Zelle: bündig setzen.
- **Strich über eine einzige Zelle** hat eine gerade Kante: beide Enden auslaufen lassen.
- **Schlafender Bambus** bleibt geneigt und blass, muss mit dem dickeren Halm aber klar als
  Bambus lesbar sein. Im Raum prüfen.

## Teil 5: Export

- APK bauen, Größe nennen.
- iOS-Export so, wie er im Projekt zuletzt gemacht wurde. Geht er in dieser Umgebung
  nicht, das im Bericht sagen und die Schritte nennen, die am Mac fehlen. Nichts erfinden.

## Teil 6: Prüfen und Bericht

Grün sein müssen dieselben Tests wie nach Lauf B: Parität, `test_new_rules.py`,
`check_rooms` (0 Fehler, 164 Räume), `replay_all`, `playthrough_all`, `story_test`,
geheime Ausgänge in vier Welten, `flow_test`, `safe_area_test`, `parked_replay`.

Bericht kurz:

- Tabelle der neuen und ersetzten Räume (alt und neu: par, Länge, Zustände, Falle, Art).
- Die Warnungen von `check_rooms` nach der neuen Messung, mit Zahl.
- Was an der Anzeige oben geändert wurde, mit Bild.
- Bilder: Weltkarte, Knotenkarte Welt 4, Bildfolge `welt3`, je ein neuer Raum.
- Was offen bleibt.

Dann Halt.
