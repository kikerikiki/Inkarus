# Bericht Lauf D: Spieltest-Korrekturen (Regeln, Steuerung, Räume)

Branch `redo/rooms`, Auftrag `docs/auftraege/origami_tusche/lauf_d/AUFTRAG_LAUF_D.md`.
Alt = Ende Lauf C (`bf6ffcd`). Entscheidungen: `docs/DECISIONS.md`, „Lauf D“ (Teil 1,
Teil 2 und 4, Teil 3). Anhang mit Rastern, Ideen, Irrwegen und Gedanken:
`docs/reports/lauf_d_raeume.md`.

**Halt nach Teil 1 und 2 nicht ausgelöst:** In Welt 1 und 2 änderten zwei Räume
ihre Lösung oder Falle (w01_09_03 unlösbar, w01_08_03 Falle „nein“), Schwelle 10.

## 1. Regeln (Teil 1)

- **1.1** Ein Diagonalschritt der Sichtlinie ist gesperrt, wenn beide Eckzellen fest
  sind (auch Echo, Block). Gilt für Wurf, Zurückholen, Vorschau.
- **1.2** Der Frosch wirft immer. Flug bis vor das erste Hindernis, dann Fall.
  Ist die erste Bahnzelle belegt, ist es ein Hüpfer. Neue Karte `frosch_aufprall`:
  „Steht etwas im Weg, endet der Flug davor. Dann fällst du.“ (Bild in Lauf E).
- **1.3** Neue Prüfung F1. In w03_06_02 und w03_07_03 ist die Wand weg.
- Beide Regeldateien zugleich geändert. Parität grün, mit zwei neuen Paritätsräumen
  (`par_los_corner`, `par_frog_impact`). `test_new_rules` hat 20 neue Fälle.
  Regel-Diff aller Räume: `build/ld/rule_diff.md`.
- Nach Teil 1 unlösbar: w01_09_03, w03_06_03, w03_09_01, w03_11_01, w03_12_01,
  w03_13_02, w04_03_03, w04_04_02, w04_13_03. Dazu Ablage 3 der geparkten alten
  Welt 3.
  Falle auf „nein“: w01_08_03, w03_09_03, w04_10_03.
  Länge oder Lösung anders: w03_05_03, w03_11_03, w03_12_03 (19 > 16), w04_12_02.

## 2. Steuerung (Teil 2)

Neue Wegsuche `TapPath`: Breitensuche über Inkys Zelle. Es gibt kein Warten und keinen
Umweg (2.2). Tödliches ist Ziel und Durchgang (2.1). Ein Tipp auf Frosch, Schiff oder
Koi heißt: die Zelle darüber (2.3).

**Ursache von 2.4 (w03_13_03):** Die Platte (7,2) liegt auf dem verkehrt gefalteten
Boden (7,3). Wer sie betritt, öffnet den Boden und fällt in derselben Aktion. (8,2)
erreicht man nur über die Platte. Die alte Wegsuche zählte als Ankunft nur die Zelle,
in der eine Aktion endet. Jeder Weg nach (8,2) endete auf der Platte mit dem Sturz,
also gab es nie einen Weg dorthin.
Behoben durch die Ankunft beim Betreten und einen „Geist-Schritt“: Die Suche geht
weiter, als stünde die Welt still. Ausgeführt wird nur bis zu diesem Schritt, dann
wirken die Regeln. Nicht nachstellbar war, dass die Platte selbst antippbar
erschien: Mit dem Code von Lauf C war sie in keinem der 948 Zustände per Tipp
erreichbar.

## 3. Räume (Teil 3)

### 3.1 Alle geänderten Räume je Welt

Wert alt → neu, sonst gleich. „Loch“ = mit Wand gefüllt (3.4). Lösung = andere
Solver-Lösung.

**Welt 1 (7 Räume):** w01_03_02, w01_06_02, w01_09_02 und w01_13_01 nur Löcher.
Dazu:

| Raum | Änderung | par/ink | Länge | Zustände | Falle | secret_par |
|---|---|---|---|---|---|---|
| w01_07_03 | X von (1,3) nach (1,1) | 2/2 | 9 | 564 → 790 | unloesbar | 1 → 2 |
| w01_08_03 | (1,2), (4,1), (5,1) geöffnet | 2/2 | 8 | 143 → 155 | unloesbar (Teil 1: nein) | – |
| w01_09_03 | (1,3), (4,2) geöffnet | 2/2 | 12 | 322 → 327 | unloesbar (Teil 1: unlösbar) | – |

**Welt 1 und 2, Begründung je Änderung:**
- w01_09_03: (1,3) ist die einzige Zelle, die die Ecke für den ersten Wurf T3,3
  wieder öffnet. Mit ihr allein fiel S2 (19 % gegen w01_02_03). (4,2) behebt das,
  Lösung `T3,3 R R R R L T5,3 S3,5 R T6,3 R R` unverändert.
- w01_08_03: (1,2) macht den Fallen-Wurf T3,2 wieder gültig, der Irrweg „erst die
  Pfütze füllen“ straft wieder. Mit (1,2) allein fiel S1 gegen w01_09_01 (38 %).
  Nur das Paar (4,1)+(5,1) behebt das und lässt alles andere gleich.
  Lösung `R T3,2 R R R T6,1 R R` unverändert.
- w01_07_03 (3.6): Vorher war der geheime Ausgang leichter (secret_par 1). Jetzt
  steht X zwei Zellen höher: Man holt die Stufe von der Sprosse zurück (die Idee des
  Raums) und baut mit beiden Echos einen Turm im Schacht. secret_par 2 = par, die
  Lösung ist länger: 12 statt 9 Züge. Hauptweg unverändert.
- w02_01_02 (3.5): X entfernt, die Zelle wird Boden. Lösung, par, Länge, Falle und
  Tropfen bleiben gleich.
- w02_08_03 (3.5, 3.6): X neu auf (6,1). Hauptweg par 2, Länge 8 (gleicher Zug,
  andere Schreibweise, weil X kein Wurfziel ist). Geheim: par 2, Länge 11: Zwei Echos
  unter der Leiter werden zum Turm, zurückholen, Grube füllen, aufsteigen.
  Falle war schon vorher „umweg“.
- Löcher in W1/W2 nur, wo Lösung, par, Länge, Falle und Zustandszahl gleich bleiben.

**Welt 2 (6 Räume):** w02_01_02 und w02_08_03 wie oben. w02_05_01, w02_09_01,
w02_09_02 und w02_12_05 nur Löcher.

**Welt 3 (18 Räume):** w03_06_01, w03_08_03, w03_09_02, w03_12_05 nur Löcher. Dazu:

| Raum | Was | par/ink | Länge | Zustände | Falle |
|---|---|---|---|---|---|
| w03_05_03 | neu (Frosch, 3.2), Karte frosch_aufprall | 2/2 | 9 → 8 | 564 → 259 | unloesbar |
| w03_06_02 | Wand (2,5) weg (1.3) | 1/1 | 12 | 142 → 148 | unloesbar |
| w03_06_03 | neu (Frosch, 3.2), X weg | 2/2 | 10 → 9 | 484 → 675 | unloesbar → tot |
| w03_07_01 | neu (3.3), bleibt leichtester Raum von L7 | 1/1 | 8 → 7 | 79 → 60 | unloesbar |
| w03_07_03 | Wand (5,2) weg (1.3), Wassertasche hält die Falle | 1/1 | 7 | 42 → 40 | unloesbar |
| w03_08_02 | Block vor dem Ausgang (W6) | 2/2 | 10 → 11 | 307 → 578 | unloesbar |
| w03_09_01 | neu (Ecke und Frosch) | 2/2 | 9 → 8 | 571 → 155 | unloesbar |
| w03_09_03 | Start versetzt, Falle neu | 2/2 | 9 → 7 | 405 → 333 | unloesbar |
| w03_11_01 | (3,2) geöffnet (Ecke) | 2/2 | 13 | 359 → 326 | unloesbar |
| w03_11_03 | neu um die alte Idee (1.3), geheimer Ausgang | 2/2 → 3 | 12 → 14 | 588 → 2164 | unloesbar |
| w03_12_01 | (7,4), (5,4) geöffnet (3.1) | 2/2 | 8 | 1112 → 1024 | unloesbar |
| w03_12_03 | neue Idee (Frosch, 1.3, R2) | 2/2 | 15 → 8 | 1194 → 384 | unloesbar |
| w03_13_01 | Tropfen hierher, Karte falt_verkehrt | 2/2 → 3 | 13 | 954 → 4182 | unloesbar |
| w03_13_02 | linke Hälfte neu (Ecke), Tropfen weg | 2/2 | 14 | 1019 → 962 | unloesbar |

**w03_12_01 (3.1):** Der erste Wurf geht gerade in die offene Rinne neben dem Start,
nicht mehr an Wänden vorbei. Die Nische über der Tür sieht man vom Start aus.

**Welt 4 (12 Räume):** w04_04_01, w04_11_01, w04_12_02 nur Löcher. Dazu:

| Raum | Was | par/ink | Länge | Zustände | Falle |
|---|---|---|---|---|---|
| w04_03_03 | neu (Ecke) | 2/2 | 14 → 13 | 370 → 257 | unloesbar |
| w04_04_02 | neu (Ecke), Art opfern → reihenfolge | 2/2 | 8 → 10 | 434 → 248 | unloesbar |
| w04_07_02 | X weg | 2/3 | 9 | 1824 → 1726 | tot |
| w04_07_03 | entschärft: Koi-Bahn eine Zelle kürzer (3.7) | 2/2 | 11 → 9 | 1323 → 1053 | tot |
| w04_09_03 | Zelle (7,3) zurück (Ecke), Loch (7,5) | 2/2 | 13 | 475 → 452 | tot |
| w04_10_01 | geheimer Ausgang in neuer Grube | 2/3 | 16 | 7317 → 7029 | unloesbar |
| w04_10_03 | Kopf: Falle mitten im Raum (m4,7), Text | 2/2 | 14 | 914 → 576 | mitten: unloesbar |
| w04_12_02 | Loch; neue Solver-Lösung, Texte stimmen | 2/2 | 16 | 3277 → 3080 | unloesbar |
| w04_13_01 | Karte falt_verkehrt | 1/1 | 6 | 74 | unloesbar |
| w04_13_03 | (4,3) wird zweite Platte (Ecke) | 2/2 | 15 | 899 → 820 | unloesbar, 2 Minimallösungen |

Neue und ersetzte Räume mit Irrweg und Gedanke alt/neu stehen im Anhang
`lauf_d_raeume.md`. Kurz:

| Raum | Irrweg (neu) | Gedanke (neu) |
|---|---|---|
| w03_05_03 | Echo gleich auf die Platte: Der feste Boden stoppt den Flug, Inky fällt in die Dornen. | Ein fester Faltboden in der Bahn ist ein Hindernis: erst fliegen, dann drücken. |
| w03_06_03 | Über den Frosch übers Wasser wie zwei Räume vorher: zu breit, Inky ertrinkt. | Ein gefülltes Wasserfeld ist der Prellbock: Der Block prallt davon in die Kerbe auf die Platte. |
| w03_07_01 | Gleich werfen: Das Loch reißt über der falschen Grube. | Ein Loch bleibt ein Loch: dort aufreißen, wo du hinunter willst. |
| w03_08_02 | Echo in die Scherengrube: zerschnitten. | Block auf den Ausgang schieben, Echo von der Platte holen: Der Boden öffnet sich, der Block wird Boden. |
| w03_09_01 | Echo in den Schacht werfen: Der Wind treibt es in die Dornen. | Der Frosch ist windfest: Er wirft das Echo an die Tür, es fällt auf die Platte. |
| w03_09_03 | Echo am Rand treiben lassen: Es fällt durch den offenen Faltboden in die Dornen. | Eine Zelle rechts neben die Spalte der Platte zielen (wie vorher). |
| w03_11_03 | Links hinab zum Ausgang: Aus der Grube führt kein Weg hinauf. | In der Flugbahn stehen: Das Echo hüpft nur und bleibt als Stufe liegen. |
| w03_12_03 | Echo in die Schere daneben: zerschnitten. | Erst fliegt das Echo, dann du: Dein Flug endet davor, so kommst du im offenen Takt an. |
| w03_13_02 | (wie vorher) Echo in die Mulde: fällt ins Wasser, die Fähre kommt nicht durch. | Echo durchs Papier auf die Platte, unten zurückholen: Die fernen Böden werden fest. |
| w04_03_03 | Wurf in die Grube unter dem Pinsel bindet das einzige Echo. | Echo ans Ende der Strichbahn: Der kurze Strich lässt ein Fenster. |
| w04_04_02 | Erst zum Tor springen: unlösbar. Wer nach der Platte wartet, fällt durch die Falltür. | Nasse Tinte drückt noch nicht: Wirf auf die Platte und spring sofort. |

### 3.2 bis 3.3

Siehe die Tabellen oben. Die zahmen Froschräume (05_03, 06_03, 09_01) haben neue Ideen,
der Aufprall ist darin ein Werkzeug. Level 5 hat jetzt die Karte `frosch_aufprall`
in w03_05_03, die Texte stimmen. Ehrlich: In w03_05_03 ist der Aufprall eine Gefahr
für Inky, ein Werkzeug ist er in 06_03, 09_01 und 12_03.

### 3.4 Löcher (`tools/dev/hole_scan.py`)

Gefüllt: **Welt 1: 6 in 4 Räumen, Welt 2: 9 in 4, Welt 3: 9 in 8, Welt 4: 7 in 4**.
Messung: jede Zelle, die eine Regel in einem erreichbaren Zustand abfragt (Inky,
Objekte, gültige Würfe samt Sichtlinie, Flug, Strich). Dazu die Luft direkt über
Inky. Gefüllt wurde nur, wenn Lösung, par, Länge, Falle und Zustandszahl gleich
blieben.
Offen gelassen: 6 Löcher in w01_01_03, w01_09_01 und w03_11_02. Die Füllung macht
diese Räume zu Duplikaten oder gleichen Silhouetten (G1, S1, S2).
In w01_09_02 hat die Decke jetzt Kerben (Bild `raeume/w01_09_02.png`).

### 3.5 und 3.6 Geheime Ausgänge (Prüfungen G5, G6, Fehler)

| Welt | vorher | jetzt | par | secret_par | Länge Haupt / geheim |
|---|---|---|---|---|---|
| 1 | w01_07_03 | w01_07_03 (X zwei höher) | 2 | 2 | 9 / 12 |
| 2 | w02_01_02 | **w02_08_03** | 2 | 2 | 8 / 11 |
| 3 | w03_06_03 | **w03_11_03** | 2 | 3 | 14 / 7 |
| 4 | w04_07_02 | **w04_10_01** | 2 | 3 | 16 / 20 |

- Welt 2 öffnet den Bonus jetzt nach Level 8: Brocken (L2), Stacheln (L3) und Waage
  (L5) sind dann erklärt. In Level 5 bis 7 passte X nirgends ohne zweiten Eingriff.
- Welt 3 öffnet nach Level 11, nach der Schere aus Level 8.
- Welt 4 öffnet nach Level 10, nach Bambus (L8) und Presse (L9). Die Grube unter X
  braucht alle drei Echos, also muss der Strich über dem Spross zurück: das Thema
  der Welt.
- Beide Bonuslevel (W3, W4) haben im ersten Raum die neue Karte `falt_verkehrt`:
  „Verkehrt gefaltet: Ohne Druck ist der Boden fest, gedrückt wird er Luft.“ Das Bild
  ist bis Lauf E der Faltboden.
- Wer einen alten geheimen Ausgang schon gefunden hat, behält seinen Bonus (die
  Freischaltung hängt an der Welt).

### 3.7 Takt

- Alle Scheren-, Koi-, Presse- und Bambusräume wurden angesehen. Die Scherenräume
  in W3 L8–13 führen den Takt in ihrer Idee (Takt-Rätsel), sie bleiben.
- In W4 gibt es höchstens ein bis zwei Paar Wartezüge, und am Ufer ist Platz.
- **w04_07_03 entschärft:** Statt fünf reiner Wartezüge (R L R L R) sind es drei.
- **w04_10_02 begründet:** Die Lösung hat keine reinen Wartezüge. Der Takt kommt
  aus dem Strich, den der Spieler zieht, und Reihe 3 bietet Platz zum Hin und Her.

### 3.8 Kurve und Finale

- Median der Zustände W1 135, W2 314, W3 326, W4 452 (Lauf C: 137, 332, 405, 475).
  Die Eckenregel nahm vielen Räumen Würfe. W3 fiel auf 273, W4 allein durch die
  Regel auf 320.
- Behoben ohne Polster:
  - w03_06_03 und w03_08_02 bekamen eine echte zweite Entscheidung (Reihenfolge,
    Block).
  - w04_09_03 bekam die eine Zelle zurück, deren Ecke ihm Würfe nahm.
- Finale: w04_12 bleibt das schwerste Level bei par (A2/A3 ohne Warnung),
  w03_12 ist das schwerste von W3.
- `check_rooms`: **0 Fehler, 16 Warnungen**. Davon in W3/W4 nur A5: Der Bonus w04_13
  (724) liegt unter w04_08 (739) und w04_10 (1388).

## 4. Darstellung (Teil 4)

Bilder in `docs/screenshots/lauf_d/`:
- Seidenpapier: `seidenpapier_*.png`. Flug, Aufschlag, Riss, erst dann fällt das Echo.
- Koi im Wasser: `koi_leer.png`, `koi_mit_echo.png`, `koi_mit_inky.png`.
- Karte oben mittig: `karte_oben_mittig.png`. Zwei Karten nacheinander:
  `karten_1_von_2.png`, `karten_2_von_2.png`.
- Block und Brocken lösen sich auf, etwa 0,4 s: `block_loest_sich_1..3.png`,
  `brocken_loest_sich_1..3.png`.
- Froschflug mit Aufprall: `frosch_aufprall_025..100.png` und `_danach.png`. Der Flug
  endet vor der Wand, Staub, Fall.
- Neue Räume: `raeume/<raum>.png` (21 Bilder).
- Windpfeile unverändert (4.5).

## 5. Tests und Export (Teil 5)

- Grün:
  - Parität, `test_new_rules`, `verify_all` (164 Räume, 3 Testräume, 29
    Negativfälle) und `verify_all --parked`, `test_extras`, `test_death`.
  - `check_rooms` 0 Fehler (mit F1, G5, G6).
  - Godot-Tests: `smoke_test`, `flow_test`, `room_flow_test`, `gesture_test`,
    `tap_path_test`, `story_test`, `death_test`, `safe_area_test` (2992 Prüfungen),
    `worlds_test`, `new_rules_test`, `new_view_test`, `facing_test`, `boulder_test`,
    `echo_anim_test`.
  - `replay_all` (164 Räume), `parked_replay` (41), `playthrough_all`: 52 Level,
    164 Räume, 3625 Aktionen über Eingabe-Ereignisse, 0 Fehler.
- `scroll_test`: 2 Fehler (Übergangslänge in Frames, Neustart im Aufrollen). Sie
  waren schon am Ende von Lauf C da (geprüft auf `bf6ffcd`) und sind nicht neu.
- `new_rules_test` erwartete noch den Schutz vor dem Tod. Jetzt prüft er nach 2.1,
  dass der Tipp hinter die Platte ausgeführt wird und tötet.
- APK `build/lauf_d.apk` (53,1 MB). Der Stand ist nach `redo/rooms` gepusht, für
  Codemagic (iOS).

## 6. Regeln, die sich als schlecht erweisen (nicht geändert)

1. **Ecken aus Objekten.** 1.1 zählt Echo und Block als Ecke.
   - Beleg: w01_08_03, w01_09_03 und die geparkte Ablage 3 („wirf über die Schulter
     des Blocks“) brachen an einem Block. Der Wurf über einen Block sieht natürlich
     aus.
   - Vorschlag: Nur Wände und feste Böden bilden eine Ecke.
2. **Die Froschbahn selbst prüft keine Ecken.** Der erste Bahnschritt `P → (P.x+fd,
   P.y-1)` ist diagonal.
   - Beleg: keiner im Spiel, der Fall ist möglich, aber nicht gemessen.
   - Vorschlag: Sind beide Ecken fest, ist es ein Hüpfer.
3. **F1 nimmt kurze Flüge wörtlich.** Die Zelle `(P.x+2fd, P.y)` muss frei sein, auch
   wenn der Flug vorher endet.
   - Beleg: In w03_12_03 endete der Flug in der ersten Bahnzelle, der Frosch musste
     trotzdem weg.
   - Vorschlag: F1 nur für Flüge, die die zweite Bahnzelle erreichen.
4. **W6 als strenge Kette.** Die Eckenregel senkte die Mediane um bis zu 130.
   - Beleg: Ein Bauer musste W3 zwischen 314 und W4 einpassen. Zwei ehrliche Räume
     über 314 ergaben 326, damit lag W4 (320) darunter. Erst eine Zelle in
     w04_09_03 löste das.
   - Vorschlag: W6 mit Abstand oder als Warnung, oder den Median bei par messen.
5. **G6 „die Idee zweimal“** ist nicht prüfbar. Die Maschine prüft nur, ob die
   geheime Lösung länger ist.
   - Beleg: W1 und W2 haben gleiches par und eine längere Lösung. In w02_08_03
     wird der Irrweg zum Werkzeug, nicht die Idee wiederholt. In w03_11_03 ist der
     geheime Weg (7) kürzer, aber teurer (3 Echos).
   - Vorschlag: Die Regie entscheidet, ob das genügt.
6. **3.4 mit Kopffreiheit** füllt Decken lückenhaft.
   - Beleg: w01_09_02 hat Kerben in der Decke.
   - Vorschlag: nur Taschen füllen, die vollständig von Wand umgeben sind oder am Rand
     liegen, oder die Regie sieht sich die Bilder an.

## 7. Offen

- Fragen an die Regie: Abschnitt 6, Punkte 1 bis 6.
- Bilder mit Platzhaltern bis Lauf E: die Karten `frosch_aufprall` und
  `falt_verkehrt`.
- Schwach:
  - w03_07_01 und w03_09_03 haben Länge 7.
  - In w04_10_03 liegt die Falle mitten im Raum, kein erster Zug ist eine Falle.
  - Der Bonus von W4 liegt unter Level 10 (A5).
  - w03_06_03 hat einen hohen Anteil an Sackgassen (der falsche Reihenfolge-Ast).
- Nicht geprüft:
  - Ob man den Takt am Handy aus dem Bild ablesen kann.
  - Die Texte der neuen Räume hat noch kein Mensch gelesen.
