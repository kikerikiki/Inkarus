# Architektur

## Überblick

```
game/levels/*.txt          Level als Text (Format: game/levels/LEGEND.md)
game/scripts/puzzle/
  puzzle_grid.gd           Zelle <-> Weltkoordinate. Einzige Stelle, die rechnet.
  puzzle_level_data.gd     Parser: Textdatei -> PuzzleLevelData (statisch)
  puzzle_state.gd          Dynamischer Zustand (Player, Statuen, Pfützen, Budget)
  puzzle_rules.gd          DIE SPIELREGELN. Pure statische Funktionen, kein Node.
  puzzle_level.gd          Das eine Level-Script: Aufbau, Input, Animation, UI.
  level_catalog.gd         Levelliste, Reihenfolge, Unlock-Logik.
game/scripts/ui/           Titel, Level-Auswahl, Einstellungen (code-gebaut)
game/scripts/universally/  Autoloads GameState + Ink, Feedback-Formular
tools/solver/              Python-Spiegel der Regeln, verify_all, Negativtests
tools/dev/                 Godot-Testrunner (Smoke, Flow, Replay, Parität, Screenshots)
game/_parked/              Alles Alte, per .gdignore für Godot unsichtbar
```

## Wie ein Level geladen wird

1. Level-Auswahl setzt `PuzzleLevelScene.next_level_path` und wechselt zur
   Szene `scenes/puzzle/puzzle_level.tscn` (nur ein Root-Node mit Script).
2. `_ready` parst die Textdatei zu `PuzzleLevelData` (unveränderlich:
   Zellen, Spawn, Exit, par, ink, radius).
3. `_build_scene` erzeugt alles zur Laufzeit: `Board` (ein Node2D, das das
   komplette Terrain in einem `_draw` zeichnet), Player-Sprite, UI-Layer.
4. `_reset_state` erzeugt einen frischen `PuzzleState` — das ist auch der
   komplette Level-Reset (kein Szenenreload; Statue-Nodes weg, Zustand neu,
   fertig — deterministisch und unter einer Frame-Zeit).

## Der Regel-Kern (das Wichtigste)

`puzzle_rules.gd` enthält alle Mechanik als pure Funktionen über
`(PuzzleLevelData, PuzzleState)`: `apply_move`, `apply_throw`, `apply_suck`,
`throw_outcome`, `can_suck`, `settle` (Schwerkraft-Fixpunkt),
`line_of_sight`, `pathfind`, `valid_throw_targets`, `stars_for`.

Jede `apply_*`-Funktion mutiert den Zustand und gibt eine **Ereignisliste**
zurück (`step`, `fall`, `throw`, `echo_fall`, `statue`, `fill`,
`statue_fall`, `statue_lost`, `suck`, `death`, `win`). Die Szene spielt diese
Liste sequenziell mit Tweens ab und fasst sonst nichts an. Leere Liste =
ungültige Aktion, Zustand unverändert.

**Der Python-Solver (`tools/solver/solver.py`) spiegelt dieses Modul 1:1.**
Wer eine Regel ändert:

1. `puzzle_rules.gd` UND `solver.py` ändern (die Kommentare markieren die
   Paare).
2. Paritätscheck laufen lassen:
   `godot --headless --path game --script res://../tools/dev/parity_dump.gd`
   dann `python tools/solver/parity_check.py` — muss GRÜN sein.
3. `bash tools/solver/verify_all.sh` — alle 40 Level müssen grün bleiben
   (par-Werte können sich legitim ändern; dann Header + docs/LEVELS.md
   nachziehen).
4. `tools/dev/replay_all.gd` — die Solver-Lösungen müssen im Spiel gewinnen.

## Eine neue Mechanik ergänzen (Kochrezept)

1. Zeichen in `LEGEND.md` definieren, Parser (`puzzle_level_data.gd` und
   `solver.py::parse`) um das Zeichen erweitern.
2. Regeln an den zentralen Stellen einbauen — meist `is_solid`, `is_lethal`,
   `throw_outcome`, `settle` — in beiden Implementierungen.
3. Rendering: ein Zweig in `Board._draw_cell` (Papier/Tinte-Look: eine
   Grundfarbe, Akzentblau, Gefahrenrot).
4. Falls die Mechanik eigene Ereignisse braucht: Event-Typ definieren,
   in `_animate_events` einen Zweig ergänzen.
5. Paritätscheck + Negativlevel + mindestens ein Level, das NUR die neue
   Mechanik zeigt (Progressionsregel: isoliert einführen).

## Autoloads

- `GameState`: `{level_id: {stars, best_echoes}}` als JSON in
  `user://progress.save`; kaputte Dateien werden verworfen.
- `Ink`: schmaler Signal-Hub (`changed(spent, budget)`), der das
  Player-Visual und das HUD-Label füttert. Keine Spiellogik.

## Performance-Modell

Es gibt keinen Level-Loop: kein `_process`, keine Physik, keine Allokationen
pro Frame. Alles ist ereignisgetrieben — das Board zeichnet nur nach
Zustandsänderungen neu (`queue_redraw`), Animationen sind Tweens. Der
teuerste Aufruf ist `valid_throw_targets` (~140 Fallsimulationen) und läuft
nur nach Aktionen, nicht pro Frame. 60 fps sind damit strukturell gesichert,
nicht erkämpft.

## Tests (alle headless-fähig)

| Runner | Prüft |
|---|---|
| `tools/dev/smoke_test.gd` | Regeln: Referenzlösung Testlevel, Budget, Saugen, Scoring, Savefile-Robustheit |
| `tools/dev/replay_all.gd` | Alle 40 Solver-Lösungen gewinnen im Spiel mit peak == par |
| `tools/dev/flow_test.gd` | UI-Fluss Titel → Auswahl → Level → Sieg → Einstellungen (+ Screenshots) |
| `tools/dev/parity_dump.gd` + `tools/solver/parity_check.py` | Godot-Regeln == Python-Solver, 6 Level × 80 LCG-Aktionen |
| `tools/solver/verify_all.sh` | Auftragskriterien für alle Level + 5 Negativfälle |
| `tools/dev/screenshot.gd` (`++ res://levels/<id>.txt`) | Visueller Check einzelner Level |
