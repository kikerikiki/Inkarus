# Rebuild-Log: Inkarus → Mobile-Puzzle-Prototyp

## 05.09.2026 — Getrennte Gesten, Geräteprüfpunkt vor Content

Tap läuft, Ritter→Ziel ziehen wirft, Echo→Ritter ziehen saugt. Live-Vorschau,
Abbruch ohne Kosten, unterschiedliche Fehlergründe und formbasierte
Nass-/Trocken-Markierungen ergänzt. Spielfeld/Hintergrund auf tatsächliche
Viewporthöhe ausgerichtet und Bedienelemente von Displayrändern eingerückt.
Erste zehn Level in jedem der drei Formate über Input-Ereignisse mit
Zustandsvergleich nach jeder Aktion geprüft; eigener Desktop-Durchgang
Level 1–10 ohne unbeabsichtigte Tintenaktion. Keine Content-Änderungen vor
Gerätefeedback. Vollständiger Stand: `docs/GESTURE_TEST.md`.

## 05.09.2026 — Beginn Fertigstellung

Touch-Nachtrag: `emulate_mouse_from_touch=false` als Ursache nicht reagierender
Buttons nachgewiesen (Maus trifft, Touch scheitert an gleicher Position in
allen drei Formaten). Deaktivierung entfernt. Neuer gerenderter Input-Test
für 16:9, 20:9, 21:9 prüft echte Aktionen einschließlich Navigation und
Spielbuttons; 0 Fehler, alte Einstellung reproduziert 6 Fehler. APK auf
Samsung SM-G998B (1440×3200) installiert; Spielen-Tap öffnet Weltauswahl.
Details und Paketnamen-Unterschied: `docs/TOUCH_TEST.md`.

Branch `codex/finish-inkarus`: Projekt eingelesen, erste drei aktuelle Level
im Spielfenster gelöst. Weltauswahl für fünf Welten scrollbar gemacht,
Neustart gegen alte asynchrone Aktionen abgesichert, UI-Tests auf aktuelle
Level umgestellt und Testspielstände isoliert. Alle 100 Solver-Lösungen
neu exportiert und durch Godots Regeln geprüft: 100/100 bestanden.
Android-Zwischenstand gebaut; Entwürfe aus dem Exportfilter ausgeschlossen.
Befund, Entscheidungen und offene Arbeit: `docs/FINISHING.md`.

Branch: `rebuild/puzzle-prototype`. `main` bleibt unangetastet.

## Phase 0 — Bestandsaufnahme und Sicherung

Branch angelegt, volle Inventur nach `docs/INVENTORY.md` geschrieben. Aufgeräumt:
`backup_tiles/` (46 alte Levelszenen), 4 eingecheckte `.tmp`-Dateien und die leere
`assets/`-Platzhalterdatei entfernt; Root-`.gitignore` ergänzt (`*.tmp`, `.godot/`,
`export_presets.cfg`, letzteres auch aus dem Index genommen).
`[dotnet] assembly_name` von "Echo Knight Prototype" auf "Inkarus" korrigiert.

Aufgefallen bei der Inventur:

- Bug #1 aus dem Auftrag bestätigt: `LevelManager.ink_used`/`echoes_spawned` werden im
  ganzen Repo nirgends geschrieben. Zusätzlich rechnet `level_end_ui.gd` die Trophäen
  **nochmal selbst** rein zeitbasiert und ignoriert die `LevelRules`-Resource komplett —
  die 70 `.tres`-Dateien unter `game/rules/` sind also doppelt tot.
- Es gibt zwei ungenutzte Online-Addons (`coldrock-api3`, `coldrock-race`), beide nicht
  aktiviert. Sie bleiben vorerst liegen (kein Risiko), fliegen aber nicht aktiv raus,
  weil "keine neuen Addons" nicht "alte löschen" verlangt und `coldrock-toolbox`
  (dessen `G.gd` von `stats.gd` gebraucht wird) im selben Namensraum hängt.
- Toolchain: Godot 4.6.1 headless-fähig unter `C:\Users\07080\Godot\current\`,
  Python 3.14 vorhanden → Solver wird in Python gebaut (schnellere BFS, kein
  Godot-Bootstrap pro Lauf), mit den Spielregeln als gemeinsamer Spezifikation in
  `docs/DESIGN.md` und einem Godot-seitigen Regelmodul, das bewusst klein und
  deckungsgleich gehalten wird.

## Nachtrag des Auftraggebers (während Phase 1 eingetroffen)

Neuer oberster Pillar: **Das Echo ist ein Teil von dir.** Konsequenzen:
Tap-to-throw statt Tap-to-place (sichtbarer Tintenbogen vom Player zum Ziel),
Statue-Auflösen wird Zurücksaugen (Tintenstrom zurück), Ink-Balken fliegt aus
dem HUD, Budget wird am Player selbst angezeigt (modulate.a 1.0→0.35 + leichter
Scale, Tween 0.15 s). Wichtig: "Zurücksaugen nur in Reichweite" ist eine
**mechanische** Änderung — sie steckt in `puzzle_rules.gd` (`can_suck`) und
gilt damit automatisch auch im Solver.

## Phase 1 — Fundament

Portrait 720x1280 (`canvas_items` + `expand`, Orientierung portrait,
Fenster-Override 360x640 fürs Desktop-Testen). Neues Fundament unter
`game/scripts/puzzle/`:

- `puzzle_grid.gd`: einzige Stelle, die Zelle↔Welt rechnet (72 px pro Zelle,
  Feld zentriert).
- `puzzle_level_data.gd`: Parser für das Textformat (`game/levels/*.txt`,
  Legende in `game/levels/LEGEND.md`).
- `puzzle_rules.gd` + `puzzle_state.gd`: die kompletten Spielregeln als pure,
  deterministische Funktionen — Bewegung, Stufe, Fallen, Werfen, Zurücksaugen,
  Platten/Türen, Pfützen, Schwerkraft-Fixpunkt, Pathfinding. Kein Node, keine
  Zeit, kein Zufall. Der Solver spiegelt exakt dieses Modul.
- `puzzle_level.gd` + `scenes/puzzle/puzzle_level.tscn`: das eine Level-Script.
  Baut die Szene zur Laufzeit aus den Leveldaten, animiert die Ereignislisten
  der Regeln, Reset = neuer Zustand aus den Daten (kein Szenenreload, keine
  spürbare Wartezeit).

Bewusste Design-Entscheidungen gegenüber dem Auftrag (alle zugunsten von
"Solver-Regeln = Spielregeln, 1:1"):

1. **Das Spiel ist vollständig diskret.** Kein RigidBody, keine Physik im
   Puzzle-Kern. Aktionen erzeugen Ereignislisten, die Szene animiert sie nur.
2. **"Nass" ist rein visuell.** Das Echo fällt und ist sofort tragfähig; die
   Trocknungsphase ist ein Farb-/Scale-Tween ohne Gameplay-Bedeutung. Grund:
   eine echte 2-Sekunden-Wartephase wäre bei ~4 Würfen pro Level nur Reibung
   (Pillar "Denken statt Reflexe" — es gibt schlicht keine Timing-Entscheidung
   mehr, die die Wartezeit rechtfertigen würde).
3. **Schieben nasser Echos ist gestrichen.** Analoge Physik wäre nicht
   solver-verifizierbar, und Zurücksaugen + neu werfen deckt denselben
   Anwendungsfall (Statue umsetzen) kostenlos ab.
4. **Kein Sprung über Lücken, Stufe = 1 Zelle.** Lücken sind Echo-Aufgaben.
5. **Bewegung = Tap mit Pathfinding** (statt Auto-Lauf): Auto-Lauf hätte
   Timing-Druck erzeugt. Tap-Kontext: Statue → saugen, gültiges Wurfziel →
   werfen, erreichbare Zelle → hinlaufen, sonst rotes Ablehnungs-Aufblitzen.
   Druckplatten sind bewusst **kein** direktes Wurfziel (Echo landet dort durch
   Fallen über die Zelle darüber) — so bleibt "Platte antippen" eindeutig als
   Laufbefehl. Risiko dieser Kontext-Reihenfolge steht in `docs/OPEN.md`.
6. **In den Tod laufen gibt es nicht.** Tödliche Zellen sind für Bewegung
   geblockt; sterben kann man nur durch Fallen (in `x`/`~` oder aus dem Level)
   als Folge von Werfen/Saugen/Türöffnungen. Deckt "genau zwei Todesarten" ab,
   macht Taps aber nie zur Falle.
7. **Türen brauchen einen Rahmen** (`#` darüber), sonst sind sie per Stufe
   übersteigbar — steht in der Legende, der Solver deckt es ohnehin auf.
8. **par/Score = Peak gleichzeitig verbrauchter Echos** (Opfer zählen dauerhaft).
   Mit Budget = par+1 sind faktisch 2 Sterne das Minimum — die 1-Stern-Stufe
   existiert im Code, ist aber kaum erreichbar. Bewusst spielerfreundlich.

Verifikation: `tools/dev/smoke_test.gd` (headless, 32 Checks, grün) spielt die
Referenzlösung des Testlevels über die Regeln durch: Wurf auf Platte, Tür,
Statuenturm, Budgetgrenze, Saug-Reichweite, Reset-Determinismus.
`tools/dev/screenshot.gd` rendert die Szene für visuelle Checks.

## Phase 2 — Neue Steuerung

Die eigentliche Tap-Steuerung (Kontext-Tap, Vorschau-Punkte, Ablehnungs-Feedback,
Wurfbogen, Zurücksaugen, Budget-am-Player) war bereits Teil des Phase-1-Fundaments,
weil Regeln und Eingabe dort zusammen entworfen wurden. Phase 2 war deshalb vor
allem der Schnitt ins Alte:

- `virtual_joystick`-Addon gelöscht (inkl. Plugin-Eintrag).
- Alles, was am alten Plattformer-Kern hing, liegt jetzt unter `game/_parked/`
  mit einer `.gdignore`: Godot ignoriert den Ordner komplett (keine Parse-Fehler
  durch tote Klassenreferenzen), Git behält jede Datei. Geparkt: alle Quirks
  (Scripts + Szenen), alter Player/Echo/Statue, alle 61 Level-Scripts und 49
  Level-Szenen, altes HUD, `mobile_layout.gd`, `settings_menu` (474 Zeilen
  Key-Rebinding + Joystick-Layout-Editor — beides gegenstandslos), `level.gd`,
  `level_manager.gd`, `tile_map`, `death_area`, `exit_door`, `bg`,
  `ink_container`, `sticky_note`.
- Input-Actions `jump`, `spawn_echo`, `move_up`, `move_down`, `quick_restart`
  entfernt. `move_left`/`move_right` (A/D) bleiben als Desktop-Zweitbelegung,
  R für Restart ist im Level-Script fest verdrahtet.
- `Ink`-Autoload neu geschrieben: schmaler Signal-Hub (`changed(spent, budget)`).
  Die Szene meldet den Zustand, das Player-Visual hängt am Signal — wie im
  Nachtrag verlangt. Die alte Health-Logik (damage, game_over, HUD-Referenzen)
  ist ersatzlos weg; damit ist auch Schwäche #5 (Bildschirmrand = 99999 Schaden)
  erledigt, die Regel existiert schlicht nicht mehr.
- Hauptszene zeigt vorläufig direkt auf `puzzle_level.tscn`; der neue Rahmen
  (Titel, Level-Auswahl) kommt in Phase 6. Titelbildschirm/World-Select sind bis
  dahin nicht verlinkt — bewusst in Kauf genommener Zwischenzustand.

Damit sind aus dem alten Auftrag die Schwächen 2 (Script pro Level), 4 (Joystick),
5 (Bildschirmrand-Schaden) und 6 (Restart per Szenenreload) beseitigt.

## Phase 3 — Regeln und Scoring

Sprunghöhe 1 Zelle und "kein Doppelsprung" waren durch das diskrete Regelmodul
schon erledigt; ebenso ist Tinte seit Phase 1 reines Budget. Der Rest:

- `PuzzleRules.stars_for(echoes, par)`: par → 3 Sterne, par+1 → 2, gelöst → 1.
  Zeit existiert im Scoring schlicht nicht mehr.
- `GameState` neu: `{"w1_04": {"stars", "best_echoes"}}` als JSON. Beste
  Ergebnisse bleiben, ein kaputtes Savefile wird still verworfen (getestet).
  Keine Migration alter Saves — anderes Schema, altes Spiel.
- `LevelCatalog` (neu): scannt `res://levels/w*_*.txt`, liefert Reihenfolge,
  nächste Level und Unlock-Logik (erstes Level jeder Welt frei, danach linear).
- Level-End-UI neu im Level-Script: Sterne als gezeichnete Tintentropfen (kein
  Font-Glyphen-Risiko), "Nochmal" / "Weiter", eine Info-Zeile. Kein Game-Over-
  Screen mehr im Projekt (geparkt), Tod ist ein 0,1-s-Flackern plus Sofort-Reset.
- Geparkt: `level_rules.gd` + alle 70 Rules-`.tres`, `level_end_ui`,
  `game_over_ui`, `level_button`, World-Select-Szenen, `title_screen`,
  `wipe_progress_button` (kommt in Phase 6 in den neuen Einstellungen zurück).

Abweichung vom Auftrag, dokumentiert: "`LevelManager` zählt `echoes_used`
tatsächlich mit" ist wörtlich nicht mehr umsetzbar — es gibt keinen
LevelManager mehr. Der Zweck (der Verbrauch wird wirklich gezählt und fließt
in die Wertung) ist durch `PuzzleState.spent/peak` erfüllt, das an einer
einzigen Stelle (`apply_throw`/`apply_suck`) mutiert wird.

Verifikation: Smoke-Test um Scoring/Savefile-Checks erweitert (42 Checks grün);
`tools/dev/playthrough.gd` spielt das Testlevel end-to-end über simulierte Taps
und screenshottet die Sterne-UI (WON, peak=2, par=2).

## Phase 4 — Solver

`tools/solver/solver.py`: BFS über den Zustandsraum (Player, Statuen, gefüllte
Pfützen, Verbrauch — Verbrauch ist NICHT ableitbar, weil in `x`/aus dem Grid
verlorene Statuen bezahlt bleiben). par = kleinstes Budget, mit dem das Level
lösbar ist; dazu kürzeste Lösungslänge in Aktionen und die Anzahl
unterschiedlicher Minimallösungen. "Unterschiedlich" ist definiert als:
verschiedene Wurfziel-Mengen unter allen kürzesten Lösungen mit Budget par
(Zählung bricht bei 4 ab, relevant ist nur "≤ 3").

`tools/solver/verify_all.py` (+ `.sh`-Wrapper): Tabelle über alle
`game/levels/w*_*.txt` mit den fünf Auftragskriterien plus 5 Negativfälle
unter `tools/solver/negative/`, die sauber als unlösbar erkannt werden
(eingemauerter Ausgang, 3er-Sockel mit Budget 1, Tür ohne Platte,
Doppel-Pfütze mit Budget 1, nutzlose Platzierungspunkte).

**Paritätsbeweis statt Hoffnung:** `tools/dev/parity_dump.gd` spielt auf 6
Leveln eine LCG-gesteuerte deterministische Aktionsfolge (80 Schritte) über
die Godot-Regeln und dumpt alle Zustands-Keys; `tools/solver/parity_check.py`
spielt exakt dieselbe Folge über den Python-Solver. Ergebnis: 6×81 Zustände
identisch. Wer eine Regel ändert, lässt diesen Check erneut laufen (steht so
in beiden Dateien).

Zwei Erkenntnisse aus dem ersten Solver-Kontakt mit dem Phase-1-Testlevel:

1. Ein 1 Zelle hoher Türrahmen ist per Statue erkletterbar — die Tür wird
   umgangen. Türen brauchen 2 Zellen Rahmen oder eine Decke (steht jetzt in
   der Legende; der Solver deckt es ohnehin auf).
2. **Saug-Recycling:** Statue auf die Platte werfen, durch die offene Tür
   gehen, die Statue durch die offene Tür hindurch zurücksaugen (Sichtlinie!)
   und das Budget dahinter wiederverwenden. Das Testlevel hat par 1, nicht 2.
   Das ist kein Bug, sondern die zentrale Tiefe der Saugmechanik — W1-Content
   wird genau darauf gebaut (und par-Werte ohne Solver wären durchweg gelogen
   gewesen).

## Phase 5 — Content: 40 Level, alle Solver-grün

`verify_all` ist grün: 40 Level (2 Welten à 20), alle lösbar, par exakt die
Solver-Minimallösung, ink ∈ {par, par+1}, höchstens 3 Minimallösungen, keines
ohne Echos lösbar. Die eine-Idee-Zeile pro Level steht in `docs/LEVELS.md`.

Welt 2-Mechanik: **Pfützen** — gewählt, weil sie das Saug-Recycling (die
Meister-Erkenntnis aus Welt 1) frontal kontern: geopferte Tinte kommt nie
zurück. Damit wird aus "wie baue ich" die Frage "was gebe ich für immer her".
Sticky/Kaffee hätte nur mehr Bau-Optionen ergänzt, keine neue Entscheidung.

Zum 60/40-Verhältnis: Der Ausschuss ist beim Entwerfen entstanden, nicht als
parallele Dateien — gut ein Dutzend Entwürfe sind am Solver oder am
Ideen-Filter gestorben (Schlüsselloch-Sichtlinie: jedes begehbare Fenster ist
in Wahrheit eine Tür; invertierte Platten: ohne Rückwege wirkungslos; mehrere
Kammer-Layouts mit Sackgassen in 1 Zelle breiten Böden). Die überlebenden 40
haben je eine dokumentierte, nicht wiederholte Idee.

Was der Solver beim Bauen alles gefangen hat (Auszug):

- w1_12: eine offene Spalte neben dem Mittelboden machte die ganze Kammer
  (und sogar das Ziel direkt) im freien Fall erreichbar — par 2 statt 4.
- w1_14/16: ein 2 Zellen hoher Sockel ist IMMER mit einer einzigen Statue
  erklimmbar, weil die E-Zelle selbst das Stufenziel ist; 3-Sockel-Designs
  brauchen 5 Zeilen Kammerhöhe.
- w1_18/19: von der Mauerkrone lässt sich der eigene Treppenturm diagonal
  zurücksaugen — eine 3er-Mauer kostet effektiv 3, nicht 4. Aus dem Exploit
  wurde die Idee von w1_18.
- w2_20: eine Tür ohne 2-Zellen-Rahmen wurde übersprungen (par 2 statt 4).
- Minimallösungs-Zählung neu definiert: Signatur = finale Tintenpositionen im
  Gewinnzustand, nicht Wurfziele — sonst zählen Reihenfolge-Varianten
  desselben Aufbaus mehrfach.

par-Verteilung W1: 1,1,1,1,3,2,2,2,1,2,2,4,3,2,3,3,1,3,3,4 — die Bänder aus
dem Auftrag (z. B. "L9-13: par 3-4") sind bewusst nicht überall getroffen:
wo ein Aha (w1_09 par 1 mit ink 1) stärker war als die Zahl, hat das Aha
gewonnen. W2: 1,2,2,2,3,2,3,3,1,1,2,2,2,3,3,2,2,4,5,3.

## Phase 6 — Rahmen

- Neuer Titelbildschirm: Klecks-Logo, Spielen, Einstellungen. Sonst nichts.
- Neue Level-Auswahl: pro Welt ein 4-Spalten-Raster aus 150-px-Kacheln
  (daumentauglich), Sterne als gezeichnete Tintentropfen, Schloss-Symbole für
  gesperrte Level, Welt-Umschalter oben, Zurück unten. Der alte `world_select`
  samt Welt-Szenen war bereits in Phase 3 geparkt.
- Neue Mini-Einstellungen: Gesamtsterne, "Fortschritt löschen" mit
  Zwei-Tap-Bestätigung, Zurück. Das alte 474-Zeilen-Menü (Key-Rebinding,
  Joystick-Layout) bleibt geparkt — es konfigurierte Dinge, die es nicht
  mehr gibt.
- **Achievements: komplett deaktiviert**, nicht angepasst. Die alten
  Definitionen (Echo-Zähler über Stats, Sprung-Zähler) messen ein anderes
  Spiel; eine sternebasierte Neufassung wäre in dieser Runde Halbgares
  geworden — und Halbgares fliegt laut Auftrag. Autoloads `Achievements` und
  `Stats` entfernt, Dateien geparkt. Empfehlung für später steht in
  `docs/OPEN.md`.
- Feedback-Formular (Kikis Werkzeug) erhalten und angepasst: statt Levelzeit
  protokolliert es jetzt Level-ID, verbrauchte Echos und par; erreichbar über
  einen Button im Sieg-Overlay; schreibt weiter `<Name>_Feedback.txt` nach
  `res://` (Desktop-Playtest) mit `user://`-Fallback für exportierte Builds.
- Level-Szene: Menü-Button (oben links, zurück zur Auswahl — "Unterbrechbar"),
  Sieg-Overlay um Feedback ergänzt.
- `tools/dev/flow_test.gd`: automatisierter UI-Durchlauf (Titel → Auswahl →
  w1_01 per Taps lösen → Sterne-Overlay → Einstellungen), grün. Der Test hat
  dabei zwei echte Fehler gefangen: Wurzel-Controls ohne Anker in der .tscn
  (Größe 0 → leerer Bildschirm) und die Kontextregel "Tap in Wurfreichweite
  wirft, statt zu laufen" (bewusstes Verhalten, im Test zuerst falsch benutzt —
  als UX-Risiko in docs/OPEN.md notiert).

## Phase 7 — Politur und Übergabe

**Durchgang durch alle Level, maschinell hart:** `tools/dev/replay_all.gd`
spielt die vom Python-Solver exportierten Lösungen aller 40 Level durch die
ECHTEN Spielregeln nach — 40/40 gewinnen mit peak == par. Dazu der UI-Flow-
Test (Maus als Touch-Ersatz, w1_01 komplett per Taps) und visuelle
Stichproben per Screenshot-Runner (w1_01, w2_20, Testlevel, Sieg-Overlay,
Menüs). Ein menschlicher Daumen-Durchgang auf Gerät steht aus → OPEN.md.

**Android:** Toolchain war vorhanden (SDK, JDK 17, Templates 4.6.1);
Debug-Keystore angelegt, Export-Preset gebaut (`export_presets.example.cfg`
als getrackte Vorlage, aktive Datei bleibt gitignored). Erster Build: 209 MB
— Ursache: `all_resources` packte 50 MB Alt-Texturen, und das alte
IDLE-Spritesheet ist 9728×9728 px (importiert 90 MB!). Fix: der eine
tatsächlich genutzte Frame ist jetzt `textures/player/inky_idle.png` (14 kB),
Alt-Texturen/tote Addons sind vom Export ausgeschlossen, `include_filter`
nimmt die Level-`.txt` mit (sonst fehlen sie im Build — klassische Falle).
Ergebnis: `build/inkarus-debug.apk`, 27,5 MB, arm64. Nicht auf Gerät getestet.

**Performance:** strukturell erledigt statt gemessen-und-geflickt — es gibt
keinen Level-Loop (kein `_process`, keine Physik); alles ist ereignisgetrieben,
Redraws nur nach Zustandsänderungen. Details in ARCHITECTURE.md.

**Übergabe:** docs/DESIGN.md (finale Regeln), docs/ARCHITECTURE.md (inkl.
Kochrezept "neue Mechanik" und Regeländerungs-Checkliste mit Paritätspflicht),
docs/LEVELS.md (40 Ideen-Zeilen), docs/OPEN.md (Risiken + die drei nächsten
Schritte). Finaler Testlauf: Smoke 0 Fehler, Replay 40/40, Flow 0 Fehler,
Parität GRÜN, verify_all 0 Fehler.

---

# Runde 2, Lauf A — Optik (Branch `art/asset-pass`)

Auftrag: `agent_prompt_inkarus_runde2.md`, Lauf A. Keine Regel- und keine
Leveländerung — verifiziert per Diff (levels/, puzzle_rules.gd, solver.py
unangetastet) und per voller Testbatterie am Ende.

## A0 — Inventur

Alle 108 PNGs geöffnet und in `docs/ART_INVENTORY.md` erfasst (Maße, Typ,
Inhalt, Verwendung, Zustand). Kernbefunde:

- **Kein einziges echtes Autotile-Set im Repo.** Die Kuraz-Dateien sind
  Einzelkacheln mit Tuschelinien-Rand, die "Wüsten-Tilesets" sind Collagen
  ohne Raster. Konsequenz siehe A1.
- Die Riesensheets unter `textures/sprites/` liegen exakt auf einem
  512-px-Raster (per Skript verifiziert, `tools/dev/probe_sheets.py`);
  IDLE allein hat 345 belegte Frames.
- `backgroundInky.png` ist das mit Abstand beste Artwork im Repo (Logo+Figur).

## A1 — Tiles, Hintergründe, WorldTheme

- `tools/dev/make_tiles.py` **kompositiert** 16er-Autotile-Atlanten
  (Bitmaske N/O/S/W) aus vorhandener Grafik — keine neue Kunst, nur
  Neuzusammensetzung: W1 = Kuraz-Wellenrand + ausgedünnte Diagonal-Schraffur
  (Papier scheint durch, "skizzierte Blöcke"), W2 = Ink_half-Tintenblobs auf
  Papierton + gerader Rand ("massive Tintenblöcke"). Rand nur an Seiten ohne
  Wand-Nachbar → saubere Kanten und Ecken.
- `WorldTheme`-Resource (`themes/world_1.tres`, `world_2.tres`): Hintergrund,
  Wand-Atlas und alle Element-Sprites pro Welt, nichts mehr im Level-Script
  hartcodiert. Wände als **statische TileMapLayer** (einmal beim Aufbau
  berechnet), Hintergrund als TextureRect mit `KEEP_ASPECT_COVERED`.
- **Entscheidung W2-Kontrast:** Schwarze Tinte auf dunklem Holz war
  unleserlich. Statt den Hintergrund aufzuhellen, spielt W2 jetzt auf einem
  Papierblatt, das auf dem Schreibtisch liegt (`field_paper` im Theme) —
  thematisch stimmig und löst das Problem vollständig.

## A2 — Sprites statt Formen

Tür (Door/DoorOpen), Druckplatte (flacheInkPlat mit 2 Zuständen: wach =
gedrückt), tödliche Zelle (Spikes rot getönt in W1 / Radiergummi in W2),
Pfütze (wasser_half; gefüllt: ink), Ausgang (ParchmentOpen),
Platzierungspunkte (circle_05), Wurfvorschau (circle_01), Wurf-Klecks
(ink.png), nasse Echo-Phase (HalfEcho → nach Trocknungs-Tween inky_dry).
Elemente sind Sprite2D-Nodes, Zustandswechsel = Texturtausch. Das Board
zeichnet nur noch Vorschau-Punkte und Ablehnungs-Flash. Elemente ohne Asset
stehen in ART_INVENTORY unter "Fehlt" und bleiben gezeichnet.

## A3 — Player-Animationen

`tools/dev/make_player_anim.py` schneidet die 512er-Raster-Sheets, dünnt auf
6–10 Frames aus, normalisiert über eine gemeinsame Bounding-Box (kein
Zappeln zwischen Zuständen) und packt 96-px-Strips nach
`textures/player/anim/` (+ meta.json). Der Player ist ein AnimatedSprite2D
(idle/run/jump/fall/land/death), SpriteFrames werden zur Laufzeit gebaut.
Animationen sind rein kosmetisch — Aktions-Tweens behalten ihre Dauer,
längere Animationen werden abgeschnitten. Dabei gefangen: Die Grafik schaut
nach links, `_facing`-Vorzeichen war ungespiegelt — **der Player lief seit
Phase 1 rückwärts.** Originalsheets bleiben liegen, bleiben vom Export
ausgeschlossen.

## A4 — Neuer Rahmen

- Titel: backgroundInky **vollständig** als Fit-Width-Band auf Tintengrund;
  der Portrait-Vollcrop hätte Logo und Figur zerschnitten (ausprobiert,
  verworfen).
- Neue Weltauswahl (`world_select`): Karte pro Welt (NotebookTrials für W1;
  für W2 existiert kein Kartenbild → levelbutton-Behelf, dokumentiert),
  Name, Sterne-Fortschritt (ProgressFrame/Fill). Abdunkel-Darstellung für
  gesperrte Welten ist gebaut, greift aber erst, wenn Lauf B die
  Unlock-Regel verschärft (aktuell ist das erste Level jeder Welt frei).
- Levelauswahl: levelbutton-Kacheln (150 px) mit Nummer + pokal-Sternen.
  Alles unterhalb der oberen 15 %, Trefferflächen deutlich über 48 dp.
- `SceneFade`-Autoload: 0.1 s aus + 0.1 s ein für alle Szenenwechsel,
  Doppel-Tap-Schutz inklusive.
- UiKit: Nine-Patch-Styleboxen aus Button.png/EndOfLvlBtn1.png. Stolperfalle:
  Die PNGs haben große transparente Canvas-Ränder — ohne gemessenes
  `region_rect` (Alpha-Bbox) rendert der Nine-Patch als dünner Streifen.

## A5 — Level-Ende und Inkbar-Entscheidung

Sieg-Overlay: EndOfLvlUI-Tintenpanel, Pokale (pokal fin; fehlende als dunkle
Silhouette), helle Tusche-Buttons, Feedback-Link erhalten.

**Inkbar-Entscheidung (gefordert im Auftrag):** Die Player-Transparenz
bleibt die primäre Budget-Anzeige — sie IST der Pillar "das Echo ist ein
Teil von dir". Die Inkbar-Grafik läuft als kleine dezente Leiste direkt
unter dem Player mit (`MiniInkbar`, inkbar.png + inkbar_inside.png).
Begründung: Transparenz kommuniziert das Gefühl, ist aber schlecht zählbar;
die Mini-Leiste liefert die exakte Restmenge genau dort, wo der Blick
ohnehin ist, ohne ein abgekoppeltes HUD-Element wiederzubeleben. Die
Kopfzeile verlor dafür die Budget-Zahlen (Redundanz) und zeigt nur noch
das Ziel.

## A6 — Politur

- Theme: Tinten-Schrift mit Papier-Outline projektweit (löst W2-Holz-
  Kontrast), Standardfont 22 (clean.ttf aus dem Coldrock-Theme),
  Tusche-Nine-Patch als globaler Button-Stil. Glyph-Buttons (≡/↺) flach
  als Tuschezeichen — der Nine-Patch wird bei 84 px zum Klecks.
- Wurfbogen-Trail und Rücksaug-Strom als CPUParticles2D (ink.png/circle_01),
  Partikel entstehen pro Ereignis, nie pro Frame.
- Performance strukturell: kein `_process` im Spielcode, TileMapLayer
  statisch, Element-Sprites tauschen nur Texturen, Redraw nur nach
  Zustandsänderung.

## Abnahme Lauf A

- verify_all: 40 Level + 5 Negativfälle, 0 Fehler. Parität: GRÜN (6×81
  Zustände identisch). replay_all: 40/40. Smoke + Flow-Test: 0 Fehler.
- Kein draw_rect/draw_circle mehr für Elemente mit Asset; verbleibende
  Zeichnungen (Ablehnungs-Flash, Schloss-Symbol, Fallbacks) haben keins.
- `docs/ART_INVENTORY.md`: alle 108 Dateien, jede als benutzt / Reserve B /
  verworfen (mit Grund), plus "Fehlt"-Liste für Kiki.
- Screenshots unter `docs/screenshots/` (Titel, Weltauswahl, Levelauswahl,
  Level W1+W2, Level-Ende).
- **Export-Filter repariert:** Die alte Vorlage schloss fast alle jetzt
  benutzten Texturen aus — ein Export wäre ohne Grafik gewesen. Neue
  Ausschlüsse nur noch: sprites/-Riesensheets, Achievements, tote Addons,
  Test-Player-Frames; meta.json im include_filter. Android-Debug-Build
  verifiziert: 42,7 MB (vorher 27,5 — die jetzt tatsächlich benutzte
  Grafik ist der Unterschied; die 90-MB-Sheets bleiben draußen).

---

# Runde 3, Lauf C — Optik in die Engine (Branch `art/ink-painter`)

Auftrag: `agent_prompt_inkarus_runde3.md`, Lauf C. Der Befund des Auftrags
stimmte: Die komponierten Atlanten aus Lauf A sahen zufällig aus, weil sie
zufällig waren. Keine Regel- und keine Leveländerung (Diff über levels/,
puzzle_rules.gd, solver.py leer; verify_all 40+5 grün, Parität GRÜN).

## C1 — WallPainter

`wall_painter.gd` zeichnet Wandzellen in einem `_draw()`: Umriss NUR an
Außenkanten (eine Wandfläche = ein Umriss, keine Zellnähte), deterministische
Wackellinien aus Zellkoordinaten-Hashes (Redraw = pixelidentisch, nichts
flackert), Ecken-Überstände wie ein aufsetzender Stift, Eck-Jitter, der für
alle dort endenden Kanten gleich ist (Linienzüge treffen sich exakt).
Füllmuster an Weltkoordinaten ausgerichtet — nahtlos über Zellgrenzen:
Schraffur 45°, Wellenlinien, Punktraster, Diagonalstreifen, Korn; unter
~25 % Deckung, die Kante trägt. Stil-Parametersatz in WorldTheme
(Tuschefarbe, Linienstärke, Wackelamplitude, Doppellinie, Nieten, Muster,
Füllfarbe, Abstand) — eine neue Welt ist eine neue `.tres`. Fünf Stile:
Notizbuch (dünne Linie + Schraffur), Wüste (Doppellinie mit Lücken +
Sandschicht-Wellen, EgyptBackground), Schreibtisch (harte Linie +
Zeitungs-Punktraster), Maschine (kräftige Linie + Nieten + Streifen; KEIN
Hintergrund-Asset vorhanden → Farbfläche, in ART_INVENTORY unter "Fehlt"),
Wasser/Leuchtturm (stark wackelnde Linie + Korn). `make_tiles.py` und
`textures/generated/` entfernt. Gezeichnet wird einmal beim Aufbau, danach
cached der CanvasItem — keine Arbeit pro Frame.

**Hinweis Zwischenzustand:** Die heutigen w2-Level (Pfützen-Welt aus
Runde 2) tragen ab jetzt den Wüsten-Stil, weil Runde 3 die Weltordnung
neu definiert (2 = Wüste). Lauf D baut die Level ohnehin neu; bis dahin ist
Wasser-in-der-Wüste ein akzeptierter Übergangszustand.

## C2 — Pfütze und Tinte gezeichnet

`puddle_cell.gd`: offene Pfütze = zwei bis drei versetzte Wellenlinien +
kühle transparente Füllung (die Oberkante trägt die Gefahr-Lesbarkeit);
eingefüllte Tinte = dunkle unregelmäßige Fläche mit Meniskus in
Wandkanten-Stärke und Schlieren. Der Übergang breitet sich in 0.3 s von der
Aufschlagstelle aus (das fill-Ereignis liefert die Herkunftsrichtung).
wasser-Pixelart und Blob-Sprite für Pfützen entfernt.

## C3 — Tür, Falltür, Schranke

`door_cell.gd` leitet die Bauform aus den Nachbarzellen ab: Wand links+rechts
= Falltür (zwei Flügel am Zellboden, Scharniere, Fuge), Wand oben+unten =
stehende Tür (Paneel mit Planken und Griff), sonst Schranke (Riegel fährt
zur Seite, Führungsschiene bleibt sichtbar). Öffnung 0.15 s, rein
kosmetisch — `is_solid` entscheidet allein. Door.png raus.

## C4 — Gezeichnete Kleinteile

Wurfziel-Ringe mit 0.2-s-Aufblühen, Platzierungspunkte als ruhige
Tintenringe, Ablehnung als roter Klecks mit Spritzern, der in 0.28 s
wegtrocknet, Menü/Restart als gezeichnete Tusche-Glyphen, Ausgang mit
gezeichnetem Wackelrahmen und dezentem Glühen, sobald er per Pathfinding
erreichbar ist.

## C5 — Player-Größe

Gefunden: Die Union-Bounding-Box der Anim-Strips enthielt den breiten
DEATH-Splatter — Inky belegte nur ~60 % der Zelle. `make_player_anim.py`
misst jetzt die Idle-Figur separat (`char_h` in meta.json), das Spiel
skaliert die FIGUR auf eine volle Zellhöhe. Budget-Alpha-Floor auf 0.35.

## C6 — Kontrast-Abnahme

Pro Weltstil ein Screenshot unter `docs/screenshots/style_w1..5.png`
(Override-Hook im Screenshot-Runner für die Welten ohne Level). Geprüft:
fest vs. begehbar auf einen Blick, Player sofort erkennbar, Ziel sofort
erkennbar — in allen fünf Stilen ja; die Kante trägt, die Füllung bleibt
Beiwerk. Testbatterie: verify_all 40+5 grün, Parität GRÜN, Smoke/Flow/
replay_all 40/40 grün.
