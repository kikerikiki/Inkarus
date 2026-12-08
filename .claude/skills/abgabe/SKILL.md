---
name: abgabe
description: Baut die Abgabe eines Laufs für die Regie immer gleich. Aufruf /abgabe t4.
---

Argument: Name des Laufs, etwa `t4`.

1. Prüf, dass `docs/reports/lauf_<name>.md` existiert und der Test-Läufer zuletzt alles
   grün gemeldet hat. Sonst abbrechen und sagen warum.
2. Pack `handoff/lauf_<name>.zip` mit der Ordnerstruktur des Repos:
   - `docs/reports/lauf_<name>.md`
   - alle Raum- und Level-Dateien der Welten, die der Auftrag nennt, und die Baupläne
   - `tools/solver/solver.py`, `tools/dev/solutions.json`, `game/levels/LEGEND.md`
   - `docs/screenshots/<name>/` ganz
   - `APK.txt` mit Pfad, Größe und Commit
3. Liste den Inhalt auf und nenne die Größe.
