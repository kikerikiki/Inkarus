# Auftrag Lauf F: Nacharbeit zu Lauf D und E

Lauf D und E sind abgenommen. Lauf F setzt die Antworten der Regie auf die offenen Fragen
um und behebt, was in Lauf E im Raum schlecht aussah. Danach spielt Kiki wieder.

Branch `redo/rooms`, weiter nach dem Endstand von Lauf E. Kein Halt dazwischen. Welt 1 und
2 bleiben in Lösung, par, Länge und Falle unverändert, außer wo Punkt 1.5 Zellen
zurücknimmt.

## Teil 1: Antworten auf die Fragen aus Lauf D

| Nr | Frage | Entscheidung |
|---|---|---|
| 1.1 | Ecken aus Objekten (Echo, Block) | **Bleibt streng.** Echo und Block zählen weiter als Ecke. Keine Änderung. |
| 1.2 | Froschbahn prüft keine Ecken | **Ja.** Sind beim ersten Bahnschritt `P → (P.x+fd, P.y-1)` beide Eckzellen fest, ist es ein Hüpfer. Dasselbe beim letzten Schritt zum Ziel: Sind beide Ecken fest, endet der Flug davor. In `puzzle_rules.gd` und `solver.py` zugleich, mit Regelfall und Paritätsraum. |
| 1.3 | F1 bei kurzen Flügen | F1 gilt nur für Flüge, die die zweite Bahnzelle erreichen. Der Frosch in w03_12_03 darf zurück, wenn der Raum damit besser wird; sonst bleibt er. |
| 1.4 | W6 als strenge Kette | W6 wird Warnung statt Fehler. Kein Raum wird mehr nur für den Median angefasst. |
| 1.5 | Kerben in Decken durch 3.4 | Nur Taschen füllen, die ganz von Wand umgeben sind oder am Raumrand liegen. Füllungen, die eine glatte Decke oder Wand kerbig gemacht haben (sicher: w01_09_02), zurücknehmen. Jeden der 31 gefüllten Räume am Bild prüfen. |
| 1.6 | G6 „Idee zweimal“ | So wie gebaut genügt es. G6 prüft weiter nur `secret_par > par` oder die längere Lösung. w03_11_03 (geheim kürzer, aber drei Echos) ist in Ordnung. |

Nach 1.2 alle 164 Räume neu rechnen. Ändert sich ein Raum, reparieren wie in Lauf D und
im Bericht nennen.

## Teil 2: Was in Lauf E schlecht aussah

Neue Streifen in `grafik/objekte/`, 144 x 144 je Bild.

- **2.1 Lichtkegel:** `lichtkegel.png` (3 Bilder wie bisher) ist kräftiger und hat eine
  helle Kante, damit man sieht, wie weit das Licht reicht. Ersetzt den aus Lauf E. Die
  Streckung des oberen Stücks bleibt. In einem echten Lampenraum prüfen, nicht nur im
  Testraum.
- **2.2 Ansatz nach oben:** `strich_ansatz_hoch.png` (1 Bild) ist ein eigenes Bild für
  den Strich nach oben: Die Tinte zieht aus dem Kopf des Echos gerade in den Halm. Nicht
  mehr den gedrehten waagerechten Ansatz verwenden. Für den Strich nach unten senkrecht
  spiegeln.
- **2.3 Auflösen:** `aufloesen.png` (6 Bilder) setzt jetzt tiefer an, das erste Bild
  liegt schon im Wasser.
- **2.4 Wind:** Die Wellen sind zu spärlich, und Stärke 2 sieht aus wie Stärke 1.
  - Stärke 1: alle 0,2 bis 0,4 s eine Welle, 1,5 Zellen weit, höchstens 6 zugleich.
  - Stärke 2 und mehr: alle 0,1 bis 0,2 s, 2,5 Zellen weit, höchstens 10 zugleich.
  - Über den ganzen Raum verteilt, nicht in Kopfzeile oder Karten. Weiter gut die Hälfte
    vor dem Fächer.
- **2.5 Klebestreifen:** Die Hinweiskarte rückt so weit nach unten, dass zwischen
  Streifen und Kopfzeile mindestens 10 px frei bleiben. Die Karte klebt am Raum, nicht
  an der Kopfzeile.
- **2.6 Inky in Welt 4 wirkt grau:** In den Strichbildern sieht Inky fast aus wie ein
  Echo. Ursache finden (Aufhellung der Wand über `modulate`, Ebenen, Nass-Schimmer) und
  beheben: Inky ist in Welt 4 so schwarz wie in Welt 1, das trockene Echo klar heller
  und rissig. Bild beider nebeneinander in den Bericht.
- **2.7 „Bewegung reduzieren“:** Windwellen, Fächer und der Wirbel in der Tür halten
  sich an die Einstellung: keine Wellen, Fächer und Wirbel stehen still. Einmal-Streifen
  (Auflösen, Nass-Anzeige) laufen weiter.

## Teil 3: Aufräumen

- **3.1 `scroll_test`:** Die zwei alten Fehler (Übergangslänge in Frames, Neustart im
  Aufrollen) beheben. Nach diesem Lauf ist kein Test mehr rot.
- **3.2 Platte auf dem eigenen verkehrten Faltboden** (w03_13_03, Ursache von 2.4 in
  Lauf D): Wer die Platte betritt, fällt in derselben Aktion. Das ist für den Spieler
  kaum zu lesen. Den Raum so umbauen, dass keine Platte auf dem Boden liegt, den sie
  selbst öffnet, und das als Prüfung in `check_rooms` aufnehmen (Fehler), für alle Räume
  mit `fold: inverse`.
- **3.3 Texte:** Die Raumtexte und Kartentexte aller in Lauf D neuen Räume einmal gegen
  den Raum lesen (stimmt, was dort steht, mit der Lösung überein). Karten höchstens zwölf
  Wörter.

## Teil 4: Prüfen und Bericht

Alle Tests grün, auch `scroll_test`. APK bauen, nach `redo/rooms` pushen (freigegeben).

Für die Regie in die Abgabe-Zip legen: **`tools/solver/solver.py` und
`tools/dev/solutions.json` im Endstand** und alle 164 Raumdateien. In Lauf D fehlte der
Solver, die Regie konnte nicht nachrechnen.

Bericht kurz:

- Was 1.2 an den Räumen geändert hat (Liste, auch wenn leer).
- Welche Füllungen aus 3.4 zurückgenommen sind (1.5).
- Ursache von 2.6.
- Bilder: Lichtkegel in einem echten Lampenraum, Strich nach oben mit Ansatz, Wind Stärke 1
  und Stärke 2, Karte mit Streifen unter der Kopfzeile, Inky neben Echo in Welt 4,
  w03_13_03 neu, w01_09_02.
- Was offen bleibt.

Dann Halt.
