# Bericht Lauf N19: Bildfolgen flüssig und durchgehend

Aufgesetzt auf N18b (`54aa11d9`). Commit dieses Laufs: `b0001cd2`, dazu `9b0b4e09` für den Origami-Wurf.

## Kurz

- **Die Bildfolgen laufen jetzt von selbst durch.** Ist ein Film zu Ende, beginnt sofort der nächste und blendet in 0,5 s ein.
  Nach dem letzten geht es ohne Tippen dorthin, wohin die Folge auch bisher führte.
- **Jedes Filmbild steht gleich lang.** In den Folgen nach Welt 1 bis 3 sind jetzt 100 % der Filmbilder gleichmäßig (vorher 96 bis 98 %), kein Bild fällt mehr
  aus. Auch die Hänger im Abspann, wenn ein Text erscheint, sind weg.
- **Harte Schnitte auf hohen Schirmen sind behoben**, ebenso das Durchschimmern des Rands beim Blenden.
- **Freischaltungen und Spielstand sind gleich geblieben**, verglichen für alle sechs Folgen.
- **Origami-Wurf:** Das Papierdreieck ist weg, die Spritzer sind Lila und Blau. Die Zeiten sind gleich.
- **Offen:** Auf einem echten iPhone ist nichts geprüft. Nach meiner Rechnung reicht seine Leistung.

## Ursachen des Ruckelns

1. **Der Bildtakt zitterte.** Godot zählt die gemessenen Bildabstände zusammen und zeigt ein Filmbild, sobald die Summe die Zeit
   erreicht. Bei 30 Bildern/s auf 60 Hz liegt diese Grenze genau auf dem Takt der Anzeige. Winzige Schwankungen machen aus
   „jedes Bild zweimal“ ein „einmal, dreimal“.
2. **Jeder Einmal-Film endete mit einem Hänger.** Sein letztes Bild wurde von der Grafikkarte zurückgelesen und neu angelegt.
3. **Der nächste Film wurde erst im Wechsel geöffnet.** Datei öffnen und erstes Bild dekodieren fielen mitten in die Blende.
4. **Titel und Abspann sprangen im Film**, wenn Bild und Musik um 0,06 bzw. 0,10 s auseinanderliefen. Jeder Sprung sucht im Film
   und kostet Zeit.
5. **Im Abspann blieb der Film stehen, wenn ein Text erschien**, bis zu 180 ms. Godot rastert jedes Zeichen erst beim ersten
   Zeichnen, und der weiche Schein besteht aus sechs breiten Hüllen je Zeichen.
6. **Unter der Folge wurde weitergezeichnet**, die ganze Weltkarte oder der ganze Raum, obwohl nichts davon zu sehen ist.

## Ablauf je Folge

| Folge | vorher | nachher | danach |
|---|---|---|---|
| Intro (4 Filme) | nach jedem Film warten auf Tipp | läuft durch, 40 s | Weltkarte |
| Nach Welt 1 (3) | ebenso, Schleifen liefen endlos | läuft durch, 24 s | Weltenübersicht |
| Nach Welt 2 (3) | ebenso | läuft durch, 24 s | Weltenübersicht |
| Nach Welt 3 (3) | ebenso | läuft durch, 24 s | Skin-Frage (Frosch), dann Weltenübersicht |
| Nach Welt 4 (3) | ebenso | läuft durch, 33 s | Skin-Frage (Erstes Licht), dann Weltenübersicht |
| Finale (4) | ebenso | läuft durch, 38 s | Abspann, dann Weltenübersicht |
| Titel | Vorspann, dann Schleife bis zum Tipp | gleich | gleich |
| Abspann | ein Film, endet selbst | gleich | gleich |

Der Titel wartet weiter auf „berühre das Blatt“, das ist seine Aufgabe. Die Skin-Frage bleibt ebenfalls stehen, bis sie beantwortet ist.

### Haltezeiten

- **Zwischen zwei Filmen: keine.** Der neue Film beginnt genau, wenn der alte zu Ende ist. Deshalb sitzen auch die Musikeinsätze.
  Unter der Blende steht 0,5 s lang das letzte Bild des alten Films, während der neue schon läuft und darüber einblendet.
- **Nach einem Tipp in einem Einmal-Film: 0,7 s** auf dem Endbild, dann geht es weiter. So sieht man das Ende auch, wenn man abkürzt.
- **„Bewegung reduzieren“:** Statt der Filme stehen Bilder, jedes so lange wie in `story.json` angegeben (8 bis 15 s).
- **Galerie in den Notizen:** Ein einzelnes Bild bleibt wie bisher, bis man tippt.

### Tippen

Ein Tipp springt in einem Einmal-Film ans Ende, sonst zum nächsten Film. In der ersten Sekunde eines Films und direkt nach einem
Tipp passiert nichts. Geprüft: Tippen mittendrin, 25 Tipps pro Sekunde durchgehend, ein Tipp genau am Filmende, „Überspringen“ mitten
in der Blende. Nie wurde ein Film ausgelassen, nie endete eine Folge doppelt.

## Messung in Echtzeit

PC mit 60-Hz-Schirm, V-Sync an, Fenster, kein Movie Maker. „Gleichmäßig“ heißt: Das Filmbild stand genau zwei Bilder der Anzeige
(Abspann mit 24 Bildern/s: zwei oder drei).

| Folge | gleichmäßig vorher | nachher | ausgelassen vorher | nachher | längster Stillstand am Wechsel vorher | nachher | längstes Bild vorher | nachher |
|---|---|---|---|---|---|---|---|---|
| Intro | 98,7 % | **99,8 %** | 6 | 0 | 80 ms | 47 ms | 58 ms | 33 ms |
| Nach Welt 1 | 98,2 % | **100,0 %** | 4 | 0 | 50 ms | 43 ms | 55 ms | 33 ms |
| Nach Welt 2 | 96,3 % | **100,0 %** | 7 | 0 | 60 ms | 45 ms | 35 ms | 40 ms |
| Nach Welt 3 | 97,0 % | **100,0 %** | 5 | 0 | 60 ms | 40 ms | 33 ms | 31 ms |
| Nach Welt 4 | 97,7 % | **98,7 %** | 48 | 46 | 61 ms | 43 ms | 50 ms | 33 ms |
| Finale | 98,5 % | **99,7 %** | 5 | 2 | 67 ms | 69 ms | 51 ms | 44 ms |
| Titel | 97,7 % | **98,4 %** | 29 | 25 | siehe unten | siehe unten | 32 ms | 44 ms |
| Abspann | 98,3 % | **98,6 %** | 65 | 59 | kein Wechsel | kein Wechsel | 114 ms | 59 ms |

- **„Ausgelassen“ sind nachher fast nur Bilder, die im Film selbst doppelt sind:** nach Welt 4 46, Finale 2, Titel 35, Abspann 63.
  Die sehen gleich aus wie das Bild davor, deshalb zählt die Messung sie als Stillstand. In der Dunkelheit nach Welt 4 zum Beispiel
  steht der Film wirklich. Kein Fehler und nicht neu.
- **Wechsel:** Der längste Stillstand sinkt von 50 bis 80 auf 40 bis 47 ms, 33 ms sind normal. Beim Finale bleiben 69 ms, dort liegen
  ein Bild vom PC-Ausreißer und zwei doppelte Bilder am Anfang des letzten Films. Vorher schaltete das Messskript am Filmende sofort
  weiter. Im Spiel wartete die Folge dort auf einen Tipp, der alte Stand ist hier also eher zu gut dargestellt.
- **Titel:** Vor der Schleife ruht der Vorspann 0,27 s lang, weil seine letzten Bilder doppelt sind. Danach lief die Schleife vorher
  unruhig an, jetzt gleichmäßig.
- **Abspann:** Vorher stand das Bild bei acht Texten bis zu 114 ms, in einer zweiten Messung bis 184 ms. Jetzt ist das längste Bild 59 ms,
  einmal ganz am Anfang.
- **„Längstes Bild“** schwankt auf dem PC auch ohne unser Zutun, weil Windows andere Fenster mitzeichnet. Werte bis etwa 40 ms sind
  nicht aussagekräftig.

Diagramme je Folge und alle Rohdaten liegen in der Abgabe unter `messung/`.

![Nach Welt 2, vorher und nachher](../screenshots/n19/messung_welt2.png)

### 120 Hz und Projekteinstellungen

- **Einstellungen im Projekt:** V-Sync an (Standard), kein `max_fps`, `physics_ticks` 60 (Standard). Nichts davon habe ich geändert.
- **iPhones mit ProMotion laufen mit 120 Hz**, weil Godot das von sich aus freigibt. 30 Bilder/s gehen dort glatt auf: jedes Filmbild
  steht vier Bilder der Anzeige. Der neue Takt rechnet mit der Rate, die das Gerät meldet.
- **Warum kein `max_fps` von 60:** Auf iOS wartet Godot dafür im Rückruf der Anzeige und bringt den Takt damit selbst durcheinander.
- **Nachgerechnet** im Test für 60, 59,94, 120 und 144 Hz mit zitternden Bildabständen: Jedes Filmbild steht gleich lang.
- **In Echtzeit bei 144 Hz** (Folge nach Welt 2): 99,9 % statt 97,9 % gleichmäßig, ausgelassen 0 statt 4. 144 geht durch 30 nicht auf, dort sind 4 und 5 das Beste. Einen
  120-Hz-Schirm habe ich nicht.

### Rechenzeit und Hochrechnung fürs iPhone

Zeit auf einem Kern, je Filmbild. „Ohne Beschleunigung“ ist wichtig, weil der Dekoder in Godot nur auf PC-Prozessoren eigene
Beschleunigung hat, auf dem iPhone nicht. Dafür habe ich genau diesen Dekoder ohne sie übersetzt und auf dem PC laufen lassen.

| Film | Größe | im Spiel (PC) | Dekoder ohne Beschleunigung (PC) | 95 % darunter |
|---|---|---|---|---|
| Intro 1 | 900 x 1560 | 2,5 ms | 2,7 ms | 4,4 ms |
| Welt 4, Bild 1 | 900 x 1560 | 2,7 ms | 2,8 ms | 4,1 ms |
| Welt 4, Bild 2 | 640 x 1110 | 1,1 ms | 1,3 ms | 2,2 ms |
| Finale 4 | 900 x 1560 | 2,0 ms | 2,7 ms | 4,2 ms |

PC: Ryzen 7 8845HS. **Annahme:** Ein iPhone-Kern ist hier gleich schnell bis 2,5-mal so langsam. Das ergibt etwa 3 bis 7 ms je Filmbild
und in der Blende mit zwei laufenden Filmen 6 bis 14 ms. Zeit sind 33 ms je Filmbild und 16,7 ms je Bild der Anzeige bei 60 Hz.
**Das Dekodieren ist demnach nicht die Ursache, die Filme müssen dafür nicht kleiner werden.** Auf 120 Hz (8,3 ms) kann in der Blende
auf einem älteren Gerät ein Bild der Anzeige ausfallen. Das ist eine Rechnung, keine Messung am iPhone.

## Was geändert ist

| Datei | Was |
|---|---|
| `game/scripts/ui/film_takt.gd` (neu) | Klasse `FilmTakt`: rundet jeden Bildabstand auf ganze Bilder der Anzeige und führt den Film sanft über sein Tempo nach, statt zu springen |
| `game/scripts/ui/story_sequence.gd` | `_process` (automatisch weiter), `_prepare_next` und `Slot.open` (nächster Film fertig dekodiert und angehalten), `_verdecken` (Karte oder Raum darunter wird nicht gezeichnet), `Slot._on_finished` (kein Rücklesen mehr), `_feather_shader` und `_rim_shader` (Blende) |
| `game/scripts/ui/title_screen.gd` | `_track`, `_takt_schleife`: Takt statt Sprünge |
| `game/scripts/ui/abspann_film.gd` | `_track`: Takt statt Sprünge; `_vorrat_planen`, `_vorrat_schritt`: Schrift und Schein werden vorab gerastert, je Bild ein paar Zeichen |
| `game/textures/geschichte/welt4/02_randfilm.webp`, `finale/04_randfilm.webp` (neu) | Der weiche Rand auf hohen Schirmen folgt hier dem Film. Vorher blieb in der Dunkelheit nach Welt 4 ein heller Rand stehen |
| `game/data/story.json` | nur `finale`, letztes Bild: Dauer 14 auf 12 s, so lang ist der Film |
| `game/scripts/ui/skins/origami_fx.gd` | Papierdreieck beim Wurf entfernt |
| `game/scripts/puzzle/level_fx.gd`, `game/scripts/universally/skins.gd`, `game/shaders/origami_spritzer.gdshader` (neu) | Wurf-Spritzer aus Papier, nur bei Gefaltete Hoffnung |

Kein Film ist neu kodiert, keine Musik geändert.

**Die harten Schnitte** kamen vom Shader für den weichen Bildrand: Er las das Bild neu und überging dabei die Deckkraft. Er rechnet sie
jetzt ein. **Das Durchschimmern** kam vom Rand unter dem Bild, er deckt jetzt nur noch dort, wo das Bild offen ist.

## Origami-Wurf (Nachtrag aus N18b)

![Origami-Wurf vorher und nachher](../screenshots/n19/origami_wurf_vorher_nachher.png)

- Das Papierdreieck aus N14 ist beim Wurf weg. Die kleinen Dreiecke beim Gehen und das kurze Zusammenklappen von Inky bleiben.
- Die Spritzer haben dieselbe Form und dieselben Bilder, gefüllt mit den acht Papierfarben des Tropfens.
- **Zeiten vorher und nachher gleich** (Bilder bei 60/s ab Befehl): Geschoss 20 bis 33, Echo 34, Ruhe 29. Auch das Einsaugen ist gleich.
- Die Spritzer beim Landen und beim Tod sind weiter dunkel, sie waren nicht Teil des Auftrags.

## Prüfung

**Ablauf und Spielstand.** Jede Folge lief an ihrem echten Ort bis zum Ende, einmal auf dem Paket vor dem Lauf und einmal danach.
Ziel und gespeicherter Spielstand sind bei allen sechs gleich (bis zu 375 Einträge verglichen). Nötige Tipps: vorher 3 oder 4 je Folge,
nachher 0.

**Wechsel im Bild.** Kontaktbögen aller Übergänge, 10 Bilder vorher und 20 nachher, im Seitenverhältnis des iPhones (393 x 852, wie
1179 x 2556) und in 9:16. Alle Übergänge zwischen Filmen habe ich angesehen: weiche Blende, kein Sprung, nichts schimmert durch.

![Nach Welt 4, Bild 2 auf 3, iPhone-Format](../screenshots/n19/wechsel_iphone_welt4.jpg)

![Finale, Bild 3 auf 4, 9:16](../screenshots/n19/wechsel_9zu16_finale.jpg)

**Teststufe 1:** 18 Tests und der Ladetest auf dem Paket, 525 s in vier Bahnen, dazu Wiederholungen. 16 sind grün, darunter der
Start-Rauchtest und der neue `n19_view_test` (22 Prüfungen: Ablauf, Tippen, Überspringen, Galerie, App-Pause, Bildtakt). Drei sind rot,
keiner davon wegen dieses Laufs:

| Test | rot | Grund |
|---|---|---|
| `t7_geschichte_view_test` | 1 und ein Skriptfehler | erwartet noch 11 alte Skin-Namen, wie vor dem Lauf |
| `szenen_view_test` | 2 | Farbe des Tintenfressers, wie vor dem Lauf |
| `sound_test` | 1 | schwankende Zeitmessung: 75 bis 82 ms, verlangt sind 80. Auf dem Stand vor dem Lauf schwankt sie ebenso (77 bis 85 ms, zwei von drei Läufen rot) |

**Angepasste Tests**, weil sich der Ablauf wie verlangt geändert hat: `t7_geschichte_view_test` (kein Halt am Filmende mehr, nächster Film
ist vorbereitet, Finale 12 s), `n13_a_view_test` (Film hält auf seinem eigenen letzten Bild), `t8_musik_view_test` (12 s),
`n14_b_view_test` (kein Papierdreieck beim Wurf).

**Diff-Wächter** `git diff --stat e72115af -- game/levels/rooms tools/solver tools/dev/solutions.json`: leer.

**Paket (iOS-Vorgaben):** 60,04 MB, 0,08 MB mehr als N18b. Alles lädt ohne Fehler. APK, AAB und IPA habe ich nicht gebaut.

**Nicht geprüft:** ein echtes iPhone, ein 120-Hz-Schirm und die Musik mit dem Ohr. An Musik und Einsätzen ist nichts geändert, der
Musiktest ist grün.

## Empfehlungen, nicht umgesetzt

1. **Godot 4.6.2:** In 4.6.1 kommen Pause und Rückkehr der App auf iOS womöglich nicht im Spiel an, 4.6.2 soll das beheben. Dann
   hielte auch ein Film sicher an, wenn die App in den Hintergrund geht. Das wäre ein eigener Lauf.
2. **Kleinere Filme:** nach der Messung nicht nötig. Erst überlegen, wenn es am iPhone noch ruckelt, und dann nur mit deiner Freigabe.
3. **Nach Welt 4, Bild 2** ist mit 640 x 1110 der einzige kleinere Film der Folgen und wirkt etwas weicher. Das ist seit N16 so.

## Spieltest-Liste für das iPhone

1. Intro ansehen, ohne zu tippen: Es läuft durch bis zur Weltkarte, ohne Pause zwischen den Filmen.
2. Dabei auf langsame Kamerafahrten achten: gleichmäßig oder ruckelt es noch? Bitte das iPhone-Modell dazuschreiben.
3. Folge nach Welt 4: Wolke, Dunkelheit, Morgenrot. Der Rand oben und unten soll mit dunkel werden.
4. Übergänge auf dem hohen Schirm: weich, kein harter Schnitt.
5. Mitten im Film tippen: kurz das Endbild, dann von selbst weiter.
6. Schnell oft tippen: kein Film wird ausgelassen.
7. „Überspringen“ während einer Blende.
8. Finale bis zum Abspann: Musik ohne Knacken, danach die Weltenübersicht.
9. App während eines Films in den Hintergrund legen und zurückkommen.
10. Skin Gefaltete Hoffnung: Echo werfen. Kein Dreieck, Spritzer in Lila und Blau.
