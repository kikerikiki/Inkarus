# Bericht Lauf T3: Welt 4 nachgebessert, Welt 2 „Wüste“ als Wut

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitte „Lauf T3, Regeln“,
„Lauf T3, Räume“ und die beiden Abschnitte von Builder P. Bilder: `docs/screenshots/t3/`
(Welt 4 je Mechanik), `docs/screenshots/t3/welt2/` (Welt 2 je Mechanik) und
`docs/screenshots/t3/raeume/` (je neuem oder geändertem Raum). Nichts aus T4 bis T7 ist
vorgezogen.

# Teil A: Welt 4 nachbessern

## Was fertig ist

- **A1, sieben Antworten umgesetzt.**
  - 1: Eine Welt mit geschafftem Level bleibt offen. Die Kette 3 → 4 → 5 gilt nur für
    Welten ohne geschafftes Level (`level_catalog`, `migrate_test`).
  - 2: Die Wolke bleibt, wie sie ist.
  - 3: Ein rollender Brocken reißt jedes Weichpapier, über das er rollt, und fällt
    hinein. Danach rollt er unten weiter. Umgesetzt in beiden Regeldateien, mit 6
    Regelfällen. Kein bestehender Raum rechnet dadurch anders (siehe A4).
  - 4: Das Dunkel kündigt sich in Stufen an (A3).
  - 5 bis 7: bleiben wie sie sind.
- **A2.1, nass schieben.**
  - Eigene Karte `nass_schieben` vor w04_03_01, mit Bild: „Ein nasses Echo kannst du
    schieben. Lauf von der Seite dagegen.“
  - w04_03_01 ist neu und verlangt nur diesen einen Schub.
  - Beim ersten Betreten steht oben in der Mitte der Tipp „Lauf gegen das nasse Echo. Es
    rutscht weiter.“ Er verschwindet nach dem ersten Schub.
  - Steht Inky neben einem nassen Echo, zeigt es einen kleinen Pfeil in Schubrichtung.
- **A2.2, Dunkel im ersten Raum.**
  - w04_11_01 ist neu: Länge 9, kein Zug Luft. Das Dunkel nimmt (5,1) im 3. und (4,1)
    im 6. Zug, beide hat Inky gerade verlassen.
  - **Level 11 hat keinen Regen mehr.** In 11_02 war der Regen Kulisse: 231 Zustände mit
    Regen, 230 ohne, gleiche Lösung. 11_02 verliert nur die Kopfzeile `rain 3`.
  - Neu ist auch 11_03. Das Dunkel ist dort Boden für den Stein, und der Gang zum
    geheimen Ausgang hat eine eigene Grube.
- **A2.3, Level 12, Räume 1 bis 4 neu.**
  - Alle vier haben mindestens Länge 9 und mehr Zustände als der Median der Welt (211).
  - Haken, Weichpapier, Löschblatt, Wolke und Dunkel kommen je mindestens einmal vor.
  - Für jeden Raum ist geprüft, dass keine Mechanik Kulisse ist. Dazu wurde jede
    Mechanik einzeln entfernt (Tabelle unten).
  - Gewicht des Levels: 1658. Damit ist es das schwerste Level von Welt 4, Warnung A1
    ist weg. w04_12_05 ist unverändert.
- **A3, Grafik.** Eingebaut sind:
  - der neue Haken (leer, belastet, belastet und nass),
  - das nasse Echo als eigene Form mit Auflage, in der Skin-Farbe getönt,
  - das Dunkel in Stufen (Bild = 4 − verbleibende Schritte),
  - der Regenschleier.
  - `tod_regen` und `tod_dunkel` sind in der Skin-Farbe getönt, das Dunkel über einen
    eigenen Shader.
  - Die Kartenbilder `haken` und `wolke` sind neu aufgenommen.
- **A4:** `check_rooms` meldet 0 Fehler. Welten 1, 3 und 5 sowie alle übrigen Räume von
  Welt 4 sind unverändert (Zahlen unten).

## Was nicht fertig ist

- **Warnung A5 für w04_13 bleibt.** Das Bonuslevel wiegt bei par 178 und liegt damit
  unter sechs normalen Leveln, bis w04_07 mit 711.
  - Der Auftrag nennt A5 bei Level 12, ändert aber nur die Räume 12_01 bis 12_04 und
    verlangt, alle übrigen Räume von Welt 4 unverändert zu lassen.
  - Die Warnung verschwindet nur, wenn ich das Bonuslevel neu baue. Siehe Fragen an die
    Regie.
- **W6 bleibt:** Der Median der Zustände von Welt 4 (211) liegt unter dem von Welt 3
  (326). Die Räume sind absichtlich klein.
- **Rechenzeit von 12_03:** 8,7 s, knapp unter der 10-s-Grenze. Bei Last kann sie
  darüber gehen.

## Die geänderten Räume von Welt 4

| Raum | Stand | Größe | Länge | par | Tinte | min | Zustände | Falle | Tropfen | Muster | Rechenzeit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 04_03_01 | geändert | 7x7 | 5 | 1 | 1 | 1 | 21 | – (Lehrraum) | – | Nass schieben | 0,0 s |
| 04_11_01 | geändert | 8x7 | 9 | 1 | 1 | 1 | 130 | – (Lehrraum) | – | Lauf, es kommt | 0,1 s |
| 04_11_02 | unverändert | 8x6 | 8 | 1 | 1 | 1 | 231 | unlösbar | – | Riegel | 0,1 s |
| 04_11_03 | geändert | 10x10 | 6 | 1 | 1 | 1 | 509 | unlösbar | stellen (9) | Dunkelboden | 0,4 s |
| 04_12_01 | geändert | 10x7 | 10 | 1 | 1 | 1 | 1658 | unlösbar | – | Wolkensperre | 0,9 s |
| 04_12_02 | geändert | 10x9 | 10 | 2 | 2 | 1 | 330 | unlösbar | stellen (15) | Rücklauf | 1,2 s |
| 04_12_03 | geändert | 10x6 | 9 | 2 | 2 | 1 | 9433 | unlösbar | – | Doppeldach | 8,7 s |
| 04_12_04 | geändert | 9x8 | 16 | 2 | 2 | 1 | 3395 | unlösbar | – | Falltür | 4,9 s |

Gewicht des Levels 12: 1658, Median aus 101, 330, 1658, 3395 und 9433. Vorher lag w04_07
mit 1071 vorn.

**Kulissen-Test für Level 12** (jede Mechanik einzeln entfernt):

| Raum | ohne Haken | Weichpapier → Wand | ohne Löschblatt | Dunkel → Wand | ohne Regen | ohne Brocken |
|---|---|---|---|---|---|---|
| 12_01 | – | – | – | unlösbar | ohne Wolke und Regen: Länge 11 statt 10; Wolke → Regen überall: Länge 14 | – |
| 12_02 | unlösbar | – | – | – | par 2, Länge 11 | – |
| 12_03 | unlösbar | – | unlösbar | par 1, Länge 11 | par 1, Länge 8 | – |
| 12_04 | unlösbar | unlösbar | – | – | par 1, Länge 13 | unlösbar |

**12_04 ist zweimal gebaut.** In der ersten Fassung (555 Zustände) war der Regen Kulisse:
Ohne Regen blieben Lösung, par und Länge gleich. Mit offenem Dach stieg die Zahl der
Zustände nur durch die Regen-Zähler auf 1268. Das habe ich nicht genommen.

Die zweite Fassung lässt es nur auf den Haken regnen. Ein Stein dort ist nass und keine
Stufe, deshalb muss Inky zuerst einen trockenen Stein daneben legen. Mit Regen hat der
Raum 3395 Zustände, par 2 und Länge 16; ohne Regen par 1 und Länge 13.

**G6 in 11_03:** In der ersten Fassung erreichte man den geheimen Ausgang ohne Echo. Eine
zwei Felder tiefe Grube im Gang verlangt jetzt eines, der geheime Weg hat Länge 9, der
normale Länge 6.

## A4: Unverändert

- **Welten 1, 3 und 5:** Lösungen in `solutions.json` und alle Kennzahlen in
  `challenge.json` sind identisch mit dem Stand vor dem Lauf. Je 41 Räume.
  - Welt 1: Summe par 65, Summe Länge 352, Summe Zustände 9501.
  - Welt 3: Summe par 76, Summe Länge 400, Summe Zustände 23087.
  - Welt 5: Summe par 69, Summe Länge 456, Summe Zustände 35621.
- **Welt 4:** 33 Räume sind in Lösung, par und Länge unverändert. Geändert sind nur die
  acht Räume der Tabelle; 11_02 davon nur durch die gestrichene Kopfzeile.
- **A1 Punkt 3 (Brocken reißt Weichpapier):** Kein Raum rechnet anders. In keinem Raum
  rollt ein Brocken über Weichpapier.

# Teil B: Welt 2 „Wüste“ als Wut

## Was fertig ist

- **B1, Regeln.**
  - **Rissige Wand `%`** und **Glut `g`** stehen in `solver.py` und `puzzle_rules.gd`.
  - **Regelfälle:** 509 Fälle, 0 Fehler. Neu sind 16 für die rissige Wand und 35 für die
    Glut.
  - **Gleichheit Solver ↔ Spiel:** 8 neue Testräume, darunter:
    - Glut unter Block, Glut unter Brocken, Glut neben Sand, Glut mit Wind,
    - Brocken durch zwei rissige Wände.
  - Alle Testräume sind zustandsgleich zwischen Solver und Spiel.
  - Neue Kopfzeile `look: 1`: Ein Raum wird in der Optik von Welt 1 gezeichnet.
    `check_rooms` prüft dazu, dass sein Raster genau einem Raum aus Welt 1 gleicht.
- **B2, Räume.**
  - **Drei schwächste Level ersetzt:**
    - w02_06 „Geröll“ (Gewicht 252) durch „Glut“: Lehre.
    - w02_07 „Flugsand“ (220) durch „Schwelbrand“: Glut mit Sand.
    - w02_09 „Oase“ (332) durch „Funkenflug“: Glut mit Wind.
  - **Rissige Wand in Brocken-Leveln:**
    - Lehrraum w02_02_02.
    - w02_02_03 und w02_10_02: Dort zerschlägt der Brocken die Wand im Fall.
  - **Neuer Abschluss „Zorn“ (w02_12)** mit fünf Räumen. Gewicht 1521; vorher war
    w02_05 mit 1347 das schwerste Level.
    - Im letzten Raum darf eine Glut nicht gelöscht werden.
    - Die Lösung ist eindeutig, die Falle echt.
  - **Neues Bonuslevel „Alte Seite“ (w02_13):**
    - w01_08_03 zeichengleich in der Optik von Welt 1,
    - dann zwei Räume, die ihn mit Glut fortsetzen.
  - **Geparkt:** Die alten Level 06, 07, 09, 12 und 13 sowie die alten Fassungen von
    Level 02 und 10 liegen vollständig in `game/levels/_parked/wueste_t2/`. 64 geparkte
    Räume lösen sich wie bisher.
- **Karten:** `glut` („Alle zwei Züge frisst die Glut den Boden neben sich.“),
  `glut_loeschen` („Wirf dein Echo auf die Glut: Sie erlischt, dein Echo auch.“) und
  `risswand` („Du zerschlägst sie nicht: Nur ein rollender oder fallender Brocken bricht
  sie.“). Sie stehen nach `waage`. Tipps:
  - glut: „Tinte im Sand löscht nicht. Wirf durch den Sand auf die Glut.“
  - risswand: „Ein Echo bricht sie nicht. Lass einen Brocken auf sie fallen.“
- **B3, Gefühl (nur Welt 2):**
  - Der Wurf ist 20 % schneller: 14 statt 16 Bilder Flug bei 60 fps.
  - Größerer Spritzer, Fleck an der Wand, Wackeln und Tintenfleck nach einem Fall.
  - Presse und Brocken wackeln doppelt so stark.
  - Bei jedem Tod zerplatzt Inky in seiner Skin-Farbe.
  - Der Neustart brennt das Bild vom Rand her weg.
  - „Bewegung reduzieren“ schaltet Wackeln, Flecken und Spritzer ab. Aus dem Brand wird
    dann ein kurzes Ausblenden.
- **B4, Grafik:**
  - `glut_*` in fünf Zuständen: ruhig, lodert, frisst, verbrannt, gelöscht.
  - Die rissige Wand ist ein Platzhalter mit gezacktem Riss, ihr Bruch zeigt vier
    Kachelstücke.
  - Drei neue Hintergrundebenen, Sandsteinwände und die neue Weltkarte.
  - Die alten Bilder liegen in `game/textures/_archive/welt2_alt/`.
  - Stumme Ton-Slots `ember` und `crack`.
  - Leere Plätze für sechs Fetzen (am Ende von Level 1, 3, 5, 7, 9 und 12) und für die
    Bildfolge am Ende von Welt 2. Kein vorhandener Text ist geändert.

## Was nicht fertig ist

- **Bonus „Alte Seite“ zu leicht (A5).** Gewicht bei par 212, das liegt unter allen
  normalen Leveln von Welt 2.
  - Raum 1 ist durch Welt 1 klein festgelegt (155).
  - Mehr Zustände in Raum 2 und 3 gäbe es nur über leere Flächen. Die Versuche mit
    Hallen erlaubten beliebige Warte-Würfe und kosteten die eindeutige Lösung.
- **W6d in Welt 2:** Die Drittel-Mittel des Gewichts sind 718, 600 und 683, das mittlere
  Drittel fällt ab. Vor T3 waren es 671, 565 und 344; besser, aber nicht ganz behoben.
  - Level 2 ist durch den Lehrraum der rissigen Wand leichter geworden: 246 statt 776.
    Der schwere alte Raum 02_03 liegt jetzt geparkt.
  - Die neuen Glut-Level 6 und 7 wiegen 327 und 283.
- **w02_06_03 hat zwei kürzeste Lösungen.** Beide bauen dieselbe Brandschneise, eine
  Zelle versetzt. Der Builder schlug eine kürzere Wurfweite nur für diesen Raum vor
  (`radius 2`); das habe ich abgelehnt, weil der Spieler sie nicht sieht. R3 erlaubt bis
  zu 3 Lösungen.
- **Offen für Kiki:**
  - die Texte der sechs Fetzen und der Bildfolge,
  - die Töne `ember` und `crack`,
  - endgültige Kartenbilder (jetzt Ausschnitte aus dem Spiel; auf `glut` ist Inky nicht
    im Bild).

## Alle Räume von Welt 2

| Raum | Stand | Größe | Länge | par | Tinte | min | Zustände | Falle | Tropfen | Muster | Rechenzeit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 02_01_01 | unverändert | 10x6 | 7 | 1 | 2 | 1 | 142 | – (Lehrraum) | – | – | 0,2 s |
| 02_01_02 | unverändert | 10x8 | 8 | 2 | 2 | 1 | 313 | unlösbar | stellen (14) | – | 0,7 s |
| 02_01_03 | unverändert | 9x7 | 11 | 2 | 2 | 1 | 314 | unlösbar | – | – | 0,4 s |
| 02_02_01 | unverändert | 10x7 | 8 | 1 | 2 | 1 | 211 | – (Lehrraum) | – | – | 0,2 s |
| 02_02_02 | neu | 10x8 | 6 | 1 | 1 | 1 | 41 | – (Lehrraum) | – | Brocken bricht durch | 0,0 s |
| 02_02_03 | geändert | 10x10 | 10 | 2 | 2 | 1 | 246 | unlösbar | stellen (12) | Fallhammer | 0,6 s |
| 02_03_01 | unverändert | 9x5 | 7 | 1 | 2 | 1 | 153 | nein | echos (13) | – | 0,1 s |
| 02_03_02 | unverändert | 10x8 | 8 | 2 | 2 | 1 | 383 | unlösbar | – | – | 0,5 s |
| 02_03_03 | unverändert | 10x5 | 10 | 2 | 2 | 1 | 1414 | unlösbar | – | – | 1,7 s |
| 02_04_01 | unverändert | 8x6 | 6 | 1 | 2 | 1 | 88 | Umweg | – | – | 0,2 s |
| 02_04_02 | unverändert | 10x9 | 8 | 2 | 2 | 1 | 259 | unlösbar | stellen (16) | – | 0,8 s |
| 02_04_03 | unverändert | 10x4 | 11 | 2 | 2 | 1 | 1513 | unlösbar | – | – | 0,8 s |
| 02_05_01 | unverändert | 10x6 | 6 | 1 | 1 | 1 | 21 | Umweg | – | – | 0,1 s |
| 02_05_02 | unverändert | 10x8 | 11 | 2 | 2 | 1 | 2483 | unlösbar | stellen (15) | – | 4,9 s |
| 02_05_03 | unverändert | 10x7 | 13 | 2 | 2 | 1 | 211 | Umweg | – | – | 0,6 s |
| 02_06_01 | neu | 10x8 | 7 | 1 | 2 | 1 | 953 | – (Lehrraum) | echos (14) | Wettlauf | 0,8 s |
| 02_06_02 | neu | 9x7 | 7 | 1 | 1 | 1 | 26 | – (Lehrraum) | – | Löschopfer | 0,0 s |
| 02_06_03 | neu | 10x6 | 10 | 1 | 1 | 2 | 327 | unlösbar | – | Brandschneise | 0,4 s |
| 02_07_01 | neu | 10x9 | 7 | 1 | 2 | 1 | 105 | unlösbar | echos (8) | Durchbrand | 0,2 s |
| 02_07_02 | neu | 10x6 | 9 | 2 | 2 | 1 | 283 | unlösbar | – | Zweifront | 0,3 s |
| 02_07_03 | neu | 10x8 | 7 | 2 | 2 | 1 | 570 | unlösbar | – | Sandschleuse | 0,7 s |
| 02_08_01 | unverändert | 10x7 | 10 | 2 | 2 | 1 | 193 | Umweg | stellen (16) | – | 0,7 s |
| 02_08_02 | unverändert | 10x5 | 10 | 2 | 2 | 1 | 441 | unlösbar | – | – | 0,6 s |
| 02_08_03 | unverändert | 9x9 | 8 | 2 | 2 | 1 | 678 | Umweg | – | – | 1,8 s |
| 02_09_01 | neu | 10x8 | 6 | 1 | 2 | 1 | 123 | unlösbar | echos (7) | Windschneise | 0,2 s |
| 02_09_02 | neu | 10x6 | 9 | 2 | 2 | 1 | 583 | unlösbar | – | Brockensturz | 0,6 s |
| 02_09_03 | neu | 10x7 | 11 | 2 | 2 | 1 | 755 | unlösbar | – | Deckenbrand | 1,4 s |
| 02_10_01 | unverändert | 10x7 | 12 | 1 | 1 | 1 | 272 | unlösbar | – | – | 0,3 s |
| 02_10_02 | geändert | 10x8 | 16 | 2 | 2 | 1 | 712 | unlösbar | – | Spreizen | 1,7 s |
| 02_10_03 | unverändert | 10x6 | 12 | 2 | 2 | 1 | 323 | nein | stellen (16) | – | 1,3 s |
| 02_11_01 | unverändert | 10x9 | 9 | 3 | 3 | 1 | 508 | unlösbar | – | – | 1,6 s |
| 02_11_02 | unverändert | 10x8 | 12 | 1 | 1 | 1 | 306 | unlösbar | – | – | 0,3 s |
| 02_11_03 | unverändert | 10x8 | 10 | 2 | 2 | 1 | 191 | unlösbar | stellen (12) | – | 0,4 s |
| 02_12_01 | neu | 10x10 | 14 | 2 | 2 | 1 | 1591 | unlösbar | stellen (17) | Fallhammer | 6,1 s |
| 02_12_02 | neu | 10x9 | 8 | 3 | 3 | 1 | 3069 | unlösbar | – | Waagenbrand | 5,4 s |
| 02_12_03 | neu | 10x10 | 9 | 2 | 2 | 1 | 498 | unlösbar | – | Gegenwind | 1,1 s |
| 02_12_04 | neu | 9x9 | 9 | 3 | 3 | 1 | 1521 | unlösbar | – | Sandfalle | 3,2 s |
| 02_12_05 | neu | 10x8 | 8 | 2 | 2 | 1 | 186 | unlösbar | – | Brennenlassen | 0,2 s |
| 02_13_01 | neu | 9x5 | 8 | 2 | 2 | 1 | 155 | unlösbar | – | Versenken (w01_08_03) | 0,1 s |
| 02_13_02 | neu | 10x9 | 8 | 2 | 2 | 1 | 212 | unlösbar | stellen (10) | Löschopfer | 0,5 s |
| 02_13_03 | neu | 10x9 | 11 | 2 | 2 | 1 | 297 | unlösbar | – | Brennenlassen | 0,5 s |

Gewicht der Level (Median der Zustände ohne Lehrräume):

| 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 | 12 | 13 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 313 | 246 | 898 | 886 | 1347 | 327 | 283 | 441 | 583 | 323 | 306 | 1521 | 212 |

Die Gewichte der drei Glut-Level stammen aus einer zweiten Runde. In der ersten wogen
Level 7 und 9 nur 86 und 77, weniger als die alten Level, die sie ersetzen (220 und 332).
Die zweite Runde hat Räume mit zwei Echos und zwei Glutfronten dazugenommen, ohne leere
Flächen.

**Wie der Abschluss „Zorn“ steigt:**
- **Freie Zellen je Raum** fallen streng von Raum zu Raum: 49, 41, 40, 39, 31.
- **Glutzellen je Raum:** 1, 2, 2, 2, 5.
- **Mechaniken der Räume:**
  - Raum 1: Brocken und rissige Wand
  - Raum 2: Waage und Brocken
  - Raum 3: Wind
  - Raum 4: Sand
  - Raum 5: nur Glut
- **In jedem Raum** kommen Glut und Dornen als Grubenboden dazu.

## Auslegungen im Wortlaut

### Glut `g`, Reihenfolge je Aktion

Die Abläufe stehen in `LEGEND.md`, „Zellzeichen — Welt 2: Wüste als Wut“, und in
`DECISIONS.md` „B1: Glut `g`“.

> Zug, Takt+1, Pipeline mit Schwerkraft, Sieg, dann Löschen, Tod, bei geradem Takt
> Fressen, Schwerkraft, wieder Löschen und Tod, Sieg.

Gründe:
1. Sieg zuerst, wie beim Regen: Wer die Aktion im Ausgang beendet, hat sie geschafft.
2. Löschen vor Fressen: Ein Echo, das in dem Zug landet, in dem die Glut „lodert“,
   löscht sie noch. Sonst wäre die Ansage gelogen.
3. Tod vor Fressen: Wer auf der Glut steht, stirbt auf ihr und nicht im Loch darunter.
4. Nach dem Fressen noch einmal: Was durch das Loch fällt, landet in derselben Aktion.

Weitere Festlegungen:
- **Eine Uhr für den Raum:** Alle Gluten fressen zugleich, beim geraden Takt, auch die
  neu entzündeten.
- **Was brennt:** Nur Wand `#`, über der kein fester Grund liegt. Türen, Platten, Sand,
  Wasser und die rissige Wand brennen nicht.
  - Echo, Block, Brocken und Inky schützen die Zelle nicht.
  - Fängt die Zelle unter einem Echo Feuer, löscht das Echo sie und ist verloren. Die
    Zelle verkohlt.
  - Steht Inky auf der Nachbarzelle, wenn sie frisst, stirbt er.
- **Richtung:** Die Glut breitet sich nur waagerecht aus, eine Stufe hält sie auf. Der
  Wind bewegt sie nicht.

### Rissige Wand `%`

- **Was „Riss“ bisher hieß:** den geheimen Ausgang `X` („ein kleiner, ruhiger Riss im
  Papier“) und das Riss-Paar `R` mit der Karte `riss`. Die neue Karte heißt deshalb
  `risswand`.
- **Bewegung ist Bedingung:**
  - Rollend trifft der Brocken seitlich auf sie.
  - Fallend muss er mindestens eine Zelle tief fallen.
  - Wer über sie rollt oder auf ihr ruht, zerschlägt sie nicht.
- **„Der Brocken bleibt stehen“:**
  - Rollend bleibt er vor der Lücke liegen.
  - Fallend kann er nicht über Luft stehen bleiben: Er sackt in die Lücke.
  - Je Stoß und je Sturz zerschlägt ein Brocken höchstens eine Wand. Damit heißt „zwei
    hintereinander“ in beiden Richtungen dasselbe.
- **Sonst:** Sie brennt nicht, ist kein Wurfziel und sperrt die Sicht.

### Darstellung

- **Glut sichtbar machen:** „Lodert“ zeigt große Flammen und einen pulsierenden
  orangefarbenen Balken auf jeder Zelle, die im nächsten Zug Feuer fängt. Orange und
  nicht Rot, denn Rot heißt tödlich.
- **„Presse und Brocken wackeln doppelt so stark“:** Das Zittern der hängenden Presse ist
  verdoppelt. Dazu ruckt das Bild, wenn die Presse zuschlägt und wenn ein Brocken
  aufsetzt.
- **„Neustart brennt weg“:** gilt nur für den Neustart-Knopf. Beim Tod zerplatzt Inky
  schon.

## Regeln, die sich als schlecht erweisen

1. **Fallender Brocken sackt durch die zerschlagene Wand weiter.**
   - Ist die rissige Wand Deckel einer Grube, fällt der Brocken nach dem Bruch bis
     ganz hinunter. Über ihm bleibt ein Loch von zwei Zellen, das Inky nicht überquert.
   - Beleg: Der erste Entwurf von w02_02_03 und ein Entwurf für w02_11_02 sind daran
     gescheitert.
   - Vorschlag: Der Brocken bleibt in der Zelle der zerschlagenen Wand liegen.
2. **Rollend bleibt der Brocken direkt vor der Lücke liegen und versperrt sie.**
   - In den bestehenden Brocken-Räumen ergab eine rissige Wand an jeder Zelle nur einen
     zweiten Stoß oder eine Abkürzung.
   - Beleg: w02_10_02 mit Wand auf (8,3) hätte Länge 31. w02_11_02 mit Wand auf (7,4)
     öffnet den direkten Weg zum Ausgang.
   - Vorschlag: Er rollt nach dem Bruch durch die Lücke weiter.
3. **Die ursprünglichen Gluten brennen schon im zweiten Zug aus.**
   - Viele Räume entscheiden sich deshalb im ersten oder zweiten Zug.
   - Beleg: In „Zorn“ 5 ist nur einer von sechs ersten Zügen gut. In „Zorn“ 3 lassen 13
     erste Züge den Raum unlösbar zurück.
   - Vorschlag: Eine Glut brennt 3 bis 4 Takte, oder sie glüht einen Takt sichtbar,
     bevor sie frisst.
4. **Eine Falle über die Reihenfolge kommt fast nie unlösbar heraus.** Das Fenster zum
   Löschen ist etwa zwei Aktionen je Front lang. Jede Falle in Welt 2 beruht deshalb auf
   einem ersten Zug, der sich nicht zurücknehmen lässt: ein verschenktes Echo, ein
   verbrannter Boden unter dem Ausgang, falsch gefüllter Sand.
5. **Tod auf der Nachbarzelle fühlt sich falsch an.**
   - Inky steht auf Boden, den er für sicher hält, und der verschwindet im Fressen
     nach seinem Zug.
   - Der orangefarbene Balken sagt es an. Ob das am Telefon reicht, zeigt erst der
     Spieltest.
   - Vorschlag: Tod beim Fressen nur auf der Glutzelle selbst.
6. **Ein Brocken oder Block schützt den Boden nicht.**
   - Die Glut frisst den Boden unter dem Startplatz eines Brockens, und er fällt an die
     falsche Stelle.
   - Beleg: w02_13_03 braucht deshalb die rissige Wand als Brandschneise auf (2,4).
   - Vorschlag: Objekte zählen als fester Grund.
7. **Ausgang ohne Boden:** Brennt der Boden unter dem Ausgang weg, fällt Inky hindurch
   und gewinnt nicht (w02_06_03, bestätigt).
   - Das ist richtig gerechnet, aber hart.
   - Vorschlag: Der Ausgang zählt beim Betreten auch ohne Boden, oder ein Tipp sagt es.
8. **Pure Glut-Räume haben wenige Zustände:** w02_06_02 hat 26, w02_12_05 186, w02_09_01
   123. Gewicht entsteht nur, wenn andere Mechaniken dazukommen.
9. **Zählung der Lösungen (behoben):** `count_min_solutions` unterschied nicht, welche
   Glut gelöscht war. Zwei Lösungen, die verschiedene Gluten löschen, galten als eine.
   Jetzt zählt das mit, nur in Räumen mit Glut oder rissiger Wand. w02_06_03 zeigte
   danach zwei Lösungen, siehe oben.
10. **Welt 4, Zustände über 1071 auf kleinen Räumen** kommen fast nur aus Regen-Zählern
    und Frist-Dunkel, also aus Zuständen ohne Mehrwert für den Spieler.
    - Beleg: 12_04 erste Fassung, 555 gegen 1268 Zustände bei gleicher Lösung.
    - Vorschlag: Das Gewicht ohne Zähler messen, oder die Ziele für Welt 4 auf
      Gedankenschritte statt Zustände setzen.

## Die zwei Fragen

### Ist die Glut mit Takt 2 planbar oder nur hektisch?

**Planbar, aber eng.**

- **Die Uhr ist eine Uhr für den Raum:** „lodert“ oder „ruhig“ gilt für alle Gluten. Die
  Ansage reicht, um den nächsten Zug zu wissen.
- **Wo die Entscheidungen liegen:**
  - In allen neun Räumen der Glut-Level fällt die entscheidende Entscheidung in den
    ersten zwei Aktionen, also in einem Takt der Glut.
  - Die Räume mit zwei Echos verlangen zwei Entscheidungen, etwa einen Takt
    auseinander: w02_07_03 löscht in der 2. und 5. Aktion, w02_09_02 in der 3. und 5.
- **Hektisch wird es nicht, weil:**
  - der längste Wettlauf (w02_06_01, drei Zellen in sechs Aktionen) knapp, aber
    erzwungen ist; der Spieler muss nicht zählen,
  - ein vorher gelegtes Echo als Brandschneise ruhig zu planen ist,
  - nach der Eröffnung „Zorn“ 1, 2 und 4 ruhig weiterlaufen.
- **Die Kehrseite:** Jeder Fehler fällt in diesen einen Takt. Viele Räume spielen sich wie
  „den richtigen ersten Zug finden“. „Zorn“ 3 und 5 sind in den ersten zwei Zügen
  entschieden.
- **Wenn die Regie mehr Ruhe will,** hilft die längere Brenndauer aus Punkt 3 oben.

### Trägt „nicht löschen“ den letzten Raum, oder findet der Spieler die Lösung aus Versehen?

**Es trägt.** Gerechnet in „Zorn“ 5 (w02_12_05) für die Glut auf (4,2):

- **Erste Züge:**
  - Nur „rechts“ ist gut.
  - „Links“ tötet.
  - Jeder mögliche erste Wurf (auf (4,1), (6,1), (7,1) oder (8,1)) lässt den Raum
    unlösbar zurück.
- **Nur gehen gewinnt nie,** und wer nie löscht, gewinnt auch nie.
- **20.000 zufällige gültige Zugfolgen:**
  - Bis Länge 12: 5 Siege (0,025 %) und 17075 Tode.
  - Bis Länge 16: 7 Siege (0,035 %).
- **Von den 186 Zuständen** führen nur 10 noch zum Sieg. In 83 ist die Glut auf (4,2)
  gelöscht, und aus keinem davon ist der Sieg noch erreichbar. Kein gewinnender Lauf
  löscht sie.

Aus Versehen findet man den Raum also nicht. Er verlangt den Gedanken: zwei Gluten
löschen, die dritte brennen lassen, weil erst ihr Loch den Weg zum Ausgang öffnet.

# Tests und Abgabe

Alle Tests grün (`build/t3/run_all.sh`, jede Godot-Instanz mit umgeleitetem `APPDATA`):

| Prüfung | Ergebnis |
|---|---|
| Gleichheit Solver ↔ Spiel | GRÜN |
| Regelfälle (`test_new_rules.py`) | 509 Fälle, 0 Fehler |
| `verify_all.py` | 205 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `verify_all.py --parked` | 64 geparkte Räume, 0 Fehler |
| `check_rooms.py` | 65 Level, 205 Räume, 0 Fehler, 23 Warnungen |
| replay_all | 205 Räume gespielt, 0 Fehler |
| parked_replay | 64 Räume gespielt, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4290 Aktionen über Eingabe, 0 per Taste, 0 Fehler |
| safe_area_test | 3312 Prüfungen, 0 Fehler |
| sound, smoke, flow, room_flow, gesture, tap_path, story, death, worlds, new_rules, new_view, facing, boulder, echo_anim, scroll, migrate, rain_view, wut_view (neu) | je 0 Fehler, 0 Skriptfehler |

Die 23 Warnungen:
- A5 für die Bonuslevel von Welt 1, 2, 4 und 5,
- A1 für Welt 1,
- W6d für Welt 1 und 2,
- W6 für Welt 4.

Neu in T3 ist nur A5 für w02_13. Alle anderen standen schon vor dem Lauf.

Durch T3 weggefallen sind:
- A1 für Welt 2: Vorher wog der Abschluss 417, sechs Level waren schwerer.
- A1 für Welt 4.
- W6d für Welt 4: Die Drittel-Mittel waren 254, 582, 206.

Besser, aber nicht weg ist W6d in Welt 2: Die Drittel-Mittel lagen bei 671, 565 und 344,
jetzt bei 718, 600 und 683.

**Korrektur am Test `playthrough_all`:** Auf dem Weg zum Tropfen in w04_11_03 steigt
Inky über das Leiterende hinaus und fällt zurück; das kostet einen Zug Warten. Im Spiel
geht das mit einem Tipp auf die Zelle über der Leiter. Der Test tippte bisher nur auf
Inkys Endfeld und hat diesen Tipp jetzt dazubekommen.

- **Spielstand von Kiki:** `progress.save` ist vom 08.12.2026, 13:25, hat Version 3 und
  ist unverändert. Jeder Godot-Aufruf zum Testen und Aufnehmen lief mit eigenem
  `APPDATA` (`build/t1/appdata`).
- **Bilder:**
  - Welt 4 je Mechanik in `docs/screenshots/t3/`.
  - Welt 2 je Mechanik in `docs/screenshots/t3/welt2/`, 57 Bilder. Die Aufnahmen aus den
    echten Räumen beginnen mit `echt_`.
  - Je neuem oder geändertem Raum in `docs/screenshots/t3/raeume/`.
- **APK:** siehe `APK.txt` in der Abgabe.

# Fragen an die Regie

1. **w04_13:** Soll das Bonuslevel von Welt 4 neu gebaut werden, damit A5 verschwindet?
   Bisher bleibt es nach dem Auftrag unverändert.
2. **Bonus „Alte Seite“:** Darf er leichter sein als die normalen Level? Als Rückfall ins
   Leugnen ist ein leichtes Level vielleicht sogar richtig.
3. **Glut-Dauer:** Bleibt Takt 2, oder soll eine Glut 3 bis 4 Takte brennen (Punkt 3
   oben)?
4. **Rissige Wand als Deckel:** Soll der fallende Brocken in der Lücke liegen bleiben
   (Punkt 1 oben)?
5. **Darstellung:** Ist das Ruckeln des Bildes bei Presse und Brocken so gemeint?
