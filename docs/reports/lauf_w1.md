# Bericht Lauf W1: Welt 1 auf Heftseiten, korrigierte Musik, kein Ruckeln beim Werfen

Branch `redo/rooms`, Ausgangspunkt `c938fa1` (Ende T8). Entscheidungen: `docs/DECISIONS.md`, Abschnitt „Lauf W1“.
Belege unter `docs/screenshots/w1/`.

**Kurz:** Alle vier Teile sind gebaut. Welt 1 hat den Aquarell-Grund, die Levelauswahl liegt auf Heftseiten, die
neue Musik hat keinen Lautstärkesprung mehr an der Naht, und die Ausweichbögen werden vorab geplant. Keine Regel
und kein Raum hat sich geändert. **Auf einem echten Handy ist wieder nichts geprüft**, es war keines angeschlossen.

## Was du entscheiden oder wissen solltest

1. **Der Tintenfresser im Abschlussraum ist weg.** Seine Silhouette steckte im selben Bild wie die Ecken-Kleckse,
   die der Auftrag ersetzt. In w01_12 sieht man jetzt nur den Aquarell-Grund. Soll er bleiben, braucht es ein
   eigenes Bild ohne Kleckse. Das alte liegt in `game/textures/_archive/welt1_alt/`.
2. **Die halben Zeichnungen (Lauf T6) sind geblieben.** Die Bleistiftskizzen unten im Raum liegen weiter über dem
   neuen Grund. Sie gehören nicht zum alten Hintergrund, darum habe ich sie nicht angefasst.
3. **Bildteil der neuen Musik ist nicht überall gleich.** Der Auftrag sagt, der Bildteil sei unverändert. Probe für
   Probe gleich ist er nur im Intro. welt1 bis welt3 weichen ab 20, 15 und 15 s leicht ab, welt4 und finale schon
   von Anfang an (andere Mischung). Der Verlauf der Lautstärke ist in allen sechs gleich (Korrelation 0,992 bis 1,0),
   Abbruch im Intro (23,6 s) und Glocke im Finale (23,5 s) liegen an derselben Stelle. Eingebaut wie geliefert.
4. **welt3 springt an der Naht etwas mehr als verlangt.** Größter Sprung von Probe zu Probe 0,039 statt unter 0,02.
   Im Stück selbst kommt an anderer Stelle 0,051 vor, die Naht fällt also nicht heraus. Alle anderen liegen darunter.
5. **Wer sofort nach dem Betreten wirft, bekommt den alten Bogen.** Das Spiel wartet nie. Bis alle Bögen eines Raums
   fertig sind, dauert es am PC im Fenster 1,0 bis 2,2 s, nach einem Zug 1,1 bis 1,6 s. Von 41 Würfen, die man im
   ersten Bild werfen könnte, sähen nur 2 anders aus (w02_03_01 und w03_12_03, je einer).
6. **Die Seiten sind 37 % so breit wie der Bildschirm.** „35 bis 40 %“ gilt für die weiße Fläche ohne Schattenrand.
   Mit Schatten ist das Bild der Seite etwa 48 % breit.
7. **Altes Gekritzel gibt es noch auf der Weltkarte und in der Weltenwahl** (Liste unten). Dort ist nichts geändert.

## Teil A: Raum-Hintergrund

- `welt1_raum_hintergrund` liegt hinter allen Räumen von Welt 1, auch Bonus (w01_13) und Abschluss (w01_12), dazu in
  w02_13_01, der wie Welt 1 aussieht. Bildschirmfüllend, mittig, nie verzerrt, ohne Parallaxe.
- Die alten Ebenen (Karopapier mit Kritzeln, Vorderebene, Boss-Ebene mit Ecken-Klecksen) werden nicht mehr gebaut.
- Blässe und Verblassen beim Tod laufen wie bisher. Der Grund ist in der Mitte fast gleich hell (alt 0,926, neu
  0,935). Der Kontrast zum blassen Inky bleibt gleich (0,334 gegen 0,338). `death_test` ist grün.
- Bilder: `raum_w01_06_{9x16,9x22,3x4}.png`, dazu Abschluss `raum_w01_12_*` und Bonus `raum_w01_13_*`.

## Teil B: Levelauswahl auf Heftseiten

- Der Untergrund ist in Bildschirmbreite senkrecht gekachelt und scrollt mit der Karte. An der Naht ist keine Kante zu
  sehen.
- Jeder Level hat seine eigene Seite: alle 13 Level von Welt 1, auch Abschluss, Bonus und gesperrte Level. Die Seiten
  liegen über dem Untergrund und unter Spur, Klecksen, Zahlen, Haken, Sternen, Schlössern, Inky und der Info-Leiste.
  Die Seite des Bonus erscheint erst mit dem Bonus.
- Welche Seite, wie weit versetzt und wie stark gedreht, hängt fest an der Level-Kennung. Nachbarn haben nie dieselbe
  Seite. Höhere Level liegen oben, der Schatten fällt auf die darunter.
- Die Prüfung im Code rechnet mit dem größten möglichen Inhalt: alle drei Klecksbilder, drei Sterne, Schloss und
  Inky. So wandert eine Seite nicht, wenn sich dein Spielstand ändert.
- Andere Welten: Karten von Welt 2 bis 5 und die Weltkarte sind pixelgleich zu T8.

**Test `w1_karte_view_test` (alle 13 Level, 81 Prüfungen, grün, auch im Fenster):**

| Verhältnis | Ansicht | kleinster Rand (px bei 720 Breite, verlangt ≥ 24) | Level |
|---|---|---|---|
| 9:16 | 720 × 1280 | 24,1 | w01_04 |
| 9:22 | 720 × 1760 | 24,1 | w01_04 |
| 3:4 | 960 × 1280 | 29,1 | w01_04 |

Größter Versatz 11,8 % der Seitenbreite (erlaubt 12), größte Drehung 6,2° (erlaubt 8). Die Seite musste nie größer
werden. Tabelle je Klecks: `karte_raender.md`. Bilder: `karte_{9x16,9x22,3x4}_{oben,mitte,unten}.png`,
`karte_scrollen.gif` (ganze Karte, 2,5 MB).

Speicher der neuen Bilder: zusammen etwa 30 MB, davon Raum 8,3 MB, Untergrund 10,6 MB, Seiten etwa 12 MB. Raum und
Karte sind nie gleichzeitig geladen. Scrollen durch die ganze Karte am PC: im Mittel 16,7 ms je Bild, vorher wie
nachher.

## Teil C: Musik der Bildfolgen

Die sechs Dateien sind unverändert eingebaut, `loop_offset` intro 46, welt1 36, welt2 32, welt3 32, welt4 38,
finale 50. Im Spiel neu gemessen, wie in T8 (Mitschnitt, Pegel in 100 ms vor und nach der Naht):

| Stück | T8: vor → nach (dB) | W1: vor → nach (dB) | Unterschied W1 | größter Sprung an der Naht |
|---|---|---|---|---|
| intro | −19,9 → −18,5 | −22,0 → −21,9 | +0,1 dB | 0,002 |
| welt1 | −28,0 → −22,0 | −31,5 → −32,1 | −0,6 dB | 0,010 |
| welt2 | −31,6 → −24,2 | −34,7 → −35,5 | −0,7 dB | 0,003 |
| welt3 | −18,1 → −12,5 | −18,1 → −19,3 | −1,3 dB | 0,039 |
| welt4 | −26,1 → −17,5 | −29,5 → −30,2 | −0,6 dB | 0,006 |
| finale | −23,6 → −16,7 | −26,8 → −28,8 | −1,9 dB | 0,008 |

Der Sprung von bis zu +8,6 dB ist weg. Jetzt wird es an der Naht höchstens 1,9 dB leiser, nie lauter. Die Aufnahme im
Spiel weicht von der Datei um −44,6 bis −52,8 dBFS ab, wie in T8. Die Galerie setzt weiter an der richtigen Stelle
ein. Tabellen: `c/naht.md`.

## Teil D: Kein Ruckeln beim Werfen

- Die Bögen werden nicht mehr beim Wurf gerechnet. Nach dem Betreten und nach jedem Zug spielt das Spiel alle
  möglichen Züge auf Kopien durch und plant die Bögen vor, in kleinen Schritten mit höchstens 2 ms je Bild.
- Ist ein Bogen beim Wurf noch nicht fertig, fliegt sofort der alte. Vorschau und Flug zeigen immer dieselbe Bahn.
- Die Ergebnisse sind gleich wie in T8: 876 Bahnen in 6 Räumen, alle Zeichen für Zeichen gleich, auch die 37 mit
  Ausweichbogen. Einzige Ausnahme: Der Bogen beginnt an Inkys Hand in Ruhe statt mitten in der Drehung, bis etwa 2 px
  daneben.
- Beim Leeren des Speichers (Raumwechsel, Tod, Verlassen) wartet das Spiel jetzt auf ein Bild, das gerade noch im
  Hintergrund gelesen wird. Davor konnte das Spiel beim Beenden abstürzen. In der Testreihe trat das zwei Mal auf.

**Längste Zeit pro Bild beim Werfen** (alle möglichen Würfe, reine Rechenzeit, je 2 Läufe):

| Raum | ganzes Bild vorher | ganzes Bild nachher | Bogenplanung vorher (ein Wurf) | Bogenplanung nachher (je Bild) |
|---|---|---|---|---|
| Welt 1 Level 6, Raum 1 | 6,7 ms | 7,4 ms | 0,3 ms | 1,1 ms |
| Welt 1 Level 6, Raum 2 | 3,4 ms | 3,0 ms | 0,2 ms | 0,7 ms |
| Welt 1 Level 6, Raum 3 | 7,5 ms | 11,0 ms | 0,4 ms | 0,7 ms |
| w02_03_01 | 13,7 ms | 16,7 ms | 2,1 ms | 1,2 ms |
| w02_03_02 | 14,1 ms | 18,7 ms | 0,1 ms | 1,0 ms |
| w02_03_03 | 16,7 ms | 19,4 ms | 0,2 ms | 0,5 ms |
| **w03_12_03** | **22,4 ms** | **10,1 ms** | **19,6 ms** | **2,0 ms** |

Die Planung braucht jetzt nie mehr als 2,0 ms je Bild. Messbar besser wird es nur in w03_12_03, dem einzigen der
Räume mit teurem Bogen: Dort sinkt das längste Bild von 22,4 auf 10,1 ms. In den anderen Räumen kostete die Planung
schon vorher kaum etwas. Dort schwankt das längste Bild schon zwischen zwei Läufen desselben Stands um 3 bis 5 ms
(w02_03_03 nachher 19,4 und 13,9). Die höheren Werte nachher lassen sich darum nicht dem Umbau zuschreiben. Im
Fenster liegt hier jedes Bild ohnehin bei 20 bis 21 ms, darin geht der Unterschied fast unter. Tabellen: `d/messung.md`.

## Wo die alten Kritzel-Bilder noch vorkommen (nur gemeldet)

| Wo | Bild |
|---|---|
| Weltkarte (Übersicht der Welten), ganzer Hintergrund | Karopapier mit blauen Kritzeln (`textures/worlds/w1_1_hinten.jpg`) |
| Weltkarte und Weltenwahl, Bild von Welt 1 | Notizbuch mit blauem Stern und Spirale (`textures/map/welt_1.png`) |
| Menü (Einstellungen, Skins, Notizen, Bildfolgen) | Linienpapier mit schwarzen Klecksen, ohne blaue Kritzel |

Titelbilder (9) und Erklärkarten (65) habe ich einzeln angesehen: Keines zeigt das blaue Gekritzel. Liste:
`alte_kritzel_bilder.md`.

## Teile

| Teil | Stand |
|---|---|
| A Raum-Hintergrund | fertig |
| B Levelauswahl auf Heftseiten | fertig, Prüfung im Code und Test auf drei Seitenverhältnissen |
| C Musik ersetzen | fertig, Naht gemessen |
| D Bögen vorplanen | fertig, Messung vorher und nachher |

## Spieltest-Liste

1. **Raum in Welt 1:** Gefällt dir die Wasserfarbe? Siehst du Wände, Inky, Echos und den Radiergummi gut?
2. **Blässe und Tod in Welt 1:** Wirkt das Verblassen auf dem neuen Grund noch?
3. **Abschluss von Welt 1 (w01_12):** Die Silhouette des Tintenfressers ist weg. Fehlt sie dir?
4. **Halbe Zeichnungen:** Passen die Bleistiftskizzen unten im Raum zum neuen Grund?
5. **Levelauswahl Welt 1:** Liegt jeder Klecks schön auf seiner Seite? Gefällt dir die Größe der Seiten?
6. **Scrollen durch Welt 1:** Läuft es auf dem Handy flüssig? Siehst du eine Naht im Untergrund?
7. **Weltkarte und Weltenwahl:** Dort ist noch das alte Notizbuch. Stört das jetzt?
8. **Schleife der Musik:** Bleib auf dem letzten Bild einer Folge stehen. Hörst du noch, wo das Stück von vorn beginnt?
9. **Sofort werfen:** Wirf gleich, wenn ein Raum aufgeht (etwa w03_12_03). Ruckelt es oder springt der Bogen?
10. **Werfen im Spiel:** Ruckelt es auf dem Handy noch irgendwo beim Loslassen?

Dieselbe Liste steht in `docs/SPIELTEST.md`.

## Tests

| Prüfung | Ergebnis |
|---|---|
| Parität Solver ↔ Spiel | grün |
| Regelfälle | 822, 0 Fehler |
| verify_all / `--parked` | 205 Räume, 3 Testräume, 29 Negativfälle / 89, 0 Fehler |
| check_rooms | 0 Fehler, 8 Warnungen (wie T8) |
| export_solutions | `solutions.json` unverändert |
| replay_all / parked_replay | 205 / 89, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4316 Aktionen, 0 Fehler (auch nach der Änderung am Warten) |
| Godot-Testreihe ohne Fenster | 46 Tests, alle grün (siehe unten) |
| neu: `w1_karte_view_test` | 81 OK, ohne und mit Fenster |
| neu: `w1_bogen_vorplan_test` | 27 OK, ohne und mit Fenster |
| im Fenster: t8_bogen 39, t8_musik 128, t7_geschichte 89, safe_area, skin_check | grün |
| nach der Änderung am Warten: sound, pinsel_view je 4×, echo_anim, frosch_echo, t7_ablauf, facing, flow, death, room_flow, w1_bogen_vorplan, t8_bogen | grün |
| Vergleich mit `c938fa1` für `game/levels`, `tools/solver`, Regeln, `solutions.json`, `story.json` | leer |
| dein Spielstand | unverändert (2567 Bytes, 14.12. 14:03:06, gleiche Prüfsumme) |

**Auffälligkeiten in der Testreihe:**
- `sound_test` und `pinsel_view_test` stürzten im ersten Lauf beim Beenden ab, nach allen OK-Zeilen. Die Ursache war
  ein Bild, das noch im Hintergrund gelesen wurde und auf das niemand wartete. Behoben (siehe Teil D). Danach in je
  4 Läufen ohne Absturz.
- `s2_bild_stern_view_test` meldet selten einen Fehler beim Vergleich zweier Listen des Schlussbilds: auf dem neuen
  Stand 2 von 19 Läufen, auf T8 0 von 16. Der Teil des Tests öffnet keinen Raum. Er benutzt nur Spielstand und
  Schlussbild, und daran hat W1 nichts geändert. In den 14 letzten Läufen trat er nicht mehr auf. Ich halte es für
  ein Zeitproblem im Test, die Ursache habe ich aber nicht gefunden.

## Nicht geprüft

- Nichts auf einem echten Handy: weder Aussehen, Scrollen, Speicher noch die 2 ms je Bild.
- Ob man die 2 px am Anfang eines Wurfs sieht.
- Ob die Wasserfarbe auf dem Handy Streifen zeigt (die Bilder sind verlustbehaftet gespeichert, aber nicht als
  Handy-Format komprimiert).

## Wer was gemacht hat

| Wer | Was |
|---|---|
| darstellung, Strang K | Teil A und B, Test `w1_karte_view_test`, Bilder, Liste der alten Bilder |
| darstellung, Strang D | Teil C und D, Test `w1_bogen_vorplan_test`, Messungen |
| test-laeufer | volle Testreihe, Vergleich mit T8, Spielstand |
| Haupt-Agent | Aufträge, Abnahme der Stränge, Zusammenführen, Warten auf Hintergrund-Lesen, Prüfung Titel- und Kartenbilder, Nachprüfung der Testfehler, Entscheidungen, Bericht, APK |

## APK

`build/w1.apk` (Debug, nicht installiert): 117 793 399 Bytes, 2,3 MB mehr als T8 (115 489 904). Dazu kommen die
längeren Stücke (+1,5 MB) und die Seiten (0,75 MB). SHA-256 `f715b73dc1f1ffd2c5fdcfdb1b94d93644952d3f7a3f5de72faebd7d52c9a522`.
Geprüft: 205 Räume, keine geparkten, neuer Raum-Grund, Untergrund, sechs Seiten und die sechs neuen Stücke drin, die alten
Ebenen von Welt 1 (Mitte, Vorne, Boss) nicht mehr. Kein Spielstand, kein Schlüssel, keine Exporteinstellungen.
