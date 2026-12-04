# Architektur

## Überblick

```
game/levels/*.level        Level-Manifest: Name, Typ, Räume mit Ideenzeile
game/levels/rooms/*.txt    Ein Raum als Text (Format: game/levels/LEGEND.md)
game/scripts/puzzle/
  puzzle_grid.gd           Zelle <-> Koordinate. Einzige Stelle, die rechnet.
  puzzle_level_data.gd     Parser: Raumdatei -> PuzzleLevelData (statisch)
  puzzle_state.gd          Dynamischer Raumzustand (Player, Echos, Budget, Tropfen)
  puzzle_rules.gd          DIE SPIELREGELN. Pure statische Funktionen, kein Node.
  level_manifest.gd        Parser: Manifest -> Raumliste
  level_catalog.gd         Levelliste, Reihenfolge, Unlock-Logik
  puzzle_level.gd          Level-Szene: Ablauf, Räume, Undo, Checkpoints, Sterne
  room_view.gd             Darstellung EINES Raums (Wände, Elemente, Objekte, Overlay)
  level_input.gd           Gesten, Vorschau, Ablehnungsgründe, Input-Puffer
  ink_gesture.gd           Reiner Gestenerkenner
  level_animator.gd        Ereignisliste -> Tweens, Raumwechsel, Effekte; Geschoss von Wurf und Rückflug (ShotFx)
  echo_sprite.gd           Ein Echo: echo_spawn, echo_dry (starr, grau), echo_dissolve; nass mit Tropfen
  level_hud.gd             Titel, Raum-Punkte, Buttons, Level-Ende
  wall_painter.gd, puddle_cell.gd, door_cell.gd, mech_cell.gd, world_theme.gd
                           Prozedurale Optik pro Welt (game/themes/world_*.tres)
game/data/notes.json       Alle Erklärkarten (ein Eintrag pro Mechanik oder Grundlage)
game/data/skins.json       Inkys Farben und ihre Sterne-Schwellen
game/scripts/ui/           Titel, Karte (world_map), Farben (skin_select),
                           Notizen (notes_panel, note_card), Einstellungen
game/scripts/universally/  Autoloads GameState, Ink, SceneFade, SoundBank;
                           dazu Notes und Skins (statisch)
tools/solver/              Python-Spiegel der Regeln, Prüfwerkzeuge
tools/dev/                 Godot-Testrunner
game/_parked/              Alles Alte, per .gdignore für Godot unsichtbar
```

## Wie ein Level läuft

1. Die Auswahl setzt `PuzzleLevelScene.next_level_path` (ein `.level`-Manifest;
   eine einzelne Raumdatei gilt als Level mit einem Raum) und wechselt zu
   `scenes/puzzle/puzzle_level.tscn`.
2. `_ready` lädt das Manifest und alle Raumdateien und baut **alle Räume
   nebeneinander** als `RoomView` in einen Container `world`. Abstand:
   Bildschirmbreite + 96 px. Die „Kamera“ ist die Verschiebung von `world`.
   Dadurch sind Raum-lokale Koordinaten exakt Bildschirmkoordinaten, sobald
   die Kamera auf dem Raum steht — Eingabe und Tests rechnen nichts um.
3. `data`, `grid`, `state` der Szene zeigen immer auf den aktuellen Raum.
4. `GameState.get_run` liefert den Checkpoint: Das Level öffnet im höchsten
   erreichten Raum.

### Eine Aktion

```
Touch -> LevelInput (Geste deuten, Grund prüfen)
      -> PuzzleLevelScene.act_walk / act_throw / act_suck
           Schnappschuss auf den Undo-Stapel
           PuzzleRules.apply_* verändert den Zustand SOFORT, liefert Ereignisse
      -> LevelAnimator.play(Ereignisse)   (rein kosmetisch, abbrechbar)
      -> _finish_action: Raum geschafft? sonst vorgemerkte Eingabe ausführen
```

- **Undo** ist ein Stapel von `PuzzleState`-Klonen, einer pro Eingabe. Reset
  und Tod leeren ihn nicht. `peak` gehört zum Zustand, daher beeinflusst Undo
  keine Sterne.
- **Input-Puffer:** Ist die Szene beschäftigt, merkt `LevelInput` die
  Rohdaten der Geste vor (höchstens eine) und ruft `anim.hurry()`. Gedeutet
  wird sie erst beim Ausführen gegen den dann gültigen Zustand.
- **Abbruch:** `LevelAnimator.cancel()` erhöht `run_id`, beendet alle Tweens
  und räumt Effekte weg. Jede Coroutine prüft `run_id` nach jedem `await`.

### Raum geschafft

`_room_won` schreibt die Sterne des Durchgangs fort (`run_thrifty`,
`run_drop`, `run_secret`), speichert den Checkpoint (`GameState.save_run`) und
ruft `LevelAnimator.room_transition`. Im letzten Raum folgt `_finish_level`:
`GameState.complete_level` und das Level-Ende im HUD.

## Der Regel-Kern (das Wichtigste)

`puzzle_rules.gd` enthält alle Mechanik als pure Funktionen über
`(PuzzleLevelData, PuzzleState)`: `apply_move`, `apply_climb`, `apply_throw`,
`apply_suck`, `throw_outcome`, `can_suck`, `settle`, `line_of_sight`,
`pathfind`, `valid_throw_targets`.

Jede `apply_*`-Funktion mutiert den Zustand und gibt eine **Ereignisliste**
zurück (`step`, `fall`, `throw`, `echo_fall`, `statue`, `fill`, `suck`,
`drop`, `death`, `win` …). Leere Liste = ungültige Aktion, Zustand
unverändert. Das `win`-Ereignis trägt `secret: true`, wenn der Raum über `X`
verlassen wurde.

**Der Python-Solver (`tools/solver/solver.py`) spiegelt dieses Modul 1:1.**
Wer eine Regel ändert:

1. `puzzle_rules.gd` UND `solver.py` ändern.
2. Paritätscheck:
   `godot --headless --path game --script res://../tools/dev/parity_dump.gd`,
   dann `python tools/solver/parity_check.py` — muss GRÜN sein.
3. `python tools/solver/verify_all.py` und `python tools/solver/test_extras.py`.
4. `python tools/solver/export_solutions.py`, dann `tools/dev/replay_all.gd`
   und `tools/dev/playthrough_all.gd` — die Solver-Lösungen müssen in den
   Regeln und in der Szene gewinnen.

## Räume bauen

Baupläne liegen unter `game/levels/plans/w<Welt>.txt` (ein Level pro
`==`-Block, ein Raum pro `--`-Block mit Ideenzeile, `@`-Zeile für die Header).
`python tools/solver/mkrooms.py <bauplan>` schreibt daraus Manifeste und
Raumdateien. Danach `room_lab.py --trace` für einzelne Räume,
`check_rooms.py --partial` für die unfertige Welt, `make_levels_md.py` für
`docs/LEVELS.md`. Die Baupläne sind die Quelle; Raumdateien nicht von Hand
ändern. `tools/dev/plan_edit.py <bauplan> <patch>` ersetzt einzelne
Raumblöcke anhand ihrer Ideenzeile; `tools/dev/shape_check.py` prüft danach
die Formregeln, bevor der Solver läuft.

### Solver: Ziele

Ein gewonnener Zustand ist immer terminal. Welche Siege als Lösung zählen,
bestimmt ein Ziel-Prädikat:

| Ziel | Bedeutung | Ergebnisfelder |
|---|---|---|
| `goal_main` | Raum über `E` beendet | `par_solver`, `shortest`, `min_solutions`, Metriken |
| `goal_drop` | über `E` beendet UND Tropfen | `drop_reachable`, `drop_par`, `drop_len`, `drop_extra` |
| `goal_secret` | über `X` beendet | `secret_reachable`, `secret_par`, `secret_len` |

`drop_extra` ist wahr, wenn der Tropfen ein Echo mehr kostet (`drop_par > par`)
oder mindestens 2 Aktionen mehr (`drop_len >= shortest + 2` bei Budget par).

## Eine neue Mechanik ergänzen (Kochrezept)

1. Zeichen in `LEGEND.md` definieren, Parser (`puzzle_level_data.gd` und
   `solver.py::parse`) erweitern.
2. Regeln an den zentralen Stellen einbauen — meist `is_solid`,
   `is_lethal_for_player`, `throw_outcome`, `drop_object`, `settle` — in
   beiden Implementierungen.
3. Rendering: ein Zweig in `RoomView._build_elements` bzw. `MechCell`
   (Papier-und-Tusche-Look: eine Grundfarbe, Akzentblau, Gefahrenrot).
4. Eigene Ereignisse: Typ definieren, in `LevelAnimator.play` einen Zweig
   ergänzen, in `SoundBank.EVENT_SLOTS` einen Slot zuordnen.
5. Paritätslevel unter `tools/solver/parity/`, Negativtest, und mindestens
   ein Raum, der NUR die neue Mechanik zeigt (isoliert einführen).

## Karte, Erklärkarten, Farben

- **Karte** (`world_map.gd`, eine Szene): `MapCanvas` zeichnet die Levelkarte
  einer Welt (Pfad, Knoten, Sterne, Wegrand) in einem `ScrollContainer`,
  `OverviewCanvas` die Weltkarte. Inky ist ein `AnimatedSprite2D`
  (`InkySprite.build`) in der gewählten Farbe. Das Level-Ende übergibt
  `WorldMap.pending_result = {"id", "before"}`; die Karte lässt dann die
  neuen Sterne anfliegen und Inky weitergehen. Freischaltung:
  `LevelCatalog.is_unlocked` (Hauptpfad linear, Bonus über den geheimen
  Ausgang) und `world_unlocked` (nach dem Abschlusslevel der vorigen Welt).
- **Erklärkarten:** Texte in `data/notes.json`, Zugriff über `Notes`. Ein
  Raum nennt seine Karten im Header `note:`. `PuzzleLevelScene._introduce_room`
  zeigt sie beim ersten Betreten (gemerkt in `GameState.notes`),
  `LevelHud` hält Karte, Fragezeichen-Knopf und Pausemenü.
- **Farben:** `Skins` liest `data/skins.json` und liefert pro Farbe ein
  `ShaderMaterial` (`shaders/ink_tint.gdshader`). Inky und alle nasse Tinte
  (Geschoss, wachsendes, nasses und zerfließendes Echo) hängen es an. Das
  trockene Echo (`echo_dry`) ist grau und hat kein Material; nur die Bilder,
  in denen es trocknet oder wieder nass wird, mischen über `tint`.
  Ein Skin darf `anim_dir` tragen (eigene Sprite-Strips): dann ist es eine
  andere Form, ohne Codeänderung.

## Autoloads

- `GameState`: Savefile Version 2 (`user://progress.save`, JSON). Pro Level
  die drei Sterne einzeln, der höchste erreichte Raum und der Zwischenstand
  des Durchgangs; dazu Funde (geheimer Ausgang pro Welt) und Einstellungen.
  Andere Versionen und kaputte Dateien werden verworfen, nicht migriert.
- `Ink`: schmaler Signal-Hub (`changed(spent, budget)`) für Player-Visual und
  die Tropfenreihe in der Kopfzeile (die Mini-Inkbar unter Inky ist seit Lauf C
  weg). Keine Spiellogik.
- `SceneFade`: 0,1 s Tinten-Blende bei Szenenwechseln.
- `SoundBank`: benannte Ton-Slots und Haptik, siehe `SOUND_SLOTS.md`.

## Performance-Modell

Kein `_process`, keine Physik, keine Allokationen pro Frame. Alles ist
ereignisgetrieben: Overlays zeichnen nur nach Zustandsänderungen neu,
Animationen sind Tweens. Der teuerste Aufruf ist `valid_throw_targets`
(~140 Fallsimulationen) und läuft nur nach Aktionen. Alle Räume eines Levels
sind gebaut, aber statisch; nur der aktuelle wird synchronisiert.

## Tests (alle headless-fähig)

| Runner | Prüft |
|---|---|
| `tools/dev/smoke_test.gd` | Regeln, Tropfen, geheimer Ausgang, Savefile v2 |
| `tools/dev/room_flow_test.gd` | Testlevel mit 3 Räumen nur über Touch-Ereignisse: Übergänge, Checkpoint, Puffer, Undo, Reset, Tod, Tropfen, `X`, Sterne. Mit Fenster: Screenshots |
| `tools/dev/gesture_test.gd` | Gesten in drei Seitenverhältnissen, Zustand nach jeder Aktion |
| `tools/dev/flow_test.gd` | Über Touch bei 16:9, 20:9, 21:9: Titel (Animation läuft durch, Tap überspringt, zweiter Besuch, Schriftzug und Knöpfe frei von Tinte), Weltkarte, Levelkarte, Inky läuft, Erklärkarte, Pause, Notizen, Level-Ende, Rückkehr mit Sternen, Farben, Einstellungen, Abschlussmoment und Wechsel in Welt 2; Buttons halten Randabstand. Mit Fenster: Screenshots |
| `tools/dev/title_shot.gd` | Mit Fenster: Standbilder der Titelanimation, Endzustand in drei Formaten, Vergleich mit dem Referenzbild, Bildzeit-Messung |
| `tools/dev/bake_title.py`, `make_title_inky.py` | Backen die Karten des Titels (Masken, Abstandsfeld, Rauschen, Schein) und Inkys große Strips |
| `tools/dev/skin_check.gd` | Kontrast jeder Farbe (voll, blass, nass, graues Echo) auf den drei Welt-Hintergründen (nur mit Fenster) |
| `tools/dev/echo_anim_test.gd` | Wurf, Echo, Zurückholen über Touch: stehendes Echo ist `echo_dry` (kein Material, Modulate Weiß, kein Tween, 60 Frames starr, Fußlinie und Maßstab wie Inky), Abwurfpunkt rechts und gespiegelt, nie zwei Kugeln, verlorener Wurf hinterlässt nichts, nasses Echo und Trocknen, Undo/Neustart, Skin-Farbe, vorgemerkte Eingabe nicht später als früher |
| `tools/dev/echo_timing.gd` | Misst in ms ab Loslassen: bis zur nächsten Eingabe (frei, gedrängt) und bis das Bild steht, für Wurf und Zurückholen |
| `tools/dev/echo_shot.gd` | Mit Fenster: Bildfolgen nach `docs/screenshots/wurf_echo/` |
| `tools/dev/playthrough_all.gd` | JEDES Level in der echten Szene über Touch-Ereignisse: Hauptlösung, Tropfen-Lösung, geheimer Ausgang; Zustand nach jeder Aktion, Übergänge, Checkpoints, Sterne |
| `tools/dev/replay_all.gd` | Solver-Lösungen jedes Raums (Haupt, Tropfen, geheim) gewinnen in den Spielregeln mit peak == par |
| `tools/dev/parity_dump.gd` + `tools/solver/parity_check.py` | Godot-Regeln == Python-Solver, 19 Level × 80 LCG-Aktionen |
| `tools/solver/verify_all.py` | Regeln pro Raum für alle Räume, Testräume und Negativfälle |
| `tools/solver/check_rooms.py` | Regeln über Level und Welten: Raumzahl, Tropfen, geheimer Ausgang, Duplikate, Ideenzeilen, slack, Mechanik-Vielfalt, isolierte Einführung, Kurve |
| `tools/solver/room_lab.py` | Werkbank: Kennzahlen, Lösungswege und ähnlichster Raum für einzelne Räume |
| `tools/solver/test_extras.py` | Tropfen und geheimer Ausgang, positiv und negativ |
| `tools/dev/story_test.gd` | 39 Fetzen mit Text an der richtigen Stelle im Reiter „Geschichte“; vier Bildfolgen starten zum richtigen Zeitpunkt, sind überspringbar und wieder abspielbar |
| `tools/dev/drop_lab.py <raum>…` | Wo ein verdienter Tropfen liegen kann (probiert jede leere Zelle) |
| `tools/dev/set_drop.py <raum> x,y` | Setzt den Tropfen eines Levels im Bauplan |
| `tools/dev/contact_sheets.gd -- <marke>` | Kontaktbögen aller 123 Räume (nur mit Fenster) |
| `tools/dev/element_sheet.gd` | Die Element-Räume im Stil jeder Welt (nur mit Fenster) |
| `tools/dev/climb_shot.gd` | Bildstreifen der Kletter-Animation (nur mit Fenster) |
| `tools/dev/shape_check.py [welt]` | Nur die Formregeln (Duplikate, Silhouetten), ohne Solver, in Sekunden |
| `tools/dev/room_shot.gd -- <level>…` | Bildschirmfoto des ersten Raums eines Levels (nur mit Fenster) |

Godot: `C:\Users\07080\Godot\current\Godot_v4.6.1-stable_win64.exe`. Nach
neuen `class_name`-Scripts einmal `--headless --path game --import` laufen
lassen.

## Runde 5: was dazugekommen ist

- **`Story`** (`scripts/universally/story.gd`) liest `data/story.json`:
  Fetzen-Texte, ihre Zuordnung zu Leveln, die Bildfolgen. Ein Fetzen ist
  gefunden, wenn der dritte Stern des Levels verdient ist.
- **`StorySequence`** (`scripts/ui/story_sequence.gd`, Szene
  `scenes/ui/story_sequence.tscn`): Bildfolge als eigene Szene (`pending`,
  `next_scene`) oder als Overlay (`StorySequence.play`). Fehlende Bilder
  werden als Platzhalter mit Beschreibung gezeichnet.
- **`NotesPanel`** hat zwei Reiter: Karten und Geschichte (`TornPage`).
- **`ElementRun`** (`scripts/puzzle/element_run.gd`) zeichnet Leiter, Sand,
  Dornen und Papier je Lauf als ein Objekt. `MechCell` zeichnet Presse,
  Kaffeefleck, Lampe und Waage; `RoomView` den Abgrund, den Fetzen, Block,
  Brocken und den Helm-Fleck. Echos zeichnet `EchoSprite` aus den Strips
  (kein Sockel mehr).
- **Kamera:** `RoomView.zoom` (aus `fit_zoom`), `PuzzleLevelScene.apply_camera`,
  `to_field` und `to_screen`. Der Raum-Container wird um die Bildschirmmitte
  skaliert; `grid` rechnet weiter in unvergrößerten Feldkoordinaten. Tests
  tippen über `scene.cell_screen(cell)`.
- **Raumregeln:** `PuzzleLevelScene.rule_notes` und `rule_labels` leiten aus
  `radius`, `wind` und `wet_forever` Karte und HUD-Zeile ab.
- **Solver:** `placement_sets` und das verschärfte `drop_extra`
  (`drop_why`). `check_rooms` hat die Regeln A1 bis A5 für Abschluss- und
  Bonuslevel; G3 ist entfallen.
