# Bericht: Korrekturen nach dem ersten Spielen am Gerät

Branch `redo/rooms`, 03.12.2026. Auftrag: `docs/auftraege/korrektur/AUFTRAG.md`.
Bilder: `docs/screenshots/korrektur/` (roter Rahmen = simulierter sicherer Bereich). Nichts gepusht.

## Teil A (`63ba695`)

- **A1** Zahnlücke ersetzt, die alten Behelfe (Tuschekanten, Blässe) sind weg.
- **A2** Fünf Zeichnungen, fünf Texte, drei Stellen in `LEGEND.md`.
- **A3** Spritzer sitzen nach `ursprung`, nichts abgeschnitten.
- **A4** Weltbilder neu, kein Klecks auf einem Namen (16:9, 20:9, 21:9).
- **A5** Eigenes Gedrückt-Bild je Form. Rund: 1 Pause, 2 Neustart, 3 Zurück, 4 Ton, 5 Karte,
  6 Einstellungen, 7 Schließen. Das „?“ ist die achte Aufgabe und teilt sich Form 6.
- **A6/C9** Icons neu, nach gemessener Mitte gesetzt, bei 1179x2556 geprüft.
- **A7** Leuchtstift neu. `death` ist auch in der neuen Datei am Rand abgeschnitten.

## Teil B (`58fa07f`)

- **B1** Neues Echo, völlig starr. Bild 8 ist schon rissig, deshalb steht das nasse Echo auf Bild 7.
- **B2** Farb-Skins tönen das Echo mit kleinem Shader (Rand bleibt hell, Tusche grau). Alle sieben
  Stil-Skins nutzen eigene Streifen.
- **B3** Inky sitzt auf dem Echo auf (rund 16 px), die Anzeige liegt auf dessen Brust. Auch auf Brocken
  und Block, dort war fast dieselbe Lücke. Zwischen zwei gestapelten Echos bleibt sie.

## Teil C (`984855e`, `9bb6e01` und Abschluss-Commit)

- **C1** Sicherer Bereich auf allen Bildschirmen (`safe_area.gd`), Räume rücken mit. `safe_area_test`:
  2018 Prüfungen mit drei Rändern und einem spät gemeldeten Rand. In w01_01_02 ragt der Raum beim
  größten Rand noch 3,5 Einheiten unter das Kopfschild.
- **C2/C3** Hintergrund scrollt mit, ohne Naht; freies Ziehen mit Nachlauf und weichem Anschlag.
- **C4** Neuer Hintergrund auch für Notizen, Bildfolge, Abspann und Feedback; Titel und Knopf „Skins“.
- **C5** Wind: Markierung, Ring und Linie nur noch auf der Landezelle.
- **C6** Brocken: siehe unten.
- **C7** Stacheln waren schon überall gleich. Anders sah der Abgrund aus (schwarzer Balken mit roten
  Zähnen; in Welt 1 gibt es gar keine Stacheln). Er trägt jetzt dasselbe Stachel-Bild.
- **C8** Rahmen neben Luft, Tür, Stacheln und Raumrand, nicht neben Wand, Wasser oder Sand. 13 Räume:
  w01_07_03, w02_02_02, w02_13_01, w02_13_02, w03_05_02, w03_07_01, w03_07_02, w03_08_02, w03_09_02,
  w03_10_02, w03_11_03, w03_12_02, w03_13_02.

## Brocken: Regel bleibt

Alle 19 Räume mit Brocken gerechnet, mit drei Lesarten von „besteigen“:

| Lesart | Ergebnis |
|---|---|
| nur wenn nicht schiebbar | kürzer: w02_04_03 (auch par 2 → 1), 06_03, 10_01, 10_02, 12_02, 13_02; Tropfen in 06_03, 09_03 nicht mehr verdient |
| schieben oder steigen | kürzer: w02_03_03, 04_03 (par 2 → 0), 06_02, 06_03, 10_01, 10_02, 12_02, 13_02; Tropfen in 05_02, 06_03, 09_03; Irrweg in 11_03 |
| steigen statt schieben | 13 Räume unlösbar |

Deshalb optisch: Lässt sich der Brocken nicht schieben, oder tippt man auf die Zelle über ihm, versucht
Inky es und rutscht ab (0,34 s, kein Zug, hält nichts auf). Ist er schiebbar, schiebt ein Tipp auf ihn
wie bisher, sonst wären die Räume nicht spielbar. Brocken rund und glatt neu gezeichnet
(`make_boulder.py`), Meldung „Zu rund, Inky rutscht ab“ ist von mir.

## Größe, Tests, Exporte

- **APK** 93 MB → 51,5 MB (`build/inkarus-korrektur.apk`): große Ebenen halbe Kante, verlustbehaftet.
  Ausnahme `w3_1_hinten` (ASTC), weil verlustbehaftet rote Flecken im Holz entstanden.
- **Zittern** beim letzten Stück beachtet „Bewegung reduzieren“.
- **Tests auf dem Endstand grün:** `flow`, Parität, `smoke`, `room_flow`, `replay_all`, `playthrough_all`,
  `story`, `gesture`, `facing`, `death`, `echo_anim`, `boulder`, `safe_area`; `check_rooms` 0 Fehler.
  Wurf und Zurückholen: gleiche Frame-Zahl wie vorher.
- **iOS:** Xcode-Projekt neu exportiert (`build/ios_korrektur/`), nicht gebaut.
- `puzzle_rules.gd`, Solver, Räume, Story unverändert.

## Offen

1. **Schwach in den Bildern:** Stempel-Echo fast nur Umriss, Tipp-Ex-Echo sehr blass, Bleistift-Echo und
   Inky nah beieinander.
2. Die Karte „Brocken“ zeigt noch den alten, rauen Brocken. Umriss-Knöpfe haben kein Gedrückt-Bild.
3. **C7 bitte bestätigen:** Stacheln erscheinen in Welt 1 jetzt vor der Karte „Dornen“ (Welt 2).
4. Am Gerät nicht geprüft: echte iOS-Ränder, Scrollgefühl, Shader, Abrutschen in Bewegung.
