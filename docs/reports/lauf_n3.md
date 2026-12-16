# Bericht Lauf N3: Kikis Handy-Test, Englisch, Titel für jede Bildschirmgröße

Zweig `redo/rooms`, Basis nach N2: `c3022da`. Teststufe 1. Keine Regel und kein Raum geändert: Der Diff gegen
`c3022da` für `game/levels/rooms`, `tools/solver` und `tools/dev/solutions.json` ist leer. Kikis Spielstand ist
unangetastet (2567 Byte, 14.12.2026 14:03, Version 9). Nichts auf einem echten Handy geprüft.

Arbeitsweise: vier Stränge parallel mit dem Subagent „darstellung“, jeder in einem eigenen Worktree. A: Teile 1, 2
und 7. B: Teile 3 und 4. C: Teile 5 und 6. D: Teil 8, in zwei Durchgängen: der zweite nach dem Zusammenführen,
für Titel, Notizen und Abschluss-Bildschirm. Danach der test-laeufer in Stufe 1. Entscheidungen stehen in
`docs/DECISIONS.md` unter „## Lauf N3“.

## Was du entscheiden oder wissen solltest

1. **Das neue Intro ist 26,07 s lang, nicht 26,2 s.** Ich habe es mit ffprobe nachgemessen. Die Musik schaltet
   weiter bei 26,2 s auf die Schleife, das letzte Introbild steht also etwa 0,13 s, in den Tests 0,13 bis 0,24 s.
   In N2 waren es 0,05 s. Ein Intro mit voller Länge würde das beheben.
2. **Die größeren Titelvideos machen die Bild-Musik-Abstimmung am PC unruhiger.** Sie haben 960×1760 statt
   720×1280, also 1,8-mal so viele Bildpunkte. Ergebnis von `titel_view_test` am PC ohne Fenster:
   - Nach N2 lag der Abstand bei 0,06 bis 0,155 s, einer von drei Läufen war rot (Grenze 0,15 s).
   - Nach N3 liegt er bei 0,02 bis 0,41 s, vier von vier Läufen waren rot, jeweils an einer anderen Stelle (Intro,
     Schleife oder Standbild am Ende).
   Ob das auf dem Handy sichtbar wird, ist offen (Spieltest-Liste Punkt 2). Ich habe nichts geändert. Falls es
   stört: Videos mit geringerer Bitrate oder etwas kleinerer Leinwand.
3. **Ton am iPhone:** Die Einstellung steht jetzt ausdrücklich auf Ambient mit `mix_with_others`. Sonst habe ich
   nichts gefunden, was den Ton verhindert. Am wahrscheinlichsten war der Lautlos-Schalter. **Kiki prüft am
   iPhone:** Lautlos-Schalter aus (Glocke nicht durchgestrichen), Lautstärke hoch, dann Titelmusik und den Ton
   beim Antippen hören. Bei eingeschaltetem Lautlos-Schalter bleibt das Spiel jetzt absichtlich still.
4. **Heftseiten im Raum:** Die Seite wird auf die **Breite** des großen Blatts eingepasst. Das Blatt ist schmaler
   (Seitenverhältnis 0,56) als die Seite (0,75), deshalb bleibt oben und unten je ein Rand von etwa 200 px. Würde
   man auf die Höhe einpassen, würden die Seiten 8 und 13 seitlich abgeschnitten. Das umzustellen wäre eine Zeile.
5. **In fast keinem Raum unsichtbar:** Nur in w01_12_01 und w01_12_05 sieht man fast nichts von der Zeichnung. Auf
   9:16 sind es 4 % der Strichpixel, auf 9:19,5 in w01_12_01 14 %. Die Zeichnung von Seite 12 besteht nur aus ein
   paar Strichen unten, und der Raum deckt sie zu. Liste unten.
6. **Englisch, unsicher übersetzt** (auch in der Spalte „Anmerkung“ von `docs/uebersetzung.csv`):
   - Levelnamen: Zorn = Wrath, Fundstücke = Finds, Frische Tusche = Fresh Ink, Leere = Emptiness.
   - Erklärkarten: Riss = Tear, Notizzettel = Paper Slip, Zurückholen = Taking Back, dritter Stern = Drop.
   - Regen: „verlaufen“ = bleed.
   - Abspann: „Ende. Diesmal von ihm selbst.“ = „The end. This time, in his own hand.“
   - Englische Erklärkarten haben höchstens 12 Wörter, damit die Karten nicht höher werden als auf Deutsch.
7. **„Ritter“ im deutschen Text:** In zwei deutschen Hinweisen (`MSG_DRAG_AWAY`, `MSG_DRAG_BACK`) steht noch der
   alte Figurenname „Ritter“, auf Englisch „Inky“. Ich habe den deutschen Text nicht geändert. Du kannst ihn in der
   CSV ausbessern.
8. **Abspann:** Der deutsche Abspann war schon Platzhalter, der englische ist es auch (`credits_en.json`).
9. **Lizenz der Schrift** (wie in N2): In deiner `game/export_presets.cfg` fehlt im `include_filter` (Zeile 23)
   noch `,fonts/OFL_ReenieBeanie.txt`. Für `build/n3.apk` habe ich das nur in der Kopie für den Bau ergänzt.
10. **Echos bei hellen Skins:** Bei Origami, Brief und Erster Skizze ist das nasse Echo jetzt hell mit Rand in der
    Skin-Farbe statt eines dunklen Kleckses. Es bleibt durch Rand und Schildchen lesbar, hat aber weniger Kontrast.
    Altes Echo (Welt 5) und Regenform (Welt 4) wirken blass, weil ihre Vorlagen durchscheinend sind.

## 1. „Feedback geben“ raus

Entfernt sind:
- der Knopf im Abschluss-Bildschirm samt Signal;
- `_open_feedback` in `puzzle_level.gd`;
- `feedback_menu.gd/.tscn`;
- das Bild dazu;
- der Eintrag „Absenden/Auslassen“ in `ui_kit.gd`.

Das Label `LevelHud.feedback` bleibt: Es zeigt Einblendungen wie „Zu weit“ und hat mit dem Knopf nichts zu tun.
Der Abschluss-Bildschirm ist ein Papier, das sich um seinen Inhalt legt. Es mussten keine Abstände nachgezogen
werden. Belege: `docs/screenshots/n3/a/abschluss_ohne_feedback_*.png`, englisch
`docs/screenshots/n3/d/abschluss_en_*.png`.

## 2. Titel für jede Bildschirmgröße

Intro, Schleife und Standbild sind ersetzt. Das Standbild liegt als WebP vor (122 kB, Qualität 90), wie seit T8
alle Standbilder. Maßstab = min(Breite/720, Höhe/1280), das ganze 960×1760-Video sitzt mittig. Den Text setzt das
Spiel bei 93,5 % der Höhe des sicheren Bereichs, in 7 % seiner Breite. Liegt er in der Safe Area des Geräts, rückt
er nach oben. Das Zahnrad bleibt oben rechts in der Safe Area.

| Format | Fenster | Sicherer Bereich | Video |
|---|---|---|---|
| 9:16 | 1080×1920 | (0, 0), 1080×1920 | (−180, −360), 1440×2640 |
| 9:19,5 | 1179×2556 | (0, 230), 1179×2096 | (−196,5, −163), 1572×2882 |
| 9:22 | 1080×2640 | (0, 360), 1080×1920 | (−180, 0), 1440×2640 |
| 3:4 | 1536×2048 | (192, 0), 1152×2048 | (0, −384), 1536×2816 |

In allen vier Formaten liegt der sichere Bereich ganz im Bild, und es bleibt kein leerer Streifen. Das prüft
`titel_view_test` jetzt für die vier Formate. Die Füllfarbe `#7d849c` wird nie sichtbar. Die Schleife ist genau
8,000 s lang bei 30 fps, zum Intro siehe oben. Belege: `docs/screenshots/n3/a/titel_<format>_intro_6s.png` und
`_schleife.png`. Bei 6 s im Intro steht noch kein Text, der erscheint erst in der Schleife.

## 3. Heftseiten im Raum

- **Ebene:** Die neue Hintergrund-Ebene `drawing` (`game/scripts/puzzle/sheet_drawing.gd`) liegt über dem Grund.
  Wie der Grund ist sie fest am Bildschirm.
  - Auf dem Blatt hat sie 80 % Deckkraft, im Feld des Raums 35 %.
  - Wände, Schraffur, Objekte, Echos und Inky liegen darüber.
  - In w01_12 liegt sie über dem Tintenfresser-Grund.
  - In Level 13 deckt das gerissene Blatt das Feld zu. Dort liegt die Zeichnung zusätzlich mit 35 % direkt über
    dem Blatt und unter der Wand.
- **Dateien:** `game/textures/map/heftseiten/zeichnung/` (die Zeichnungen, auch 06_en und 12_en) und
  `game/textures/map/heftseiten/en/` (die englischen Heftseiten 6 und 12).
- **Zettel:** Der Zettel unten im Raum ist entfernt, samt Antippen und Großansicht (`page_slip.gd`).
- **Levelkarte:** unverändert.
- **Belege:** `docs/screenshots/n3/b/` zeigt Räume aus Level 1, 4, 8, 12 und 13 auf 9:16 und 9:19,5. Von Level 12
  sind Raum 1 und 5 dabei, von Level 13 Raum 1 und 3.

**Erkennt man die Zeichnung in jedem Raum?** Gemessen in allen 41 Räumen von Welt 1, auf beiden Formaten, je mit
und ohne Zeichnung gerendert. Gezählt ist der Anteil der Strichpixel, die nicht verdeckt sind. Die volle Tabelle
steht in `docs/screenshots/n3/b/messung_sichtbarkeit.md`.

| Sichtbar | Räume |
|---|---|
| fast nichts (unter 12 %) | w01_12_01 (4 % auf 9:16, 14 % auf 9:19,5), w01_12_05 (4 % auf 9:16) |
| wenig (12 bis 30 %, aber erkennbar) | 9:16: w01_07_02 21 %, w01_09_03 24 %, w01_11_01 28 % · 9:19,5: w01_11_01 15 %, w01_11_03 26 %, w01_07_02 27 %, w01_13_01 27 % |
| gut (30 bis 100 %) | alle übrigen |

Die Seiten 1, 5, 6, 9, 11 und 12 haben sehr wenig Zeichnung, nur 1 bis 5 % der Seitenfläche. Dort ist auch bei
hohem Anteil nur wenig zu sehen.

## 4. Notizen

- **Bildfolgen:** Die Bildfolgen stehen ohne Überschriften da, nur in ihrer Reihenfolge.
- **Heftseiten:** Eine Seite erscheint, sobald man einen Raum des Levels betritt. `puzzle_level.gd` ruft dazu
  `GameState.mark_page` auf.
- **Alte Spielstände:** Der Spielstand kennt „betreten“ nicht. Ein Level-Eintrag entsteht erst mit einem
  geschafften Raum. Beim Laden gilt deshalb jedes Level von Welt 1 mit einem Eintrag als betreten
  (`_pages_from_progress`). Ein Level, in dem nur der erste Raum offen war, bekommt seine Seite beim nächsten
  Betreten.
- **Spielstand:** Die Version bleibt 9, das Feld `pages` bleibt.

## 5. Echos im Stil des Skins

Jeder Skin-Shader hat jetzt einen Echo-Modus. Die Echo-Bilder laufen einmal pro Skin durch diesen Shader und
werden als Textur gespeichert (`game/scripts/puzzle/echo_skin.gd`, vorgewärmt beim Laden der Szene). Danach sind
Echos gewöhnliche Bilder, das kostet so wenig wie vorher.

- **Was gebacken wird:** Entstehen, Trocknen, Zerfließen, das Geschoss im Flug, das alte Echo (Welt 5) und die
  Regenform (Welt 4).
- **Zeitmessung**, 40 Echos, Grafikzeit pro Bild am PC: vorher 0,12 bis 0,14 ms, jetzt 0,11 bis 0,14 ms. Echos
  direkt im Skin-Shader zu zeichnen hätte 0,18 bis 0,38 ms gekostet. Pro besuchtem Skin kommen etwa 1,4 MB Speicher
  dazu.

**Woran man Echo und Inky unterscheidet:**
- Das Echo hat kein Auge.
- Trocken ist es gedeckter, mit Rissen und hellem Rand.
- Es steht still, ohne Glut, Wolke oder Träne.
- Über nassen Echos hängen Schildchen.
- Gemessen weicht die Farbe vom Inky desselben Skins um 0,11 bis 0,22 ab.

**Beleg:** `docs/screenshots/n3/c/echos_alle_skins_welt1.png` zeigt je Skin Inky und das Echo in allen Zuständen.
Dazu kommt `echos_altes_echo_regenform_welt4.png`.

## 6. Verblassen bei wenig Tinte

Ursache: Bei sechs Skins (Bleistift, Radiert, Origami, Brief, Morgenlicht, Erste Skizze) blieb der Umriss bei
Blässe voll stehen. Jetzt wird das ganze Bild mit derselben Kurve blasser wie ohne Skin. Gemessen bei allen 11
Skins: Abweichung unter 0,2 %. Mit der alten Version schlägt der Test bei genau diesen 6 Skins an. Beleg:
`docs/screenshots/n3/c/blasse_alle_skins_voll_halb_leer.png`.

## 7. Ton am iPhone

- **Einstellung:** `project.godot` hat jetzt `audio/general/ios/session_category=0` (Ambient) und
  `audio/general/ios/mix_with_others=true`. Die Schlüssel sind in Godot 4.6.1 geprüft. Ambient war schon die
  Vorgabe und steht jetzt ausdrücklich da.
- **Busse:** Kein Bus ist stumm. Der Musik-Bus wird nur stumm, wenn der Regler bei 0 steht.
- **Neuer Spielstand:** Er startet mit Ton 0,8 und Musik 0,6.
- **Erste Berührung:** Nichts wartet auf eine erste Berührung.
- **Export:** Die `.ogg` sind im iOS-Export. Das Preset in `export_presets.ci.cfg` nimmt alle Ressourcen mit, ohne
  Filter für Ton.
- **Deine `export_presets.cfg`:** Sie hat nur ein Android-Preset. Das iOS-Preset muss also von woanders kommen.

Was Kiki prüfen soll, steht oben unter Punkt 3.

## 8. Englische Fassung

- **Sprache:** `Lang` (`game/scripts/universally/lang.gd`).
  - Beim ersten Start gilt die Systemsprache: Deutsch, wenn sie mit „de“ beginnt, sonst Englisch.
  - Die Einstellung heißt `settings.language` im Spielstand. Leer heißt Systemsprache, alte Stände haben das Feld
    leer.
  - In den Einstellungen gibt es die Pillen DE / EN. Sie wirken sofort, auch auf offene Notizen, die Karte und die
    Zeichnung im Raum.
  - Die Einstellungsseite ist etwas enger gesetzt, damit „Zurück“ im Bild bleibt.
- **Tabelle:** `game/i18n/texte.csv` (keys, de, en) mit 331 Schlüsseln, in `project.godot` eingetragen.
  - Die Daten-Dateien bleiben deutsch und werden über ihre Kennung übersetzt (`LEVEL_<ID>`, `NOTE_<id>_…`,
    `SKIN_<ID>`, `WORLD_n`).
  - `story.json` ist unverändert. Die englischen Fetzen stehen byte-gleich in `game/data/fetzen_en.json`.
  - `fetzen_de.json` aus dem Auftrag stimmt in allen 30 Texten mit `story.json` überein.
- **Bilder:** Die Heftseiten 6 und 12 kommen je nach Sprache, auf der Karte, im Raum, in den Notizen und in der
  Großansicht.
- **Schrift** (`tools/dev/font_check.py`): Reenie Beanie und die drei Spielschriften haben alle 90 verwendeten
  Zeichen, darunter ä ö ü ß Ä Ö Ü ’ ' „ “ – … Es fehlt nichts.
- **Längen** (`tools/dev/i18n_view_test.gd`, Englisch, 9:16 und 3:4, 376 Texte je Format): Es läuft nichts über.
  - Geprüft sind Einstellungen, Skins, Levelkarte, Weltkarte, Abspann, Pause, Abschluss-Bildschirm und alle drei
    Notizen-Reiter.
  - Dazu kommen alle 66 Erklärkarten, 25 Hinweise und 65 Levelnamen.
  - Bilder: `docs/screenshots/n3/d/`.
- **Zum Gegenlesen:** `docs/uebersetzung.csv` (Semikolon, UTF-8 mit BOM) mit den Spalten Schlüssel, Deutsch,
  Englisch, Wo und Anmerkung. Deine Korrekturen holt `python tools/dev/make_uebersetzung.py --back` zurück in die
  Tabelle.
- **Prüfskript:** `tools/dev/i18n_check.py` findet fehlende Schlüssel und sichtbare Texte im Code, die nicht
  übersetzt sind. Ergebnis: 0 offen.
- **Tests:** `tools/dev/run_all_tests.sh` setzt `INKARUS_LANG=de`, damit alte Tests deutsche Texte sehen.

## Tests (Stufe 1)

test-laeufer auf `bd7b032`, ohne Fenster bis auf `n3_echo_stil_view_test`, mit eigenem APPDATA. Gesamtdauer etwa
14,5 min, Import 17 s.

| Prüfung | Ergebnis | Zeit |
|---|---|---|
| Diff-Schutz Räume/Solver/Lösungen | leer | – |
| i18n_check.py / font_check.py | grün / grün | – |
| start_rauchtest | 11 OK, 0 Fehler | 12 s |
| migrate_test | 143 OK | 5 s |
| titel_view_test | 128 OK, **1 FAIL** (siehe oben, Punkt 1 und 2) | 58 s |
| abschluss_view_test (neu) | 14 OK | 6 s |
| safe_area_test | grün (Exit 0) | 69 s |
| n3_b_view_test (neu) | 53 OK | 18 s |
| n1_heftseiten_view_test | 39 OK | 8 s |
| w1_karte_view_test | 124 OK | 7 s |
| n1_weltkarte_view_test | 93 OK | 18 s |
| n1_abschluss_view_test | 46 OK | 13 s |
| n3_echo_stil_view_test (neu, mit Fenster) | 304 OK | 9 s |
| echo_anim_test | 413 OK | 83 s |
| frosch_echo_view_test | 82 OK | 4 s |
| rain_view_test | 312 OK | 165 s |
| skin_change / effekt / papier / strich / s1 | 109 / 39 / 45 / 50 / 82 OK | 49 s |
| i18n_view_test (neu) | 79 OK | 35 s |
| story_test | 66 OK | 37 s |
| flow_test | 329 OK | 173 s |
| gesture_test | 264 OK | 76 s |

Außer der einen Zeile im Titeltest ist alles grün. Ich habe `titel_view_test` danach noch dreimal auf N3 und dreimal
auf N2 laufen lassen, Ergebnis siehe oben, Punkt 2. Stufe 2 und 3 liefen nicht, weil sich keine Räume, Regeln oder
Lösungen geändert haben.

## APK

`build/n3.apk`: 145 143 910 Byte (145,1 MB), gegenüber N2 mit 141,8 MB also 3,3 MB mehr. Das kommt vor allem von
den größeren Titelvideos (Intro 6,0 statt 3,8 MB) und den Zeichnungen. Nicht installiert. Darin sind die
Übersetzungen, `fetzen_en.json`, die englischen Heftseiten und Zeichnungen sowie die OFL-Lizenz (nur über die Kopie
für den Bau). Feedback-Menü und Zettel sind nicht mehr enthalten.

## Spieltest-Liste

1. iPhone: Mit Lautlos-Schalter aus, hörst du Musik und Töne?
2. Titel am iPhone: Sind Inky, Herz und Name ganz zu sehen? Laufen Bild und Musik gleich, auch am Ende des Intros?
3. Liegt der Text am Titel gut lesbar über dem unteren Rand?
4. Welt-1-Räume: Erkennst du die Zeichnung der Heftseite, ohne dass sie beim Rätseln stört (Boden 35 %)?
5. Stören dich die leeren Ränder oben und unten auf dem Blatt (Seite auf Breite eingepasst)?
6. Notizen: Erscheint die Heftseite, sobald du ein Level betrittst?
7. Skins: Erkennst du nasse und eingetrocknete Echos bei Origami, Brief und Erster Skizze gut?
8. Skins: Wird Inky bei wenig Tinte mit jedem Skin sichtbar blasser?
9. Englisch: Lies die Übersetzungen in `docs/uebersetzung.csv` gegen, vor allem Levelnamen und Erklärkarten.
10. Sprache: Wechsle in den Einstellungen zwischen DE und EN. Ändert sich alles sofort, auch die Heftseiten 6 und
    12?
