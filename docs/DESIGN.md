# Inkarus — Design (finale Regeln)

Ein Puzzle-Spiel für Touch, Portrait, eine Hand. Der Spieler ist Inky, ein
Tintenwesen, das Teile von sich selbst in die Welt wirft, um sie begehbar zu
machen — und sie wieder in sich aufsaugt.

## Pillars

1. **Das Echo ist ein Teil von dir** (oberster Pillar, Nachtrag): Echos
   entstehen sichtbar aus dem Player (Wurfbogen), kehren sichtbar zurück
   (Saugstrom), und das Budget ist am Player selbst ablesbar (er wird blasser
   und schmaler, je mehr von ihm in der Welt steckt; Alpha 1.0→0.35, nie
   unter 0.3, Tween 0,15 s über das `Ink.changed`-Signal).
2. Ein Screen, ein Puzzle — kein Scrolling, Grid max. 10×14 Zellen à 72 px.
3. Direkte Manipulation — Tap läuft, Ziehen bewegt Tinte.
4. Denken statt Reflexe — das Spiel ist vollständig diskret, keine Zeit im
   Scoring, keine Timing-Fenster.
5. Nulltoleranz beim Neustart — Reset ist Zustands-Neuaufbau, kein Reload.
6. Tinte ist Budget, nicht Leben.
7. Unterbrechbar — Menü-Button immer da, kein laufender Zustand geht verloren.

## Steuerung (ein Daumen)

1. **Tippen** auf eine erreichbare Zelle läuft dorthin. Ein Tap verbraucht
   oder holt niemals Tinte, auch innerhalb der Wurfreichweite.
2. **Vom Ritter zum Ziel ziehen und loslassen** wirft. Live-Vorschau zeigt
   Ziel, Landeposition und konkrete Ablehnungsgründe.
3. **Vom Echo zurück zum Ritter ziehen** saugt, wenn Reichweite und Sicht
   passen. Ein Tap auf eine trockene Statue läuft auf sie hinauf.
4. Loslassen außerhalb des Feldes oder Abbruch durch das Betriebssystem
   verändert nichts. Ablehnungen erklären den Grund und kosten nichts.

Gültige Wurfziele erscheinen beim Ansetzen einer Wurfgeste. Restart unten
mittig und Menü oben links halten Abstand zu den Displayrändern.
Desktop-Zweitbelegung: A/D Schritt, R Restart.
Entscheidung und Tests: [GESTURE_TEST.md](GESTURE_TEST.md).

## Die Regeln (verbindlich, vom Solver gespiegelt)

**Bewegung.** Zellweise links/rechts. Stufen von genau 1 Zelle hoch
(Ziel-Zelle fest + Kopffreiheit). Fallen beliebig tief, ohne Schaden. Kein
Sprung über Lücken. Tödliche Zellen sind nicht begehbar — hineinFALLEN tötet.

**Werfen.** Ziel muss frei, in Manhattan-Reichweite (Standard 3, pro Level
per `radius:` änderbar) und in Sichtlinie (Bresenham, Endpunkte frei) sein.
Kein direktes Ziel: Ausgang, tödliche Zellen, Druckplatten (Echos landen dort
durch Fallen), der Player selbst. Das Echo fällt vom Ziel senkrecht, bis es
aufliegt. Ohne `wet: on` entsteht eine tragfähige Statue. Mit `wet: on`
entsteht zunächst ein schiebbares, noch nicht besteigbares Echo; es trocknet
nach `wet_actions` Aktionen (Lampe kann sofort trocknen). Blau/Tropfen zeigen
nass, eine feste Figur mit geradem Sockel zeigt trocken. Ein Wurf, der
den Ausgang blockieren, in einer tödlichen Zelle enden, aus dem Level fallen
oder auf dem Player landen würde, ist ungültig (und wird nie angeboten).

**Zurücksaugen.** Echo zum Ritter ziehen: nur in Reichweite + Sichtlinie (gleiche
Regeln wie Werfen). Budget kommt vollständig zurück. Das ist der wichtigste
Komfort-Hebel — und ab Welt 1 Level 9 selbst Puzzle-Mechanik (Recycling).

**Statuen.** Fest, begehbar, stapelbar, drücken Druckplatten, blockieren
Sichtlinien, unterliegen der Schwerkraft: verschwindet die Stütze, fallen sie
(in Wasser: füllen es; in tödliche Zellen oder aus dem Level: verloren,
Budget bleibt verbraucht).

**Platten und Türen.** Zwei Gruppen: `P`→`D`, `Q`→`F`. Eine Platte ist
gedrückt, solange Player oder Statue darauf steht. Türen der Gruppe sind
offen, solange irgendeine Platte gedrückt ist — oder solange jemand in der
Türzelle steht (kein Quetschen, keine dritte Todesart). Türen im Boden sind
Falltüren. Türen brauchen 2 Zellen Rahmen, sonst sind sie übersteigbar —
das ist keine Regel, sondern Levelbau-Wissen (der Solver deckt Verstöße auf).

**Pfützen (Welt 2).** Für den Player tödlich (hineinfallen). Ein Echo, das
hineingerät — geworfen oder gefallen — füllt die Pfütze dauerhaft zu festem
Boden. Das Budget bleibt für immer verbraucht; gefüllte Pfützen blocken wie
Wände, auch Sichtlinien.

**Tod und Neustart.** Genau zwei Todesarten: tödliche Zelle (durch Fallen
erreicht) und aus dem Level fallen. Tod = 0,1 s Flackern + sofortiger
Zustands-Reset (Positionen, Echos, Budget, Schalter). Kein Game-Over-Screen.

**Schwerkraft-Auflösung.** Nach jeder Aktion bis zum Fixpunkt: Statuen von
unten nach oben, dann der Player; Türzustände wirken sofort (Kettenreaktionen
wie "Platte gedrückt → Falltür öffnet → Statue fällt → nächste Platte" sind
gewollt und solver-verifiziert).

## Scoring

- 3 Sterne: mit par gelöst. 2 Sterne: par+1. 1 Stern: gelöst.
- Gemessen wird der **Peak gleichzeitig verbrauchter Echos** eines
  Durchgangs (Opfer zählen dauerhaft, Zurücksaugen senkt den aktuellen
  Verbrauch, aber nie den Peak). Tod setzt den Zähler zurück.
- Zeit wird nirgends gemessen, gespeichert oder bewertet.
- `ink` (Budget) ist par oder par+1 — mit vollem Budget ist daher praktisch
  immer mindestens 2 Sterne drin; die 1-Stern-Stufe existiert als Boden.
- par ist per Definition die Solver-Minimallösung (`verify_all` erzwingt das).

## Balance-Stellschrauben

Pro Level im Header: `par`, `ink`, `radius`. Global in `PuzzleGrid.CELL_SIZE`
und den Animationszeiten in `puzzle_level.gd` (Schritt 0,09 s, Wurf 0,2 s,
Saugen 0,18 s). Fortschritt: erstes Level jeder Welt frei, danach linear.
