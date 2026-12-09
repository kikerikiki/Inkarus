# Bericht Lauf T5: Welt 5 „Pinsel“ (Akzeptanz)

Branch `redo/rooms`. Entscheidungen: `docs/DECISIONS.md`, Abschnitte „Lauf T5, Regeln“
(T5.1–T5.5), „Lauf T5, Werkzeug“ (T5.6–T5.7) und „Lauf T5, Teil 4“. Bilder:
- `docs/screenshots/t5/welt5/`: je Mechanik und Darstellung (altes Echo, Kopfschütteln,
  Helligkeit, Tod/Neustart, Träne, Levelauswahl, Ende, Karten), 53 Bilder.
- `docs/screenshots/t5/raeume/`: je neuem oder geändertem Raum, 9 Bilder.
- `docs/screenshots/t5/offenes_blatt/`: fünf Strichbilder des letzten Raums.
- `docs/screenshots/t5/bild_fertig.png`: das fertige Bild nach dem Durchspielen aller
  41 Räume mit den gespeicherten Lösungen; `ende_echt_*.png`: das Ende mit diesem Bild.

Welt 1 bis 4 sind nicht angefasst. Nichts aus T6 und T7 ist vorgezogen.

## Spieltest-Liste für Kiki

Aus den Listen der Raum-Prüfer, zusammengefasst auf zehn Punkte.

1. **Welt 5, Level 2, Raum 2 (Lehrraum altes Echo).** Oben auf dem alten Echo ist die
   Tinte alle. Versuchst du, das alte Echo zu holen? Liest du das Kopfschütteln als
   „das bleibt“ und greifst dann zu deinem eigenen Echo?
2. **Welt 5, Level 2, Raum 2.** Nach dem Schieben liegt das alte Echo einen Zug lang auf
   Inkys Kopf und fällt erst, wenn du zurücktrittst. Wirkt das richtig? Ist der erste
   Schritt nach links (Block versinkt, Raum verloren) in einem Lehrraum fair, und sind
   12 Aktionen für die erste Begegnung zu lang?
3. **Welt 5, Level 4, Raum 3.** Siehst du ohne Karte, dass das blasse Echo auf der
   Klappe liegt und fällt, wenn du auf die Platte trittst? Siehst du den Strich
   erscheinen, bevor es fällt? Fühlt sich die Landung auf der Brücke wie deine Idee an?
4. **Welt 5, Level 7, Raum 1.** Siehst du, dass das alte Echo am Pinselpunkt klebt,
   aber keinen Strich zieht? Fühlt sich die Rückfahrt zum Holen deines eigenen Echos
   (eine ganze Koi-Runde) wie Lösung oder wie Laufarbeit an? Ist der Raum als Einstieg
   ins Level zu schwer? (Prüfer schlägt vor, Raum 1 und 3 zu tauschen, siehe Fragen.)
5. **Welt 5, Level 12, Raum 3.** Willst du unten, wenn dir nach der Pfütze die Tinte
   fehlt, das alte Echo holen? Fühlt sich das alte Echo dort anders an als eine
   Mauerstufe?
6. **Welt 5, Level 12, Raum 5 (das offene Blatt).** Merkst du ohne Karte, dass die
   übrige Tinte für Striche fürs Bild da ist? Fühlt sich das Blatt frei an, oder gehst
   du einfach die rechte Leiter hoch? Findest du den zweiten Weg (linke Leiter und
   Brücke)?
7. **Welt 5, Level 12 als Ganzes.** Fühlt sich der Abschluss wie eine Steigerung an,
   oder ist Raum 3 (1034 Zustände zwischen 3422 und 3470) eine Pause?
8. **Welt 5, Level 13, Raum 3 (Regen im Bonus).** Verstehst du in der Optik von Welt 4
   ohne Karte, dass das untere Echo erst mit dem zweiten darüber trocknet und die
   Platte drückt? Ist die Zeitgrenze (null Spielraum) fair? Wirkt der Raum wie eine
   gewollte Erinnerung an Welt 4 oder wie eine Wiederholung von „Schirm 2“ (w04_07_02)?
9. **Levelauswahl Welt 5 (das Bild).** Siehst du beim Spielen, wie das Bild wächst?
   Sind die Striche in den Feldern groß genug, um etwas zu erkennen? Fehlt dir der
   Knoten des Bonuslevels oben auf dem Blatt?
10. **Das Ende.** Ist das Tempo (32 s Bild mit Abspann, dann leeres Blatt mit dem ersten
    Strich) richtig? Bleibt die Musik ohne Bruch? Willst du das Bild am Ende anschauen?

# Wer was gemacht hat

Alle Arbeit haben Subagents aus `.claude/agents/` gemacht. Der Haupt-Agent hat
koordiniert, zusammengeführt, die gemeinsamen Dateien erzeugt und diesen Bericht
geschrieben.

| Schritt | Subagent | Ergebnis |
|---|---|---|
| Regeln | regel-agent (allein, zuerst) | altes Echo `A`, `free: true` mit F1–F6, Regen im Bonus geprüft; Commit 0979190; 637 Regelfälle (vorher 561) |
| L2 | raum-bauer + raum-pruefer | Lehrraum altes Echo w05_02_02; **1 Rücklauf** |
| L4 | raum-bauer + raum-pruefer | w05_04_03 mit altem Echo; freigegeben, danach eine Textzeile berichtigt |
| L7 | raum-bauer + raum-pruefer | w05_07_01 mit altem Echo; **1 Rücklauf** |
| L10 | raum-bauer + raum-pruefer | **2 Rückläufe, dann abgebrochen**; Level 10 bleibt wie vor dem Lauf |
| L12 | raum-bauer + raum-pruefer | Abschluss neu geordnet, Raum 3 altes Echo, Raum 5 offenes Blatt; **3 Rückläufe** für Raum 3, dann Entscheidung des Haupt-Agenten (siehe Auslegungen) |
| L13 | raum-bauer + raum-pruefer | Bonus-Raum 3 mit Regen; freigegeben, danach zwei kleine Nacharbeiten |
| Darstellung | darstellung (parallel) | Teil 4 ganz; Nacharbeit nach dem Zusammenführen (Kartenbild, Raumbilder, fertiges Bild) |
| Tests | test-laeufer | ganze Testreihe auf dem zusammengeführten Stand |

Rückläufe zusammen: **7** (L2 1, L7 1, L10 2, L12 3).

**Woran die Rückläufe hingen.** Fast alle am alten Echo. Der erste Maßstab war
„`A`→`.` und `A`→`#` ändern die Lösung“. Der L10-Prüfer zeigte im ersten Anlauf, dass
das nicht reicht: Ein altes Echo, das nur auf dem Koi mitfährt, rechnet genau wie ein
Block, und als holbares Echo gerechnet ändert sich nichts. Daraufhin galt für alle
Räume ein schärferer Maßstab:
- `A`→`B` (Block) und `A` als normales, zurückholbares Echo (Tinte beim Holen zurück,
  kürzeste Lösung bei voller Tinte) müssen eine andere Lösung oder Unlösbarkeit geben;
- es muss einen Moment geben, in dem man ein normales Echo zurückholen würde.

Der L12-Prüfer fand außerdem einen Rechenfehler im Prüfskript des Bauers (es hielt bei
der kleinsten lösenden Tinte an statt die kürzeste Lösung bei voller Tinte zu suchen).

Ein Befund kam dreimal (L2 erster Lehrraum, L10 zweiter Anlauf, L12 Raum 3 erster
Anlauf): **Ein altes Echo, das ruht und nichts trägt, rechnet wie eine Wand.** Ersetzt
man es samt seinem Halt durch `#`, ergibt sich Zug für Zug dieselbe Lösung. Siehe
„Regeln, die sich als schlecht erweisen“.

# Was fertig ist

**Regeln (1.1, 1.2).**
- Altes Echo `A`: vorgesetztes trockenes Echo, nicht zurückholbar, keine Tinte, nie
  nass, zieht auf dem Pinselpunkt keinen Strich, bleibt beim Schieben und auf dem Koi
  alt. Tipp darauf: Kopfschütteln, Ton `reject`, kein Zug.
- `free: true` nur in w05_12_05; `check_rooms` prüft F1–F6.
- Beide Regelseiten (Solver und Spiel) rechnen gleich, mit Paritätsräumen.

**Räume (2.1).** Vier Räume mit altem Echo, die alten Räume geparkt in
`game/levels/_parked/pinsel_t5/`:
- w05_02_02 Lehrraum (Karte `altes_echo`): A liegt auf einem Block, man holt das
  eigene Echo statt des alten, schiebt den Block, A fällt als Stufe.
- w05_04_03: A fällt durch die Klappe auf den frischen Strich und ist die Stufe.
- w05_07_01: Der Koi trägt A auf den Pinselpunkt, A klebt ohne Strich; man holt das
  eigene Echo und baut auf dem alten.
- w05_12_03: siehe Abschluss.

**Abschluss (2.2).** Räume neu geordnet: 1 = alter Raum 2, 2 = alter Raum 5,
3 = neu mit altem Echo, 4 = unverändert mit Tropfen, 5 = das offene Blatt. Geparkt:
alte Räume 1 und 3. Gewicht (Median Räume 1–4) **3251**, das schwerste Level der Welt
(nächstes w05_10 mit 1388). A1 erfüllt.
- Offenes Blatt: keine Innenwände, nur Pinselpunkte, ink 3 bei par 1, nichts tödlich,
  Ausgang nur über eigene Striche. **34 Strichbilder** (vollständig, 23 102 Zustände).

**Bonus (2.3).** `fold inverse` in allen drei Räumen. Raum 3 neu mit `rain 3` und
`skin 4`; der Regen trägt (ohne Regen par 1 statt 2). Kein geheimer Ausgang, G6 betrifft
es nicht. Der alte Raum 3 (`wet`) ist geparkt.

**Darstellung (4).** Alles aus 4.1 bis 4.4 ist eingebaut, mit Bildern:
- altes Echo (eigenes Bild, folgt dem Skin nicht), Kopfschütteln mit `reject`;
- Bild aus den Strichen: beim Sieg gespeichert, Levelauswahl als hohes Blatt mit Spirale
  aus `felder.json`, Spielstand-Version 5 mit Umstellung (leeres Bild, Test in
  `migrate_test`);
- Helligkeit in 11 Stufen, Wurf 15 % langsamer, weiche Landung, Tod `tod_tusche`,
  Neustart rückwärts, Tropfen als `traene`, alles mit „Bewegung reduzieren“;
- Ende ohne Ende-Bildschirm: Bild von unten nach oben, Abspann aus `credits.txt`,
  leeres Blatt mit `erster_strich`, zurück zur Weltkarte, Musik läuft weiter;
- Ton-Slots `reject` (gab es schon), `brush_end`, `credits` (stumm); Plätze für 6 Fetzen
  und die Bildfolge in `story.json` (leer, Kikis Texte unangetastet); Kartenbilder
  „Altes Echo“ und „Das offene Blatt“ (aus dem echten Raum w05_12_05).

**Werkzeug.** `rooms_lib` kennt das alte Echo als Mechanik (`CACHE_VERSION` 26), G2 hat
eine Ausnahme für die Einführung mit bekannten Trägern (T5.7).

# Was nicht fertig ist

- **Level 10 ohne altes Echo.** Zwei Anläufe fielen durch (Koi-Fracht = Block; A auf
  Pinselpunkt = Wand, dazu Sackgasse ohne Zug und Doppel zu w05_12_03). Der Auftrag
  verlangt 3 bis 4 umgebaute Räume; mit L2, L4, L7 und L12 sind es vier. Level 10 bleibt
  darum, wie es war.
- **Platzhalter:** `credits.txt`, Töne `brush_end` und `credits`, 6 Fetzen-Texte,
  Bildfolge `finale_pinsel`.
- **Das Bild ist dünn** (siehe die zweite Frage). Keine Änderung in diesem Lauf.

## Alle Räume von Welt 5

Status gegen den Stand nach T4 (4aa8515). Rechenzeit: gemessen mit `solver.solve`; beim
offenen Blatt zusätzlich die vollständige Strichbild-Suche, etwa 15 s.

| Raum | Status | Größe | Länge | par | Tinte | Zustände | bei par | Falle | Muster | Rechenzeit |
|---|---|---|---|---|---|---|---|---|---|---|
| w05_01_01 | unverändert | 9x6 | 7 | 1 | 1 | 43 | 43 | – | umdeutung | 0.0 s |
| w05_01_02 | unverändert | 10x9 | 14 | 1 | 1 | 140 | 140 | m4,1 (unloesbar) | richtung | 0.1 s |
| w05_01_03 | unverändert | 10x6 | 7 | 1 | 1 | 156 | 156 | m3,2 (unloesbar) | reihenfolge | 0.2 s |
| w05_02_01 | unverändert | 8x8 | 10 | 1 | 1 | 50 | 50 | – | umdeutung | 0.0 s |
| w05_02_02 | neu (Lehrraum altes Echo) | 8x7 | 12 | 1 | 1 | 45 | 45 | m4,4 (unloesbar) | nicht_zurueckholen | 0.0 s |
| w05_02_03 | unverändert | 8x8 | 9 | 1 | 1 | 138 | 138 | m3,2 (unloesbar) | reihenfolge | 0.2 s |
| w05_03_01 | unverändert | 9x10 | 9 | 2 | 2 | 290 | 290 | m2,2 (unloesbar) | stuetze | 0.2 s |
| w05_03_02 | unverändert | 9x9 | 13 | 2 | 2 | 504 | 504 | m6,5 (unloesbar) | stoeren | 0.5 s |
| w05_03_03 | unverändert | 10x11 | 13 | 2 | 2 | 257 | 257 | 6,1 (unloesbar) | umdeutung | 0.1 s |
| w05_04_01 | unverändert | 10x8 | 13 | 1 | 1 | 83 | 83 | – | stuetze | 0.1 s |
| w05_04_02 | unverändert | 10x9 | 10 | 2 | 2 | 248 | 248 | m4,3 (unloesbar) | reihenfolge | 0.1 s |
| w05_04_03 | neu (altes Echo) | 10x9 | 11 | 1 | 1 | 217 | 217 | m1,5 (unloesbar) | zeit | 0.1 s |
| w05_05_01 | unverändert | 7x8 | 6 | 1 | 2 | 263 | 58 | – | umdeutung | 0.1 s |
| w05_05_02 | unverändert | 10x11 | 13 | 2 | 2 | 850 | 850 | 5,5 (umweg) | stoeren | 0.6 s |
| w05_05_03 | unverändert | 10x6 | 10 | 1 | 1 | 58 | 58 | 6,2 (unloesbar) | sicherer_weg_falsch | 0.0 s |
| w05_06_01 | unverändert | 10x8 | 7 | 1 | 1 | 178 | 178 | – | zeit | 0.1 s |
| w05_06_02 | unverändert | 10x7 | 10 | 1 | 1 | 77 | 77 | m3,4 (tot) | stuetze | 0.1 s |
| w05_06_03 | unverändert | 9x8 | 10 | 2 | 2 | 460 | 460 | m2,3 (unloesbar) | sicherer_weg_falsch | 0.2 s |
| w05_07_01 | neu (altes Echo) | 10x9 | 16 | 1 | 1 | 224 | 224 | m3,4 (unloesbar) | nicht_zurueckholen | 0.1 s |
| w05_07_02 | unverändert | 10x10 | 9 | 2 | 3 | 1726 | 410 | m3,1 (tot) | reihenfolge | 0.6 s |
| w05_07_03 | unverändert | 10x8 | 9 | 2 | 2 | 1053 | 1053 | m2,2 (tot) | umdeutung | 0.5 s |
| w05_08_01 | unverändert | 10x6 | 10 | 1 | 1 | 147 | 147 | – | zeit | 0.2 s |
| w05_08_02 | unverändert | 10x7 | 13 | 2 | 2 | 696 | 696 | m2,3 (tot) | knappheit | 0.4 s |
| w05_08_03 | unverändert | 9x8 | 12 | 2 | 2 | 782 | 782 | m5,3 (unloesbar) | richtung | 0.4 s |
| w05_09_01 | unverändert | 10x5 | 8 | 1 | 1 | 47 | 47 | – | zeit | 0.1 s |
| w05_09_02 | unverändert | 10x5 | 9 | 1 | 1 | 94 | 94 | 4,2 (unloesbar) | umdeutung | 0.0 s |
| w05_09_03 | unverändert | 9x7 | 13 | 2 | 2 | 452 | 452 | m3,5 (tot) | reihenfolge | 0.2 s |
| w05_10_01 | unverändert | 9x8 | 16 | 2 | 3 | 6960 | 1444 | m4,3 (unloesbar) | stuetze | 3.3 s |
| w05_10_02 | unverändert | 10x7 | 13 | 2 | 2 | 1388 | 1388 | m2,1 (unloesbar) | zeit | 0.5 s |
| w05_10_03 | unverändert | 9x11 | 14 | 2 | 2 | 576 | 576 | m4,7 (nein) | reihenfolge | 0.7 s |
| w05_11_01 | unverändert | 10x11 | 7 | 2 | 2 | 529 | 529 | m3,5 (unloesbar) | richtung | 1.3 s |
| w05_11_02 | unverändert | 10x9 | 12 | 3 | 3 | 1534 | 1534 | 4,2 (unloesbar) | knappheit | 1.1 s |
| w05_11_03 | unverändert | 9x9 | 9 | 2 | 2 | 713 | 713 | 5,1 (unloesbar) | stuetze | 0.4 s |
| w05_12_01 | verschoben (alt Raum 2) | 10x8 | 16 | 2 | 2 | 3080 | 3080 | 3,4 (unloesbar) | stuetze | 1.3 s |
| w05_12_02 | verschoben (alt Raum 5) | 9x9 | 16 | 3 | 3 | 3422 | 3422 | m3,4 (unloesbar) | reihenfolge | 1.0 s |
| w05_12_03 | neu (altes Echo) | 10x9 | 16 | 2 | 2 | 1034 | 1034 | – | nicht_zurueckholen | 0.5 s |
| w05_12_04 | unverändert | 9x7 | 11 | 3 | 4 | 3470 | 1123 | m6,3 (nein) | gefahr_als_werkzeug | 2.0 s |
| w05_12_05 | neu (offenes Blatt, free) | 10x14 | 13 | 1 | 3 | 23102 | 196 | – | umdeutung | 0.2 s |
| w05_13_01 | unverändert | 10x8 | 6 | 1 | 1 | 74 | 74 | 5,3 (unloesbar) | umdeutung | 0.1 s |
| w05_13_02 | unverändert | 10x7 | 12 | 2 | 2 | 629 | 629 | m7,2 (unloesbar) | stuetze | 0.4 s |
| w05_13_03 | neu (Regen, skin 4) | 10x7 | 7 | 2 | 2 | 878 | 878 | m2,3 (unloesbar) | stoeren | 0.7 s |

„bei par“: Zustände bei Tinte = par. „Muster“: Irrweg-Art aus `! art`. Falle: Kopf `trap` mit Art; `–` heißt kein Kopf (w05_12_03: Falle mitten im Raum, nach `R` ist `T4,6` unlösbar).

## Der letzte Raum: das offene Blatt

```
##########
#........#
#........#
#.e.....w#
#........#
#....n...#
#........E
#..e.....#
#........#
#........#
#........#
#........#
#Sn..e..n#
##########
```

- `free`, `note offenes_blatt`, ink 3, par 1, kürzeste Lösung 13 Züge (nur die rechte
  Leiter).
- **34 Strichbilder** (vom Bauer und vom Prüfer unabhängig gezählt, Suche vollständig,
  23 102 Zustände): 1 Bild mit einem Strich, 8 mit zwei, 25 mit drei. 7 Strichplätze.
- Zwei Wege hinaus: die rechte Leiter (in 28 der 34 Bilder) oder die linke Leiter mit
  der Brücke (6 Bilder). Alles andere ist Schmuck (Himmelslinien, Himmelsleiter, kurze
  Bodenbrücke).
- Die fünf Bilder in `docs/screenshots/t5/offenes_blatt/`:
  1. `free_bild_1.png`: nur die rechte Leiter, 13 Züge.
  2. `free_bild_2.png`: linke Leiter und Brücke, 14 Züge.
  3. `free_bild_3.png`: linke Leiter, Brücke und Himmelslinie von rechts.
  4. `free_bild_4.png`: drei Leitern.
  5. `free_bild_5.png`: Himmelslinie von links, Brücke und rechte Leiter, 40 Züge.

## Auslegungen im Wortlaut

**Altes Echo (T5.2, regel-agent):** „Überall, wo die Regeln ‚Tinte‘ oder ‚trockene Tinte‘
sagen, zählt das alte Echo mit … Vier Ausnahmen, alle aus dem Auftrag oder seiner
Begründung (‚schon lange trocken, seine Zeit ist vorbei‘): 1. Nicht zurückholen …
2. Keine Tinte: `spent` ändert sich nie durch ein altes Echo, auch nicht, wenn es vergeht
… 3. Nie nass … Im Regen wird es nicht nass, hat keinen Zähler und verläuft nie. Dach ist
es trotzdem (fest). 4. Kein Strich: Auf einem Pinselpunkt klebt es, zieht aber nie einen
Strich (Auftrag). Der Punkt ist damit besetzt (kein Wurf darauf). Inky schiebt ein altes
Echo nie (trockene Echos sind nicht schiebbar).“

**Tipp auf das alte Echo (Darstellung):** „Tipp und Sauggeste: Beides ist ein Nein:
Kopfschütteln …, Ton `reject` …, Meldung ‚Dieses Echo bleibt‘. Kein Zug, kein Takt, kein
Undo-Schritt. Auf eine trockene Statue heißt ein Tipp ‚hinaufsteigen‘; beim alten Echo
nicht: Man steigt per Schritt oder per Tipp auf die Zelle darüber.“

**Speichern der Striche (Darstellung):** „Gespeichert werden die Striche beim Sieg nur für
Räume `w05_*`, mit `PuzzleRules.strokes`. Nochmal spielen ersetzt die Striche des Raums
(auch durch weniger). Der Tropfen bleibt, wenn er einmal eingesammelt wurde.
Spielstand-Version 5; Version 4 bekommt ein leeres Bild (`migrate_v4`, Test in
`migrate_test`).“ Ein Strich ist (Raum, Startzelle, Richtung, Länge, Art); die Startzelle
ist die erste Strichzelle neben dem Pinselpunkt, ein Strich der Länge 0 ist kein Strich
(T5.4).

**`free: true` (T5.4):** „Inky wirft im offenen Blatt sein letztes Stück nicht … ‚Nichts
kann töten‘ gilt damit auch für das letzte Stück.“ Strichbilder sind alle Siege bei der
Tinte des Raums, nicht nur die kürzesten.

**„Nicht Kulisse“ beim alten Echo (Haupt-Agent).** Geprüft wurde in allen vier Räumen:
`A`→`.`, `A`→`#`, `A`→`B`, `A` als normales holbares Echo bei voller Tinte; jede andere
Mechanik einzeln und paarweise. Zusätzlich hatte ich „A und sein Halt als Wand“
verlangt. Diese Zusatzprobe steht nicht im Auftrag. Für w05_12_03 habe ich sie nach drei
Rückläufen fallen gelassen: Der Raum hängt am Nicht-Zurückholen (als holbares Echo gäbe
es die kürzere Lösung `R R T4,6 R R R R T5,5 S7,6 T8,4 R U R`, 13 statt 16 Züge), aber
an seiner Ruhezelle rechnet A wie eine Wand (gleiche Lösung, gleiche 1034 Zustände). Die
Kulisse, die nur die Wand-Probe bestehen ließ (Klappe und Platte unter A), ist entfernt.
Frage an die Regie unten.

**G2 für das alte Echo (T5.7).** Ein isolierter Lehrraum könnte das alte Echo nur als
Wand zeigen. Darum darf es mit schon bekannten Trägern (Block, Pfütze, Tür, Platte,
Faltboden, Koi, Pinselpunkte) eingeführt werden, wie die Lampe mit `nass`.

**Bonus-Regen:** „Nichts an Regen, Wolke oder Dunkel ist an Welt 4 gebunden … Keine
Lockerung nötig.“ (T5.5)

## Regeln, die sich als schlecht erweisen

1. **Das ruhende alte Echo ist eine Wand.**
   - Beleg: L2 erster Lehrraum (n+A→`#`: gleiche Lösung, 26 Zustände), w05_10_03
     zweiter Anlauf (gleiche Lösung Zug für Zug), w05_12_03 (gleiche Lösung, 1034
     Zustände). Der Bauer von L12 hat dazu alle Träger durchgesehen: Platte, Tür,
     Faltboden, Weichpapier unter A sind dauernd im selben Zustand, weil nichts A je
     wegnimmt. Nur bewegtes A (Koi, Fallen) ist mehr als eine Wand.
   - Folge: Die Karte sagt „darauf bauen, nicht zurückholen“. Rechnerisch ist „darauf
     bauen“ bei ruhendem A dasselbe wie auf eine Mauer steigen; was bleibt, ist das
     Gefühl, es holen zu wollen.
   - Vorschlag: Inky darf ein altes Echo schieben (wie einen Block), oder das alte Echo
     fällt, wenn man darunter gräbt/zurückholt. Dann hätte „bleibt, aber bewegt sich“
     Folgen, die eine Wand nicht hat.
2. **G2 widerspricht „nicht Kulisse“ beim alten Echo.** Beleg: Der Lehrraum mit Block
   und Pfütze war G2-FAIL. Gelöst mit T5.7. Vorschlag: so lassen.
3. **Waage: Gewicht auf der gehobenen Schale zählt nicht** (Befund des L12-Bauers,
   `scale_pans` in `solver.py`, um Zeile 499, zählt nur `home-1` und `home`). Liegt A auf
   einer Schale, bleibt die andere für immer oben, auch wenn Inky darauf steht. Beleg:
   Raster `s2` des Bauers (unlösbar, weil die gehobene Schale nicht sinkt). Vorschlag:
   von der Regie prüfen lassen, ob das gewollt ist.
4. **Sackgassen ohne einen einzigen Zug.** Mehrere Prüfer fanden Zustände ohne Zug (Inky
   in einer Grube), z. B. w05_13_03 (Grube), w05_12_03 erster Anlauf. Das Spiel erkennt
   „kein Zug“ nicht; nur Neustart hilft. Vorschlag: Bei „kein Zug“ einen Hinweis auf
   Neustart zeigen.
5. **slack 0 je Welt.** Der L7-Prüfer zählte 30 Räume mit slack 0 in Welt 5, die Grenze
   „höchstens 5“ ist längst überschritten (vor diesem Lauf). `check_rooms` prüft nur das
   Finale (A3). Vorschlag: Grenze klären oder als Welt-Prüfung einbauen.
6. **`flash_reject` ist rot.** Rot heißt nur tödlich. Für das alte Echo wird es nicht
   benutzt; generell sollte es weichen (Befund der Darstellung).

## Die zwei Fragen

### Fühlt sich das alte Echo wie etwas an, das bleibt, oder wie eine Wand?

Rechnerisch: in zwei von vier Räumen wie etwas, das bleibt, in zweien wie eine Wand, die
man holen möchte.
- **w05_04_03 und w05_02_02:** A fällt, wenn sein Halt weggeht, und liegt dann dort, wo
  nie eine Wand wäre. Das ist mehr als eine Wand.
- **w05_07_01:** Der Koi trägt A auf den Pinselpunkt; dort klebt es ohne Strich und
  streift Inky vom Koi. Auch mehr als eine Wand.
- **w05_12_03:** A ruht von Anfang an. Was es von einer Wand trennt, ist nur der Wunsch,
  es zu holen, wenn die Tinte fehlt (als holbares Echo gäbe es den kürzeren Weg).
- Das Kopfschütteln mit „Dieses Echo bleibt“ ist der einzige Moment, in dem das Spiel
  das Bleiben ausspricht. Ob das trägt, kann nur Kiki im Spieltest sagen (Punkte 1, 4, 5).

### Ergibt das Bild nach einem echten Durchspielen etwas, das man anschauen will?

Ehrlich: noch nicht. `docs/screenshots/t5/bild_fertig.png` ist nach dem Durchspielen
aller 41 Räume mit den gespeicherten Lösungen über die echte Siegeslogik entstanden.
- Die meisten Räume tragen ein bis zwei kurze Striche. In Feldern von 250 × 200 Punkten
  auf einem Blatt von 1290 Punkten Breite sind das kleine, verstreute Zeichen. Es
  entsteht kein Motiv; die Vorlage (25 %) trägt das Bild mehr als die Striche.
- Am meisten sieht man in der Mitte, wo das große Feld des offenen Blatts liegt
  (Leitern).
- Die Bonusräume ziehen keine Striche (keine Pinselpunkte), ihr Feld oben bleibt leer.
- Vorschlag: größere oder hochformatige Felder, dickere Striche, oder die Felder so legen,
  dass die Striche benachbarter Räume Linien der Vorlage fortsetzen.

# Tests und Abgabe

Ausgeführt hat sie der test-laeufer auf dem zusammengeführten Stand (150625e), mit
`pruefe_welt.py alle --basis 4aa8515 --geaendert w05` und `run_all_tests.sh`. Jede
Godot-Instanz lief mit eigenem `APPDATA`.

| Prüfung | Ergebnis |
|---|---|
| Gleichheit Solver ↔ Spiel | GRÜN |
| Regelfälle (`test_new_rules.py`) | 637 Fälle, 0 Fehler (vor dem Lauf 561) |
| `verify_all.py` | 205 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `verify_all.py --parked` | 80 geparkte Räume, 0 Fehler (vor dem Lauf 74) |
| `check_rooms.py` | 65 Level, 205 Räume, 0 Fehler, 7 Warnungen (dieselben wie nach T4) |
| replay_all | 205 Räume gespielt, 0 Fehler |
| parked_replay | 80 Räume gespielt, 0 Fehler |
| playthrough_all | 65 Level, 205 Räume, 4292 Aktionen über Eingabe, 0 Fehler (nach der Anpassung unten) |
| pinsel_view_test (neu) | 64 Prüfungen, 0 Fehler |
| migrate_test | 57 Prüfungen, 0 Fehler (mit der Umstellung auf Version 5) |
| safe_area_test | 3312 Prüfungen, 0 Fehler |
| alle übrigen Godot-Tests | je 0 Fehler |

Einzelne Zahlen der übrigen Tests: sound 137, smoke 63, flow 376, room_flow 43, gesture
264, tap_path 31, story 44, death 76, worlds 110, new_rules 81, new_view 128, facing 124,
boulder 64, echo_anim 366, scroll 23, rain_view 312, wut_view 108, origami_view 67.

**playthrough_all war im ersten Lauf rot** (8 Fehler „Raum beginnt nicht frisch“ in
w05_02_02, w05_04_03, w05_07_01, w05_12_03). Die Prüfung verlangte am Raumbeginn keine
Statuen; ein altes Echo ist im Zustand eine Statue vom Start an (T5.1). Die Prüfung nimmt
jetzt alte Echos aus (`PuzzleRules.is_old_echo`); danach einzeln wiederholt.

**Ein hängender Test:** Während der Arbeit der Darstellung lief ein `pinsel_view_test`
fast drei Stunden ohne Ende (Prozess vom Haupt-Agenten beendet). Im Abschlusslauf lief er
in etwa drei Minuten durch. Ursache nicht gefunden; im Auge behalten.

**Die 7 Warnungen** (unverändert seit T4): W6d Welt 1, W6 Welt 3 und Welt 4, A1 Welt 1,
A1 Welt 3 dreimal. Welt 5 hat keine Warnung.

**Welt 1 bis 4 unverändert gegen den Stand nach T4 (4aa8515):** Kein Unterschied in
Bauplänen, Raum- und Level-Dateien; Lösung, par, Länge, Zustände und Tinte gleich, je 41
Räume.
- Welt 1: Summe par 65, Summe Länge 352, Summe Zustände 9305.
- Welt 2: Summe par 72, Summe Länge 379, Summe Zustände 22565.
- Welt 3: Summe par 76, Summe Länge 397, Summe Zustände 21139.
- Welt 4: Summe par 48, Summe Länge 336, Summe Zustände 32619.
- Welt 5 (geändert): Summe par 67, Summe Länge 451, Summe Zustände 56667 (nach T4: 69,
  456, 35552; der Anstieg kommt fast ganz aus dem offenen Blatt mit 23 102 Zuständen).

**Spielstand von Kiki:** `progress.save` ist unverändert: 2479 Bytes, 08.12.2026,
13:25:14.

**Commits der Darstellung:** Die zwei Commits des ersten Laufs (3319c87, 9f3b60b) tragen
den Trailer „Claude Sonnet 5.5“ statt „Claude Opus 5.5“ (Hinweis des Agenten). Nicht
umgeschrieben, weil das ein Umschreiben der Geschichte bräuchte.

**Abgabe:** `handoff/lauf_t5.zip`; APK siehe `APK.txt`.

# Fragen an die Regie

1. **Altes Echo und Wand (w05_12_03):** Reicht es, dass das alte Echo sich holen lassen
   möchte, wenn es an seiner Ruhezelle wie eine Wand rechnet? Oder soll die Regel
   geändert werden (schiebbar, fällt bei Untergraben), damit ein ruhendes altes Echo mehr
   kann als eine Wand?
2. **Level 10:** ohne altes Echo gelassen (vier Räume reichen für „3 bis 4“). In Ordnung?
3. **Level 7, Reihenfolge:** Raum 1 ist jetzt der längste Raum des Levels (16 Züge) und
   setzt voraus, dass ein vom Koi getragenes Echo am Punkt einen Strich zieht. Das lernt
   man erst in Raum 3. Raum 1 und 3 tauschen?
4. **Bonus-Raum 3:** nah an w04_07_02 „Schirm 2“ (zwei Echos übereinander im Regenschacht
   über einer Platte). Als „Rückfall“ gewollt?
5. **Das offene Blatt:** 34 Bilder, aber nur zwei Wege hinaus. Soll es freier werden
   (mehr Wege), oder reicht der Schmuck?
6. **Das Bild:** Felder größer machen (siehe zweite Frage)?
7. **Waage:** Gewicht auf der gehobenen Schale zählt nicht. Gewollt?
