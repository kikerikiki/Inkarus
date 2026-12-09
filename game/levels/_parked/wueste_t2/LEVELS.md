# Level-Katalog der geparkten Welt „wueste_t2“

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 7 Level, 23 Räume.

## Welt 2 — Wüste

7 Level, 23 Räume.

### w02_02 — Felsbrocken

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Stoß genügt: Der Brocken rollt und fällt, bis ihn etwas aufhält. | 1 | 8 | boulder |
| 2 | Im Wasser versinkt der Brocken: Füll die Pfütze über ihn hinweg, dann rollt er bis auf die Platte. | 2 | 10 | boulder, mehrfach, pfuetze, platte, tuer |
| 3 | Die Falltür ist eine Weiche: Offen schickt sie den Brocken nach unten auf die zweite Platte. | 2 | 10 | boulder, mehrfach, pfuetze, platte, radierer, tuer |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w02_06 — Geröll

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Dein eigenes Gegengewicht hält dich oben: Hol es zurück, dann sinkt die Schale in den Stollen. | 2 | 14 | mehrfach, platte, saugen, spikes, tuer, waage |
| 2 | Der Brocken liegt auf einer Falltür: Ein Echo auf der Platte daneben räumt ihn für dich weg. | 2 | 10 | boulder, mehrfach, platte, sand, saugen, spikes, tuer |
| 3 | Der Brocken gehört auf die Platte hinter dir: Steig über ihn und schieb ihn zurück. | 2 | 13 | boulder, mehrfach, platte, sand, saugen, spikes, tuer |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_07 — Flugsand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter dem Sand liegt die Platte: Nur du fällst hindurch. Halte die Tür mit den Füßen auf und wirf dein Echo zur zweiten Platte. | 2 | 9 | mehrfach, pfuetze, platte, sand, spikes, tuer |
| 2 | Gegenwind vor der Platte: Dein erstes Echo landet davor und wird dein Podest. | 2 | 13 | mehrfach, pfuetze, platte, saugen, tuer, wind |
| 3 | Stell dich in den Sandhaufen: Dort hält dein Körper den Wind von der Stufe ab. | 2 | 11 | mehrfach, pfuetze, platte, sand, saugen, tuer, wind |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w02_09 — Oase

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Platte jenseits der Dornen erreicht kein Wurf: Leg dein Echo oben auf die Falltür und tritt unten auf den Auslöser. | 2 | 11 | mehrfach, platte, spikes, tuer |
| 2 | Vom Boden trägt der Wind dein Echo in die Dornen: Von der Leiter aus trägt er es bis auf die Platte. | 2 | 12 | leiter, mehrfach, pfuetze, platte, saugen, spikes, tuer, wind |
| 3 | Der Brocken ist der Sockel: Mit einem Echo davor und einem auf seinem Rücken wird er zur Treppe. | 2 | 11 | boulder, mehrfach, pfuetze, saugen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_10 — Karawane

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Brocken darf nicht in die Mulde: Dort drückt er die Platte, und die reißt dir die Brücke ein. Steig über ihn. | 1 | 12 | boulder, platte, saugen, spikes, tuer |
| 2 | Zwei Brocken, die sich berühren, bewegt niemand mehr: Steig über den ersten und schieb beide von der Mitte aus auseinander. | 2 | 15 | boulder, mehrfach, pfuetze, platte, saugen, tuer |
| 3 | Was die eine Schale senkt, hebt die andere in den Dorn: Hol dein Gewicht zurück, bevor du weitergehst. | 2 | 12 | mehrfach, pfuetze, saugen, spikes, waage |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_12 — Der Sandsturm (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Sturm über der Falltür: Leg dein Echo oben auf sie, und unten lässt die Platte es auf die ferne Schale fallen. | 2 | 11 | mehrfach, platte, spikes, tuer, waage, wind |
| 2 | Zwei Brocken im Sturm: Der eine gehört hinter dich auf die Schale, der andere in den Sand, und sie dürfen sich nie berühren. | 1 | 13 | boulder, sand, saugen, spikes, waage, wind |
| 3 | Eine Treppe gegen den Wind: Jede Stufe hält nur, wenn hinter ihr schon etwas steht. | 3 | 10 | mehrfach, pfuetze, saugen, spikes, wind |
| 4 | Die eine Schale hängt tief im Brunnen unter dem Sand: Ziele durch ihn hindurch. | 2 | 9 | mehrfach, pfuetze, sand, waage, wind |
| 5 | Sand, Brocken, Schale, Leiter: Der Wind trägt dein Echo über den Brocken in den Sand, und alles andere folgt. | 2 | 11 | boulder, leiter, mehrfach, pfuetze, sand, spikes, waage, wind |

Tropfen: Raum 4 (kostet 2 Aktionen mehr).

### w02_13 — Spuren im Sand (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Falltür ist erst Weiche, dann Brücke: Der Brocken fällt hindurch, du gehst darüber. | 2 | 10 | boulder, mehrfach, pfuetze, platte, radierer, saugen, tuer |
| 2 | Der Brocken gehört auf die Schale hinter dir: Steig über ihn, schieb ihn zurück, und die vordere Schale wird zur Stufe. | 2 | 16 | boulder, mehrfach, pfuetze, saugen, waage |
| 3 | Der Brocken rollt, bis ihn etwas aufhält: Die Bremse muss liegen, bevor du hinuntersteigst. | 2 | 8 | boulder, mehrfach, pfuetze, platte, spikes, tuer |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).
