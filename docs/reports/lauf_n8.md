# Bericht Lauf N8: Raumrand, restliche Elemente, Welt 2 und 4

Basis: Lauf N7 (`03a4d803`). Nur die Darstellung ist geändert. Regeln, Räume, Lösungen, Takt und
Abläufe sind unverändert (Diff-Wächter leer, siehe Tests). Teststufe 1, 724 s.

## Kurz

- Der Raumrand ist jetzt eine geschlossene Linie um den ganzen Boden, mit runden Ecken und ohne Stöße.
  Unter begehbaren Böden ist sie dicker (gemessen 18,4 % einer Zelle gegen 10,2 % seitlich).
- Welt 3: Seidenpapier als Band (heil und gerissen), Schere offen und zu, pulsierender Warnschein statt
  roter Schraffur.
- Welt 1, 2, 4 und 5: alle Elemente der Tabelle haben ihr gemaltes Bild. Sperrzone und Klebestreifen
  haben eine Kontur.
- `w01_12`: der große gemalte Tintenfresser, oben und rechts bündig.
- Welt 2: drei Brandloch-Formen, größer, nie auf einem Holzstab.
- Welt 4: dunkler Rand nach Level (0 bis 0,85), Regen in `#b4c6e8`, deckender und breiter.
- APK 60,3 MB, das sind +0,4 MB gegenüber N7 (erlaubt waren +1,5 MB).
- Auf einem echten Handy ist nichts geprüft.

## Was du entscheiden oder wissen solltest

1. **Regen auf dem Boden von Welt 4 bleibt schwach.** Farbe, Deckkraft (+40 %) und Breite (×1,5) sind
   wie im Auftrag. Die neue Farbe `#b4c6e8` ist aber fast die Farbe des Welt-4-Bodens, deshalb hebt sich
   der Regen dort kaum ab (`docs/screenshots/n8/r/regen_ausschnitt_2x.png`). Vor dem dunklen
   Hintergrund ist er gut zu sehen. Abhilfe wäre eine dunklere Regenfarbe auf dem Boden.
2. **Drei dichte Räume haben weniger Brandlöcher als vorgesehen**, weil mit den Abständen keines mehr
   passt: `w02_04_03` 0 statt 1, `w02_12_01` 0 statt 3, `w02_12_05` 2 statt 3. `w02_13_01` zeigt die
   Optik von Welt 1 ohne Rolle und hat deshalb keine. Alle anderen Räume haben die Soll-Zahl.
3. **Abstand der Brandlöcher zur offenen Zelle** ist ab dem Loch gemessen (≥ 0,5 Zellen), nicht ab dem
   dunklen Hof darum. Der Hof darf also bis an den Boden reichen und wird dort vom Boden verdeckt. Zum
   Holzstab zählt der Hof mit (≥ 0,25 Zellen, kleinster gemessener Wert 0,26). Soll der Hof auch zum
   Boden Abstand halten, gibt es in dichten Räumen weniger Löcher.
4. **Der Rand ist vorgerechnet, nicht live.** Der Shader ist der aus dem Auftrag; sein Ergebnis wird je
   Raum einmal in eine Textur gerechnet und nur bei Bodenänderung (Glut, rissige Wand) neu. Am PC kostet
   die Live-Fassung 0,3 bis 0,4 ms mehr je Bild, auf einem Handy wäre es ein Vielfaches. Preis: je Raum
   eine Textur bis 1152×1152 (rund 5 MB Grafikspeicher).
5. **Die Rand-Linie wirkt gleichmäßiger als in der Vorlage.** Das Rauschen ist eingebaut wie im Auftrag,
   die Schwankung ist im Bild aber nur schwach zu sehen.
6. **Kontur an Sperrzone und Klebestreifen ist dünn.** Beide sind gezeichnete Flächen, kein Bild. Sie
   haben jetzt einen 2-px-Rahmen in der dunklen Farbe der Welt; auf dem Handy ist das rund 1 px. Der
   Klebestreifen auf dem Faltboden hat keine Kontur.
7. **Für einige Zustände gibt es kein gemaltes Bild**, dort bleibt der alte Stil: Sand mit Tinte
   (`sand_fest`, wirkt wie ein Fremdkörper, `docs/screenshots/n8/e/w02_sand_leer_fest.jpg`),
   Weichpapier gerissen, Tintenfass leer, Glut gelöscht.
8. **Eigene Zutaten, wo ein Zustand kein Bild hat:** Die Presse hängt als dasselbe Bild 0,3 Zellen höher
   und ragt dann in die Wand darüber. Das vollgesogene Löschblatt wird 30 % dunkler. Die Sticky Note
   blendet beim Abfallen aus, statt die alte Fall-Animation zu zeigen. Die Wolke steht still (vorher
   vier Bilder). Der Wachs-Hinweis des Bambus ist ein Wippen der Spitze.
9. **Zu den gelieferten Bildern:** `sticky_note.png` ist kräftig gelb. `loeschblatt.png` ist auf dem
   Welt-4-Boden blass. `glut.png` ragt mit den Flammen über die Zelle. Nichts davon ist verändert.
10. **Deine `game/export_presets.cfg`** hat sieben neue Ausschlüsse bekommen (Liste unten). Sicherung:
    `build/n8/export_presets.cfg.vor_n8`.

## Teil 1: Raumrand

- Bodenmaske in eine Textur, Shader mit 24 Richtungen × 3 Abständen, Ellipse 10 % seitlich und nach
  unten, 18 % nach oben, Rauschen aus `rand_rauschen.png`, Farbe `dunkel` der Welt.
- Gilt in allen Welten, auch auf der Rolle in Welt 2.
- Gemessen in sechs Räumen: Rand an jedem Konturpunkt vorhanden (Deckung ≥ 0,5), unten 18,4 %, seitlich
  10,2 %. Nach Wandwechsel genau ein neues Rechnen.
- Bildzeit am PC (RTX 4060, 1080×1920), `docs/screenshots/n8/r/bildzeit.txt`:

| Raum | vorgerechnet | live |
|---|---|---|
| `w02_12_01` | 0,209 ms | 0,646 ms |
| `w05_13_01` | 0,100 ms | 0,483 ms |
| `w04_13_03` | 0,117 ms | 0,424 ms |

## Teil 2: Welt 3

- Seidenpapier: Band am oberen Zellrand, nebeneinander nahtlos. Ab dem Reißen das gerissene Bild; Zeit
  und Ton des Reißens wie bisher.
- Schere: `schere.png` offen, `schere_zu.png` zu. Warnschein unter der Schere, Deckkraft 0,45 bis 1,0,
  Periode 0,8 s; bei „Bewegung reduzieren“ fest 0,8. Wann gewarnt wird, ist unverändert.
- Die Treffer-Masken der Flugbögen messen weiter am alten Bild.

## Teil 3: Elemente in Welt 1, 2, 4, 5

Alle Zeichen der Tabelle sind umgesetzt. Besonderheiten:

- Tür: offen dasselbe Bild mit 25 % Deckkraft. Die Gruppenmarke steckt im Bild. Welt 3 behält die
  Ziehharmonika und ihre Leiter.
- Rift: eine Umdrehung in 6 s, steht bei „Bewegung reduzieren“. Brocken dreht beim Rollen.
- Tintenfresser (klein) nach Laufrichtung gespiegelt. Pinselpunkt: `w` gespiegelt, `n` um −90° gedreht.
- Bambus: Stamm je Stück, oben die Spitze. Wolke: drei Zellen breit, Mitte über der Wolkenzelle.
- Rissige Wand deckt die ganze Zelle samt Tönung. Lampe: der Lichtkegel beginnt an der neuen Laterne.
- Zeigt ein Raum per `look`/`skin` eine Welt, für die es ein Bild nicht gibt, bleibt das alte Bild.
- Unverändert: Frosch, altes Echo, geheimer Ausgang, Lichtfalle und dünnes Papier außerhalb Welt 3,
  Elemente ohne echten Raum.

## Teil 4: Tintenfresser in `w01_12`

`tintenfresser_gross.png` liegt oben und rechts bündig auf voller Bildschirmbreite, über dem Hintergrund,
unter Tönung und Boden (geprüft bei drei Fenstergrößen). Das in N7 selbst freigestellte
`welt1_tintenfresser.png` ist gelöscht.

## Teil 5: Brandlöcher

Drei Formen, Form, Drehung und Größe (1,5 bis 2,2 Zellen) fest je Raum, bevorzugt am Seitenrand. Maske
und Rand sind deckungsgleich. Soll je Level 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, Bonus 3, in allen Räumen
des Levels. Abweichungen stehen oben unter Punkt 2.

## Teil 6: Welt 4

- `dunkel_rand.png` bildschirmfüllend über dem Hintergrund, unter Tönung und Boden. Deckkraft gemessen:
  Level 1 = 0, Level 6 = 0,425, Level 11 bis 13 = 0,85.
- Regen: `#b4c6e8`, Deckkraft ×1,4, Strichbreite 5,2 → 7,7 Bildpunkte. Der Farbtausch gilt für die ganze
  Regen-Ebene, also auch für Schleier und Aufprall.

## Teil 7: Größe

| | Byte | MB |
|---|---:|---:|
| N7 Release | 59 886 546 | 59,9 |
| N8 Release (`build/n8_release_arm64.apk`) | 60 291 672 | 60,3 |
| Unterschied | +405 126 | +0,4 |

Neue Bilder sind verlustbehaftet importiert; verlustfrei blieben die drei Brandloch-Masken (Kanten) und
das Rauschen. Die APK ist wie in N6 und N7 nur debug-signiert.

### Entfernte alte Bilder

Aus dem Export genommen (nicht gelöscht), in `export_presets.example.cfg` und in deiner
`export_presets.cfg`:

- `textures/n7/striche/rand.png`, `standflaeche.png`, `rand_trocken.png`
- `textures/n7/welt2_rolle/brandloch_rand.png`, `brandloch_maske.png`
- `textures/objects/leiter.png`, `textures/objects/tuer_auf.png`

Gelöscht: `textures/n7/hintergrund/welt1_tintenfresser.png` (in N7 selbst erzeugt).

Die übrigen alten Elementstreifen bleiben im Export. Sie sind Rückfall bei `look`/`skin`, zeichnen die
Zustände ohne neues Bild oder dienen den Treffer-Masken (`docs/screenshots/n8/e/entfernte_bilder.md`).

## Tests (Stufe 1, 724 s)

Diff-Wächter `git diff --stat 03a4d803 -- game/levels/rooms tools/solver tools/dev/solutions.json`:
leer. Übersetzungsprüfung grün. `export_vollstaendig_test` auf der N8-APK: OK.

| Test | OK | FAIL |
|---|---:|---:|
| `start_rauchtest` | 11 | 0 |
| `n8_r_view_test` (neu, mit Fenster) | 138 | 0 |
| `n8_e_view_test` (neu) | 130 | 0 |
| `n7_r_view_test` | 100 | 0 |
| `n7_e_view_test` | 119 | 0 |
| `n7_e_play_test` (21 Räume, Lösung vorgespielt) | 105 | 0 |
| `n7_u_view_test` | 111 | 0 |
| `i18n_view_test` | 79 | 0 |
| `new_view_test` | 137 | 0 |
| `origami_view_test` | 67 | 0 |
| `pinsel_view_test` | 58 | 0 |
| `rain_view_test` | 305 | 0 |
| `n3_b_view_test` | 53 | 0 |
| `n1_abschluss_view_test` | 50 | 0 |
| `scroll_test` | 23 | 0 |
| `w1_karte_view_test` | 124 | 0 |
| `koi_view_test` | 65 | 0 |
| `skin_change_view_test` | 109 | 0 |
| `n5_brand_view_test` | 56 | 0 |
| `n5_geheim_view_test` | 122 | 0 |
| `loesung_view_test` | 26 | 0 |
| `katze_view_test` | 63 | 0 |
| `n6_t_regen_view_test` | 11 | 0 |
| `regen_start_view_test` | 37 von 41 Regenräumen, 0 Fehler | 0 |
| `t8_bogen_view_test` | 39 | 0 |
| `boulder_test` | 64 | 0 |
| `wut_view_test` | 122 | 1 |

Der eine Fehler in `wut_view_test` („Vorschau-Hinweis leer“) bestand schon vor N7. Kein Solver-Lauf,
keine volle Testreihe (Stufe 1).

## Bilder

Alle unter `docs/screenshots/n8/`, 9:16, auf dem Gesamtstand erzeugt.

1. Rand: `r/w03_11_01_9x16.jpg`, `r/w02_12_01_9x16.jpg`, `r/w04_13_03_9x16.jpg`, `r/w05_06_01_9x16.jpg`,
   Ausschnitt doppelt: `r/rand_ausschnitt_2x.png`.
2. Welt 3: `e/w03_09_02_seidenpapier_heil_schere_offen.jpg`, `e/w03_09_02_schere_warnung.jpg`,
   `e/w03_09_02_seidenpapier_gerissen_schere_zu.jpg`, alle Zustände: `e/w03_zustaende_streifen.jpg`.
3. Elemente je Welt: `e/w01_13_03.jpg`, `e/w02_11_02.jpg`, `e/w04_10_03.jpg`, `e/w05_12_02.jpg` und
   weitere; Sammelblatt `e/sammelblatt/blatt_01.jpg`, `blatt_02.jpg`. Die `e/schaubild_w*.jpg` sind
   Probe-Räume mit allen neuen Zeichen, keine echten Aufgaben.
4. `r/w01_12_01_9x16.jpg`.
5. Welt 2: `r/w02_01_01_9x16.jpg` (0 Löcher), `r/w02_09_01_9x16.jpg` (3 Löcher), dazu die dichten Räume
   `w02_04_03`, `w02_06_03`, `w02_07_02`, `w02_08_02`, `w02_09_02`, `w02_10_03`, `w02_12_01` bis `_05`.
6. Welt 4: `r/welt4_level_1_6_11.jpg`, Regen `r/w04_01_01_9x16.jpg`, `r/regen_ausschnitt_2x.png`.
7. Großer Raum: `r/w05_13_01_9x16.jpg`, Bildzeit in `r/bildzeit.txt` (nur PC).

## Offene Punkte

- Nichts auf einem echten Handy gemessen oder angesehen.
- Regen auf dem Welt-4-Boden kaum sichtbar (Punkt 1).
- Drei Räume mit weniger Brandlöchern (Punkt 2).
- Zustände ohne gemaltes Bild bleiben im alten Stil (Punkt 7).
- Von den Belegbildern habe ich die Rand-, Welt-2-, Welt-4- und Elementbilder stichprobenweise angesehen,
  nicht jedes einzelne der dichten Welt-2-Räume.

## Spieltest-Liste

1. Rand: Ist die Linie überall geschlossen, und erkennst du an der dickeren Kante, wo Inky stehen kann?
2. Rand: Soll die Linie unruhiger werden wie in der Vorlage, oder passt sie so?
3. Welt 3: Liest du das Seidenpapier-Band (heil und gerissen) und den pulsierenden Warnschein der Schere?
4. Elemente: Erkennst du in Welt 1, 2, 4 und 5 jedes Element auf einen Blick, vor allem Löschblatt,
   Stopper und Pinselpunkt?
5. Tür: Reichen 25 % Deckkraft, um „offen“ klar von „zu“ zu trennen?
6. Presse (Welt 5) und Sand mit Tinte (Welt 2): Stören das angehobene Bild und der alte Sand-Stil?
7. `w01_12`: Sitzt der große Tintenfresser richtig, und bleibt die Karte oben lesbar?
8. Welt 2: Gefallen die größeren Brandlöcher? Fehlen sie dir in `w02_12_01` und `w02_04_03`?
9. Welt 4: Wird es von Level 1 bis 11 spürbar dunkler, und siehst du den Regen auf dem Boden?
10. Handy: Laufen große Räume (`w02_12_01`, `w05_13`) flüssig, auch wenn Glut eine Wand frisst?
