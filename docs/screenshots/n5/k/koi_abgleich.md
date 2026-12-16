# Lauf N5, Strang K, Teil 1.9: Koi fängt Echos, Abgleich

Verglichen wurde für jeden Raum mit Koi (zehn Räume: neun der Welt 5 und `test_elements_05`):
(1) gezeichneter Bogen und Vorschau-Ring, (2) Fangfeld und Echo-Feld laut Solver, (3) Feld und Zeitpunkt in der
Animation. Werkzeuge: `tools/dev/koi_solver_dump.py` (rechnet mit `tools/solver/solver.py`, schreibt
`tools/dev/koi_solver.json`), `tools/dev/koi_view_test.gd` (vergleicht, Ausgabe `build/n5/k/koi_view.txt`).

**Begriff.** Fangfeld = die Zelle des Koi in dem Augenblick, in dem das Echo auf ihn fällt (offenes Wasser, dort liegt der
Wasserring). Das Echo liegt eine Zelle darüber (oder oben auf der Säule über ihm). Danach schwimmt der Koi und trägt es
(Solver `_koi_land`, dann `_koi_step`). Ein Wurf fängt, wenn das Echo in der Spalte eines Koi liegen bleibt.

**Stände.** Start, jeder Stand entlang der Lösungen (`tools/dev/solutions.json`: Hauptlösung, Tropfen, geheim) und alle
Stände bis drei Aktionen vom Start (höchstens 120 je Raum): 350 Stände, 30 042 Wurfziele, davon 130 Würfe, die ein Koi
fängt. Für jedes Ziel: gültig?, Ergebnis (`kind`, Zelle), Fangfeld, alle Echos nach dem Wurf.

## Ergebnis der Regeln: keine Abweichung

Spiel (`puzzle_rules.gd`) und Solver stimmen bei allen 30 042 Zielen in allen 350 Ständen überein: Gültigkeit, Wurfergebnis,
Zelle, Fangfeld (`KoiCatch.field`) und die Echos nach dem Wurf (inklusive vom Koi getragen oder abgestreift). Es gibt
keinen Regelfehler. Die Regeln wurden nicht angefasst.

## Abweichungen in der Darstellung (gefunden und behoben)

| Nr | Was | Wo | Vorher | Jetzt |
|---|---|---|---|---|
| 1 | Der Koi schwimmt los, bevor das Echo da ist. Die Liste der Ereignisse steht in der Reihenfolge Wurf, Echo, Koi; der Wurf wartet nur 0,2 s, das Geschoss fliegt aber 0,5 bis 0,75 s. | `LevelAnimator.play` (`koi_move`) | Koi startet 0,39 bis 0,45 s vor der Landung des Geschosses, das Echo fliegt dem Koi hinterher | Der Koi wartet (`_catch_wait`), bis das Geschoss über dem Fangfeld ist; Start 0,01 s nach der Landung |
| 2 | Das Geschoss endet 44 px (KOI_DROP) höher, als das Echo auf dem Koi dann gezeichnet ist: es springt beim Entstehen nach unten. | `ShotFx` (Boden der Zielzelle) | Sprung um KOI_DROP | Geschoss liegt über dem Koi so tief wie das Echo (`_rest_point`) |
| 3 | Kein Hinweis vorher, wo der Koi fängt. Der blaue Ring der Vorschau liegt auf der Zelle des Echos, nicht auf dem Koi. | `RoomView.Board` | keiner | Wasserring auf dem Fangfeld, solange man zieht und das Ziel im Fangbereich liegt |
| 4 | Der gezeichnete Bogen endet in der Zielzelle, der Ring der Vorschau in der Ruhezelle des Echos: beides stimmt mit dem Solver (`cell`) für alle Ziele überein. | `Board.preview` | keine Abweichung | unverändert |
| 5 | Das Echo steht nach der Aktion dort, wo der Solver es hinstellt (auch nach dem Mitfahren): Das Bild des Echos existiert in der Animation auf jeder Zelle der Solver-Liste. | Szene | keine Abweichung | unverändert |

Ursache für 1: Die Ereignisse einer Aktion laufen nacheinander, aber der Wurf läuft nebenher (`ShotFx`); nur Platten,
Türen und fallende Objekte warteten schon auf die Landung (`_barrier`), der Koi nicht. Ursache für 2: Das Geschoss kennt
die tiefere Lage auf Koi und Schiff nicht.

## Zahlen je Raum (Teststufe 1, `koi_view_test`)

Je Raum der erste Wurf im Fangbereich auf einem Weg aus Gehen, Werfen, Holen und Steigen (bis 12 Aktionen), der nicht
das letzte Tintenstück ist. Zeiten aus `LevelAnimator.clock`; „vorher“ mit `LevelAnimator.catch_legacy`
(`KOI_LEGACY=1`). Die Spalte „Abweichungen Regeln“ ist die Summe der Abweichungen Spiel gegen Solver (siehe oben).

| Raum | Stände | Ziele | Würfe mit Fangfeld | Abweichungen Regeln | Start des Koi vorher | Start des Koi jetzt |
|---|---|---|---|---|---|---|
| test_elements_05 | 48 | 93 | 0 | 0 | nicht gemessen | nicht gemessen |
| w05_06_01 | 16 | 90 | 8 | 0 | 0.44 s vor der Landung | 0.01 s nach der Landung |
| w05_06_02 | 31 | 163 | 7 | 0 | 0.41 s vor der Landung | 0.01 s nach der Landung |
| w05_06_03 | 39 | 186 | 53 | 0 | 0.41 s vor der Landung | 0.01 s nach der Landung |
| w05_07_01 | 73 | 376 | 30 | 0 | 0.40 s vor der Landung | 0.01 s nach der Landung |
| w05_07_02 | 26 | 129 | 4 | 0 | 0.40 s vor der Landung | 0.01 s nach der Landung |
| w05_07_03 | 35 | 167 | 4 | 0 | nicht gemessen | nicht gemessen |
| w05_10_02 | 20 | 100 | 5 | 0 | 0.45 s vor der Landung | 0.01 s nach der Landung |
| w05_12_03 | 24 | 96 | 9 | 0 | 0.39 s vor der Landung | 0.01 s nach der Landung |
| w05_12_04 | 38 | 122 | 10 | 0 | 0.40 s vor der Landung | 0.01 s nach der Landung |

Nicht gemessen: `test_elements_05` (der Koi fängt dort keinen Wurf: 0 Würfe mit Fangfeld) und `w05_07_03` (die vier
Fangwürfe sind dort das letzte Tintenstück und töten Inky, kein Koi-Sprung).

## Belege

`koi_bogen_ungueltig.png` (grau, gestrichelt, kein Text), `koi_bogen_zittern.png` (kurz nach dem Loslassen),
`koi_wasserring.png` (Ring auf dem Koi, Ziel im Fangbereich), `koi_sprung_1_flug.png`,
`koi_sprung_2_ueber_fangfeld.png` (Geschoss über dem Koi, der Koi steht), `koi_sprung_3_schwimmt.png`.
Raum: `w05_06_01`. Erzeugt mit `tools/dev/n5_k_shot.gd`.
