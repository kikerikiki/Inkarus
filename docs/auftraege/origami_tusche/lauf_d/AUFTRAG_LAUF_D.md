# Auftrag Lauf D: Spieltest-Korrekturen (Regeln, Steuerung, Räume)

Kiki hat Welt 3 und 4 am Handy gespielt. Dieser Lauf setzt sein Feedback um, soweit es ohne
neue Grafik geht. Die Grafik-Punkte (Ausgangstür, Pinselstriche, Bambus-Hintergrund,
Lichtkegel, Fächer, Windwellen, Nass-Anzeige, Klebestreifen, tintige Blöcke) kommen danach
als eigenes Paket der Regie in Lauf E. In Lauf D dafür nichts zeichnen.

Branch `redo/rooms`, weiter nach dem Endstand von Lauf C. Reihenfolge: Teil 1 bis 5.
**Ein Halt:** nach Teil 1 und 2, wenn mehr als zehn Räume von Welt 1 und 2 ihre Lösung, par
oder Falle ändern. Dann die Liste zeigen und warten. Sonst durcharbeiten.

Jede Regeländerung in `puzzle_rules.gd` und `solver.py` zugleich, mit Regelfällen und
Paritätsräumen. Entscheidungen in `docs/DECISIONS.md` unter „Lauf D“.

## Teil 1: Regeln

### 1.1 Wurf und Sog nicht durch geschlossene Ecken

`line_of_sight` prüft bei einem Diagonalschritt die beiden Eckzellen nicht. Ein Wurf geht
schräg zwischen zwei festen Zellen hindurch (w03_13_02: von 3,1 auf 2,2, obwohl 2,1 und
3,2 fest sind; w03_12_01: erster Zug). Das soll nicht gehen.

- Ein Diagonalschritt der Sichtlinie ist blockiert, wenn **beide** Eckzellen
  `(x+sx, y)` und `(x, y+sy)` fest sind. Fest heißt hier dasselbe wie sonst in der
  Sichtlinie, also auch ein liegendes Echo oder ein Block. Ist nur eine fest, bleibt der
  Wurf erlaubt.
- Gilt für Werfen, Zurückholen und die Wurfvorschau. Solche Ziele sind nicht antippbar.
- Die Regie hat das im Solver probeweise eingebaut. In Welt 3 und 4 werden damit genau
  sieben Räume unlösbar: w03_09_01, w03_11_01, w03_12_01, w03_13_02, w04_03_03, w04_04_02,
  w04_13_03. Welt 1 und 2 sind nicht gemessen.

### 1.2 Frosch wirft immer

Bisher: Ist der Bogen belegt, passiert nichts („zahmer Frosch“). Neu: **Der Frosch wirft
immer.** Was auf ihm landet, fliegt dieselbe Bahn, bis es anstößt.

- Bahn wie bisher: von der Zelle über dem Frosch `P` nach `(P.x+fd, P.y-1)`,
  `(P.x+2fd, P.y-1)`, Ziel `(P.x+3fd, P.y)`.
- Ist die nächste Zelle der Bahn belegt (fest, Objekt, Inky), endet der Flug in der
  letzten freien Zelle der Bahn, und von dort fällt der Flieger normal. Ist schon die
  erste Bahnzelle belegt, hüpft er nur und bleibt auf dem Frosch stehen, ohne neuen Wurf
  in derselben Aktion.
- Durchflogene Zellen wirken wie bisher (Tropfen, Tödliches). Ketten bis `FROG_JUMPS`.
- Gilt für Inky, Echos und Blöcke gleich.
- Die Karte „Ein Echo im Bogen zähmt ihn“ entfällt. Neue Karte: Der Flug endet am
  Hindernis, höchstens zwölf Wörter, Bild baut die Regie in Lauf E (bis dahin Platzhalter).

### 1.3 Frosch fliegt nicht durch Wände

In w03_06_02 und w03_07_03 sieht der Flug aus, als ginge er durch die Wand direkt vor dem
Landefeld (Zelle `(P.x+2fd, P.y)` ist fest). Neue Baubedingung in `check_rooms`, als
Fehler: Bei jedem Frosch, dessen Wurf in einer Lösung oder Falle vorkommt, ist die Zelle
`(P.x+2fd, P.y)` nicht fest. In beiden Räumen die Wand entfernen und den Raum neu prüfen.
Die Flug-Animation folgt den Bahnzellen und schneidet keine feste Zelle.

## Teil 2: Steuerung

Grundsatz für alles hier: **Ein Tipp ist ein Auftrag, kein Vorschlag.** Inky geht den
kürzesten Weg zum Ziel, Zelle für Zelle, ohne Rücksicht auf Takt, Trocknen oder Gefahr.

- **2.1 Kein Schutz vor dem Tod.** Führt der kürzeste Weg in eine Schere, die schnappt,
  ins Wasser oder in andere tödliche Zellen, geht Inky ihn trotzdem und stirbt dort.
  Tödliche Zellen sind als Ziel antippbar. Kein „kein sicherer Weg“.
- **2.2 Kein Warten von selbst.** Inky macht nie Extraschritte, damit eine Schere
  offen ist, ein Koi ankommt oder ein nasses Echo trocknet. Bisher läuft er dafür
  Umwege. Das fällt ganz weg, in allen vier Welten (auch Presse).
- **2.3 Frosch, Schiff, Koi antippen.** Ein Tipp auf einen Frosch, ein Schiff oder
  einen Koi heißt: geh auf die Zelle darüber. Der Tipp auf die Zelle darüber geht weiter.
- **2.4 Antippbar ist, was erreichbar ist.** Im Bonuslevel von Welt 3, Raum 3
  (w03_13_03) ist das Feld mit der Platte antippbar, das Feld rechts daneben nicht. Ursache
  finden und beheben: Jede Zelle, zu der es einen Weg gibt (auch einen tödlichen), ist
  antippbar. Bericht: was die Ursache war.

`flow_test`, `gesture_test` und die Wegsuche-Tests anpassen. Die Solver-Aktionen bleiben
einzelne Schritte, daran ändert sich nichts.

## Teil 3: Räume

Nach Teil 1 alle 164 Räume neu rechnen. Liste im Bericht: unlösbar geworden, par, Länge
oder Falle geändert. Dann reparieren, mit dem kleinsten Eingriff, der Idee, Irrweg und
Falle erhält. Geht das nicht, neu bauen (Bauplan, von Hand, ansehen, wie in Lauf C).

- **3.1 Ecken-Räume:** die sieben aus 1.1 und alle, die in Welt 1 und 2 dazukommen.
  w03_12_01: Der erste Wurf darf kein Wurf an Wänden vorbei sein, die Nische über der Tür
  muss vom Start aus offen einsehbar sein.
- **3.2 Frosch-Räume:** Alle Räume, deren Idee, Lösung oder Falle auf dem zahmen Frosch
  beruht (sicher: w03_05_03, w03_06_03, w03_09_01, Karte und Text von Level 5), bekommen
  eine neue Idee mit der Regel aus 1.2. Der Aufprall ist jetzt selbst ein Werkzeug: Ein
  Echo in der Bahn verkürzt den Flug.
- **3.3 Seidenpapier-Lehrraum (w03_07_01):** Er ist zu leicht. Eine kleine Aufgabe
  einbauen, bei der man über das Papier nachdenken muss, mit echter Falle. Er bleibt der
  leichteste Raum des Levels.
- **3.4 Löcher ohne Zweck:** In manchen Räumen gibt es offene Zellen in der Wand, die man
  nie erreicht und die nichts tun. Für alle 164 Räume ermitteln: offene Zellen, die in
  keinem erreichbaren Zustand von Inky, einem Objekt, einem Wurf, einer Flugbahn, einem
  Strich oder einer Sichtlinie berührt werden. Diese mit Wand füllen. In Welt 1 und 2 nur,
  wenn Lösung, par, Länge und Falle gleich bleiben. Zahl je Welt im Bericht.
- **3.5 Bonuslevel nur mit Bekanntem:** Ein Bonuslevel darf nur Mechaniken enthalten, die
  an der Stelle, an der es sich öffnet, schon erklärt sind. Jetzt öffnet w03_13 nach Level
  6, enthält aber die Schere (Level 8). w04_13 öffnet nach Level 7, enthält aber Bambus
  (Level 8). Lösung nach dieser Rangfolge: den geheimen Ausgang in ein späteres Level
  verlegen, in dem alle Mechaniken des Bonuslevels bekannt sind; wenn das nicht passt,
  die Bonusräume mit bekannten Mechaniken neu bauen. Die Header-Umkehrung selbst ist die
  eine neue Idee des Bonuslevels und bleibt erlaubt, mit eigener Karte im ersten Raum.
  Neue Prüfung in `check_rooms` (Fehler), auch für Welt 1 und 2.
- **3.6 Geheimer Ausgang ist schwerer:** In jedem Raum mit geheimem Ausgang gilt
  `secret_par > par`, oder bei gleichem par eine längere Lösung, die die Idee des Raums
  zweimal verlangt. Jetzt verletzt: w03_06_03 (secret_par 1, par 2). Alle vier Welten
  prüfen, neue Prüfung in `check_rooms` (Fehler).
- **3.7 Takt ohne Mitzählen:** Kiki empfand den Koi als mühsam. Nach 2.2 muss der Spieler
  selbst warten. Jeden Koi-, Scheren- und Bambus-Raum darauf ansehen: Der Takt muss am
  Bild ablesbar sein (Schere schraffiert, Koi mit Richtung), und außer in den als
  Takt-Rätsel geführten Räumen gibt es am Ufer Platz für zwei Schritte hin und her.
  w04_10_02 und w04_07_03 einzeln begründen oder entschärfen.

Danach Raumtexte, `LEVELS.md`, Karten und `solutions.json` nachziehen. Welt-Kurve und
Finale-Gewichte wie in Lauf C prüfen.

## Teil 4: Darstellung ohne neue Grafik

- **4.1 Seidenpapier:** Beim Wurf erscheint das Echo sofort unter dem Papier, bevor die
  Wurf-Animation fertig ist. Reihenfolge richtigstellen: Flug, Aufprall, Papier reißt, erst
  dann fällt das Echo.
- **4.2 Koi ganz im Wasser:** Der Koi schwimmt jetzt halb über der Wasserlinie. Er liegt
  ganz im Wasser, nur der Rücken schaut heraus. Was auf ihm steht, steht bündig auf dem
  Rücken.
- **4.3 Hinweiskarten oben in der Mitte:** Die Erklärkarten erscheinen immer oben mittig,
  unter dem Kopf des Raums, in jeder Welt gleich. Mehrere Karten nacheinander an derselben
  Stelle, nicht nebeneinander. Den Klebestreifen dazu liefert die Regie in Lauf E.
- **4.4 Blöcke und Brocken im Wasser:** Sie verschwinden jetzt schlagartig. Stattdessen
  lösen sie sich auf: kurz einsinken, dann zerlaufen in Tinte (vorhandene Tinten-Effekte
  nutzen), etwa 0,4 s. Regel unverändert.
- **4.5 Windpfeile:** bleiben bis Lauf E, die Regie liefert Windwellen.

## Teil 5: Prüfen und Bericht

Grün sein müssen dieselben Tests wie nach Lauf C, dazu die neuen Prüfungen aus 1.3, 3.5
und 3.6. APK bauen. Für iOS gilt: Stand nach `redo/rooms` pushen ist freigegeben, damit
Kiki den Codemagic-Workflow starten kann.

Bericht:

- Liste aus Teil 3 (alle Räume mit Änderung, je Welt), neue und ersetzte Räume als Tabelle
  wie in Lauf C (alt und neu, Irrweg, Gedanke).
- Welt 1 und 2: jede Änderung einzeln begründet.
- Ursache von 2.4.
- Zahl der gefüllten Löcher je Welt (3.4).
- Wohin die geheimen Ausgänge gewandert sind (3.5) und die secret_par aller vier (3.6).
- Bilder: Froschflug mit Aufprall, Koi im Wasser, Karte oben mittig, Block löst sich auf,
  je ein neuer Raum.
- Regeln, die sich als schlecht erweisen, mit Beleg und Vorschlag. Nicht stillschweigend
  ändern.

Dann Halt.
