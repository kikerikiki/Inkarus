# Runde 6, Phase 4: Welt 1

Branch `redo/rooms`, 28.11.2026. Vom Irrweg her neu: Level 4 und 6 bis 13 (22 Räume neu, w01_05_02 erweitert). Nachgang: w01_09_03, w01_10_03 und w01_13_01 ersetzt (neu: w01_09_03, w01_10_03, w01_13_02; die Leiter-Brücke ist jetzt w01_13_01). Level 1 bis 3 unverändert.
- **Zielwerte:** 6 von 10 Leveln getroffen (4, 6, 7, 8, 11, 12). `check_rooms` 0 Fehler; Warnungen nur W4, W6, A1, A2, A5, I4. Nur noch ein Erstzug der Welt tötet (w01_05_02).
- **Level 5 verfehlt** den Zustands-Median (146,5 statt 160); mehr Zustände gäbe nur eine Nische ohne Zweck.
- **Level 9 verfehlt** Zustände min (w01_09_02: 61) und route_danger ≥ 3. w01_09_03 hat jetzt 322 Zustände, aber keine Gefahr: Eine Pfütze statt der Grube würde ein drittes Echo verlangen.
- **Level 10 verfehlt** Zustände (w01_10_03: 66, Median 133) und route_danger ≥ 3. 100 Zustände gäbe es nur mit einem Absatz ohne Aufgabe; die Gefahr des alten Raums hing am tödlichen Erstzug.
- **Level 13 verfehlt** route_danger (≥ 2 nur in einem Raum, ≥ 3 in keinem) und die zweite Falle. Der neue w01_13_02 hat 381 Zustände, aber sein Irrweg (Platte zuerst) ist umkehrbar.
- **Die drei neuen Räume:** w01_09_03 „Der Punkt hängt über dem Block: Dort landet das Echo eine Stufe höher“ (322). w01_10_03 „Schick die Stufe durch den Riss voraus und hol sie oben zurück“ (66). w01_13_02 „Die geschlossene Tür trägt dein Echo: Platte zuletzt“ (381).
- **Die fünf schwächsten Räume jetzt:** (1) w01_10_03: 66 Zustände, fast eine Linie. (2) w01_07_02: Der Irrweg endet nur in einer Sackgasse. (3) w01_08_03: Wer achtlos losläuft, löst ihn aus Versehen; eine kleine Änderung dagegen fand ich nicht (mit Abstand zwischen Block und Pfütze geht der Wurf über den Block nicht mehr). (4) w01_09_02: 61 Zustände, eine Luftzeile nur wegen Regel S1. (5) w01_13_02: dritter Raum der Welt, der auf der Tür als Stufe beruht (nach w01_04_03 und w01_12_05).
- **Wiederholung:** „Erst von oben werfen, dann springen“ trägt w01_04_02 und w01_06_02; „hol die Stufe, bevor du weitergehst“ trägt w01_10_02, w01_11_02 und w01_12_03.
- **Außerhalb der Räume geändert:** `room_view.gd` Zeile 608 (Typ für `xs`, Parse-Fehler aus 9db5c12). Neu: `tools/dev/room_bench.py`, `shape_probe.py`, `room_after.py`. Keine Regel, kein Test, keine Karte geändert.
- **Tests grün:** `verify_all`, Parität, `replay_all`, `playthrough_all`, `death_test`, `smoke_test`, `room_flow_test`, `gesture_test`, `story_test`, `flow_test`.
- **Nicht geprüft:** Kein Mensch hat die Räume gespielt.
