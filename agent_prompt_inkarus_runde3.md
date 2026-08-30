# Agent-Auftrag Runde 3: Optik nachziehen, 5 Welten, alle Quirks

Zwei getrennte Läufe. **Lauf C** repariert die Optik. **Lauf D** baut Mechaniken, Welten und
Level. Nicht in einer Sitzung zusammenlegen, Lauf D setzt auf C auf.

---

# Ausgangslage

Godot 4.6, Portrait 720x1280. Stand nach zwei Umbaurunden:

- `game/scripts/puzzle/puzzle_rules.gd` — reines, deterministisches Regelmodul.
- `tools/solver/solver.py` — spiegelt die Regeln 1:1, BFS-Verifikation pro Level.
- `tools/solver/parity_check.py` — prüft, dass beide identisch entscheiden.
- Level als Textdateien unter `game/levels/`, Format in `game/levels/LEGEND.md`.
- `game/scripts/puzzle/world_theme.gd` + `game/themes/world_{1,2}.tres` — Optik pro Welt.
- `game/scripts/puzzle/puzzle_level.gd` — das eine Level-Script, baut die Szene zur Laufzeit.
- Alles Alte liegt vollständig unter `game/_parked/`.
- Doku unter `docs/`, Art-Inventur in `docs/ART_INVENTORY.md`.

**Aktuell existieren nur vier Mechaniken:** Wand, tödliche Zelle, Druckplatte/Tür, Pfütze.
Darauf ruhen 40 Level in 2 Welten. Ziel dieser Runde: 5 Welten, 100 Level, das volle
Mechanik-Repertoire des Vorgängerspiels.

**Die eiserne Regel:** Jede Regeländerung passiert an zwei Stellen, `puzzle_rules.gd` und
`solver.py`. Weichen sie ab, sind alle `par`-Werte wertlos. `parity_check.py` muss nach
jeder Mechanik grün sein.

**Design-Pillars, unverändert:** Das Echo ist ein Teil von dir. Ein Screen, ein Puzzle.
Direkte Manipulation per Tap. Denken statt Reflexe. Restart ist sofort und kostenlos.
Tinte ist Budget, nicht Leben.

---

---

# LAUF C: Die Optik gehört in die Engine

## Befund

Die aktuelle Wandgrafik wird von `tools/dev/make_tiles.py` aus fremden Quell-PNGs
zusammenkomponiert: Ränder aus `TileSetLineKuraz3.png` bzw. `TileSetLinie.png`, Füllung aus
`Untitled_Artwork.png`. Das Ergebnis sieht zufällig aus, weil es zufällig ist.

- **Welt 1** liest als Kritzel-Rauschen, nicht als Wand. Zu hell, zu unruhig, keine klare
  Kante zwischen begehbar und fest.
- **Welt 2** liest als schwarzes Loch, nicht als Boden. Der Kontrast zum weißen Papierfeld
  ist brutal.
- **Pfütze**: `wasser-0005.png` ist 20px-Pixelart und passt zu nichts. Die gefüllte Pfütze
  nimmt einfach das Echo-Blob-Sprite, dadurch wirkt die eingefüllte Tinte wie ein
  Fremdkörper statt wie Tinte, die sich im Wasser ausbreitet.
- **Tür**: `D` wird immer als stehende Tür gezeichnet, auch wenn sie waagrecht im Boden
  sitzt. Dort ist sie eine Falltür und muss anders aussehen.

## Auftrag C

### C1: Wände prozedural in der Engine zeichnen

Ersetze die generierten Atlanten durch einen **`WallPainter`**, der jede Wandzelle in
`_draw()` selbst zeichnet, gesteuert von der Verbindungs-Bitmaske (N=1, O=2, S=4, W=8) und
einem Stil-Parametersatz pro Welt.

Anforderungen:

- **Deterministisch.** Pro Zelle ein Seed aus den Zellkoordinaten, damit die Wackellinie bei
  jedem Redraw identisch ist. Nichts darf flackern.
- **Klare Silhouette.** Die Außenkante einer Wandfläche ist eine kräftige, leicht wackelnde
  Tuschelinie. Innenkanten zwischen zwei Wandzellen werden **nicht** gezeichnet: eine
  zusammenhängende Wandfläche hat genau einen Umriss, keine Zellennähte.
- **Füllung dezent.** Die Fläche innerhalb des Umrisses bekommt eine ruhige Textur
  (Schraffur, Punktraster, Wellenlinien, je nach Welt), maximal ungefähr 25 Prozent Deckung.
  Die Füllung ist Beiwerk, die Kante trägt die Lesbarkeit.
- **Ecken.** Innen- und Außenecken bekommen kleine Rundungen oder Überstände, wie bei einem
  Stift, der beim Richtungswechsel kurz aufsetzt.
- **Ein Stil-Parametersatz pro Welt** als exportierte Felder in `WorldTheme`:
  Linienstärke, Wackelamplitude, Tuschefarbe, Füllmuster, Füllfarbe, Füllabstand.
  So ist eine neue Welt eine neue `.tres`, kein neuer Code.

Konkrete Richtung pro Welt (anpassen, wenn es beim Bauen besser geht):

| Welt | Kante | Füllung |
|---|---|---|
| 1 Notizbuch | dünne, gleichmäßige Tuschelinie | leichte Schraffur, 45 Grad |
| 2 Wüste | doppelte Linie mit Lücken | horizontale Wellenlinien wie Sandschichten |
| 3 Schreibtisch/Zeitung | harte, gerade Linie | feines Punktraster wie Zeitungsdruck |
| 4 Maschine | kräftige Linie mit Nieten-Punkten an den Ecken | diagonale Streifen |
| 5 Wasser/Leuchtturm | weiche, stark wackelnde Linie | grobes, unregelmäßiges Korn |

`make_tiles.py` und die generierten Atlanten fliegen, sobald der Painter steht. Trage in
`docs/ART_INVENTORY.md` nach, dass die Wände jetzt gezeichnet statt komponiert sind.

**Performance:** Das Zeichnen passiert in einem einzigen `_draw()`-Aufruf des Bretts, nicht
pro Zelle in einem eigenen Node. Bei Bedarf einmalig in eine Textur backen und die Textur
zeichnen. Ziel bleiben konstante 60 fps ohne Allokationen pro Frame.

### C2: Pfütze und eingefüllte Tinte

Beides gezeichnet, nicht als Sprite:

- **Offene Pfütze:** untere Zellhälfte, leicht bewegte Wasseroberfläche als zwei bis drei
  versetzte Wellenlinien, transparente Füllung in einem kühlen Ton. Die Oberkante ist die
  wichtigste Linie, daran erkennt man die Gefahr.
- **Eingefüllte Pfütze:** die Tinte breitet sich im Wasser aus. Sichtbar als dunkle,
  unregelmäßige Fläche, die die Zelle füllt, mit einem Meniskus an der Oberkante und
  ein paar Schlieren nach unten. Sie ist ab jetzt fester Boden und muss auch so lesen:
  die Oberkante wird zur tragenden Linie, gleiche Stärke wie eine Wandkante.
- **Der Übergang wird animiert.** Wenn ein Echo in die Pfütze fällt: Tinte trifft auf,
  breitet sich in etwa 0.3 Sekunden von der Aufschlagstelle nach außen aus, dann setzt sich
  die Oberkante. Kein hartes Umschalten des Sprites.
- `wasser-0005.png` und das Blob-Sprite für diesen Zweck fliegen raus.

### C3: Tür und Falltür unterscheiden

Leite die Orientierung aus den Nachbarzellen ab:

- Wandzellen links **und** rechts, frei oben/unten → **Falltür**: waagrechte Klappe am
  Zellboden, zwei Flügel, die zur Seite wegklappen, mit Scharnier-Punkten an den Enden.
  Geschlossen ist sie eine durchgehende Linie mit Fuge in der Mitte, offen sind es zwei
  heruntergeklappte Flügel und ein sichtbarer Durchlass.
- Wandzellen oben **und** unten, frei links/rechts → **stehende Tür**: das bisherige
  Verhalten, aber gezeichnet statt `Door.png`, damit sie zum Wandstil passt.
- Alle anderen Fälle → **Schranke**: ein Riegel quer über die Zelle, der beim Öffnen
  zur Seite fährt. Das ist der ehrliche Fall für alles, was weder Tür noch Falltür ist.
- Die Öffnungsanimation ist kurz (0.15 Sekunden) und darf keine Aktion verzögern.

Wichtig: Das ist reine Darstellung. `is_solid` entscheidet weiter allein über die Regel.

### C4: Restliche gezeichnete Elemente

Ebenfalls in den Tusche-Stil überführen, gezeichnet statt Fremdsprite:

- **Platzierungspunkt** (gültiges Wurfziel): ein dünner Tintenring, der beim Erscheinen
  einmal kurz aufblüht. Aktuell ein getönter `circle_05`.
- **Ablehnungs-Feedback**: statt rotem Rechteck ein kurzer, roter Tintenklecks, der
  wegtrocknet.
- **Restart- und Menü-Icon**: gezeichnete Tusche-Glyphen statt Font-Zeichen.
- **Ausgang**: `ParchmentOpen.png` bleibt, bekommt aber einen gezeichneten Rahmen, damit er
  als Ziel liest und nicht als herumliegendes Objekt. Ein dezentes Glühen, wenn er
  erreichbar ist.

### C5: Der Player ist zu klein

Auf dem Screenshot verschwindet Inky fast. Prüfe die Skalierung: die Figur soll ungefähr
eine volle Zellhöhe einnehmen und klar die Silhouette dominieren, weil sie das einzige ist,
was der Spieler wirklich verfolgt. Die Budget-Transparenz darf nie unter 0.35 Alpha gehen.

### C6: Kontrast prüfen

Mach am Ende von jedem Weltthema einen Screenshot und prüfe drei Dinge:

1. Erkennt man auf einen Blick, was fest ist und was nicht?
2. Erkennt man den Player sofort?
3. Erkennt man das Ziel sofort?

Wenn nein, ist der Stil zu dekorativ. Kante und Kontrast schlagen Textur, immer.

Screenshots nach `docs/screenshots/`, pro Welt einer.

## Abnahme Lauf C

- Keine Wandgrafik mehr aus komponierten Fremd-Atlanten. `make_tiles.py` entfernt.
- Pfütze, Tintenfüllung, Tür/Falltür/Schranke, Punkte und Icons gezeichnet und stilistisch
  einheitlich.
- Fünf Weltstile existieren als `.tres`, auch wenn Welt 3 bis 5 noch keine Level haben.
- **Lauf C ändert keine einzige Regel und keine einzige Leveldatei.** `verify_all` läuft
  unverändert grün durch.
- 60 fps, keine Allokationen pro Frame.

---

---

# LAUF D: Fünf Welten, alle Quirks, 100 Level

## D1: Jeden geparkten Quirk bewerten

Unter `game/_parked/scripts/quirks/` liegen 42 Quirk-Scripts aus dem Vorgängerspiel. Sie
sind Echtzeit-Physik (RigidBody2D, Area2D, `_physics_process`, patrouillierende KI) und
**nicht übertragbar**. Die Sprites sind 1:1 wiederverwendbar, die Logik nicht.

**Erster Arbeitsschritt: `docs/QUIRK_MAPPING.md`.** Eine Tabelle mit **allen 42** Quirks,
kein einziger darf fehlen. Pro Zeile:

| Quirk | Welt (alt) | Was er im alten Spiel tat | Grid-Regel (ein Satz) | Zeichen | Zustandskosten | Verdikt |
|---|---|---|---|---|---|---|

Verdikt ist genau eins von:

- **übernommen** — mit Grid-Regel, Zeichen und Implementierung
- **verschmolzen** — geht in einem anderen Quirk auf (nenne welchen)
- **abgelehnt** — mit einem Satz Begründung

Ablehnen darfst du nur aus einem dieser Gründe, und du nennst ihn:

1. Die Mechanik ist ohne kontinuierliche Physik sinnlos (Beispiel: Wobble-Waage, deren
   ganzer Reiz das Kippeln ist).
2. Sie ist ein Duplikat einer bereits übernommenen Mechanik.
3. Sie sprengt den Zustandsraum so, dass der Solver die 30-Sekunden-Grenze pro Level reißt.
4. Sie braucht Reaktionszeit statt Nachdenken und verstößt damit gegen einen Pillar.

"Zu aufwendig" ist **kein** zulässiger Grund. Kiki will diese Mechaniken zurück, und die
Tabelle ist der Beleg, dass jede einzelne fair geprüft wurde.

Die Quirks, sortiert nach ihrer alten Welt:

**Welt 1:** beam_area, eraser, ink_drop, ink_eater, ladder, moveable_blocks,
moveable_scribble, pressure_plate, puddle_area, red_light_trap, rift, sticky_note

**Welt 2:** boulder, paper_roll_plattform, platform, sand_area, scale_platform, spikes,
weight_scale_system, wind_area

**Welt 3:** coffee_stain, desk_lamp, flattened_echo, headline_belt, hidden_platform,
newspaper_floor, printing_press, redacted_platform, thin_paper

**Welt 4:** forbidden_zone, gear, gear_missing_tooth, grid_snap_point, hydraulic_piston,
magnetic_field

**Welt 5:** cardboard_enemy, cardboard_platform, ink_absorber, pivot, tape_srip,
wobble_waage

Dazu aus `_parked/scripts/player/`: `half_echo.gd` (halbes Echo, halbe Kosten?) und
`statue.gd`, die zum Kern gehören und geprüft gehören.

**Zielgröße: mindestens 22 übernommene Mechaniken.** Kommst du auf weniger, hast du zu
schnell abgelehnt.

Übersetzungsregeln für die Grid-Fassung:

- **Deterministisch.** Kein Zufall, keine Framezeit. Alles hängt an der Aktionszahl des
  Players.
- **In einem Satz erklärbar.** Ein Handyspiel ohne Tutorialtext verträgt keine Regel, die
  zwei Sätze braucht.
- **Zustandsarm bevorzugt.** Mechaniken mit eigenem Zähler pro Objekt (Presse, Ink Eater,
  Zahnrad) vergrößern den Zustandsraum multiplikativ: maximal zwei davon gleichzeitig in
  einem Level, außer im Finale einer Welt.
- Bewegte Gefahren werden zu **Taktgebern**: ein Schritt pro Player-Aktion auf einer festen,
  sichtbaren Route. Damit ist die Gefahr planbar statt reflexabhängig, und der Solver kann
  sie durchrechnen.

## D2: Nass und trocken zurückholen

In `puzzle_rules.gd` steht aktuell, dass die Nass-Phase rein visuell ist. Damit ist die
Kernidee des Spiels keine Mechanik. Hol sie als Regel zurück:

- Ein geworfenes Echo ist **nass** für die nächsten `wet_actions` Player-Aktionen
  (Default 2, per Level im Header überschreibbar).
- Nass = schiebbar (läuft der Player dagegen, rutscht es eine Zelle und fällt),
  **nicht** tragfähig.
- Danach Statue: fest, tragfähig, nicht schiebbar, löst Platten aus.
- Zurücksaugen geht in beiden Zuständen.
- Per Level abschaltbar über den Header-Key `wet: off`, damit Level, die sie nicht brauchen,
  die Zustandskosten nicht zahlen. Standard `off` für Welt 1 Level 1 bis 10, ab dort `on`.

## D3: Die fünf Welten

Themen und Mechanikpakete wie im Vorgängerspiel, Optik aus Lauf C:

| Welt | Thema | Hintergrund / Tileset | Mechanikpaket (aus D1) |
|---|---|---|---|
| 1 | Notizbuch | `NotebookBackground`, `liniert` | Radiergummi, Leiter, Rift, Sticky Note, Druckplatte, Ink Eater, schiebbares Gekritzel |
| 2 | Wüste / Ägypten | `EgyptBackground`, `Wuste_tileset`, `hieroglyph_sprites` | Sand, Spikes, Wind, Waage, Boulder, Papierrolle, Auge des Ra |
| 3 | Schreibtisch / Zeitung | `tableBackground`, `NewspaperFloor` | Kaffeefleck, Schreibtischlampe, dünnes Papier, Redacted, Headline-Band, Presse |
| 4 | Maschine | `Brick_Feuer_test`, `Press_*`, `lever_*`, `redlamp` | Zahnrad, Hydraulikkolben, Grid-Snap, Forbidden Zone, Lichtfalle, Hebel |
| 5 | Wasser / Leuchtturm | `BackgroundLeuchtturm`, `BackgroundIsland`, `wasser-*` | Pfützen im großen Stil, Brücken, Pivot, Tintensauger, Klebestreifen |

Fehlt für eine Welt eine Grafik, trag sie in `docs/ART_INVENTORY.md` unter "Fehlt" ein und
behilf dich mit dem gezeichneten Stil aus Lauf C. Der Painter kann fast alles.

**Jede Welt führt mindestens drei neue Mechaniken ein** und benutzt mindestens zwei aus
früheren Welten weiter. Eine Welt, die nur Neues zeigt, fühlt sich zusammenhanglos an.

## D4: Schwierigkeit, gemessen und über die Welten steigend

Der Solver liefert schon `par`. Erweitere ihn um:

- `depth` — Länge der kürzesten Lösung in Aktionen
- `states` — Größe des durchsuchten Zustandsraums
- `branch` — durchschnittliche Zahl gültiger Aktionen pro Zustand
- `minsol` — Anzahl verschiedener Minimallösungen
- `slack` — wie viele Aktionen der Spieler vom Start weg beliebig handeln darf, ohne die
  Lösbarkeit zu verlieren (also: wie schnell wird ein Fehler tödlich)

Daraus ein **Difficulty-Score** von 0 bis 100, Formel deine Wahl, dokumentiert in
`docs/DIFFICULTY.md`.

**Zwei Kurven müssen stimmen, nicht eine:**

1. **Innerhalb einer Welt** steigt der gleitende Dreier-Mittelwert des Scores über die 20
   Level monoton. Einzelne Ausreißer nach unten sind erwünscht als Verschnaufer, der
   Mittelwert darf nie fallen.
2. **Über die Welten hinweg** steigt das Niveau. Bänder mit Überlappung:

| Welt | Score-Band | leicht | mittel | schwer |
|---|---|---|---|---|
| 1 | 5 bis 35 | 11 | 7 | 2 |
| 2 | 15 bis 50 | 8 | 8 | 4 |
| 3 | 30 bis 65 | 5 | 9 | 6 |
| 4 | 45 bis 85 | 3 | 8 | 9 |
| 5 | 60 bis 100 | 2 | 6 | 12 |

"leicht" heißt: im unteren Drittel des Weltbands, "schwer": im oberen Drittel. Die
Verteilung ist verbindlich, nicht ungefähr. Ab Welt 3 gibt es also mehr schwere als leichte
Level, und Welt 5 besteht überwiegend aus schweren.

`minsol` sinkt tendenziell über jede Welt: früh mehrere Wege, spät genau einer.

Schreib das als Test: **`tools/solver/check_curve.py`**, muss grün sein. Ein Level, das die
Kurve bricht, wird umgebaut oder verschoben. Der Test wird nicht gelockert.

## D5: Abwechslung erzwingen

Pro Level eine Zeile in `docs/LEVELS.md` mit der **einen Idee**, die es lehrt oder prüft,
plus Mechaniken, Score, par, depth, minsol.

Zwei Level derselben Welt dürfen nicht dieselbe Ideenzeile haben. Wenn du sie nicht
unterscheidbar formulieren kannst, ist eins überflüssig und fliegt raus. Das ist der härteste
Qualitätsfilter, den du hast, und du wendest ihn ehrlich an.

Pro Welt mindestens:

- 3 Lehrlevel mit genau einer neuen Mechanik, isoliert
- 8 Level mit zwei Mechaniken in Kombination
- 5 Level mit drei oder mehr
- 2 Level, die eine bekannte Mechanik gegen die Gewohnheit einsetzen
- Mindfucks nach D6

Zusätzlich: **keine drei aufeinanderfolgenden Level mit identischem Mechanik-Set.** Wenn
Level 7, 8 und 9 alle "Leiter plus Platte" sind, ist das dieselbe Aufgabe dreimal.

## D6: Mindfuck-Level, formal definiert

Mindfuck ist kein Gefühl, das man hofft, sondern eine prüfbare Eigenschaft. Ein Level zählt
als Mindfuck, wenn alle vier Punkte gelten:

1. Der naheliegende erste Zug führt **beweisbar in die Unlösbarkeit.** Dafür der Header-Key
   `trap: <x>,<y>`: die Zelle, auf die ein normaler Spieler zuerst wirft oder läuft. Der
   Solver prüft, dass das Level danach unlösbar ist oder nur über einen Rücksaug-Umweg von
   mindestens zwei Aktionen zu retten.
2. `minsol` ist 1 oder 2.
3. `par` ist mindestens 4.
4. Die Lösung verlangt mindestens eine **kontraintuitive Handlung**, benannt in
   `docs/LEVELS.md`:
   - eine Statue zurücksaugen, auf der der Player gerade steht
   - ein Echo dauerhaft opfern, obwohl das Budget knapp aussieht
   - den Weg zum Ausgang zuerst versperren, um ihn später zu erreichen
   - eine Mechanik gegen ihren offensichtlichen Zweck verwenden
   - eine Statue absichtlich zerstören lassen (Presse, Ink Eater, Lampe)
   - ein nasses Echo als Schiebeklotz statt als Plattform verwenden

Der Trap-Check kommt in `verify_all` mit rein. Ein deklarierter Mindfuck, der ihn nicht
besteht, ist nur schwer und wird umdeklariert oder umgebaut.

**Anzahl steigt mit der Welt:** Welt 1 zwei, Welt 2 drei, Welt 3 drei, Welt 4 vier, Welt 5
vier. Nie an Position 1 bis 5, dort lernt der Spieler noch.

## D7: Menge

Bau **ungefähr 150 Level und gib 100 ab.** Der Ausschuss ist eingeplant. Es fliegen zuerst
die ohne eigenständige Ideenzeile, dann die mit schlechtem Kurvenbeitrag.

Verworfene Level kommen mit Begründung nach `game/levels/_rejected/`, nicht in den
Papierkorb.

**Solver-Budget:** kein Level über 30 Sekunden. Reißt eins die Grenze, ist es zu groß oder
zu offen und wird verkleinert, nicht der Test angehoben.

## Abnahme Lauf D

- `docs/QUIRK_MAPPING.md` deckt alle 42 Quirks ab, mindestens 22 übernommen.
- `verify_all` grün für alle 100 Level inklusive Trap-Checks.
- `parity_check` grün für jede Mechanik.
- `check_curve` grün, beide Kurven, inklusive der Verteilungstabelle aus D4.
- `docs/LEVELS.md` vollständig, keine doppelte Ideenzeile pro Welt.
- `docs/DIFFICULTY.md` mit Formel und Kurventabelle pro Welt.
- Jede neue Mechanik hat Zeichen in `LEGEND.md`, Regel, Solver-Spiegelung, Sprite oder
  gezeichnete Darstellung und ein Negativtestlevel unter `tools/solver/negative/`.

---

---

# Für beide Läufe

## Arbeitsregeln

- Branch pro Lauf: `art/ink-painter` und `content/five-worlds`. Commit pro Phase.
- Godot 4.6, GDScript, statisch typisiert. Keine neuen Third-Party-Addons.
- Keine neue Kunst in externen Programmen. Was fehlt, wird entweder in der Engine gezeichnet
  oder in `docs/ART_INVENTORY.md` unter "Fehlt" eingetragen.
- Hacks bekommen ein `# HACK:` und eine Zeile in `docs/OPEN.md`.
- Wenn eine Vorgabe im Kontakt mit dem Code schlecht wird, machst du es besser und schreibst
  in `REBUILD_LOG.md`, warum. Blinder Gehorsam gegen ein Design, das sich als falsch
  erweist, ist der teuerste Fehler.
- Bestätige zu Beginn in einem Satz, welchen Lauf du ausführst.

## Abgabe pro Lauf

Aktualisierte `REBUILD_LOG.md`, aktualisierte `docs/OPEN.md` mit den drei Dingen, die du als
nächstes machen würdest, plus die in der Abnahme genannten Artefakte.

## Abnahmekriterium über allem

Jemand startet das Spiel ohne Erklärung, kommt durch die ersten fünf Level, denkt bei Level
10 zum ersten Mal nach, verflucht Level 13, sagt bei Level 20 laut "ah, so" — und braucht in
Welt 5 für ein einzelnes Level zehn Minuten, ohne das Handy wegzulegen.
Und er sagt an keiner Stelle "das sieht aus wie ein Prototyp".
