# Bericht Lauf N7: Neuer Zeichenstil in den Räumen

Stand: `redo/rooms`, aufgesetzt auf Lauf N6 (`1429d2f2`). Geändert ist nur die Darstellung im Raum und der
Titel-Dateitausch. Regeln, Räume und Lösungen sind unverändert. Auf einem echten Handy ist nichts geprüft.

## Kurz

- Alle Räume zeigen den gemalten Stil: Hintergrund, Wand-Tönung, zusammenhängender Boden, Pinselrand,
  Standfläche. Räume mit `look` oder `skin` nehmen alles von der Welt, deren Optik sie zeigen.
- 11 gemalte Elemente je Welt, in Welt 3 neun weitere samt Fächer als Windanzeige.
- Welt 1: Heftseiten liegen über dem Hintergrund und unter Tönung und Boden. Welt 2: Schriftrolle mit
  Brandlöchern (0 im ersten, 5 im letzten Level), dazu Funken. Welt 4: Regen in `#96aad0`.
- Levelkarte und runde Knöpfe im Raum in den Farben aus `stil.json`.
- Titel: die drei Dateien getauscht, `titel_view_test` einmal gelaufen: 132 OK, 0 FAIL.
- APK (Release arm64): 59,9 MB, vorher 58,0 MB, also +1,9 MB (erlaubt waren 3).
- Tests Stufe 1: grün bis auf `wut_view_test` (1 FAIL, schon auf dem N6-Stand rot). Dauer 590 s.

## Was du entscheiden oder wissen solltest

1. **Tintenfresser in w01_12.** Er steckte im alten Abschlussgrund und wäre mit dem neuen Hintergrund
   verschwunden. Er ist per Skript aus dem alten Bild freigestellt
   (`game/textures/n7/hintergrund/welt1_tintenfresser.png`, nicht geliefert, abgeleitet) und liegt oben bündig
   über dem neuen Hintergrund. Ein gemaltes Bild von ihm wäre besser.
2. **Dunkel am Rand von Welt 4 entfällt.** Das stufenweise dunkler werdende Randbild (Level 1 bis 11) ist mit
   dem alten Hintergrund weggefallen, der neue Grund ist selbst dunkel. Soll die Stufung zurück, braucht es
   eine Entscheidung, wie sie im neuen Stil aussieht.
3. **Alte Mittel- und Vorderebenen entfallen** in den Räumen (Parallaxe). Die Boss-Ebenen bleiben über dem
   neuen Hintergrund: Auge (Welt 2), Kraniche (Welt 3), Lampe (Welt 5), ebenso die halbe Zeichnung von Welt 1.
4. **Brandlöcher auf den Holzstäben.** In elf dichten Räumen von Welt 2 passt die verlangte Anzahl mit einer
   Zelle Abstand nur, wenn ein Loch in einen Stab ragt: w02_04_03, w02_06_03, w02_07_02, w02_08_02, w02_09_02,
   w02_10_03, w02_12_01 bis w02_12_05. Die Alternative wären dort weniger Löcher. Die Löcher sind mit 0,8 bis
   1,4 Zellen klein und sitzen oft am Seitenrand der Rolle.
5. **Levelkarte: Inhalt wie heute.** Die Vorlage zeigt eine kompaktere Karte (Titel, Welt und Raum, Tropfen).
   Der Auftrag sagt „Abstände wie heute“, deshalb stehen Ziel-Zeile und Raumpunkte weiter drin. In Räumen mit
   Wind steht „Wind nach rechts“ dicht über den Tropfen (`w03_09_02`); ob das vorher schon so eng war, habe
   ich nicht verglichen.
6. **Heftseiten in Welt 1: Lage geschätzt.** Der neue Hintergrund hat keinen Blattrahmen mehr als Maßstab.
   Die Seite füllt jetzt 92 % der Schirmbreite, mittig. Das gerissene Blatt im Bonuslevel und das Papier
   hinter dem Feld sind entfallen (alte Papierflächen laut Teil 3).
7. **Gruppe 2 in Welt 3.** Platten und Faltböden der Gruppe 2 tragen die rosa Bilder und keine Marke mehr.
   Die Tür behält ihre Marke, weil es nur ein Türbild gibt. In den anderen Welten bleiben Raute und Ring.
8. **Schere in Welt 3** steht im Startzustand oft schon mit der roten Schraffur (die bestehende Warnung „schnappt
   als Nächstes“). In der Vorlage liegt sie ohne Schraffur. Takt und Warnung sind unverändert.
9. **Treffer-Masken der Flugbögen** messen weiter an den alten Bildern von Stacheln, Wasser und Schere. Sie
   weichen deshalb leicht vom gemalten Bild ab. Diese drei alten Bilder bleiben dafür in der App.
10. **Deine Export-Einstellungen:** In `game/export_presets.cfg` sind 28 Ausschlüsse nachgetragen (Liste unten).
    Sicherung vorher: `build/n7/export_presets.cfg.vor_n7`.

## Teil 1: Aufbau eines Raums (Strang R)

| Ebene | Umsetzung |
|---|---|
| Hintergrund | `hintergrund/welt<n>.webp`, cover, mittig, ohne Parallaxe (`level_backdrop.gd`) |
| Wand | Tönung aus `stil.json`, 10 px über das Raster, weich über 26 px (bei Zelle 136), Außenkante leicht unregelmäßig und fest pro Raum, Ecken gerundet. Die Schraffur ist weg. |
| Boden | alle Nicht-Wand-Zellen als eine Fläche, `boden/welt<n>.webp` in Bildschirmkoordinaten, Kante 3 bis 5 px unregelmäßig, fest pro Raum. Tür und Faltboden gehören dazu. |
| Rand | `striche/rand.png` in `dunkel`, sichtbare Tinte 10 % einer Zelle |
| Standfläche | `striche/standflaeche.png` in `dunkel`, 18 % einer Zelle hoch, seitlich über die Zelle hinaus |
| Wetter | Welt 2: 32 Funken (Grenze 40), langsam aufsteigend, nie über Boden. Welt 4: Regen nur umgefärbt. |

- Alles Statische wird einmal beim Aufbau gezeichnet (`wall_painter.gd`, Name und Schnittstelle behalten).
  Brennt in Welt 2 eine Wand weg oder bricht eine rissige Wand, entstehen Boden, Rand und Standfläche neu.
- Welt 5: Die Aufhellung der Wand mit den Pinselstufen bleibt, jetzt als Aufhellung der Tönung.
- Die px-Angaben des Auftrags sind auf eine 136er Zelle bezogen und werden auf die Zelle im Spiel umgerechnet.
- Abweichung von der Vorlage: Rand und Standfläche sind gleichmäßiger als gemalt, die Striche werden nur
  gestreckt.

## Teil 2 und 4b: Elemente (Strang E)

- Alle 11 Elemente in allen fünf Welten, Bild 192, mittleres Feld 128 = eine Zelle.
- Zustände wie verlangt: Platte gedrückt 4/136 tiefer und 20 % dunkler, Faltboden fest = voll deckend plus
  `dunkel` 55 %, Koi gespiegelt, Dunkel je Zelle fest um 0/90/180/270° gedreht.
- Welt 3: Tür als Ziehharmonika (offen 15 %), Seidenpapier, Leiter gekachelt, Schere zu = 35 % Breite,
  Schiffchen auf Wasser, leere Stelle, `platte2`/`faltboden2`, Fächer 1,7 Zellen breit mit drei Windlinien.
  Die alten Windwellen sind in Welt 3 aus, in Welt 2 bleiben sie (dort gibt es kein Fächerbild).
- Abläufe, Takt und Animator-Zeiten sind unverändert: Die Streifen-Logik läuft weiter, gezeichnet wird das
  gemalte Bild.
- Der Schalter für die 2-px-Kontur alter Elemente ist eingebaut (`N7Stil.KONTUR`), aber für nichts an.

### Elemente ohne neues Bild

Vollständige Liste mit je einem Bild auf dem neuen Boden und einem Satz:
`docs/screenshots/n7/e/elemente_ohne_bild.md`, Sammelblätter `ohne_bild/blatt_01..04.png`.

Kurz: Radiergummi, Platzierungspunkt, Tintenfass, Rift, Sticky Note, Tintenfresser, geheimer Ausgang; Tür und
Leiter außerhalb Welt 3; Lichtfalle, dünnes Papier (Welt 1); Sand, Brocken, rissige Wand, Glut (Welt 2);
Frosch (Welt 3); Wolke, Stopper, Weichpapier, Löschblatt (Welt 4); Lampe, Presse, Pinselpunkte, Bambus, altes
Echo (Welt 5); dazu die Elemente ohne echten Raum (Tintensauger, Kaffeefleck, Förderband, Sperrzone, Zahnrad,
Zahnlücke, Magnet, Redacted, Klebestreifen).

Ich habe zwei der vier Blätter angesehen: Dort ist alles auf dem neuen Boden erkennbar. Blass sind das
Löschblatt in Welt 4 und das alte Echo in Welt 5, laut Strang E auch Sperrzone, Klebestreifen und Platzierungspunkt. Die Kontur habe ich für keines
eingeschaltet, weil sie im nächsten Lauf ohnehin gemalt werden.

## Teil 3: Welt 1

Die Zeichnungen liegen an ihren Stellen, scharf, mit 80 % über dem Hintergrund und unter Tönung und Boden.
Die Lage ist geschätzt (Punkt 6 oben).

## Teil 4: Welt 2

- Rolle als Neun-Feld, bildschirmbreit, 190 px oben und unten fest, 1,25 Zellen über das Raster hinaus. Die
  Wand-Tönung liegt nur auf der Rolle.
- Brandlöcher mit den gelieferten Bildern. Die Maske liegt deckungsgleich in der Glutlinie, im Loch sieht man
  den Hintergrund. Anzahl im ersten Raum je Level: 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5; das Bonuslevel hat 5.
  Lage fest pro Raum, Lochkante mindestens eine Zelle von jeder offenen Zelle. Kein Raum hat weniger als die
  Soll-Anzahl.

## Teil 5 und 5b: Bedienung und Titel (Strang U)

- Karte: Fläche `#fcf6e6` mit 0,93, Rahmen und Text in `ui_tinte`. Die Maße aus `stil.json` gelten für 1080
  und sind auf die 720er Bezugsbreite des Spiels umgerechnet (Rand 4, Ecken 23).
- Knöpfe (Pause, Hilfe, Zurück, Neustart, Nochmal, Zur Karte): Scheibe in `ui_tinte`, Ring `#fcf6e6`, Symbol
  hell, prozedural gezeichnet. Lage und Größe sind vorher und nachher gleich gemessen.
- Die alten runden Knopfbilder braucht nur noch das Zahnrad am Titel. Sie sind nicht aus dem Export genommen.
- Titel-Dateien, mit ffprobe geprüft: Intro 720×1320, 30 Bilder/s, 27,400 s; Schleife 8,000 s; Standbild
  720×1320. Größe zusammen 1,47 → 2,20 MB.
- `titel_view_test` (im Fenster, unverändert): 132 OK, 0 FAIL. Schleife übernimmt bei Musikzeit 26,223 s,
  Bilder bis 27,382 s, Abstand Musik/Bild höchstens 0,031 s, kein Standbild am Ende.

## Teil 6: Größe

| | Byte | MB |
|---|---:|---:|
| N6 Release arm64 | 57 990 298 | 58,0 |
| N7 Release arm64 | 59 886 546 | 59,9 |
| Unterschied | +1 896 248 | +1,9 |

Größte neue Posten in der APK: `titel_intro.ogv` +0,68 MB, die fünf Hintergründe zusammen rund 0,76 MB, die
fünf Böden rund 0,56 MB, die Rolle 0,18 MB, alle Elementbilder zusammen rund 0,46 MB. Hintergrund, Boden,
Rolle und Elemente sind verlustbehaftet importiert, nicht als VRAM-Textur.

### Aus dem Export genommen (nicht gelöscht)

Alter Raumgrund und Wände, Einzelheiten in `docs/screenshots/n7/r/entfernte_bilder.md`:
`textures/worlds/w1_raum_hintergrund.png`, `w1_raum_abschluss.webp`, `w2_3_vorne.png` bis `w5_3_vorne.png`,
`w4_dunkel_rand_hintergrund.png`, `textures/walls/w1_schraffur_voll.png`, `w2_sandstein_voll.png`,
`w3_falt_voll.png`, `w4_regen_voll.png`, `w5_tusche_voll.png`, `w2_sandstein_linien.png`,
`w4_regen_linien.png`.

Alte Elementbilder unter `textures/objects/`: `schiebeblock`, `ausgang`, `druckplatte`, `haken`, `waage_schale`,
`waage_kette`, `faltboden`, `koi`, `dunkel`, `dunkel_frisst`, `traene`, `pfuetze_rand_links`,
`pfuetze_rand_rechts`, `faecher` (je `.png`).

`export_vollstaendig_test.py` auf der N7-APK: alles, was geladen wird, ist in der APK; nichts Geladenes ist
ausgeschlossen.

## Tests (Stufe 1, 590 s)

Diff-Wächter `git diff --stat 1429d2f2 -- game/levels/rooms tools/solver tools/dev/solutions.json`: leer.
`i18n_check`: grün.

| Test | OK | FAIL |
|---|---:|---:|
| start_rauchtest | 11 | 0 |
| n7_r_view_test (neu) | 109 | 0 |
| n7_e_view_test (neu) | 119 | 0 |
| n7_u_view_test (neu) | 111 | 0 |
| n7_e_play_test (neu, sechs Räume mit „Lösung zeigen“) | 30 | 0 |
| i18n_view_test | 79 | 0 |
| new_view_test | 137 | 0 |
| origami_view_test | 67 | 0 |
| pinsel_view_test | 58 | 0 |
| rain_view_test | 305 | 0 |
| n3_b_view_test | 53 | 0 |
| n1_abschluss_view_test | 50 | 0 |
| scroll_test | 23 | 0 |
| w1_karte_view_test | 124 | 0 |
| koi_view_test | 65 | 0 |
| skin_change_view_test | 109 | 0 |
| n5_brand_view_test | 56 | 0 |
| n5_geheim_view_test | 122 | 0 |
| loesung_view_test | 26 | 0 |
| katze_view_test | 63 | 0 |
| n6_t_regen_view_test | 11 | 0 |
| regen_start_view_test | 37 von 41 Regenräumen | 0 |
| wut_view_test | 122 | 1 |
| titel_view_test (im Fenster, Strang U) | 132 | 0 |

- `wut_view_test`: „Vorschau-Hinweis“ bleibt leer. Derselbe Fehler tritt auf dem N6-Stand auf.
- `i18n_view_test` war auf dem N6-Stand rot (2 FAIL): Der Test erwartete elf Skin-Karten, seit der Katze sind
  es zwölf. Ich habe die Zahl im Test angepasst.
- Die Stränge meldeten weitere Tests, die schon vor N7 rot sind und nicht zu diesem Lauf gehören:
  `worlds_test` (2 FAIL, Skin Katze), `s1_view_test` (6 FAIL), `bilder_view_test` (5 Zeit-FAILs unter Last),
  `n6_einmalen_view_test` (ohne feste Bildrate). Nicht behoben.
- Kein Solver-Lauf, keine volle Suite (Stufe 1).

## Bilder

`docs/screenshots/n7/`, alle auf dem zusammengeführten Stand neu erzeugt:

- `r/`: die Räume der Vorlagen (`w01_08_01`, `w02_05_01`, `w03_11_01`, `w03_12_05`, `w04_13_03`, `w05_06_01`),
  `w03_09_02` (Wind), `w03_04_02` (Schiffchen, Leiter), Welt 2 erster und letzter Raum (`w02_01_01`,
  `w02_12_05`) und drei dichte Räume, `w01_12_01` (Tintenfresser), `w03_13_01` (Optik von Welt 2). In 9:19,5
  und 3:4: `w01_08_01` und `w02_05_01`.
- `e/`: je Welt Räume mit vielen Elementen, dazu `ohne_bild/`.
- `u/`: Bedienung je Welt, 9:19,5, 3:4 und ein Raum mit fremder Optik.
- `titel_05s.png`, `titel_19s.png`, `titel_schleife.png`.

Angesehen habe ich davon selbst: `w01_08_01`, `w02_05_01`, `w02_12_05`, `w03_09_02`, `w03_11_01`,
`w03_12_05`, `w04_13_03` und zwei der vier Sammelblätter. Die übrigen haben die Stränge teils angesehen,
teils nicht.

## Offene Punkte

- Nichts auf einem echten Handy geprüft, auch nicht Tempo und Speicher mit den neuen Ebenen.
- Boden und Hintergrund zoomen nicht gemeinsam: Bei Zoom ungleich 1 verschiebt sich der Boden um einige Pixel
  gegen den Hintergrund. Sichtbar wäre das nur bei gemeinsamen Merkmalen.
- Brandflecken an Wänden (Welt 2) liegen unter der Tönung und sind kaum noch zu sehen.
- Zwischen zwei Wasserzellen bleibt eine schwache Naht (`w02_10_03`).
- Haken im Raum und Räume mit `dark`-Kopf sind nur per Test, nicht im Bild geprüft.
- Die Windlinien am Fächer sind blass.
- Swappy fehlt weiter im eigenen Template (aus N6).

## Spieltest-Liste

In diesem Lauf wurden keine Räume gebaut, deshalb stammt die Liste vom Haupt-Agenten.

1. Lesbarkeit: Erkennst du in jeder Welt auf einen Blick Boden, Wand und worauf Inky stehen kann?
2. Elemente: Sind Block, Ausgang, Platte, Haken, Stacheln und Faltboden (offen und fest) in jeder Welt klar?
3. Welt 2: Gefallen die Brandlöcher, auch dort, wo eines in einen Holzstab ragt (`w02_12_01`)?
4. Welt 2: Brennt eine Wand weg, entsteht der Boden dort sauber neu, ohne Flackern?
5. Welt 3: Liest man Tür (zu und offen), Schere (offen und zu), Seidenpapier und den Fächer mit Windrichtung?
6. Welt 1: Sitzen die Heftseiten richtig, und fehlt dir das gerissene Blatt im Bonuslevel?
7. w01_12: Sieht der freigestellte Tintenfresser auf dem neuen Hintergrund gut aus?
8. Welt 4: Fehlt dir das dunkler werdende Randbild? Ist der Regen in der neuen Farbe gut zu sehen?
9. Bedienung: Passen Karte und Knöpfe, oder soll die Karte kompakt werden wie in der Vorlage?
10. Handy: Läuft ein großer Raum (`w02_12_01`, `w05_13`) flüssig, und sind die Bilder scharf?
