# Runde 6, Phase 4: Auftrag für den Umbau einer Welt

Dieses Blatt ist für die Instanz, die EINE Welt in frischem Kontext umbaut.
Es fasst zusammen, was die Regie (eine zweite Claude-Instanz, die plant und
abnimmt) verlangt, wie die Werkzeuge gehen und was der Pilot gelehrt hat.
Vorbild für Stil und Tiefe: `docs/reports/R6_phase3_raeume.md` (die neun
Pilot-Räume) und `docs/reports/R6_phase3.md`.

## Rahmen

- Repo `C:\dev\Inkarus`, Branch `redo/rooms`, nie `main`. Nie `git add -A`
  über das ganze Repo (in `build/` liegen fremde Dateien).
- Godot 4.6.1: `C:\Users\07080\Godot\current\Godot_v4.6.1-stable_win64.exe`.
  In der Bash immer `python`, nie `python3`. Lange Läufe (über 2 Minuten) im
  Hintergrund starten.
- Regeln stehen doppelt: `game/scripts/puzzle/puzzle_rules.gd` und
  `tools/solver/solver.py`. Wer eine Regel ändert, ändert beide und fährt die
  Parität. **Für den Raumbau sollen die Regeln nicht geändert werden.**
- `game/data/story.json` (Fetzen-Texte) ist wörtlich von Kiki: nicht ändern.
  Die Fetzen bleiben an ihren Leveln, sofern die Mechanik noch vorkommt,
  sonst innerhalb der Welt tauschen.
- Ehrlich berichten. Ein ehrlich verfehlter Zielwert ist besser als ein
  erschummelter. Wenn ein Wert nur zu erreichen ist, indem der Raum
  schlechter wird (länger ohne neuen Gedanken, leerer, unübersichtlicher),
  verfehle ihn und sag es.

## Was umgebaut wird

- Eine Welt hat 13 Level: 11 normale (3 Räume), Abschlusslevel 12 (5 Räume),
  Bonuslevel 13 (3 Räume). Quelle ist der Bauplan
  `game/levels/plans/w0N.txt`; Raumdateien nie von Hand ändern.
- Welt 1: Level 1 bis 3 bleiben sanft und werden nur an die neuen Regeln
  angepasst (Regel D). Level 5 ist der Pilot und bleibt.
- Welt 2: Level 6 ist der Pilot; **w02_06_01 wird ersetzt** (in diesem Level
  bestrafen sonst drei Räume denselben Reflex „schieb den Brocken“).
- Welt 3: Level 8 ist der Pilot und bleibt.
- Die vier notdürftig reparierten Dornen-Räume (w02_03_01, w02_03_02,
  w02_07_02, w02_09_03) werden ersetzt. Keine Gefahr hängt in der Luft.
- Pilot-Räume dürfen ersetzt werden, wenn du Besseres findest oder ihr Level
  sonst die Zielwerte verfehlt (zum Beispiel die Höhen-Regel B).

## Wie ein Raum entsteht: vom Irrweg her

1. **Irrweg-Satz zuerst:** „Der Spieler wird X versuchen, und das scheitert,
   weil Y.“ X ist das, was jeder vernünftige Mensch zuerst probiert. Prüfe
   es, indem du den Raum ansiehst, ohne die Lösung im Kopf zu haben: Wohin
   zeigt der Raum?
2. **Gedanke:** „Erst wenn er Z begreift, geht es.“ Eine Einsicht, keine
   längere Kette.
3. **Strafe:** Tod, verlorene Tinte oder eine Sackgasse, die man sieht.
4. Erst dann das Raster. Viele Varianten erzeugen und mit dem Solver
   filtern; von Hand und nach Aussehen wählen.

Werkzeugkasten: Reihenfolge zählt. Etwas nicht zurückholen dürfen. Etwas
absichtlich opfern. Gefahr als Werkzeug (gefüllte Pfütze als einziger Boden,
Dornen räumen weg, was im Weg steht). Knappheit (ink == par). Zwei
Mechaniken stören sich. Umdeutung. Der sichere Weg ist der falsche.
**Nicht erlaubt als Schwierigkeit:** dieselbe Handlung wiederholen, im Kopf
mitzählen, Dinge, die man nicht sehen kann, reine Länge.

Bevorzugt wird der Tod in der MITTE einer Lösung, aus einer Fehleinschätzung
(falsche Reihenfolge, zu früh losgegangen, Stütze weggeholt). Ein erster
Zug, der sofort tötet: höchstens zweimal pro Welt.

## Zielwerte pro Level (`check_challenge.py --targets`)

Zustände zählen OHNE Tropfen. „x von 3“ ist ein Anteil der gezählten Räume.

| | Welt 1 | Welt 2 | Welt 3 |
|---|---|---|---|
| Zustände, Untergrenze pro Raum | 100 | 200 | 300 |
| Zustände, Median des Levels | 160 | 400 | 550 |
| Räume mit deadly_steps > 0 | 2 von 3 | 3 von 3 | 3 von 3 |
| Räume mit route_danger ≥ 2 | 2 von 3 | 2 von 3 | 3 von 3 |
| Räume mit route_danger ≥ 3 | 1 | 1 | 1 |
| Falle von Hand, tot oder unlösbar | 2 von 3 | 2 von 3 | 3 von 3 |
| Räume mit verlierbarer Tinte | 1 von 3 | 2 von 3 | 2 von 3 |
| Sackgassen-Anteil, Median | ab 0,15 | ab 0,20 | ab 0,25 |
| par | 1× par 2 | 2× par 2 | 1× par 3 |
| ink == par | 1 von 3 | 3 von 3 | 3 von 3 |
| Länge der Lösung | 6 bis 14 | 8 bis 16 | 8 bis 16 |
| Minimallösungen | höchstens 2 in jedem Raum | | |

- **Warnung der Regie:** Zustände lassen sich aufblasen, indem man den Raum
  größer und leerer macht. Das ist verboten; die Sackgassen-Quote fängt es
  ab. Zustände sind eine Untergrenze, kein Ziel. Das Ziel ist der Irrweg.
- **Regel C, Lehrraum:** Raum 1 eines Levels, das eine Mechanik einführt
  (er trägt `note`), bleibt ein Lehrraum. Für ihn gilt nur: mindestens par 1,
  die Gefahr ist sichtbar, man kann an ihr sterben. Die Zielwerte gelten für
  Raum 2 und 3.
- **Regel E, Steigerung:** Level 4 bis 6 auf Pilot-Niveau, Level 7 bis 11
  darüber, das Abschlusslevel am schwersten, das Bonuslevel knapp darunter.
  Über die Welten steigt es weiter. Schwerer heißt: mehr Gedanke pro Raum,
  nicht mehr Aktionen. Das Finale w03_12 bleibt das schwerste Level des
  Spiels; sein letzter Raum endet weiter damit, dass ein Echo im Licht
  zurückbleibt (`check_rooms` A4).

## Weitere Pflichten

- **A, Irrweg-Vielfalt:** Jeder Raum nennt im Bauplan `! art:` eine Art aus
  `check_rooms.ARTEN` (neue Arten dort eintragen). Innerhalb eines Levels
  keine Art zweimal, pro Welt keine öfter als achtmal.
- **B, Räume mit Höhe:** Pro Level mindestens ein Raum mit begehbarem Boden
  auf drei verschiedenen Höhen (`heights` in `check_challenge`). Über die
  Welt verteilt Schächte, Türme und Räume, die höher sind als breit. Keine
  Füllblöcke aus Wand, nur damit das Raster rechteckig ist: Gib dem Raum
  die Form, die er braucht. Höchstens 10 breit und 14 hoch.
- **F, Zeitzünder:** Ein nasses Echo zeigt seine Restzeit als Tropfen (ist
  gebaut). Kein Raum verlangt, im Kopf zu zählen.
- **G, Mechaniken:** Die Presse fliegt aus Welt 3, wenn sie keinen Raum mit
  echtem Irrweg trägt (für Inky ist sie nie passierbar). Fresser, Lichtfalle,
  Sperrzone, Zahnrad, Sauger und Magnet dürfen zurückkommen, wo sie einen
  tragen. Jede Mechanik im Spiel braucht Einführungsraum, Erklärkarte
  (`game/data/notes.json`, höchstens 10 Wörter) und eigene Todes-Animation
  (`level_animator.gd`, `DEATH_OWN`; `check_rooms` D1 verbietet Sperrzone,
  Fresser und Lichtfalle, solange sie keine haben).
- **H:** Genau ein Tropfen `*` pro Level, verdient (`drop_extra`; Platz
  suchen mit `tools/dev/drop_scan.py`). Genau ein geheimer Ausgang `X` pro
  Welt in einem normalen Level, dazu das Bonuslevel. Silhouetten-, Duplikat-
  und Kartenregeln aus `check_rooms` gelten weiter.
- **J:** Jede Gefahr steht auf dem Boden, an einer Wand oder an der Decke.

## Werkzeuge

- Entwürfe messen, ohne sie ins Spiel zu schreiben:
  `python tools/dev/pilot_lab.py <datei> [nummer]`. Datei im Bauplan-Format,
  Blöcke durch Leerzeile getrennt (`-- Name`, `@ par 2 ink 2 trap 3,3`,
  Raster). Nass ist `wet` (ohne „on“), Dauernass `wetlock`.
- Raum im Bauplan (`game/levels/plans/w0N.txt`):

      -- Ideenzeile
      ! irrweg: Der Spieler …
      ! gedanke: …
      ! strafe: …
      ! art: reihenfolge
      @ par 2 ink 2 trap 3,3
      ##########
      …

  `trap x,y` = erster Zug des Irrwegs als Wurf auf die Zelle; `trap mx,y` =
  als Schritt in Richtung der Zelle. Als Falle zählt nur `trap_kind` „tot“
  oder „unlösbar“. Weitere Optionen: `note <karte>`, `demo x,y`,
  `hint throw x,y`, `radius 2`, `wind -1`, `wet`.
- Blöcke ersetzen: `python tools/dev/plan_edit.py <plan> <patch>` (Blöcke mit
  `%%` getrennt, erste Zeile = Anfang der ALTEN Ideenzeile). Dann
  `python tools/solver/mkrooms.py game/levels/plans/w0N.txt`.
- Prüfen: `python tools/solver/check_rooms.py [--report]` (0 Fehler ist
  Pflicht; Warnungen W4, W6, A1, A2, A5, I4 sind bis zum Schluss erlaubt),
  `python tools/solver/check_challenge.py --targets w0N` (Zielwerte pro
  Level), `python tools/solver/room_lab.py <raumdatei> --trace`,
  `python tools/dev/shape_check.py w0N`.
- Nach dem Bau: `python tools/solver/export_solutions.py`,
  `python tools/solver/make_levels_md.py`, `python tools/solver/verify_all.py`,
  Parität (`parity_dump.gd`, dann `python tools/solver/parity_check.py`),
  und mit Godot (`"$G" --headless --path game --script res://../tools/dev/<t>.gd`):
  `replay_all`, `playthrough_all` (rund 15 Minuten, im Hintergrund),
  `death_test`, `smoke_test`, `room_flow_test`, `gesture_test`, `story_test`,
  `flow_test`. Nach neuen Skript-Klassen erst `--headless --path game --import`.
- Bilder: `"$G" --path game --script res://../tools/dev/contact_sheets.gd -- <marke>`
  (braucht ein Fenster, schreibt `build/shots/rooms/`). Sieh dir die Bögen an.

## Was der Pilot über die Regeln gelehrt hat

- Stufe hoch geht genau 1 Zelle und braucht Kopffreiheit ÜBER Inky. Eine
  1 hohe Wand ist eine freie Stufe. Fallen ist beliebig tief und harmlos.
- Über einer Tür `D`/`F` gehört ein Rahmen aus Wand, sonst steigt Inky
  darüber. Eine Tür im Boden ist eine Falltür; eine geschlossene ist Brücke.
- Wurfweite 3 (Manhattan), Sichtlinie nötig. Objekte (Echo, Block, Brocken)
  blockieren die Sichtlinie: An einem Brocken vorbei wirft man nicht.
- Platte: kein direktes Wurfziel, man wirft auf die Zelle darüber. Eine
  Wand über der Platte verhindert das.
- Pfütze `~` und Sand `a` sind Bodenzellen. Ein Echo darin wird fester
  Boden, die Tinte bleibt gebunden. Block und Brocken versinken spurlos.
- Dornen `^` töten immer, auch seitlich; Echos darauf sind verloren.
- Brocken `O` rollt nach dem Anschieben, bis etwas ihn aufhält; Inky steht
  danach in seiner Startzelle. Von der Seite steigt man nie auf Block oder
  Brocken, mit einem Echo als Stufe geht man oben hinüber.
- Nass (`wet`): 2 Aktionen schiebbar, nicht besteigbar, drückt keine Platte;
  von einer gleich hohen Stufe aus kann man darüber GEHEN. Papier `p` trägt
  Inky, Block und nasses Echo; ein trockenes Echo bricht durch. Die Lampe
  trocknet sofort, wirkt aber erst mit der nächsten Aktion auf Türen.
- Presse `z` und Lichtfalle `L`: bei ungeradem Takt fest, bei geradem offen
  und tödlich für den, der hineingeht.
- Ein erster Zug, der „unlösbar“ macht, muss unumkehrbar sein: füllen,
  stopfen, schieben, hinunterspringen. Würfe sind rückholbar.
- „Tot“ im ersten Zug geht ehrlich nur über eine Falltür unter dem Start.
- Der Tropfen ist eingesammelt, sobald Inky die Zelle betritt ODER
  hindurchfällt. Liegt er neben einer Kante auf gleicher Höhe, ist er nur
  ein Umweg und nicht verdient.

## Abgabe pro Welt

1. Alle Level der Welt (außer den oben ausgenommenen) vom Irrweg her gebaut.
2. `check_rooms` 0 Fehler, alle Tests oben grün.
3. `docs/reports/R6_phase4_welt<N>.md`, höchstens 15 Zeilen: Zahlen (wie
   viele Level die Zielwerte treffen), die fünf schwächsten Räume mit einem
   Satz warum, was verfehlt wurde.
4. Commit auf `redo/rooms`, Nachricht englisch, letzte Zeile
   `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
5. Wenn die Welt die Zielwerte deutlich verfehlt und du keinen Weg siehst:
   anhalten und genau das berichten, statt weiterzumachen.
