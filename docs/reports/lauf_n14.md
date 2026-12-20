# Bericht Lauf N14: Ranke, Origami-Skin, neues Icon, offenes Blatt, Bonus-Level

Aufgesetzt auf N13 (`b43f1b7d`). Teil A bis C in Teststufe 1, Teil D mit Solver-Lauf für Welt 5 (Teststufe 2).
`tools/solver/solver.py`, `puzzle_rules.gd` und `check_rooms.py` sind unberührt.

## Kurz

- Teil A, B und C sind gebaut und auf dem Export-Paket geprüft.
- Teil D2 (Bonus-Level `w05_13`, fünf Räume) ist gebaut und vom Raum-Prüfer freigegeben.
- **Teil D1 (`w05_12_05`) ist nur teilweise erfüllt:** fünf deutlich verschiedene Wege statt sechs, ohne Koi, ohne
  Lampe, ohne reinen Stapel-Weg, nicht größer, höchstens zwei Sterne. Die Gründe stehen unten; jede dieser
  Forderungen braucht eine Änderung an Regeln oder Prüfung, die der Auftrag verbietet.
- `check_rooms` meldet zwei Fehler, beide durch die fünf Bonusräume (Bonus verlangt 3 Räume, Welt 5 verlangt 41).
  Die Prüfdatei habe ich nicht angepasst; das ist eine Entscheidung für dich.
- APK: 80 552 076 Byte, +3,97 MB gegenüber N13 (76 580 929). Erlaubt waren +6 MB.
- Auf einem echten Handy ist nichts geprüft, auch nicht im Emulator. Geprüft ist am Rechner auf dem Export-Paket
  und an der APK-Datei.

## Teil A

| Punkt | Stand | Anmerkung |
|---|---|---|
| A1 Tropfen und Ranke | gemacht | Tropfen, Ranke, Blätter, Zurückholen mit den Zeiten des Auftrags; senkrechte Ranken in 8 Räumen; Regeln und Trefferflächen unverändert; begehbar ab demselben Moment wie vorher |
| A1 alte Bilder aus dem Export | teilweise | `pinselstrich.png` und `pinselstrich_ende.png` sind raus. `pinselpunkt.png` bleibt als Zeichen für den leeren Punkt (siehe Entscheidungen) |
| A2 Bambus mit Blättern | gemacht | je Feld abwechselnd, wachsen 0,4 s nacheinander |
| A3 nasse Echos gleich groß | gemacht | Zu klein war nur die nasse Form im Regen (Welt 4 und Regenräume von Welt 5): 30,5×48,5 statt 37,0×59,0 px, rund 18 %. Jetzt höchstens 1,8 px Abweichung in allen 13 Skins |
| A4 neuer Koi | gemacht | 1,5-fach, nach links gespiegelt, 8 Bilder mit 10/s, ±3 px in 2,4 s |
| A5 Levelauswahl Welt 5 | gemacht | Weg 0,80 s, Siegel 0,255 s mit 3 px Ruck, Ebenen 11 bis 13 neu, Vögel ab Stufe 11; die Bahn stimmt an 650 Punkten mit `voegel.json` überein (größte Abweichung 0,000003) |
| A6 Abspann | gemacht | nie überspringbar, Zurück-Taste nur beim Wiederansehen aus den Einstellungen; neuer Film und Text; Ausblenden 1,2 s, Weltkarte ein 0,8 s; Lizenzblatt „Lizenzen“/„Licenses“. Film gegen Musik nach 85 s: +0,045 s (größter Wert 0,115 s) |

## Teil B

| Punkt | Stand | Anmerkung |
|---|---|---|
| B1 Bambus-Skin raus | gemacht | 12 Skins; der Sammelstern von Welt 5 bleibt und schaltet nichts frei; wer Bambus trug, fällt auf Inky zurück; Spielstandformat unverändert (Version 9) |
| B2 „Gefaltete Hoffnung“ als Origami-Bilder | gemacht | gebaut wie der Katzen-Skin, mit Falt-Knick; 469 584 Byte |
| B3 „Wechseln“/„Behalten“ | gemacht | am Levelende, DE und EN |

## Teil C

| Punkt | Stand | Anmerkung |
|---|---|---|
| Auge des Ra | entfernt | Herkunft: Bild `boss_w2_auge.png`, eingetragen im Thema von Welt 2 als `boss_layer`, gezeichnet nur für Level vom Typ `boss` (`w02_12`) |
| gefüllter Sand überall `sand_fest` | gemacht | Das alte Bild kam nur an einer Stelle: `element_run.gd`, immer wenn die Raum-Optik nicht Welt 2 war (`w03_03_02` und Räume mit fremder Optik) |
| Schriftrolle ohne Farbsprung | gemacht | Ursache: Die Stäbe wurden ohne das Material des Raums und mit anderer Filterung gezeichnet. Größter Kanalunterschied vorher 50/255, jetzt 0, beim Zugehen und beim Aufgehen, gemessen auf dem Export-Paket in `w02_01` Raum 1 |
| neues App-Icon | gemacht | Projekt-Icon, `main_192x192`, drei adaptive Einträge, in allen drei `export_presets`-Dateien. Aus der fertigen APK ausgelesen: `docs/screenshots/n14/icon/icons_aus_apk.png`. Ein `icon.svg` gab es im Projekt nicht (nur ein Hinweis in `docs/IOS_BUILD.md`) |

## Teil D1: `w05_12_05`, das offene Blatt

Kopf `par 2 ink 3 free note offenes_blatt`, 10×14. Inky startet auf dem Bambus-Spross.

```
##########
#........#
#........#
#..e.....#
#........#
#........#
#........E
#..e..e..#
#.n......#
#.......n#
#..He...##
#S#H.n.n##
#Y########
##########
```

| Größe | par | Tinte | kürzeste | Zustände | Strichbilder | Tode | Sackgassen |
|---|---|---|---|---|---|---|---|
| 10×14 | 2 | 3 | 11 | 98 042 | 75 | 0 | 0 |

Der Raum ging zweimal zurück: Die erste Fassung zählte vier Korridore als sechs Wege. Die jetzige Fassung hat ein
zweiter Raum-Bauer gebaut und ein zweiter Raum-Prüfer freigegeben; beide haben Tode und Sackgassen unabhängig
nachgerechnet.

| # | Weg | Punkte | Züge | Tinte | Zugfolge |
|---|---|---|---|---|---|
| 1 | Mitte: Leiter vom Boden, kurze Ranke zur Tür | n(5,11), e(6,7) | 13 | 2 | `R R R T5,9 R U U U T6,5 R R R R` |
| 2 | Rechts: zwei Leitern, die zweite hängt an der Tür | n(7,11), n(8,9) | 12 | 2 | `R R R R R T7,9 R U T8,7 R U R` |
| 3 | Tiefe Ranke knapp über dem Boden bis vor die Tür-Leiter | e(4,10), n(8,9) | 11 | 2 | `R R T4,8 R R R R T8,7 R U R` |
| 4 | Bambus: Echo als Stufe, über die Spitze zu zwei Ranken auf halber Höhe | n(2,8), e(3,7), e(6,7) | 19 | 3 | `R R T2,9 T3,7 L R L L S2,10 T2,8 R R R R T6,7 R R R R` |
| 5 | Oben: lange Leiter am Bambus, Ranke unter der Decke, Abstieg an der Tür-Leiter | n(2,8), e(3,3), n(8,9) | 35 | 3 | `R R R R R T7,10 R T8,8 L S7,11 L L L U T2,9 L L S2,10 T2,8 R U U U U T3,3 R R R R R R D D D R` |

Je Weg ein Bild vom Export: `docs/screenshots/n14/d/w05_12_05_*.jpg`.

### Was der Auftrag verlangt und was fehlt

| Auftrag | Stand | Grund |
|---|---|---|
| mindestens sechs deutlich verschiedene Wege | fünf | Jeder weitere Korridor mit eigenem Punkt liegt über 120 000 Zuständen; darüber rechnet die Prüfung nicht mehr zu Ende. Zwei Wege (2 und 3) teilen den Schluss an der Tür-Leiter |
| Koi | fehlt | Der Koi braucht Wasser, und Wasser tötet. Die Prüfung des freien Raums verbietet jede tödliche Zelle (F3), der Auftrag „Tod“. Nötig wäre eine neue Regel |
| Lampe | fehlt | Sie wirkt nur mit nasser Tinte; damit liegt der Raum über 300 000 Zuständen |
| Echos stapeln als eigener Weg | nur als Stufe | Die Prüfung verbietet jede Lösung ohne Strich (F2). Gestapelt wird im Bambus-Weg und beim Einstieg rechts |
| größer und offener | 10×14 wie vorher | Das ist die größte Fläche ohne Scrollen |
| Tinte reichlich | 3 bei par 2 | Mit 4 Tinte über 600 000 Zustände |
| jeder Weg drei Sterne | höchstens zwei im Level | Das Spiel schaltet den Stern „sparsam“ ab, sobald ein Level einen freien Raum hat |
| kein Tod, keine Sackgasse, kein Zeitdruck | erfüllt | 0 Tode, 0 Sackgassen. Nichts läuft ab. Aber: siehe Bambus-Takt unten |
| Name und Notiz bleiben | erfüllt | |
| Hinweistext DE/EN | Deutsch im Bauplan, Englisch nur hier | Für englische Raumtexte gibt es im Spiel keine Stelle |

**Bambus-Takt:** Wer auf der Bambusspitze steht, bevor der Bambus ausgewachsen ist, steht eine Zelle zu tief. Er
muss absteigen, einen Zug machen und wieder aufsteigen. Wer nur auf und ab pendelt, kann im falschen Takt bleiben,
ohne dass der Bambus wächst (1 584 Zustände, keiner davon eine Sackgasse). Der Grund ist im Bild nicht zu sehen.

### Englische Raumtexte `w05_12_05`

- **Idea:** The open sheet: brush points all over the page, a bamboo in the corner and more ink than you need. Paint
  what you like: five ways lead out, by the ladder in the middle, by two ladders on the right edge, by a vine just
  above the floor, by the bamboo, or high up under the ceiling.
- **irrweg:** None that is punished. The player looks for the one right pattern, as in every room before, and finds
  many. The shortest way takes eleven moves.
- **gedanke:** There is no puzzle left here. The exit sits high in the wall, only your own vines lead there, and
  which ones is up to you. You are standing on the bamboo: as soon as you step off, it wakes and grows into a
  pillar. With one echo as a step you get from the small ladder onto its tip, and from there you step onto the long
  ladder on the left. An echo you drop above a point sticks to it. What you no longer need, you take back.
- **strafe:** None: nothing can kill, every echo can be taken back, and Inky does not throw his last piece here. If
  the bamboo has not finished growing when you get to the top, step off, make one move and step on again.
- **art:** umdeutung

Der volle englische Wortlaut liegt in `build/n14/d1/texte_en.md`.

## Teil D2: Bonus-Level `w05_13`, „Die leere Seite“

Fünf Räume, je in der Optik einer Welt. Vom Raum-Prüfer in zwei Runden freigegeben (Raum 4 und 5 gingen einmal
zurück). Die Levelauswahl hat weiter 13 Knoten.

| Raum | Optik | Dinge der Welt | Größe | par | Tinte | Züge | Zustände | Lösung |
|---|---|---|---|---|---|---|---|---|
| 1 | Welt 1 | Radiergummi, Wasser, Falltür, Platte | 10×8 | 2 | 2 | 14 | 195 | `R T1,2 L T3,2 R R R R R S3,3 R T8,1 R R` |
| 2 | Welt 2 | Glut, Sand, Dornen | 10×7 | 2 | 2 | 8 | 108 | `R T4,1 R T5,1 R R R R` |
| 3 | Welt 3 | Frosch, Faltboden, Platte | 10×8 | 2 | 2 | 6 | 366 | `T3,2 T3,2 R R R R` |
| 4 | Welt 4 | Regen, Dunkelheit, Löschblatt | 10×8 | 2 | 2 | 10 | 7 810 | `T3,3 R R R R R T7,2 R R R` |
| 5 | Welt 5 | Ranke, Bambus | 9×8 | 1 | 1 | 13 | 225 | `R R R R L L L T4,2 R R R R R` |

- Raum 5 endet ruhig: keine Sackgasse in allen Zuständen. Sterben kann man dort nur wie überall durch einen Wurf
  ohne Tinte; die Strafe-Zeile sagt das jetzt so.
- Die Optik je Raum nutzt die vorhandene Kopfzeile `skin: n`. Sie schaltet jetzt auch Musik, Raumwechsel und
  Sammelstück-Bild um. Dadurch wechseln auch `w03_13` und das alte `w05_13_03` Musik und Raumwechsel.
- Englische Raumtexte aller fünf Räume: `build/n14/d2/texte_en.md` (im Spiel gibt es keine Stelle dafür).
- Bilder vom Export, alle fünf Räume am Start und gelöst: `docs/screenshots/n14/d/w05_13_*.jpg`.

## Solver-Ausgabe Teil D

```
$ python tools/solver/solver.py game/levels/rooms/w05_12_05.txt
w05_12_05: loesbar  par=2 (Header 2)  ink=3  kuerzeste Loesung=11 Aktionen  Minimalloesungen=1  ohne Echos loesbar=False

$ python tools/solver/verify_all.py
207 Raeume, 3 Testraeume, 29 Negativfaelle, 0 Fehler

$ python tools/solver/check_rooms.py
FAIL w05_13: L1 5 Raeume, Typ bonus braucht 3
FAIL Welt 5: W1 43 Raeume (verlangt 41)
65 Level, 207 Raeume, 2 Fehler, 8 Warnungen, 0 Hinweise

$ replay_all (alle Lösungen im Spiel nachgespielt)
== 207 Räume gespielt, 0 Fehler ==
```

Die acht Warnungen sind dieselben wie in N13. Geändert haben sich in `solutions.json` genau sechs Einträge:
`w05_12_05` und `w05_13_01` bis `w05_13_05`.

## Diff-Wächter

`git diff --stat b43f1b7d -- game/levels/rooms tools/solver tools/dev/solutions.json`

```
 game/levels/rooms/w05_12_05.txt |  10 +-
 game/levels/rooms/w05_13_01.txt |  19 ++-
 game/levels/rooms/w05_13_02.txt |  14 +--
 game/levels/rooms/w05_13_03.txt |  19 ++-
 game/levels/rooms/w05_13_04.txt |  15 +++
 game/levels/rooms/w05_13_05.txt |  11 ++
 tools/dev/solutions.json        |   2 +-
 tools/solver/challenge.json     | 257 ++++++++++++++++++++++++++--------------
 8 files changed, 227 insertions(+), 120 deletions(-)
```

Neben den Räumen und Lösungen steht dort `tools/solver/challenge.json`. Das ist die erzeugte Kennzahlen-Datei, sie
liegt im Solver-Ordner und ändert sich mit jedem neuen Raum. Am Solver-Code ist nichts geändert.

## Entscheidungen für dich

1. **`check_rooms` und die fünf Bonusräume.** Zwei Zeilen in `tools/solver/check_rooms.py` müssten angepasst werden
   (Bonus 3 → 5 Räume für `w05_13`, Welt 5 41 → 43). Ich habe sie nicht angefasst, weil der Auftrag den Solver-Ordner
   sperrt.
2. **`w05_12_05` wörtlich nach Auftrag** braucht drei Änderungen: Wasser im freien Raum nicht tödlich (Regel-Agent),
   die Prüfzeile „keine Lösung ohne Strich“ für diesen Raum, eine höhere Zustandsgrenze. Dazu müsste das Spiel den
   Stern „sparsam“ in Levels mit freiem Raum erlauben.
3. **`pinselpunkt.png` bleibt im Export.** Es ist das Zeichen für den leeren Punkt; ohne es wäre der Punkt
   unsichtbar. Während Ring, Zurückziehen und Flug ist es ausgeblendet.
4. **Bild „Neuer Morgen“:** Für die Bonusräume 4 und 5 gibt es keine Bildstücke. Neue Kunst habe ich nicht gemalt.
5. **Erklärkarte „offenes Blatt“** zeigt noch die Ecke des alten Raums; die Karte „Koi“ zeigt den alten Koi.
6. **Lizenzblatt:** Es zeigt nur Caveat Brush. Reenie Beanie steht nicht darin.
7. **Skins nach einer Bildfolge** (Frosch, Erstes Licht) gelten weiter sofort, ohne die Frage „Wechseln/Behalten“.

## Was nicht passt

- In der Levelauswahl von Welt 5 verdeckt das Titelfeld die Vögel in den ersten etwa 3 s zur Hälfte.
- Nach dem letzten Level von Welt 5 kommt die Schluss-Bildfolge etwas später, weil zuerst Weg und Siegel gezeichnet
  werden.
- Inky steht auf einer Ranke eine halbe Zelle über ihr. Der helle Ring beim Entstehen ist auf hellem Papier kaum zu
  sehen.
- Loser Sand in Welt 3 hat noch das alte Bild. Der Schwanz des Koi liegt knapp über der Wasserlinie.
- Trockene Echos des Origami-Skins sind grau, nasse farbig. Die gelbe Raute am Auge stammt aus der gelieferten Kunst.
- Der gelieferte Abspann-Film blendet in den letzten 2 s selbst ins Schwarze.
- Welt 4 hat keine Musik; in Räumen mit Welt-4-Optik ist es still. Der Wechsel der Optik zwischen zwei Räumen ist
  ein harter Schnitt unter der geschlossenen Blende.
- In `w05_13` Raum 1 und 4 und in `w05_12_05` reicht der Raum bis an den Bildrand: Der Ausgang ist rechts
  angeschnitten, und in `w05_12_05` liegt die Kopfkarte über der obersten Raumzeile.
- Bonusraum 2 ähnelt `w02_12_05`, Raum 3 ist eine leichtere Fassung von `w03_13_03`, Raum 1 braucht 14 Züge, Raum 4
  ist sehr streng (fast jeder Fehler ist endgültig).
- „Alter Gefährte“ ist im Spiel der Frosch; der Katzen-Skin heißt „Neun Leben“.

## Deine `game/export_presets.cfg`

Sicherung: `build/n14/export_presets.cfg.vor_n14`. Geändert in beiden Android-Vorgaben:

- vier Icon-Zeilen (`main_192x192`, `adaptive_foreground`, `adaptive_background`, `adaptive_monochrome`)
- eingeschlossen: `fonts/OFL_Caveat_Brush.txt`
- ausgeschlossen: `textures/objects/sand_fest.png`, `textures/icon/adaptiv_*`, `textures/icon/icon_192.png`,
  `textures/icon/icon_512.png`

Dieselben Einträge stehen in `export_presets.example.cfg` und `export_presets.ci.cfg` (iOS).

## Prüfung

- **Teststufe 1** für Teil A bis C auf dem zusammengeführten Stand: 36 Tests, 1 299 s, alle grün nach Anpassung von
  fünf alten Tests an den neuen Stand (12 Skins, Lage des Koi, Bildstücke, Finale nach Weg und Siegel).
- **Teststufe 2** für Welt 5 nach dem Zusammenführen der Räume: `verify_all`, `check_rooms`, `replay_all` (oben),
  dazu die vom Raum betroffenen Tests: 14 Tests, 678 s. Rot ist nur `szenen_view_test` (2 Prüfungen zur Farbe des Tintenfressers), der schon vor dem Lauf rot war.
- **APK:** `build/n14_release_arm64.apk`, 80 552 076 Byte. `export_vollstaendig_test`: alles, was geladen wird, ist in der APK; die neuen Räume und der Lizenztext sind darin, alter Pinselstrich, Auge und Bambus-Skin nicht. Nur debug-signiert.
- Die größten Zuwächse: Icon (1024er Bild und adaptiver Hintergrund), Ebenen 12 und 13 der Levelauswahl, Koi, Vögel.
- **Nicht geprüft:** echtes Handy und Emulator; Inky und Echos auf dem neuen Koi im Spiel; die Zurück-Taste im
  Abspann nur mit nachgestellter Meldung; kein Bild einer Ranke nach links; die Raumwechsel zwischen den Optiken nur
  im Test, nicht im Bild.

## Spieltest-Liste

1. `w05_12` Raum 5: Findest du von selbst mehr als die kurzen Wege rechts? Kommst du auf den Bambus-Weg und den Weg
   unter der Decke?
2. `w05_12` Raum 5: Du stehst zu früh auf der Bambusspitze. Verstehst du, dass du absteigen, einen Zug machen und
   wieder aufsteigen musst?
3. `w05_12` Raum 5: Ist klar, dass du auf dem Bambus startest und er erst beim Absteigen aufwacht?
4. `w05_13`: Passt in jedem der fünf Räume die Optik samt Musik und Raumwechsel? Stört die Stille in Raum 4?
5. `w05_13` Raum 4: Ist der Raum zu streng (Regen, Dunkelheit, kaum ein Fehler erlaubt)?
6. `w05_13` Raum 5: Fühlt sich das Ende ruhig an?
7. Ranke: Wirken Entstehen und Zurückholen richtig, auch senkrecht? Stört es, dass Inky leicht über der Ranke steht?
8. Levelauswahl Welt 5: Weg, Siegel und Vögel nach einem geschafften Level; verdeckt das Titelfeld die Vögel?
9. Skins: Origami im Raum (Falt-Knick, Echos), und am Levelende „Wechseln“ oder „Behalten“.
10. Abspann: nicht überspringbar, Zurück-Taste beim Wiederansehen, Übergang zur Weltkarte; neues Icon am Handy.

## Bilder

`docs/screenshots/n14/`: `a1` Ranke, `a2` Bambus, Echos, Koi, Sand, `a5` Levelauswahl, `a6` Abspann und Lizenzen,
`b` Skins, `c` Schriftrolle und Optik je Raum, `d` Teil D, `icon` Icon aus der APK.
