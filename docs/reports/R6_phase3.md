# Runde 6, Phase 3: Pilot

Branch `redo/rooms`, 27.11.2026, nach 548fafa. Pro Raum Raster, Idee, Irrweg,
Gedanke, Strafe, Kennzahlen, Lösung: `R6_phase3_raeume.md`. Bild: `phase3_pilot.jpg`.
## 1. Was fertig ist
Neun Räume neu, vom Irrweg her gebaut; sie ersetzen die alten im Spiel und im APK.

| Raum | Gedanke in einem Satz | par | Länge | Zustände | Falle |
|---|---|---|---|---|---|
| w01_05_01 | Gefüllt bleibt gefüllt: die erste Pfütze umgehen | 2 | 12 | 301 | unlösbar |
| w01_05_02 | Die Platte öffnet die Falltür unter dir; offen wird die Pfütze Boden | 2 | 7 | 128 | tot |
| w01_05_03 | Die Brücke ist eine Tür: erst hinüber, dann auf die Platte werfen | 2 | 9 | 323 | Umweg |
| w02_06_01 | Die Bremse muss liegen, bevor du zum Brocken hinuntersteigst | 2 | 8 | 498 | unlösbar |
| w02_06_02 | Ein Echo auf der Platte lässt den Brocken in die Dornen fallen | 2 | 10 | 200 | tot |
| w02_06_03 | Nicht weg mit dem Brocken, sondern zurück: über ihn steigen | 2 | 13 | 809 | unlösbar |
| w03_08_01 | Die Lücke will dein Echo nicht; nass trägt es dich übers Papier | 2 | 11 | 848 | unlösbar |
| w03_08_02 | Papier trägt den Block, kein trockenes Echo | 3 | 14 | 585 | unlösbar |
| w03_08_03 | Zeitzünder: zwei Schritte, bis der Boden aufgeht | 2 | 9 | 675 | Umweg |

| Zielwert (Ziel W1 / W2 / W3) | Welt 1 | Welt 2 | Welt 3 |
|---|---|---|---|
| Zustände, kleinster Raum (120 / 200 / 300) | 128 | 200 | 585 |
| Zustände, Median (200 / 400 / 600) | 301 | 498 | 675 |
| Räume mit deadly_steps > 0 (2 / 3 / 3) | 3 | 3 | 3 |
| Räume mit route_danger ≥ 2 (2 / 2 / 3) | 2 | 2 | **2** |
| Falle tot oder unlösbar (2 / 2 / 3) | 2 | 3 | **2** |
| davon tot (1 / 1 / 2) | 1 | 1 | **0** |
| Räume mit verlierbarer Tinte (1 / 2 / 2) | 1 | 3 | 3 |
| Sackgassen-Anteil, Median (0,15 / 0,20 / 0,25) | 0,22 | 0,62 | 0,43 |
| par (1× par 2 / 2× par 2 / 1× par 3) | 3× par 2 | 3× par 2 | 1× par 3 |
| ink == par (1 / 3 / 3) | 3 | 3 | 3 |
| Länge (6–14 / 8–16 / 8–16) | 7–12 | 8–13 | 9–14 |
| Minimallösungen je Raum (höchstens 2) | 1 | 1 | 1 |

- **Pflichten ohne Zahl:** Irrweg, Gedanke, Strafe stehen im Manifest. Jede
  Gefahr steht auf Boden, Wand oder Decke. Gefahr als Werkzeug: w01_05_02
  (gefüllte Pfütze als einziger Boden), w02_06_02 (Dornen räumen den Brocken
  weg), w03_08_01 (ein Echo wird geopfert). Raum 3 stört je zwei Mechaniken:
  Platte gegen Brücke, Brocken gegen Sand, nass gegen Platte.
- `route_danger` steht in `check_challenge.py`. Tropfen in w01_05_03,
  w02_06_03, w03_08_01, alle „verdient“ nach Solver.

**Tests, alle grün:** `check_rooms` (0 Fehler, 13 Warnungen), Parität,
`verify_all`, Regel- und Todestests, `replay_all`, `playthrough_all` und die
fünf übrigen Godot-Tests. APK: `build/inkarus-r6-phase3.apk`.

## 2. Was nicht fertig ist

- **Welt 3 verfehlt drei Zielwerte.** „Tot“ beim ersten Zug gibt es ehrlich
  nur über eine Falltür unter dem Start; das Muster tragen schon w01_05_02
  und w02_06_02. In w03_08_03 schadet kein erster Zug (der Irrweg ist nur zu
  weit), w03_08_01 führt erst am Ende an der Gefahr vorbei.
- **Kein Mensch hat die Räume gespielt.** Dass der Irrweg der erste Versuch
  ist, habe ich nur am Bild geprüft. Zweifel: In w01_05_02 ist die Platte
  klein gezeichnet; der Raum zeigt vielleicht nicht deutlich genug auf sie.
- **w03_08_01 trägt zwei Einsichten** (Lücke meiden, nasse Brücke),
  **w03_08_02 ist am Ende eine Kette** aus drei festen Plätzen für die Tinte.
- **Welt 2 bestraft dreimal denselben Reflex** („schieb den Brocken“), mit
  drei verschiedenen Antworten. Nicht am Gerät geprüft.

## 3. Abweichungen vom Plan

1. **Raumdaten im Anhang**, der Bericht bliebe sonst nicht unter 80 Zeilen.
2. **`trap: mx,y`** heißt „Schritt in Richtung der Zelle“. Ohne das hätte der
   Solver in w02_06_01 einen Wurf geprüft statt des Sprungs hinunter.
3. **`check_rooms`:** Länge bis 16 statt 12 (eure Zielwerte), und W4 (höchstens
   20 % Räume ohne Spielraum) ist Warnung, weil ink == par das Gegenteil will.
4. **w01_05_03 hat einen Abgrund** (offener Raumrand). Vor dem Radiergummi
   kann in Welt 1 sonst keine Tinte verloren gehen.
5. **Zustände zählen den Tropfen mit** (rund doppelt so viele). Ohne ihn
   läge der Median von Welt 1 bei 165 (Ziel 200), von Welt 3 bei 585 (Ziel 600).

## 4. Fragen an die Regie

1. **„Tot“ in Welt 3:** Ziel senken oder das Falltür-Muster wiederholen?
   *Vorschlag:* kein Zwang zu „tot“; der erste Zug tötet sonst immer gleich.
2. **Zustände mit oder ohne Tropfen zählen?** *Vorschlag:* ohne, sonst
   entscheidet der Tropfenplatz über den Zielwert.
3. **Abgrund in Welt 1** behalten? *Vorschlag:* ja, als Gegenstück zur Pfütze.
4. **Welt 2:** w02_06_01 gegen einen Raum ohne Brocken tauschen? *Vorschlag:* ja.
