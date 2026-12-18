# Bericht Lauf N12: Animationen, Aufräumen, Levelauswahl Welt 5

**Fall:** N11 war im Repo noch nicht gemacht. Es wurde zuerst abgearbeitet (Bericht `lauf_n11.md`, Commit `a009d05c`),
N12 setzt darauf auf. Teststufe 1, kein Solver-Lauf. Räume, Regeln, Solver und Lösungen sind unverändert.

## Kurz

- 23 von 24 Punkten sind gebaut. Offen ist A1 (Fehler „keine Fetzen frei“): Er ließ sich nicht nachstellen.
- Ein Exportfehler wurde vor der Abgabe gefunden und behoben: Die neue Levelauswahl lud ein Strichbild, das seit N8
  aus der APK ausgeschlossen war.
- APK: 60 909 406 Byte, +0,86 MB gegenüber dem Start (N11: 60 005 575). Erlaubt waren +2,5 MB.
- Auf einem echten Handy ist nichts geprüft. Im Emulator lief die Release-APK frisch installiert nur bis Raum 2 von
  Level 1; das Freischalten von Fetzen und Skins ist dort nicht geprüft.

## Punkte

| Punkt | Stand | Anmerkung |
|---|---|---|
| A1 Papierfetzen, Bild | gemacht | gelieferter Fetzen in allen Welten, Rand in `ui_tinte` der Welt |
| A1 Fehler „keine Fetzen frei“ | offen | nicht nachstellbar, siehe „Ursache des Fetzen-Fehlers“ |
| A2 Türen | gemacht | 0,3 s, federt nach; Welt 3 faltet. Offene Tür bleibt mit 25 % im Rahmen sichtbar (wie N8) |
| A3 Wasser | gemacht | nahtlos, Steg 0,12 Zellen an offenen Seiten, Tinten-Wasser gemalt. Randstrich des Stegs ist gezeichnet, nicht das Strichbild |
| A4 Raum verlassen | gemacht | alle fünf Welten, 0,5 s. Welt 3 ist als Falten nur mäßig lesbar |
| A5 Skins | gemacht | Tabelle unten. Bambus mit Bild |
| A6 Tipp-Zeile unten | gemacht | Feld, Texte und neun Schlüssel entfernt, beide Sprachen |
| B1 Radiergummi | gemacht | neues Bild, wischt 0,35 s, Krümel 1 s. Das Bild ist schlicht |
| B2 Zeichnungen Welt 1 | gemacht, 12 von 15 | Seiten 06, 06_en, 07 bleiben im Original |
| B3 Rolle | gemacht | neue Datei, Alpha-Kanal identisch zur alten |
| B4 Raumwechsel Welt 2 | gemacht | die echte Rolle rollt zu und auf, kein zweites Bild |
| B5 Waagen | gemacht | kippt nach der Landung, 0,35 s mit Nachschwingen |
| C1 Faltboden | gemacht | 0,3 s |
| C2 Fächer | gemacht | ±8°, 1,2 s. Windstriche gab es schon |
| C3 Pflaster | gemacht | nur noch am Frosch (auch der Faltboden hat keines mehr) |
| C4 Frosch geht | gemacht | 0,5 s, zwei Staubwölkchen |
| C5 Löschblatt | gemacht | dunkel und Ton erst bei der Landung |
| C6 Dunkelheit | gemacht | eine Fläche, wabert, wächst gemessen 0,32 s |
| C7 Szene Welt 4 | gemacht | 6,2 s, nur abkürzbar, wenn schon gesehen. Träne im Code gezeichnet |
| D1 Pinselstrich, Bambus | gemacht | sieben Bilder aus `elemente/welt5`. Der Ansatz-Pfeil am Strich entfällt |
| D2 Bambus-Blätter | gemacht | wechselseitig, wächst 0,24 s, Blatt klappt 0,2 s aus |
| D3 Koi | gemacht | Schwanz ±12° in 0,9 s, driftet in der Zelle |
| D4 Notiz Welt 5 | gemacht | Karte `offenes_blatt` wird nicht mehr gezeigt |
| E Levelauswahl Welt 5 | gemacht | Laternen-Pulsieren weggelassen (war optional) |

## Ursache des Fetzen-Fehlers

Eine Ursache ist nicht gefunden. Mit frischem Spielstand, im Editor und aus dem Export-Paket, löst der Test Level 1
samt Fetzen: Der Fetzen ist gespeichert, nach dem Neuladen noch da und steht in Notizen → Geschichte („1 von 30“).
Einsammeln, Speichern, Laden, Texte (30 in beiden Sprachen) und Anzeige sind unauffällig.

Eine Vermutung gibt es: Jedes Level hat ein Sammelstück, aber nur 6 von 13 Leveln je Welt tragen einen Fetzen-Text
(Level 1, 3, 5, 7, 9, 12). In den anderen gibt es den Stern, aber keinen neuen Fetzen in den Notizen. Belegt ist das
nicht. Geändert wurde daran nichts, weil die Texte dir gehören.

Für das Gerät schreibt das Spiel jetzt Warnungen ins Logcat (Suchwort `Spielstand:`), wenn die Datei nicht geschrieben
oder gelesen werden kann.

## Skins

Per Test mit frischem Spielstand durchgespielt: frisch ist nur Inky frei, jeder Skin ist knapp vor seiner Bedingung
gesperrt und danach frei.

| Skin | Bedingung |
|---|---|
| Inky | immer |
| Erinnerung | 15 Sterne |
| Verblasst | 30 Sterne |
| Nachglut | Sammelstück-Stern in Welt 2 |
| Gefaltete Hoffnung | 70 Sterne |
| Nie abgeschickt | 90 Sterne |
| Die Wolke | Sammelstück-Stern in Welt 4 |
| Alter Gefährte | Ende von Welt 3 |
| Eigene Tinte | 135 Sterne |
| Bambus | Sammelstück-Stern in Welt 5 |
| Erstes Licht | Ende von Welt 4 |
| Neubeginn | 194 Sterne |
| Neun Leben | Sammelstück-Stern in Welt 1 |

Wer Nachglut oder Die Wolke über die alte Sternschwelle (50 bzw. 110) schon hat, behält sie. Das Spielstandformat
bleibt Version 9.

## Entscheidungen für dich

1. **Gipfel der Levelauswahl.** Level 13 von Welt 5 ist das geheime Bonuslevel. Ohne es endet das Bild bei 12 von 13:
   Sonne etwas tiefer, keine Kirschblüten, keine Sonnenstrahlen. Der Gipfelknoten ist von Anfang an als leerer Ring
   zu sehen, verrät aber nichts.
2. **„Glut ab Welt 2, Wolke ab Welt 4“** ist als Sammelstück-Stern der Welt gebaut, wie bei Neun Leben.
3. **Texte „Tropfen“.** Der dritte Stern und die Skin-Karten heißen weiter „Tropfen“, obwohl das Sammelstück jetzt
   ein Fetzen ist. Die Texte sind nicht angefasst.
4. **Einmalen auf der Karte von Welt 5 entfällt** mit dem alten Kartenbild; an seine Stelle tritt „Der Moment“.
5. **Zeichnungen:** Farbige Flächen (Schal, Himmel, Wiese) sind jetzt Tönungen in einer Farbe, wie verlangt.
6. **Bambus-Echo** ist `#275a33` statt `#2f6a3c`, weil ein Test dunklere Echos verlangt.

## Was nicht passt

- Welt 3, Raum verlassen: das Falten liest sich nur mäßig.
- Zeichnung Seite 4: kleine Zacken am Rand der Felder. Seite 8: ausgefranste Reste am unteren Körperrand.
- Dunkelheit: Die alten „Ansage“-Zellen wirken neben der weichen Fläche hart. Sie gehörten nicht zum Auftrag.
- Schlussszene Welt 4: Das Licht glüht leicht über den Raumrand hinaus.
- Levelauswahl ohne geschafftes Level: Im Regen sind Kachelkanten zu sehen.
- Bambus-Skin: Die dunklen Falten wirken etwas fleckig.

## Prüfung

- **Teststufe 1** auf dem zusammengeführten Stand: 54 Tests, 2013 s. Dazu `migrate_test` ganz (151, 0 Fehler), weil
  sich die Skin-Freischaltung geändert hat.
- Rot und schon vor dem Lauf rot: `szenen_view_test` (2, Tintenfresser-Farbe), `smoke_test` (1 und Skriptfehler).
  `n7_u_view_test` zählt nur seine Ergebniszeile „0 FAIL“.
- Im Lauf behoben: Löschblatt-Ton wurde vom Landeton verschluckt; Strichbild der Levelauswahl fehlte im Export;
  Radiergummi im Ausgang war grau; zwei Tests kannten die neue Skin-Liste nicht. `t7_tempo_view_test` braucht
  `--fixed-fps 60` und ist damit grün (14).
- **Diff-Wächter** `git diff --stat a009d05c -- game/levels/rooms tools/solver tools/dev/solutions.json`: leer
  (auch gegen `9443d2c1`).
- **APK:** `export_vollstaendig_test` OK (1749 Dateien, 0 fehlen), 45 Heftseiten-Dateien da. Nur debug-signiert.
- **Emulator, frisch installiert:** Weltkarte mit Heftseiten, Raum 1 und 2 von Level 1. Keine Fehlerzeile im Logcat.
- Alle 66 Erklärkarten sind neu erzeugt und in der Übersicht angesehen.
- Nicht angesehen: einzelne Bilder der Stränge nach der letzten Neuaufnahme, außer den im Lauf genannten.

| | Byte |
|---|---|
| APK vor dem Lauf (N11) | 60 005 575 |
| APK N12 | 60 909 406 |

Deine `game/export_presets.cfg` hat neun neue Ausschlüsse bekommen und einen verloren (`striche/rand.png`). Sicherung:
`build/n12/export_presets.cfg.vor_n12`.

## Spieltest-Liste

1. Sammle in Level 1 den Fetzen: Steht er danach in Notizen → Geschichte? Und in Level 2?
2. Raum verlassen: Passt die Animation in jeder Welt, und ist sie nicht zu lang?
3. Levelauswahl Welt 5: Wird das Bild mit jedem Level sichtbar heller, und ruckelt „Der Moment“ auf dem Handy?
4. Letzter Raum Welt 4: Wirkt die Szene mit Träne und Licht, und stört, dass sie beim ersten Mal nicht abkürzbar ist?
5. Dunkelheit: Läuft Welt 4 damit flüssig?
6. Wasser: Sieht es irgendwo noch so aus, als könnte es wegfließen?
7. Zeichnungen Welt 1: Sind sie im Raum jetzt gut genug zu sehen?
8. Skins: Bekommst du Nachglut, Die Wolke und Bambus beim ersten Sammelstück der Welt?
9. Waage und Löschblatt: Reagieren sie erst, wenn das Echo gelandet ist?
10. Koi und Fächer: Stört die Bewegung beim Rätseln?

## Bilder

`docs/screenshots/n12/`: je Strang ein Ordner (`s` Fetzen und Skins, `e` Levelauswahl, `w` Türen bis Koi, `b` Welt 1
und 2, `c` Welt 4 und 5), dazu `karten_uebersicht.png` und drei Bilder aus der APK im Emulator.
