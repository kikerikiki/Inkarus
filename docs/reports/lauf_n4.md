# Bericht Lauf N4: App kleiner, Übersetzung nachbessern

Zweig `redo/rooms`, Basis nach N3: `bd8c5d4`. Teststufe 1. Es hat sich keine Regel und kein Raum geändert. Der
Diff gegen `bd8c5d4` für `game/levels/rooms`, `tools/solver` und `tools/dev/solutions.json` ist leer. Kikis
Spielstand ist unangetastet, auf einem echten Handy ist nichts geprüft.

Arbeitsweise: Teile 1 bis 6 und 7.1 hat Strang M gemacht (Subagent „darstellung“, Worktree `n4-m`). Teil 7.2 und
7.3 habe ich selbst gemacht. Die Entscheidungen stehen in `docs/DECISIONS.md` unter „## Lauf N4“.

## Was du entscheiden oder wissen solltest

1. **Ziel verfehlt: Release arm64 hat 103,9 MB, nicht unter 90 MB.** Vorher waren es 143,3 MB, also 39,4 MB
   weniger. Was noch groß ist und warum es blieb:
   - `libgodot_android.so` mit 23,3 MB: Das ist die Godot-Laufzeit selbst. Kleiner wird sie nur mit einem eigenen,
     abgespeckten Export-Template.
   - Texturen für die Grafikkarte, zusammen 41,6 MB. Davon allein `vorzeichnung.png` mit 7,6 MB (ASTC mit Mipmaps),
     dazu die Karten-Icons mit 13 MB. Verlustbehaftet würden sie am Handy mehr Speicher brauchen, das verbietet der
     Auftrag. Ohne Mipmaps wäre `vorzeichnung` etwa 1,9 MB kleiner.
   - Ton mit 9,2 MB: deine Dateien, nicht angefasst.
   - Videos mit 23,3 MB, schon die neuen Fassungen.
   Für unter 90 MB müsste man an eine dieser Stellen. Das ist eine Entscheidung für die Regie.
2. **Das neue `titel_intro.ogv` hat einen Fehler in der Datei.** Das letzte Bild liegt bei 25,77 s, der Container
   meldet aber 26,1 s. Ich habe das mit ffprobe nachgeprüft. Die anderen 21 Videos enden alle ein Bild vor ihrer
   Länge. Folge: Am Ende des Intros steht das Bild 0,40 bis 0,44 s still, bis die Musik bei 26,2 s auf die Schleife
   schaltet. In N3 waren es 0,13 bis 0,24 s. **Bitte neu kodieren**, mit konstanter Bildrate und ohne
   weggelassene doppelte Bilder.
3. **Release-Signatur:** Es gibt keinen Release-Keystore. `build/n4_release_arm64.apk` ist mit dem Debug-Keystore
   signiert, über Umgebungsvariablen beim Bau. In der Preset-Datei steht nichts davon. Für eine Veröffentlichung im
   Store braucht Kiki einen eigenen Release-Keystore. Ich habe keinen angelegt.
4. **Kikis `game/export_presets.cfg`** ist geändert, wie der Auftrag es erlaubt:
   - Die Schriftlizenz steht jetzt im `include_filter`.
   - Neu im `exclude_filter`: `textures/title/*`, `textures/story/*` und `textures/_archive/*`.
   - Ein zweites Preset „Android Release“ ist dazugekommen.
   - Keystore- und Passwortwerte sind unberührt, die Datei ist nicht committet.
   - Die Sicherung des alten Stands liegt in `build/n4/export_presets.cfg.vor_n4`.
   - Dieselben Filter stehen in `game/export_presets.ci.cfg` (iOS) und in der eingecheckten Vorlage
     `export_presets.example.cfg`.
5. **„Ritter“:** In den beiden Hinweisen steht jetzt „Von Inky wegziehen“ und „Zu Inky zurückziehen“. In deiner
   `story.json` steht „Ritter“ noch achtmal: in den Fetzen 1/0, 1/8, 2/4, 3/9 und in den Beschreibungen der alten
   Bildfolge. Das ist Geschichtstext, er gehört dir, und ich habe ihn nicht geändert. In 2/4 („Der erste Ritter hieß
   nicht Inky“) scheint der Name gewollt.

## 1. Messen

Die beiden Listen mit den 30 größten Dateien (vorher und nachher, mit Ordnersummen) stehen in
`docs/screenshots/n4/apk_listen.md`.

| | N3 | N4 |
|---|---:|---:|
| Release arm64 (Datei) | 143,3 MB | **103,9 MB** |
| Debug | 145,1 MB | 105,7 MB |
| gepackt / ungepackt | 142,8 / 195,5 MB | 103,3 / 155,3 MB |
| Dateien | 2907 | 2875 |

Nachher die größten Dateien:

| Datei | gepackt |
|---|---:|
| `libgodot_android.so` | 23,3 MB |
| `vorzeichnung.png` (ASTC) | 7,6 MB |
| `geschichte/welt3/02.ogv` | 3,7 MB |
| `titel_intro.ogv` | 3,1 MB |
| `classes.dex` | 1,8 MB |

## 2. Story-Bildfolgen

Alle 20 Videos sind ersetzt: 720×1248, 30 fps, Länge wie vorher. Zusammen sind es 19,7 statt 41,5 MB. Die
Einpassung rechnet weiter aus dem gleichen Seitenverhältnis. Tinten-Übergang, Fetzen und Standbilder am Ende sitzen
richtig. Erstes und letztes Bild sind gegen die Standbilder verglichen und weichen nicht mehr ab als bei den alten
Videos. Belege:
- `docs/screenshots/n4/story_abgleich.md`
- `docs/screenshots/n4/story/`
- `docs/screenshots/n4/story_im_spiel.jpg`

## 3. Titel

Beide Videos sind ersetzt, Titel zusammen 4,0 statt 7,6 MB. `titel_view_test` lief dreimal:

| | N3 | N4 Lauf 1 | Lauf 2 | Lauf 3 |
|---|---|---|---|---|
| Intro: Abstand Musik/Bild (Grenze 0,15 s) | 0,02 bis 0,41 | 0,013 | 0,228 ✗ | 0,027 |
| Schleife: Abstand (Grenze 0,10 s) | 0,03 bis 0,21 | 0,045 | 0,135 ✗ | 0,067 |
| Standbild am Ende (Grenze 0,20 s) | 0,13 bis 0,24 | 0,436 ✗ | 0,402 ✗ | 0,407 ✗ |
| Intro-Video läuft bis (26,0 bis 26,21 s) | 26,04 | 25,77 ✗ | 25,77 ✗ | 25,77 ✗ |

Der Abgleich von Bild und Musik ist ruhiger geworden: Zwei von drei Läufen liegen unter 0,07 s, einer hat einen
Ausreißer. Die beiden Zeilen zum Ende des Intros scheitern in jedem Lauf, weil der Datei die letzten Bilder fehlen
(siehe oben, Punkt 2). Die Werte stehen auch in `docs/screenshots/n4/titel_messwerte.txt`.

## 4. Release nur für 64 Bit

Im Android-Preset war schon nur `arm64-v8a` aktiv. Neu ist das Preset „Android Release“ neben „Android“ (Debug).
`export_presets.ci.cfg` ist die iOS-Datei mit einem einzigen Preset, auch dort nur arm64. Darin habe ich nur die
Filter angepasst.

## 5. Große Bilder verlustbehaftet

WebP mit Qualität 0,85 bekommen alle flächigen, unbewegten Bilder. Am Handy liegen sie wie vorher als RGBA8 im
Speicher, er wächst also nicht. Die ganze Liste je Ordner steht in `docs/screenshots/n4/lossy/ordnerliste.md`.

| Ordner | vorher | nachher |
|---|---:|---:|
| `map/weltkarte` | 3,11 MB | 0,36 MB |
| `map/heftseiten` | 2,12 MB | 0,55 MB |
| `map/heftseiten/zeichnung` | 1,67 MB | 0,76 MB |
| `bild/stuecke` | 3,93 MB | 2,28 MB |
| `worlds` (Raum-Hintergründe) | 2,27 MB | 1,53 MB |
| `geschichte/*` (Standbilder, vorher 0,9) | 2,50 MB | 1,78 MB |
| `map/w1_karte_grund.png` | 0,20 MB | 0,12 MB |
| **alle Import-Dateien** | 66,2 MB | 51,3 MB |

Unverändert bleiben:
- `bild/vorzeichnung` und `map/icons`: Sie liegen für die Grafikkarte vor, als VRAM-Textur bzw. Basis.
- `menu`, `objects`, `effects`, `walls`, `player` und `knitter`: Sprites.
- `notes`: war schon verlustbehaftet mit 0,9.

Der Vergleich in voller Größe steht in `docs/screenshots/n4/lossy/vergleich_ausschnitte.png`: Weltkarte, Heftseite,
Zeichnung, Bildstück, Standbild und Raum-Hintergrund, je vorher, nachher und der Unterschied achtfach verstärkt. Ich
sehe keinen Unterschied, die PSNR liegt bei 39 bis 58 dB.

## 6. Altes aus dem Export

Die Dateien bleiben im Projekt, nur der Export schließt sie aus:
- `textures/title/*` (6 MB, alte Titelbilder und Inky): Gesucht habe ich in `.gd`, `.tscn`, `.tres` und `.json`.
  Treffer gibt es nur in Werkzeugen unter `tools/dev` und in einer Kommentarzeile in `title_glow.gdshader`.
- `textures/story/*` (0,35 MB): steht nur in der alten Bildfolge in `story.json`, die der Code nicht mehr liest.
- `textures/_archive/*`: hat eine `.gdignore` und war nie in der APK. `backgroundInky.png` bleibt im Projekt.
- Die alte Welt 3 „Schreibtisch“ (`levels/_parked/*`) war schon ausgeschlossen.

**Neuer Test** `tools/dev/export_vollstaendig_test.py <apk>` gegen `build/n4_release_arm64.apk`: OK.
- 1586 geladene Dateien, keine fehlt.
- Alle 92 wörtlich genannten Pfade sind drin.
- 169 ausgeschlossene Dateien, keine davon kommt im geladenen Code vor.
- Gegen die N3-APK schlägt er genau bei der fehlenden Schriftlizenz an.

## 7. Kleinkram aus N3

1. **Schriftlizenz:** steht im `include_filter` und ist in der APK, siehe Punkt 4 oben.
2. **„Ritter“:** in `MSG_DRAG_AWAY` und `MSG_DRAG_BACK` durch Inky ersetzt. Sonst steht der Name in keinem
   sichtbaren deutschen Text der Tabelle, nur in deiner `story.json` (siehe oben).
3. **Übersetzung:** Riss heißt jetzt Crack, Fundstücke Keepsakes, Zurückholen Pulling Back und Notizzettel Note.
   „tear“ stand noch an drei anderen Stellen:
   - zweimal für den Riss, in den Texten der Erklärkarten Riss und Geheimer Ausgang: jetzt „crack“;
   - einmal beim Weichpapier („then tears“): jetzt „then rips“.
   Damit steht „tear“ nur noch für die Träne. `docs/uebersetzung.csv` ist neu erzeugt.

## Tests (Stufe 1)

| Prüfung | Ergebnis | Zeit |
|---|---|---|
| Diff-Schutz Räume/Solver/Lösungen | leer | – |
| story_test | 66 OK, 0 FAIL | 35 s |
| titel_view_test ×3 | 2 bis 4 FAIL je Lauf (Tabelle oben, Ursache Intro-Datei) | 56 s je Lauf |
| i18n_check.py | grün | – |
| i18n_view_test | 79 OK, 0 FAIL | 34 s |
| start_rauchtest | 11 OK, 0 Fehler | 12 s |
| export_vollstaendig_test.py (neu) | OK | wenige Sekunden |

`story_test` und `titel_view_test` liefen in Strang M. `i18n_view_test`, der Start-Rauchtest und der Export-Test
liefen nach dem Zusammenführen auf dem Gesamtstand. Sonst lief nichts.

## APK

- `build/n4_release_arm64.apk`: 103 864 524 Byte (103,9 MB), Release, nur arm64, mit dem Debug-Keystore signiert.
- `build/n4.apk`: 105 683 686 Byte (105,7 MB), Debug.

Beide sind auf dem Gesamtstand gebaut und nicht installiert.

## Spieltest-Liste

1. Siehst du in den Bildfolgen am Handy einen Qualitätsunterschied zu vorher (die Videos sind jetzt 720 breit)?
2. Weltkarte, Heftseiten und Raum-Hintergründe: Sieht man irgendwo Blockränder oder Farbstreifen?
3. Titel: Steht das Bild am Ende des Intros sichtbar still, bevor die Schleife kommt?
4. Startet die Release-APK auf deinem Handy, und läuft alles wie in der Debug-Fassung?
5. Englisch: Passen „Crack“, „Keepsakes“, „Pulling Back“ und „Note“?
6. Deutsch: Lesen sich die Hinweise „Von Inky wegziehen“ und „Zu Inky zurückziehen“ richtig?
