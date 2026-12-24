# Bericht Lauf N16: Aufräumen vor dem Hochladen

Aufgesetzt auf N15 (`bab5b4f1`). Teststufe 1, kein Solver-Lauf. Kein Raum, keine Regel und keine Lösung ist geändert.

## Kurz

- Alle Teile sind gebaut. Eine Vorgabe widerspricht sich: Der Koi ist mit Faktor 1,6 rund 1,5 Zellen lang, nicht 2.
- `company.ttf` und die drei Addons sind ganz raus. Auf allen verglichenen Bildschirmen ist kein Pixel anders, außer im
  Lizenzblatt (gewollt).
- Android und iOS heißen beide `at.kiki.inkarus`, Version 1.0.0, unter dem Icon steht „Inkarus“.
- **Größe:** APK 113 959 351 Byte (N15: 113 898 146), AAB 113 556 764 Byte (N15: 113 488 382), Download je Gerät
  112,3 MB.
- **Das Probe-AAB ist mit einem Wegwerf-Schlüssel signiert und nicht zum Hochladen.**
- Auf einem echten Handy ist nichts geprüft. Der iPhone-Ablauf ist nur bis zum Xcode-Projekt geprüft (kein Mac).

## Vor dem Hochladen: was bei dir liegt

1. **Herkunft bestätigen:** Für die gelieferten Töne, Filme und Bilder steht im Repo nirgends, wie sie entstanden sind.
   Liste: [lauf_n16_herkunft.md](lauf_n16_herkunft.md).
2. **Datenschutzerklärung veröffentlichen:** Beide Stores wollen eine Internetadresse.
3. **Offene Antworten** in `docs/release/store_angaben.md`: Zielgruppe (Google), Altersstufe (Apple), Händlerstatus (EU).
4. **Android-Spielstand:** Mit der neuen Kennung ist es für das Handy eine andere App. Der alte Spielstand bleibt in der
   alten App, die neue beginnt leer, und beide Apps stehen nebeneinander. iOS ist nicht betroffen.

## Teil A: Lizenzen

### A1: `company.ttf` („Stone-Age-DE“)

| Stelle | Sichtbar? |
|---|---|
| `game/game_theme.tres`, Eintrag `coldrock/fonts/company` | nein, kein Element benutzt den Eintrag |
| `game/addons/coldrock-theme/…/coldrock_theme.tres`, `CompanyFontLabel` | nein, der Typ kommt im Spiel nicht vor |

Weil sie nirgends zu sehen war, gibt es kein Bild vorher. Die Datei ist aus dem Repo gelöscht (in der Git-Geschichte steht
sie weiter). Nachweis: In APK und Xcode-Projekt samt `Inkarus.pck` gibt es weder den Dateinamen noch „Stone-Age“.

### A2: Addons

Entfernt sind `coldrock-theme`, `coldrock-toolbox` und `lib-shaders` mit allen Dateien; `game/addons/` gibt es nicht mehr.

| Was das Spiel daraus benutzt hat | Jetzt |
|---|---|
| `clean.ttf` (= Quicksand Medium): Grundschrift | `game/fonts/Quicksand-Medium.ttf` |
| `clean-bold.ttf` (= Quicksand Bold): Knöpfe | `game/fonts/Quicksand-Bold.ttf` |
| `playful.ttf` (= Chewy): Ersatzschrift des Titels | `game/fonts/Chewy-Regular.ttf` |
| `game_theme.tres` war eine Kopie des Addon-Themes | neu geschrieben, nur Grundschrift, Knopf, Regler, Text; Farb- und Maßwerte gleich |

Nur eingetragen und unbenutzt waren zwei Editor-Plugins, die Übersetzung `common_words` und der Abschnitt `[coldrock]`.
Shader oder Klassen aus den Addons benutzte das Spiel nicht.

**Bilder vorher/nachher** (Export, 1080 × 1920, deutsch und englisch): Titel, Weltkarte, Levelauswahl Welt 1 und 5, Raum,
Pause, Levelende, Einstellungen, Skins, Notizen (drei Reiter), Abspann, Bildfolge: 0,000 % Unterschied. Beim Abspann ist nur
die Textebene verglichen, nicht der laufende Film.

„coldrock“ steht noch in alten Berichten, in `agent_prompt_inkarus_rebuild.md` und im neuen Test. Nichts davon ist im Export.

### A3: Lizenzblatt

- Reihenfolge: Godot, Caveat Brush, Chewy (mit der verlangten Zeile davor), Quicksand, Reenie Beanie, Bibliotheken.
- **Lilita One und Monaspace** kann kein Bildschirm zeigen. Beide sind aus dem Projekt und stehen nicht im Blatt.
- **Chewy** ist im Blatt, weil der Titel sie als Ersatzschrift lädt. Zu sehen wäre sie nur, wenn Reenie Beanie fehlte.
- Der Fließtext wird beim Anzeigen zusammengezogen, die Dateien sind unverändert. Absätze, Listen und Copyright-Zeilen bleiben.
- Quicksand: Die Schriftdatei sagt „Copyright 2019“, die gelieferte Lizenz „2011“. Im FreeType-Text der Engine steht „Â©“;
  das kommt so aus Godot.
- Herkunftsliste: [lauf_n16_herkunft.md](lauf_n16_herkunft.md). Gelöscht ist daraus nichts.

### A4: Datenschutz

`docs/release/datenschutz.md` ist die gelieferte Fassung, unverändert. Die Kontaktadresse steht auch in
`docs/release/store_angaben.md`, mit den Feldern, in die sie gehört.

## Teil B: Kennung

| Stelle | Vorher | Jetzt |
|---|---|---|
| `game/export_presets.example.cfg`, dreimal `package/unique_name` | `dev.kiki.inkarus` | `at.kiki.inkarus` |
| `game/scripts/universally/playtest_notes.gd`, `AUTHORITY` | `dev.kiki.inkarus.fileprovider` | `at.kiki.inkarus.fileprovider` (stimmt mit der APK überein) |
| deine `game/export_presets.cfg`, dreimal | `dev.kiki.inkarus` | `at.kiki.inkarus` |
| `docs/DECISIONS.md`, `docs/GESTURE_TEST.md`, `docs/TOUCH_TEST.md`, `docs/release/ios_einrichten.md` | alt | neu |
| `game/export_presets.ci.cfg`, `codemagic.yaml` | `at.kiki.inkarus` | unverändert |

Die alte Kennung steht nur noch in alten Berichten.

## Teil C: Bilder

- **C1 Sonne:** Ebene 12 und 13 eingesetzt. Die Scheibe ist zu 100 % zu sehen (vorher 17,4 %). Ihr Rand ist recht hart, das
  kommt vom gelieferten Sonnenbild.
- **C2 `welt4/02`:** mit dem unveränderten Skript umgemalt, 450 Bilder, 15 s, 640 × 1110; Film, Standbild und die
  abgeleiteten Bilder sind ersetzt. Wolke, Dunkelheit, Licht und Morgenrot sind geblieben. Der Film läuft einmal und nicht als
  Schleife, eine Naht gibt es also nicht; das letzte Bild weicht vom Standbild im Mittel um 2,2 von 255 ab. Auffällig ist
  ein zarter heller Umriss über der Pfütze, er stammt aus der Pinselstruktur.

## Teil D: Kleinkram

| Punkt | Stand | Anmerkung |
|---|---|---|
| D1 Version | gemacht | `1.0.0` in `project.godot`, in APK und Xcode-Projekt nachgesehen |
| D2 iOS-Ausschlüsse | gemacht | Ein- und Ausschlüsse sind jetzt in allen Vorgaben gleich (11 und 75 Einträge) |
| D3 App-Name | gemacht | Der Projektname bleibt „Inkarus - Tales of Ink“, nur iOS bekommt „Inkarus“ (`config/name.ios`). So bleibt auch dein Spielstand am PC im selben Ordner |
| D4 Ring | gemacht | dasselbe Ringbild mit dunklem Saum wie beim Tropfen |
| D5 Nummer unter Inky | gemacht | an allen 13 Knoten geprüft. Sie steht ein Stück neben dem Siegel, am deutlichsten bei Knoten 5 |
| D6 „Welten“ im Übergang | Fehler echt, behoben | trat in **allen fünf** Welten auf: Danach ließen sich weder Knoten noch „Start“ antippen. Test vorher 12 von 12 rot, jetzt grün |

Zu D6, nur aus dem Code gelesen: Wer die Karte während des Übergangs nach dem letzten Level von Welt 1 bis 4 verlässt,
bekommt die Bildfolge zum Weltende nicht. Das war vorher auch so und ist nicht geändert.

## Teil E: Koi

- Faktor 1,6 wie Bild B der Vorlage. Der sichtbare Fisch ist damit 1,47 Zellen lang. Für „etwa 2 Zellen“ bräuchte es
  Faktor 2,17 (`KOI_SIZE_K` in `paper_art.gd`).
- Knapp ein Drittel des Körpers liegt über dem Wasser, unter der Linie ist er leicht blau, am Rücken läuft eine Wasserkante.
- **An Beckenwänden** schiebt sich das Bild erst zur Mitte, der Rest wird abgeschnitten (höchstens 10 px, meist die
  Schwanzspitze). In `w05_06_02` sieht man das.
- Inky, Echos und Stapel stehen auf dem Rücken und schwingen mit. Regeln, Zellen und Räume sind gleich.
- Ein Echo im Pinselpunkt über einem Koi schwingt nach den Regeln nicht mit; darunter kann ein Spalt zu sehen sein.
- Die Erklärkarte „Koi“ ist neu aufgenommen.

## Prüfung

**Teststufe 1** auf dem zusammengeführten Stand: 42 Tests, 484 s in vier Bahnen und 304 s für die vier zeitkritischen
nacheinander, dazu Wiederholungen. 38 sind grün, davon drei erst nach einer Wiederholung:

- `n14_a6_view_test`: Zeitmessung, unter Last rot, mit echter Bildrate allein grün.
- `sound_test`: Zeitmessung „Wurf auf die Platte“, schwankt. Auf N16 in 3 von 4 Läufen rot, auf N15 in 2 von 5.
- `playtest_view_test`: lief zuerst im falschen Benutzerordner und erwartete dann noch Version 0.1.0; angepasst, grün.

Rot bleiben vier Tests, die auf dem N15-Stand genauso rot sind: `n12_w_view_test` (Tür `w01_04_01`),
`t7_geschichte_view_test`, `smoke_test` und `worlds_test` (die letzten drei erwarten alte Skin-Listen oder Spielstände).

**APK und AAB:** Alles, was geladen wird, ist drin. `bundletool validate` ist ok, Ziel-SDK 36, Mindest-SDK 24, einzige
Berechtigung ist die Vibration, 16-KB-Seiten sind ok. In APK, AAB und `Inkarus.pck` steht nichts mehr von den Addons, von
„Stone-Age“ oder von `dev.kiki`.

**Diff-Wächter:** `git diff --stat bab5b4f1 -- game/levels/rooms tools/solver tools/dev/solutions.json`

```
```

Die Ausgabe ist leer.

**Import-Absturz, einmal gesehen und nicht geklärt:** Beim Import mit leerem Zwischenspeicher ist Godot auf dem N16-Stand
einmal abgestürzt, dazu einmal mit altem Zwischenspeicher. Danach liefen 30 leere Importe ohne Absturz (je 10 auf N15, N16
und einer Variante). Ob es an N16 liegt, weiß ich nicht. Bricht ein Codemagic-Build beim Schritt „Projekt importieren“ ab,
starte ihn noch einmal. Öffnest du das Projekt nach dem Holen zum ersten Mal, kann der Editor einmalig Fehler zu
`clean.ttf` zeigen; beim zweiten Öffnen sind sie weg.

## Dateien

- Bilder: `docs/screenshots/n16/` (`haupt/` Bildschirme vom Gesamtstand, `a/` Addons und Lizenzblatt, `k/` Levelauswahl,
  `c/` Film, `i/` Koi und Ring)
- Deine `game/export_presets.cfg` hat die neue Kennung und zwei Lizenzdateien bekommen. Sicherung:
  `build/n16/export_presets.cfg.vor_n16`.

## Spieltest-Liste

1. Android: Die neue App steht neben der alten und beginnt mit leerem Spielstand. Lösche die alte erst, wenn du ihn nicht mehr brauchst.
2. Koi in `w05_06` und `w05_07`: Ist die Größe richtig? Stehen Inky und Echos glaubhaft auf dem Rücken?
3. `w05_06` Raum 2: Stört die abgeschnittene Schwanzspitze am Beckenrand?
4. Koi antippen und auf ihn werfen: Triffst du ihn so gut wie vorher?
5. Levelauswahl Welt 5: Gefällt dir die Sonne als ganze Scheibe?
6. Levelauswahl Welt 5: Gehört die Nummer neben Inky für dich noch zum Knoten?
7. Level schaffen und sofort „Welten“ antippen, dann zurück: Knoten und „Start“ müssen gehen.
8. „Lösung zeigen“: Ist der Ring auf hellem Papier gut zu sehen?
9. Bildfolge nach Welt 4: Passt Bild 2 jetzt zu den Nachbarn, und stimmt die Musik dazu?
10. Lizenzblatt am Handy: Lässt es sich flüssig scrollen und lesen? Steht unter dem Icon „Inkarus“?
