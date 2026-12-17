# Bericht Lauf N10: Erklärkarten nah und mit Pfeilen, Brandlöcher, Weichpapier, Notizen

Basis: N9 `a39dae5a`. Teststufe 1, kein Solver-Lauf. Räume, Regeln, Solver und Lösungen sind unverändert
(Diff-Wächter leer). Nichts wurde auf einem echten Handy geprüft.

## Kurz

- **Erklärkarten:** Alle 66 Bilder sind neu. 64 sind Nahaufnahmen von 2,5 bis 4 Zellen Breite, `sterne` und `undo`
  bleiben wie in N9. Sieben Karten sind zweigeteilt (vorher links, nachher rechts). 35 Karten tragen Pfeile, darunter
  alle 23 Pflichtkarten.
- **Welt 2:** 66 von 75 Brandlöchern (N9: 57). Drei Räume bleiben ohne Loch, obwohl ihr Soll mindestens 1 ist.
- **Weichpapier:** Ganz und gerissen haben jetzt die dunkle Kante wie das Löschblatt.
- **Notizen:** Neuer Hintergrund, aber auf einer Annahme (siehe unten).
- **Größe:** APK 60,01 MB, das sind 0,43 MB weniger als N9.

## Was du entscheiden oder wissen solltest

1. **Menü-Hintergrund ist eine Annahme.** Der Auftrag sagt, der Notizen-Bildschirm solle den Hintergrund der übrigen
   Menüs seit N7 bekommen. Den gab es nicht: Notizen, Einstellungen, Skins, Abspann und die Unterlage der Bildfolgen
   nutzten alle dasselbe alte Linienpapier (`UiKit.menu_background()`). Wir haben für alle fünf das gemalte Papier von
   Welt 1 genommen (`textures/n7/hintergrund/welt1.webp`). Es hat links oben eine blasse gelbe Sonne. Wenn du ein
   anderes Bild willst: eine Konstante in `game/scripts/ui/ui_kit.gd`.
2. **Drei Räume ohne Brandloch:** `w02_04_03`, `w02_12_01`, `w02_12_04`. Dort lässt sich der Abstand von 0,5 Zellen zur
   offenen Zelle nirgends auf dem Papier einhalten (größter erreichbarer Abstand 0,08 / 0,24 / 0,29 Zellen). Das Ziel
   des Auftrags (jeder Raum mit Soll ≥ 1 hat ein Loch) ist für diese drei verfehlt. Abhilfe wäre ein kleinerer
   Abstand oder ein kleineres Loch; das haben wir nicht eigenmächtig geändert.
3. **28 Karten erklären ihre Regel ohne Text nicht** (⚠ in der Liste unten). Meist fehlt die Folge der Handlung im
   Bild (Tod, Brechen, Wachsen, Kosten), die ein Standbild nicht zeigt.
4. **Antipp-Zeichen nur auf `laufen`.** `platte` und `lampe` haben keines, weil ihr Text kein Antippen beschreibt
   („Die Tür ist offen, solange … daraufdrückt“, „Im Lichtkegel trocknet ein Echo sofort“). Das Zeichen ist etwa
   0,67 Zellen groß; sein Strich ist dabei rechnerisch rund 3 px dick, also dünner als die 8 bis 12 px der Pfeile.
   Bei 8 px Strich wäre es größer als eine Zelle.
5. **`nass_schieben` hat zwei Pfeile:** den blauen Schiebepfeil des Spiels und den gelieferten geraden Pfeil darüber.
   Das ist doppelt, erfüllt aber die Pflichtliste.
6. **`nassplatte` ist nicht zweigeteilt**, obwohl erlaubt: Platte und Tür passen nicht in eine halbe Breite.
7. **`risswand`, `kaffee`, `zahnluecke`, `wurfweite`, `nassplatte`, `falt_verkehrt`, `ausgang_luft`** stammen aus
   kleinen Testaufbauten (`tools/dev/fixtures_n9/`), nicht aus Räumen des Spiels. `risswand` ist neu dazugekommen.
8. **„Mechanik mindestens ein Viertel der Bildfläche“:** Bei einigen Karten zählt der Test Inky oder die Wirkzone zur
   Mechanik mit (zum Beispiel `block`, `punkte`, `boulder`, `bambus`, `pfuetze`). Das ist unsere Auslegung.
9. **Nasse Figuren wirken weich.** Das Spiel zeichnet nasse Echos so; hochskaliert wird nichts mehr (Aufnahme mit
   216 px je Zelle, Bilder höchstens 192 px je Zelle). Gegen einen Spielausschnitt bei 100 % ist das nicht verglichen.
10. **Deine `game/export_presets.cfg`** hat einen neuen Ausschluss bekommen: `textures/menu/hintergrund_menue.jpg`.
    Sicherung vorher: `build/n10/export_presets.cfg.vor_n10`.

## Teil 1 und 2: Erklärkarten

- Werkzeug: `tools/dev/t2_shot.gd -- karten`, Katalog `tools/dev/n9_karten.json` (Raum, Ausschnitt, Zustand, Pfeile je
  Karte), Pfeile backt `tools/dev/n10_pfeile.gd` ein. Ein Lauf über alle 66 dauert etwa 4 Minuten und braucht ein Fenster.
- Die sechs gelieferten Pfeilbilder liegen unverändert in `tools/dev/pfeile/` und kommen nicht in die APK.
- Pfeile: Farbe `ui_tinte` der Kartenwelt, Lichthof `#fcf6e6` 6 px, Strich 9 bis 12 px (gemessen 9 px bei Faktor 1),
  jeder Pfeil samt Lichthof mindestens 8 px vom Bildrand. Der Test `n10_k_view_test` prüft das.
- Zweigeteilt: `fass`, `sand`, `glut_loeschen`, `faltboden`, `notiz`, `weichpapier`, `loeschblatt`.
- Inky und Echos sind ganz im Bild oder gar nicht. Am Rand angeschnitten sind noch Nebendinge: ein Tropfen in `glut`,
  `frosch_wurf` und `ausgang_luft`, der Frosch unten in `frosch_wurf` und `frosch_aufprall`.

### Alle 66 Karten, eine Zeile je Karte

- **laufen** (w01_01_01, Welt 1, Ausschnitt 4.0 Zellen): Inky unten links, Stufen nach oben rechts; Pfeil: gerade von Inky zur Zielstelle, dazu tipp (Ring mit Punkt) am Ziel.
- **fallen** (w01_01_02, Welt 1, Ausschnitt 3.4 Zellen): Inky auf der Kante, Schacht darunter; Pfeil: fall in den Schacht.
- **tropfen** (w01_01_03, Welt 1, Ausschnitt 2.5 Zellen): ein Tintentropfen, Inky nicht im Bild; Pfeil: –.
- **sterne** (w01_01_03, Welt 1, Fenster): Ende-Tafel mit drei Sternen (wie N9); Pfeil: –.
- **werfen** (w01_02_01, Welt 1, Ausschnitt 4.0 Zellen): Inky links, Echo rechts auf dem Absatz; Pfeil: bogen von Inky zum Echo.
- **steigen** (w01_02_02, Welt 1, Ausschnitt 3.2 Zellen): Inky und festes Echo nebeneinander; Pfeil: hoch (Sprung auf das Echo).
- **saugen** (w01_02_03, Welt 1, Ausschnitt 4.0 Zellen): Echo links, Inky rechts; Pfeil: zurueck (gestrichelt) vom Echo zu Inky.
- **budget** (w01_03_01, Welt 1, Ausschnitt 3.6 Zellen): Inky und zwei Echos, Inky blasser; Pfeil: bogen Inky zum neuen Echo. ⚠ Kosten (Tinte) nur an der blasseren Inky erkennbar, nicht ohne Text.
- **letztes** (w01_03_02, Welt 1, Ausschnitt 3.2 Zellen): Inky und Echo, hohe Wand rechts; Pfeil: bogen über die Wand. ⚠ Das Auflösen beim Selbstwurf ist nicht im Bild, nicht ohne Text.
- **undo** (w01_03_02, Welt 1, Fenster): Knöpfe Zurück und Neustart (HUD, wie N9); Pfeil: –.
- **platte** (w01_04_01, Welt 1, Ausschnitt 4.0 Zellen): Platte, Inky, Echo, Tür geschlossen und offen; Pfeil: –. ⚠ Tür offen/zu nur an einem Zustand, nicht ohne Text.
- **pfuetze** (w01_05_01, Welt 1, Ausschnitt 3.6 Zellen): Inky auf der Kante, Pfütze ganz und mittig; Pfeil: –. ⚠ Tod und Füllen durch ein Echo nicht im Bild.
- **radierer** (w01_06_01, Welt 1, Ausschnitt 2.8 Zellen): Radiergummi im roten Rahmen; Pfeil: –. ⚠ Wirkung (Löschen) nicht im Bild.
- **leiter** (w01_07_01, Welt 1, Ausschnitt 3.2 Zellen): Inky am Fuß der Leiter; Pfeil: hoch neben der Leiter.
- **block** (w01_08_01, Welt 1, Ausschnitt 3.4 Zellen): Inky links, Schiebeblock rechts; Pfeil: gerade in Schieberichtung.
- **punkte** (w01_09_01, Welt 1, Ausschnitt 2.6 Zellen): Wurfring und Inky; Pfeil: bogen von Inky zum Ring.
- **riss** (w01_10_01, Welt 1, Ausschnitt 3.6 Zellen): zwei Risse im Papier; Pfeil: bogen von Riss zu Riss.
- **geheimriss** (w01_07_03, Welt 1, Ausschnitt 2.6 Zellen): Riss im Papier; Pfeil: –. ⚠ Bonuslevel/geheimer Ausgang nicht im Bild.
- **notiz** (w01_10_02, Welt 1, zweigeteilt): links Zettel da, rechts Zettel weg, Inky steht rechts; Pfeil: –.
- **fass** (w01_11_01, Welt 1, zweigeteilt): links volles Fass, rechts leeres Fass; Pfeil: gerade von Inky zum Fass.
- **fresser** (w01_11_02, Welt 1, Ausschnitt 2.8 Zellen): Tintenfresser rollt auf Echo zu; Pfeil: gerade (Fahrtrichtung).
- **sand** (w02_01_01, Welt 2, zweigeteilt): links Wurf in den Sand, rechts Echo eingesunken, Sand fest; Pfeil: bogen von Inky in den Sand.
- **boulder** (w02_02_01, Welt 2, Ausschnitt 4.0 Zellen): Inky, Brocken auf der Kante, Lücke; Pfeil: gerade + fall (rollt, fällt in die Lücke).
- **spikes** (w02_03_01, Welt 2, Ausschnitt 3.2 Zellen): Inky neben Dornenreihe; Pfeil: –. ⚠ Tod und Echo-Verlust nicht im Bild.
- **wind** (w02_04_01, Welt 2, Ausschnitt 4.0 Zellen): Inky, Echo, Windzeichen; Pfeil: bogen (Wurf) + gerade (Wind). ⚠ Landung nur durch Echo + zwei Pfeile, ohne Text schwer lesbar.
- **waage** (w02_05_01, Welt 2, Ausschnitt 4.0 Zellen): Inky auf der gesenkten Schale; Pfeil: –. ⚠ Gewichtsregel nicht im Bild.
- **glut** (w02_06_01, Welt 2, Ausschnitt 2.5 Zellen): Glutblock mit Flammen; Pfeil: –. ⚠ Fressen des Bodens nicht im Bild.
- **glut_loeschen** (w02_06_02, Welt 2, zweigeteilt): links Glut brennt, rechts Glut erloschen (Echo verschwunden); Pfeil: –.
- **risswand** (Fixture risswand, Welt 2, Ausschnitt 3.0 Zellen): Brocken links, rissige Wand rechts (Vorher-Zustand, Fixture); Pfeil: gerade vom Brocken zur Wand. ⚠ Brechen und Weiterfallen nicht im Bild.
- **nass** (w05_04_01, Welt 5, Ausschnitt 2.5 Zellen): nasses Echo (weich) neben Inky, Tropfenanzeige; Pfeil: –. ⚠ Nass/trocken nur über die weiche Darstellung und Blasen.
- **lampe** (w05_05_01, Welt 5, Ausschnitt 4.0 Zellen): Lichtkegel, Echo im Licht; Pfeil: –.
- **papier** (w03_07_01, Welt 3, Ausschnitt 3.6 Zellen): Papierbrücke über der Lücke, Inky links; Pfeil: –. ⚠ Brechen unter dem Echo nicht im Bild.
- **presse** (w05_09_01, Welt 5, Ausschnitt 3.2 Zellen): Presse, rot schraffiert offen; Pfeil: –.
- **kaffee** (Fixture kaffee, Welt 5, Ausschnitt 3.2 Zellen): Inky und Echo im Kaffeefleck; Pfeil: bogen vom Echo zum Fleck. ⚠ Kleben statt Fallen nicht im Bild.
- **zahnluecke** (Fixture zahnluecke, Welt 5, Ausschnitt 2.6 Zellen): Zahnlücke, Echo davor; Pfeil: bogen zur Lücke. ⚠ gefüllter Zustand fehlt.
- **dauernass** (w05_12_02, Welt 5, Ausschnitt 3.0 Zellen): Lampe, nasse Fläche; Pfeil: –. ⚠ Trocknen nur im Licht nicht im Bild.
- **wurfweite** (Fixture wurfweite, Welt 1, Ausschnitt 3.6 Zellen): Inky, Ziel in Reichweite; Pfeil: bogen zum Ziel. ⚠ Grenze von zwei Feldern nicht erkennbar.
- **wind_rechts** (w02_04_01, Welt 2, Ausschnitt 4.0 Zellen): Vorschau-Ziel, Windzeichen; Pfeil: gerade zur Landezelle rechts.
- **wind_links** (w02_09_01, Welt 2, Ausschnitt 3.2 Zellen): Echo im Wind, Glut rechts; Pfeil: gerade nach links.
- **nassplatte** (Fixture nassplatte, Welt 5, Ausschnitt 4.0 Zellen): Inky mit nassem Echo auf Platte, Tür geschlossen; Pfeil: –. ⚠ trocken/nass nicht gegenübergestellt.
- **faltboden** (w03_01_01, Welt 3, zweigeteilt): links gefaltet (Luft), rechts zu Boden gefaltet; Pfeil: fall (über dem Boden).
- **falt_verkehrt** (Fixture falt_verkehrt, Welt 3, Ausschnitt 3.2 Zellen): verkehrt gefalteter Boden, Platte; Pfeil: fall (über dem Boden).
- **schiff** (w03_03_01, Welt 3, Ausschnitt 4.0 Zellen): Inky über dem Papierschiff; Pfeil: gerade von Inky zum Schiff. ⚠ Mitfahren nicht im Bild.
- **schiff_stopp** (w03_04_02, Welt 3, Ausschnitt 4.0 Zellen): Schiff im Wasser, Leiter; Pfeil: gerade in Fahrtrichtung. ⚠ Gefülltes Wasser nicht eindeutig.
- **frosch** (w03_05_01, Welt 3, Ausschnitt 4.0 Zellen): Inky auf dem Faltfrosch; Pfeil: bogen (Flug).
- **frosch_wurf** (w03_06_01, Welt 3, Ausschnitt 4.0 Zellen): Inky und Frosch; Pfeil: bogen (Flug). ⚠ Echo im Flug nicht im Bild.
- **frosch_aufprall** (w03_05_03, Welt 3, Ausschnitt 4.0 Zellen): Inky und Frosch, Dornen im Weg; Pfeil: bogen zum Hindernis.
- **schere** (w03_08_01, Welt 3, Ausschnitt 2.5 Zellen): Inky neben der Schere mit Warnschein; Pfeil: –. ⚠ Schnappen nur durch den Warnschein, nicht ohne Text.
- **frosch_muede** (w03_12_04, Welt 3, Ausschnitt 2.5 Zellen): Frosch mit Zahl 3 zwischen Wasser; Pfeil: –.
- **ausgang_luft** (Fixture falt_verkehrt, Welt 3, Ausschnitt 4.0 Zellen): Ausgang über der Lücke; Pfeil: fall unter dem Ausgang.
- **regen** (w04_01_01, Welt 4, Ausschnitt 4.0 Zellen): Regenfläche, Inky, Echo, Tropfenanzeige; Pfeil: –. ⚠ Verlaufen nach drei Zügen nur über die Anzeige.
- **nass_schieben** (w04_03_01, Welt 4, Ausschnitt 2.8 Zellen): Inky und nasses Echo mit Schiebe-Pfeil des Spiels; Pfeil: gerade über dem Echo (zusätzlich zum Spielpfeil).
- **haken** (w04_04_01, Welt 4, Ausschnitt 3.2 Zellen): Echo am Haken in der Luft; Pfeil: –.
- **weichpapier** (w04_05_01, Welt 4, zweigeteilt): links Papier ganz, rechts gerissen; Pfeil: fall durch die Lücke.
- **loeschblatt** (w04_08_01, Welt 4, zweigeteilt): links Löschblatt leer, rechts Echo darauf; Pfeil: –.
- **wolke** (w04_09_01, Welt 4, Ausschnitt 4.0 Zellen): Wolke, Regen darunter, Inky; Pfeil: –.
- **dunkel** (w04_11_01, Welt 4, Ausschnitt 4.0 Zellen): Dunkelheit, Stopper; Pfeil: –. ⚠ Wachsen und Tod nicht im Bild.
- **pinsel** (w05_01_01, Welt 5, Ausschnitt 4.0 Zellen): Echo auf Pinselpunkt, Strich; Pfeil: –.
- **pinsel_hoch** (w05_02_01, Welt 5, Ausschnitt 4.0 Zellen): Strich nach oben; Pfeil: hoch neben dem Strich.
- **pinsel_weg** (w05_03_01, Welt 5, Ausschnitt 4.0 Zellen): Strich, Echo links; Pfeil: zurueck (Echo holen).
- **pinsel_nass** (w05_04_03, Welt 5, Ausschnitt 3.6 Zellen): Inky und nasses Echo am Pinselpunkt; Pfeil: –. ⚠ Verzögerung (Strich beim Trocknen) nicht im Bild.
- **koi** (w05_06_01, Welt 5, Ausschnitt 3.2 Zellen): Koi im Wasser; Pfeil: gerade (Schwimmrichtung).
- **bambus_schlaf** (w05_08_01, Welt 5, Ausschnitt 3.2 Zellen): schlafender Bambus, Inky weit weg; Pfeil: –.
- **bambus** (w05_08_01, Welt 5, Ausschnitt 4.0 Zellen): wacher Bambus, Tropfen, Inky; Pfeil: –. ⚠ Wachsen alle zwei Aktionen nicht im Bild.
- **altes_echo** (w05_02_02, Welt 5, Ausschnitt 3.2 Zellen): altes Echo, Block; Pfeil: –. ⚠ Nicht-Zurückholen nicht im Bild.
- **offenes_blatt** (w05_12_05, Welt 5, Ausschnitt 4.0 Zellen): leeres Blatt, Inky, Pinselpunkt des Spiels; Pfeil: –. ⚠ kein Pfeil, mehrere Ausgänge nicht im Bild.

⚠ bei 28 von 66 Karten.

## Teil 3: Brandlöcher in Welt 2

- Die Ausdehnung zählt jetzt ab Alpha 0,5 des Rand-Bildes (vorher 0,05). Findet der Zufall in 900 Würfen keinen Platz,
  sucht ein festes Raster weiter. Die Lage bleibt je Raum fest.
- Der Ruß wird an der Papiermaske und an den Holzstäben abgeschnitten. Gegenprobe mit einem Loch auf der Papierkante:
  ohne Schnitt 1968 veränderte Punkte auf dem roten Hintergrund, mit Schnitt 0.
- Kleinste Abstände: Seitenrand 0,21 Zellen, Stab 0,26, offene Zelle 0,51.
- Ist 66, Soll 75. Von 34 Räumen mit Soll ≥ 1 haben 31 mindestens ein Loch.

| Raum | Ist | Soll | Anmerkung |
|---|---:|---:|---|
| `w02_01_01` | 0 | 0 |  |
| `w02_01_02` | 0 | 0 |  |
| `w02_01_03` | 0 | 0 |  |
| `w02_02_01` | 0 | 0 |  |
| `w02_02_02` | 0 | 0 |  |
| `w02_02_03` | 0 | 0 |  |
| `w02_03_01` | 1 | 1 |  |
| `w02_03_02` | 1 | 1 |  |
| `w02_03_03` | 1 | 1 |  |
| `w02_04_01` | 1 | 1 |  |
| `w02_04_02` | 1 | 1 |  |
| `w02_04_03` | 0 | 1 | weniger als Soll |
| `w02_05_01` | 1 | 1 |  |
| `w02_05_02` | 1 | 1 |  |
| `w02_05_03` | 1 | 1 |  |
| `w02_06_01` | 2 | 2 |  |
| `w02_06_02` | 2 | 2 |  |
| `w02_06_03` | 2 | 2 |  |
| `w02_07_01` | 2 | 2 |  |
| `w02_07_02` | 2 | 2 |  |
| `w02_07_03` | 2 | 2 |  |
| `w02_08_01` | 2 | 2 |  |
| `w02_08_02` | 2 | 2 |  |
| `w02_08_03` | 2 | 2 |  |
| `w02_09_01` | 3 | 3 |  |
| `w02_09_02` | 3 | 3 |  |
| `w02_09_03` | 2 | 3 | weniger als Soll |
| `w02_10_01` | 3 | 3 |  |
| `w02_10_02` | 3 | 3 |  |
| `w02_10_03` | 3 | 3 |  |
| `w02_11_01` | 3 | 3 |  |
| `w02_11_02` | 3 | 3 |  |
| `w02_11_03` | 3 | 3 |  |
| `w02_12_01` | 0 | 3 | weniger als Soll |
| `w02_12_02` | 3 | 3 |  |
| `w02_12_03` | 3 | 3 |  |
| `w02_12_04` | 0 | 3 | weniger als Soll |
| `w02_12_05` | 2 | 3 | weniger als Soll |
| `w02_13_02` | 3 | 3 |  |
| `w02_13_03` | 3 | 3 |  |

## Teil 4: Weichpapier

Neuer Shader `game/shaders/n10_kante.gdshader`: Kante in `ui_tinte` Welt 4 (`#100e1c`), 2 px, unter dem Bild, für ganz,
belastet und gerissen, auch nach Rückgängig. Nur in Welt 4. Das Bild selbst ist unverändert.

## Teil 5: Notizen-Bildschirm

Menüs mit altem Hintergrund, alle mitgenommen: Notizen (Karten, Geschichte, Heftseiten), Einstellungen, Skins, Abspann,
Unterlage der Bildfolgen. Lage und Größe aller 349 Bedienelemente sind vor und nach der Änderung gleich
(`docs/screenshots/n10/r/layout_vorher.txt`, `layout_nachher.txt`). Die blassen Seitenzahlen der Heftseiten-Kacheln
und die Zählzeile sind auf dem neuen Papier etwas schwächer, aber lesbar.

## Größe

| | Byte | MB |
|---|---:|---:|
| N9 `build/n9_release_arm64.apk` | 60 439 895 | 60,44 |
| N10 `build/n10_release_arm64.apk` | 60 009 671 | 60,01 |
| Unterschied | −430 224 | −0,43 |

Kartenbilder importiert: 2,53 MB → 2,23 MB. Das alte Menübild (0,33 MB) ist aus dem Export.
`export_vollstaendig_test.py`: alles Geladene ist in der APK. Die APK ist wie bisher nur debug-signiert.

## Tests (Stufe 1, 852 s)

Auf dem zusammengeführten Stand, eigenes `APPDATA` (`build/n10/haupt/appdata`).

| Test | OK | Fehler |
|---|---:|---:|
| start_rauchtest | 11 | 0 |
| n10_k_view_test | 44 | 0 |
| n10_r_view_test | 42 | 0 |
| n9_k_view_test | 104 | 0 |
| n9_r_view_test | 37 | 0 |
| n9_e_view_test | 68 | 0 |
| n8_r_view_test | 138 | 0 |
| n8_e_view_test | 131 | 0 |
| n7_r_view_test | 100 | 0 |
| n7_e_view_test | 119 | 0 |
| n7_u_view_test | 111 | 0 |
| rain_view_test | 305 | 0 |
| n5_brand_view_test | 56 | 0 |
| scroll_test | 23 | 0 |
| skin_change_view_test | 109 | 0 |
| story_test | 68 | 0 |
| n1_weltkarte_view_test | 94 | 0 |
| w1_karte_view_test | 124 | 0 |
| katze_view_test | 63 | 0 |
| i18n_view_test | 79 | 0 |
| new_view_test | 137 | 0 |
| n3_b_view_test | 53 | 0 |
| n5_geheim_view_test | 122 | 0 |
| wut_view_test | 122 | 1 (Altfehler „Vorschau-Hinweis leer“, schon vor N8) |

Übersetzungsprüfung grün. Die Brandloch- und Menütests liefen vor dem Zusammenführen der Karten (624 s), die
Kartentests danach (228 s). Diff-Wächter:

```
$ git diff --stat a39dae5a -- game/levels/rooms tools/solver tools/dev/solutions.json
(leer)
```

## Bilder

Alle in `docs/screenshots/n10/`, auf dem zusammengeführten Stand.

- `k/karten_uebersicht.png`: alle 66 Karten.
- `k/karte_werfen_2x.png`, `karte_saugen_2x.png`, `karte_fass_2x.png`, `karte_schere_2x.png`, `karte_weichpapier_2x.png`:
  doppelte Größe (vergrößert aus dem 480 × 300-Bild).
- `k/karte_im_raum_werfen.jpg`, `karte_im_raum_weichpapier.jpg`, `karte_im_raum_sand.jpg`, `k/notizen_bildschirm.jpg`,
  `notizen_bildschirm_2.jpg`.
- `r/w02_12_01.jpg`, `w02_12_02.jpg`, `w02_03_03.jpg`: aufgenommen im geöffneten Level, so wie das Spiel sie zeigt
  (`tools/dev/n10_spiel_shot.gd`). Über eine einzelne Raumdatei geöffnet zählt das Spiel die Löcher anders; die ersten
  Belege des Strangs zeigten darum in `w02_12_02` zwei statt drei Löcher. `r/w02_12_02_loch_2x.png` als Ausschnitt.
- `r/w04_weichpapier_ganz_*.jpg`, `w04_weichpapier_gerissen_*.jpg` und je ein `_2x.png`.
- `r/menue_*.jpg`: Notizen (drei Reiter), Einstellungen, Skins, Abspann.

Selbst angesehen: die Übersicht aller 66 Karten (dreimal, nach jeder Runde), `karte_weichpapier_2x`, `karte_schere_2x`,
`karte_im_raum_weichpapier`, die drei Welt-2-Räume, Weichpapier gerissen 2×, Notizen mit neuem Hintergrund.
Nicht einzeln angesehen: `karte_werfen_2x`, `karte_saugen_2x`, `karte_fass_2x`, `karte_im_raum_sand`,
`notizen_bildschirm_2`, die Menübilder außer Notizen.

## Offene Punkte

- Drei Räume ohne Brandloch, zwei weitere unter Soll (`w02_09_03` 2/3, `w02_12_05` 2/3).
- 28 Karten mit ⚠.
- Menü-Hintergrund wartet auf deine Entscheidung.
- Der Katalog `n9_karten.json` entstand über ein Hilfsskript außerhalb des Repos; im Repo steht nur das fertige JSON,
  das direkt bearbeitet wird.
- Nichts auf einem echten Handy geprüft.

## Spieltest-Liste

1. Erklärkarten: Verstehst du `laufen`, `werfen`, `saugen`, `steigen` beim ersten Erscheinen allein aus Bild und Pfeil?
2. Zweigeteilte Karten (`fass`, `sand`, `weichpapier`, `glut_loeschen`): Liest du links vorher und rechts nachher?
3. Welche der ⚠-Karten stört dich am meisten? Besonders `letztes`, `waage`, `risswand`, `schere`.
4. `nass_schieben`: Stören die zwei Pfeile?
5. `laufen`: Ist das Antipp-Zeichen zu fein?
6. Sind die Karten im Raum scharf genug, auch die mit nassen Figuren (`nass`, `kaffee`, `bambus`)?
7. Welt 2: Sitzen die Brandlöcher gut, und läuft nirgends Ruß auf den roten Hintergrund?
8. Welt 2: Fehlt dir in `w02_12_01` und `w02_12_04` ein Loch?
9. Welt 4: Hebt sich das Weichpapier ganz und gerissen klar vom Boden ab?
10. Menüs: Passt das gemalte Papier mit der blassen Sonne für Notizen, Einstellungen, Skins und Abspann?
