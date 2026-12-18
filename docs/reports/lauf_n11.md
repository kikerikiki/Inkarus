# Bericht Lauf N11: Heftseiten in Welt 1 fehlen

Basis: N10 `9443d2c1`. Teststufe 1, kein Solver-Lauf. Dieser Lauf wurde zusammen mit N12 beauftragt und zuerst
abgearbeitet. Räume, Regeln, Solver und Lösungen sind unverändert (Diff-Wächter leer).

## Kurz

- **Der Fehler ließ sich nicht nachstellen.** Die Heftseiten fehlen nicht: Sie sind an allen drei Stellen da, mit
  frischem und mit altem Spielstand, im Editor, im Export-Paket und in der echten N10-Release-APK im Android-Emulator.
- **Sie sind im Raum aber sehr blass.** Das ist die wahrscheinlichste Erklärung für „sehe keine Heftseiten mehr“,
  belegt ist sie nicht.
- Am Aussehen wurde nichts geändert, weil der Auftrag Lage und Deckkraft wie in N8 verlangt und beides schon so ist.
- Neu sind ein Test für genau diesen Fall, ein Prüfskript für die APK, eine Log-Warnung und die drei Erklärkarten.

## Ursache

Eine Ursache im Code gibt es nicht. Zwischen N8 und N10 hat kein Commit `sheet_drawing.gd`, `level_backdrop.gd`,
`map_pages.gd`, `game_state.gd`, `puzzle_level.gd` oder die Heftseiten-Bilder berührt; ein Commit, „ab dem es fehlt“,
existiert nicht. Die Zeichnung im Raum hängt nicht davon ab, ob die Seite schon gefunden ist. In den Release-APKs von
N8, N9 und N10 stehen alle 45 Heftseiten-Dateien, byteidentisch zum Projekt.

Was man sieht: Die Zeichnung liegt mit 80 % auf dem gemalten, gemaserten Hintergrund, und über dem Raum deckt sie die
blaue Tönung zusätzlich ab. Die Seiten 1, 2, 3, 5, 6, 9, 11 und 12 bestehen nur zu 0,4 bis 2,8 % aus Strich. Wer frisch
anfängt, sieht in den ersten Leveln fast nichts (Bild `export_frisch_w01_01_01.jpg`, echte APK).

## Was geprüft wurde

| Stelle | Editor, frisch | Editor, alt | Export-Paket, frisch | Release-APK im Emulator, frisch |
|---|---|---|---|---|
| Zeichnung im Raum | da (Level 1, 4, 8, 12, 13) | da | da | da (Level 1 angesehen) |
| Notizen → Heftseiten | genau die betretenen Seiten | da | da | nicht angesehen |
| Weltkarte Welt 1 | 13 Seiten unter den Klecksen | da | da | da |

- Vergleich N7, N8, N10: `w01_08_01` mit demselben Werkzeug aufgenommen, Zeichnung, Lage und Deckkraft gleich.
- Groß- und Kleinschreibung aller `res://`-Pfade stimmt mit den Dateinamen überein (0 Abweichungen).
- Das eigene Engine-Template (N6) schaltet keine Klasse ab, die die Ebene braucht.
- Emulator: AVD `Playtest_API_36`, App vorher deinstalliert, `build/n10_release_arm64.apk` frisch installiert.
  Das ist kein echtes Handy.

Das Vergleichsbild `referenz/welt1_n7_gegen_n10.jpg` aus dem Auftrag lag nicht bei. Maßstab war der N8-Stand.

## Was gebaut ist

- `tools/dev/n11_heftseiten_view_test.gd`: frischer Spielstand, Raum betreten, Ebene und 80 % stimmen, Seite steht
  danach im Spielstand, in der Datei und unter Notizen; Weltkarte hat 13 Seiten; alter Spielstand; mit Fenster dazu
  die Pixelmessung (sichtbarer Strichanteil `w01_01` 33 %, `w01_04` 59 %, `w01_08` 52 %, `w01_12` 88 %, `w01_13` 17 %).
  Er nutzt nur `res://` und `user://` und lief auch aus dem Export-Paket (44 Prüfungen, 0 Fehler).
- `tools/dev/n11_apk_heftseiten.py <apk>`: listet die Heftseiten-Dateien einer APK und prüft sie gegen das, was das
  Spiel lädt.
- `SheetDrawing.texture()` schreibt jetzt „Heftseiten-Zeichnung fehlt: <Pfad>“ ins Log, falls ein Bild auf dem Gerät
  nicht lädt.
- Sonst verschwunden: nichts gefunden (Bildfolgen, Geschichte, Kartenbilder sind da). Die Papierfetzen untersucht N12.

## Teil 3: Drei Erklärkarten

- `steigen`: Der Pfeil geht von Inkys Kopf auf den Kopf des Echos.
- `fallen`: Inky steht auf der Zelle direkt über dem Schacht, der Pfeil beginnt unter ihm. Er schwebt damit im Bild
  eine Zelle über dem Loch. „An der Kante“ und „Pfeil beginnt unter ihm“ gehen in diesem Raum nicht beide wörtlich.
- `nass_schieben`: nur noch der Pfeil des Spiels.

## Was du entscheiden solltest

1. **Sollen die Zeichnungen kräftiger werden?** N12 B2 bereitet sie ohnehin neu auf (eine Farbe, einheitlicher Strich).
   Ob das reicht, zeigt der N12-Bericht.
2. **Wenn auf deinem Handy wirklich gar nichts zu sehen ist** (auch nicht blass wie im Bild), brauche ich ein
   Bildschirmfoto oder das Logcat mit der neuen Warnung. Im Emulator tritt das nicht auf.
3. `fallen`: schwebender Inky in Ordnung, oder lieber Inky auf der Kante und der Pfeil daneben?

## Größe

| | Byte | MB |
|---|---:|---:|
| N10 | 60 009 671 | 60,01 |
| N11 | 60 005 575 | 60,01 |

`export_vollstaendig_test.py` grün. `n11_apk_heftseiten.py`: 45 Heftseiten-Dateien erwartet, 0 Fehler
(13 Seiten, 13 kleine, 13 Zeichnungen, dazu die englischen Fassungen von Seite 6 und 12).

## Tests (Stufe 1, 216 s)

| Test | OK | Fehler |
|---|---:|---:|
| start_rauchtest | 11 | 0 |
| n11_heftseiten_view_test | 44 | 0 |
| n10_k_view_test | 44 | 0 |
| n9_k_view_test | 104 | 0 |
| n1_heftseiten_view_test | 39 | 0 |
| n1_weltkarte_view_test | 94 | 0 |
| w1_karte_view_test | 124 | 0 |
| n3_b_view_test | 53 | 0 |
| i18n_view_test | 79 | 0 |
| new_view_test | 137 | 0 |

```
$ git diff --stat 9443d2c1 -- game/levels/rooms tools/solver tools/dev/solutions.json
(leer)
```

## Bilder

`docs/screenshots/n11/`, alle mit frischem Spielstand: `w01_04_01.jpg`, `w01_08_01.jpg`, `w01_12_01.jpg`,
`notizen_heftseiten.jpg`, `weltkarte_welt1.jpg`, `karte_steigen.jpg`, `karte_fallen.jpg`, `karte_nass_schieben.jpg`,
dazu aus der echten APK im Emulator `export_frisch_weltkarte_welt1.jpg` und `export_frisch_w01_01_01.jpg`.
Selbst angesehen: `w01_04_01`, `w01_08_01`, `karte_fallen`, `karte_steigen`, beide Emulator-Bilder.

## Spieltest-Liste

1. Welt 1, frisch installiert: Siehst du die Zeichnung im Raum so blass wie im Bild, oder gar nicht?
2. Notizen → Heftseiten: Steht die Seite nach dem ersten Betreten eines Levels dort?
3. Weltkarte Welt 1: Liegt unter jedem Klecks die Heftseite?
4. Karte `steigen`: Liest du den Pfeil als „auf das Echo steigen“?
5. Karte `fallen`: Stört der schwebende Inky?
6. Karte `nass_schieben`: Reicht der eine Pfeil?
