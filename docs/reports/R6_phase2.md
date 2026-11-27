# Runde 6, Phase 2: Die Messlatte

Branch `redo/rooms`, 27.11.2026, nach 6ddde43. Raster: `R6_phase2_raster.md`.
## 1. Was fertig ist

**Nacharbeit zu Phase 1 (Antwort der Regie)**
- **Dornen töten immer, auch seitlich** (beide Regeldateien, Parität grün,
  Karte und `LEGEND.md` angepasst). Alle 123 Räume neu gerechnet: **4 Räume
  wurden unlösbar**: w02_03_01, w02_03_02, w02_07_02, w02_09_03. Repariert
  mit dem kleinsten Eingriff (`tools/dev/spike_fix.py`): Dornen neben dem
  Weg oder an Wand und Decke; in w02_03_01 auch Start und Tropfen versetzt.
  par und ink unverändert, Länge von w02_03_01 7 → 5. Die übrigen drei
  Dornen-Räume behalten ihre Lösung. Bild: `phase2_dornenraeume.jpg`.
- **Presse:** offen hängt der Stempel oben, darunter eine rot schraffierte
  Zone mit Pfeilen (`phase2_presse.jpg`).
- **„Das letzte Stück“** kommt nach dem ersten Auflösen in jedem Raum wieder.
- **Kurvenregeln** W6, A1, A2, A5 und die Score-Vergleiche in A3 melden
  `WARN`. `check_rooms`: 0 Fehler, 0 Warnungen.

**Phase 2**
- `tools/solver/check_challenge.py` misst jeden Raum über den vollen
  Zustandsraum beim Tintenbudget (alle verlangten Kennzahlen, dazu
  Rastergröße, Mechaniken, `ink_eq_par`). Tabelle und `challenge.json`.
- **Gegenprobe am Stand 1536df8 (Worktree, dessen Regeln und Räume): exakt
  getroffen.** Ohne tödliche Aktion 31 / 31 / 28, ohne tödliche Zelle
  31 / 30 / 24, Median Zustände 96 / 133 / 129, Median Länge 8 / 8 / 9.
- 96 Räume ab Level 4 haben einen `trap:`-Eintrag (`tools/dev/set_traps.py`).

| Stand nach Phase 1 und Dornen | Welt 1 | Welt 2 | Welt 3 |
|---|---|---|---|
| Zustände: Median (kleinster bis größter) | 96 (8–1274) | 133 (18–676) | 129 (10–1195) |
| Räume unter 100 / ab 200 / ab 500 Zuständen | 21 / 12 / 4 | 16 / 14 / 1 | 15 / 10 / 4 |
| Räume, in denen kein SCHRITT tötet | 31 | 31 | 28 |
| Räume, in denen gar keine Aktion tötet | 1 | 0 | 0 |
| Anteil Zustände mit tödlicher Aktion, Median | 0,73 | 0,73 | 0,82 |
| Anteil Sackgassen-Zustände, Median | 0,04 | 0,15 | 0,13 |
| Räume mit verlierbarer Tinte | 5 | 7 | 8 |
| par 0 / 1 / 2 / 3 | 3 / 26 / 12 / 0 | 0 / 29 / 11 / 1 | 0 / 24 / 16 / 1 |
| ink == par | 21 | 32 | 38 |
| genau eine Minimallösung | 40 | 41 | 40 |
| Länge Median (Räume unter 6) | 8 (11) | 8 (2) | 9 (1) |
| `trap`: tot / unlösbar / Umweg / nein | 0 / 0 / 16 / 16 | 0 / 2 / 25 / 5 | 0 / 2 / 20 / 10 |

**Größte Zustandsräume:** W1 w01_13_02 (1274), w01_07_01 (976), w01_08_03
(939), w01_11_03 (535), w01_05_02 (452). W2 w02_06_01 (676), w02_12_03 (482),
w02_08_03 (362), w02_01_03 (352), w02_06_03 (306). W3 w03_13_02 (1195),
w03_09_01 (857), w03_02_01 (808), w03_09_03 (618), w03_03_03 (395).
**Kleinste:** W1 w01_09_02 (8), w01_01_02 (13), w01_09_03 (16), w01_04_03
(26), w01_10_01 (26). W2 w02_09_01 (18), w02_08_02 (19), w02_05_01 (21),
w02_06_02 (36), w02_03_02 (38). W3 w03_05_01 (10), w03_08_03 (29), w03_05_02
(37), w03_06_01 (43), w03_03_02 (55).
**Pilot heute:** w01_05 28 / 452 / 40, w02_06 676 / 36 / 306, w03_08 289 / 79 / 29.

**Tests, alle grün:** Parität, `test_death` (35 Fälle), `verify_all`,
`test_extras`, `death_test`, `replay_all`, `playthrough_all` und die fünf
übrigen Godot-Tests. APK: `build/inkarus-r6-phase2.apk`.

## 2. Was nicht fertig ist

- **R1 hat keinen Raum gefährlicher gemacht.** Tödliche Schritte gibt es in
  33 Räumen, so viele wie vorher. Fast jeder Raum tötet jetzt, aber nur
  durch den letzten Wurf (R2); das treibt `deadly_actions` hoch.
- **Die vier reparierten Räume sind lösbar, nicht gut:** Dornen in der Luft.

## 3. Abweichungen vom Plan

1. **Raster im Anhang** statt im Bericht: 30 Raster sprengen 80 Zeilen.
2. **`trap:` ist mechanisch gesetzt, nicht von Hand:** der Wurf vom Start,
   dessen Echo dem Ausgang am nächsten liegt. 61 von 96 sind nur ein Umweg.
3. **Zusätzlich** `deadly_steps`, `deadly_throws`, `hazard_share`, `trap_kind`.
4. **`lost_ink_actions`** zählt verlorene Echos, nicht das Füllen von Pfützen.

## 4. Fragen an die Regie

1. **Zielwert „alle Räume können töten“:** über `deadly_steps` messen statt
   über `deadly_actions`? *Vorschlag:* ja, sonst erfüllt ihn jeder Raum.
2. **`trap:` im Pilot** von Hand als erster Zug des Irrwegs, und als Falle
   zählt nur „tot“ oder „unlösbar“? *Vorschlag:* ja.
3. **Zustände ≥ 200 / 500 / 900:** Heute erreichen das 12, 1 und 1 Raum.
   Gilt das Ziel pro Raum oder als Median des Levels? *Vorschlag:* Median.
