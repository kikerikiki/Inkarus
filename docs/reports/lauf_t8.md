# Bericht Lauf T8: Musik der Geschichte, Flugbögen, kleinere APK

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf T8“. Belege unter `docs/screenshots/t8/`.

**Kurz:** Alle Teile des Auftrags sind gebaut, keine Regel und kein Raum hat sich geändert. Die APK ist 15,3 MB
kleiner. **Auf einem echten Handy ist wieder nichts geprüft**, es war keines angeschlossen.

## Was du entscheiden oder wissen solltest

1. **Lautstärkesprung an der Schleifennaht, alle sechs Stücke.** Wo das Stück an `loop_offset` von vorn beginnt,
   wird es 5 bis 8 dB lauter (intro −22,6 → −16,4 dB, welt1 −25,5 → −18,3, welt3 −14,4 → −9,3, finale −22,3 →
   −16,3, gemessen in den 100 ms um die Naht). Es knackt nicht, es klingt wie ein Akzent auf der Eins. Bei welt1
   ist es am deutlichsten: Die letzten 2 s liegen bei −33 dB. Das steckt in den Dateien, nicht im Spiel. Ich habe
   sie nicht verändert. Hör es dir bitte an.
2. **Zwei Froschflüge streifen weiter.** Inkys eigener Flug in w03_05_03 (Dornen) und w03_13_03 (Schere) bleibt,
   wie er war. Um die Gefahr ganz zu meiden, müsste Inky 15 bzw. 21 Pixel tiefer in die Wand ragen. Für genau
   diesen Fall lässt der Auftrag den alten Bogen stehen. Bilder der engsten Stelle, 8-fach vergrößert:
   `b3/w03_05_03_inky_*.png`, `b3/w03_13_03_inky_*.png`.
3. **Ausweichen nach unten.** Wo Dornen an der Decke hängen (w03_09_02, w03_11_01), ist über ihnen Wand. Dort
   fliegt das Echo unter den Spitzen durch statt darüber.
4. **Höhepunkte der Musik hängen am Tippen.** Die Bilder blättern weiter nur auf Tipp, die Musik läuft durch. Wer
   sofort nach jedem Einmal-Video tippt, liegt je Tipp 0,07 bis 0,14 s hinter der Musik. Der Abbruch im Intro und
   die Glocke im Finale kommen dann etwa 0,14 s nach dem Bild. Wer länger schaut, verschiebt jeden späteren
   Höhepunkt um genau diese Zeit. So verlangt es der Auftrag, ich habe daran nichts geändert.
5. **Ruckeln beim Werfen, nur abseits der Lösungen.** Die Suche nach dem Ausweichbogen dauert am PC meist unter
   0,2 ms. In den Lösungen höchstens 3 ms. 58 von 30 939 möglichen Würfen brauchen mehr als 4 ms, der längste 23 ms
   (Welt 1 Level 6, w02_03, w03_12_03 und andere). Auf einem Handy kann dort einmal ein Bild hängen.

## Teil A: Musik der Bildfolgen

- Die sechs Stücke liegen unverändert (Byte für Byte) unter `game/audio/geschichte/`. Schleife und `loop_offset` stehen
  in ihren Importeinstellungen (intro 30 s, welt1 20, welt2 16, welt3 16, welt4 22, finale 34). `musik.py` und die
  Vorschauvideos sind nicht im Repo.
- Das Stück startet in dem Bild, in dem das erste Videobild steht, nicht beim Laden. Ohne Video („Bewegung
  reduzieren“ oder Ausfall) startet es mit dem Standbild. Tipp, Doppeltipp, Sprung ans Ende und „Überspringen“
  starten nichts neu.
- Während der Folge ist die Weltmusik ganz aus. Am Ende blendet das Stück 1,5 s aus, dann kommt genau einmal zurück,
  was an dieser Stelle läuft: Karte, Level, Menü oder Abspann. Ein Szenenwechsel schneidet die Ausblendung nicht ab.
- **Galerie:** Das Stück setzt an der Stelle ein, an der das angetippte Bild bei normaler Dauer beginnt. Bild 4 des
  Intros startet also bei 30 s. Danach kommt die Menümusik zurück.
- Musik-Regler (auch auf 0), Ducken und Pause im Hintergrund wirken auch auf die Folgenmusik. „Bewegung reduzieren“
  ändert an der Musik nichts. Die Stille der Räume (`Music.silence`) wirkt nicht auf die Folge.
- Nachgeprüft am echten Spielende: w05_12 mit der echten Lösung, Finale, Ende des Spiels, Karte. Dazu w02_12 und
  w03_12 mit der Frosch-Karte. Überall läuft nur das Stück der Folge, danach die Weltmusik mit genau einem Start.

| Messung am PC, Fenster, 6 Läufe je Folge | Wert |
|---|---|
| Ton nach dem ersten sichtbaren Bild | 10,7 bis 17,4 ms (Ziel unter 50 ms) |
| davon Ausgabelatenz des Treibers / Warten auf das nächste Mischen | 10,0 ms / etwa 9,7 ms |
| Position des Videos, wenn die Musik startet | 0,000 s |
| Schleifennaht, aufgenommen im Spiel gegen die Datei | Naht genau am `loop_offset`, kein Aussetzer, Abweichung −40 bis −52 dB |

Die Bildschirm- und die Android-Latenz sind nicht gemessen, auf dem Handy kann der Abstand größer sein.

**Belege:** `a/<folge>_mit_ton.mp4`, je eine Folge aus dem Spiel mit Ton (0,9 bis 1,7 MB), in normaler Dauer
durchgetippt (`a/<folge>_tipps.txt`). Intro 26 s und Finale 28 s, damit 23,6 s und 23,5 s drin sind. Die Tonspur
gleicht der Vorschau (Korrelation 0,93 bis 0,997). Vergleich bei 23,6 s, oben Spiel, unten Vorschau:
`a/vergleich_intro_23_6s_oben_spiel_unten_vorschau.png`. Messwerte: `a/messung_start.json`, `a/messung_schleife.json`.

## Teil B

### B1. Inkys Füße

Fest die ruhigere Schrittfolge, zwei Zellen je Zyklus. `INKY_TEMPO` bleibt 1,5. Gilt für alle Skins. Belege:
`b1/fuesse_zwei_normal.gif` (normale Geschwindigkeit, größer als in T7) und `b1/fuesse_zwei_schritte.png`.

### B2 und B3. Gezeichnete Flugbögen

Regeln, Landezellen, Ereignisse und Flugzeiten sind gleich. Neu ist nur die gezeichnete Bahn: Sie bekommt eine glatte
Beule, die an Start und Landung null ist. Wo heute nichts Tödliches im Weg ist, bleibt sie bildgenau, wie sie war.

- **Was zählt:** die sichtbaren Pixel der Figur (Inky im jeweiligen Sprungbild, das Echo in Flugrichtung gedreht)
  gegen die sichtbaren Pixel der Gefahr. Bei der Schere ist das die Schere selbst, nicht die rote Fläche.
- **Tödlich:** Dornen, Radiergummi, offenes Wasser, Sperrzone, Dunkel, Fresser, beim Froschflug auch Schere und
  Presse. Es gilt der Stand beim Wurf. Die Landezelle zählt nicht.
- **Wand:** Die neue Bahn berührt keine neue Wandzelle und ragt in keine alte mehr als 5 px tiefer. Schere und Presse
  streift sie bei Würfen nicht neu.
- Gilt für Wurf, Rückflug, Froschflug von Inky, Echo und Block und die Vorschau beim Zielen. Vorschau und Flug
  zeigen dieselbe Bahn.

**Geprüft im Spielcode über alle 104 Räume mit Gefahr**, aus jedem erreichbaren Zustand, nichts abgeschnitten. Eine
zweite, eigene Rechnung misst jede Bahn an 400 Stellen nach. Liste je Raum: `b2/boegen.md`.

| Bahnen | zusammen | vorher durch Tödliches | jetzt sauber | bleibt |
|---|---|---|---|---|
| in einer Lösung | 391 | 6 | 4 | 2 (die zwei Froschflüge oben) |
| nur möglich | 30 548 | 220 | 176 | 44 |

Die verbleibenden 44 haben dieselben Gründe: zwischen Wand und Gefahr ist kein Platz, oder ein Radiergummi sitzt
direkt über dem Ziel.

| Raum aus dem Auftrag | Ergebnis | Belege |
|---|---|---|
| w03_09_02 (Wurf über Dornen) | weicht unter den Spitzen aus | `b2/w03_09_02_*` |
| w03_11_01 (Wurf neben Dornen) | weicht aus | `b2/w03_11_01_*` |
| w03_13_03, Echo auf dem Frosch | weicht 19 px nach oben aus | `b3/w03_13_03_echo_*` |
| w03_05_03, Inky auf dem Frosch | bleibt (Punkt 2 oben) | `b3/w03_05_03_*` |
| w03_13_03, Inky auf dem Frosch | bleibt (Punkt 2 oben) | `b3/w03_13_03_inky_*` |
| dazu w01_06_01, w01_06_02 (Radiergummi) | weichen aus | `b2/w01_06_*` |

Belege je Raum: `_vorher.gif`, `_nachher.gif` und `_spur.png` mit eingezeichneter Bahn. Bei den zwei bleibenden
Froschflügen sind vorher und nachher gleich.

### B4. Karte „Platte“

Neu: „Die Tür ist offen, solange Inky, Echo, Block oder Brocken daraufdrückt.“ (11 Wörter). Passt auf 9:16, 9:20,
9:16 groß und 3:4: `b4/platte_*.png`.

### B5. Kleinere APK

Alle 67 Standbilder unter `textures/geschichte/` (auch `_ende`, `_klein`, `_rand`) werden beim Import zu
verlustbehaftetem WebP, Qualität 0,9. Die PNG-Quellen bleiben im Repo, Pfade und Auflösung sind gleich.

| | T7 | T8 |
|---|---|---|
| APK (Debug) | 130 754 104 Byte (130,8 MB) | 115 489 904 Byte (115,5 MB) |
| darin die 67 Standbilder | 21,58 MB | 2,51 MB |

Die APK ist **15,3 MB kleiner** (Ziel: 12 MB). Abweichung zum PNG: PSNR 39,9 bis 48,8 dB über alle 67. Die
schlechtesten großen Bilder in voller Größe, PNG links, WebP rechts: `b5/vergleich_welt2_01.png` (42,3 dB) und
`b5/vergleich_welt1_03.png` (43,3 dB). Ich sehe keinen Unterschied. Beim Wechsel vom letzten Videobild zum
Endbild ändert WebP die Farbe um höchstens 0,3 von 255 (`b5/ende_farbsprung.json`). Das Videobild selbst weicht
schon gegenüber dem PNG um 1 bis 1,5 von 255 ab, das war in T7 genauso.

## Spieltest-Liste

Die zehn wichtigsten Fragen. Sie stehen auch in `docs/SPIELTEST.md` unter „neu in Lauf T8“.

1. Startet die Musik auf deinem Handy zusammen mit dem ersten Bild?
2. Intro Bild 3 und Finale Bild 3: Passen Abbruch und Glocke, wenn du in deinem eigenen Tempo tippst?
3. Bleib auf dem letzten Bild einer Folge stehen: Stört dich der lautere Neubeginn der Schleife?
4. Ist die Pause von 1,5 s, bis die Musik der Welt zurückkommt, angenehm?
5. Passt die Lautstärke der Stücke zur Musik der Welten?
6. Trippelt Inky noch, oder rutscht er jetzt zu sehr?
7. w03_09_02 und w03_11_01: Sieht der Bogen unter den Dornen natürlich aus?
8. w03_05_03 und w03_13_03: Fällt dir auf, dass Inky beim Froschsprung Dornen und Schere streift?
9. Welt 1, Level 6: Ruckelt es beim Werfen neben dem Radiergummi?
10. Sehen die Bilder der Geschichte auf dem Handy so gut aus wie vorher?

## Tests

Der test-laeufer hat die volle Reihe auf dem zusammengeführten Stand laufen lassen. Die Reihe wurde einmal durch einen
Neustart unterbrochen. Danach habe ich nur den abgebrochenen Musiktest wiederholt, der test-laeufer hat die
restlichen Prüfungen nachgeholt. Nichts war rot.

| Prüfung | Ergebnis |
|---|---|
| Godot-Tests ohne Fenster | 44 Tests, alle Exit 0, 0 Fehler, 0 Skriptfehler |
| neu: t8_musik_view_test / t8_bogen_view_test | 128 / 39 Prüfungen, 0 Fehler, auch im Fenster |
| t7_geschichte_view_test und safe_area_test im Fenster | 89 / 3382 Prüfungen, 0 Fehler |
| replay_all / parked_replay | 205 / 89 Räume, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4316 Eingaben, 0 Fehler |
| migrate_test | 143 OK, 0 Fehler |
| sound_test | 138 OK, 0 Fehler |
| Parität Solver und Spiel | grün |
| Regelfälle | 822, 0 Fehler (wie T7) |
| verify_all / `--parked` | 205 Räume, 3 Testräume, 29 Negativfälle / 89 Räume, 0 Fehler |
| check_rooms | 0 Fehler, 8 Warnungen (wie T7) |
| skin_check (im Fenster) | 55 von 55 gut |

- **Vergleich mit T7 (`0484a0d`):** `game/levels`, `tools/solver/`, `puzzle_rules.gd` und `solutions.json` sind
  unverändert. `story.json` und die vorhandenen Tondateien sind unverändert. Geändert sind nur die Musik, die Darstellung,
  die Karte `platte` und die Importeinstellungen der Standbilder.
- **Angepasste Tests:** `sound_test` erwartet in Bildfolgen jetzt Stille statt leiserer Weltmusik.
  `t7_geschichte_view_test` wartet auf das Bild. `t7_tempo_view_test` prüft zwei Zellen je Schrittfolge mit 20 %
  Spielraum, weil die Schritte auf dem 20-fps-Raster der Laufanimation liegen.
- **Kikis Spielstand:** unangetastet, 2567 Byte, 14.12.2026 14:03:06, SHA-256 `4210dabd…`, vor und nach allen Läufen.
- **APK:** `build/t8.apk` (Debug, 115,5 MB), gebaut aus `829808a`, nicht installiert. Inhalt geprüft: 205 Räume,
  sechs Stücke der Folgen, 67 Standbilder als WebP. Keine geparkten Räume, kein Spielstand, keine Schlüsseldatei.

## Nicht geprüft

- Nichts auf einem echten Handy: Abstand zwischen Bild und Ton auf Android, Rückkehr aus dem Hintergrund (nur
  nachgestellt), Rechenzeit der Flugbögen, Aussehen der WebP-Bilder.
- Die 1,5 s Ausblendung vor dem Ende des Spiels ist gemessen, aber nicht angehört.
- Die Vorschau beim Zielen zeichnet über Zellmitten, der Flug über den Zellboden. Beide weichen gleich aus.

## Wer was gemacht hat

| Teil | Subagent |
|---|---|
| A Musik, B5 Standbilder | darstellung, Strang M |
| B1 Füße, B2/B3 Flugbögen, B4 Karte | darstellung, Strang W (zwei Runden) |
| Rechenzeit der Flugbögen (Inkys Flug ohne Schrägsuche) | Haupt-Agent |
| Volle Testreihe | test-laeufer |
