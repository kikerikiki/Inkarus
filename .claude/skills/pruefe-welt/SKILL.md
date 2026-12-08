---
name: pruefe-welt
description: Prüft eine Welt oder das ganze Spiel in einem Durchgang (Parität, Regelfälle, verify, check_rooms, replay). Aufruf /pruefe-welt w03 oder /pruefe-welt alle.
---

Argument: eine Welt (`w01` bis `w05`) oder `alle`.

Führ der Reihe nach aus und brich beim ersten roten Schritt ab:

1. Parität Solver ↔ Spiel
2. `test_new_rules.py`
3. `verify_all.py` (bei einer Welt nur deren Räume), dazu `--parked`
4. `check_rooms.py`
5. `replay_all` für die Räume der Welt

Die genauen Befehle stehen in `CLAUDE.md` unter „Prüfbefehle“. Alles in einem Durchgang:

    python tools/dev/pruefe_welt.py <welt|alle> [--basis REF] [--geaendert w02,w03]

`--basis` ist der Stand vor dem Lauf (Commit), `--geaendert` die Welten, die der Auftrag
ändern darf. Läuft mehrere Minuten: im Hintergrund starten.

Danach: Welten, die nicht geprüft werden sollten, mit dem Stand vor dem Lauf vergleichen
(Lösungen in `solutions.json`, Kennzahlen in `challenge.json`). Abweichung = rot.

Ausgabe: eine Tabelle, je Schritt grün oder rot mit Zahlen. Nur bei rot die
Fehlerzeilen.
