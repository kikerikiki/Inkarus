# Raum-Pool — Sichtung der 100 Bestandslevel (Runde 4, F1)

Jedes Level aus Runde 3 wurde geöffnet (Raster und Kennzahlen) und daraufhin
beurteilt, ob seine Idee als **Raum** taugt: eine Idee, 4 bis 12 Aktionen,
nicht beim ersten Zug verloren. Kennzahlen aus `tools/solver/pool_report.py`.

**Urteil:** `so` = Idee und Größe passen, `gekürzt` = Idee gut, Raum muss
kleiner oder kürzer werden, `nein` = taugt nicht als Raum.
**Duplikate** (gleiches Raster, weniger als 15 % abweichende Zellen, auch
gespiegelt) zählen als ein Kandidat und verweisen auf ihren Vertreter.

## Ergebnis

| Welt | Level | eigenständige Raster | `so` | `gekürzt` | `nein` oder Duplikat |
|---|---|---|---|---|---|
| 1 Notizbuch | 20 | 17 | 9 | 5 | 6 |
| 2 Wüste | 20 | 15 | 8 | 4 | 8 |
| 3 Schreibtisch | 20 | 8 | 1 | 6 | 13 |
| 4 Maschine | 20 | 5 | 0 | 3 | 17 |
| 5 Leuchtturm | 20 | 3 | 0 | 1 | 19 |
| gesamt | 100 | 48 | 18 | 19 | 63 |

37 Kandidaten für 123 Räume. Der Bestand trägt also knapp ein Drittel des
Bedarfs; der Rest wird neu gebaut. Drei Befunde bestimmen den Neubau:

1. **Welt 1 lehrt mit Platzierungspunkten statt mit Geometrie.** 17 von 20
   Leveln brauchen `o`, damit die Lösung eindeutig ist. Für eine Welt, die
   ohne Text verständlich sein muss, ist das falsch herum: Die Räume sollen
   so gebaut sein, dass nur der richtige Wurf Sinn ergibt. `o` wird in Welt 1
   erst spät und als eigene Idee eingeführt.
2. **Welt 3 ist ein einziges Raster mit getauschten Zellen.** Zwölf Level
   sind die Zeile `#S~~~~..E#` mit wechselnden Zeichen darüber, elf davon
   slack 0 (der erste Fehlwurf füllt die falsche Pfütze). Die Ideenzeilen
   klingen verschieden, die Aufgabe ist dieselbe.
3. **Welt 4 und 5 bestehen aus acht Rastern.** Bestätigt den Befund aus dem
   Auftrag. Brauchbar sind die drei Lehrlevel (Zahnrad, Zahnlücke,
   Sperrzone) als Ideen, nicht als Räume: alle haben 13 bis 20 Aktionen.

## Welt 1 — Notizbuch

| Level | Idee in einem Satz | par / Länge / slack | Urteil | Warum |
|---|---|---|---|---|
| w1_01 | Stufen von einer Zelle steigt Inky selbst. | 0 / 6 / 5 | so | Treppe ohne Tinte, lehrt Laufen durch einen einzigen Tap auf den Ausgang. Auf 3 Stufen kürzen reicht. |
| w1_02 | Fallen ist gratis, nur hinauf braucht es etwas. | 0 / 6 / 5 | so | Gegenstück zur Treppe; als Raum 2 des ersten Levels. |
| w1_03 | Eine Stufe selbst bauen, die andere liegt als Notiz schon da. | 1 / 4 / 5 | gekürzt | Der Wurf ist richtig, aber die Notiz lenkt ab und wird für die Lösung nicht gebraucht. Ohne Notiz ist es „ein Echo ist eine Stufe“. |
| w1_04 | Der Wurf geht nur auf den markierten Punkt. | 1 / 4 / 5 | Duplikat w1_03 | Gleiches Raster ohne Notiz. Als Kandidat zählt w1_03. |
| w1_05 | Der Riss ersetzt den Rückweg. | 1 / 4 / 5 | nein | Der Riss liegt neben der Lösung; die Statue allein genügt. Idee nicht eingelöst. |
| w1_06 | Der Radiergummi wird nicht gefüllt, sondern überstiegen. | 1 / 7 / 5 | so | Klare Idee, tödliche Zelle als Loch, das man nicht stopfen kann. |
| w1_07 | Wer den Riss betritt, steht am Partner. | 1 / 5 / 5 | so | Sauberes Lehrstück für den Riss. Riss ist in Runde 4 keine Mechanik von Welt 1, daher Reserve. |
| w1_08 | Der Block wandert auf die Platte. | 1 / 4 / 5 | Duplikat w1_03 | Block und Platte werden für die Lösung nicht gebraucht. |
| w1_09 | Zwei Vorsprünge, eine Tinte: die Seite entscheidet. | 1 / 7 / 5 | so | Erste echte Entscheidung. Funktioniert auch ohne Punkte, wenn die Decke niedrig ist. |
| w1_10 | Die Notiz trägt genau einmal. | 1 / 6 / 5 | gekürzt | Gute Idee, aber die Notiz liegt unter dem Boden und liest sich nicht. Notiz muss sichtbar Brücke sein. |
| w1_11 | Ein geopfertes Echo macht das Loch begehbar. | 1 / 6 / 5 | so | Lehrraum Pfütze. `wet: on` und der Punkt entfallen. |
| w1_12 | Die Tür bleibt nur offen, solange etwas auf der Platte steht. | 1 / 7 / 5 | so | Lehrraum Platte, schon heute ohne Punkte eindeutig. |
| w1_13 | Die Leiter hängt zu hoch, eine Statue ist die fehlende Sprosse. | 1 / 10 / 5 | gekürzt | Idee gut, Raum zu hoch für das, was passiert. Zwei Zeilen weniger. |
| w1_14 | Block anschieben, fallen lassen, Schacht überbrückt. | 1 / 6 / 2 | so | Block als Werkzeug statt als Deko. |
| w1_15 | Zwei Pfützen nacheinander. | 2 / 8 / 5 | so | „Mehr davon“ als Raum 2 nach dem Pfützen-Lehrraum. |
| w1_16 | Der Riss bringt nur Inky weiter, die Pfütze bleibt. | 2 / 9 / 5 | gekürzt | Zwei Ideen in einem Raum. Als Kombi-Raum 3 denkbar, wenn der Riss vorher eingeführt ist. |
| w1_17 | Der verlockende Punkt über der Mauer ist eine Sackgasse. | 4 / 11 / 5 | gekürzt | Die Falle ist gut, vier Echos sind für einen Raum zu viel Verwaltung. Mit zwei Pfützen statt drei. |
| w1_18 | Der Fresser frisst Tinte auf seiner Bahn. | 1 / 4 / 3 | nein | Fresser gehört nicht in die drei Welten; im Raum passiert er nur einmal und lehrt nichts. |
| w1_19 | Frische Tinte trägt noch nicht. | 2 / 9 / 5 | Duplikat w1_03 | Gleiches Raster. Die Idee „nass“ wandert nach Welt 3. |
| w1_20 | Nur der Teleport führt in die vermauerte Kammer. | 4 / 10 / 5 | nein | Raster von w1_17 plus Riss; vier Echos, zwei Mechaniken, keine eigene Idee. |

## Welt 2 — Wüste

| Level | Idee in einem Satz | par / Länge / slack | Urteil | Warum |
|---|---|---|---|---|
| w2_01 | Sand trägt nichts, bis ein Echo in ihm versinkt. | 1 / 7 / 5 | so | Lehrraum Sand. Die Spikes darunter sind unnötig, weg damit. |
| w2_02 | Die schwerere Schale sinkt, die andere hebt dich. | 1 / 5 / 5 | so | Lehrraum Waage, klein und eindeutig. |
| w2_03 | Jeder Wurf driftet eine Zelle mit dem Wind. | 1 / 8 / 5 | so | Lehrraum Wind. |
| w2_04 | Sand nicht zufüllen, sondern als Falltür benutzen. | 1 / 8 / 5 | so | Dreht den Lehrraum um. Genau ein „Raum 2“. |
| w2_05 | Spikes sind seitlich passierbar, tödlich für alles Fallende. | 1 / 8 / 5 | gekürzt | Idee richtig, der Raum ist zu groß und leer. |
| w2_06 | Nasses Echo als Schiebeklotz in die Pfütze. | 2 / 9 / 5 | nein | Nass ist Welt 3. In Welt 2 übernimmt der Boulder diese Rolle. |
| w2_07 | Der Boulder ist das Gewicht auf der Waage. | 1 / 8 / 4 | so | Kombi-Raum Waage und Boulder. |
| w2_08 | Der Boulder hält die Platte, das Echo opfert sich. | 1 / 8 / 3 | so | Kombi-Raum Boulder und Platte. |
| w2_09 | Die Leiter endet über dem Sand. | 1 / 10 / 5 | gekürzt | Zwei Spalten schmaler, dann trägt die Idee. |
| w2_10 | Erst die Tinte durch den Riss, dann selbst hinterher. | 2 / 12 / 5 | nein | Riss ist keine Mechanik der drei Welten. |
| w2_11 | Gegen den Wind zielen. | 3 / 12 / 5 | Duplikat w2_03 | Lehrraum mit mehr Punkten. Als Kandidat zählt w2_03; die Idee „drei Würfe gegen den Wind“ ist zu lang. |
| w2_12 | Der Boulder rollt bis zum Anschlag auf die Platte. | 1 / 10 / 3 | gekürzt | Lehrraum Boulder, aber zwei Zeilen toter Raum. Raster liegt unter 15 % Abstand zu w2_04; die Idee ist eigenständig und wird neu gesetzt. |
| w2_13 | Die Notiz über den Dornen trägt genau einmal. | 1 / 8 / 2 | Duplikat w2_05 | Raster von w2_05. Notiz gehört nicht in Welt 2. |
| w2_14 | Der Drift entscheidet, welche Sandzelle sich füllt. | 2 / 9 / 3 | so | Kombi-Raum Wind und Sand. |
| w2_15 | Der Boulder öffnet die Falltür, folge ihm in die Tiefe. | 1 / 9 / 1 | so | Schöner Moment, hochkant. Bester Raum der alten Welt 2. |
| w2_16 | Der Boulder muss über das Sandbett rollen. | 1 / 6 / 0 | gekürzt | Sechs Mechaniken in einem Raum und slack 0. Die Idee „Sand erst füllen, dann rollt der Stein“ verdient einen eigenen, leeren Raum. |
| w2_17 | Die Waagschalen sind der Boden, nicht der Aufzug. | 4 / 14 / 5 | nein | 14 Aktionen, vier Echos. Als Idee für das Abschlusslevel vorgemerkt. |
| w2_18 | Das nasse Echo wird seitlich geschoben. | 4 / 17 / 3 | nein | Zu lang, nass. |
| w2_19 | Die Notiz trägt einmal, die Treppe muss vorher stehen. | 4 / 12 / 2 | Duplikat w2_17 | Gleiches Raster. |
| w2_20 | Der Sand oben ist ein Köder. | 4 / 10 / 1 | Duplikat w2_17 | Gleiches Raster. Die Köder-Idee wird mit zwei Echos neu gebaut. |

## Welt 3 — Schreibtisch

| Level | Idee in einem Satz | par / Länge / slack | Urteil | Warum |
|---|---|---|---|---|
| w3_01 | Der Lichtkegel trocknet ein nasses Echo sofort. | 1 / 15 / 4 | gekürzt | Idee zentral für die Welt, Raum mit 10×11 und 15 Aktionen viel zu lang. Ein Lichtkegel, ein Sims. |
| w3_02 | Papier trägt dich, bricht aber unter der Statue. | 1 / 10 / 2 | so | Lehrraum Papier, mit Platte darunter als Pointe. |
| w3_03 | Die Stempel schlagen im ungeraden Takt. | 2 / 18 / 5 | gekürzt | Zwei Pressen und eine Leiter sind zwei Räume. Eine Presse, ein Durchgang. |
| w3_04 | Auf dem Kaffeefleck bleibt Tinte über dem Loch kleben. | 1 / 21 / 5 | gekürzt | 21 Aktionen für eine Idee. Ein Fleck über einem Loch reicht. |
| w3_05 | Papierstege über der Pfütze tragen dich, nicht dein Echo. | 2 / 9 / 0 | gekürzt | Vertreter des Zwölfer-Rasters. Gute Idee, aber slack 0. Mit einem Papiersteg und Platz für einen Fehlwurf. |
| w3_06 | Erst die Tinte durch den Riss, dann du. | 3 / 7 / 0 | nein | Riss und geschwärzter Balken sind keine Mechaniken der drei Welten. |
| w3_07 | Jeder Schritt liegt unter einem Stempel. | 4 / 11 / 2 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_08 | Die Lampe trocknet das Echo, bevor es die Pfütze erreicht. | 3 / 10 / 0 | Duplikat w3_05 | Zwölfer-Raster. Die Idee „Lampe macht aus Füllung ein Hindernis“ ist die beste der Gruppe und wird eigenständig neu gebaut. |
| w3_09 | Der Notizzettel ist der Hinweg, der Fleck der Rückweg. | 3 / 10 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_10 | Drei Papierstege, die Lampe trocknet das falsche Echo. | 3 / 10 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_11 | Der Fleck fängt das Echo auf der anderen Seite des Risses. | 3 / 12 / 0 | Duplikat w3_06 | Riss. |
| w3_12 | Die Leiter endet über dem Papier. | 3 / 11 / 1 | gekürzt | Eigenständig. Drei Echos sind zu viel; mit einem Papier und einer Pfütze. |
| w3_13 | Der Schiebeblock ist die Füllung, keine Plattform. | 3 / 12 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_14 | Der Fleck hält die Tinte über der Pfütze und spart ein Echo. | 3 / 12 / 0 | Duplikat w3_05 | Zwölfer-Raster. Idee „Fleck als Brücke“ wird mit w3_04 zusammengelegt. |
| w3_15 | Die Leiter steht im Lichtkegel. | 3 / 12 / 0 | gekürzt | Eigenständig. Lampe und Leiter als Kombi-Raum, mit weniger Pfütze. |
| w3_16 | Der Stempel steht neben der Leiter. | 3 / 13 / 0 | Duplikat w3_15 | Gleiches Raster mit Presse. |
| w3_17 | Jede zweite Lücke ist nur im geraden Takt offen. | 4 / 11 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_18 | Zwischen zwei Balken liegt Papier. | 4 / 11 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_19 | Der Fleck hinter dem Balken ist der einzige Halt. | 4 / 13 / 0 | Duplikat w3_05 | Zwölfer-Raster. |
| w3_20 | Die Reihenfolge der Würfe folgt dem Takt. | 4 / 19 / 0 | Duplikat w3_05 | Zwölfer-Raster, 19 Aktionen. |

## Welt 4 — Maschine (wird geparkt)

| Level | Idee in einem Satz | par / Länge / slack | Urteil | Warum |
|---|---|---|---|---|
| w4_01 | Ein Echo verklemmt das Zahnrad. | 1 / 20 / 1 | gekürzt | Idee für Welt 3 („im Takt“): ein Rad, ein Echo, ein Durchgang. Der Raum selbst ist drei Etagen zu hoch. |
| w4_02 | Ein Echo füllt die Zahnlücke dauerhaft. | 3 / 13 / 1 | gekürzt | Idee für Welt 3: bewusst geopferte Tinte. Eine Lücke statt vier. |
| w4_03 | Nur Nasses überlebt die Sperrzone. | 1 / 18 / 0 | gekürzt | Passt genau zu „nass und trocken“. Ein Sperrstreifen, kein Parcours. |
| w4_04 | Die Lücke öffnen, während das Rad den Rückweg sperrt. | 3 / 15 / 0 | nein | Vertreter eines Rasters, das 13 Level trägt (w4_05 bis w4_07, w4_12 bis w4_20). Serpentine, kein Rätsel. |
| w4_05 bis w4_07 | Drei Lücken im Zickzack. | 3 / 17 bis 21 / 0 | Duplikat w4_04 | Gleiches Raster. |
| w4_08 | Die nächstliegende Lücke ist die falsche. | 4 / 20 / 0 | nein | Die Falle wäre eine Idee, aber sie steckt in 20 Aktionen und vier Echos. |
| w4_09 bis w4_11 | Varianten mit und ohne Magnet. | 4 / 20 / 0 | Duplikat w4_08 | Gleiches Raster. |
| w4_12 bis w4_20 | Serpentinenschacht. | 3 / 29 / 0 | Duplikat w4_04 | Neun Level, ein Raster, 29 Aktionen, jeder Fehler verliert. Der Grund für diese Runde. |

## Welt 5 — Leuchtturm (wird geparkt)

| Level | Idee in einem Satz | par / Länge / slack | Urteil | Warum |
|---|---|---|---|---|
| w5_01 | Der Tintensauger kostet beim Betreten ein Echo. | 4 / 21 / 0 | gekürzt | Die Idee „der Weg kostet Tinte“ ist brauchbar für Welt 3, in einem Raum mit einem Sauger. |
| w5_02 | Drei Rinnen mit Pfützen hinab. | 3 / 30 / 0 | nein | 30 Aktionen. |
| w5_03 | Rinnen-Rückgrat mit Sauger. | 4 / 30 / 0 | nein | Vertreter des Rasters von w5_04 bis w5_20. |
| w5_04 bis w5_20 | Dasselbe Rückgrat mit Sauger, Zahnrad, Magnet an wechselnder Stelle. | 4 bis 6 / 30 / 0 | Duplikat w5_03 | 17 Level, ein Raster. Der Magnet wandert, die Aufgabe nicht. |

## Was daraus folgt

**Übernommene Ideen** (als Ausgangspunkt, jeder Raum wird neu gesetzt und
geprüft):

- Welt 1: Treppe, Fall, Echo als Stufe, zwei Vorsprünge, Radiergummi
  übersteigen, Pfütze füllen, zwei Pfützen, Platte und Tür, Leiter mit
  fehlender Sprosse, Block in den Schacht, Sackgasse über der Mauer, Notiz
  als Brücke.
- Welt 2: Sand füllen, Sand als Falltür, Waage, Wind, Spikes, Boulder auf
  Platte, Boulder auf Waage, Boulder in die Tiefe folgen, Wind über Sand,
  Sand vor dem Boulder füllen, Leiter über Sand, Sand als Köder.
- Welt 3: Lampe, Papier, Presse, Kaffeefleck, Papiersteg über Pfütze, Lampe
  macht Füllung zum Hindernis, Leiter im Lichtkegel, Leiter über Papier,
  Zahnrad verklemmen, Zahnlücke füllen, Sperrzone nass durchqueren, Sauger
  kostet Tinte.

**Nicht übernommen:** Riss, Fresser, geschwärzter Balken, Lichtfalle,
Förderband, Klebestreifen. Sie bleiben in Regeln und Solver erhalten, kommen
in den drei Welten aber nicht vor.

**Geparkt** werden alle 100 Leveldateien, nicht nur Welt 4 und 5: Auch die
übernommenen Ideen werden als Räume neu gesetzt. Ablage:
`game/levels/_parked_worlds/`, vom Export ausgeschlossen.
