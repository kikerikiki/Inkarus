# Bericht Lauf N15: letzter großer Lauf vor dem Release

Aufgesetzt auf N14 (`9299ef6e`). Teil A bis D und F in Teststufe 1, Teil E mit Solver-Lauf und Teststufe 2 für Welt 5.
`solver.py` und `puzzle_rules.gd` sind unberührt.

## Kurz

- Alle Teile sind gebaut. Zwei Abweichungen hast du während des Laufs entschieden: Die Acryl-Filme bleiben in voller
  Größe, und Bild 2 der Folge nach Welt 4 bleibt der alte 15-s-Film.
- **Größe:** APK 113 898 146 Byte, +33,3 MB gegenüber N14 (80 552 076). Erlaubt waren +10 MB, durch deine
  Entscheidung aufgehoben. AAB 113 488 382 Byte, Download je Gerät rund 112 MB.
- Das Probe-AAB ist mit `bundletool` geprüft. **Es ist mit einem Wegwerf-Schlüssel signiert und nicht zum Hochladen.**
- Auf einem echten Handy ist nichts geprüft. Der iPhone-Ablauf ist nur bis zum Xcode-Projekt geprüft (kein Mac).

## VOR DEM ERSTEN HOCHLADEN

1. **PAKET-KENNUNG FESTLEGEN. DANACH LÄSST SIE SICH NIE MEHR ÄNDERN.** Android heißt `dev.kiki.inkarus`, iOS
   `at.kiki.inkarus`. Beides sind keine Godot-Platzhalter, deshalb ist nichts geändert. Soll beides gleich heißen,
   muss das vorher passieren (iOS: auch `BUNDLE_ID` in `codemagic.yaml`; Android: auch `AUTHORITY` in
   `playtest_notes.gd`).
2. **Schrift ohne Lizenz:** `company.ttf` („Stone-Age-DE“, Dave Bastian 1999, „all rights reserved“) steckt über
   `game_theme.tres` in der App. Vor dem Store ersetzen oder klären. Ich habe nicht geprüft, ob sie irgendwo sichtbar
   benutzt wird.
3. **Schriften, die im Lizenzblatt fehlen:** Quicksand (die Hauptschrift), Lilita One, Monaspace (alle OFL) und Chewy
   (Apache 2.0). Der Auftrag nennt sie nicht, die Lizenztexte lagen nicht bei. Für die Addons `coldrock-theme`,
   `coldrock-toolbox` und `lib-shaders` gibt es im Repo keine Lizenzdatei.
4. **E-Mail-Adresse** in `docs/release/datenschutz.md` (deutsch und englisch) ist noch ein Platzhalter. Beide Stores
   wollen die Erklärung unter einer öffentlichen Internetadresse.
5. **Offene Antworten** in `docs/release/store_angaben.md`: Zielgruppe bei Google, Altersstufe bei Apple, Händlerstatus
   in der EU. Der Wortlaut der Fragebögen ist dort aus dem Gedächtnis notiert.

## Teil A

| Punkt | Stand | Anmerkung |
|---|---|---|
| A1 Bildrand | gemacht | siehe Liste unten |
| A2 Bambus | gemacht | Die gezeichnete Höhe stimmte schon vorher in allen 236 geprüften Ständen; ein falsches Bild ließ sich nicht nachstellen. Es fehlte ein Zeichen, dass er noch wächst. Das ist jetzt die blasse Knospe. Steht Inky auf der Spitze, wächst er nicht, und die Knospe ist weg |
| A3 Inky auf der Ranke | gemacht | Figuren und Echos 30,7 px tiefer; Ring mit Saum `#3a3a4a`, halbe Deckkraft. Die Tippfläche der Figur wandert mit |
| A4 Vögel | gemacht | Gewählt: über dem Titelfeld gezeichnet, Bahn unverändert. „Welten“ bleibt antippbar |
| A5 loser Sand Welt 3 | gemacht | Bild `welt2/sand.png`. Der gefüllte Sand ist in Welt 3 nicht umgefärbt, sondern zeigt das Bild aus Welt 2; der lose macht es genauso |
| A6 Koi | gemacht | Oberkante 4,0 px unter der Linie. Das Becken ist nur eine Zelle tief, deshalb ist der Koi 40 % kleiner als in N14 (Faktor 0,9 statt 1,5). Zwischen Inky und dem Fisch ist eine kleine Lücke |
| A7 Origami-Echo | gemacht | gemessene Sättigung 0,71 |
| A8 Erklärkarten | gemacht | „Koi“ und „offenes Blatt“. Die zweite Karte erscheint im Raum nicht von selbst, nur in den Notizen |
| A9 Wechseln oder Behalten | gemacht | „Alter Gefährte“ (nach Welt 3) und „Erstes Licht“ (nach Welt 4) fragen direkt nach der Bildfolge |
| A10 Lizenzblatt | gemacht | Godot, Caveat Brush, Reenie Beanie, dann 99 Bibliotheken und 19 Lizenztexte |

### A1: Räume, die vorher angeschnitten oder verdeckt waren

Geprüft sind alle 207 Räume. Streng genommen ragte keine Zelle aus dem Bild: Die Ausgänge klebten mit 0 px am Rand.

- **Ohne Rand, in beiden Formaten (36):** `w02_03_03`, `w02_04_02`, `w02_05_03`, `w02_08_02`, `w02_10_01`, `w02_10_02`,
  `w02_10_03`, `w02_11_03`, `w03_01_02`, `w03_02_02`, `w03_03_02`, `w03_03_03`, `w03_05_02`, `w03_05_03`, `w03_06_01`,
  `w03_06_03`, `w03_10_02`, `w03_12_05`, `w04_01_01`, `w04_03_02`, `w04_05_03`, `w04_06_03`, `w04_07_03`, `w04_08_02`,
  `w04_08_03`, `w04_09_02`, `w04_09_03`, `w04_10_02`, `w04_12_01`, `w04_12_03`, `w04_13_02`, `w05_07_03`, `w05_09_02`,
  `w05_12_05`, `w05_13_01`, `w05_13_04`
- **Unter der Kopfkarte, nur 9:16:** `w05_12_05` (108 px, dazu 25 px hinter den Knöpfen), `w02_02_02`, `w04_06_02`,
  `w05_10_03` (je 6 px)
- **Unter dem Tipp beim ersten Betreten, nur 9:16:** `w02_02_02`, `w02_12_03`, `w03_10_01`, `w03_12_04`, `w03_13_01`,
  `w04_03_01`

Nachher: 0 angeschnitten, 0 ohne Rand, 0 verdeckt, in beiden Formaten, geprüft auf dem Export-Paket des Gesamtstands mit
dem neuen `w05_13_04` (`tools/dev/n15_r_view_test.gd`).

Maßstab: 37 Räume sind bei 9:16 kleiner (9:19,5: 36), die meisten um 3,3 %, `w02_02_02` um 6,3 %, `w05_12_05` um 12,7 %.
Räume mit Wand in beiden Randspalten füllen weiter die volle Breite, nur Wand berührt dort den Bildrand.

## Teil B

Nach `w05_12` malen sich Stufe 12 und 13 in einem Übergang (1,58 s), danach f = 1. `w05_13` bringt nur Knoten und
Siegel. Alte Spielstände mit geschafftem `w05_12` zeigen sofort das fertige Bild.

**Zeitpunkt:** Nach `w05_12` kommen zuerst Bildfolge, Abspann und Weltkarte. Der Übergang läuft deshalb, wenn man Welt 5
danach zum ersten Mal öffnet.

## Teil C: „Lösung zeigen“

| Raum | Züge (davon Wurf/Einsaugen) | vorher | nachher |
|---|---|---|---|
| `w01_01_02` | 4 (1) | 2,92 s | 5,52 s |
| `w05_12_05` | 11 (2) | 4,32 s | 11,45 s |
| `w05_12_02` | 16 (6) | 6,77 s | 16,97 s |

1 s Ruhe, normales Tempo, 0,6 s nach jedem Zug, 0,4 s mit Ring vor Wurf und Einsaugen, Tippen bricht sofort ab. Ein Zug
ist jeder einzelne Schritt.

**Andere Stellen, an denen das Spiel Züge vorspielt:** keine. Der Probe-Klecks (`w01_05_01`, `w01_06_01`, `w02_01_01`),
die Tipp-Geste, stumme Szenen, Inkys Abgang und der Weg auf der Karte zeigen keine Züge und sind unverändert.

## Teil D

- **18 der 19 Bilder** sind byte-gleich eingebaut. **`welt4/02` bleibt der bisherige 15-s-Film** (deine Entscheidung):
  Geliefert war die ältere 8-s-Fassung ohne Dunkelheit und Morgenrot. Bis zu einer neuen Lieferung ist dieses Bild
  nicht im Acryl-Stil, ebenso `finale/04`.
- **Größe:** Die alten Filme waren seit N6 auf 640×1110 verkleinert, die neuen sind 900×1560. Daher +33 MB statt der
  erwarteten 6.
- **Musik Welt 4** läuft in allen 13 Leveln, in der Levelauswahl und in `w05_13_04`. Lautheit -19,6 LUFS gegen -19,1 in
  Welt 1; Naht ohne Sprung (0,0032). Der letzte Raum `w04_12_05` bleibt gewollt still.

Naht der Schleifen (letztes gegen erstes Bild, 0 bis 255; in Klammern der größte Wert zweier Nachbarbilder):

| Schleife | Mittel / größter Wert | Nachbarbilder |
|---|---|---|
| intro/04 | 2,30 / 66 | (2,11 / 95) |
| welt1/01 | 2,67 / 63 | (2,54 / 120) |
| welt1/02 | 2,73 / 114 | (2,58 / 151) |
| welt2/01 | 3,42 / 142 | (3,22 / 189) |
| welt2/02 | 2,36 / 81 | (2,20 / 113) |
| welt2/03 | 2,31 / 86 | (2,35 / 163) |
| welt3/01 | 2,20 / 120 | (2,07 / 148) |
| welt3/02 | 4,94 / 98 | (4,87 / 107) |
| welt3/03 | 3,06 / 71 | (3,01 / 98) |
| welt4/01 | 1,76 / 52 | (1,58 / 70) |
| finale/01 | 2,31 / 142 | (2,21 / 170) |
| finale/02 | 2,30 / 133 | (2,30 / 156) |

Keine Naht springt stärker als zwei gewöhnliche Nachbarbilder.

## Teil E

**E1:** `check_rooms.py` kennt für Welt 5 fünf Bonusräume und 43 Räume. `check_rooms`: 207 Räume, 0 Fehler, 8 Warnungen.

**E2: `w05_13_04`**, freigegeben von einem unabhängigen Raum-Prüfer.

```
##....#.d#
##....#.##
##....#.##
##....#.##
##....#.E#
##......##
##.....o##
#Soo..####
##...v####
##########
```

| | vorher | nachher |
|---|---|---|
| noch lösbar nach einem falschen Zug | 0 von 31 | 16 von 20 |
| spätester möglicher Sieg | Zug 10 | Zug 20 |
| Tinte / Par | 2 / 2 | 3 / 2 |
| Größe | 10×8 | 10×10 |

- **Geändert:** Weg zurück auf den trockenen Sims, tieferer Schacht, langsamere Finsternis (`dark 4`), eine Tinte mehr,
  drei Wurfringe. Verzeihender machen ihn vor allem Rückweg und Schacht.
- **Idee gleich:** Regen, Löschblatt, Schieben und die Finsternis als Dach sind weiter nötig. Ohne die Ringe ließe sich
  das Schieben umgehen.
- **Bleibt endgültig:** vier Fehler kurz vor dem Löschblatt; Inky zerfließt dann nach höchstens zwei Zügen, es gibt nach
  einem einzelnen Fehler also keine lange stille Sackgasse.
- **Keine Falle mehr** (Kopfzeile `trap` entfernt), weil ein endgültiger erster Fehler dem Auftrag widerspricht.
- Ringe gibt es sonst nur in Welt 1. Für Welt 4 fehlt ein gemaltes Ringbild, zu sehen ist der gestrichelte blaue Ring.

Solver-Ausgabe:

```
w05_13_04: loesbar  par=2 (Header 2)  ink=3  kuerzeste Loesung=9 Aktionen  Minimalloesungen=1  ohne Echos loesbar=False
```

Lösung `T3,7 R R R R R T7,6 R R`. `verify_all`: 207 Räume, 0 Fehler. `replay_all` im Spiel: 207 Räume, 0 Fehler.

## Teil F

**F1:** Version 1.0.0, Build 1 (Android und iOS).

**F2:**

| | N14 | APK N15 | AAB N15 |
|---|---|---|---|
| Berechtigungen | `VIBRATE` | `VIBRATE` | `VIBRATE` |
| Mindest-/Ziel-SDK | 24 / 35 | 24 / 35 | 24 / 36 |

- `INTERNET` war schon vorher aus. `VIBRATE` bleibt für die Haptik (`sound_bank.gd`, in den Einstellungen abschaltbar).
- Die APK bleibt auf Ziel-SDK 35, weil der Wert im fertigen Engine-Paket steckt. Für Google Play zählt das AAB.
- 24 ist das Minimum von Godot 4.6.1.
- `bundletool`: gültig, Download 112,1 bis 112,2 MB (Android 8, 13, 16), 16-KB-Seiten in Ordnung.
- Das AAB startete im Emulator (Android 16) bis zum Titel, gebaut vor dem Zusammenführen.
- **Engine ohne Swappy** (Googles Bildtakt-Hilfe), wie seit N6: Die Bildrate kann auf echten Geräten eher ruckeln.
- Godot reicht das Passwort während des Baus auf der Gradle-Befehlszeile weiter; es ist so lange in der Prozessliste
  des Rechners sichtbar, aber in keinem Protokoll.

So baust du das AAB zum Hochladen (einmal Schlüssel anlegen und sichern, dann bauen und prüfen):

```
powershell -ExecutionPolicy Bypass -File tools\release\upload_key_erstellen.ps1
powershell -ExecutionPolicy Bypass -File tools\release\aab_bauen.ps1 -Ausgabe C:\dev\Inkarus\build\inkarus_1.0.0.aab
python tools\release\aab_pruefen.py C:\dev\Inkarus\build\inkarus_1.0.0.aab
```

**F3:** `codemagic.yaml` steht auf Xcode 26.1 mit einem Abbruch, falls das iOS-SDK älter als 26 ist. Neu ist der Ablauf
`ios-testflight`; die sechs Variablen stehen in `docs/release/ios_einrichten.md`. Mindest-iOS 15.0: Godot könnte 14, dass
Xcode 26 erst ab 15 baut, ist aus dem Gedächtnis. Das Icon war schon ohne Durchsichtigkeit. Startbildschirm ist das
Titelbild. Dazugekommen sind die Farbe `boot_splash/bg_color.ios` und ein Mikrofon-Text, weil die Engine den Aufruf
enthält; das Spiel nutzt das Mikrofon nie. **Ungeprüft:** alles ab `xcodebuild`, Signatur, Upload, und ob Codemagic die
Version „26.1“ anbietet.

**F4:** Das Spiel sammelt nichts und schickt nichts ins Netz. Eine ungenutzte Klasse (`CIRichTextLabel.gd:52`) könnte
einen Link öffnen, das Spiel benutzt sie nirgends. **Abweichung vom Datenschutztext** („nur auf deinem Gerät
gespeichert“): Auf dem iPhone wandert der Spielstand in die iCloud-Sicherung, wenn sie an ist. Der Text ist unverändert.

## Diff-Wächter

`git diff --stat 9299ef6e -- game/levels/rooms tools/solver tools/dev/solutions.json`

```
 game/levels/rooms/w05_13_04.txt | 15 +++++-----
 tools/dev/solutions.json        |  2 +-
 tools/solver/challenge.json     | 62 ++++++++++++++++++++---------------------
 tools/solver/check_rooms.py     | 15 +++++++---
 4 files changed, 50 insertions(+), 44 deletions(-)
```

## Entscheidungen für dich

1. Paket-Kennung, Schrift „Stone-Age-DE“ und die übrigen Punkte unter „Vor dem ersten Hochladen“.
2. **Sonne in Welt 5:** Im fertigen Bild sind von der Sonne links nur gelbe Bruchstücke zu sehen, weil die gelieferten
   Ebenen 12 und 13 sie fast ganz verdecken. Das war schon in N14 so, fällt jetzt aber mehr auf.
3. **Neue Lieferung für `welt4/02`** im Acryl-Stil, 15 s, mit Dunkelheit und Morgenrot.
4. **Swappy:** Download freigeben und die Engine neu bauen, oder so lassen.
5. **Ein Satz zur iCloud-Sicherung** im Datenschutztext.

## Was nicht passt

- Wird die App während einer Bildfolge geschlossen, ist der Skin zwar frei, wird aber nie angekündigt. Das war schon so.
- Bei „Lösung zeigen“ ist der Ring auf hellem Papier zart; in `w01_01_02` liegt die Tipp-Geste darüber.
- Im Lizenzblatt brechen die Zeilen unruhig um, weil die Texte feste Umbrüche haben.
- Inky verdeckt in der Levelauswahl von Welt 5 die Nummer des Knotens, auf dem Inky steht.
- Wer die Levelauswahl von Welt 5 während des Übergangs über „Welten“ verlässt, könnte sie danach bis zum nächsten
  Szenenwechsel nicht bedienen. Das ist nur aus dem Code gelesen, nicht nachgestellt, und bestand schon vorher.
- Dem iOS-Paket fehlen 30 Ausschlüsse der Android-Vorgabe (rund 2,9 MB Quellbilder zu viel).
- Der App-Name unter dem Icon ist auf iOS „Inkarus - Tales of Ink“ und wird vermutlich abgeschnitten.
- `project.godot` nennt noch Version 0.1.0; gelesen wird sie nur vom Notiz-Knopf im Testbau.

## Deine `game/export_presets.cfg`

Version 1.0.0, zwei Lizenztexte im Filter, neue Vorgabe „Android AAB“. Sicherung:
`build/n15/export_presets.cfg.vor_n15`.

## Prüfung

- **Teststufe 1** auf dem Gesamtstand: 41 Tests in vier Bahnen, 763 s, dazu Randprüfer (zwei Formate) und Bildfolgentest
  auf dem Export-Paket.
- **Teststufe 2** für Teil E: `check_rooms`, `verify_all` und `replay_all` über alle 207 Räume, 0 Fehler.
- **Rot sind zwei Tests, die auf dem unveränderten N14-Stand genauso rot sind:** `rain_view_test` (hängendes Echo 6 px
  tiefer, 2 Prüfungen) und `n12_w_view_test` (Tür in `w01_04_01`, 1 Prüfung).
- `n14_a1` und `n14_a6` waren in der Sammelreihe rot und sind mit begrenzter Bildrate (60/s) grün. `n14_a1` ist mit
  fester Bildrate auch auf dem N14-Stand rot, `n14_a6` wartet eine feste Zahl Bilder ab.
- **An den neuen Stand angepasst:** `n8_r` (drei statt zwei Android-Vorgaben), `new_view` (Inky steht tiefer auf der
  Ranke), `n13_a` (Dateiprüfung gilt nur für N13), dazu in den Strängen `story`, `skin_change`, `n14_a2`, `n14_a6`,
  `n14_b`, `n7_e`, `n9_r`, `n10_r`, `sound`, `rain_view` (nur Musik in Welt 4).
- **APK und AAB** enthalten alles, was geladen wird. Die APK ist nur debug-signiert. Das Probe-AAB ist vor der letzten
  Korrektur (ein Kartenbild) gebaut.
- **Nicht geprüft:** echtes Handy; die APK des Gesamtstands im Emulator; iOS ab `xcodebuild`.

## Spieltest-Liste

1. `w05_13` Raum 4: Verstehst du ohne Karte, dass du hier nur auf die Ringe werfen kannst, und kommst du aufs Schieben?
2. `w05_13` Raum 4: Mach absichtlich einen Fehler. Merkst du, dass du auf dem Sims trocknest und es neu versuchen kannst?
3. `w05_12` Raum 5: Ist alles gut zu sehen und zu treffen, obwohl der Raum kleiner ist? Hilft die Knospe?
4. Koi: Ist der kleinere Fisch gut zu erkennen, und stört die Lücke unter Inky?
5. Welt 5 nach der Schluss-Bildfolge öffnen: Malt sich das Bild einmal fertig, und passt der Moment?
6. Vögel über dem Titelfeld: Stören sie beim Lesen?
7. „Lösung zeigen“: Kommst du mit? Ist ein langer Raum jetzt zu langsam?
8. Nach Welt 3 und Welt 4: „Wechseln“ und „Behalten“ direkt nach der Bildfolge.
9. Bildfolgen im neuen Stil: Laufen sie auf dem Handy flüssig? Fällt Bild 2 nach Welt 4 heraus?
10. Musik in Welt 4: Lautstärke gegen Welt 1 und 3, auch in Bonusraum 4.

## Bilder

`docs/screenshots/n15/`: `a` Elemente und Karten, `r` Bildrand vorher und nachher, `k` Levelauswahl Welt 5, `u` Skin-Frage
und Lizenzblatt, `g` Bildfolgen und Welt 4 mit Musik (Pegel: `g/welt4_pegel.txt`), `e` Bonusraum 4, `f` Startbildschirm
(errechnete Zuschnitte, keine Gerätebilder).
