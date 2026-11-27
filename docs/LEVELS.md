# Level-Katalog

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 11 Level, 33 Räume.

## Welt 1 — Notizbuch

11 Level, 33 Räume.

### w01_01 — Erste Schritte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Eine Stufe von einer Zelle steigt Inky von selbst. | 0 | 5 | Kern |
| 2 | Fallen ist gratis, egal wie tief. | 0 | 6 | Kern |
| 3 | Links oder rechts: der Tropfen liegt abseits des Ausgangs. | 0 | 4 | Kern |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_02 — Ein Teil von dir

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Echo ist eine Stufe. | 1 | 5 | Kern |
| 2 | Ein Echo, zwei Mauern: hol es dir zurück. | 1 | 10 | saugen |
| 3 | Dasselbe Echo füllt erst die Grube und wird dann zur Stufe. | 1 | 9 | saugen |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).

### w01_03 — Türme und Treppen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Echos übereinander sind ein Turm. | 2 | 6 | mehrfach |
| 2 | Ohne Vorsprung braucht die Treppe drei Echos. | 3 | 6 | mehrfach |
| 3 | Erst Grube, dann Turm: dieselbe Tinte muss zweimal arbeiten. | 2 | 11 | mehrfach, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr).

### w01_04 — Platte und Tür

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Tür bleibt nur offen, solange etwas auf der Platte steht. | 1 | 7 | platte |
| 2 | Diesmal soll der Boden aufgehen: die Platte öffnet die Falltür unter dir. | 1 | 4 | platte |
| 3 | Das Echo hält erst die Tür auf und wird dahinter zur Stufe. | 1 | 10 | platte, saugen |

Tropfen: Raum 2 (kostet 8 Aktionen mehr).

### w01_05 — Pfützen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte füllt die Pfütze, und dort bleibt sie. | 1 | 7 | pfuetze |
| 2 | Nicht füllen: über die Pfütze hinweg, dann holst du das Echo nach. | 1 | 10 | pfuetze, saugen |
| 3 | Das Echo von der Platte ist das einzige, das die Pfütze füllen kann. | 1 | 10 | pfuetze, platte, saugen |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w01_06 — Radiergummi

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Über dem Radiergummi hält keine Tinte: die Stufe steht davor, der Weg führt obenherum. | 1 | 6 | radierer |
| 2 | Über den Radiergummi kommt nichts: diesmal führt der Weg untendurch. | 1 | 7 | radierer |
| 3 | Öffne die Tür erst, wenn du die Falltür über dem Radiergummi hinter dir hast. | 1 | 8 | platte, radierer |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w01_07 — Leitern

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter hängt zu hoch: ein Echo ist die fehlende Sprosse. | 1 | 7 | leiter |
| 2 | Die Leiter bringt dich hinauf, aber nicht hinüber. | 1 | 7 | leiter |
| 3 | Die Platte liegt oben, die Tür unten: wirf von der Leiter. | 1 | 11 | leiter, platte |

Tropfen: Raum 1 (kostet 3 Aktionen mehr).

### w01_08 — Schiebeblöcke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block füllt die tiefe Grube nur zur Hälfte: den Rest gibst du dazu. | 1 | 7 | block |
| 2 | Erst die Grube füllen, sonst verschluckt sie den Block. | 1 | 8 | block, platte |
| 3 | Der Block ist die untere Hälfte des Turms. | 2 | 11 | block, mehrfach |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w01_09 — Markierte Stellen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte hält hier nur an den markierten Stellen. | 1 | 4 | punkte |
| 2 | Der Punkt ist ein Ziel, kein Standort: das Echo fällt von dort. | 1 | 10 | punkte, saugen |
| 3 | Wo kein Punkt ist, muss der Block die Platte drücken. | 1 | 8 | block, platte, punkte |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w01_10 — Kreuz und quer

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter endet neben der Pfütze: fülle sie, bevor du absteigst. | 1 | 9 | leiter, pfuetze |
| 2 | Auch ohne Punkt nimmt die Pfütze Tinte immer an. | 2 | 9 | mehrfach, pfuetze, punkte |
| 3 | Unter der Leiter liegt der Radiergummi: die Stufe steht daneben. | 1 | 8 | leiter, radierer |

Tropfen: Raum 3 (kostet 3 Aktionen mehr).

### w01_11 — Reinschrift

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Erst füllen, dann daraufstellen: die Pfütze liegt genau vor der Mauer. | 2 | 6 | mehrfach, pfuetze |
| 2 | Unter der Leiter fehlen zwei Sprossen. | 2 | 8 | leiter, mehrfach |
| 3 | Ein Echo, zwei Gruben: die Punkte hängen darüber. | 1 | 10 | punkte, saugen |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).
