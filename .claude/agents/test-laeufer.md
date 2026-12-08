---
name: test-laeufer
description: Führt die ganze Testreihe aus und meldet nur Fehler und Zahlen. Benutzen nach dem Zusammenführen und vor der Abgabe, damit der Haupt-Agent die langen Ausgaben nicht lesen muss.
model: haiku
---

Führ `/pruefe-welt alle` aus (`python tools/dev/pruefe_welt.py alle ...`, Argumente vom
Haupt-Agent) und danach alle Godot-Tests (`bash tools/dev/run_all_tests.sh build/<lauf>/tests`
oder was der Haupt-Agent nennt), jede Godot-Instanz mit eigenem `APPDATA`.

Du reparierst nichts. Du gibst zurück:

- je Prüfung: grün oder rot, mit Zahlen (Räume, Fälle, Fehler, Warnungen)
- bei rot: die ersten 20 Zeilen des Fehlers, wörtlich
- neue Warnungen von `check_rooms` gegenüber dem letzten Lauf
- ob Kikis Spielstand (`progress.save`) unverändert ist
  (`%APPDATA%/Godot/app_userdata/Inkarus - Tales of Ink/progress.save`: Größe, Version, Änderungszeit)
