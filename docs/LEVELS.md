# Level-Katalog

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 13 Level, 41 Räume.

## Welt 1 — Notizbuch

13 Level, 41 Räume.

### w01_01 — Erste Schritte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tippe auf das Ziel: kleine Stufen steigt Inky von selbst. | 0 | 5 | laufen |
| 2 | Fallen ist gratis, egal wie tief. | 0 | 4 | laufen |
| 3 | Links oder rechts: der Tropfen liegt abseits des Ausgangs. | 0 | 4 | laufen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_02 — Ein Teil von dir

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Wirf ein Stück von dir in das Loch, dann trägt es dich. | 1 | 7 | Kern |
| 2 | Ein Echo ist fest: steig darauf. | 1 | 4 | Kern |
| 3 | Ein Echo, zwei Aufgaben: erst füllt es die Grube, dann holst du es zurück. | 1 | 9 | saugen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_03 — Tinte ist Budget

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Echos übereinander sind ein Turm, und Inky wird blass. | 2 | 5 | mehrfach |
| 2 | Wer springt, bevor er sein Echo zurückholt, kommt nicht weiter: nimm den Schritt zurück. | 1 | 9 | saugen |
| 3 | Erst Grube, dann Turm: dieselbe Tinte muss zweimal arbeiten. | 2 | 11 | mehrfach, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr).

### w01_04 — Platte und Tür

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Tür bleibt nur offen, solange etwas auf der Platte steht. | 1 | 7 | platte |
| 2 | Diesmal soll der Boden aufgehen: die Platte öffnet die Falltür unter dir. | 1 | 4 | platte |
| 3 | Das Echo hält erst die Tür auf und füllt dahinter die Grube. | 1 | 10 | platte, saugen |

Tropfen: Raum 2 (kostet 8 Aktionen mehr).

### w01_05 — Pfützen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte füllt die Pfütze, und dort bleibt sie. | 1 | 8 | pfuetze |
| 2 | Nicht füllen: über die Pfütze hinweg, dann holst du das Echo nach. | 1 | 10 | pfuetze, saugen |
| 3 | Erst füllen, dann daraufstellen: die Pfütze liegt genau vor der Mauer. | 2 | 6 | mehrfach, pfuetze |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w01_06 — Radiergummi

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Radiergummi löscht, was hineinfällt: sieh zu und halte Abstand. | 1 | 4 | radierer |
| 2 | Über dem Radiergummi hält keine Tinte: die Stufe steht davor, der Weg führt obenherum. | 1 | 5 | radierer |
| 3 | Über den Radiergummi kommt nichts: diesmal führt der Weg untendurch. | 1 | 8 | radierer |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w01_07 — Leitern

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter hängt zu hoch: ein Echo ist die fehlende Sprosse. | 1 | 7 | leiter |
| 2 | Die Leiter bringt dich hinauf, aber nicht hinüber. | 1 | 8 | leiter |
| 3 | Die Platte liegt oben, die Tür unten: wirf von der Leiter. | 1 | 11 | leiter, platte |

Tropfen: Raum 1 (kostet 3 Aktionen mehr). Geheimer Ausgang: Raum 2.

### w01_08 — Schiebeblöcke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block füllt die Grube, das Echo bleibt dir für die Stufe. | 1 | 8 | block |
| 2 | Erst die Grube füllen, sonst verschluckt sie den Block. | 1 | 8 | block, platte |
| 3 | Der Block ist die untere Hälfte des Turms. | 2 | 10 | block, mehrfach |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w01_09 — Markierte Stellen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte hält hier nur an den markierten Stellen. | 1 | 4 | punkte |
| 2 | Der Punkt hängt über dem Schacht: wirf von oben, bevor du springst. | 1 | 5 | punkte |
| 3 | Wo kein Punkt ist, muss der Block die Platte drücken. | 1 | 8 | block, platte, punkte |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w01_10 — Fundstücke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Wer in den Riss tritt, steht am anderen Riss. | 1 | 6 | rift |
| 2 | Tritt auf den Zettel, tritt herunter: dann ist dort ein Loch. | 1 | 9 | notiz |
| 3 | Das Echo geht durch den Riss, wohin du nicht kommst. | 1 | 8 | platte, rift |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_11 — Tintenfässer

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Echos zugleich, Tinte für eines: hol dir erst das Fass. | 2 | 10 | fass, mehrfach |
| 2 | Die Pfütze schluckt ein Echo für immer: das Fass ersetzt es. | 2 | 7 | fass, mehrfach, pfuetze |
| 3 | Stufe, Fass, zurückholen, springen, Turm: alles in der richtigen Reihenfolge. | 2 | 11 | fass, mehrfach, saugen |

Tropfen: Raum 3 (kostet 8 Aktionen mehr).

### w01_12 — Die letzte Seite (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Enge: die Leiter endet neben der Pfütze, und dein Arm reicht nur zwei Zellen. | 1 | 9 | leiter, pfuetze |
| 2 | Der Block stürzt in den Schacht, das Echo vom Punkt hinterher: erst dann springst du. | 1 | 7 | block, punkte |
| 3 | Die Platte öffnet die Tür, der Riss dahinter führt in die verschlossene Kammer. | 1 | 9 | platte, rift |
| 4 | Über die Zettel kommst du nur einmal: nimm das Fass vorher mit. | 2 | 10 | fass, mehrfach, notiz, radierer |
| 5 | Der Block fällt von oben auf die Platte, du nimmst die Leiter. | 1 | 11 | block, leiter, platte, punkte |

Tropfen: Raum 5 (kostet 5 Aktionen mehr).

### w01_13 — Randnotizen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Hinunter ist gratis, hinauf kostet es drei Echos. | 3 | 9 | mehrfach |
| 2 | Öffne die Tür erst, wenn du die Falltür über dem Radiergummi hinter dir hast. | 1 | 7 | platte, radierer |
| 3 | Unter der Leiter fehlen zwei Sprossen. | 2 | 8 | leiter, mehrfach |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).
