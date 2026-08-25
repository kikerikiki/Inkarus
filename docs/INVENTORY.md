# Inventur (Stand: Phase 0, vor dem Umbau)

Godot 4.6 Projekt unter `game/`, Renderer `mobile` (project.godot sagt zusätzlich
`Forward Plus` als Feature-Tag — der tatsächliche Renderer ist `mobile`), 1280x720
Landscape, stretch aspect `expand`. 135 GDScript-Dateien, 118 Szenen (ohne Addons).

## Autoloads

| Name | Script | Rolle |
|---|---|---|
| `GameState` | `scripts/universally/game_state.gd` | Fortschritt (unlocked/trophies/best_time) als JSON in `user://progress.save` |
| `Ink` | `scripts/universally/ink_manager.gd` | Tinte = Health + Ressource. `spend()`, `damage()`, Game-Over-Logik inkl. HUD/GameOverUI-Referenzen |
| `Achievements` | `scripts/achievements/achievements.gd` | 5 Definitionen, getriggert über `Stats.stat_changed` |
| `Stats` | `scripts/universally/stats.gd` | Zählwerk (`echo_spawned`, `jumps`, `trophies_total`) in `user://stats.save` |

## Kern-Gameplay

- `scripts/player/player.gd` (397 Zeilen): CharacterBody2D-Platformer mit Gravity,
  Doppelsprung, Leiter-Klettern, Rift/Wind/Sand/Kaffee/Slippery/TapeStrip-Sonderfällen,
  Kamera-Zoom-Intro, Echo-Spawn per Taste E (`spawn_echo`), Quick-Restart per R
  (`reload_current_scene`). Verlassen des Bildschirms → `Ink.damage(99999.0)`.
- `scripts/player/echo.gd`: RigidBody2D, nass → trocknet nach `dry_time`, wird durch
  `statue.tscn` ersetzt. Kennt Wind, Sand, Sticky (Kaffee). `dissolve()` mit Shader.
- `scripts/player/statue.gd`: RigidBody2D, gefroren (kinematic), begehbar, triggert
  Druckplatten. `half_echo.gd`/`half_statue.tscn`: Variante mit halber Größe.
- `scripts/universally/level.gd` und `level_manager.gd`: zwei parallele Level-Basen.
  `LevelManager` hat `ink_used`/`echoes_spawned`, die **nie hochgezählt werden** (Bug #1
  aus dem Auftrag, bestätigt: kein Schreibzugriff im ganzen Repo).
- `scripts/universally/level_rules.gd` (`LevelRules` Resource): Trophäen primär nach
  Zeit (`time_3`/`time_2`), Ink/Echo-Limits greifen wegen Bug #1 nie.
  70 `.tres` unter `game/rules/` (46 Level + 24 `_test`-Varianten).
- `scripts/universally/exit_door.gd`: Area2D, öffnet `LevelEndUI` mit Zeit/Ink/Echos.
- `scripts/level/`: 61 Scripts, eins pro Level bzw. Testlevel, größtenteils
  Kopien voneinander (Bug #2).

## Quirks (Welt-Mechaniken)

- Welt 1: pressure_plate, moveable_blocks/scribble, puddle_area (Wasser: Player rutscht +
  Ink-DoT, Echos lösen sich auf), eraser, ink_drop/ink_eater/ink_container, ladder,
  red_light_trap, rift, sticky_note, bridge.
- Welt 2: wind_area, sand_area, boulder, scale_platform/weight_scale_system, spikes,
  paper_roll_plattform, torch, EyeOfRah_light_trap.
- Welt 3: coffee_stain (sticky: Echos kleben an Wänden), desk_lamp, headline_belt,
  hidden_platform, newspaper_floor, printing_press, redacted_platform, thin_paper,
  flattened_echo.
- Welt 4: forbidden_zone, gear(+missing_tooth), grid_snap_point, hydraulic_piston,
  magnetic_field.
- Welt 5: cardboard_enemy/platform, ink_absorber, tape_srip (sic), wobble_waage, pivot.

## UI / Menüs

- `title_screen`, `world_select` + `world_card`, pro Welt eine Level-Select-Szene
  (`level_select_base.gd` ist fast leer, nur Back-Button).
- `hud.gd`: InkBar + Echo-Zähler, MobileOverlay mit `virtual_joystick`-Addon,
  Spawn-Button, Restart-Button; Layout via `mobile_layout.gd` + `user://mobile_layout.cfg`.
- `level_end_ui.gd`: Trophäen **erneut zeitbasiert hart codiert** (ignoriert die
  LevelRules-Resource komplett), speichert über `GameState.complete_level`.
- `game_over_ui.gd` + Szene: Game-Over-Screen bei Tinte 0.
- `feedback_menu.gd`: Playtest-Formular, schreibt `res://<name>_Feedback.txt` (Kikis Tool).
- `settings_menu.gd`: Key-Rebinding + Mobile-Layout-Editor.
- `achievement_menu/_item/_popup`.

## Addons

| Addon | Status | Verwendung im Spiel |
|---|---|---|
| `virtual_joystick` | aktiviert | HUD-MobileOverlay — **fliegt in Phase 2** |
| `Todo_Manager` | aktiviert | Editor-only |
| `coldrock-theme` | aktiviert | Fonts (`clean.ttf` als Projekt-Font), Theme-Klassen |
| `coldrock-toolbox` | aktiviert | `G.gd` (`G.is_editor_context` wird von `stats.gd` benutzt), Übersetzungen in project.godot |
| `coldrock-api3` / `coldrock-race` | nicht aktiviert | toter Code (Online-Lobby/Race) |

## Assets

- `game/textures/`: Player-Spritesheets (IDLE/RUN/JUMP/FALL/LAND/DEATH/FLIP),
  `inky_dry.png` (Statue), Tilesets (Linien-/Papier-Look), Backgrounds (Notizbuch,
  Schreibtisch u. a.), UI, Achievements. Eine `.aseprite`-Quelldatei.
- `game/shaders/`: echo_dissolve, puddle_area, rift, headline_belt, redacted_platform,
  red_light_trap.
- `assets/` (Repo-Root): leer bis auf Platzhalterdatei — fliegt.
- `backup_tiles/`: 46 alte Levelszenen-Kopien — fliegt.
- 4 `.tmp`-Dateien eingecheckt — fliegen.

## Sonstige Befunde

- `game/export_presets.cfg` ist eingecheckt (Windows-Preset), wird ignoriert.
- `[dotnet] assembly_name = "Echo Knight Prototype"` — Arbeitstitel, wird korrigiert.
- Hauptszene (`run/main_scene`) ist per UID der Title Screen.
- `project.godot` Input-Actions: move_left/right/up/down, jump, spawn_echo, quick_restart.
- Physik-Layer 1-12 benannt (world, player, pressureplate, echostatue, ...).

## Toolchain auf dieser Maschine

- Godot 4.6.1 stable win64: `C:\Users\07080\Godot\current\Godot_v4.6.1-stable_win64.exe`,
  Export-Templates 4.6.1 installiert (kein Android-SDK geprüft, siehe Phase 7).
- Python 3.14.3 (`python`) — wird für den Solver genutzt.
