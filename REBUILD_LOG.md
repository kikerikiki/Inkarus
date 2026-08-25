# Rebuild-Log: Inkarus → Mobile-Puzzle-Prototyp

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
