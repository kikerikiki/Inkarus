# Bericht Lauf N9: Aufräumen nach N8

Basis: Lauf N8 (`97e4f3d8`). Nur die Darstellung ist geändert. Regeln, Räume und Lösungen sind
unverändert (Diff-Wächter leer). Teststufe 1, zusammen 953 s.

## Kurz

- Raumrand: keine Spitzen mehr an den Ecken. Gemessen an 430 Ecken in 24 Räumen: vorher 29 mit
  Spitze, jetzt 0.
- Welt 2: Brandlöcher mit den neuen Bildern, samt Kohlering ganz auf dem Papier.
- Welt 4: Regen über dem Boden in `#4a5a86`, über Wand und Hintergrund weiter `#b4c6e8`.
- Sechs Zustände mit neuen Bildern: Sand fest, Glut gelöscht, Tintenfass leer, Weichpapier gerissen,
  Presse oben, Löschblatt.
- Alle 66 Erklärkarten sind neue Ausschnitte aus dem Spiel; der Zettel hat die Farben aus dem Stil.
- APK 60,4 MB, das sind +0,15 MB gegenüber N8 (erlaubt waren +0,8 MB).
- Auf einem echten Handy ist nichts geprüft.

## Was du entscheiden oder wissen solltest

1. **Elf Räume in Welt 2 haben weniger Brandlöcher als vorgesehen.** Der Kohlering braucht Platz, und
   das Loch muss samt Ring auf dem Papier liegen. `w02_12` hat in drei von fünf Räumen gar keines.

   | Raum | Ist / Soll |
   |---|---|
   | `w02_03_03`, `w02_04_03`, `w02_05_02` | 0 / 1 |
   | `w02_09_02`, `w02_09_03`, `w02_10_02`, `w02_10_03` | 2 / 3 |
   | `w02_12_01`, `w02_12_02`, `w02_12_04` | 0 / 3 |
   | `w02_12_05` | 1 / 3 |

   Als Ausdehnung des Lochs zählt das ganze Rand-Bild (der Ruß läuft bis zum Bildrand aus, Schwelle
   Alpha 0,05). Der Papierrand ist am Rollenbild gemessen, samt dem dunklen verbrannten Band (43
   Bildpunkte). Wer knapper messen will, bekommt mehr Löcher zurück.
2. **Ecken: eine Abweichung vom Auftrag.** Glätten und halbe Verwacklung allein ließen die Spitze
   stehen, weil die Ecke auf dem Gitterpunkt blieb, während die Kanten zurückwichen. Jetzt sitzt jede
   Ecke im Schnittpunkt der beiden verschobenen Kanten. Glättung (3 % einer Zelle, Schnitt bei 0,5) und
   halbe Verwacklung um Ecken (0,15 Zellen) sind zusätzlich eingebaut wie verlangt.
3. **Außenecken sind leicht rund, Innenecken bleiben rechtwinklig**, nur ohne Zipfel.
4. **Fast alle Erklärkarten waren von Hand gezeichnete Schemata** mit Pfeilen (rund 50 von 65), nicht
   Bilder aus dem Werkzeug. Sie sind jetzt alle Spielausschnitte. Damit fehlen die Pfeile und
   Markierungen der alten Schemata; einige Karten erklären dadurch weniger als vorher (siehe Teil 5).
5. **Fünf Karten kommen aus eigenen kleinen Probe-Räumen**, weil kein echter Raum die Mechanik mehr
   zeigt: `kaffee`, `zahnluecke`, `wurfweite`, `falt_verkehrt`, `nassplatte` (`ausgang_luft` nutzt den
   Raum von `falt_verkehrt`). `kaffee` und `zahnluecke` gehören zur geparkten Schreibtisch-Welt und
   stehen in der Optik von Welt 5.
6. **Der Klebestreifen der Karte ist jetzt gezeichnet** (in `ui_tinte`, 30 % Deckkraft) statt der
   gelblichen Bilder `tixo_1..3.png`. Größe und Lage sind gleich.
7. **Im Notizen-Bildschirm hat jede Karte Rand und Schrift in der Farbe ihrer Welt.** Im Raum gilt die
   Welt, die der Raum zeigt.
8. **Weichpapier gerissen ist voll deckend** (das alte lag mit 50 % darüber). Auf dem Welt-4-Boden sind
   die Fetzen trotzdem kontrastarm.
9. **Speicher in Regenräumen:** Die Bodenmaske bleibt dort für die Regenfarbe stehen. In `w04_06`
   belegen Rand und Maske für drei Räume zusammen rund 25 MB Grafikspeicher.
10. **Deine `game/export_presets.cfg`** hat drei neue Ausschlüsse bekommen (`tixo_1..3.png`).
    Sicherung: `build/n9/export_presets.cfg.vor_n9`.

## Teil 1: Ecken des Raumrands

- Gemessen wird, was an einer Ecke über den Schnittpunkt der beiden anliegenden Kanten hinausragt;
  als Spitze zählt mehr als 0,02 Zellen. N8: 29 von 430 Ecken, größter Überstand 0,031 Zellen. N9: 0.
- Randdicken unverändert: unten 18,6 %, seitlich 10,3 % einer Zelle. Kein Spalt zwischen Boden und
  Rand (0 von 190 Proben).
- Boden-Textur und Kollision sind unverändert. Neu rechnen nach Wandwechsel: 29 ms → 33 ms.
- Beleg: `r/rand_ausschnitt_2x.png`, dieselbe Stelle wie in N8.

## Teil 2: Brandlöcher

- Neue Bilder, Größe 1,3 bis 1,8 Zellen, Form und Lage fest je Raum.
- Kleinste gemessene Abstände über alle 40 Räume (57 Löcher): zum Seitenrand 0,22 Zellen, zum Holzstab
  0,26, vom Loch zur offenen Zelle 0,51.
- Der Kohlering ist im Spiel so dunkel wie im Bild (im Fenster an neun Löchern abgetastet).
- Die aufsteigenden Funken sind nicht angefasst.

## Teil 3: Regen

Im Fenster in sechs Regenräumen abgetastet: über Boden genau `#4a5a86`, über Wand und Hintergrund
genau `#b4c6e8`. Deckkraft, Breite und Form sind gleich. Die Farbe folgt dem Boden auch, wenn sich eine
Wand ändert. Regenräume gibt es nur in Welt 4.

## Teil 4: Zustände

| Zustand | Was zu sehen ist |
|---|---|
| Sand fest (Welt 2) | `sand_fest.png`, nichts mehr darüber. Schließt ohne Naht an Nachbarsand und Boden an. |
| Glut gelöscht (Welt 2) | `glut_geloescht.png`. Das Zischen davor ist der alte Ablauf. |
| Tintenfass leer (Welt 1) | Es bleibt nach dem Einsammeln sichtbar und zeigt `tintenfass_leer.png`. |
| Weichpapier gerissen (Welt 4) | `weichpapier_gerissen.png` ab dem Reißen bis zum Ende des Raums. |
| Presse oben (Welt 5) | `presse_oben.png` in der Zelle. Das Anheben aus N8 ist weg. |
| Löschblatt (Welt 4) | Neues Bild, vollgesogen 30 % dunkler. |

Jeder Zustand zeigt nach Rückgängig wieder das richtige Bild. In einem Raum mit der Optik einer anderen
Welt bleibt der alte Stand. Aus dem Export fällt hier nichts: Alle alten Streifen laden weiter (Ablauf,
Rückfall, Treffer-Masken), siehe `e/entfernte_bilder.md`.

## Teil 5: Erklärkarten

- 66 Karten, alle 480 × 300, alle aus `tools/dev/t2_shot.gd -- karten` (Katalog
  `tools/dev/n9_karten.json`). `falt_verkehrt` hatte vorher kein Bild. Kein Bild wurde gelöscht.
- `sterne` zeigt die Sternekarte am Levelende, `undo` die beiden Knöpfe.
- Zettel: Fläche `#fcf6e6`, Rand, Titel und Text in `ui_tinte`. Größe und Lage sind gegen N8 gemessen
  und gleich. Texte unverändert.
- Karten, die schwächer sind, als sie sein sollten:
  - `schere`: zeigt die offene Schere ohne Warnschein.
  - `fass`: das leere Tintenfass ist klein und unauffällig.
  - `risswand`: Brocken und Wand im selben Bild, aber der Brocken liegt nicht direkt über der Wand.
  - `laufen`, `fallen`, `werfen`, `steigen`, `saugen`, `budget`: zeigen den Raum, aber nicht den
    Vorgang. Hier fehlen die Pfeile der alten Schemata am meisten.
- Größe der importierten Kartenbilder: 2,42 MB → 2,53 MB.

## Größe

| | Byte | MB |
|---|---:|---:|
| N8 Release | 60 291 672 | 60,3 |
| N9 Release (`build/n9_release_arm64.apk`) | 60 439 895 | 60,4 |
| Unterschied | +148 223 | +0,15 |

Die APK ist wie bisher nur debug-signiert.

### Entfernte alte Bilder

Aus dem Export genommen (nicht gelöscht): `textures/ui/tixo_1.png`, `tixo_2.png`, `tixo_3.png`.
Die alten Kartenbilder sind durch die neuen gleichen Namens ersetzt. Die N8-Brandlochbilder und das
N8-Löschblatt sind durch die gelieferten Bilder gleichen Namens ersetzt.

## Tests (Stufe 1, 953 s)

Diff-Wächter `git diff --stat 97e4f3d8 -- game/levels/rooms tools/solver tools/dev/solutions.json`:
leer. Übersetzungsprüfung grün. `export_vollstaendig_test` auf der N9-APK: OK.

| Test | OK | FAIL |
|---|---:|---:|
| `start_rauchtest` | 11 | 0 |
| `n9_r_view_test` (neu, mit Fenster) | 37 | 0 |
| `n9_e_view_test` (neu) | 68 | 0 |
| `n9_k_view_test` (neu, mit Fenster) | 104 | 0 |
| `n8_r_view_test` | 138 | 0 |
| `n8_e_view_test` | 131 | 0 |
| `n7_r_view_test` | 100 | 0 |
| `n7_e_view_test` | 119 | 0 |
| `n7_e_play_test` | 105 | 0 |
| `n7_u_view_test` | 111 | 0 |
| `rain_view_test` | 305 | 0 |
| `n6_t_regen_view_test` | 11 | 0 |
| `regen_start_view_test` | 37 von 41 Regenräumen, 0 Fehler | 0 |
| `n5_brand_view_test` | 56 | 0 |
| `scroll_test` | 23 | 0 |
| `origami_view_test` | 67 | 0 |
| `pinsel_view_test` | 58 | 0 |
| `boulder_test` | 64 | 0 |
| `koi_view_test` | 65 | 0 |
| `loesung_view_test` | 26 | 0 |
| `t8_bogen_view_test` | 39 | 0 |
| `n1_abschluss_view_test` | 50 | 0 |
| `i18n_view_test` | 79 | 0 |
| `new_view_test` | 137 | 0 |
| `n3_b_view_test` | 53 | 0 |
| `skin_change_view_test` | 109 | 0 |
| `n5_geheim_view_test` | 122 | 0 |
| `katze_view_test` | 63 | 0 |
| `wut_view_test` | 122 | 1 |

Der eine Fehler in `wut_view_test` („Vorschau-Hinweis leer“) bestand schon vor N7. Die Tests für Rand,
Rolle, Regen und Zustände liefen vor dem Zusammenführen der Karten (752 s), die übrigen danach (201 s).
Kein Solver-Lauf, keine volle Testreihe.

## Bilder

Alle unter `docs/screenshots/n9/`, 9:16, auf dem Gesamtstand erzeugt (außer den zwei genannten).

1. `r/rand_ausschnitt_2x.png`, `r/w03_11_01.jpg`, `r/w02_12_01.jpg`.
2. `r/w02_09_01.jpg`, `r/w02_10_01.jpg`, `r/w02_11_01.jpg`, `r/loch_ausschnitt_2x.png` (Ausschnitt aus
   dem Strang, gleicher Code).
3. `r/w04_06_01.jpg`, `r/regen_ausschnitt_2x.png` (Ausschnitt aus dem Strang, gleicher Code).
4. `e/sand_fest_w02_11_01.jpg`, `e/glut_geloescht_w02_12_04.jpg`, `e/tintenfass_leer_w01_11_01.jpg`,
   `e/weichpapier_gerissen_w04_05_01.jpg`, `e/presse_oben_w05_09_01.jpg`,
   `e/loeschblatt_voll_w04_08_03.jpg`, alle zusammen: `e/zustaende_2x_streifen.png`.
5. `k/karten_uebersicht.png`, `k/karte_im_raum_sand.jpg`, `k/karte_im_raum_risswand.jpg`,
   `k/notizen_bildschirm.jpg`.

## Offene Punkte

- Nichts auf einem echten Handy gemessen oder angesehen (das Rechnen des Rands hat jetzt eine Stufe
  mehr).
- Weniger Brandlöcher in elf Räumen (Punkt 1).
- Einige Karten erklären ohne Pfeile weniger als die alten Schemata (Teil 5).
- Den Inhalt der Karten prüft kein Test; ich habe die Übersicht aller 66 und drei Karten im Spiel
  angesehen, nicht jede Karte im Spiel.

## Spieltest-Liste

1. Rand: Siehst du an irgendeiner Ecke noch eine Spitze oder einen Spalt zwischen Boden und Linie?
2. Welt 2: Wirken die Brandlöcher jetzt wie Löcher im Papier? Fehlen sie dir in `w02_12`?
3. Welt 4: Ist der Regen über dem Boden gut zu sehen, ohne zu stören?
4. Sand mit Tinte (`w02_11_01`): Passt das neue Bild an Sand und Boden, ohne Naht?
5. Presse (`w05_09_01`): Sitzt sie oben und unten sauber in der Zelle?
6. Weichpapier gerissen und Löschblatt (Welt 4): Sind beide auf dem Boden gut zu lesen?
7. Erklärkarten: Verstehst du jede Karte beim ersten Erscheinen, auch ohne die alten Pfeile?
   Besonders `laufen`, `werfen`, `saugen`, `schere`, `risswand`.
8. Erklärkarten: Passen Zettel, Rand und der neue Klebestreifen zur Levelkarte?
9. Notizen-Bildschirm: Stört es, dass Karten verschiedener Welten verschiedene Randfarben haben?
10. Handy: Läuft Welt 4 mit Regen flüssig, auch beim Raumwechsel?
