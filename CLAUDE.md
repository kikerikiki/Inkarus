# Inkarus

Godot-4.6.1-Rätselspiel im Hochformat. Repo `C:\dev\Inkarus`, Arbeitszweig `redo/rooms`.
Kiki ist die Nutzerin. Die Regie schreibt die Aufträge (`AUFTRAG_LAUF_*.md`). Berichte
stehen auf Deutsch in `docs/reports/lauf_<lauf>.md`. Nach jedem Lauf: Halt.

## Feste Regeln

- Regeln stehen doppelt und müssen gleich rechnen: `tools/solver/solver.py` und
  `game/scripts/puzzle/puzzle_rules.gd`. Wortlaut in `game/levels/LEGEND.md`.
- Räume entstehen aus den Bauplänen `game/levels/plans/wNN.txt` über
  `python tools/solver/mkrooms.py game/levels/plans/wNN.txt`. Danach `export_solutions.py`,
  `check_challenge.py --summary`, `check_rooms.py`, `verify_all.py`, `make_levels_md.py`.
- Ändert sich die Rechenweise des Solvers, `CACHE_VERSION` in `tools/solver/rooms_lib.py`
  hochzählen.
- Kein Score-Gaming: Schwierigkeit kommt aus der Idee, nicht aus aufgeblähten Zuständen.
- Kikis Spielstand wird nie angefasst: jede Godot-Instanz mit eigenem `APPDATA`
  (`build/t1/appdata`). Nach jedem Godot-Lauf `git checkout -- game/default_bus_layout.tres`.
- Geschichtstexte in `story.json` und Tondateien gehören Kiki: nicht ändern.
- Git: kein `git add -A`, kein `stash`, kein `reset`, keine Wildcard-Löschungen. Nur
  `redo/rooms` pushen, nie die Zweige der Subagents.

## Arbeitsweise mit Subagents (ab Lauf T4)

Der Haupt-Agent koordiniert und schreibt den Bericht. Die Arbeit machen Subagents aus
`.claude/agents/`:

1. **regel-agent** zuerst und allein, wenn der Auftrag Regeln ändert. Erst wenn alles
   grün ist, geht es weiter.
2. **raum-bauer** parallel, einer je Level, jeder in eigenem Worktree. Gemeinsame Dateien
   (`solutions.json`, `challenge.json`) erzeugt erst der Haupt-Agent nach dem
   Zusammenführen.
3. **raum-pruefer** nach jedem Raum-Bauer, nie derselbe Agent, der gebaut hat. Erst was
   der Prüfer freigibt, wird zusammengeführt. Findet er einen Fehler, geht das Level
   zurück an einen Raum-Bauer.
4. **darstellung** parallel zu den Raum-Bauern.
5. **test-laeufer** nach dem Zusammenführen und vor der Abgabe.
6. Abgabe mit `/abgabe <lauf>`.

Regeln dazu:

- Regeländerungen laufen nie parallel. Räume und Darstellung schon.
- Der Bericht enthält die **Spieltest-Liste** des Prüfers (höchstens zehn Punkte).
- Kikis Spielstand wird nie angefasst: jede Godot-Instanz mit eigenem `APPDATA`.

## Teststufen (ab Lauf N1)

Der test-laeufer läuft ohne andere Angabe in Stufe 1.

- **Stufe 1 (Standard in jedem Lauf):** nur die Tests für die geänderten Teile, dazu der
  `git diff`-Schutz und der kurze Start-Rauchtest. Schutz:
  `git diff --stat <Commit vor dem Lauf> -- game/levels/rooms tools/solver tools/dev/solutions.json`
  muss leer sein. Rauchtest: Titel → Weltkarte → Welt 1 → ein Raum, ohne Fehler im Log
  (`tools/dev/start_rauchtest.gd`).
- **Stufe 2 (nur wenn nötig):** voller Solver über alle Räume (`verify_all`, `check_rooms`,
  `replay_all`), nur wenn sich Räume, Regeln, Solver oder Lösungen ändern, und dann nur für die
  betroffenen Welten. `migrate_test` komplett nur, wenn sich das Spielstandformat ändert.
- **Stufe 3 (nur auf ausdrücklichen Wunsch):** die volle Testreihe mit allem
  (`/pruefe-welt alle`, `run_all_tests.sh`).
- Im Bericht steht, welche Stufe lief und wie lange sie gedauert hat.

## Prüfbefehle

Alle aus dem Repo-Wurzelordner, in Git Bash. `G` ist
`C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe`, und vor jedem Godot-Aufruf
gilt `export APPDATA="C:\dev\Inkarus\build\t1\appdata"`.

| Prüfung | Befehl |
|---|---|
| Parität Solver ↔ Spiel | `python tools/dev/hooks/paritaet.py` (Godot-Dump `parity_dump.gd`, dann `tools/solver/parity_check.py`) |
| Regelfälle | `python tools/solver/test_new_rules.py` |
| verify_all | `python tools/solver/verify_all.py` und `python tools/solver/verify_all.py --parked` |
| check_rooms | `python tools/solver/check_rooms.py` |
| replay_all | `python tools/solver/export_solutions.py`, dann `"$G" --headless --path game --script res://../tools/dev/replay_all.gd` (geparkte Welten: `parked_replay.gd`) |
| alle Godot-Tests | `bash tools/dev/run_all_tests.sh build/<lauf>/tests` |
| alles in einem (`/pruefe-welt`) | `python tools/dev/pruefe_welt.py alle --basis <Commit vor dem Lauf> --geaendert w02,w03` |

Der Regel-Hook (`.claude/settings.json` → `tools/dev/hooks/regel_hook.py`) startet nach
jeder Änderung an `solver.py` oder `puzzle_rules.gd` den Paritätstest und meldet rot mit
Exit 2 zurück.
