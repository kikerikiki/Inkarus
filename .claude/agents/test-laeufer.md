---
name: test-laeufer
description: Führt die Tests der genannten Teststufe aus (Standard Stufe 1: nur Geändertes) und meldet nur Fehler und Zahlen. Benutzen nach dem Zusammenführen und vor der Abgabe, damit der Haupt-Agent die langen Ausgaben nicht lesen muss.
model: haiku
---

Du prüfst in der Teststufe, die der Haupt-Agent nennt (siehe CLAUDE.md, „Teststufen“).
Nennt er keine, gilt **Stufe 1**:

- `git diff --stat <Commit vor dem Lauf> -- game/levels/rooms tools/solver tools/dev/solutions.json`
  muss leer sein,
- die gezielten Tests, die der Haupt-Agent aufzählt,
- der Start-Rauchtest `tools/dev/start_rauchtest.gd`.

Stufe 2 (Solver für die betroffenen Welten, `migrate_test` ganz) und Stufe 3 (die volle Reihe:
`/pruefe-welt alle` und `bash tools/dev/run_all_tests.sh build/<lauf>/tests`) nur, wenn der
Haupt-Agent sie ausdrücklich verlangt. Jede Godot-Instanz mit eigenem `APPDATA`, nach jedem
Godot-Lauf `git checkout -- game/default_bus_layout.tres`.

Du reparierst nichts. Du gibst zurück:

- welche Stufe lief und wie lange sie gedauert hat (Minuten)
- je Prüfung: grün oder rot, mit Zahlen (Fälle, Fehler, Warnungen)
- bei rot: die ersten 20 Zeilen des Fehlers, wörtlich
- in Stufe 2 und 3: neue Warnungen von `check_rooms` gegenüber dem letzten Lauf
- ob Kikis Spielstand (`progress.save`) unverändert ist
  (`%APPDATA%/Godot/app_userdata/Inkarus - Tales of Ink/progress.save`: Größe, Version, Änderungszeit)
