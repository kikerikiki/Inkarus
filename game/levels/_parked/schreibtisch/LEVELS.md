# Level-Katalog der geparkten Welt „schreibtisch“

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 13 Level, 41 Räume.

## Welt 3 — Schreibtisch

13 Level, 41 Räume.

### w03_01 — Nasse Tinte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Frische Tinte ist nass: Sie trägt dich erst nach zwei Zügen. | 1 | 7 | nass |
| 2 | Die Platte liegt unter dem Dach, und dein Echo auf ihr versperrt den Gang: Geh obenherum und schieb es von hinten darauf. | 2 | 16 | mehrfach, nass, pfuetze, platte, saugen, tuer |
| 3 | Zeitzünder: Die Stufe steht mit dir auf der Falltür. Erst die Stufe, dann vom letzten Feld der Zünder. | 3 | 10 | mehrfach, nass, pfuetze, platte, spikes, tuer |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w03_02 — Dünnes Papier

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Papier trägt dich, aber kein Echo: Wirf deine Stufe erst dahinter. | 1 | 8 | papier |
| 2 | Reiß dir dein eigenes Loch: Das erste Echo fällt durchs Blatt in die Pfütze, das zweite ist unten deine Stufe. | 3 | 10 | mehrfach, papier, pfuetze, platte, spikes, tuer |
| 3 | Das Blatt ist deine Brücke und der Deckel über der Platte: Erst hinüber, dann von drüben reißen. | 3 | 11 | mehrfach, papier, pfuetze, platte, tuer |

Tropfen: Raum 1 (kostet 1 Echo mehr). Geheimer Ausgang: Raum 2.

### w03_03 — Kaffeefleck

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Am Kaffeefleck bleibt Tinte kleben: eine Brücke mitten in der Luft. | 1 | 7 | kaffee |
| 2 | Von oben fängt der Fleck dein Echo ab: Geh erst hinunter und wirf unter ihm hindurch. | 2 | 12 | kaffee, mehrfach, pfuetze, platte, spikes, tuer |
| 3 | Wo ein Fleck über der Pfütze hängt, ist dein Echo eine Brücke, die du zurückholst: Füll nur die Pfütze ohne Fleck. | 3 | 12 | kaffee, mehrfach, pfuetze, saugen |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w03_04 — Schreibtischlampe

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Im Licht der Lampe trocknet Tinte sofort. | 1 | 7 | lampe, nass |
| 2 | Im Licht trocknet dein Echo auf dem Blatt und bricht durch: Wirf erst deinen Schatten an den Fleck, dann schieb es nass auf die Platte. | 2 | 11 | kaffee, lampe, mehrfach, nass, papier, pfuetze, platte, saugen, spikes, tuer |
| 3 | Im Licht zündet die Platte sofort: Erst dein Schatten am Fleck gibt dir die zwei Schritte über die Falltür. | 3 | 11 | kaffee, lampe, mehrfach, nass, pfuetze, platte, spikes, tuer |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w03_05 — Presse

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Presse ist nur bei jedem zweiten Zug ein Boden: Tritt auf sie, wenn sie offen steht. | 1 | 6 | presse |
| 2 | Hin und her laufen dreht den Takt nicht, nur ein Wurf oder ein Zurückholen: Leg dein Echo hinter dir ab und hol es auf der Insel zurück. | 2 | 11 | mehrfach, pfuetze, presse, saugen |
| 3 | Allein kommst du nie durch die Presse: Schieb den Block hinein und geh im nächsten Zug hinter ihm her. | 1 | 11 | block, platte, presse, tuer |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w03_06 — Zahnlücke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Lücke will ein Echo: Gib es ihr, dann ist der Weg für immer frei. | 2 | 8 | mehrfach, zahnluecke |
| 2 | Zähl deine Tinte: Der kurze Weg oben kostet zwei Echos für immer, und unten warten noch zwei Pfützen. | 3 | 14 | mehrfach, pfuetze, zahnluecke |
| 3 | Nicht die Wand, der Boden: Stopf die Lücke unter dem Block, dann fällt er auf die Platte. | 3 | 8 | block, kaffee, mehrfach, platte, spikes, tuer, zahnluecke |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w03_07 — Kleckse

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Am Fleck bleibt nur Tinte hängen: Über den ersten braucht der Block dein Echo, durch den zweiten soll er fallen. | 2 | 13 | block, kaffee, mehrfach, pfuetze, platte, saugen, spikes, tuer |
| 2 | Der Fleck im Schacht fängt dein Echo, den Block nicht: Diesmal fällt der Block zuerst. | 2 | 11 | block, kaffee, mehrfach, pfuetze, platte, spikes, tuer |
| 3 | Treppe aus Flecken über den Dornen: Eine nasse Stufe stößt du weg. Wirf voraus, solange du festen Boden hast. | 3 | 11 | kaffee, mehrfach, nass, pfuetze, saugen, spikes |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w03_08 — Ablage

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Im Licht wird das Echo zur Stufe, im Schatten bleibt es nass: Über das Papier trägt dich nur das nasse. | 2 | 11 | lampe, mehrfach, nass, papier, saugen, spikes, zahnluecke |
| 2 | Papier trägt dich und den Block, aber kein trockenes Echo: Auf diese Platte gehört der Block. | 3 | 14 | block, mehrfach, papier, pfuetze, platte, spikes, tuer, zahnluecke |
| 3 | Der Block zündet sofort, dein nasses Echo erst nach zwei Zügen: Wirf über den Block auf die Platte und tritt zurück, dann fällt er als Brücke in die Grube. | 2 | 9 | block, kaffee, mehrfach, nass, platte, spikes, tuer |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w03_09 — Überstunden

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Diesmal ist der Fleck im Schacht dein Netz: Wirf von oben, spring hinterher, und du landest vor dem Gang. | 2 | 11 | kaffee, mehrfach, nass, pfuetze, platte, saugen, tuer |
| 2 | Der Boden fällt, der Fleck hält: Steh auf deinem Echo am Fleck, wenn die Falltür aufgeht. | 3 | 10 | kaffee, mehrfach, nass, pfuetze, platte, spikes, tuer |
| 3 | Hol das Echo zurück, auf dem du stehst: Du fällst weiter, und die Tinte kommt mit. | 3 | 10 | kaffee, mehrfach, nass, pfuetze, platte, saugen, spikes, tuer |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w03_10 — Eselsohren

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block geht über das Blatt hinweg, statt hindurchzufallen: Reiß es auf, bevor du ihn schiebst. | 2 | 10 | block, mehrfach, papier, pfuetze, platte, tuer |
| 2 | Auf dem Blatt steht nur der Block, und auf dem Block deine Echos: ein Pfeiler bis an die Kante. | 3 | 12 | block, mehrfach, papier, pfuetze, saugen, spikes |
| 3 | Der nasse Tritt auf dem Blatt hält zwei Züge: Was trocknen muss, wirfst du vorher, den Tritt zuletzt und vom Rand. | 3 | 10 | mehrfach, nass, papier, pfuetze, spikes |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w03_11 — Lochzange

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Böden unter dir, Lücke und Blatt: Schick erst dein Echo durch beide, dann spring. | 3 | 9 | mehrfach, papier, pfuetze, zahnluecke |
| 2 | Durch den Riss kommt dein Echo nicht in die Lücke: Geh selbst, du landest auf ihr, und wirf es dir unter die Füße. | 3 | 13 | kaffee, mehrfach, rift, spikes, zahnluecke |
| 3 | Ein Echo, drei Aufgaben: erst der Stöpsel im Riss, dann das Gewicht auf der Platte, zuletzt deine Brücke. | 3 | 15 | kaffee, mehrfach, pfuetze, platte, rift, saugen, spikes, tuer, zahnluecke |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w03_12 — Abgabetermin (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Hier trocknet nichts von selbst: Im Dunkeln bleibt dein Echo weich und liegt auf dem Blatt, erst im Licht wird es zur Stufe. | 1 | 10 | lampe, nass, papier, saugen, spikes |
| 2 | Das Blatt ist der Lampenschirm: Wirf von oben darauf. Dein Echo trocknet, bricht durch und bleibt trocken am Fleck hängen. | 2 | 8 | kaffee, lampe, mehrfach, nass, papier, pfuetze, spikes |
| 3 | Die Tür ist der Lampenschirm, und dein Tritt auf die Platte öffnet sie: Lass den Tritt in der Grube liegen, er wird dein Gewicht. | 3 | 11 | kaffee, lampe, mehrfach, nass, papier, platte, spikes, tuer |
| 4 | Die Presse ist der Lampenschirm, und sie blinkt: Wirf deinen Tritt, solange das Licht brennt. Dein Wurf macht es aus. | 2 | 7 | lampe, mehrfach, nass, papier, pfuetze, presse, spikes |
| 5 | Die Lücke ist der Lampenschirm: Im Dunkeln ist dein Echo der Deckel über der Platte, im Licht ihr Gewicht. Öffne das Fenster zuletzt und von oben. | 2 | 13 | lampe, leiter, mehrfach, nass, platte, spikes, tuer, zahnluecke |

Tropfen: Raum 4 (kostet 8 Aktionen mehr).

### w03_13 — Randnotizen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Das Netz hält auch den Block: Park ihn am Fleck, geh unter ihm durch und zieh ihm von drüben das Echo weg. | 3 | 15 | block, kaffee, mehrfach, pfuetze, platte, saugen, tuer |
| 2 | Das Blatt fängt dich, der Fleck fängt dein Echo: Erst trägt dich das Blatt zur Platte, dann reißt du es auf und springst ins Netz. | 3 | 16 | kaffee, mehrfach, papier, pfuetze, platte, saugen, spikes, tuer |
| 3 | Der Block ist der Deckel über der Lücke, und unter ihr liegt die Pfütze: Schieb ihn weg, füll durch die Lücke, dann kommt er von der Seite auf die Platte. | 3 | 13 | block, mehrfach, pfuetze, platte, tuer, zahnluecke |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).
