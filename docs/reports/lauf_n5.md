# Bericht Lauf N5: Kikis Spieltest, Lösungen zeigen, Levelauswahl schöner

Zweig `redo/rooms`. Die Basis ist der Stand nach N4: `2af24c1`. N4 lief erst in diesem Durchgang, direkt vor N5,
mit eigenem Bericht `docs/reports/lauf_n4.md`. Teststufe 1.

- **Unverändert:** Keine Regel und kein Raum hat sich geändert. Der Diff gegen `2af24c1` für `game/levels/rooms`,
  `tools/solver` und `tools/dev/solutions.json` ist leer. `puzzle_rules.gd` ist auch unberührt: Der Koi-Abgleich
  fand keine Abweichung in den Regeln.
- **Spielstand:** Kikis Spielstand ist unangetastet.
- **Handy:** Auf einem echten Handy ist nichts geprüft.

**Arbeitsweise:** Sechs Stränge liefen parallel, jeder als Subagent „darstellung“ in einem eigenen Worktree:

| Strang | Teile |
|---|---|
| A | 1.1, Teil 2 |
| R | 1.2–1.5 |
| K | 1.8, 1.9 |
| L | Teil 3 |
| S | 1.6, 1.7, Teil 4 |
| M | Teil 5 |

Danach habe ich die Tests der Stufe 1 auf dem Gesamtstand selbst laufen lassen. Die Entscheidungen stehen in
`docs/DECISIONS.md` unter „## Lauf N5“.

## Was du entscheiden oder wissen solltest

1. **Fetzen im falschen Level (1.1): Im heutigen Spielcode ist keine Ursache gefunden.**
   - **So ist es gebaut:** Der Text am Level-Ende hängt an der Kennung des Levels: Welt aus der Kennung, Fetzen
     aus der Levelnummer (1, 3, 5, 7, 9, 12). Er erscheint nur, wenn der Tropfen dieses Levels jetzt oder früher
     verdient wurde.
   - **Test:** `n5_fetzen_view_test` spielt alle 64 Level als echte Szene durch, je mit Tropfen jetzt, mit Tropfen
     früher und ohne Tropfen. Das Soll rechnet er unabhängig aus den Daten. Ergebnis: 192 Läufe ohne Fehler, auf
     Deutsch und Englisch gleich.
   - **Vermutung, nicht belegt:** Jedes Level hat einen Tropfen, der wie ein Fetzen aussieht. Text tragen aber nur
     sechs von 13 Leveln. Wer in Level 2 „einen Fetzen“ sammelt und in Level 3 einen Text bekommt, kann das als
     falsche Zuordnung erleben.
   - **Wenn es wieder auftritt:** Bitte Level, Sprache und APK-Stand notieren.
2. **Welt 5 und der geheime Ausgang:** In Welt 5 liegt der geheime Ausgang im ersten Raum von `w05_10`, und der
   Durchgang geht danach normal weiter. Er verlässt das Level also nicht. Dort gilt der alte Ablauf: Das Level
   endet normal, das geheime Level öffnet sich, „Weiter“ führt auf die Karte. Soll der Ausgang dort das Level
   beenden, ändert das den Raumfluss. Das ist eine Entscheidung für die Regie.
3. **Welt 5, Levelauswahl:** Bisher füllte sich dort das Bild „Neuer Morgen“ Raum für Raum, und Vögel, Wolke und
   Sonne waren Stücke davon.
   - Jetzt zeigt die Levelauswahl nur noch das neue Kartenbild, das Einmalen dort entfällt.
   - Das Stückbild selbst bleibt im Ende, also in Abspann und Bild.
   - Der Merker „eingemalt“ wird nicht mehr gesetzt.
   - Soll das Einmalen auf der Karte bleiben, ist das eine Rückfrage an die Regie.
4. **Quaken:** Für das leise Quaken gibt es noch keinen eigenen Ton.
   - Der Slot `frog_quak` klingt vorerst wie der Froschwurf (`frog.ogg`), 9 dB leiser.
   - Mit einer Datei `audio/sfx/frog_quak.ogg` von dir wird er ohne Codeänderung ersetzt.
   - Ich habe keinen Ton erzeugt.
5. **Bild 15 und `ablauf.json`:**
   - Das neue Video beginnt schwarz und endet beim befreiten Inky, es ist also keine Schleife. Deshalb steht Bild 15
     jetzt auf „einmal, 15 s“ statt auf Schleife.
   - Im Spiel stehen die Dauern in `game/data/story.json`. Geändert sind dort nur `art` und `dauer`, kein Text.
     Eine `ablauf.json` gibt es im Spiel nicht. Die Regie-Fassung (`build/t7/auftrag/geschichte/ablauf.json`)
     sagt noch „Schleife, 8 s“.
   - Für „Bewegung reduzieren“ liegt kein Anfangs-Standbild bei, das Spiel zeigt dort das Endbild.
6. **„Lösung zeigen“, Tipp:** Ein Tipp beim Vorspielen springt nicht erst zum gelösten Raum, sondern beendet sofort,
   und der Raum steht am Anfang. Am Ende steht man genauso da. Soll man den gelösten Raum noch kurz sehen, ist das
   eine kleine Änderung.
7. **Regen unter der Wolke (1.4):** Die erste Regenzeile blendet jetzt weich aus der Wolke ein. In flachen Räumen,
   in denen unter der Wolke nur eine Zeile Platz hat, wirkt die Säule dadurch blasser. Bitte im Spiel ansehen,
   denn die Säule zeigt dem Spieler, wo es regnet.
8. **Eigene Tinte:** Das Bambusblatt ragt auf den Karten über den Papierrand um Inky hinaus. Im Vorschlagsbild ist
   das Auge lila, im Spiel ist es hell, wie der Auftrag sagt.

## Teil 1: Fehler aus Kikis Spieltest

1. **Fetzen:** siehe oben, Punkt 1. Der Test `n5_fetzen_view_test` prüft jedes Level mit Fetzen.
2. **Oberste Regenfelder (Strang R):** Ursache war `RainLayer._blocked()`. Es nahm neben der Kopfzeile das ganze
   Rechteck der Erklärkarte aus dem Regen. Erst der erste Zug blendet die Karte aus, dann erschienen die Felder.
   Jetzt blockt nur noch die Kopfzeile, die Karte liegt ohnehin davor. Der neue Test `regen_start_view_test` prüft
   die 37 Regenräume von Welt 4 mit 338 Regenzellen: Das Regenbild vor dem ersten Zug entspricht dem Zustand.
3. **Löschblatt:** Das Feld bleibt laut Regel trocken. Die neue Ebene `RainBack` hinter den Echos lässt dort Schleier
   und Streifen weiterlaufen.
4. **Wolke:** Die erste Zeile unter der Wolke blendet über 55 % der Zelle weich ein. Am Boden endet der Regen mit
   dem Aufprall. Halbe Streifen oder Kanten mitten im Feld waren nicht zu finden, die Streifen liegen je Spalte
   nahtlos übereinander.
5. **Handtücher:** Sie steckten in `w4_2_mitte.png`, drei Stellen mit Leinen und Tüchern. Die Stellen sind mit
   Regenstreifen derselben Ebene gefüllt, der Rest ist unverändert. Das Original liegt in
   `game/textures/_archive/`.
6. **Frosch-Umriss (Strang S):** Den Papierrand um Inky auf den Karten rechnete das Spiel aus den ungeschnittenen
   Inky-Bildern. Der Frosch schneidet Inkys Kopf an der Halslinie ab und setzt einen Froschkopf darauf. Deshalb
   war der alte Kopfumriss hinter dem Frosch zu sehen. Jetzt folgt der Rand der Halslinie, und der Froschkopf
   bekommt einen eigenen Rand (`inky_rim.gd`). Die anderen 10 Skins verändern die Silhouette nicht. Geprüft sind
   alle 11 Skins beim Laufen auf beiden Karten.
7. **Träne:** Es gibt sie nur noch beim normalen Inky. Das gilt in Raum, Karten, Menüs und Skin-Auswahl, auch für
   den Frosch. Geprüft ist das für alle 11 Skins in den Welten 3, 4 und 5.
8. **Zielen (Strang K):**
   - Beim Ziehen und Loslassen erscheint kein Text mehr. 16 Schlüssel sind aus `texte.csv` entfernt.
   - Ein ungültiges Ziel zeigt einen blassen, grau gestrichelten Bogen. Nach dem Loslassen bleibt er 0,32 s stehen,
     und die Spitze zittert um höchstens 2 px. Bei „Bewegung reduzieren“ zittert nichts.
   - Rot bleibt nur, wo es tödlich heißt.
9. **Koi:** Verglichen sind 10 Koi-Räume mit 350 Zuständen und 30 042 Wurfzielen, davon 130 Fangwürfe.
   - **Regeln:** Solver und Spiel weichen in keinem Wurf voneinander ab.
   - **Darstellung:** drei Abweichungen, alle behoben:
     1. Der Koi startete 0,39 bis 0,45 s vor der Landung des Geschosses. Jetzt startet er 0,01 s danach.
     2. Das Geschoss landete 44 px höher, als das Echo auf dem Koi liegt.
     3. Der Ring der Vorschau lag auf der Echo-Zelle statt auf dem Koi. Neu ist ein Wasserring auf dem Fangfeld,
        solange man zieht.
   - **Liste:** `docs/screenshots/n5/k/koi_abgleich.md`.

## Teil 2: Geheime Ausgänge (Strang A)

Wer ein Level über den geheimen Ausgang verlässt:
- „Weiter“ führt direkt ins geheime Level.
- Das nächste normale Level öffnet sich erst, wenn man das Level auch über den normalen Ausgang schafft. Der
  Abschluss-Bildschirm sagt das (`END_SECRET_OPEN`, DE und EN).
- Tropfen und „sparsam“ gelten trotzdem.

Wer zuerst normal und dann geheim hinausgeht, behält beides. Bestehende Freischaltungen bleiben, die
Spielstandversion bleibt 9. `n5_geheim_view_test` prüft je Welt beide Reihenfolgen: `w01_07`, `w02_08`, `w03_11`,
`w04_11` und `w05_10`.

## Teil 3: „Lösung zeigen“ (Strang L)

- **Knopf und Ablauf:** Im Pause-Menü steht „Lösung zeigen“ („Show solution“). Der Raum startet neu, und Inky spielt
  die Züge mit der normalen Animation vor. Das läuft 1,5-fach schneller, vor jedem Wurf mit 0,45 s Pause.
- **Während des Vorspielens:** Eingaben sind gesperrt, oben steht klein „Lösung“. Es wird nichts gespeichert:
  keine Sterne, kein Fortschritt, keine Statistik.
- **Lösungen:** `tools/dev/export_game_solutions.py` legt sie als `game/data/loesungen.json` ab, nur die Züge. Alle
  205 Räume haben eine Lösung, auch Geheim-, Boss- und Bonus-Räume.
- **Test:** `loesung_view_test` lässt jede Lösung mit dem Regelcode des Spiels laufen. Alle 205 führen zum Ausgang.
  Außerdem prüft er in der echten Szene Sperre, Abbruch durch Tipp und den unveränderten Spielstand.

## Teil 4: Geschichte und Skins (Strang S)

1. **Bild 15:** ersetzt, „einmal, 15 s“. Die Übergänge 14 → 15 → 16 sind im Spiel aufgenommen, ohne Aufblitzen.
2. **Musik der Regen-Bildfolge:** ersetzt, 61 s, Schleife ab 45 s. Gemessen im Spiel:

   | Messwert | Wert |
   |---|---|
   | Pegel vor der Naht | −31,3 dB |
   | Pegel nach der Naht | −31,7 dB |
   | größter Sprung an der Naht | 0,0074 |
   | größter Sprung sonst im Stück | 0,0232 |

   Die Naht ist sauber.
3. **Erstes Licht:**
   - Der Skin hängt jetzt an der Bildfolge am Ende von Welt 4 statt an 165 Sternen. Es kommt die Skin-Karte wie
     beim Frosch, und danach ist er gleich angelegt.
   - Wer ihn schon hatte, behält ihn: gezeigt, in `skins_kept` oder mit 165 Sternen.
   - `migrate_test` ist grün.
4. **Eigene Tinte:** Der Shader ist neu:
   - ein Verlauf von Nachtblau über Violett und Rosé zu Bernstein;
   - ein scharfer, goldener Lichtsaum;
   - feste, feine Goldflecken;
   - ein grünes Bambusblatt an der Kapuzenspitze, je Bild nachgeführt;
   - ein helles Auge.

   Die Echos haben denselben Stil, das Verblassen ist wie bei allen Skins. Belege: `tinte_blasse.png`, Echos und
   Skin-Karte in `docs/screenshots/n5/s/`.

## Teil 5: Levelauswahl (Strang M)

1. **Welt 2 brennt:** Anteil = geschaffte Level / 13.
   - Es brennt per Shader von den Rändern und den Brandlöchern aus, mit braunem Kohlerand, dunklem Grund und
     flackernder Glut.
   - Jeder Anteil enthält den davor. Nach einem neuen Level brennt es in 1,6 s weich nach.
   - In 60 px um Weg und Kleckse brennt nie etwas, geprüft an 9180 Punkten je Format.
   - Bei 13/13 sind 47 % verbrannt, davon 27 % neu.
   - Das Brandfeld wird einmal gerechnet, am PC in etwa 110 ms. Am Handy ist das ungemessen.
2. **Welt 3:** Kraniche fliegen, wie verlangt. Im Test über 10 Minuten waren es 102 Kraniche im Abstand von 4,0 bis
   8,0 s. Sie heben sich vom ähnlich gefärbten Hintergrund nur schwach ab.
3. **Welt 5:**
   - Das neue Kartenbild ist auf die Breite eingepasst. Darüber geht der Himmel in seiner Farbe weiter.
   - Die 13 Knoten sitzen neu, auf Stellen des neuen Bilds.
   - Der Frosch sitzt bei (260, 3520) mit Schatten. Antippen gibt einen Extra-Hüpfer und ein Quaken.

Belege: `docs/screenshots/n5/m/` mit dem Brand bei 0, 4, 8 und 13 sowie Welt 5 oben, Mitte und unten auf 9:16 und
3:4.

## Tests (Stufe 1)

Auf dem Gesamtstand, ohne Fenster bis auf `n3_echo_stil_view_test`, mit eigenem APPDATA. Gesamtdauer 513 s, dazu
der Import.

| Prüfung | Ergebnis | Zeit |
|---|---|---|
| Diff-Schutz Räume/Solver/Lösungen | leer | – |
| i18n_check.py | grün (318 Schlüssel) | – |
| export_game_solutions.py --check | 205 von 205 Räumen mit Lösung | – |
| start_rauchtest | 11 OK | 10 s |
| migrate_test | 143 OK | 4 s |
| story_test | 68 OK | 35 s |
| loesung_view_test (neu, alle Räume, ohne Bild) | 26 OK, 205/205 Lösungen | 10 s |
| n5_fetzen_view_test (neu) | 192 Läufe, 0 Fehler | 91 s |
| n5_geheim_view_test (neu) | 122 OK | 30 s |
| regen_start_view_test (neu) | 37 Räume, 0 Fehler | 5 s |
| rain_view_test | 311 OK | 162 s |
| koi_view_test (neu) | 65 OK | 34 s |
| gesture_test | 264 OK | 74 s |
| n5_brand / kranich / frosch_view_test (neu) | 56 / 24 / 60 OK | 13 s |
| n5_s_view_test (neu) | 51 OK | 5 s |
| n3_echo_stil_view_test (mit Fenster) | 304 OK | 8 s |
| i18n_view_test | 79 OK (nach Anpassung) | 31 s |
| export_vollstaendig_test.py (Release-APK) | OK | – |

**Anpassung am Sprachtest:** `i18n_view_test` erwartete mindestens 25 Hinweistexte. Nach dem Wegfall der
Zielen-Texte sind es 9. Ich habe die Schwelle auf 5 gesetzt, danach war der Test grün. Die Prüfung, dass kein
Hinweis überläuft, ist unverändert.

**Nur in einzelnen Strängen gelaufen**, auf dem Gesamtstand nicht noch einmal: `t8_musik_view_test` (Strang S, 1
FAIL bei „Titel: Menümusik“, siehe unten), `koi_tap_view_test`, `s1_view_test`, `worlds_test` und
`t7_geschichte_view_test`.

## APK

`build/n5_release_arm64.apk`: 105 346 159 Byte (105,3 MB), Release, nur arm64, mit dem Debug-Keystore signiert wie in
N4. Das sind 1,5 MB mehr als N4 mit 103,9 MB, vor allem durch das neue Karten- und Frosch-Material und das neue Bild
15. Nicht installiert.

## Offene Punkte

- **`t8_musik_view_test`, Prüfpunkt „Titel: Menümusik“:** Er schlug in Strang S schon beim ersten Lauf fehl. Ein
  Vergleich mit dem Stand vor N5 ist dort nicht gelungen. Er hängt vermutlich mit dem fehlerhaften Titel-Intro aus
  N4 zusammen (Bericht N4, Punkt 2).
- **Unbenutzte Texturen:** `tusche_bahnen` und `tusche_borsten` der alten Eigenen Tinte liegen noch im Projekt.
- **Am Handy ungeprüft:** wie flüssig der Brand-Shader läuft und wie lange das Brandfeld beim ersten Öffnen braucht.

## Spieltest-Liste

1. Fetzen: Kommt am Ende eines Levels je ein falscher Text? Wenn ja, bitte Level und Sprache notieren.
2. Regenwelt: Sind die obersten Regenfelder sofort da? Ist die Säule unter der Wolke noch deutlich genug?
3. Löschblatt: Sieht man, dass es hinter dem trockenen Echo weiterregnet?
4. Zielen: Erkennst du ein ungültiges Ziel am grauen, gestrichelten Bogen, auch ohne Text?
5. Koi: Wirkt der Fang jetzt vorhersehbar (Wasserring, Sprung erst bei der Ankunft)?
6. Geheimer Ausgang: Ist klar, warum das nächste Level noch zu ist?
7. „Lösung zeigen“: Ist das Vorspielen gut zu verfolgen, und ist das Schild „Lösung“ deutlich genug?
8. Ende von Welt 4: Passen Bild 15 und die Musik zusammen? Kommt „Erstes Licht“ wie erwartet?
9. Eigene Tinte: Gefällt dir der neue Skin bei voller und bei leerer Tinte?
10. Levelauswahl: Brennt die Rolle in Welt 2 schön ab, fallen die Kraniche in Welt 3 auf, fehlt dir in Welt 5 das
    Einmalen?
