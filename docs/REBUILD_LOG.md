# Rebuild-Log

## Runde 5 — Geschichte, Fetzen, geheime Level, ein neues Finale (27.11.2026)

Auftrag: `agent_prompt` Runde 5, Teile A bis F. Branch `redo/rooms`.

**Teil A, Reparaturen**

- Abweichende Raumregeln (Wurfweite, Wind, Dauernass) stehen dauerhaft im
  HUD und werden per Karte angesagt; abgeleitet aus den Headern.
  `wet_actions` weicht in keinem Raum ab.
- Neue Karte „Nass auf der Platte“ in w03_01_02.
- Die Presse zeigt, was der nächste Schritt bringt. w03_08_01 (nur Zählen)
  ersetzt.
- Kaffeefleck, Presse, Lichtkegel neu und größer gezeichnet; offener Boden
  hat eine rote Zackenkante.
- Skin-Kontrast auf allen drei Hintergründen geprüft (18 Kombinationen, keine
  geht unter). Schwellen 0, 12, 25, 45, 70, 100. Altgold ist jetzt Petrol.
- Von den verlängerten Räumen in Welt 3 sind neun zurückgebaut, zwei
  geblieben (`ROOM_REVIEW_W3.md`). Die Regel „Weltmittel + 4“ ist entfallen.

**Teil B, Fetzen**

- `game/data/story.json` mit den 39 Texten, wörtlich. Drei Tausche innerhalb
  einer Welt, damit Text und Mechanik zusammenpassen (`DECISIONS.md`).
- Tropfen mit Papierecke; beim Einsammeln flattert Papier zu Inky; der Text
  steht am Level-Ende beim dritten Stern; Reiter „Geschichte“ mit einer
  zerrissenen Seite pro Welt.
- `drop_extra` verschärft (nur im Solver, das Spiel hat keine solche
  Prüfung). Rund 20 Tropfen umgebaut, kein Tropfen ist mehr ein bloßer Umweg.

**Teil C, geheime Level**

- Jede Welt hat genau einen geheimen Ausgang, erreichbar (geprüft).
- Die Zelle ist eine verdächtige Stelle (andere Schraffur, Spritzer); nach
  dem Abschlusslevel trägt der Knoten auf der Karte eine Risskante; der
  Abzweig zeichnet sich beim Fund mit Tinte nach.
- Bonuslevel spielen auf einem vergilbten Blatt mit Risskanten und sind
  schwerer als jedes normale Level ihrer Welt, leichter als das
  Abschlusslevel. Ihr Fetzen steht am Level-Ende größer.

**Teil D, Finale**

- Abschlusslevel von Welt 3 neu: fünf Räume, Mittel 54,2, das schwerste
  Level des Spiels. Raum 5 ist ohne ein im Licht getrocknetes,
  zurückgelassenes Echo nicht lösbar; der Tropfen liegt in Raum 4.
- Abschlusslevel Welt 1: drei Räume neu (Mittel 53,0). Welt 2: ein Raum
  erweitert (52,6). Bonuslevel Welt 1: zwei Räume neu.

**Teil E, Bildfolgen, Karte, Titel**

- `StorySequence` mit vier Folgen und 14 Platzhaltern (kein Bild erfunden);
  Abspann nach dem Finale; alle 14 Bilder in `ART_INVENTORY.md`.
- Goldenes Leuchten auf Welt- und Levelkarte, wächst mit dem Fortschritt.
  Helm-Fleck des Ersten ab Welt 2, Level 4, in jedem dritten Level.
- Titelbild füllt die obere Hälfte und läuft mit einer Tintenkante aus.

**Teil F, Optik**

- Leiter, Sand, Dornen, Papier je Lauf ein Objekt; Block, Brocken, Waage,
  Platte, Punkte neu gezeichnet. `docs/ELEMENT_SHEET.md`.
- Klettern: greifen, hochziehen, aufrichten (0,23 s); am Echo fließt Inky
  hinauf; vor zu hohen Wänden streckt er sich. Inky 80 % einer Zelle, Echos
  auf einem Sockel. Bildstreifen: `docs/screenshots/climb_wall.png`,
  `climb_echo.png`.
- Die Kamera vergrößert kleine Räume bis 1,7-fach.
- Kontaktbögen aller 123 Räume vorher und nachher, `docs/VISUAL_REVIEW.md`.

**Abnahme**

| Prüfung | Ergebnis |
|---|---|
| `check_rooms.py` (ohne `--partial`, mit A1 bis A5 und verschärftem Tropfen) | 39 Level, 123 Räume, 0 Fehler |
| `verify_all.py` | 123 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `parity_check.py` | grün, 19 Level |
| `replay_all.gd` | 123 Räume, 0 Fehler |
| `playthrough_all.gd` (Haupt-, Tropfen-, Geheimausgang-Lösung) | 39 Level, 123 Räume, 2210 Aktionen über Eingabe-Ereignisse, 0 Fehler |
| `story_test.gd` | 0 Fehler |
| `flow_test.gd` bei 16:9, 20:9, 21:9 | 0 Fehler |
| `smoke_test`, `room_flow_test`, `gesture_test`, `test_extras` | 0 Fehler |

**Nicht getan oder nur teilweise**

- Kein Gerätetest (kein Gerät angeschlossen).
- Bonuslevel drehen keine Regel um.
- Sichtprüfung: nach Kontaktbögen und einer festen Regel bewertet, kein Raum
  wurde wegen seiner Form umgebaut, keine Randkritzeleien.
- `ELEMENT_SHEET.md` zeigt zwei Bilder pro Welt statt eines pro Element;
  Türen und Falltüren sind weiter pro Zelle gezeichnet; sechs Elemente sind
  weiter Sprites.
- Kein Zeichen-Skill, keine SVG-Dateien.
- Die geheimen Ausgänge selbst sind dieselben wie in Runde 4.

## Runde 4, Schritt 6 und Rest von Lauf G — Welt 2 und 3 (27.11.2026)

Nach Kikis Freigabe. Branch `redo/rooms`, nichts auf `main`.

**Gebaut**

- **Welt 2, Wüste:** 13 Level, 41 Räume. Fünf Mechaniken mit Einführungsraum
  und Erklärkarte: Sand, Felsbrocken, Dornen, Wind, Waage. Abschlusslevel
  „Der Sandsturm“ mit Wind in jedem Raum. Geheimer Ausgang in `w02_01_02`.
- **Welt 3, Schreibtisch:** 13 Level, 41 Räume. Sechs Mechaniken: nasse
  Tinte, Papier, Kaffeefleck, Lampe, Presse, Zahnlücke. Abschlusslevel
  „Abgabetermin“: Tinte trocknet nur im Licht. Geheimer Ausgang in
  `w03_02_02`.
- **Eine Regeländerung:** `wet: forever` (nasse Echos trocknen nicht von
  selbst). In `puzzle_rules.gd` und `solver.py`, Paritäts-Level
  `par_wet_forever`, Parität grün (19 Level).
- **Abschlussmoment** pro Welt (Blatt über der Karte, einmalig), 12 neue
  Kartensymbole, Erklärkarte „Dauernass“. `notes.json` hat jetzt 31 Karten.
- **Werkzeuge:** `tools/dev/shape_check.py` (Formregeln ohne Solver),
  `tools/dev/plan_edit.py` (Raumblöcke im Bauplan ersetzen),
  `tools/dev/room_shot.gd` (Bildschirmfoto eines Levels).
- **Build:** `build/inkarus-3-welten.apk` (44,9 MB, Debug, arm64), enthält
  123 Raumdateien.

**Review nach F6**

- `ROOM_REVIEW_W2.md` und `ROOM_REVIEW_W3.md`: je sechs schwächste Räume
  benannt und ersetzt, dazu je eine Liste „schwach, aber nicht ersetzt“.
- Welt 3 war im ersten Entwurf leichter als Welt 2 (40,0 gegen 41,9). Rund
  15 Räume umgebaut, Level 8 und 10 getauscht. Die Regel blieb, wie sie war.

**Abnahme**

| Prüfung | Ergebnis |
|---|---|
| `check_rooms.py` (ohne `--partial`) | 39 Level, 123 Räume, 0 Fehler |
| Weltmittel | 35,4 / 41,9 / 46,2 |
| `verify_all.py` | 123 Räume, 3 Testräume, 29 Negativfälle, 0 Fehler |
| `parity_check.py` | grün, 19 Level |
| `replay_all.gd` | 123 Räume, 0 Fehler |
| `playthrough_all.gd` | 39 Level, 123 Räume, 2204 Aktionen über Eingabe-Ereignisse, 0 Fehler |
| `flow_test.gd` (16:9, 20:9, 21:9, mit Abschlussmoment und Weltwechsel) | 0 Fehler |
| `smoke_test.gd`, `room_flow_test.gd`, `gesture_test.gd`, `test_extras.py` | 0 Fehler |

**Nicht getan**

- Kein Gerätetest. Es war kein Gerät angeschlossen (`adb devices` leer).
- Kein Ton, keine neue Grafik: Lampe, Presse, Kaffeefleck, Papier und
  Zahnlücke benutzen die Darstellung aus Runde 3.
- Der Abschluss von Welt 1 sagt weiterhin nicht an, dass die Reichweite dort
  2 ist.
- `skin_check.gd` ist für die Hintergründe von Welt 2 und 3 nicht neu
  gelaufen.

## Nachtrag Runde 4 — Welt 1 als vollständiges Stück Spiel (27.11.2026)

Schritte 1 bis 5 des Nachtrags. **Welt 2 und 3 sind nicht begonnen**; sie
warten auf Kikis Freigabe.

**Gebaut**

- **Tutorial-Gerüst.** Erklärkarten (Zettel mit Symbol, Name, ein Satz) aus
  einer zentralen Datei `game/data/notes.json`, 19 Einträge. Eine Karte
  erscheint beim ersten Betreten ihres Raums am oberen Rand, verschwindet
  mit der ersten Aktion und kommt über den Fragezeichen-Knopf zurück; nach
  einem Tod im Einführungsraum erscheint sie von selbst. Gesehene Karten
  stehen im Savefile. Bildschirm „Notizen“ aus dem neuen Pausemenü und von
  der Karte. Vorführ-Klecks (`demo:`-Header) für Pfütze und Radiergummi.
- **Welt 1 neu aufgebaut und fertig: 13 Level, 41 Räume.** Level 1 bis 3
  lehren die Grundlagen je einen Raum pro Schritt (Laufen, Fallen, Tropfen
  und Sterne, Werfen, Steigen, Zurückholen, Tintenbudget, Undo). Danach je
  ein Level für Platte, Pfütze, Radiergummi, Leiter, Block, Punkte, Riss und
  Notiz, Tintenfass. Abschlusslevel mit 5 Räumen und Reichweite 2,
  Bonuslevel mit 3 Räumen, geheimer Ausgang in w01_07_02.
- **Prüfregeln erweitert** (`check_rooms.py`): T1 bis T3 (Erklärkarten
  vorhanden, Einführungsräume ohne Sackgasse, Karte bei jeder ersten
  Mechanik) und S1/S2 (Silhouetten). Der Solver rechnet Tintenfässer zum
  Budget.
- **Selbstkritik:** `docs/ROOM_REVIEW_W1.md`, sechs Räume ersetzt.
- **Farben.** Sechs Farbvarianten über einen Einfärbe-Shader; Player, Echos,
  Wurfbogen und Saugstrom tragen sie. Freischaltung über Gesamtsterne (0, 6,
  12, 20, 28, 36), eigener Auswahlbildschirm.
- **Karte.** Weltkarte und Levelkarte in einer Szene, alles gezeichnet. Inky
  läuft den Pfad entlang, ein zweiter Tap überspringt, Start über Knopf oder
  zweiten Tap. Nach einem Level fliegen die neuen Sterne an den Knoten, der
  Pfad zeichnet sich nach, Inky geht weiter. Die alte Welt- und
  Levelauswahl ist entfernt.

**Geprüft (alles 0 Fehler)**

- `check_rooms.py` OHNE `--partial`: 13 Level, 41 Räume.
- `verify_all` (41 Räume, 3 Testräume, 29 Negativfälle), `test_extras`,
  `parity_check` GRÜN (18 Level), `replay_all` (41 Räume).
- `playthrough_all`: 13 Level, je Haupt- und Tropfen-Durchgang, dazu der
  geheime Ausgang; 684 Aktionen über Touch-Ereignisse, keine per Taste.
- `flow_test` bei 16:9, 20:9 und 21:9: Titel, Weltkarte, Levelkarte, Inky
  läuft, Erklärkarte, Pause, Notizen, Level-Ende, Rückkehr mit Sternen, Farbe
  wechseln, Einstellungen.
- `smoke_test`, `room_flow_test`, `gesture_test`.
- `skin_check`: 18 Kombinationen aus Farbe und Welt-Hintergrund über den
  Kontrastschwellen.
- APK `build/inkarus-w1-komplett.apk`, 44,9 MB, arm64: 41 Räume, keine
  Entwürfe, keine geparkten Welten.

**Nur am Desktop geprüft:** alles. Auf einem Gerät installiert und gespielt
wurde nichts. Die Screenshots stammen aus einem 360×800-Fenster.

**Abweichungen:** `DECISIONS.md`, Abschnitt Nachtrag.
**Offen:** `OPEN.md`. **Für den Gerätetest:** `PLAYTEST.md`.

## Runde 4, Lauf F — erster Anlauf (27.11.2026, überholt)

Der erste Stand von Welt 1 (33 Räume, Level 1 bis 11) ist durch den Nachtrag
ersetzt. Geblieben sind die Sichtung `ROOM_POOL.md`, das Parken der 100
alten Level und die Werkzeuge (`check_rooms`, `verify_all`, `room_lab`,
`mkrooms`, `playthrough_all`).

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
