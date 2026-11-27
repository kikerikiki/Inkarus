# Rebuild-Log

## Runde 4, Lauf F — Content (begonnen 27.11.2026, NICHT abgeschlossen)

**Stand: 33 von 123 Räumen.** Welt 1, Level 1 bis 11. Es fehlen in Welt 1 das
Abschlusslevel (5 Räume), das Bonuslevel (3 Räume) und der geheime Ausgang;
Welt 2 und Welt 3 sind nicht begonnen. Die Abnahme von Lauf F ist damit
nicht erreicht.

**Gebaut**

- **F1 Sichtung:** `docs/ROOM_POOL.md` — alle 100 Bestandslevel, 48
  eigenständige Raster, 37 Kandidaten. Alle 100 Level und die
  Runde-3-Werkzeuge sind geparkt.
- **Werkzeuge:** `check_rooms.py` (Regeln aus F2 bis F5 als Tests),
  `verify_all.py` und `export_solutions.py` auf Räume umgestellt,
  `room_lab.py` (Werkbank), `mkrooms.py` (Baupläne unter
  `game/levels/plans/` → Manifeste und Raumdateien), `make_levels_md.py`.
- **`playthrough_all.gd`:** spielt jedes Level in der echten Szene über
  Touch-Ereignisse, Hauptlösung und Tropfen-Lösung, mit Zustandsvergleich
  nach jeder Aktion.
- **Welt 1, Level 1 bis 11:** Erste Schritte, Ein Teil von dir, Türme und
  Treppen, Platte und Tür, Pfützen, Radiergummi, Leitern, Schiebeblöcke,
  Markierte Stellen, Kreuz und quer, Reinschrift. Jedes Level: zeigen,
  umdrehen, kombinieren; ein Tropfen. Ideenzeilen: `docs/LEVELS.md`.
- **Textlose Gesten-Hinweise** (`hint:`-Header) für Tippen, Werfen,
  Zurückholen. **Tap auf Schiebbares** schiebt.

**Geprüft (alles 0 Fehler)**

- `verify_all`: 33 Räume, 3 Testräume, 29 Negativfälle. `test_extras`.
  `parity_check` GRÜN (18 Level).
- `replay_all`: 33 Räume, Haupt- und Tropfen-Lösungen in den Spielregeln.
- `playthrough_all`: 11 Level, je zwei Durchgänge, 549 Aktionen über
  Touch-Ereignisse, keine per Taste.
- `smoke_test`, `flow_test`, `room_flow_test`, `gesture_test`,
  `touch_aspect_test`.

**Nicht grün:** `check_rooms.py` ohne `--partial` (Welt unvollständig, kein
geheimer Ausgang, Welten 2 und 3 fehlen). Mit `--partial` bleibt ein Fehler:
Die Kurve fällt im letzten Drittel (33,8 / 39,8 / 37,4), weil das
Abschlusslevel noch fehlt und Level 9 leicht ist.

**Noch nicht gemacht:** F6 für Welt 1 (die 6 schwächsten Räume benennen und
ersetzen). Vorgemerkte Kandidaten aus dem Bau: w01_09_01 (4 Aktionen, kaum
eine Entscheidung), w01_11_03 und w01_09_02 (beide „Grube füllen, zurückholen,
wieder füllen“ wie w01_02_03), w01_10_01 (die Leiter ist Kulisse), w01_04_02
(4 Aktionen), w01_05_03 (dasselbe Muster wie w01_04_03).

**Abweichungen:** `DECISIONS.md`, Abschnitt Lauf F.

## Runde 4, Lauf E — Fundament und Feel (27.11.2026, Branch `redo/rooms`)

**Gebaut**

- **Räume statt Einzelscreens.** Level sind Manifeste (`*.level`) mit
  Raumliste und Ideenzeile; Räume liegen unter `game/levels/rooms/`. Alle
  Räume eines Levels stehen nebeneinander, die Kamera zeigt einen. Übergang:
  Echos fließen zurück, 0,35 s Kamerafahrt, Inky tritt am Spawn ein.
- **Tintentropfen `*` und geheimer Ausgang `X`** in `puzzle_rules.gd` und
  `solver.py`, mit Parität (`par_drop`), Negativfall (`neg_secret_only`) und
  `test_extras.py` (12 Fälle). Solver liefert `drop_reachable`, `drop_extra`,
  `secret_reachable`.
- **Savefile Version 2:** drei Sterne einzeln (geschafft, sparsam, Tropfen),
  höchster erreichter Raum samt Zwischenstand, Funde, Einstellungen. Alte
  Spielstände werden verworfen.
- **Undo** (beliebig oft, auch nach Tod und Reset), **Input-Puffer** (eine
  vorgemerkte Aktion, Animation läuft dann schneller), Checkpoint an jedem
  Raumübergang, Wiedereinstieg im höchsten Raum.
- **Feel:** Laufwege beschleunigen, Fall beschleunigt und staucht bei der
  Landung, Echos federn beim Aufsetzen nach, Inky schaut in Wurfrichtung,
  Raum geschafft als Moment unter 0,5 s, Level-Ende mit drei einzeln
  erscheinenden Sternen und ihrem Ziel.
- **`SoundBank`** mit 20 benannten Slots und Haptik; Einstellungen für
  Vibration und Lautstärke. Keine Audio-Assets erfunden (`SOUND_SLOTS.md`).
- **`puzzle_level.gd` aufgeteilt** (1263 Zeilen → Szene rund 600 mit Player-Aufbau, `room_view`,
  `level_input`, `level_animator`, `level_hud`).
- **Aufgeräumt:** `coldrock-api3`, `coldrock-race`, `Todo_Manager` entfernt
  (nichts referenzierte sie). Entwürfe und `__pycache__` aus dem Tracking,
  `.gitignore` nachgezogen. Keine uncommitteten Entwürfe gelöscht.

**Abnahme**

- `room_flow_test`: Testlevel (3 Räume, Tropfen, geheimer Ausgang) nur über
  Touch-Ereignisse, zwei Durchgänge, 43 Prüfungen, 0 Fehler.
- `parity_check` GRÜN (18 Level), `smoke_test`, `gesture_test`, `flow_test`,
  `touch_aspect_test`, `replay_all` (100/100), `verify_all` (100 Level,
  29 Negativfälle), `test_extras`: alle 0 Fehler.
- Screenshots: `docs/screenshots/room_flow_room1..3.png`,
  `room_flow_level_end.png`, `room_flow_level_end_secret.png`.

**Abweichungen** stehen mit Begründung in `DECISIONS.md` (Lauf E).

**Offen** steht in `OPEN.md`.

---

# Lauf D (Runde 3, 5 Welten)

Chronik des Welt-Neubaus. Verbindliche Regeln: `docs/DIFFICULTY.md`,
`tools/solver/WORLDBUILD_SPEC.md`. Abnahme-Gate: `check_world_draft.py`,
Gesamt-Abnahme: `verify_all.py` + `check_curve.py` + `check_variety.py`.

## Welten 1–4
Gebaut und je grün abgenommen (`check_world_draft`), committet auf
`content/five-worlds`. Bandlagen nach `check_curve`: W1 9–35, W2 15–49,
W3 30–63, W4 47–75.

## Welt 5 — Leuchtturm (Neubau 02.09.2026)

**Ausgangslage:** Der Rohstand fiel inhaltlich durch. Messung aller 20
Rohfinals: 14 Level (w5_06–20) mit Solver-Zeit 33–46 s (>30 s Gate), depth
45–47 (>40), **alle 20 slack 0**, und die 12 schweren waren praktisch
*ein* depth-45-Serpentinen-Grid, 12× reskinnt (Score 85–88 über
depth+slack0). Das verletzte D4 (Vielfalt) und faktisch D5 (dieselbe Idee
in Tarnung).

**Kern-Blocker (Entscheidung Kiki):** Das alte Band 60–100 verlangte 12
Level ≥86,7. Auf einem 10×14-Grid hält der Solver nur ~7000 states unter
30 s → states-Term ~0,14 gedeckelt → **≥87 ist nur über depth≈38 UND slack0
erreichbar**, was D4 (≤4 depth-primär, ≤5 slack0, depth≤40) verbietet. Das
ist eine Eigenschaft von Grid+Solver-Budget, nicht des Levels. Auflösung:
`BANDS[5]` von `(60,100,…)` auf `(60,90,…)` — Schwer-Schwelle 86,7→80,0.
Formel, Gewichte und Bänder Welt 1–4 unangetastet. (Rationale in
`DIFFICULTY.md`.)

**slack-Befund (Entscheidung Kiki, Mittelweg):** Pfützen-Queren ist
engine-intrinsisch slack0 (ein Fehlwurf füllt irreversibel eine Pfütze);
Messung: w1 0× slack0, w2 1×, w3 (grün) 14×. slack≥1 kommt nur aus
reversiblen Statuen-Strukturen (leicht) und sprengt bei W5-Scores die
30-s-Grenze (slack-BFS teuer). Ergebnis: W5 bleibt slack0; Qualität aus
Mechanik-Vielfalt statt slack-Zahl.

**Bau-Rezepte (kompakt, depth 30, Solver <25 s):**
- 3-Rinnen-Rückgrat, Score über Sauger-Zahl: 0→69, 1→74, 2→78, 3→82.
- Beißende Mechanik-Overlays (echte Score-/Lösungsänderung): Wind (+1),
  Magnet, Zahnrad, Lampe. Spiegel-Silhouette = eigenständiges Grid.
- Mindfuck: `trap:x,y` auf eine **Köder-Pfütze**, die die Lösung nie füllt,
  + `ink=par` (knapp) → Erstwurf verbrennt das Budget → unlösbar → `trapOK`.

**Ergebnis:** 20 Level, `check_world_draft 5` GRÜN. Verteilung 2/6/12,
Scores 61–82, Kurve monoton, minsol durchweg 1, 4 Mindfucks (Pos 12/15/18/20,
alle trapOK), alle Solver <30 s. **18/20 eindeutige Grids, 20/20 eindeutige
Puzzles.** Mechaniken: Sauger, Pfütze, Wind, Magnet, Zahnrad, Lampe.

## Integration (02.09.2026)
`integrate_worlds.py`: Runde-2-Altbestand (40 Dateien) nach
`_rejected/runde2/` geparkt, 100 Finals nach `game/levels/` kopiert,
`docs/LEVELS.md` neu gebaut. Gesamt-Abnahme grün: `verify_all` (100 Level,
28 Negativfälle, 0 Fehler), `check_curve` GRÜN (5 Welten), `check_variety`
GRÜN.
