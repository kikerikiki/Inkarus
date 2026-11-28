# Runde 6, Phase 4: Welt 1

Branch `redo/rooms`, 28.11.2026. Vom Irrweg her neu: Level 4 und 6 bis 13 (22 Räume neu, w01_05_02 erweitert, alle Lehrräume mit Irrweg-Zeilen). Level 1 bis 3 unverändert.
- **Zielwerte:** 6 von 10 Leveln getroffen (4, 6, 7, 8, 11, 12). `check_rooms` 0 Fehler; Warnungen nur W4, W6, A1, A2, A5, I4.
- **Level 5 verfehlt** den Zustands-Median (146,5 statt 160). w01_05_02 hat jetzt drei Höhen, eine zweite Pfütze und Sackgassen 0,23; mehr Zustände gäbe nur eine Nische ohne Zweck.
- **Level 9 verfehlt** Zustände (61 und 23) und route_danger ≥ 3. Mit Punkten sind nur Punkte und Pfützen Wurfziele; mehr Zustände hieße Punkte ohne Aufgabe.
- **Level 10 verfehlt** Zustände (w01_10_03: 29, Median 114,5). Der erste Schritt tötet, danach bindet die Pfütze eine Tinte; w01_10_02 ist zugleich Lehrraum für den Zettel.
- **Level 13 verfehlt** Zustände min (w01_13_01: 44) und route_danger ≥ 3.
- **Die fünf schwächsten Räume:** (1) w01_09_03: 23 Zustände, eine feste Folge (Tinte, Block, Tinte), eher Rezept als Rätsel. (2) w01_10_03: 29 Zustände, nach dem einen Gedanken läuft der Raum von selbst; zweiter Erstzug der Welt, der tötet. (3) w01_13_01: 44 Zustände, derselbe Gedanke wie in w01_09_03 und w01_10_03, nur durch den Riss. (4) w01_07_02: Der Irrweg (in den Schacht steigen) endet nur in einer Sackgasse, unter Pilot-Niveau. (5) w01_08_03: Wer achtlos losläuft, schiebt den Block in die Pfütze und löst den Raum aus Versehen; der Irrweg trifft nur, wer Raum 2 gelernt hat.
- **Zweifel am Irrweg:** w01_04_03 und w01_12_05 (Tür als Stufe) setzen voraus, dass der Spieler die rahmenlose Tür als Stufe erkennt. In w01_09_02 steht eine Luftzeile nur wegen der Silhouetten-Regel S1.
- **Wiederholung:** „Erst von oben werfen, dann springen“ trägt w01_04_02, w01_06_02 und w01_09_03; „hol die Stufe, bevor du weitergehst“ trägt w01_10_02, w01_11_02 und w01_12_03.
- **Außerhalb der Räume geändert:** `game/scripts/puzzle/room_view.gd` Zeile 608 (Typ für `xs`: Der Parse-Fehler aus 9db5c12 ließ jeden Test scheitern, der einen Raum zeichnet). Neu: `tools/dev/room_bench.py`, `shape_probe.py`, `room_after.py`. Keine Regel, kein Test, keine Karte geändert.
- **Tests grün:** `verify_all`, Parität, `replay_all`, `playthrough_all`, `death_test`, `smoke_test`, `room_flow_test`, `gesture_test`, `story_test`, `flow_test`.
- **Nicht geprüft:** Kein Mensch hat die Räume gespielt. Bilder: `build/shots/rooms/` (Marke `r6p4w1`).
