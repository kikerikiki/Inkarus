# Bericht Lauf N13: Abspann als Film und neues Endbild

Aufgesetzt auf N12 (`b399cf90`). Teststufe 1, kein Solver-Lauf. Räume, Regeln, Solver und Lösungen sind unverändert.

## Kurz

- Beide Teile sind gebaut: das neue letzte Bild der Schluss-Bildfolge und der Abspann als Film mit Text und Musik.
- Film und Musik liegen nach 85 s zwischen 0,006 s und 0,026 s auseinander (vier Messungen, erlaubt 0,15 s).
- APK: 76 580 929 Byte, +15,67 MB gegenüber N12 (60 909 406). Erlaubt waren +17 MB.
- Mit dem alten Abspann entfallen auch das fertige Bild „Neuer Morgen“ davor und das leere Blatt danach. Das ist eine
  Entscheidung für dich (siehe unten).
- Für die Schrift Caveat Brush liegt kein Lizenztext bei.
- Auf einem echten Handy ist nichts geprüft, auch nicht im Emulator. Geprüft ist am Rechner auf dem Export-Paket und
  an der APK-Datei.

## Teil 1: Neues Endbild

| Punkt | Stand | Anmerkung |
|---|---|---|
| Film ersetzt das letzte Bild | gemacht | „Bild 20“ ist Bild 4 der Folge `finale`. `finale/04.ogv` ist die gelieferte `20.ogv`, byte-gleich |
| Standbild | gemacht | `04.png` und `04_ende.png` sind die gelieferte `20.png`, byte-gleich |
| läuft einmal, bleibt stehen | gemacht | 12,0 s, kein Neustart, danach das Endbild; im Editor und auf dem Export-Paket geprüft |
| Text, Musik, Ablauf unverändert | gemacht | `story.json` ist nicht berührt |
| andere 19 Bilder unverändert | gemacht | gegen `b399cf90` verglichen |
| alte Dateien aus dem Export | gemacht | gleiche Dateinamen, die alten Fassungen liegen nur noch in der Git-Geschichte |

Was dabei auffiel:

- Der alte Film war 640 × 1110 und 14 s lang, der neue ist 900 × 1560 und 12 s. Das Seitenverhältnis ist gleich, der
  Einbau ist unverändert. In `story.json` steht beim letzten Bild weiter `dauer: 14`; der Wert wird für das letzte Bild
  nicht gelesen und blieb deshalb stehen.
- Das Vorschaubild `04_klein.png` und das unscharfe Randbild `04_rand.png` gab es nur als Dateien, ein Werkzeug dafür
  liegt nicht im Repo. Beide sind aus dem neuen Bild nachgebaut (`tools/dev/n13_a_rand_ableiten.gd` rechnet wie das
  Spiel).
- Das letzte Bild des Films weicht vom gelieferten Standbild im Mittel um 3,5 von 255 ab (Kodierung des Films). Beim
  Übergang vom Film zum Standbild kann das als ganz leichter Sprung zu sehen sein.

## Teil 2: Abspann

| Punkt | Stand | Anmerkung |
|---|---|---|
| Film bildfüllend in der Höhe, nie verzerrt | gemacht | breiter Schirm: Schwarz an den Seiten; schmaler Schirm: seitlich beschnitten |
| Musik startet mit dem Film, einmal | gemacht | andere Musik ist aus; danach läuft die Musik der Karte wie üblich |
| Text an der Abspielzeit der Musik | gemacht | deutsch und englisch, 0,9 s ein und aus, höchstens 72 % der Filmbreite |
| Farbe, Schein, Schrift | gemacht | `#fcf6e6`, Caveat Brush; der Schein ist aus sechs weichen Schichten gebaut, kein echter Weichzeichner |
| Titelblock | gemacht | „Inkarus“ 110, „Tales of Ink“ 46, Credits-Zeile 34 |
| nach 90 s weiter wie bisher | gemacht | zur Weltkarte als Übersicht |
| Überspringen | gemacht | beim ersten Mal kein Knopf, Tippen tut nichts; danach Knopf nach 3 s |
| Namen und Hinweise des alten Abspanns | nichts zu verschieben | `credits.txt` enthielt nur „Inkarus“ und einen Platzhalter. Es gibt keine Lizenzen-Zeile |
| aus dem Menü wieder ansehbar | gemacht | neue Zeile „Abspann ansehen“ in den Einstellungen, sichtbar erst nach dem ersten ganzen Ansehen |
| alte Dateien aus dem Export | gemacht | `credits.txt`, `credits_en.json`, `textures/ende/*`, `scripts/ui/end_scroll.gd` |

Was der alte Abspann war: Im echten Spiel lief nach dem letzten Raum von Welt 5 die Bildfolge `finale`, dann der
`EndScroll` (fertiges Bild, darüber der rollende Text, dann das leere Blatt), dann die Weltkarte. Der Film ersetzt den
`EndScroll`. Die Übersicht mit Sternen und Fetzen in `world_map.gd` war schon vor dem Lauf im echten Spiel nicht
erreichbar und ist unverändert.

Das Spielstandformat ist unverändert. „Ganz gesehen“ steht als Notiz `abspann:ganz` im vorhandenen Notizfeld; ein
alter Spielstand lädt ohne Fehler. „Fortschritt löschen“ setzt es zurück.

### Messung Film gegen Musik

Echtzeit, mit Fenster, auf dem Export-Paket. Filmzeit ist `stream_position` des Films, Musikzeit die Abspielzeit der
Musik abzüglich der Ausgabelatenz.

| Lauf | Film | Musik | Abstand bei 85 s | größter Abstand im Lauf |
|---|---|---|---|---|
| 1 (Strang, Beispiel-Vorgaben) | 85,067 s | 85,041 s | +0,026 s | 0,031 s |
| 2 | 85,044 s | 85,050 s | −0,006 s | 0,051 s |
| 3 | 85,056 s | 85,047 s | +0,009 s | 0,063 s |
| 4 (Gesamtstand, Kikis Vorgaben) | 85,034 s | 85,057 s | −0,023 s | 0,115 s |

In Lauf 4 hat das Spiel den Film einmal an die Musik angeglichen (ab 0,10 s Abstand). Die Läufe 1 bis 3 liefen vor der
Nacharbeit am Schein; an der Zeitnahme hat sie nichts geändert.

## Entscheidungen für dich

1. **Fertiges Bild und leeres Blatt entfallen.** Der alte Ablauf zeigte vor dem rollenden Text das fertige Bild „Neuer
   Morgen“ und danach das leere Blatt mit dem ersten Strich. Beides gehörte zum `EndScroll` und ist mit ihm weg. Der
   Code liegt noch im Repo (nicht mehr im Export), es lässt sich also vor oder nach dem Film wieder einbauen.
2. **Lizenztext für Caveat Brush fehlt.** Die Schrift ist neu im Spiel. Heruntergeladen wurde nichts. Wenn die Lizenz
   einen Text in der App verlangt, muss er von dir kommen (nach `game/fonts/`, dazu ein Eintrag im `include_filter`).
3. **„Abspann ansehen“ steht in den Einstellungen.** Bisher gab es keine Stelle, an der der Abspann wieder ansehbar
   war. Die Zeile ist die kleinste eindeutige Stelle.
4. **Kein Ausblenden am Ende.** Nach 90 s hält der Film 1 s auf dem letzten Bild, dann wechselt die Szene direkt zur
   Weltkarte.
5. **Übersicht mit Sternen und Fetzen** nach dem Finale ist im echten Spiel nicht erreichbar (schon vor N13). Soll sie
   nach dem Film kommen oder entfallen?

## Was nicht passt

- Der Umbruch des ersten Textblocks (8 s) weicht von der Referenz ab: gleiche Zeilenzahl, andere Trennstellen. Die
  Breite von 72 % ist eingehalten.
- Der Schein ist etwas schmaler und weniger gleichmäßig als in der Referenz. Auf dem hellen Papier bei 8 s ist der
  Text lesbar.
- In den 9:16-Bildern stehen links und rechts je etwa 16 px Schwarz, weil der Film (540 × 990) etwas schmaler ist als
  9:16.
- Zeilenabstand und Höhe der Leerzeile im Titelblock sind nach der Referenz geschätzt; der Auftrag nennt sie nicht.

## Deine `game/export_presets.cfg`

Geändert, Sicherung in `build/n13/export_presets.cfg.vor_n13`:

- `include_filter`: `data/credits.txt,` gestrichen.
- `exclude_filter`: angehängt `textures/ende/*`, `data/credits_en.json`, `scripts/ui/end_scroll.gd`,
  `data/credits.txt`.

Dasselbe steht in `export_presets.example.cfg` und `export_presets.ci.cfg`.

## Prüfung

Teststufe 1 auf dem zusammengeführten Stand, 781 s für den Hauptlauf, dazu etwa 6 min für Wiederholungen.

| Test | Ergebnis |
|---|---|
| `start_rauchtest` | 11 OK |
| `n13_a_view_test` | 22 OK (Export-Paket: 20 OK, der Git-Vergleich entfällt dort) |
| `n13_b_view_test` | 138 OK (Export-Paket deutsch 138 OK, englisch 138 OK) |
| `t8_musik_view_test` | 126 OK |
| `flow_test` | 329 OK |
| `i18n_view_test` | 77 OK, `i18n_check` grün |
| `n5_s_view_test` | 59 OK |
| `story_test` | 68 OK in zwei Wiederholungen; im ersten Lauf einmal 1 FAIL („Ein Tap geht zum nächsten Bild“, finale) |
| `bilder_view_test`, `picture_view_test`, `pinsel_view_test` | 108, 27, 58 OK (mit `--fixed-fps 60`) |
| `safe_area_test` | 0 Fehler |
| `n12_e_view_test`, `n12_s_view_test`, `n8_r_view_test`, `titel_view_test` | 167, 90, 136, 132 OK |
| `t7_geschichte_view_test` | 82 OK, 2 FAIL: beide schon auf `b399cf90` rot (Intro Bild 2, Skin-Namen) |
| `export_vollstaendig_test` an der APK | OK |

- Der eine Fehler im `story_test` trat nur im ersten Lauf auf und ließ sich nicht wiederholen (einzeln auf beiden
  Strängen und zweimal auf dem Gesamtstand grün). Die Ursache ist nicht geklärt; ich halte es für eine Frage der
  Ladezeit im Test, belegt ist das nicht.
- Die Vollständigkeitsprüfung war zuerst rot: Der nicht mehr aufgerufene `EndScroll` nannte Dateien, die jetzt
  ausgeschlossen sind. Er ist deshalb selbst aus dem Export genommen.
- Diff-Wächter `git diff --stat b399cf90 -- game/levels/rooms tools/solver tools/dev/solutions.json`: leer.
- Die APK enthält `textures/abspann/abspann.ogv` (10 381 295 Byte), die Musik, `data/abspann_texte.json`, die Schrift
  und `finale/04.ogv` (4 132 371 Byte); `credits`, `erster_strich` und `end_scroll` sind nicht mehr darin.
- Die APK ist wie bisher nur debug-signiert.
- Nicht geprüft: Abspielen der beiden Filme auf einem Handy. Sie sind größer als die bisherigen Filme (900 × 1560 bei
  30 Bildern/s); ob ein älteres Handy sie flüssig abspielt, zeigt erst der Spieltest.

## Spieltest-Liste

1. Letzten Raum von Welt 5 lösen: Bildfolge, letztes Bild läuft als Film einmal durch und bleibt stehen. Ruckelt es?
2. Danach startet der Abspann: Film und Musik zusammen, keine andere Musik.
3. Tippen während des ersten Abspanns tut nichts, kein Knopf.
4. Texte: zur richtigen Zeit, lesbar auf dem hellen Papier am Anfang, nichts abgeschnitten.
5. Titel am Ende: „Inkarus“, „Tales of Ink“, Credits-Zeile.
6. Nach dem Abspann: Weltkarte als Übersicht, Musik der Karte läuft wieder.
7. Einstellungen: Zeile „Abspann ansehen“ ist da; dort erscheint nach 3 s „Überspringen“.
8. Sprache auf Englisch: Texte und Knopf englisch.
9. Handy quer zur Norm (sehr schmal oder Tablet): Film nicht verzerrt.
10. Notizen: Die Schluss-Bildfolge zeigt als letztes Bild das neue.

## Bilder

Alle in `docs/screenshots/n13/`, vom Export-Paket, 1080 × 1920 (schmal 1080 × 2520, breit 1080 × 1440).

- Abspann deutsch: `abspann_de_08.jpg`, `_17`, `_24`, `_31`, `_42_5` (ohne Text, zwischen zwei Blöcken), `_52`, `_70`,
  `_78`, `_85`
- Abspann englisch: `abspann_en_08.jpg`, `abspann_en_85.jpg`
- Schmal und breit bei 52 s: `abspann_schmal_9x21_52.jpg`, `abspann_breit_3x4_52.jpg`
- Schluss-Bildfolge, letztes Bild: `bildfolge_20_anfang.jpg`, `bildfolge_20_mitte.jpg`, `bildfolge_20_ende.jpg`
  (aufgenommen im Galeriemodus, deshalb steht oben „Überspringen“)
