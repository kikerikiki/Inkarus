# Agent-Auftrag Runde 2: Inkarus aufhübschen und ausbauen

Dieser Auftrag besteht aus **zwei getrennten Läufen**. Lauf A ist die Optik, Lauf B ist
Mechanik und Content. Führe sie nicht in einer Sitzung zusammen aus. Lauf B setzt auf dem
Ergebnis von A auf.

---

# Gemeinsame Ausgangslage

Godot 4.6, Projekt unter `game/`, Portrait 720x1280. Der Puzzle-Rebuild ist abgeschlossen:

- `game/scripts/puzzle/puzzle_rules.gd` ist das reine, deterministische Regelmodul
  (keine Nodes, keine Zeit, kein Zufall).
- `tools/solver/solver.py` spiegelt dieses Modul 1:1 und verifiziert jedes Level per BFS
  auf Lösbarkeit, Minimallösung (`par`) und Anzahl der Minimallösungen.
- Level sind Textdateien unter `game/levels/*.txt`, siehe `game/levels/LEGEND.md`.
- `game/scripts/puzzle/puzzle_level.gd` ist das eine Level-Script für alle Level.
- Alte Inhalte liegen vollständig unter `game/_parked/` (Quirks, Level-Szenen, Achievements,
  altes Title-Screen- und World-Select-Script).
- Doku unter `docs/`: `DESIGN.md`, `ARCHITECTURE.md`, `LEVELS.md`, `OPEN.md`, `INVENTORY.md`.

**Die eiserne Regel dieses Projekts:** Jede Regeländerung passiert an zwei Stellen,
`puzzle_rules.gd` und `solver.py`. Weichen sie voneinander ab, sind sämtliche `par`-Werte
wertlos und das Spiel ist kaputt. Bei jeder Mechanik, die du hinzufügst, ist der Paritätstest
(`tools/solver/parity_check.py`) Pflicht und muss grün sein.

**Design-Pillars, unverändert gültig:**

- Das Echo ist ein Teil von dir. Es entsteht immer sichtbar aus dem Player heraus.
- Ein Screen, ein Puzzle. Kein Scrolling.
- Direkte Manipulation per Tap. Kein Joystick.
- Denken statt Reflexe. Keine Zeitwertung.
- Restart ist sofort und kostenlos.
- Tinte ist Budget, nicht Leben.

---

---

# LAUF A: Optik

## Problem

Im Repo liegen 108 PNG-Dateien. Genau **zwei** werden verwendet (`inky_idle.png`,
`inky_dry.png`). Das gesamte Spielfeld wird mit `draw_rect` und `draw_circle` gemalt, der
Titelbildschirm enthält null Grafik. Vorhanden und ungenutzt sind unter anderem:

```
textures/tileSets/   Ink_half, wasser, Wuste_Tileset_new, hieroglyph_sprites,
                     Brick_Feuer_test, TileSetLinie, TileSetLineKuraz*
textures/bg/         NotebookBackground, EgyptBackground, tableBackground, liniert,
                     BackgroundBridge, BackgroundIsland, BackgroundLeuchtturm, Bg
textures/quirks/     Eraser, InkEater, Rift, StickyNote, ladder, Spikes, SandGrain,
                     sandspawner, CoffeeStain, DeskLamp, lamp_cone, NewspaperFloor,
                     Press_Piston, Press_frame, PressedPlat, REDACTED_Platform,
                     ThinPaper, HeadlineBelt, Door, DoorOpen, Bridge, Platform,
                     lever_up, lever_down, EyeOfRah, TorchTest, redlamp,
                     RedLighttTest, InkBehälter, InkBehälterEmpty, ink, Idle,
                     MoveAbleScribblew, ParchmentOpen, ParchmentCLose, flacheInkPlat
textures/ui/         inkbar, inkbar_inside, Button, EndOfLvlUI, EndOfLvlBtn1/2,
                     pokal fin, pokal Level, ProgressFrame, ProgressFill,
                     CheckboxChecked/Unchecked, EchoSpawnButton
textures/other/      backgroundInky, NotebookTrials, AncientScrolls
textures/player/     idle, inky_idle, inky_dry, HalfEcho, fall-test, jump-test, test-run-v1
textures/sprites/    IDLE, RUN, JUMP, JUMP2, FALL, LAND, DEATH, FLIP, wave
                     (Achtung: 9728x9728 px, deshalb aktuell vom Export ausgeschlossen)
```

## Auftrag A

### A0: Inventur

Geh **jede** Datei unter `game/textures/` durch, öffne sie, notiere Maße, Inhalt
(Einzelsprite / Spritesheet / Tileset / Nine-Patch-Kandidat) und ob sie brauchbar ist.
Ergebnis nach `docs/ART_INVENTORY.md` als Tabelle: Pfad, Maße, Typ, Verwendung, Zustand.

Das ist die Grundlage für alles andere und auch für Lauf B, weil die Weltthemen sich danach
richten, welche Grafik tatsächlich existiert. Rate nicht, schau nach.

### A1: Spielfeld auf Tiles umstellen

- Ersetze die `draw_rect`-Darstellung von Wänden durch echtes Tile-Rendering
  (`TileMapLayer` mit `TileSet` aus den vorhandenen Tileset-PNGs, inklusive Autotiling für
  saubere Kanten und Ecken).
- Pro Welt ein Tileset und ein Hintergrund, konfigurierbar über eine `world_theme`-Resource,
  nicht hartcodiert im Level-Script.
- Der Hintergrund ist ein `TextureRect` hinter dem Spielfeld, passend skaliert für Portrait,
  ohne Verzerrung.
- Die Papierlinien-Optik (`liniert.png` / `NotebookBackground.png`) ersetzt die
  handgemalten `draw_line`-Linien.
- Wichtig: Das Grid bleibt die Wahrheit. Grafik darf niemals die Zellgröße oder Kollision
  bestimmen. Wenn ein Sprite nicht exakt in eine Zelle passt, wird es skaliert und zentriert,
  nicht das Grid angepasst.

### A2: Sprites statt Formen für alle Elemente

Jedes Element, das aktuell als Rechteck oder Kreis gemalt wird, bekommt sein Sprite:

| Element | Asset |
|---|---|
| Tür geschlossen / offen | `Door.png` / `DoorOpen.png` |
| Druckplatte | `PressedPlat.png` bzw. `flacheInkPlat.png` |
| tödliche Zelle | `Spikes.png` oder `EraserTTest.png`, je nach Welt |
| Pfütze | `wasser-0005.png` / `wasser_half-0005.png` |
| Ausgang | `ParchmentOpen.png` / `ParchmentCLose.png` |
| Echo/Statue | `inky_dry.png`, `HalfEcho.png` |
| Wurfziel-Vorschau | `circle_01.png` / `circle_05.png` dezent getönt |

Wo für ein Element wirklich kein Asset existiert, bleibt die gezeichnete Form, aber sie wird
stilistisch an die vorhandene Grafik angeglichen (Tuschelinie, gleiche Palette). Trage jeden
solchen Fall in `docs/ART_INVENTORY.md` unter "fehlt" ein, damit Kiki weiß, was er noch
zeichnen müsste.

### A3: Player-Animationen retten

Die Spritesheets unter `textures/sprites/` sind 9728x9728 px und damit unbrauchbar groß.

- Schreib ein Skript unter `tools/dev/`, das die Sheets analysiert (Frameraster erkennen),
  in einzelne Frames zerlegt, auf eine sinnvolle Zielgröße herunterrechnet (Frame-Höhe
  ungefähr Zellgröße, also 64 bis 128 px) und als kompaktes Sheet neu zusammensetzt.
- Ergebnis unter `game/textures/player/anim/`. Die Originale bleiben liegen, werden aber
  weiterhin vom Export ausgeschlossen.
- Bau daraus einen `AnimatedSprite2D` mit den Zuständen idle, run, jump, fall, land, death.
- Die Animationen sind **rein kosmetisch**. Sie dürfen niemals die Dauer einer Aktion oder
  eine Regel beeinflussen. Wenn eine Animation länger dauert als die Aktion, wird sie
  abgeschnitten, nicht die Aktion verzögert.

### A4: Titelbildschirm und Levelauswahl

Der aktuelle Titelbildschirm ist nackt. Schau dir `game/_parked/title_screen.gd` und
`game/_parked/scripts/worlds/world_select.gd` samt zugehöriger Szenen an: dort steckt das
ursprüngliche Layout mit Weltkarten.

- Titelbildschirm mit `backgroundInky.png` als Hintergrund und `Button.png` als
  Nine-Patch für die Buttons.
- Weltauswahl mit Karten pro Welt (`NotebookTrials.png`, `AncientScrolls.png` und was
  laut Inventur sonst passt). Gesperrte Welten sind sichtbar, aber abgedunkelt.
- Levelauswahl als Raster mit `levelbutton.png`, Sterne als `pokal Level.png` /
  `pokal fin.png`, Fortschritt pro Welt über `ProgressFrame.png` + `ProgressFill.png`.
- Alles daumenfreundlich in Portrait: Trefferflächen mindestens 48x48 dp, nichts Wichtiges
  in den obersten 15 Prozent des Bildschirms.

### A5: Level-Ende und HUD

- Level-Ende-Overlay mit `EndOfLvlUI.png` als Rahmen und `EndOfLvlBtn1/2.png` als Buttons,
  Sterne als Pokale.
- **Entscheidung, die du treffen und begründen musst:** Es existiert `inkbar.png` +
  `inkbar_inside.png`, das aktuelle Design zeigt das Budget aber über die Transparenz des
  Players (Pillar "das Echo ist ein Teil von dir"). Beides gleichzeitig ist redundant.
  Empfehlung: Die Player-Transparenz bleibt die primäre Anzeige, und die Inkbar-Grafik wird
  klein und dezent direkt unter dem Player mitgeführt statt oben im HUD, oder sie wandert in
  die Levelauswahl als Budget-Vorschau. Wähle eine Variante, bau sie konsequent, und schreib
  in `REBUILD_LOG.md`, warum.

### A6: Politur

- Ein durchgängiges Theme (Font, Farben, Button-Styles) statt der aktuellen Default-Optik.
  Fonts aus dem Coldrock-Theme sind vorhanden.
- Übergänge zwischen Menüs und Level: kurze Blenden, nicht länger als 0.2 Sekunden.
- Der Wurfbogen und der Rücksaug-Strom bekommen ein Partikel- oder Trail-Detail mit
  `ink.png` / `circle_01.png`.
- Konstante 60 fps im Mobile-Renderer. Prüfe explizit, dass durch das Tile-Rendering keine
  Allokationen pro Frame entstehen.

## Abnahme Lauf A

- Kein `draw_rect`/`draw_circle` mehr für Spielelemente, für die ein Asset existiert.
- `docs/ART_INVENTORY.md` deckt alle 108 Dateien ab und benennt jede als benutzt, verworfen
  (mit Grund) oder fehlend.
- Alle 40 bestehenden Level laufen unverändert durch `verify_all` und sind spielbar.
  **Lauf A ändert keine einzige Regel und keine einzige Leveldatei.**
- Screenshots von Titelbildschirm, Weltauswahl, Levelauswahl, einem Level und dem
  Level-Ende liegen unter `docs/screenshots/`.

---

---

# LAUF B: Mechaniken, Welten, Level

## Problem

Es existieren aktuell nur vier Mechaniken: Wand, tödliche Zelle, Druckplatte/Tür, Pfütze.
Darauf ruhen 40 Level. Das ist zu dünn für Abwechslung, für eine echte Schwierigkeitskurve
und erst recht für Level, die den Spieler überraschen.

Unter `game/_parked/scripts/quirks/` liegen über 40 Quirk-Scripts aus dem Vorgängerspiel.
Sie sind **nicht übertragbar**: es sind Echtzeit-Physikobjekte (RigidBody2D, Area2D,
patrouillierende KI, `_physics_process`). Das aktuelle Spiel ist rundenbasiert und
deterministisch. Jede Mechanik muss als Grid-Regel **neu gedacht** werden. Die Sprites sind
1:1 wiederverwendbar, die Logik nicht.

## B1: Nass und trocken zurückholen

Aktuell steht in `puzzle_rules.gd` wörtlich, dass die Nass-Phase rein visuell ist. Damit ist
die Kernidee des Spiels keine Mechanik mehr. Hol sie als deterministische Regel zurück:

- Ein geworfenes Echo ist **nass** für die nächsten `wet_actions` Aktionen des Players
  (Default 2, per Level im Header überschreibbar).
- Ein nasses Echo ist **schiebbar**: läuft der Player dagegen, rutscht es eine Zelle weiter,
  sofern die Zielzelle frei ist, und fällt danach.
- Ein nasses Echo ist **nicht tragfähig**: der Player kann nicht darauf steigen.
- Nach Ablauf wird es zur Statue: fest, tragfähig, nicht mehr schiebbar, löst Platten aus.
- Zurücksaugen geht in beiden Zuständen.

Das erzeugt zusätzlichen Zustand im Solver (Trocknungszähler pro Echo). Damit das den
Zustandsraum nicht sprengt: **per Level abschaltbar** über den Header-Key `wet: off`.
Level, die die Mechanik nicht brauchen, zahlen die Kosten nicht. Standard ist `off` für
Welt 1 Level 1 bis 10, ab dort `on`.

Miss den Effekt: `verify_all` muss danach für alle Level unter einem Zeitbudget von
30 Sekunden pro Level bleiben. Wird ein Level langsamer, ist es zu groß oder zu offen.

## B2: Mechanik-Ausbau

Implementiere **12 bis 14 zusätzliche Mechaniken**, jede in `puzzle_rules.gd` **und**
`solver.py`, jede mit einem Zeichen in der Legende, jede mit einem vorhandenen Sprite.

Kandidaten mit Vorschlag für die Grid-Semantik. Wähle daraus aus, ändere die Semantik, wo
sie sich beim Bauen als schlecht erweist, aber begründe jede Abweichung:

| Mechanik | Asset | Vorgeschlagene Grid-Regel |
|---|---|---|
| Leiter | `ladder.png` | Spalte, in der der Player beliebig hoch/runter darf statt nur 1 Stufe |
| Rift | `Rift.png` | Zwei Zellen als Paar; wer eine betritt, erscheint an der anderen. Auch für fallende Echos |
| Sticky Note | `StickyNote.png` | Einmal-Plattform: trägt genau einen Schritt, dann verschwindet sie |
| Dünnes Papier | `ThinPaper.png` | Trägt den Player, bricht aber unter einer Statue |
| Spikes | `Spikes.png` | Tödlich nur von oben, seitlich passierbar |
| Sand | `SandGrain.png` | Nicht tragfähig für den Player, aber eine Statue darin wird zu festem Boden |
| Kaffeefleck | `CoffeeStain.png` | Wandzelle, an der ein geworfenes Echo kleben bleibt statt zu fallen |
| Schreibtischlampe | `DeskLamp.png`, `lamp_cone.png` | Kegel fester Reichweite; Statuen im Kegel trocknen sofort, oder lösen sich auf (wähle eins) |
| Redacted Platform | `REDACTED_Platform.png` | Fest, aber unsichtbar bis der Player daneben steht |
| Hebel | `lever_up/down.png` | Schaltet eine Türgruppe dauerhaft um; auslösbar durch ein geworfenes Echo |
| Presse | `Press_Piston.png`, `Press_frame.png` | Bewegt sich auf einem festen Zyklus, gebunden an die Aktionszahl des Players. Zerstört Statuen darunter |
| Tintenbehälter | `InkBehälter.png` / `InkBehälterEmpty.png` | Einmaliger Budget-Nachschub beim Betreten |
| Schiebbarer Block | `MoveAbleScribblew.png` | Vom Player schiebbar, fällt, nicht saugbar (kostet kein Budget) |
| Ink Eater | `InkEater.png` | Patrouilliert deterministisch auf fester Route, ein Schritt pro Player-Aktion. Frisst Statuen, die er erreicht, tötet den Player bei Berührung |
| Auge des Ra | `EyeOfRah.png` | Sichtkegel, in dem nicht geworfen werden darf |
| Wind | (Asset prüfen) | Konstante Richtung; ein geworfenes Echo driftet eine Zelle in Windrichtung, bevor es fällt |

**Harte Auswahlkriterien:**

1. **Deterministisch.** Kein Zufall, keine Physik, keine Framezeit. Alles hängt an der
   Aktionszahl des Players.
2. **Zustandsarm.** Jede Mechanik, die pro Objekt einen eigenen Zähler braucht (Presse,
   Ink Eater), vergrößert den Zustandsraum multiplikativ. Maximal **zwei** solcher
   Mechaniken gleichzeitig in einem Level, außer im Finale einer Welt.
3. **In einem Satz erklärbar.** Wenn du zwei Sätze brauchst, ist die Regel zu kompliziert
   für ein Handyspiel ohne Tutorialtext.
4. **Sprite vorhanden.** Keine Mechanik ohne Grafik.

Für jede Mechanik: Legende in `LEGEND.md` ergänzen, Paritätstest grün, mindestens ein
Negativtestlevel (bewusst unlösbar) unter `tools/solver/negative/`.

## B3: Fünf Welten

Leite die Weltthemen aus `docs/ART_INVENTORY.md` ab, nicht aus meinen Vermutungen. Baue nur
Welten, für die Tileset, Hintergrund und Quirk-Sprites tatsächlich existieren. Grobrichtung
nach aktuellem Bestand:

1. **Notizbuch** (`NotebookBackground`, `Ink_half`, `liniert`) — Grundlagen: Lücken,
   Platten, Türen, Radiergummi
2. **Wüste / Ägypten** (`EgyptBackground`, `Wuste_Tileset_new`, `hieroglyph_sprites`) —
   Sand, Spikes, Auge des Ra, Rifts
3. **Schreibtisch / Zeitung** (`tableBackground`, `NewspaperFloor`) — Kaffee, Lampe,
   dünnes Papier, Redacted
4. **Druckerei / Maschine** (`Brick_Feuer_test`, `Press_*`, `lever_*`, `redlamp`) —
   Presse, Hebel, Lichtfallen
5. **Wasser / Leuchtturm** (`BackgroundLeuchtturm`, `BackgroundIsland`, `wasser-*`) —
   Pfützen im großen Stil, Brücken, Wind

Wenn für Welt 5 die Grafik nicht reicht: **vier Welten und dafür 25 Level pro Welt**. Lieber
vier Welten, die aussehen, als fünf, von denen eine nackt ist. Entscheide nach der Inventur
und dokumentiere es.

**Ziel: 100 Level.** Pro Welt 20.

## B4: Schwierigkeitskurve, mechanisch geprüft

"Wird progressiv schwerer" darf keine Behauptung bleiben. Der Solver kann es messen.

Erweitere `solver.py` so, dass er pro Level neben `par` auch ausgibt:

- `depth`: Länge der kürzesten Lösung in Aktionen
- `states`: Größe des durchsuchten Zustandsraums
- `branch`: durchschnittliche Anzahl gültiger Aktionen pro Zustand
- `minsol`: Anzahl verschiedener Minimallösungen
- `slack`: wie viele Aktionen lang der Spieler vom Start weg beliebig handeln kann, ohne
  die Lösbarkeit zu verlieren (also: wie schnell wird ein Fehler tödlich)

Daraus bildest du einen **Difficulty-Score** (Formel deine Wahl, aber dokumentiert in
`docs/DIFFICULTY.md`) und erzwingst pro Welt:

- Der Score steigt über die 20 Level **monoton in gleitenden Dreiergruppen**. Einzelne
  Ausreißer nach unten sind erlaubt und erwünscht (Verschnaufer), der gleitende Mittelwert
  über drei Level darf aber nie fallen.
- Level 1 einer Welt liegt im untersten Fünftel des Score-Bereichs dieser Welt, Level 20
  im obersten.
- `minsol` sinkt tendenziell über die Welt: früh mehrere Wege, spät genau einer.

Schreib das als Test: `tools/solver/check_curve.py`, muss grün sein. Ein Level, das die Kurve
bricht, wird umgebaut oder an eine andere Position geschoben, der Test wird nicht gelockert.

## B5: Abwechslung erzwingen

Innerhalb einer Welt darf sich kein Level-Typ wiederholen. Führe in `docs/LEVELS.md` pro
Level:

- die **eine Idee**, die es lehrt oder prüft, in einem Satz
- die Mechaniken, die es verwendet
- Score, par, depth, minsol

Zwei Level derselben Welt dürfen nicht dieselbe Ideenzeile haben. Wenn du sie nicht
unterscheidbar formulieren kannst, ist eins der beiden überflüssig und fliegt raus.

Zusätzlich pro Welt mindestens:

- 3 Level mit nur einer Mechanik (Lehrlevel)
- 8 Level mit zwei Mechaniken in Kombination
- 5 Level mit drei oder mehr
- 2 Level, die eine bekannte Mechanik gegen die Gewohnheit einsetzen
- 2 Mindfuck-Level (siehe B6)

## B6: Mindfuck-Level, formal definiert

"Mindfuck" ist kein Gefühl, das du hoffen musst, sondern eine prüfbare Eigenschaft. Ein
Level zählt als Mindfuck, wenn:

1. Der naheliegende erste Zug **beweisbar in die Unlösbarkeit führt.** Dafür führst du den
   Header-Key `trap: <x>,<y>` ein: die Zelle, auf die ein normaler Spieler zuerst wirft
   oder läuft. Der Solver prüft: nach dieser Aktion ist das Level nicht mehr lösbar (oder
   nur noch über einen Rücksaug-Umweg, der mindestens zwei Aktionen kostet).
2. `minsol` ist 1 oder 2.
3. `par` ist mindestens 4.
4. Die Lösung verlangt mindestens eine der folgenden **kontraintuitiven Handlungen**, und du
   benennst welche in `docs/LEVELS.md`:
   - eine Statue zurücksaugen, auf der der Player gerade steht
   - ein Echo dauerhaft opfern (Pfütze), obwohl das Budget knapp aussieht
   - den Weg zum Ausgang zuerst versperren, um ihn später zu erreichen
   - eine Mechanik gegen ihren offensichtlichen Zweck verwenden
   - eine Statue absichtlich vom Ink Eater / von der Presse zerstören lassen

Der Trap-Check kommt in `verify_all` mit rein. Ein als Mindfuck deklariertes Level, das den
Check nicht besteht, ist kein Mindfuck, sondern nur schwer, und wird entsprechend
umdeklariert oder umgebaut.

**Verteilung:** 2 Mindfucks pro Welt, an den Positionen 13 bis 14 und 19 bis 20. Nie an
Position 1 bis 5, dort lernt der Spieler noch.

## B7: Menge und Auswahl

Bau **ungefähr 150 Level und gib 100 ab.** Der Ausschuss ist eingeplant und gesund. Die
Auswahl trifft die Ideenzeile aus B5: Level ohne eigenständige Idee fliegen zuerst, dann die
mit schlechtem Kurvenbeitrag.

Verworfene Level kommen mit ihrer Begründung nach `game/levels/_rejected/`, nicht in den
Papierkorb. Kiki kann daraus später schöpfen.

## Abnahme Lauf B

- `verify_all` grün für alle 100 Level, inklusive Trap-Checks.
- `parity_check` grün für alle Mechaniken.
- `check_curve` grün für alle Welten.
- Kein Level braucht mehr als 30 Sekunden Solver-Zeit.
- `docs/LEVELS.md` vollständig, keine doppelte Ideenzeile innerhalb einer Welt.
- `docs/DIFFICULTY.md` erklärt Score-Formel und zeigt die Kurve pro Welt als Tabelle.
- Jede neue Mechanik hat Sprite, Legendeneintrag, Regelimplementierung, Solver-Spiegelung
  und Negativtest.

---

---

# Für beide Läufe

## Arbeitsregeln

- Branch pro Lauf: `art/asset-pass` und `content/worlds-expansion`. Commit pro Phase.
- Godot 4.6, GDScript, statisch typisiert. Keine neuen Third-Party-Addons.
- Keine neue Grafik zeichnen. Es geht ausschließlich darum, das Vorhandene zu benutzen.
  Fehlendes wird dokumentiert, nicht improvisiert.
- Hacks bekommen ein `# HACK:` und eine Zeile in `docs/OPEN.md`.
- Wenn eine Vorgabe aus diesem Auftrag im Kontakt mit dem Code schlecht wird, machst du es
  besser und schreibst in `REBUILD_LOG.md`, warum. Blinder Gehorsam gegen ein Design, das
  sich als falsch erweist, ist der teuerste Fehler.
- Bestätige zu Beginn in einem Satz, welchen Lauf du ausführst und dass du den Auftrag
  gelesen hast.

## Was du abgibst

Pro Lauf: aktualisierte `REBUILD_LOG.md`, aktualisierte `docs/OPEN.md` mit den drei Dingen,
die du als nächstes machen würdest, und die in der jeweiligen Abnahme genannten Artefakte.

## Abnahmekriterium über allem

Jemand startet das Spiel ohne Erklärung, kommt durch die ersten fünf Level, denkt bei Level
10 zum ersten Mal nach, verflucht Level 13 und sagt bei Level 20 laut "ah, so".
Und er sagt an keiner Stelle "das sieht aus wie ein Prototyp".
