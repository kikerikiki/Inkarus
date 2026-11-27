# Runde 6, Phase 1: Sterben können

Branch `redo/rooms`, 27.11.2026. Ausgangspunkt: Phase 0 (689fe73).
## 1. Was fertig ist

- **R1, tödliche Zellen sind begehbar.** Ungefüllte Pfütze, Radiergummi,
  Sperrzone, Tintenfresser, Presse und Lichtfalle im Stempeltakt: Der Schritt
  hinein ist ein gültiger Zug mit Ereignis `death` und Todesart (`cause`).
- **Wegsuche.** `pathfind` verwirft jeden Zwischenzustand, in dem Inky tot
  ist. Ein tödlicher Zustand zählt nur, wenn Inky genau auf der angetippten
  Zelle stirbt; steht er nicht daneben, läuft er hin und macht den letzten
  Schritt mit. Tipp hinter die Pfütze oder auf die Luft über ihr: kein
  Schritt, „Kein sicherer Weg“.
- **R2, der letzte Wurf.** Wurf ohne verfügbare Tinte ist gültig, das Echo
  landet, Inky löst sich auf. Der Solver wirft nie über das Budget, `ink` und
  `par` bedeuten dasselbe wie vorher. Nur noch Inky übrig: Alpha 0,26,
  leichtes Zittern, die Wurfvorschau umrandet ihn rot gestrichelt („Das ist
  dein letztes Stück“). Kein Dialog, keine Sperre. Die Tinte steht als
  Tropfenreihe unter Inky und oben im Bild, letztes Zeichen ist Inky selbst
  (kleiner Helm). Tintensauger ohne Tinte löst auf.
- **R3, schlechte Würfe.** Auf Radiergummi oder Dornen, in etwas Tödliches
  oder aus dem Raum: gültig, Echo weg, Tinte verbraucht, der Takt dreht.
  Vorschau: rotes Kreuz am Landepunkt, „Dieses Echo geht verloren“.
- **Sechs Todes-Animationen** (unter 0,6 s): Pfütze (einsinken, zerfließen),
  Radiergummi (ruckweise weg, Krümel), Dornen (prall, dann Tropfen), Presse
  (platt), Abgrund (klein werden, hinab), Auflösen (ein Atemzug still, dann
  steigen Tropfen aus dem Umriss, der Rest sinkt zusammen). `phase1_tode.jpg`.
- **Karten.** Neu „Das letzte Stück“ (*Ohne Tinte wirfst du dich selbst: Inky
  löst sich auf.*) in w01_03_01: Der dritte Wurf löst auf, die Karte kommt
  wieder. Pfütze, Radiergummi und Presse nennen jetzt den Tod.
- **Prüfregeln.** T2 neu: Im Einführungsraum einer Gefahr muss man an ihr
  sterben können (wird nachgerechnet). D1 neu: Sperrzone, Tintenfresser oder
  Lichtfalle in einem Raum sind ein Fehler, bis ihre Todesart in `DEATH_OWN`
  des Animators steht.
- **Doku.** `DESIGN.md`, `LEGEND.md`, `DECISIONS.md`, `OPEN.md` (Release-Build).

**Alle 123 Räume neu gerechnet** (`tools/dev/rule_diff.py`): **In keinem Raum
haben sich par, Länge, Zahl der Minimallösungen, Tropfen oder geheimer
Ausgang geändert.** Kein Raum wurde unlösbar. 13 Räume haben mehr Zustände,
weil verlorene Würfe neue öffnen (alt → neu): w01_06_01 30→35, w01_06_02
9→11, w01_06_03 31→36, w01_12_04 212→261, w02_03_01 49→59, w02_03_02 36→42,
w02_03_03 61→77, w02_07_02 32→42, w02_09_03 152→200, w02_11_03 47→51,
w02_13_01 139→160, w03_03_01 25→28, w03_12_02 82→170. Median: 65 → 66.

**Tests, alle grün:** `test_death.py` (34 Fälle: R1 7 positiv / 7 negativ,
R2 4 / 4, R3 6 / 6), Parität (38 Spuren, 19 davon mit tödlichen Zügen),
`verify_all`, `test_extras`, `death_test` (9 Todesarten über
Touch-Ereignisse: Animation, Raum-Reset, Undo; dazu Wegsuche und Vorschau),
`replay_all`, `playthrough_all`, `flow_test`, `story_test`, `smoke_test`,
`room_flow_test`, `gesture_test`.
APK: `build/inkarus-r6-phase1.apk`, ohne die drei Dev-Level.

## 2. Was nicht fertig ist

- **`check_rooms`: 1 Fehler, nur markiert.** Welt 2, W6: Drittel-Mittel
  40,2 / 39,9 / 48,7. Die Scores von w02_03 sind mit den neuen Zuständen
  gestiegen, das erste Drittel liegt 0,3 über dem zweiten.
- **Die neuen Regeln beißen noch nicht.** Kein Raum hat eine neue Lösung;
  Räume ohne tödliche Zelle töten weiter nur durch Auflösen.
- **Kein Ton. Nicht am Gerät geprüft:** Ob das Zittern auffällt und die
  Tropfenreihe unter Inky lesbar ist, kenne ich nur vom Bildschirmfoto.

## 3. Abweichungen vom Plan

1. **Dornen töten nicht seitlich**, nur im Sturz, wie bisher. Seitlich
   tödlich wären Räume in Welt 2 unlösbar und die Dornen-Karte falsch.
2. **Presse und Lichtfalle sind unten fest** (ungerader Takt: Wand, Schritt
   ungültig). Tödlich ist der Schritt unter den offenen Stempel.
3. **Kein eigener Proberaum für R2.** Die Karte hängt am vorhandenen
   Turm-Raum w01_03_01; ein neuer Raum hätte Level 3 auf vier Räume gebracht.
4. **Keine Kontaktbögen:** Es hat sich kein Raum geändert, nur ein Header.

## 4. Fragen an die Regie

1. **Dornen:** seitlich passierbar lassen? *Vorschlag:* ja.
2. **W6 in Welt 2** jetzt reparieren oder mit Phase 3? *Vorschlag:* Phase 3.
3. **Presse:** Wer unter den offenen Stempel tritt, stirbt immer. Soll man
   in einem Takt hindurchkommen? *Vorschlag:* nein, sie bleibt Sperre.
4. **Tropfenreihe oben im Bild** zusätzlich zu der unter Inky: behalten?
   *Vorschlag:* ja, unter Inky ist sie auf dem Handy sehr klein.
