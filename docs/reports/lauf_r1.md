# Bericht Lauf R1: Kikis Spieltest und die geparkten Fragen

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, alle Abschnitte „Lauf R1“. Alle
offenen Fragen zum Spielen, auch die älteren: `docs/SPIELTEST.md`. Bilder unter
`docs/screenshots/r1/`:
- `raeume/`: jeder neue oder geänderte aktive Raum im Spiel.
- `hud/`, `karten/`, `traene/`, `blaesse/`, `hinweis/`, `auswahl/`: je Punkt aus Teil A, B, D.
- `bild5/`: das Bild von Welt 5 als Durchspiel (00 bis 13, Blatt und Levelauswahl), das
  Einmalen in sieben Schritten, das Ende, der Vergleich mit dem Bild der Regie.

## Spieltest-Liste für Kiki

1. **Welt 1, Level 1, Raum 2.** Verstehst du ohne Vorwissen, dass die Stufe zu hoch ist und
   das Echo hilft? Oder ziehst du nur den Ring nach?
2. **Welt 1, Level 6 (alle drei Räume).** Raum 1: Verstehst du den Radiergummi, oder sind
   zwei Karten auf einmal zu viel? Raum 3: Kommst du darauf, dass die Tür offen bleibt,
   solange du in ihr stehst?
3. **Welt 1, Level 11, Raum 2.** Verstehst du, dass der Tintenfresser das Echo von der
   Platte holen soll, oder ging es einfach auf?
4. **Welt 2, Level 2, Raum 1.** Siehst du beim ersten Stoß, dass der Brocken gleich hinter
   der Kante fällt und liegen bleibt? Fühlt es sich richtig an?
5. **Welt 2, Level 5, Raum 1, danach Level 8, Raum 3.** Verstehst du, dass „gleich hoch“
   gleich schwer heißt? Merkst du in Level 8, dass deine eigene Schale den Wurf versperrt?
6. **Welt 2, Level 9 (Wind).** Die Vorschau zeigt den Wurf jetzt ohne Wind. Reicht die
   Karte, um richtig zu zielen?
7. **Welt 2, Level 12, Raum 2.** Siehst du, was im zweiten Zug alles passiert (Glut aus,
   Brocken fällt, Schalen fahren, Fenster brennt)? Oder ist es zu viel auf einmal?
8. **Welt 4, Level 9, Raum 2.** Siehst du nach dem ersten Wurf sofort, welche Figur du
   bist, wenn ein nasses Echo neben dir steht?
9. **Welt 5, Level 12, Raum 3 und 5.** Raum 3: Verstehst du, dass du das Echo am Ufer nur
   brauchst, damit ein Zug vergeht? Raum 5: Fühlt sich das Blatt frei an, und wie viele
   Wege hinaus findest du?
10. **Das Bild „Neuer Morgen“.** Siehst du nach jedem Level, wie das neue Stück gemalt
    wird? Sind die Lichter der Tränen zu schwach? Erzählt dir das fertige Bild etwas?

## Wer was gemacht hat

| Teil | Subagent | Prüfer | Rückläufe |
|---|---|---|---|
| A9, A10, A16, B5, Prüfungen A2, B6, B7, B8 | regel-agent, allein zuerst | Paritätstest, 745 Regelfälle (vorher 637) | – |
| A2: Welt 1, Level 1 | raum-bauer | frei nach Änderung | 1 |
| A5: Welt 1, Level 6 | raum-bauer | Raum 1 und 3 frei, Raum 2 nach Vorgabe geändert | 1 |
| B2: Welt 1, Level 11 | raum-bauer | frei nach Vorgabe | 1 |
| A9: Welt 2, Level 2 | raum-bauer | frei | 0 |
| B5: Welt 2, Level 5 | raum-bauer | frei | 0 |
| B5: Welt 2, Level 8 | raum-bauer | erste Fassung abgelehnt | 1 |
| A9: Welt 2, Level 10 | raum-bauer | frei | 0 |
| B5: Welt 2, Level 12 | raum-bauer | erste Fassung abgelehnt | 1 |
| A9: Welt 2, Level 13 | raum-bauer | frei | 0 |
| A9: Welt 4, Level 12 | raum-bauer | frei | 0 |
| B3: Welt 5, Level 7 | raum-bauer | frei | 0 |
| B4, B6: Welt 5, Level 12 | raum-bauer | frei | 0 |
| vier geparkte Räume | raum-bauer | frei | 0 |
| A1, A3, A4, A6 bis A8, A10 bis A15, B7 | darstellung, Strang A | Blässe in Welt 4 vom raum-pruefer | – |
| Teil C (A17) | darstellung, Strang Bild | – | – |
| Tests | test-laeufer | Godot-Reihe und Vergleich mit dem alten Stand hat der Haupt-Agent nachgeholt | – |

Der Haupt-Agent hat koordiniert, zusammengeführt, die gemeinsamen Dateien erzeugt, kleine
Textfehler in Gedanken und Karten nach Hinweis der Prüfer berichtigt und diesen Bericht
geschrieben.

**Die Rückläufe:**
- **Welt 1, Level 1, Raum 2:** Die Karte zum Werfen fehlte im Raum, der das Werfen jetzt
  als Erster braucht.
- **Welt 1, Level 6, Raum 2:** eine überflüssige offene Zelle und ungenaue Texte.
- **Welt 1, Level 11, Raum 2:** eine überflüssige Reihe und eine falsche Beschreibung der
  Strafe. In diesen beiden Räumen war die Änderung vom Prüfer genau vorgegeben. Sie ist mit
  dem Solver nachgerechnet, ein zweiter Prüfer lief nicht.
- **Welt 2, Level 8, Raum 3:** Die erste Fassung war dieselbe Idee wie Level 5, Raum 1. Neu
  gebaut, von einem neuen Prüfer freigegeben.
- **Welt 2, Level 12, Raum 2:** Ein Turm auf der rechten Schale umging die Idee. Neu gebaut,
  neu geprüft, frei.

## Teil A

| Punkt | Stand | Wie |
|---|---|---|
| 1 Karte „tropfen“ | erledigt | neuer Satz im Wortlaut des Auftrags |
| 2 Level 1, Raum 2 | erledigt | neuer Raum mit einer Stufe, die ein Echo braucht; `check_rooms` lässt nur noch Raum 1 und 3 ohne Echo zu |
| 3 „Das letzte Stück“ | erledigt | Anzeige oben und Hinweis beim Ziehen weg; die Karte kommt einmal, beim ersten Auflösen. Offen: Der gestrichelte Umriss um Inky beim Ziehen im Raum ist geblieben, weil er nicht „oben“ steht |
| 4 Tinte oben | erledigt | die vier neuen Bilder |
| 5 Radiergummi | erledigt | alle drei Räume neu, Länge 10, 11 und 12, Zustände 193, 204 und 554 (Median von Welt 1 heute: 163), jeder mit unlösbarer Falle. Level 6 bleibt leichter als Level 7 (Gewicht 379 gegen 517); der Auftrag erlaubt das Gegenteil, verlangt es aber nicht |
| 6 Geheimer Riss | erledigt | Karte im Wortlaut des Auftrags an w01_07_03 |
| 7, 11, 13 Heft, Rolle, Blatt | erledigt | Bilder und Code raus, Kraniche bleiben |
| 8, 12, 14 Blässe | erledigt | alle Welten bis 0,4, **Welt 4 nur bis 0,6**: Bei 0,4 steht das nasse Echo kräftiger da als Inky, und in 20 von 40 Räumen sieht man beide zugleich |
| 9 Brocken | erledigt | neue Regel, vier aktive Räume nachgebaut (w02_02_01, w02_10_02, w02_13_03, w04_12_04) |
| 10 Wind | erledigt | Vorschau ohne Wind, auch beim Fächer in Welt 3; Karten erklären die Drift |
| 12 Klebestreifen | erledigt | an Inky weg, der Frosch behält seine |
| 15 Träne | erledigt | neue Bilder an Inky und als Sammelobjekt |
| 16 Koi | erledigt | siehe unten |
| 17 Bild | erledigt | Teil C |

## Teil B

| Punkt | Stand | Wie |
|---|---|---|
| 1 Fetzen | unverändert | bleiben Platzhalter, `story.json` nicht angefasst |
| 2 Tintenfresser | erledigt | w01_11_02 neu: Er frisst das Echo von der Platte und schließt damit das Loch unten. Seine stumme Szene läuft dort |
| 3 Tausch in Level 7 | erledigt | Raster gleich, Texte an die neue Reihenfolge angepasst |
| 4 Offenes Blatt | erledigt | vier Wege mit 13 bis 15 Zügen, je zwei teilen 9 bis 28 Prozent ihrer Zellen |
| 5 Waage | erledigt | neue Regel, vier aktive Räume nachgebaut (w02_05_01, w02_05_03, w02_08_03, w02_12_02) |
| 6 Altes Echo | erledigt | Probe ist jetzt Teil von `check_rooms`. w05_12_03 neu gebaut, alle anderen bestehen |
| 7 Kleinigkeiten | erledigt | Hinweis „Kein Zug mehr: Geh zurück oder starte neu.“, grauer Blitz, Grenze geklärt (keine Grenze je Welt, siehe `DECISIONS.md`) |
| 8 Welt 3 | erledigt | A1 rechnet mit den zwei schwersten Räumen, „Wie damals“, drei Bauregeln in `DECISIONS.md` |
| 9 w01_12_05 | unverändert | |

## Teil C und D: das Bild und die Grafik

- 41 Stücke auf der Vorzeichnung, je Raum eins, beim ersten Sieg und für immer. Einmalen in
  1,2 s, bei „Bewegung reduzieren“ sofort. Licht am Punkt jedes Levels mit Träne.
- Abweichung vom fertigen Bild der Regie: 0,66 von 255 im Mittel.
- Spielstand Version 7. Die Umstellung von Version 6 macht aus geschafften Räumen Stücke und
  legt vorher eine Kopie der alten Datei an. 88 Prüfungen dazu.
- Das Bild braucht etwa 60 MB Texturspeicher. **Auf einem Handy ist das nicht gemessen**,
  Ladezeit ebenso.
- Alle Dateien aus Teil D sind eingebaut, alles unter „Raus“ ist weg.

## Der Koi-Fehler (Punkt 16)

**Zugfolge** in w05_06_02: links, rechts, Wurf auf (1,3), rechts, rechts. Inky steht in (4,4)
auf dem Koi, das Echo in (1,4). Wer jetzt vom Echo auf Inky zieht, wird abgelehnt. Über die
Zelle über ihm geht es.

**Ursache:** Die Regel war richtig, die Eingabe nicht. Auf dem Koi ist Inky 44 Pixel tiefer
gezeichnet als seine Zelle, seine Bildmitte liegt also in der Zelle des Koi. Die Eingabe
fragte nach der Rasterzelle. Dazu kam ein zweiter Fehler: Eine Geste während der Fahrt wurde
erst nach der Fahrt gedeutet, als alles schon woanders stand.

**Jetzt** zählt die Figur, die unter dem Finger zu sehen ist, beim Aufsetzen und beim
Loslassen. Die Zelle darüber gilt weiter. Regelfälle für jede Säulenlage von Koi und Schiff
sind dabei; kein Raum mit Koi oder Schiff rechnet anders.

## Neue und geänderte Räume

Alles mit demselben Skript gemessen, „alt“ mit dem Solver und den Räumen vor dem Lauf
(80cc40a). Zustände und Sackgassen gelten mit der Tinte des Raums. Die Rechenzeit ist ein
voller Solverlauf mit Kennzahlen. „Muster“ ist die Rätselart aus der Level-Datei. „Falle“ ist
das Feld des ersten falschen Wurfs oder Schritts und was er bewirkt. Alle neuen Räume haben genau eine kürzeste Lösung.

| Raum | | Größe | Länge | par/Tinte | Zustände | Sackgassen | Falle | Muster | Zeit | Lösung |
|---|---|---|---|---|---|---|---|---|---|---|
| w01_01_02 | alt | 6×10 | 4 | 0/1 | 13 | 0 % | keine | Lehrraum | 0.00 s | `R R L L` |
|  | neu | 6×6 | 4 | 1/2 | 17 | 0 % | keine | Lehrraum | 0.02 s | `R T3,2 R R` |
| w01_06_01 | alt | 9×7 | 4 | 1/2 | 135 | 4 % | 6,3 folgenlos | richtung | 0.03 s | `R T6,1 R R` |
|  | neu | 8×7 | 10 | 2/2 | 193 | 41 % | 4,1 unlösbar | richtung | 0.14 s | `T4,1 L L S4,5 L T3,1 R T2,1 L L` |
| w01_06_02 | alt | 9×8 | 7 | 2/2 | 205 | 78 % | 3,1 unlösbar | reihenfolge | 0.53 s | `T5,1 R T4,4 R R R R` |
|  | neu | 10×7 | 11 | 2/2 | 204 | 28 % | 5,2 unlösbar | gefahr_als_werkzeug | 0.72 s | `R T5,4 R L T5,4 R R S5,4 T7,1 R R` |
| w01_06_03 | alt | 10×6 | 8 | 2/2 | 119 | 28 % | 6,2 folgenlos | opfern | 0.09 s | `R T1,1 R R T7,1 R R R` |
|  | neu | 10×6 | 12 | 2/2 | 554 | 39 % | 7,3 unlösbar | umdeutung | 0.35 s | `T7,2 L L L T4,2 R R S7,3 T4,2 L R L` |
| w01_11_02 | alt | 9×7 | 12 | 2/1 | 269 | 44 % | 4,4 unlösbar | reihenfolge | 0.31 s | `T2,2 L L R R R R T6,2 S2,4 T6,2 R R` |
|  | neu | 10×10 | 10 | 2/2 | 1225 | 82 % | 3,1 unlösbar | gefahr_als_werkzeug | 0.91 s | `T5,1 L R R R R T6,5 R R R` |
| w02_02_01 | alt | 10×7 | 8 | 1/2 | 211 | 0 % | keine | richtung | 0.03 s | `R R R R R T7,1 R R` |
|  | neu | 7×8 | 6 | 1/1 | 46 | 48 % | 4,1 unlösbar | knappheit | 0.02 s | `R R L T2,4 L L` |
| w02_05_01 | alt | 10×6 | 6 | 1/1 | 21 | 0 % | 4,3 Umweg | stuetze | 0.08 s | `T2,1 R R R R R` |
|  | neu | 10×8 | 5 | 2/2 | 51 | 0 % | 4,4 Umweg | stuetze | 0.21 s | `R T4,4 T4,4 R R` |
| w02_05_03 | alt | 10×7 | 13 | 2/2 | 211 | 26 % | 6,3 Umweg | umdeutung | 0.33 s | `R R T4,1 R T8,1 L L L S4,4 L T1,3 L L` |
|  | neu | 10×6 | 11 | 2/2 | 465 | 70 % | 7,2 unlösbar | umdeutung | 0.45 s | `R T4,2 T8,1 L L L L S4,3 T1,3 L L` |
| w02_08_03 | alt | 9×9 | 8 | 2/2 | 680 | 17 % | 4,6 Umweg | stoeren | 0.97 s | `T2,4 R U U R T6,1 R R` |
|  | neu | 10×9 | 9 | 2/2 | 291 | 87 % | 4,5 unlösbar | stoeren | 0.37 s | `T8,5 T4,5 U U L L L L L` |
| w02_10_02 | alt | 10×7 | 15 | 2/2 | 679 | 32 % | 4,3 unlösbar | richtung | 0.51 s | `T2,1 L T3,1 R S2,4 R S3,3 R L R R R T8,3 R R` |
|  | neu | 10×6 | 12 | 2/2 | 720 | 45 % | 6,2 unlösbar | richtung | 0.36 s | `L T3,1 T5,1 R R S5,2 T3,1 R L R R R` |
| w02_12_02 | alt | 10×9 | 8 | 3/3 | 3069 | 61 % | 2,5 unlösbar | umdeutung | 2.33 s | `R T5,3 R T6,3 R T7,2 R R` |
|  | neu | 9×7 | 9 | 3/3 | 277 | 41 % | 4,3 unlösbar | umdeutung | 0.43 s | `L T3,2 L T4,1 R T1,2 R R R` |
| w02_13_03 | alt | 10×9 | 11 | 2/2 | 313 | 69 % | 2,3 unlösbar | zeit | 0.29 s | `T2,1 S2,2 R R R T5,6 R R T7,4 R R` |
|  | neu | 10×8 | 13 | 2/2 | 369 | 62 % | 2,2 unlösbar | zeit | 0.33 s | `T2,1 S2,1 R R L R R T5,5 R R T7,3 R R` |
| w04_12_04 | alt | 9×8 | 16 | 2/2 | 3395 | 37 % | 4,2 unlösbar | richtung | 2.35 s | `L R R R R R T6,1 L T5,0 L L L L R R R` |
|  | neu | 9×8 | 16 | 2/2 | 3227 | 38 % | 4,1 unlösbar | richtung | 1.98 s | `L R R R R R T6,1 L T5,0 L L L L R R R` |
| w05_07_01 | alt | 10×9 | 16 | 1/1 | 224 | 56 % | 3,4 unlösbar | nicht_zurueckholen | 0.16 s | `L R T3,4 R R R R L L L S3,7 R R T8,2 R R` |
|  | neu | 10×8 | 9 | 2/2 | 1053 | 84 % | 2,2 tot | umdeutung | 0.87 s | `R L R T2,2 R R T7,1 R R` |
| w05_07_03 | alt | 10×8 | 9 | 2/2 | 1053 | 84 % | 2,2 tot | umdeutung | 0.83 s | `R L R T2,2 R R T7,1 R R` |
|  | neu | 10×9 | 16 | 1/1 | 224 | 56 % | 3,4 unlösbar | nicht_zurueckholen | 0.15 s | `L R T3,4 R R R R L L L S3,7 R R T8,2 R R` |
| w05_12_03 | alt | 10×9 | 16 | 2/2 | 1034 | 42 % | keine | nicht_zurueckholen | 1.07 s | `T2,3 R U R R R R L S2,6 R R T5,5 T8,3 R U R` |
|  | neu | 10×9 | 15 | 2/2 | 589 | 83 % | keine | nicht_zurueckholen | 0.64 s | `L L T7,2 T3,5 S7,4 S3,5 L L L T2,3 R U T1,4 U L` |
| w05_12_05 | alt | 10×14 | 13 | 1/3 | 23102 | 0 % | keine | umdeutung | 0.26 s | `R R R R R R T8,10 R U U U U R` |
|  | neu | 10×14 | 13 | 2/3 | 57954 | 0 % | keine | umdeutung | 3.36 s | `R R R R R T7,10 R U U T8,7 R U R` |

- **w05_07_01 und w05_07_03** sind getauscht, nicht neu: „neu“ 01 ist „alt“ 03.
- **w01_11_02** hatte alt ein Tintenfass, darum par 2 bei Tinte 1.
- **w05_12_03** hat seine Falle nicht im ersten Zug: links, links und dann noch einmal links
  ist unlösbar.
- **w03_04_01 bis 03** heißen jetzt „Wie damals“, sonst gleich.
- Nur die Kopfzeile geändert: w01_02_01, w01_03_01, w01_07_03.

**Geparkte Räume** (`wueste_t2`), wieder lösbar gemacht:

| Raum | Länge | par | Zustände alt → neu |
|---|---|---|---|
| w02_12_01 | 11 | 2 | 271 → 253 |
| w02_12_05 | 11 | 2 | 355 → 186 |
| w02_13_01 | 10 | 2 | 444 → 589 |
| w02_13_02 | 16 → 13 | 2 → 1 | 1746 → 156 |

Die alten Fassungen der neu gebauten Räume liegen unter `game/levels/_parked/r1_*`, soweit sie
nicht schon geparkt waren.

## Räume, die durch die Regeln anders rechnen

„A13“ in der Reihenfolge des Auftrags ist Punkt 16 (Koi); daraus ändert sich kein Raum. Die
Liste vergleicht den Stand vor dem Lauf mit den neuen Regeln **vor** dem Nachbau. Was dort
unlösbar ist, ist inzwischen nachgebaut (Tabelle oben). Punkt 10 (Wind) steht mit drin.

### Aktive Räume

| Raum | Regel | Art | ALT | NEU | check_rooms | Idee gilt | Begründung |
|---|---|---|---|---|---|---|---|
| w02_02_01 | A9 | Loesung anders | par 1, Länge 8, min 1, Zust. 46, Sackg. 0 | par 1, Länge 10, min 1, Zust. 46, Sackg. 26 | ok | nein | Der Brocken faellt gleich neben dem Start in die Grube statt den Schacht zu fuellen; die neue Loesung baut auf Echos (10 statt 8 Zuege). Gedanke falsch. |
| w02_04_01 | A10 | gleiche Loesung, anders gezielt | par 1, Länge 6, min 1, Zust. 26, Sackg. 0 | par 1, Länge 6, min 1, Zust. 24, Sackg. 0 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_04_02 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 8, min 1, Zust. 244, Sackg. 165 | par 2, Länge 8, min 1, Zust. 246, Sackg. 165 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_04_03 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 11, min 1, Zust. 304, Sackg. 517 | par 2, Länge 11, min 1, Zust. 297, Sackg. 511 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_05_01 | B5 | unloesbar | par 1, Länge 6, min 1, Zust. 21, Sackg. 0 | unlösbar | FAIL w02_05_01: R1 unloesbar mit ink=1 | nein | Echo gegen Inky ist Gleichstand: Die gehobene Schale sinkt in die Ruhe, die Stufe fehlt. Unloesbar. |
| w02_05_02 | B5 | nur Zustandszahl anders | par 2, Länge 11, min 1, Zust. 1077, Sackg. 2570 | par 2, Länge 11, min 1, Zust. 1076, Sackg. 2501 | ok | ja | Gleiche Loesung, Irrweg bleibt Sackgasse. Nur der Wortlaut des Irrwegs ist ungenau: Unter Inky kommt die rechte Schale bis in die Ruhe, tiefer nicht. |
| w02_05_03 | B5 | unloesbar | par 2, Länge 13, min 1, Zust. 210, Sackg. 55 | unlösbar | FAIL w02_05_03: R1 unloesbar mit ink=2 | nein | Inky bleibt gegen ein Echo nicht auf der gehobenen Schale: Der Wurf ueber die Platte geht nicht mehr. Unloesbar. |
| w02_08_02 | B5 | nur Zustandszahl anders | par 2, Länge 10, min 1, Zust. 414, Sackg. 215 | par 2, Länge 10, min 1, Zust. 413, Sackg. 221 | ok | ja | Gleiche Loesung, Irrweg bleibt Sackgasse. |
| w02_08_03 | B5 | Loesung anders | par 2, Länge 8, min 1, Zust. 279, Sackg. 118 | par 2, Länge 10, min 1, Zust. 319, Sackg. 192 | ok | nein | Ein Echo links hebt Inky nicht mehr an die Leiter (Gleichstand). Geloest wird jetzt mit der Stufe unter der Leiter, also mit dem Irrweg; die Falle trap 4,6 ist keine mehr. |
| w02_09_01 | A10 | gleiche Loesung, anders gezielt | par 1, Länge 6, min 1, Zust. 29, Sackg. 28 | par 1, Länge 6, min 1, Zust. 29, Sackg. 28 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_09_02 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 9, min 1, Zust. 352, Sackg. 305 | par 2, Länge 9, min 1, Zust. 352, Sackg. 305 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_09_03 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 11, min 1, Zust. 662, Sackg. 692 | par 2, Länge 11, min 1, Zust. 636, Sackg. 678 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w02_10_02 | A9 | unloesbar | par 2, Länge 15, min 1, Zust. 551, Sackg. 217 | unlösbar | FAIL w02_10_02: R1 unloesbar mit ink=2 | nein | Der Brocken bleibt am Grund der Mulde liegen, statt durch die rissige Wand auf die Platte zu rollen. Unloesbar. |
| w02_10_03 | B5 | nur Zustandszahl anders | par 2, Länge 12, min 1, Zust. 510, Sackg. 171 | par 2, Länge 12, min 1, Zust. 508, Sackg. 175 | ok | ja | Gleiche Loesung; wer auf die gehobene Schale steigt, steht weiter im Dorn. trap war schon vorher keine Sackgasse. |
| w02_12_02 | B5 | unloesbar | par 3, Länge 8, min 1, Zust. 1022, Sackg. 1864 | unlösbar | FAIL w02_12_02: R1 unloesbar mit ink=3 | nein | Brocken gegen Inky ist Gleichstand: Die rechte Schale ist keine Stufe mehr. Unloesbar. |
| w02_12_03 | A10 | nur Zustandszahl anders | par 2, Länge 9, min 1, Zust. 459, Sackg. 418 | par 2, Länge 9, min 1, Zust. 393, Sackg. 341 | ok | ja | Gleiche Zustandsfolge wie vorher; kein Wurf der Loesung aendert sich. Gedanke, Irrweg und Strafe gelten. |
| w02_13_03 | A9 | unloesbar | par 2, Länge 11, min 1, Zust. 312, Sackg. 216 | unlösbar | FAIL w02_13_03: R1 unloesbar mit ink=2 | nein | Der Brocken rollt am Grund des Lochs nicht mehr weiter und zerschlaegt die rissige Wand nicht. Unloesbar. |
| w03_09_01 | A10 | nur Zustandszahl anders | par 2, Länge 8, min 1, Zust. 126, Sackg. 109 | par 2, Länge 8, min 1, Zust. 122, Sackg. 106 | ok | ja | Gleiche Zustandsfolge wie vorher; kein Wurf der Loesung aendert sich. Gedanke, Irrweg und Strafe gelten. |
| w03_09_02 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 13, min 1, Zust. 261, Sackg. 234 | par 2, Länge 13, min 1, Zust. 261, Sackg. 234 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w03_09_03 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 7, min 1, Zust. 197, Sackg. 425 | par 2, Länge 7, min 1, Zust. 195, Sackg. 429 | ok | ja | Gleiche Zustandsfolge wie vorher; nur das Ziel einzelner Wuerfe liegt anders. Gedanke, Irrweg und Strafe gelten. |
| w04_12_04 | A9 | unloesbar | par 2, Länge 16, min 1, Zust. 2226, Sackg. 1258 | unlösbar | FAIL w04_12_04: R1 unloesbar mit ink=2 | nein | Der Brocken faellt durch das Weichpapier und bleibt neben der Platte liegen, statt auf sie zu rollen; die Tuer bleibt zu. Unloesbar. |

### Geparkte Räume

| Raum | Regel | Art | ALT | NEU | check_rooms | Idee gilt | Begründung |
|---|---|---|---|---|---|---|---|
| wueste_t2/w02_02_01 | A9 | Loesung anders | par 1, Länge 8, min 1, Zust. 46, Sackg. 0 | par 1, Länge 10, min 1, Zust. 46, Sackg. 26 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_02_03 | A9 | Loesung anders | par 2, Länge 10, min 1, Zust. 736, Sackg. 529 | par 2, Länge 12, min 1, Zust. 864, Sackg. 658 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_06_01 | B5 | Loesung anders | par 2, Länge 14, min 1, Zust. 252, Sackg. 25 | par 2, Länge 14, min 1, Zust. 225, Sackg. 67 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_07_02 | A10 | Loesung anders | par 2, Länge 13, min 1, Zust. 262, Sackg. 46 | par 2, Länge 11, min 1, Zust. 272, Sackg. 15 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_07_03 | A10 | Loesung anders | par 2, Länge 11, min 1, Zust. 320, Sackg. 170 | par 2, Länge 11, min 1, Zust. 337, Sackg. 170 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_09_02 | A10 | gleiche Loesung, anders gezielt | par 2, Länge 12, min 1, Zust. 330, Sackg. 106 | par 2, Länge 12, min 1, Zust. 340, Sackg. 110 | geparkt, nicht geprueft | ja | Geparkt, gleiche Loesung. |
| wueste_t2/w02_10_03 | B5 | nur Zustandszahl anders | par 2, Länge 12, min 1, Zust. 510, Sackg. 171 | par 2, Länge 12, min 1, Zust. 508, Sackg. 175 | geparkt, nicht geprueft | ja | Geparkt, gleiche Loesung. |
| wueste_t2/w02_12_01 | B5 | unloesbar | par 2, Länge 11, min 1, Zust. 271, Sackg. 170 | unlösbar | geparkt, nicht geprueft | nein | Geparkt, unloesbar. |
| wueste_t2/w02_12_02 | B5+A10 | Loesung anders | par 1, Länge 13, min 1, Zust. 264, Sackg. 217 | par 1, Länge 17, min 1, Zust. 391, Sackg. 361 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_12_03 | A10 | gleiche Loesung, anders gezielt | par 3, Länge 10, min 2, Zust. 245, Sackg. 270 | par 3, Länge 10, min 2, Zust. 243, Sackg. 268 | geparkt, nicht geprueft | ja | Geparkt, gleiche Loesung. |
| wueste_t2/w02_12_04 | B5+A10 | Loesung anders | par 2, Länge 9, min 2, Zust. 299, Sackg. 160 | par 2, Länge 9, min 1, Zust. 267, Sackg. 234 | geparkt, nicht geprueft | nicht geprueft | Geparkt, loesbar, andere Loesung. |
| wueste_t2/w02_12_05 | B5 | unloesbar | par 2, Länge 11, min 1, Zust. 355, Sackg. 191 | unlösbar | geparkt, nicht geprueft | nein | Geparkt, unloesbar. |
| wueste_t2/w02_13_01 | A9 | unloesbar | par 2, Länge 10, min 1, Zust. 444, Sackg. 374 | unlösbar | geparkt, nicht geprueft | nein | Geparkt, unloesbar. |
| wueste_t2/w02_13_02 | B5 | unloesbar | par 2, Länge 16, min 1, Zust. 1746, Sackg. 902 | unlösbar | geparkt, nicht geprueft | nein | Geparkt, unloesbar. |

## Auslegungen im Wortlaut

- **A9:** „Boden ist, was einen Brocken trägt: alles Feste, Inkys Kopf und der Faltboden unter
  seiner eigenen Platte.“
- **A10:** „Gültig ist ein Wurf genau dann, wenn er ohne Wind gültig wäre.“ Würde der Wind das
  Echo in einen Ausgang oder auf Inky tragen, fällt es gerade. Auch ein Verlust durch den
  Wind steht nicht in der Vorschau.
- **B5:** Jedes Ding wiegt eins. „Bei Gleichstand hängen beide in Ruhe.“ Niemand wird
  zerdrückt: Fehlt der Platz, bleiben beide Schalen stehen.
- **B4:** Ein „verschiedener Weg“ ist eine kleinste Menge von Pinselpunkten, mit der man
  hinauskommt und deren Striche Inky alle benutzt. Zwei Wege teilen höchstens die Hälfte
  ihrer Zellen.
- **B7:** Tödliche Züge und das letzte Stück zählen nicht als „Zug“, der noch geht.
- **B2:** `check_rooms` lässt den Fresser zusammen mit Platte und Tür einführen. Allein kann er
  nur schaden.

## Offen, Fragen an die Regie

1. **Waage:** Ein Echo gegen Inky ist Gleichstand, die Schale hebt ihn also nicht mehr an. Ist
   das so gewollt? Daran hängen alle vier nachgebauten Waage-Räume.
2. **Das Ende** zeigt immer alle 41 Stücke, auch wenn Räume fehlen. Soll es nur die
   geschafften zeigen? Das ist eine Zeile.
3. **Welt 2, Level 12** ist nicht das schwerste Level der Welt (Gewicht 419, Level 5 hat 1438).
   Mehr Zustände gäbe es dort nur über leere Fläche, darum nicht gemacht. Die Warnungen
   A1 (vier), W6 (zwei) und W6d (eine) bleiben stehen.
4. **Offenes Blatt:** Zwei der vier Wege brauchen drei Echos und kosten den Stern „sparsam“.
   Die vier Wege enden an nur zwei Schlussstücken.
5. **w02_12_02:** Die Stacheln sind Gefahr, aber kein Teil der Lösung. Mehr Tinte als drei darf
   der Raum nie bekommen, sonst geht der Umweg wieder auf.
6. **Tintenfresser:** Ein Echo, das genau in seiner Zelle landet, frisst er nicht. Das war
   schon so.
7. **Regenschild** liegt über Inky, wenn er auf einem nassen Echo steht (w04_08_02, w04_12_01,
   w04_12_02). Nicht angefasst.
8. **Tipp `ausgang_luft`** erscheint durch den neuen Radiergummi-Raum schon in w01_06_01.
9. **w01_02_02** ähnelt jetzt dem neuen w01_01_02.

**Ein alter Fehler in den Prüfungen:** D1 in `check_rooms` hat bisher nichts geprüft, weil der
Filter alle Rasterzeilen wegwarf. Frühere Berichte, die D1 grün melden, stützen sich also auf
eine leere Prüfung. Behoben, kein aktiver Raum fällt durch.

## Tests

Alles grün auf dem Endstand:

| Prüfung | Ergebnis |
|---|---|
| Parität Solver ↔ Spiel | grün |
| Regelfälle | 745, 0 Fehler (vorher 637) |
| `verify_all` | 205 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `verify_all --parked` | 89 Räume, 0 Fehler |
| `check_rooms` | 65 Level, 205 Räume, 0 Fehler, 7 Warnungen (siehe Offen, Punkt 3) |
| Lösungen im Spiel abgespielt | 205 und 89 geparkte Räume, 0 Fehler |
| Durchspiel über Eingaben | 65 Level, 205 Räume, 4306 Aktionen, 0 Fehler |
| Godot-Reihe | 30 Tests, alle Exit 0 |

**Ein Test war zuerst rot:** `bilder_view_test` erwartete in Welt 4 Blässe bis 0,4. Das Spiel
war richtig (0,6 nach dem Urteil des Prüfers), die Erwartung im Test ist nachgezogen, danach
grün. Dafür lief nur dieser eine Test neu, am Spiel selbst hat sich nichts geändert.

**Unveränderte Räume gegen 80cc40a:** Von 205 aktiven Räumen haben 188 dasselbe Raster.
- 175 sind in Lösung, par, Länge, Zuständen, Sackgassen und Falle gleich.
- 13 rechnen durch die neuen Regeln anders, mit gleichem par und gleicher Länge: w02_04_01
  bis 03, w02_05_02, w02_08_02, w02_09_01 bis 03, w02_10_03, w02_12_03, w03_09_01 bis 03.
- 17 haben ein neues Raster, genau die aus der Tabelle oben (zwei davon nur getauscht).

Diesen Vergleich habe ich mit einem eigenen Skript gemacht: Der Schritt in `pruefe_welt.py`
überspringt jede Welt, die als geändert gemeldet ist. Hier waren das alle fünf, er meldete also
grün, ohne einen Raum zu vergleichen.

**Kikis Spielstand** ist unverändert (2479 Bytes, Änderungszeit und SHA-256 wie vor dem Lauf).

**Nicht geprüft:** Nichts davon lief auf einem Handy. Die APK ist gebaut und ihr Inhalt
durchgesehen (205 Räume, 41 Bildstücke, Abspann, neue Daten), aber nicht installiert.
