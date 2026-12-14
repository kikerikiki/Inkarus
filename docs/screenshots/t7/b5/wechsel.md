# T7 B5: Wechsel vorher und nachher

Gemessen mit `tools/dev/wechsel_mess.gd` im Fenster (360×640, echtes Tempo, Vulkan Forward Mobile, RTX 4060 Laptop), je Wechsel in einem frischen Prozess, dreimal (kalt) und je Prozess vier Wiederholungen (3 × 3 = 9 Läufe warm). Zeiten sind „Median / schlechtester Wert“.

- **vorher**: Commit `ee9e2c3` (Worktree `build/t7/u/base`). Die Wechsel `raum_w1`, `raum_w2`, `raum_w4` und `levelende` liefen beim ersten Lauf kalt ins Zeitlimit (das Werkzeug tippte zu früh); mit dem verbesserten Werkzeug (1,5 s Wartezeit nach dem Laden) neu gemessen (`vorher_b`), die anderen Zeilen stammen aus dem ersten Lauf (`vorher`).
- **nachher**: Commit `517a927` (Branch `t7-u`), Lauf `nachher2`.
- **Nebenlast**: vorher lief nebenher viel (Median der CPU-Last 32 % und bis 88 %, freier Speicher 0,7 bis 3,2 GB, bis zu 6 Godot-Prozesse inklusive Kikis Editor und Spiel und anderer Agents). Nachher war der Rechner ruhiger (Median 6 %, höchstens 32 %, freier Speicher 5,4 bis 6,1 GB, höchstens ein Godot-Prozess). Der Vergleich der Frame-Zeiten ist deshalb zugunsten von „nachher“ verzerrt. Ein erster Lauf „nachher“ unter ähnlicher Last wie vorher (`nachher.jsonl`, vor dem Vorladen der Karte) zeigte für Titel zur Karte noch 111 / 121 ms längstes Bild, nach dem Vorladen 34 / 35 ms bei ruhigem Rechner und 33 bis 73 ms in einer Stichprobe unter normaler Last. Die Schwarz-Zahlen hängen nicht von der Last ab.
- **schwarz** = mindestens 85 % der Fläche dunkler als Helligkeit 0,14. **längste Folge** = wie viele schwarze Bilder hintereinander. **längstes Bild** = längste Zeit zwischen zwei gezeichneten Bildern im Wechsel (Ruckler); bei 60 Bildern pro Sekunde ist ein gutes Bild 17 ms. Die Messung selbst kostet je Bild etwas Zeit.
- **kalt** = erster Aufruf des Wechsels im Prozess (Schrift, Thema und Menü der Vorbereitung sind schon geladen, die Szene des Wechsels nicht). **warm** = Wiederholung.
- **Dauer** läuft von der Auslösung bis „Szene steht und nichts bewegt sich mehr“. Bei „Raumwechsel“ und „Level-Ende“ zählt die letzte Aktion mit (Inky läuft zum Ausgang): Der Wischer selbst dauert etwa 0,6 s, der Rest ist der Weg. „Finale“, „Abspann beginnt“, „Level-Neustart“ und „Rückkehr aus dem Hintergrund“ haben eine feste Mindestdauer im Werkzeug (0,9 bis 1,5 s), das ist keine Messung des Wechsels.
- Nicht jede Wechselart durchläuft `SceneFade`: Level-Neustart, Raumwechsel, Level-Ende, Finale, Abspann-Beginn und Rückkehr aus dem Hintergrund bleiben in der Szene. Sie stehen in der Tabelle, damit man sieht, dass dort auch vorher kein schwarzes Bild kam, außer bei den Raumwechseln in Welt 1 und 5 (Tintenwisch fast schwarz).

## Ergebnis

- Kein Wechsel zeigt mehr ein schwarzes Bild (nachher überall 0 / 0). Vorher: 1 bis 3 schwarze Bilder bei jedem Szenenwechsel (Blende 0,1 s + 0,1 s in 0,08/0,07/0,06), und 10 bis 12 schwarze Bilder hintereinander (0,2 s) bei jedem Raumwechsel in Welt 1 und 5.
- Die Blende dauert jetzt 0,5 s statt 0,2 s (0,24 s zu, 0,26 s auf, ohne Ladezeit; Vorgabe 0,4 bis 0,6 s). Szenenwechsel sind damit etwa 0,3 s länger als vorher.
- Ruckler im Moment des Wechsels (Aufbau der neuen Szene, liegt hinter der vollen Tinte): Karte 110 bis 160 ms → 34 bis 56 ms, Level 96 bis 150 ms → 40 bis 56 ms, Skin-Auswahl, Einstellungen und Titel unverändert (20 bis 120 ms). Siehe Nebenlast oben.
- Der Ladebildschirm kam in den Messungen nie: Das Laden dauert im Hintergrund weniger als die 0,25 s der Blende (Szene und Bilder sind klein, die Platte schnell). Er ist im Test mit künstlich langem Laden geprüft (`t7_wechsel_view_test.gd`, Beleg `ladebildschirm_karte_zu_level_w3.gif`, `--delay 1.3`). Auf einem langsamen Handy kann er kommen; das ist nicht geprüft.

## Tabelle

| Wechsel | Stand | Läufe kalt/warm | Dauer ms kalt (Median / schlechtester) | Dauer ms warm | schwarze Bilder kalt | schwarze Bilder warm | längste Folge schwarz (warm, schlechtester) | längstes Bild ms (warm, schlechtester) |
|---|---|---|---|---|---|---|---|---|
| App-Start (leerer Baum bis Titel) | vorher | 3/9 | 138 / 181 | 135 / 152 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 23 |
| App-Start (leerer Baum bis Titel) | nachher | 3/9 | 128 / 138 | 106 / 117 | 0 / 0 | 0 / 0 | 0 / 0 | 21 / 23 |
| Titel zur Bildfolge (Intro, Anfang) | vorher | 3/9 | 215 / 216 | 213 / 215 | 2 / 3 | 2 / 3 | 2 / 3 | 22 / 23 |
| Titel zur Bildfolge (Intro, Anfang) | nachher | 3/9 | 528 / 535 | 522 / 535 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 24 |
| Titel zur Karte | vorher | 3/9 | 320 / 349 | 247 / 285 | 2 / 2 | 1 / 2 | 1 / 2 | 134 / 161 |
| Titel zur Karte | nachher | 3/9 | 521 / 535 | 522 / 536 | 0 / 0 | 0 / 0 | 0 / 0 | 34 / 35 |
| Bildfolge zu Ende zur Karte | vorher | 3/9 | 549 / 570 | 486 / 515 | 3 / 3 | 3 / 3 | 3 / 3 | 111 / 138 |
| Bildfolge zu Ende zur Karte | nachher | 3/9 | 786 / 786 | 786 / 806 | 0 / 0 | 0 / 0 | 0 / 0 | 35 / 40 |
| Karte: Welt wechseln | vorher | 3/9 | 702 / 716 | 702 / 717 | 0 / 0 | 0 / 0 | 0 / 0 | 97 / 109 |
| Karte: Welt wechseln | nachher | 3/9 | 702 / 716 | 702 / 717 | 0 / 0 | 0 / 0 | 0 / 0 | 89 / 95 |
| Karte zur Skin-Auswahl | vorher | 3/9 | 585 / 771 | 216 / 236 | 1 / 2 | 1 / 2 | 1 / 2 | 67 / 73 |
| Karte zur Skin-Auswahl | nachher | 3/9 | 807 / 813 | 521 / 550 | 0 / 0 | 0 / 0 | 0 / 0 | 66 / 72 |
| Skin-Auswahl zur Karte | vorher | 3/9 | 251 / 265 | 228 / 254 | 1 / 1 | 1 / 2 | 1 / 2 | 112 / 126 |
| Skin-Auswahl zur Karte | nachher | 3/9 | 535 / 536 | 522 / 536 | 0 / 0 | 0 / 0 | 0 / 0 | 34 / 38 |
| Titel zu Einstellungen | vorher | 3/9 | 216 / 216 | 213 / 234 | 1 / 2 | 2 / 2 | 2 / 2 | 22 / 22 |
| Titel zu Einstellungen | nachher | 3/9 | 536 / 536 | 533 / 548 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 24 |
| Einstellungen zum Titel | vorher | 3/9 | 236 / 252 | 235 / 239 | 2 / 2 | 1 / 2 | 1 / 2 | 113 / 127 |
| Einstellungen zum Titel | nachher | 3/9 | 514 / 515 | 522 / 523 | 0 / 0 | 0 / 0 | 0 / 0 | 118 / 124 |
| Level-Ende (Siegesschirm, Fetzen) | vorher | 3/9 | 716 / 725 | 686 / 697 | 0 / 0 | 0 / 0 | 0 / 0 | 34 / 36 |
| Level-Ende (Siegesschirm, Fetzen) | nachher | 3/9 | 706 / 717 | 703 / 708 | 0 / 0 | 0 / 0 | 0 / 0 | 35 / 42 |
| Finale (Bildfolge über dem Level) | vorher | 3/9 | 917 / 918 | 904 / 916 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Finale (Bildfolge über dem Level) | nachher | 3/9 | 904 / 907 | 917 / 917 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Abspann beginnt | vorher | 3/9 | 1501 / 1522 | 1517 / 1520 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 24 |
| Abspann beginnt | nachher | 3/9 | 1501 / 1501 | 1506 / 1522 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 26 |
| Abspann zur Karte | vorher | 3/9 | 285 / 299 | 250 / 251 | 1 / 2 | 1 / 1 | 1 / 1 | 135 / 144 |
| Abspann zur Karte | nachher | 3/9 | 557 / 562 | 528 / 537 | 0 / 0 | 0 / 0 | 0 / 0 | 131 / 133 |
| Rückkehr aus dem Hintergrund (nur simuliert) | vorher | 3/9 | 904 / 918 | 904 / 918 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Rückkehr aus dem Hintergrund (nur simuliert) | nachher | 3/9 | 904 / 904 | 905 / 919 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 25 |
| Karte zum Level, Welt 1 | vorher | 3/9 | 272 / 286 | 236 / 238 | 1 / 2 | 1 / 2 | 1 / 2 | 113 / 128 |
| Karte zum Level, Welt 1 | nachher | 3/9 | 536 / 549 | 535 / 550 | 0 / 0 | 0 / 0 | 0 / 0 | 56 / 61 |
| Raumwechsel, Welt 1 | vorher | 3/9 | 1939 / 1941 | 1966 / 1980 | 10 / 11 | 12 / 12 | 12 / 12 | 24 / 25 |
| Raumwechsel, Welt 1 | nachher | 3/9 | 1953 / 1953 | 1954 / 1987 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 24 |
| Level-Neustart, Welt 1 | vorher | 3/9 | 903 / 917 | 913 / 913 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 24 |
| Level-Neustart, Welt 1 | nachher | 3/9 | 903 / 904 | 916 / 917 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 24 |
| Karte zum Level, Welt 2 | vorher | 3/9 | 299 / 305 | 219 / 239 | 1 / 1 | 1 / 2 | 1 / 2 | 98 / 114 |
| Karte zum Level, Welt 2 | nachher | 3/9 | 522 / 536 | 522 / 536 | 0 / 0 | 0 / 0 | 0 / 0 | 47 / 49 |
| Raumwechsel, Welt 2 | vorher | 3/9 | 2350 / 2371 | 2355 / 2389 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 25 |
| Raumwechsel, Welt 2 | nachher | 3/9 | 2349 / 2370 | 2334 / 2383 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 26 |
| Level-Neustart, Welt 2 | vorher | 3/9 | 905 / 916 | 914 / 916 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 29 |
| Level-Neustart, Welt 2 | nachher | 3/9 | 905 / 917 | 904 / 920 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Karte zum Level, Welt 3 | vorher | 3/9 | 305 / 335 | 215 / 229 | 1 / 2 | 1 / 2 | 1 / 2 | 99 / 112 |
| Karte zum Level, Welt 3 | nachher | 3/9 | 521 / 529 | 515 / 522 | 0 / 0 | 0 / 0 | 0 / 0 | 41 / 43 |
| Raumwechsel, Welt 3 | vorher | 3/9 | 2251 / 2285 | 2248 / 2285 | 0 / 0 | 0 / 0 | 0 / 0 | 25 / 32 |
| Raumwechsel, Welt 3 | nachher | 3/9 | 2251 / 2251 | 2229 / 2250 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 26 |
| Level-Neustart, Welt 3 | vorher | 3/9 | 918 / 919 | 904 / 918 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 25 |
| Level-Neustart, Welt 3 | nachher | 3/9 | 904 / 905 | 904 / 918 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Karte zum Level, Welt 4 | vorher | 3/9 | 285 / 306 | 237 / 265 | 1 / 1 | 2 / 3 | 2 / 3 | 127 / 150 |
| Karte zum Level, Welt 4 | nachher | 3/9 | 515 / 536 | 536 / 537 | 0 / 0 | 0 / 0 | 0 / 0 | 52 / 56 |
| Raumwechsel, Welt 4 | vorher | 3/9 | 2202 / 2203 | 2202 / 2217 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 26 |
| Raumwechsel, Welt 4 | nachher | 3/9 | 2203 / 2217 | 2202 / 2219 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 26 |
| Level-Neustart, Welt 4 | vorher | 3/9 | 904 / 917 | 916 / 917 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 26 |
| Level-Neustart, Welt 4 | nachher | 3/9 | 917 / 918 | 912 / 918 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 23 |
| Karte zum Level, Welt 5 | vorher | 3/9 | 300 / 320 | 216 / 224 | 1 / 2 | 1 / 2 | 1 / 2 | 96 / 110 |
| Karte zum Level, Welt 5 | nachher | 3/9 | 522 / 535 | 517 / 522 | 0 / 0 | 0 / 0 | 0 / 0 | 40 / 45 |
| Raumwechsel, Welt 5 | vorher | 3/9 | 1918 / 1930 | 1882 / 1938 | 12 / 12 | 10 / 12 | 10 / 12 | 24 / 26 |
| Raumwechsel, Welt 5 | nachher | 3/9 | 1937 / 1939 | 1931 / 1954 | 0 / 0 | 0 / 0 | 0 / 0 | 24 / 25 |
| Level-Neustart, Welt 5 | vorher | 3/9 | 903 / 917 | 903 / 917 | 0 / 0 | 0 / 0 | 0 / 0 | 22 / 24 |
| Level-Neustart, Welt 5 | nachher | 3/9 | 905 / 917 | 916 / 918 | 0 / 0 | 0 / 0 | 0 / 0 | 23 / 24 |
| Level zur Karte, Welt 1 | vorher | 3/9 | 283 / 532 | 236 / 262 | 1 / 2 | 2 / 2 | 2 / 2 | 114 / 135 |
| Level zur Karte, Welt 1 | nachher | 3/9 | 535 / 536 | 521 / 540 | 0 / 0 | 0 / 0 | 0 / 0 | 36 / 39 |
| Level zur Karte, Welt 3 | vorher | 3/9 | 288 / 334 | 235 / 249 | 2 / 2 | 2 / 2 | 2 / 2 | 122 / 126 |
| Level zur Karte, Welt 3 | nachher | 3/9 | 515 / 515 | 522 / 535 | 0 / 0 | 0 / 0 | 0 / 0 | 37 / 38 |
| Level zur Karte, Welt 5 | vorher | 3/9 | 271 / 299 | 233 / 251 | 1 / 2 | 1 / 2 | 1 / 2 | 125 / 143 |
| Level zur Karte, Welt 5 | nachher | 3/9 | 514 / 535 | 527 / 536 | 0 / 0 | 0 / 0 | 0 / 0 | 37 / 46 |

## Gewolltes Schwarz (bleibt, ist kein Wechsel)

Gesucht in `scripts/` (Farben, Shader, `dark`, `end`), je mit Grund:

1. **Abschlussraum von Welt 4 (`end: dark`)**: Das Dunkel schließt sich um Inky, die Träne bleibt allein stehen (`LevelAnimator._dark_end`, `RainArt.dark_death`, Shader `dark_death_tint`). Die Stimmung der Trauer (Masterplan). Unverändert.
2. **Tod durch das Dunkel (`dark`) und der Dunkelfresser (`eater_dark`)** in Räumen mit Dunkelheit (`d` und `dark:` im Raumkopf): Das Dunkel ist die Mechanik dieser Räume.
3. **Dunkler Rand in Welt 4 (`WorldTheme.dark_frame`)** und die dunkle Mitte der Karte von Welt 2 (Glut, dunkle Ecken): Teil des Bildes, nie das ganze Bild.
4. **Die Tintenfiguren selbst** (Inky, Wände der Welt 5, Tintenfüllungen): schwarz, aber nie ein ganzer Bildschirm.
5. **Stille Szenen (`SilentScene`)** dunkeln das Bild nicht ab.

Alles andere Schwarz war ein Wechsel und ist ersetzt: die Szenenblende (`SceneFade`, vorher fast schwarz 0,08/0,07/0,06), der Tintenwisch in Welt 1 und 5 (`InkWipe`, 0,078/0,078/0,086) und das Holz hinter der Schriftrolle in Welt 2 (`ScrollWipe.GROUND`, 40/26/14). Außerdem die Löschfarbe des Fensters (vorher Godot-Grau 0,30, in der Messung 4 Bilder lang vor dem Titel).

## App-Start und Android

- Im Projekt: `application/boot_splash/bg_color` = Papier (#F4EEDD), `show_image` aus (kein Godot-Logo); `rendering/environment/defaults/default_clear_color` = Papier. Auf dem Desktop zeigt das Fenster ab dem ersten Bild Papier (`app_start_fenster_papier.png`, Bildschirmaufnahme des Fensters, nur das Fensterinnere), danach der Titel (`app_start.gif`, vom Werkzeug gefilmt, beginnt beim leeren Baum).
- **Android hat zusätzlich ein eigenes Startfenster**, das vor Godot erscheint (die App-Vorlage, bei Android 12 und neuer mit Symbol auf Hintergrundfarbe). Das kann ich von hier aus nicht ändern und nicht prüfen. Was ich weiß und was nicht:
  - `game/export_presets.cfg` (nur im Haupt-Checkout) hat `gradle_build/use_gradle_build=false`: Es wird die fertige Vorlage exportiert. Dann gibt es in den Exporteinstellungen keine Option für die Farbe dieses Startfensters.
  - Ändern geht nur mit einem Gradle-Build: im Editor `Projekt > Android-Build-Vorlage installieren`, in der Vorlage (`android/build/res/values/`, Thema des Startfensters, Hintergrundfarbe) die Farbe auf `#F4EEDD` setzen, und in den Exporteinstellungen `Gradle-Build verwenden` einschalten. Der Ordner `android/build` gehört dann ins Repo (oder wird in der Codemagic-Pipeline erzeugt, siehe `codemagic.yaml`).
  - Ob Godot 4.6 für das Startfenster den Wert aus `boot_splash/bg_color` übernimmt, weiß ich nicht sicher. Auf einem Gerät prüfen: App aus dem Hintergrund neu starten und den ersten halben Moment ansehen.
- Nicht geprüft: nichts davon auf einem echten Handy.

## Belege

- `blende_je_welt.png`: Kontaktbogen der Blende je Welt (Karte zum Level, Bilder im Abstand von 50 ms bis 670 ms, fester Takt 60 B/s).
- `levelwechsel_karte_zu_level_w2.gif`, `raumwechsel_w1.gif`, `raumwechsel_w5.gif`, `ladebildschirm_karte_zu_level_w3.gif`, `bildfolge_anfang.gif`, `bildfolge_ende.gif`, `app_start.gif`, `app_start_fenster_papier.png`. Die GIFs sind aus Filmen im festen Takt (`--write-movie`, `tools/dev/wechsel_film.sh`), kleiner als 3 MB. Der Takt im GIF ist nicht die Messung.
- Das Innere der Bildfolge (Überblendung zwischen den Bildern, Platzhalter) gehört zu Strang G und ist nicht angefasst; `bildfolge_anfang.gif` zeigt die Blende davor, `bildfolge_ende.gif` die danach.
