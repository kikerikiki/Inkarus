# Bericht Lauf T4: Welt 2 nachgebessert, Welt 3 „Origami“ als Verhandeln

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitte „Lauf T4, Teil A2“,
„Lauf T4, Teil B: Regeln“ und „Lauf T4, Teil B3“. Bilder:
- `docs/screenshots/t4/welt2/`: rissige Wand, A4.
- `docs/screenshots/t4/welt3/`: Welt 3 je Mechanik.
- `docs/screenshots/t4/raeume/`: je neuem oder geändertem Raum, 27 Bilder.

Nichts aus T5 bis T7 ist vorgezogen.

## Spieltest-Liste für Kiki

Aus den Listen der Raum-Prüfer, zusammengefasst auf zehn Punkte.

1. **Welt 3, Level 12, Raum 4 (der müde Frosch).**
   - Verstehst du ohne Karte, dass die Zahl über dem Frosch seine restlichen Würfe zählt?
   - Spürst du beim eigenen Sprung, dass es sein letzter Wurf ist?
   - Kommst du darauf, nach dem Abtauchen aufs Schiff zu steigen?
2. **Welt 3, Level 12, Raum 4.** Wer nur ein Echo wirft und dann springt, sitzt in der
   Grube fest. Ist das fair? Siehst du vorher, dass die Grube bis zur Höhe des Schiffs
   voll sein muss?
3. **Welt 3, Level 12, Raum 5.** Wirkt die leere Stelle (nasser Fleck mit Froschumriss)
   wie sicherer Boden oder wie tödliches Wasser? Traust du dich, vom Schiff
   hinüberzugehen?
4. **Welt 3, Level 2, Raum 1.**
   - Erkennst du den Gang mit dem Loch aus dem Wurf-Raum von Welt 1 wieder?
   - Fühlt er sich trotzdem neu an?
   - Kommst du darauf, dass du in der Falte stehen bleiben musst, während du die Platte
     drückst?
   - Kommst du darauf, sie noch einmal loszulassen, damit der Block unter die Tür fällt?
5. **Welt 3, Level 4, Raum 1.**
   - Erkennst du „Tinte ist Budget 3“ aus Welt 1 wieder, obwohl du rechts unten in einer
     offenen Falte anfängst und die linke Hälfte nie betrittst?
   - Ist der Tod beim ersten Schritt nach rechts (Dornen neben dem Ausgang) fair?
6. **Welt 3, Level 10, Raum 1.**
   - Verstehst du ohne Tipp, dass du durch die offene Klappe über dem Start von unten
     hinaufsteigst und die Stufe danach zurückholst?
   - Erkennst du den Raum aus Welt 1, und hilft oder stört das?
7. **Welt 3, Level 5, Raum 2 und 3.**
   - Merkst du, dass der Frosch nur nach rechts wirft und es keinen Rückweg gibt?
   - Reicht die Karte „Aufprall“, damit du in Raum 3 siehst, dass der feste Faltboden
     am Landeplatz den Flug stoppt?
8. **Welt 3, Level 13, Raum 1 (Bonus in Welt-2-Optik).** Gehst du ohne Zögern in den
   Ausgang, obwohl darunter Luft ist? Tipp: „Der Ausgang trägt dich, auch wenn darunter
   nichts ist.“
9. **Welt 2, Level 2, Raum 2 und 3.**
   - Verstehst du, dass der fallende Brocken in der zerschlagenen Wand stecken bleibt?
   - Siehst du in Raum 3 den Unterschied zwischen rollendem und fallendem Brocken?
10. **Welt 2, Level 6, Raum 3.** Verstehst du, dass Durchfallen durch den Ausgang nicht
    zählt, Hineinsteigen aber schon?

# Teil 0: Arbeitsweise eingerichtet

`werkzeug/EINRICHTEN.md` ist abgearbeitet (Commit a50ae3a). Angelegt sind:
- fünf Agenten in `.claude/agents/`,
- die Skills `abgabe` und `pruefe-welt`,
- der Regel-Hook in `.claude/settings.json`,
- `CLAUDE.md` mit Prüfbefehlen,
- die festen Befehle `tools/dev/pruefe_welt.py` und `tools/dev/run_all_tests.sh`.

Die Probe (`pruefe_welt alle` gegen den Stand vor dem Lauf) war grün. Alle Welten waren
unverändert.

**Was angepasst werden musste:**
- **Pfade in den Agenten-Dateien:**
  - `puzzle_rules.gd` liegt unter `game/scripts/puzzle/`.
  - Die Regelfälle stehen in `tools/solver/test_new_rules.py`.
  - Die Paritätsräume liegen unter `tools/solver/parity_rooms/`.
  - Der Spielstand liegt unter `…\app_userdata\Inkarus - Tales of Ink\`.
- **`mkrooms.py`** braucht den Bauplan als Argument (`mkrooms.py game/levels/plans/wNN.txt`).
  Ohne Argument bricht es ab. Korrigiert in `CLAUDE.md` und `raum-bauer.md`.
- **Regel-Hook:** Er ruft `tools/dev/hooks/paritaet.py` auf. Das Skript startet Godot
  mit eigenem `APPDATA`, setzt danach `default_bus_layout.tres` zurück und ruft
  `parity_check.py` auf. Bei Rot endet der Hook mit Exit 2, bei Grün schreibt er einen
  kurzen Hinweis zurück. Der Hook hat in beiden Regelphasen jede Änderung an `solver.py`
  und `puzzle_rules.gd` geprüft.
- **`pruefe_welt.py`:** Die Reihenfolge ist korrigiert. `check_rooms` muss nach
  `check_challenge` laufen, sonst rechnet es mit alter `challenge.json` (falsche
  W6-Meldungen).
- **`run_all_tests.sh`:**
  - nimmt neue `*_view_test.gd` von selbst auf,
  - startet `wut_view_test` und `origami_view_test` mit `--fixed-fps 60`.
- **`.gitignore`:** `.claude/settings.local.json` und `.claude/worktrees/` sind neu.
- **Worktrees der Agenten starten auf `main`, nicht auf `redo/rooms`.**
  - Ein Agent hat sich deshalb in T4 A4 mit `reset --hard` auf den richtigen Stand
    gesetzt. Das hat nur seinen eigenen Worktree betroffen.
  - Ab dann bekam jeder Agent `git switch -C <zweig> <commit>` vorgegeben.
- **Geparkte Räume mit gleicher ID (neu in Teil B gefunden):**
  - `_parked/origami_t3/` und `_parked/schreibtisch/` sind beide Welt 3, ihre Räume
    tragen teils dieselben IDs.
  - `export_solutions.py` und `parked_replay.gd` schlüsselten nach Raum-ID. Dadurch
    überschrieb `schreibtisch` vier Origami-Räume, und `parked_replay` ließ sie aus, ohne
    es zu melden.
  - Jetzt ist der Schlüssel `<Parkordner>/<Raum-ID>`, `parked_replay` spielt jetzt alle
    geparkten Räume (74; vorher 64).
  - `make_levels_md.py` kennt `origami_t3`.

# Wer was gemacht hat

| Schritt | Agent | Ergebnis | Rückläufe |
|---|---|---|---|
| A2 Regeln | regel-agent, allein | 4 Regeln, 15 Regelfälle (509 → 524), 3 Paritätsräume | – |
| A3 Räume | 1 raum-bauer | 12 Räume in Welt 1, 2, 3 und 5 | w02_02_03 zweimal zurück |
| A3 Prüfung | raum-pruefer | siehe unten | – |
| A4 Grafik | darstellung | `risswand`, `risswand_bricht` | – |
| B Regeln | regel-agent, allein | `frog_uses`, `frog_mood`, `_`, `skin`, `fold_of`, 37 Regelfälle (524 → 561), 2 Paritätsräume | – |
| B `frog_mood` | Haupt-Agent | Kopfzeilen der 9 bestehenden Frosch-Räume | – |
| B2 Level 2, 4, 5, 10, 12 | 5 raum-bauer **parallel**, je eigener Worktree | siehe Teil B | L2, L4, L5, L10 je 1×, L12 2× |
| B3 Darstellung | darstellung, **parallel** zu den Bauern | alles aus B3, Bonus in Welt-2-Optik | 1× (Kraniche: 38 statt 41 Plätze) |
| Prüfung | 5 raum-pruefer, nie der Bauer selbst | jedes Level vor dem Zusammenführen | – |
| Schluss | test-laeufer | siehe Tests | – |

**Gleichzeitig liefen sechs Agenten:** fünf Bauer und die Darstellung, dazu die Prüfer,
sobald ein Bauer fertig war. Zusammengeführt hat nur der Haupt-Agent.
`solutions.json` und `challenge.json` habe ich erst nach dem letzten Zusammenführen
erzeugt.

**Was die Prüfer gefunden haben (Rückläufe):**
- **w02_02_03 (Teil A), zweimal:**
  - Tür und Platte waren Kulisse, einzeln und auch als Paar.
  - Jetzt bricht der Brocken rollend durch und bleibt in der Mulde liegen. Tür und
    Platte sind gestrichen.
- **w03_02_01, erster Bau (`fold_of w01_01_01`, Treppe):**
  - zu dünn,
  - Faltboden an (2,3) Kulisse,
  - spielte sich wie w03_01_03.
  - Neu gebaut auf `w01_02_01`.
- **w03_04_01, erster Bau:** Abklatsch. 11 der 13 Züge waren die Welt-1-Lösung in
  derselben Reihenfolge, davor nur ein Wurf auf die Platte. Neu gebaut, jetzt teilen
  sich die Lösungen 3 Züge.
- **w03_05_02, erster Bau:** spielte sich wie 05_01. Neu: Erst ein Echo auf die Platte,
  dann der Wurf hinüber. Zurück geht es nicht.
- **w03_10_01, erster Bau:**
  - Eine zweite Lösung über einen Echo-Stapel umging Faltboden und Platte.
  - Abklatsch von w01_04_02.
  - Der erste Tastendruck R war tödlich.
  - Neu gebaut.
- **w03_12, Rücklauf 1:**
  - Gewicht 185 statt über 568.
  - Raum 4 ohne Falle.
  - Räume 1 bis 3 zu nah an Level 5, 7 und 11.
- **w03_12, Rücklauf 2:**
  - Raum 4 war auch mit 2, 4 oder 5 Würfen lösbar, die Zahl spielte keine Rolle.
    Abtauchen und Sieg geschahen im selben Zug.
  - In Raum 3 war der Frosch Kulisse, ein Ring ohne Aufgabe verdoppelte die Zustände.
  - Raum 2 und 5 wiederholen w03_11_03 und w03_08_03.
  - Raum 3 und 4 sind neu gebaut, Raum 2 und 5 im Bauplan offen als Rückblick
    ausgewiesen.
- **Darstellung:** Die Kraniche zählten nur die 38 Räume der Pfadlevel und überdeckten
  Knoten der Karte. Jetzt sind es 41 Plätze, alle Knoten bleiben frei.
- **Befund am Werkzeug:** die gleichen IDs im Parkordner (Teil 0).

# Teil A: Welt 2 nachbessern

## Was fertig ist

- **A1, die fünf Antworten:**
  - 1: w04_13 bleibt.
  - 2: Das Bonuslevel darf leichter sein; siehe A2.4.
  - 3: Glut bleibt bei Takt 2.
  - 4: Die rissige Wand wird zum Deckel; das ist A2.1.
  - 5: Das Ruckeln bleibt.
  - Für 1, 3 und 5 ist nichts umgebaut.
- **A2, vier Regeln** in `solver.py` und `puzzle_rules.gd`, mit Regelfällen und den
  Paritätsräumen `par_crack_lodge`, `par_crack_roll` und `par_exit_air`. Auslegungen
  unten im Wortlaut.
- **A3:** Alle Räume, die anders rechnen, sind gefunden und nachgebessert (Tabelle). Die
  Idee jedes Raums ist geblieben.
- **A4:** `risswand` (1 Bild) und `risswand_bricht` (6 Bilder) sind eingebaut.
  - Die Wand zeichnet jetzt die Textur.
  - Beim Bruch läuft die Bildfolge.
  - Die Kartenbilder der rissigen Wand sind neu aufgenommen.

## Was nicht fertig ist

- **Keine zusätzliche rissige Wand.** A3 erlaubt höchstens zwei, wo es einen schwachen
  Brocken-Raum besser macht. Der Bauer hat keinen gefunden, bei dem es nicht erzwungen
  gewesen wäre.

## Räume, die durch A2 anders rechnen (alt → neu)

Regel-Agent und Bauer haben alle Räume des Spiels mit Brocken, rissiger Wand, Glut, Faltboden, Schere
und Weichpapier unter dem Ausgang nachgerechnet.

| Raum | Was A2 änderte | par | Länge | Zustände | min | geheim (par/Länge) |
|---|---|---|---|---|---|---|
| w02_02_02 | unlösbar (A2.1): Brocken blieb nicht mehr im Weg liegen | 1→1 | 6→8 | 41→44 | 1→1 | – |
| w02_02_03 | unlösbar (A2.1/2) | 2→2 | 10→10 | 246→245 | 1→1 | – |
| w02_06_03 | zweite Lösung über den Ausgang von oben (A2.3) | 1→1 | 10→11 | 327→304 | 2→2 | – |
| w02_08_03 | geheimer Ausgang zu leicht (A2.3, G6) | 2→2 | 8→8 | 678→680 | 1→1 | 2/11→2/12 |
| w02_10_02 | unlösbar (A2.2) | 2→2 | 16→15 | 712→679 | 1→1 | – |
| w02_12_01 | unlösbar (A2.2) | 2→2 | 14→14 | 1591→1524 | 1→1 | – |
| w02_12_03 | zweite Lösung (A2.3) | 2→2 | 9→9 | 498→496 | 1→1 | – |
| w02_13_03 | unlösbar (A2.2) | 2→2 | 11→11 | 297→313 | 1→1 | – |
| w01_07_03 | geheimer Ausgang mit par 1 (A2.3, G6) | 2→2 | 9→9 | 790→594 | 1→1 | 2/12→2/12 |
| w03_11_03 | Lösung 5 statt 14 Züge (A2.3) | 2→2 | 14→14 | 2164→1834 | 1→1 | 3/7→3/7 |
| w03_13_01 | Lösung 12 statt 13 Züge (A2.3) | 2→2 | 13→14 | 4182→4239 | 1→1 | – |
| w05_10_01 | unlösbar (A2.2) | 2→2 | 16→16 | 7029→6960 | 1→1 | 3/20→2/19 |

Spalten „alt“ = Stand vor dem Lauf (a50ae3a), „neu“ = Ende Teil A (ae70eee).

Einzelheiten:
- **w02_02_02:** neues Raster, jetzt Lehrraum für das Liegenbleiben.
- **w02_06_03:** min stieg erst auf 3, jetzt wieder 2 wie vorher. Wer durch den Ausgang
  fällt, gewinnt nicht; die Falle ist wieder da.
- **w02_12_03:** eine Zelle geändert, wieder eindeutig.
- **w03_11_03:** Eine Wand verhindert den Treppen-Kniff, die Lösung hat wieder 14 Züge.
- **w03_13_01:** Der Ausgang ist eine Zelle nach rechts verlegt, jetzt 14 Züge.
- **w03_12_01, 12_02 und 12_04** wurden durch A2.3 ebenfalls kürzer lösbar. Sie sind in
  Teil B durch den neuen Abschluss ersetzt.

**Unverändert durch Teil A:** Welt 4 ganz. In Welt 1, 3 und 5 nur die Räume der Tabelle.

# Teil B: Welt 3 „Origami“ (Verhandeln)

## Was fertig ist

- **B1, Regeln:**
  - `frog_uses` (Abtauchen, Zelle wird Wasser), `frog_mood`, die leere Stelle `_` und
    `skin` sind in Solver und Spiel, mit Regelfällen und den Paritätsräumen
    `par_frog_uses` und `par_frog_dive`.
  - `fold_of` ist eine reine Prüfangabe (`check_rooms` L3).
- **`frog_mood` steigt und fällt nie:**
  - 0 in Level 5 und 6,
  - 1 in Level 7 und 9,
  - 2 ab Level 10, im Abschluss und im Bonus.
  - Fehlt `frog_mood` in einem Welt-3-Raum mit Frosch, ist das jetzt ein Fehler (L4).
- **Wurfrichtung:**
  - In Level 5 wirft der Frosch in allen drei Räumen zum Ausgang. 05_02 und 05_03
    warfen vorher vom Ausgang weg und sind neu gebaut.
  - Ab Level 7 führen alle Lösungen über Würfe weg vom Ausgang oder über Echos auf dem
    Frosch. w03_12_05 tat das vorher nicht; es ist mit dem Abschluss ersetzt.
- **B2, Abschluss neu, fünf Räume:**
  - Raum 4 hat `frog_uses 3`.
  - Raum 5 hat keinen Frosch und die leere Stelle. Mit 15 Zügen ist er der längste Raum
    des Levels.
- **B2, nachgefaltete Räume in drei Leveln:**
  - w03_02_01 aus w01_02_01,
  - w03_04_01 aus w01_03_03,
  - w03_10_01 aus w01_04_02.
  - Jeder hat den gleichen Grundriss (L3 grün), Faltboden an einer Platte und eine neue
    Lösung.
  - Bildpaare in `docs/screenshots/t4/raeume/`.
- **B2, Bonus:** w03_13 bleibt `fold: inverse`. Die Kopfzeile `skin 2` gibt ihm Optik,
  Hintergrund, Wände und das Spielgefühl von Welt 2 (schneller Wurf, Wackeln,
  Zerplatzen). Lösungen sind unverändert.
- **B2, Karten und Tipps:**
  - Karte `frosch_muede` vor dem `frog_uses`-Raum: „Der Frosch ist müde. Die Zahl zeigt
    seine Würfe. Danach wird seine Zelle Wasser.“
  - Tipp `ausgang_luft`, wo der Ausgang keinen Boden hat: „Der Ausgang trägt dich, auch
    wenn darunter nichts ist.“
  - Beide hängen sich von selbst an, über den Raumkopf bzw. über das Raster.
  - Alle anderen Regeln von Welt 3 hatten schon eine Karte.
- **B3, Darstellung:**
  - **Frosch:** drei Stimmungen mit eigenem Blinzeln (bei 1 halb so oft, bei 2 ein
    Drittel so oft und langsamer). Abtauchen mit `frosch_abtauchen`; die Bilder sind um
    16 px versetzt, damit die Wasserlinie passt. Darüber die Zahl der Würfe.
  - **Leere Stelle:** als Deko.
  - **Knitterfalten:** 12 Ebenen je Neustart, beim Verlassen des Raums zurückgesetzt.
  - **Entfalten:** als Raumwechsel.
  - **Kraniche:** 41 Plätze.
  - **Klebestreifen:** Bild 0 ab Level 7, Bild 1 ab Level 10 und im Abschluss.
  - **Geschichte:** Plätze für sechs Fetzen (Level 1, 3, 5, 7, 9, 12) und für die
    Bildfolge, leer.
  - **Ton:** Slots `frog_dive` und `crumple`, stumm.
  - Alles hält sich an „Bewegung reduzieren“.
  - Neuer Test `origami_view_test` (67 Prüfungen).

## Was nicht fertig ist

- **A1 verfehlt: Der Abschluss ist nicht das schwerste Level der Welt.**
  - Sein Gewicht ist 480 (Median aus 42, 63, 480, 1434, 1514).
  - Schwerer sind w03_04 (536), w03_08 (568) und der Bonus w03_13 (1015).
  - Die erste Fassung wog 1434. Ihr frog_uses-Raum trug aber nicht, und in Raum 3 kam
    das Gewicht aus einem Ring ohne Aufgabe (ohne ihn 887 statt 1742). Der Prüfer hat sie
    abgelehnt.
  - Ehrlich war das Ziel nicht zu erreichen. Hohe Zustandszahlen entstehen in Welt 3 nur,
    wo Echos lange beweglich bleiben. Eine klare Frosch-Idee verbraucht Echos früh
    (Wasser füllen, liegen lassen).
  - Ein letzter Versuch, den Aufwärmraum 1 durch einen schweren Raum zu ersetzen (eine
    Stunde Suche, Hand und Mutation), fand nichts ohne Kulisse über 293 Zustände. Der
    einzige Kandidat über 1100 war Streusel: sechs Platten, schwebende Pfützen.
  - Siehe Fragen an die Regie.
- **R2 und R5 des Abschlusses sind Rückblicke**, im Bauplan offen ausgewiesen:
  - R2 auf w03_11_03 („stell dich in seine Bahn“, jetzt mit Platte und Stufe),
  - R5 auf w03_08_03 (Takt drehen, Echo als Fracht, jetzt mit der leeren Stelle).
  - Ein neuer Dreh hat sich nicht gefunden.
- **R4 hat kein Plattenziel.** Die drei Würfe füllen eine Grube jenseits des Wassers,
  nicht eine Platte. Siehe Auslegungen.
- **W6 bleibt:** Der Median von Welt 3 (254) liegt unter Welt 2 (306). Er fiel von 293
  auf 254. Ursachen sind die neuen nachgefalteten Räume (213, 197) und der kürzere
  Abschluss.
- **Level 10 wiegt 197** (vorher 261) und ist damit eine Delle zwischen Level 9 (293) und
  Level 11 (424). W6d bleibt eingehalten, die Drittel liegen bei 265, 320 und 348.
- **Kartenbilder `frosch_muede` und `ausgang_luft`** sind Spielausschnitte. Das
  Froschbild ist weich, weil es aus einem kleinen Ausschnitt hochgerechnet ist.
- **Fetzen und Bildfolge** sind Platzhalter, die Texte kommen von Kiki.

## Alle Räume von Welt 3

Status gegen den Stand nach Teil A (f1cff08):
- „neu“ = neu gebaut, alter Raum geparkt unter `_parked/origami_t3/`.
- „verschoben“ = gleiches Raster, andere Nummer.
- „Kopf“ = nur eine Kopfzeile neu (`frog_mood` oder `skin`).

Rechenzeit: `solver.solve` mit Kennzahlen, auf dem Rechner der Abgabe.
Muster: Irrweg-Art aus dem Bauplan.

| Raum | Status | Größe | Länge | par | Tinte | Zustände | bei par | Falle | Muster | Rechenzeit | frog_mood |
|---|---|---|---|---|---|---|---|---|---|---|---|
| w03_01_01 | unverändert | 10x7 | 8 | 1 | 2 | 273 | 47 | – (Lehrraum) | stuetze | 0,1 s | – |
| w03_01_02 | unverändert | 10x9 | 8 | 1 | 1 | 47 | 47 | 1,3 unlösbar | sicherer_weg_falsch | 0,0 s | – |
| w03_01_03 | unverändert | 9x7 | 16 | 1 | 1 | 47 | 47 | 2,3 unlösbar | knappheit | 0,0 s | – |
| w03_02_01 | **neu**, `fold_of w01_02_01` | 9x5 | 10 | 2 | 2 | 340 | 340 | 4,1 unlösbar | umdeutung | 0,1 s | – |
| w03_02_02 | verschoben (war 02_01) | 10x8 | 9 | 2 | 2 | 172 | 172 | 1,2 unlösbar | reihenfolge | 0,1 s | – |
| w03_02_03 | unverändert | 10x9 | 9 | 2 | 2 | 169 | 169 | 4,1 unlösbar | stuetze | 0,4 s | – |
| w03_03_01 | unverändert | 10x6 | 4 | 1 | 2 | 173 | 32 | – (Lehrraum) | sicherer_weg_falsch | 0,0 s | – |
| w03_03_02 | unverändert | 10x8 | 8 | 2 | 2 | 210 | 210 | 5,5 unlösbar | richtung | 0,1 s | – |
| w03_03_03 | unverändert | 10x9 | 11 | 2 | 2 | 401 | 401 | m2,2 unlösbar | reihenfolge | 0,8 s | – |
| w03_04_01 | **neu**, `fold_of w01_03_03` | 10x8 | 12 | 3 | 3 | 213 | 213 | 8,3 unlösbar | stoeren | 0,2 s | – |
| w03_04_02 | verschoben (war 04_01) | 10x9 | 11 | 2 | 2 | 492 | 492 | m2,6 unlösbar | umdeutung | 0,8 s | – |
| w03_04_03 | verschoben (war 04_02) | 10x7 | 10 | 3 | 3 | 860 | 860 | 3,2 unlösbar | opfern | 0,4 s | – |
| w03_05_01 | Kopf | 10x6 | 5 | 1 | 2 | 178 | 44 | – (Lehrraum) | knappheit | 0,0 s | 0 |
| w03_05_02 | **neu** | 10x7 | 6 | 2 | 2 | 154 | 154 | m3,2 unlösbar | zeit | 0,1 s | 0 |
| w03_05_03 | **neu** | 10x8 | 8 | 2 | 2 | 147 | 147 | 4,2 unlösbar | stoeren | 0,1 s | 0 |
| w03_06_01 | Kopf (vor Teil B) | 10x7 | 6 | 2 | 2 | 254 | 254 | m5,2 unlösbar | umdeutung | 0,3 s | 0 |
| w03_06_02 | Kopf (vor Teil B) | 10x8 | 12 | 1 | 1 | 149 | 149 | 4,5 unlösbar | knappheit | 0,0 s | 0 |
| w03_06_03 | Kopf (vor Teil B) | 10x6 | 9 | 2 | 2 | 675 | 675 | m3,3 tot | gefahr_als_werkzeug | 0,2 s | 0 |
| w03_07_01 | unverändert | 10x6 | 7 | 1 | 1 | 60 | 60 | 2,1 unlösbar | richtung | 0,0 s | – |
| w03_07_02 | unverändert | 8x9 | 10 | 2 | 2 | 252 | 252 | 4,3 unlösbar | knappheit | 0,1 s | – |
| w03_07_03 | Kopf (vor Teil B) | 10x8 | 7 | 1 | 1 | 40 | 40 | m3,2 unlösbar | reihenfolge | 0,1 s | 1 |
| w03_08_01 | unverändert | 10x5 | 10 | 1 | 1 | 54 | 54 | – (Lehrraum) | zeit | 0,0 s | – |
| w03_08_02 | unverändert | 10x7 | 11 | 2 | 2 | 578 | 578 | 4,4 unlösbar | richtung | 0,2 s | – |
| w03_08_03 | unverändert | 10x8 | 9 | 2 | 2 | 557 | 557 | 3,4 unlösbar | reihenfolge | 0,3 s | – |
| w03_09_01 | Kopf (vor Teil B) | 10x8 | 8 | 2 | 2 | 155 | 155 | 5,3 unlösbar | stoeren | 0,1 s | 1 |
| w03_09_02 | unverändert | 8x9 | 13 | 2 | 2 | 293 | 293 | 3,4 unlösbar | gefahr_als_werkzeug | 0,1 s | – |
| w03_09_03 | unverändert | 10x7 | 7 | 2 | 2 | 333 | 333 | 6,1 unlösbar | umdeutung | 0,3 s | – |
| w03_10_01 | **neu**, `fold_of w01_04_02` | 9x8 | 9 | 2 | 2 | 197 | 197 | 5,3 unlösbar | richtung | 0,1 s | – |
| w03_10_02 | Kopf (vor Teil B) | 10x7 | 10 | 1 | 1 | 152 | 152 | m5,4 unlösbar | umdeutung | 0,3 s | 2 |
| w03_10_03 | unverändert | 10x9 | 9 | 2 | 2 | 1128 | 1128 | 5,6 unlösbar | knappheit | 0,4 s | – |
| w03_11_01 | Kopf (vor Teil B) | 9x10 | 13 | 2 | 2 | 326 | 326 | 2,1 unlösbar | zeit | 0,2 s | 2 |
| w03_11_02 | unverändert | 10x7 | 12 | 3 | 3 | 424 | 424 | m2,2 tot | opfern | 0,8 s | – |
| w03_11_03 | Teil A, Kopf | 10x7 | 14 | 2 | 3 | 1834 | 550 | m1,3 unlösbar | stoeren | 0,4 s | 2 |
| w03_12_01 | **neu** | 10x7 | 9 | 2 | 2 | 63 | 63 | m2,4 tot | reihenfolge | 0,0 s | 2 |
| w03_12_02 | **neu** (Rückblick 11_03) | 10x8 | 10 | 2 | 2 | 1514 | 1514 | m6,4 unlösbar | umdeutung | 1,9 s | 2 |
| w03_12_03 | **neu** | 10x10 | 12 | 3 | 3 | 480 | 480 | 5,4 unlösbar | knappheit | 0,3 s | 2 |
| w03_12_04 | **neu**, `frog_uses 3` | 9x10 | 4 | 2 | 2 | 42 | 42 | m3,2 tot | opfern | 0,0 s | 2 |
| w03_12_05 | **neu** (Rückblick 08_03), leere Stelle | 10x8 | 15 | 2 | 2 | 1434 | 1434 | m2,2 tot | zeit | 0,4 s | – |
| w03_13_01 | Teil A, `skin 2` | 9x10 | 14 | 2 | 3 | 4239 | 845 | m6,3 unlösbar | umdeutung | 1,2 s | – |
| w03_13_02 | `skin 2` | 10x7 | 14 | 2 | 2 | 962 | 962 | 5,1 unlösbar | reihenfolge | 0,3 s | – |
| w03_13_03 | `skin 2` | 10x8 | 8 | 2 | 2 | 1068 | 1068 | 3,2 unlösbar | stuetze | 0,3 s | 2 |

Jeder Raum hat genau eine Minimallösung. Ausnahme: w03_01_01 mit zwei Lösungen, so seit
Lauf A.

**Geparkt** unter `game/levels/_parked/origami_t3/` (vollständig, mit Bauplan und
`LEVELS.md`, von `verify_all --parked` und `parked_replay` mitgeprüft):
- alter Raum 2 von Level 2,
- alter Raum 3 von Level 4,
- alte Räume 2 und 3 von Level 5,
- alter Raum 1 von Level 10,
- die fünf alten Räume des Abschlusses.

**Level-Gewichte** (Median der Zustände ohne Lehrräume):

| L1 | L2 | L3 | L4 | L5 | L6 | L7 | L8 | L9 | L10 | L11 | L12 | Bonus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 47 | 172 | 306 | 537 | 154 | 412 | 146 | 568 | 293 | 197 | 424 | **480** | 1015 |

### Die neuen Räume im Kurzen

- **w03_02_01 „Auf und zu“, aus w01_02_01 (Gang mit Loch):**
  - Lösung: `R T3,1 R T4,1 R R S4,2 T4,1 R R`.
  - Ein Echo als Stufe, Inky bleibt in der offenen Falte stehen und drückt dann die
    Platte. Den Block in die offene Tür schieben, loslassen, sodass er in die Lücke unter
    der Tür fällt, und wieder drücken.
  - Falle: Der Wurf aus Welt 1 drückt die Platte zu früh, die Falte im Gang wird zur
    Mauer.
  - Bekannte Kulisse: Die Zelle (4,3) als Wand ergäbe dieselbe Lösung. L3 erzwingt dort
    aber Faltboden.
- **w03_04_01, aus w01_03_03 („Tinte ist Budget 3“):**
  - Lösung: `T6,2 T6,2 L T7,2 R S6,5 T4,3 L S7,4 T7,2 R R`.
  - Gedanke: „Faltboden faltet sich nie in etwas hinein.“ Ein Echo hält die Nische als
    Stufe offen. Herausgeholt, faltet sie sich zu, und dasselbe Echo wird darauf die
    letzte Stufe über den Dornen.
  - Falle: das Echo auf die Dornen werfen.
  - Der alte Turm aus Welt 1 klingt in den zwei Würfen in Spalte 6 nach.
- **w03_05_02:**
  - Lösung: `T1,1 R R T8,2 R R`.
  - Der Frosch wirft nur hinüber, nie zurück. Das Echo muss vorher auf der Platte liegen.
  - Falle: sofort selbst springen.
- **w03_05_03:** Platte und Frosch stören sich. Der feste Faltboden am Landeplatz stoppt
  den Flug. Also erst fliegen, dann drücken. Karte `frosch_aufprall`.
- **w03_10_01, aus w01_04_02:**
  - Lösung: `T3,2 R R T2,1 S3,3 L T2,1 L L`.
  - Durch den offenen Faltboden von unten hinaufsteigen und die Stufe zurückholen. Die
    Platte trägt ihren eigenen Boden.
  - Der Reflex aus Welt 1 (links Stufe, hoch, rüber) scheitert harmlos.
- **w03_12_03:**
  - Lösung: `T5,2 L L L T2,2 L T6,4 R S5,6 T7,4 R R`.
  - Der Frosch wirft auch das eigene Echo: Es reißt das Papier, fliegt in die Kuhle, und
    Inky landet darauf. Danach wird dasselbe Echo noch einmal gebraucht.
  - Ohne Frosch ist der Raum unlösbar.
- **w03_12_04:**
  - Lösung: `T3,2 T3,2 L L`.
  - Echo, Echo, dann Inky selbst über den Frosch in die Grube jenseits des Wassers.
  - Nach dem dritten Wurf taucht der Frosch ab. Im nächsten Zug fährt das Schiff durch
    seine Zelle zum Ausgang.
  - Mit `frog_uses` 1, 2, 4 oder 5 und ohne `frog_uses` ist der Raum unlösbar.

## Auslegungen im Wortlaut

**Ausgang ohne Boden (A2.3).** Wortlaut des Auftrags: „Endet Inky eine Aktion im
Ausgang, hat er gewonnen, auch wenn darunter nichts trägt.“ Wörtlich genommen ändert das
nichts, denn ohne Boden endet Inky die Aktion nie im Ausgang, er fällt weiter. Ausgelegt
als:

> **Endet Inkys eigene Bewegung im Ausgang, fällt er dort nicht weiter.** Damit zählen
> Schritt, Stufe, Leiter, Riss-Sprung, Schiffsfahrt, Ende eines Froschflugs und Tragen
> durch Koi oder Bambus.

- **Durchfallen zählt nicht.** Wer im Sturz durch den Ausgang fällt oder ihn im
  Froschbogen überfliegt, landet darunter, ohne Sieg. Ein Sturz ist kein „Betreten“.
- **Reihenfolge bleibt:** Zug, Pipeline, Sieg, dann Regen, Dunkel, Glut. Was erst nach dem
  Sieg käme, zählt nicht mehr.
- Gilt für `E` und `X`.

**Fallender Brocken (A2.1).** Er bleibt in der zerschlagenen Wand stecken, mit der Marke
`ck` im Zustand. Wird er weggeschoben, gilt die normale Regel. Ein späterer Brocken fällt
durch die Lücke. Dazu behoben: Inky fiel durch einen steckenden Brocken hindurch
(`is_solid`, Fehler aus T3).

**Rollender Brocken (A2.2).** „Je Stoß höchstens eine Wand“ zählt über Rollen und Fallen
zusammen.

**`frog_uses`, was ein Wurf ist.** Wortlaut: „Nach dem dritten Wurf taucht der Frosch
ab.“ Ausgelegt als:

> Ein Wurf ist jeder Sprung, bei dem der Flieger (Inky, Echo nass oder trocken, Block) die
> Zelle über dem Frosch verlässt.

- Auch ein kurzer Flug bis zum Hindernis zählt, ebenso einer, dessen Flieger verloren
  geht.
- Ein Hüpfer (erste Bahnzelle belegt) zählt nicht.
- Jeder Frosch zählt nur seine eigenen Würfe.

**`frog_uses`, wann die Zelle Wasser wird.**

> Sofort im Moment des n-ten Wurfs, in derselben Aktion: Die Bahn ist bestimmt, der
> Flieger hat die Zelle verlassen, dann ist die Froschzelle Wasser, dann fliegt und fällt
> der Flieger weiter.

- Das Wasser ist die Pfütze `~`.
- Was später darüber steht oder hineinfällt, fällt hinein wie in jede Pfütze: Ein Echo
  füllt sie, Inky stirbt.
- Ohne `frog_uses` liefert `frog_left` den Wert −1, es wird keine Zahl gezeigt. 0 heißt
  abgetaucht.

**`frog_uses`, das Ziel.** Wortlaut: „zu einem Ziel, das nicht der Ausgang ist (eine
Platte oder ein Tropfen, der den Ausgang öffnet)“. Ausgelegt als: Das Ziel der drei
Würfe liegt nicht am Ausgang und ist nicht der Ausgang. In w03_12_04 ist es die Grube
jenseits des Wassers, die zwei Echos auffüllen, bis Inky darauf landen kann. Den Weg
zum Ausgang öffnet erst das Abtauchen: Das Schiff fährt durch die frühere Froschzelle.
Eine Platte als Ziel gab es in den ersten beiden Fassungen. Der Prüfer fand dort, dass
die Zahl der Würfe keine Rolle spielte.

**Leere Stelle `_`.** Die Zelle ist Luft wie `.`, der Fleck liegt auf der Zelle darunter.
Dort verlangt `check_rooms` L7 festen Boden. Eine feste Zelle wäre eine Stufe, also eine
Regel; die leere Stelle soll keine haben.

**`fold_of`, „gleicher Grundriss“.**
- Gleiche Größe.
- Jede Wand bleibt Wand oder wird Faltboden.
- Keine neue Wand.
- Höchstens 4 weitere geänderte Zellen.
- Faltboden mit Platte seiner Gruppe ist Pflicht.

**`skin`.** Ein Raumkopf wie `look`, ohne die Prüfung L1. Er ändert Optik und Gefühl,
nicht die Objekte der Welt.

## Regeln, die sich als schlecht erweisen

1. **Zwei rissige Wände in einer Reihe** lassen sich mit einem Brocken nicht beide
   brechen (A2.2). Der Brocken liegt nach dem ersten Bruch direkt vor der zweiten Wand
   und lässt sich nicht gegen sie schieben.
   - **Vorschlag:** so lassen und keine solchen Räume bauen, oder ein Schub direkt gegen
     eine rissige Wand bricht sie.
2. **Wurf ins Gegenfrosch-Wasser** (B.2): Trägt eine Kette den Flieger in derselben
   Aktion zurück auf einen Frosch, der gerade abgetaucht ist, stirbt Inky sofort. Das ist
   regelrecht, aber kaum vorherzusehen. In keinem Raum kommt es vor.
   - **Vorschlag:** `frog_uses` nie mit Ketten kombinieren.
3. **Die Gewichtsregel A1 gegen klare Frosch-Ideen.** Siehe oben. Das Gewicht belohnt
   Räume, in denen Echos lange beweglich bleiben. Ein „letzter Wurf“ ist kurz (w03_12_04:
   42 Zustände).
   - **Vorschlag:** Für Welt 3 A1 über die beiden schwersten Räume des Levels messen,
     oder dem Abschluss einen gefühlten statt gerechneten Vorrang lassen.
4. **`exit_floorless` als Tipp** steht auch an Räumen, die ihn nicht brauchen:
   - Faltboden oder Wasser unter dem Ausgang, z. B. w03_12_04, w03_08_02, w03_11_02.
   - Der Tipp ist dort harmlos.
   - In w02_08_03 braucht nur der geheime Weg A2.3, der Tipp hängt nur in Welt 3.
5. **Bekannter Fehler aus T3, nicht behoben:** `is_solid` bei ausgebrannter Zelle mit
   Block. In keinem Raum relevant.

## Die zwei Fragen

### Trägt der Raum mit `frog_uses: 3` das Gefühl „ich benutze ihn ein letztes Mal“?

Ja, in der dritten Fassung. Antwort des Prüfers:
- Der letzte Wurf gilt Inky selbst.
- Das Abtauchen sieht man in einem eigenen Zug.
- Danach fährt man bewusst durch die Stelle, an der der Frosch saß.

Ein Zählrätsel ist es nicht: Zwei Würfe sind nötig, um die Grube bis zur Höhe des Schiffs
zu füllen, das Zählen fällt damit zusammen. **Man erlebt den Countdown, man plant ihn
nicht.** Mit 4 Zügen ist der Raum für ein eigenes Rätsel dünn. Als kurzer Gefühls-Takt
zwischen dem schweren Raum 3 und dem langen Raum 5 trägt er.

Ob das Gefühl wirklich entsteht, hängt an der Animation:
- die Zahl 3, 2, 1 über dem Frosch,
- das Abtauchen mit den Ringen,
- das Wasser an seiner Stelle.

Darum steht es oben in der Spieltest-Liste.

Die zwei Fassungen davor trugen es nicht. Die erste war Erzählung statt Entscheidung, in
der zweiten spielte die Zahl der Würfe keine Rolle, und der letzte Wurf fiel mit dem Sieg
zusammen.

### Erkennt man die nachgefalteten Räume als Räume aus Welt 1 wieder?

Am Bild ja, beim Spielen unterschiedlich stark:
- **w03_02_01 (Gang mit Loch):** gut. Der Umriss ist klein und typisch, der Kernwurf auf
  die Platte im Loch ist derselbe wie in Welt 1, und genau dieser Reflex ist die Falle.
- **w03_10_01:** gut. Der Reflex aus Welt 1 (Stufe links, hoch, rüber) ist der erste
  Versuch und scheitert harmlos, weil man durch die offene Klappe fällt.
- **w03_04_01:** nur am Bild. Der Umriss ist zellgenau der von w01_03_03, aber gespielt
  wird nur rechts und in der Grube. In keinem der 213 Zustände betritt Inky die linke
  Hälfte (Start oben links, Schacht), die den Welt-1-Raum ausmacht.

Die erste Fassung von w03_04_01 war wiedererkennbar, aber ein Abklatsch. Das war der
Zielkonflikt. Mit dem Maßstab „höchstens die Hälfte der Welt-1-Züge in gleicher
Reihenfolge“ war beides zusammen nicht zu bekommen.

# Tests und Abgabe

Alle Tests grün. Ausgeführt hat sie der test-laeufer auf dem zusammengeführten Stand
(bc318f4), mit `pruefe_welt.py` und `run_all_tests.sh`. Jede Godot-Instanz lief mit
eigenem `APPDATA`.

| Prüfung | Ergebnis |
|---|---|
| Gleichheit Solver ↔ Spiel | GRÜN |
| Regelfälle (`test_new_rules.py`) | 561 Fälle, 0 Fehler (vor dem Lauf 509) |
| `verify_all.py` | 205 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `verify_all.py --parked` | 74 geparkte Räume, 0 Fehler |
| `check_rooms.py` | 65 Level, 205 Räume, 0 Fehler, 7 Warnungen |
| replay_all | 205 Räume gespielt, 0 Fehler |
| parked_replay | 74 Räume gespielt, 0 Fehler (vor dem Lauf 64, davon 4 stumm übersprungen) |
| playthrough_all | 65 Level, 205 Räume, 4302 Aktionen über Eingabe, 0 Fehler |
| safe_area_test | 3312 Prüfungen, 0 Fehler |
| origami_view_test (neu) | 67 Prüfungen, 0 Fehler |
| alle übrigen Godot-Tests (zusammen 23 Läufe) | je 0 Fehler, 0 Skriptfehler |

Einzelne Zahlen der übrigen Tests: sound 137, flow 376, gesture 264, new_view 128,
rain_view 312, wut_view 108, echo_anim 366, worlds 110, new_rules 62, migrate 49.
`sound_test` war während der Arbeit einmal rot, unter Last der parallelen Agenten (Abstand
Echo–Platte 48 bis 73 ms statt 80 bis 160 ms). Bei der Abgabeprüfung war er grün. T1
nennt ihn schon als Wackler.

**Die 7 Warnungen:**
- W6d für Welt 1,
- W6 für Welt 3 (254 unter Welt 2 mit 306) und für Welt 4 (211 unter Welt 3),
- A1 für Welt 1,
- A1 für Welt 3, dreimal (gegen w03_04, w03_08 und w03_13).

Durch T4 weggefallen sind:
- A5 für alle Bonuslevel, durch A2.4,
- W6d für Welt 2.

Neu ist A1 für Welt 3. Vorher bestand er nur, weil der alte Abschluss (Gewicht 1024)
knackbar war.

**Unverändert:**
- **Gegen den Stand vor Teil B (f1cff08):** Welt 1, 2, 4 und 5 sind in Lösung, par,
  Länge, Zuständen, min, Falle und Tinte gleich, je 41 Räume.
  - Welt 1: Summe par 65, Summe Länge 352, Summe Zustände 9305.
  - Welt 2: Summe par 72, Summe Länge 379, Summe Zustände 22565.
  - Welt 4: Summe par 48, Summe Länge 336, Summe Zustände 32619.
  - Welt 5: Summe par 69, Summe Länge 456, Summe Zustände 35552 (vor dem Lauf 35621; Unterschied allein w05_10_01
    aus Teil A).
- **Gegen den Stand vor dem Lauf (a50ae3a):**
  - Welt 4 ist ganz unverändert.
  - Welt 1 und 5 weichen nur in w01_07_03 und w05_10_01 ab, beides Teil A.
  - Welt 1 vor dem Lauf: Summe Zustände 9501 (Unterschied allein w01_07_03: 790 → 594).

**Spielstand von Kiki:** `progress.save` ist unverändert: 2479 Bytes, Version 3,
08.12.2026, 13:25:14.

**Abgabe:** `handoff/lauf_t4.zip`; APK siehe `APK.txt`.

# Fragen an die Regie

1. **A1 für Welt 3:** Der Abschluss wiegt 480 und liegt hinter w03_04 (536), w03_08 (568)
   und dem Bonus (1015). Soll ich weiter suchen, die Messung für Welt 3 ändern (Vorschlag
   oben), oder bleibt es so?
2. **Rückblicke im Abschluss:** R2 und R5 wiederholen Ideen aus Level 11 und 8 mit neuer
   Zutat. Ist ein Abschluss mit zwei Rückblicken gewollt („alles noch einmal“), oder
   sollen sie neu?
3. **w03_12_04 ohne Platte:** Reicht die Grube als Ziel der drei Würfe, oder soll es eine
   Platte sein?
4. **w03_04_01:** Die linke Hälfte ist reine Kulisse für die Wiedererkennung. Ist das in
   Ordnung?
5. **w03_13_03:** Der Frosch im Bonus hat `frog_mood 2`, obwohl er im Abschluss
   abgetaucht ist. Soll der Bonus einen anderen Frosch zeigen, einen ohne Klebestreifen
   oder gar keinen?
6. **w03_11_03:** Der geheime Ausgang ist mit voller Tinte der kürzeste Weg im Raum
   (3/7 gegen 2/14). G6 ist erfüllt, weil er mehr Tinte braucht. Fühlt er sich wie ein
   Geheimnis an?
7. **Level-Name „Halbe Fahrt“ (w03_04):** Der erste Raum hat jetzt kein Schiff. Umbenennen?
