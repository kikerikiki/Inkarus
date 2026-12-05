# Auftrag Lauf E: Grafik aus dem Spieltest

Zweiter Teil von Kikis Feedback: alles, was neue Grafik braucht. Voraussetzung ist der
Endstand von Lauf D. Regeln und Räume werden hier **nicht** geändert, nur Darstellung.
Branch `redo/rooms`. Kein Halt dazwischen.

Alle Streifen liegen in `grafik/objekte/`, 144 x 144 je Bild, Bildzahl und Tempo in
`meta.json`. Vorschau im Ordner `vorschau/`.

## 1. Ausgang

`ausgang.png` (6 Bilder, Schleife) ersetzt die normale Ausgangstür in **allen vier
Welten**: ein Torbogen aus einem Pinselzug, innen warmes Papier, darin ein blauer Wirbel aus
Tusche, der sich dreht. Keine Pfeile mehr in der Tür. Der geheime Ausgang bleibt, wie er ist. Kein zusätzlicher
Leuchtkranz aus dem Code dahinter.

## 2. Pinselstriche

Kiki: Echos schweben bei den Strichen in der Luft, die Pfeile sitzen nicht mittig, die
Striche sollen schöner sein und so aussehen, als würde das Echo verstrichen.

- `pinselpunkt_rechts.png`, `pinselpunkt_hoch.png` (4 Bilder, Schleife): Kreis und Pfeil
  sind jetzt genau mittig. Unten im Bild liegt ein kurzer **Sockelstrich** (Zeile 134 von
  144). Ein Echo im Pinselpunkt steht mit den Füßen auf diesem Sockel, auch wenn darunter
  Luft ist. So schwebt nichts mehr. Links und unten: spiegeln und drehen wie bisher.
- `strich_waagerecht.png` (3 Bilder: Anfang, Mitte kachelbar, Ende): Das Bild ist die
  Zelle, **nicht mehr beschneiden**. Die dunkle Trittkante liegt auf Zeile 9 von 144.
  Diese Zeile gehört auf die Oberkante der Zelle: Inky und Echos stehen bündig darauf.
  Ein Strich über eine Zelle nimmt nur das Endbild. Nach links spiegeln.
- `strich_ansatz.png` (1 Bild): liegt in der Pinselpunkt-Zelle **über** dem Echo, solange
  sein Strich liegt. Der Schwung zieht die Tinte aus dem Echo in den Strich. Nach links
  spiegeln. Beim Aufziehen (0,25 s) zuerst der Ansatz, dann die Zellen der Reihe nach.
  Beim Strich nach oben um 90 Grad gedreht, der Ansatz zeigt dann zur Leiter.
- `strich_leiter.png` (3 Bilder: unten, Mitte kachelbar, oben): Der Strich nach oben ist
  jetzt ein Bambushalm aus Tusche, die Knoten mit ihren kurzen Zweigen sind die Sprossen.
  Er ersetzt die bisherige Leiter aus Tusche. Im Raum prüfen, dass man ihn nicht mit dem
  echten Bambus (grün, dicker, wächst) verwechselt, und im Bericht ein Bild von beiden
  nebeneinander zeigen.
- Die Vorschau eines Strichs beim Zielen benutzt dieselben Bilder, halb durchsichtig.

## 3. Lichtkegel der Laterne

`lichtkegel.png` (3 Bilder: oben, Mitte kachelbar, unten) ersetzt die helle Fläche unter
der Laterne. Oben direkt unter der Laterne, unten in der letzten beleuchteten Zelle (mit
Lichtfleck am Boden), dazwischen die Mitte. Ist nur eine Zelle beleuchtet: nur „unten“.
Normal überblenden, nicht additiv. Der Kegel liegt hinter Inky, Echos und Objekten und
vor dem Raumhintergrund. Die Regel (welche Zellen Licht haben) bleibt.

## 4. Fächer und Wind

- `faecher.png` (6 Bilder, Schleife, 10 je Sekunde): Der Fächer fächelt jetzt, er schlägt
  auf und ab und macht so den Wind. Bläst nach links, für rechts spiegeln. Er liegt ganz
  in seiner Zelle. Die Windwellen starten bevorzugt vor dem Fächer. Prüfen, dass er weder vom Raumrand noch vom Bildschirmrand
  abgeschnitten wird, in jedem Wind-Raum.
- `windwelle.png` (6 Bilder, einmal) ersetzt die Windpfeile in **allen Welten**: Alle 0,4
  bis 0,9 s erscheint an einer zufälligen freien Stelle im Raum eine Welle, zieht während
  ihrer sechs Bilder etwa anderthalb Zellen in Windrichtung und verschwindet. Höchstens
  sechs zugleich. Für Wind nach links spiegeln. Keine Pfeile mehr, auch nicht in der
  Erklärkarte zum Wind (dort eine Welle statt des Pfeils).

## 5. Nass-Anzeige

`nass_anzeige.png` (3 Bilder) ersetzt die bisherige Anzeige am nassen Echo. Das Schildchen
sitzt mittig über dem Kopf des Echos und verdeckt es nicht.

- Die Tropfen sind schwarz wie Tinte, nicht blau.
- Bild 1: noch zwei Aktionen nass. Bild 2: noch eine. Bei anderen `wet_actions` so viele
  Tropfen voll, wie Aktionen fehlen (höchstens zwei Tropfen gezeigt).
- Bild 3: 0,3 s lang in dem Moment, in dem es trocknet, dann weg.
- Die Tropfenreihe oben im Kopf bleibt wie in Lauf C.

## 6. Klebestreifen an den Hinweiskarten

`grafik/tixo/tixo_1.png` bis `tixo_3.png` (200 x 64). Jede Hinweiskarte (seit Lauf D oben
mittig) bekommt einen Streifen: mittig an der Oberkante, halb über dem Kartenrand, die
Variante zufällig. Beim Erscheinen klebt die Karte fest: Karte fällt 0,12 s leicht ein
(Maßstab 1,06 auf 1), der Streifen kommt in den letzten 0,05 s dazu. Vorschau:
`karte_mit_tixo.jpg`.

## 7. Blöcke und Brocken aus Tusche

- `schiebeblock.png` (1 Bild) und `brocken.png` (6 Bilder, rollt) ersetzen Kiste und Stein
  in **allen Welten**. Die hellen Pfeile am Block bleiben das Zeichen für „schiebbar“.
- `aufloesen.png` (6 Bilder, einmal, 14 Bilder je Sekunde) ersetzt die Übergangslösung aus
  Lauf D (4.4): Fällt ein Block oder Brocken ins Wasser, verschwindet sein Bild sofort und
  dieser Streifen läuft an der Wasserzelle ab.
- Erklärkarten und Titelbild, die die alte Kiste zeigen, nachziehen.

## 8. Bambus im Hintergrund

`grafik/hintergrund/w4_2_mitte.png` ersetzt die mittlere Ebene von Welt 4, im Raum und in
der Levelauswahl. Die Halme sind jetzt gerade Linien, die Knoten sitzen nicht mehr
versetzt. Gleiche Größe, gleiche Parallaxe.

## 9. Frosch-Karte

`grafik/karten/karte_frosch_aufprall.png` ist das Bild zur neuen Karte aus Lauf D (1.2):
Der Flug endet am Hindernis. Ersetzt den Platzhalter.

## 10. Prüfen und Bericht

Dieselben Tests wie nach Lauf D müssen grün sein, `safe_area_test` und die Bild-Tests
angepasst. APK bauen, nach `redo/rooms` pushen (freigegeben).

Bericht kurz, mit Bildern: Ausgang in jeder Welt, Strich mit Echo (waagerecht, eine
Zelle, nach oben, Pinselpunkt in der Luft), Lichtkegel, Fächer links und rechts,
Windwellen, nasses Echo mit Anzeige, Karte mit Klebestreifen, Block und Brocken und das
Auflösen, Levelauswahl Welt 4. Dazu: was nicht passt oder im Raum schlecht aussieht.
Nicht stillschweigend abweichen.

Dann Halt.
