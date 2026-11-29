# Level-Katalog

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 39 Level, 123 Räume.

## Welt 1 — Notizbuch

13 Level, 41 Räume.

### w01_01 — Erste Schritte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tippe auf das Ziel: kleine Stufen steigt Inky von selbst. | 0 | 5 | laufen |
| 2 | Fallen ist gratis, egal wie tief. | 0 | 4 | laufen |
| 3 | Links oder rechts: der Tropfen liegt abseits des Ausgangs. | 0 | 4 | laufen |

Tropfen: Raum 3 (kostet 1 Echo mehr).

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

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w01_04 — Platte und Tür

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Tür bleibt nur offen, solange etwas auf der Platte steht. | 1 | 7 | platte |
| 2 | Diese Grube hat keinen Boden: Das Echo auf der Platte ist zugleich deine Stufe nach oben. | 2 | 8 | mehrfach, platte |
| 3 | Die geschlossene Tür ist eine Stufe, und sie darf unter dir aufgehen. | 2 | 9 | mehrfach, platte |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w01_05 — Pfützen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Pfützen, eine Stufe: Was die Pfütze nimmt, gibt sie nicht zurück. | 2 | 12 | mehrfach, pfuetze, saugen |
| 2 | Du stehst auf einer Falltür über der Pfütze: Erst offen wird die Pfütze zum Boden. | 2 | 10 | mehrfach, pfuetze, platte, saugen |
| 3 | Die Brücke ist eine Tür: Das Echo auf der Platte, das den Ausgang öffnet, reißt sie ein. | 2 | 9 | mehrfach, pfuetze, platte |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_06 — Radiergummi

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Radiergummi löscht, was hineinfällt: sieh zu und halte Abstand. | 1 | 4 | radierer |
| 2 | Die Platte triffst du nur von oben, die Stufe nur von unten: Am Schacht klebt der Radiergummi. | 2 | 7 | mehrfach, platte, radierer |
| 3 | Dein Echo liegt auf der Platte fest: Die zweite Platte lässt es in den Radiergummi fallen, und die Brücke schließt sich. | 2 | 8 | mehrfach, platte, radierer |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w01_07 — Leitern

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter hängt zu hoch: ein Echo ist die fehlende Sprosse. | 1 | 7 | leiter |
| 2 | Die Platte liegt tief im Leiterschacht: Dein Arm reicht nicht hin, aber dein Echo fällt. | 2 | 8 | leiter, mehrfach, pfuetze, platte |
| 3 | Unter dieser Leiter ist kein Boden: Die Stufe gehört daneben, und von der Sprosse holst du sie zurück. | 2 | 9 | leiter, mehrfach, pfuetze, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr). Geheimer Ausgang: Raum 3.

### w01_08 — Schiebeblöcke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block füllt die Grube, das Echo bleibt dir für die Stufe. | 1 | 8 | block |
| 2 | Nur der Block passt unter den Radiergummi auf die Platte: Füll erst die Pfütze, sonst versinkt er. | 2 | 10 | block, mehrfach, pfuetze, platte, radierer |
| 3 | Diesmal steht der Block nur im Weg: Lass ihn in der Pfütze versinken. | 2 | 8 | block, mehrfach, pfuetze |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w01_09 — Markierte Stellen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte hält hier nur an den markierten Stellen. | 1 | 4 | punkte |
| 2 | Der Punkt hängt über der Falltür: Wirf erst, wenn du von der Platte herunter bist, und hol die Stufe, bevor sie fällt. | 2 | 11 | mehrfach, pfuetze, platte, punkte, saugen |
| 3 | Der Punkt hängt über dem Block: Dort landet dein Echo eine Stufe höher. | 2 | 12 | block, mehrfach, punkte, saugen |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w01_10 — Fundstücke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Wer in den Riss tritt, steht am anderen Riss. | 1 | 6 | rift |
| 2 | Der Zettel trägt dich genau einmal: Hol deine Stufe zurück, bevor du ihn betrittst. | 2 | 10 | mehrfach, notiz, saugen |
| 3 | Der andere Riss hängt über einem Loch: Schick deine Stufe voraus und hol sie oben zurück. | 2 | 9 | mehrfach, pfuetze, rift, saugen |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w01_11 — Tintenfässer

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Echos zugleich, Tinte für eines: hol dir erst das Fass. | 2 | 10 | fass, mehrfach |
| 2 | Das Fass steht hinter dir: Hol es, bevor du den Zettel betrittst. | 2 | 12 | fass, mehrfach, notiz, pfuetze, saugen |
| 3 | Das Fass in der Grube ist ein Köder: Zwei Echos reichen, wenn du die Stufe aus der ersten Grube zurückholst. | 2 | 9 | fass, mehrfach, pfuetze, saugen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_12 — Die letzte Seite (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Riss führt in eine Kammer ohne Ausweg: Stopf ihn mit dem Block von oben zu. | 2 | 11 | block, leiter, mehrfach, pfuetze, rift |
| 2 | Der Block bleibt auf der Platte liegen, dein Echo nicht: Schieb ihn durch die Tür in den Radiergummi. | 1 | 10 | block, platte, radierer, saugen |
| 3 | Der Zettel trägt dein Echo, solange du ihn nicht selbst betrittst. | 2 | 11 | mehrfach, notiz, pfuetze, saugen |
| 4 | Die Platte öffnet die Brücke unter dir: Wirf erst, wenn du an der Leiter hängst, und nimm deine Stufe vorher mit. | 2 | 13 | leiter, mehrfach, pfuetze, platte, saugen |
| 5 | Von der Tür aus triffst du den Riss, aber sie geht unter dir auf: Wirf erst von der Kante. | 2 | 13 | mehrfach, pfuetze, platte, rift, saugen |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w01_13 — Randnotizen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter ist Brücke und Wurfplatz: Von ihren Sprossen triffst du die Platte, über sie kommst du hinüber. | 2 | 10 | leiter, mehrfach, platte |
| 2 | Die geschlossene Tür trägt dein Echo: Bau den Turm darauf und drück die Platte zuletzt. | 2 | 11 | mehrfach, platte, saugen |
| 3 | Auf diese Platte kommt kein Echo: Stell dich selbst darauf und lass die Falltür für dich arbeiten. | 2 | 8 | mehrfach, pfuetze, platte, radierer |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

## Welt 2 — Wüste

13 Level, 41 Räume.

### w02_01 — Treibsand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Sand trägt nichts: Erst ein Echo darin macht ihn zu Boden. | 1 | 7 | sand |
| 2 | Diesmal nicht füllen: Der Sand ist deine Falltür nach unten. | 2 | 8 | mehrfach, pfuetze, sand |
| 3 | Unter dem Sand wartet die Pfütze: Füll sie von der Leiter aus, bevor du springst. | 2 | 11 | leiter, mehrfach, pfuetze, sand |

Tropfen: Raum 2 (kostet 6 Aktionen mehr). Geheimer Ausgang: Raum 2.

### w02_02 — Felsbrocken

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Stoß genügt: Der Brocken rollt und fällt, bis ihn etwas aufhält. | 1 | 8 | boulder |
| 2 | Im Wasser versinkt der Brocken: Füll die Pfütze über ihn hinweg, dann rollt er bis auf die Platte. | 2 | 10 | boulder, mehrfach, pfuetze, platte |
| 3 | Die Falltür ist eine Weiche: Offen schickt sie den Brocken nach unten auf die zweite Platte. | 2 | 10 | boulder, mehrfach, pfuetze, platte, radierer |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w02_03 — Dornen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Dornen töten, auch von der Seite, und fressen jedes Echo: Geh über sie hinweg. | 1 | 7 | spikes |
| 2 | Am Fuß der Kante stehen Dornen: Der Weg führt oben über den Sand. | 2 | 8 | mehrfach, sand, spikes |
| 3 | Unter dem Dorn steigt niemand: Lass den Brocken liegen und geh von der Leiter über ihn hinweg. | 2 | 10 | boulder, leiter, mehrfach, pfuetze, spikes |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w02_04 — Wüstenwind

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Wind trägt jeden Wurf eine Zelle weiter: Ziele davor. | 1 | 6 | wind |
| 2 | Der Wind füllt das Feld dahinter: Tritt zurück, wenn du den nahen Sand treffen willst. | 2 | 8 | mehrfach, sand, spikes, wind |
| 3 | Mit Rückenwind fliegt die Bremse über den Brocken: Leg sie, bevor du schiebst. | 2 | 11 | boulder, mehrfach, spikes, wind |

Tropfen: Raum 2 (kostet 8 Aktionen mehr).

### w02_05 — Waage

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Echo auf der einen Schale hebt die andere, und dich mit ihr. | 1 | 6 | waage |
| 2 | Du bist das Gewicht: Deine Schale sinkt und öffnet den Stollen. Der Brocken ist ein Köder. | 2 | 11 | boulder, mehrfach, pfuetze, waage |
| 3 | Die gehobene Schale bringt dich in Wurfweite: Von ihr aus triffst du die Platte über den Dornen. | 2 | 13 | mehrfach, pfuetze, platte, saugen, spikes, waage |

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w02_06 — Geröll

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Dein eigenes Gegengewicht hält dich oben: Hol es zurück, dann sinkt die Schale in den Stollen. | 2 | 14 | mehrfach, platte, saugen, spikes, waage |
| 2 | Der Brocken liegt auf einer Falltür: Ein Echo auf der Platte daneben räumt ihn für dich weg. | 2 | 10 | boulder, mehrfach, platte, sand, saugen, spikes |
| 3 | Der Brocken gehört auf die Platte hinter dir: Steig über ihn und schieb ihn zurück. | 2 | 13 | boulder, mehrfach, platte, sand, saugen, spikes |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_07 — Flugsand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter dem Sand liegt die Platte: Nur du fällst hindurch. Halte die Tür mit den Füßen auf und wirf dein Echo zur zweiten Platte. | 2 | 9 | mehrfach, pfuetze, platte, sand, spikes |
| 2 | Gegenwind vor der Platte: Dein erstes Echo landet davor und wird dein Podest. | 2 | 13 | mehrfach, pfuetze, platte, saugen, wind |
| 3 | Stell dich in den Sandhaufen: Dort hält dein Körper den Wind von der Stufe ab. | 2 | 11 | mehrfach, pfuetze, platte, sand, saugen, wind |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w02_08 — Gleichgewicht

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter dem Dorn darf die Schale nicht steigen: Leg dein Echo auf die eigene. | 2 | 10 | mehrfach, pfuetze, saugen, spikes, waage |
| 2 | Die gehobene Schale ist eine Wand: Sie hält den Brocken genau auf der Platte an. | 2 | 10 | boulder, mehrfach, pfuetze, platte, saugen, waage |
| 3 | Unter der Leiter liegt eine Schale: Deine Sprosse versinkt mit ihr, das Gewicht gehört gegenüber. | 2 | 8 | leiter, mehrfach, pfuetze, spikes, waage |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w02_09 — Oase

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Platte jenseits der Dornen erreicht kein Wurf: Leg dein Echo oben auf die Falltür und tritt unten auf den Auslöser. | 2 | 11 | mehrfach, platte, spikes |
| 2 | Vom Boden trägt der Wind dein Echo in die Dornen: Von der Leiter aus trägt er es bis auf die Platte. | 2 | 12 | leiter, mehrfach, pfuetze, platte, saugen, spikes, wind |
| 3 | Der Brocken ist der Sockel: Mit einem Echo davor und einem auf seinem Rücken wird er zur Treppe. | 2 | 11 | boulder, mehrfach, pfuetze, saugen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_10 — Karawane

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Brocken darf nicht in die Mulde: Dort drückt er die Platte, und die reißt dir die Brücke ein. Steig über ihn. | 1 | 12 | boulder, platte, saugen, spikes |
| 2 | Zwei Brocken, die sich berühren, bewegt niemand mehr: Steig über den ersten und schieb beide von der Mitte aus auseinander. | 2 | 15 | boulder, mehrfach, pfuetze, platte, saugen |
| 3 | Was die eine Schale senkt, hebt die andere in den Dorn: Hol dein Gewicht zurück, bevor du weitergehst. | 2 | 12 | mehrfach, pfuetze, saugen, spikes, waage |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_11 — Fata Morgana

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Gefüllter Sand schwebt: Füll nur die Stufen, auf die du trittst. | 3 | 9 | mehrfach, sand, spikes |
| 2 | Auch deine Füße drücken die Platte: Im Stollen liegt der Auslöser für die Falltür unter dem Brocken. Nimm den Weg oben herum. | 1 | 12 | boulder, pfuetze, platte, saugen, spikes |
| 3 | Diesmal soll der Brocken versinken: Auf der Platte in der Mulde risse er dir die Brücke ein. | 2 | 10 | boulder, mehrfach, platte, sand, spikes |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w02_12 — Der Sandsturm (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Sturm über der Falltür: Leg dein Echo oben auf sie, und unten lässt die Platte es auf die ferne Schale fallen. | 2 | 11 | mehrfach, platte, spikes, waage, wind |
| 2 | Zwei Brocken im Sturm: Der eine gehört hinter dich auf die Schale, der andere in den Sand, und sie dürfen sich nie berühren. | 1 | 13 | boulder, sand, saugen, spikes, waage, wind |
| 3 | Eine Treppe gegen den Wind: Jede Stufe hält nur, wenn hinter ihr schon etwas steht. | 3 | 10 | mehrfach, pfuetze, saugen, spikes, wind |
| 4 | Die eine Schale hängt tief im Brunnen unter dem Sand: Ziele durch ihn hindurch. | 2 | 9 | mehrfach, pfuetze, sand, waage, wind |
| 5 | Sand, Brocken, Schale, Leiter: Der Wind trägt dein Echo über den Brocken in den Sand, und alles andere folgt. | 2 | 11 | boulder, leiter, mehrfach, pfuetze, sand, spikes, waage, wind |

Tropfen: Raum 4 (kostet 2 Aktionen mehr).

### w02_13 — Spuren im Sand (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Falltür ist erst Weiche, dann Brücke: Der Brocken fällt hindurch, du gehst darüber. | 2 | 10 | boulder, mehrfach, pfuetze, platte, radierer, saugen |
| 2 | Der Brocken gehört auf die Schale hinter dir: Steig über ihn, schieb ihn zurück, und die vordere Schale wird zur Stufe. | 2 | 16 | boulder, mehrfach, pfuetze, saugen, waage |
| 3 | Der Brocken rollt, bis ihn etwas aufhält: Die Bremse muss liegen, bevor du hinuntersteigst. | 2 | 8 | boulder, mehrfach, pfuetze, platte, spikes |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).

## Welt 3 — Schreibtisch

13 Level, 41 Räume.

### w03_01 — Nasse Tinte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Frische Tinte ist nass: Sie trägt dich erst nach zwei Zügen. | 1 | 7 | nass |
| 2 | Die Platte liegt unter dem Dach, und dein Echo auf ihr versperrt den Gang: Geh obenherum und schieb es von hinten darauf. | 2 | 16 | mehrfach, nass, pfuetze, platte, saugen |
| 3 | Zeitzünder: Die Stufe steht mit dir auf der Falltür. Erst die Stufe, dann vom letzten Feld der Zünder. | 3 | 10 | mehrfach, nass, pfuetze, platte, spikes |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w03_02 — Dünnes Papier

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Papier trägt dich, aber kein Echo: Wirf deine Stufe erst dahinter. | 1 | 8 | papier |
| 2 | Reiß dir dein eigenes Loch: Das erste Echo fällt durchs Blatt in die Pfütze, das zweite ist unten deine Stufe. | 3 | 10 | mehrfach, papier, pfuetze, platte, spikes |
| 3 | Das Blatt ist deine Brücke und der Deckel über der Platte: Erst hinüber, dann von drüben reißen. | 3 | 11 | mehrfach, papier, pfuetze, platte |

Tropfen: Raum 1 (kostet 1 Echo mehr). Geheimer Ausgang: Raum 2.

### w03_03 — Kaffeefleck

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Am Kaffeefleck bleibt Tinte kleben: eine Brücke mitten in der Luft. | 1 | 7 | kaffee |
| 2 | Von oben fängt der Fleck dein Echo ab: Geh erst hinunter und wirf unter ihm hindurch. | 2 | 12 | kaffee, mehrfach, pfuetze, platte, spikes |
| 3 | Wo ein Fleck über der Pfütze hängt, ist dein Echo eine Brücke, die du zurückholst: Füll nur die Pfütze ohne Fleck. | 3 | 12 | kaffee, mehrfach, pfuetze, saugen |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w03_04 — Schreibtischlampe

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Im Licht der Lampe trocknet Tinte sofort. | 1 | 7 | lampe, nass |
| 2 | Im Licht trocknet dein Echo auf dem Blatt und bricht durch: Wirf erst deinen Schatten an den Fleck, dann schieb es nass auf die Platte. | 2 | 11 | kaffee, lampe, mehrfach, nass, papier, pfuetze, platte, saugen, spikes |
| 3 | Im Licht zündet die Platte sofort: Erst dein Schatten am Fleck gibt dir die zwei Schritte über die Falltür. | 3 | 11 | kaffee, lampe, mehrfach, nass, pfuetze, platte, spikes |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w03_05 — Presse

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Presse ist nur bei jedem zweiten Zug ein Boden: Tritt auf sie, wenn sie offen steht. | 1 | 6 | presse |
| 2 | Hin und her laufen dreht den Takt nicht, nur ein Wurf oder ein Zurückholen: Leg dein Echo hinter dir ab und hol es auf der Insel zurück. | 2 | 11 | mehrfach, pfuetze, presse, saugen |
| 3 | Allein kommst du nie durch die Presse: Schieb den Block hinein und geh im nächsten Zug hinter ihm her. | 1 | 11 | block, platte, presse |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w03_06 — Zahnlücke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Lücke will ein Echo: Gib es ihr, dann ist der Weg für immer frei. | 2 | 8 | mehrfach, zahnluecke |
| 2 | Zähl deine Tinte: Der kurze Weg oben kostet zwei Echos für immer, und unten warten noch zwei Pfützen. | 3 | 14 | mehrfach, pfuetze, zahnluecke |
| 3 | Nicht die Wand, der Boden: Stopf die Lücke unter dem Block, dann fällt er auf die Platte. | 3 | 8 | block, kaffee, mehrfach, platte, spikes, zahnluecke |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w03_07 — Kleckse

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Am Fleck bleibt nur Tinte hängen: Über den ersten braucht der Block dein Echo, durch den zweiten soll er fallen. | 2 | 13 | block, kaffee, mehrfach, pfuetze, platte, saugen, spikes |
| 2 | Der Fleck im Schacht fängt dein Echo, den Block nicht: Diesmal fällt der Block zuerst. | 2 | 11 | block, kaffee, mehrfach, pfuetze, platte, spikes |
| 3 | Treppe aus Flecken über den Dornen: Eine nasse Stufe stößt du weg. Wirf voraus, solange du festen Boden hast. | 3 | 11 | kaffee, mehrfach, nass, pfuetze, saugen, spikes |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w03_08 — Ablage

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Im Licht wird das Echo zur Stufe, im Schatten bleibt es nass: Über das Papier trägt dich nur das nasse. | 2 | 11 | lampe, mehrfach, nass, papier, saugen, spikes, zahnluecke |
| 2 | Papier trägt dich und den Block, aber kein trockenes Echo: Auf diese Platte gehört der Block. | 3 | 14 | block, mehrfach, papier, pfuetze, platte, spikes, zahnluecke |
| 3 | Der Block zündet sofort, dein nasses Echo erst nach zwei Zügen: Wirf über den Block auf die Platte und tritt zurück, dann fällt er als Brücke in die Grube. | 2 | 9 | block, kaffee, mehrfach, nass, platte, spikes |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w03_09 — Überstunden

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Diesmal ist der Fleck im Schacht dein Netz: Wirf von oben, spring hinterher, und du landest vor dem Gang. | 2 | 11 | kaffee, mehrfach, nass, pfuetze, platte, saugen |
| 2 | Der Boden fällt, der Fleck hält: Steh auf deinem Echo am Fleck, wenn die Falltür aufgeht. | 3 | 10 | kaffee, mehrfach, nass, pfuetze, platte, spikes |
| 3 | Hol das Echo zurück, auf dem du stehst: Du fällst weiter, und die Tinte kommt mit. | 3 | 10 | kaffee, mehrfach, nass, pfuetze, platte, saugen, spikes |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w03_10 — Eselsohren

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block geht über das Blatt hinweg, statt hindurchzufallen: Reiß es auf, bevor du ihn schiebst. | 2 | 10 | block, mehrfach, papier, pfuetze, platte |
| 2 | Auf dem Blatt steht nur der Block, und auf dem Block deine Echos: ein Pfeiler bis an die Kante. | 3 | 12 | block, mehrfach, papier, pfuetze, saugen, spikes |
| 3 | Der nasse Tritt auf dem Blatt hält zwei Züge: Was trocknen muss, wirfst du vorher, den Tritt zuletzt und vom Rand. | 3 | 10 | mehrfach, nass, papier, pfuetze, spikes |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w03_11 — Lochzange

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Böden unter dir, Lücke und Blatt: Schick erst dein Echo durch beide, dann spring. | 3 | 9 | mehrfach, papier, pfuetze, zahnluecke |
| 2 | Durch den Riss kommt dein Echo nicht in die Lücke: Geh selbst, du landest auf ihr, und wirf es dir unter die Füße. | 3 | 13 | kaffee, mehrfach, rift, spikes, zahnluecke |
| 3 | Ein Echo, drei Aufgaben: erst der Stöpsel im Riss, dann das Gewicht auf der Platte, zuletzt deine Brücke. | 3 | 15 | kaffee, mehrfach, pfuetze, platte, rift, saugen, spikes, zahnluecke |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w03_12 — Abgabetermin (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Hier trocknet nichts von selbst: Im Dunkeln bleibt dein Echo weich und liegt auf dem Blatt, erst im Licht wird es zur Stufe. | 1 | 10 | lampe, nass, papier, saugen, spikes |
| 2 | Das Blatt ist der Lampenschirm: Wirf von oben darauf. Dein Echo trocknet, bricht durch und bleibt trocken am Fleck hängen. | 2 | 8 | kaffee, lampe, mehrfach, nass, papier, pfuetze, spikes |
| 3 | Die Tür ist der Lampenschirm, und dein Tritt auf die Platte öffnet sie: Lass den Tritt in der Grube liegen, er wird dein Gewicht. | 3 | 11 | kaffee, lampe, mehrfach, nass, papier, platte, spikes |
| 4 | Die Presse ist der Lampenschirm, und sie blinkt: Wirf deinen Tritt, solange das Licht brennt. Dein Wurf macht es aus. | 2 | 7 | lampe, mehrfach, nass, papier, pfuetze, presse, spikes |
| 5 | Die Lücke ist der Lampenschirm: Im Dunkeln ist dein Echo der Deckel über der Platte, im Licht ihr Gewicht. Öffne das Fenster zuletzt und von oben. | 2 | 13 | lampe, leiter, mehrfach, nass, platte, spikes, zahnluecke |

Tropfen: Raum 4 (kostet 8 Aktionen mehr).

### w03_13 — Randnotizen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Das Netz hält auch den Block: Park ihn am Fleck, geh unter ihm durch und zieh ihm von drüben das Echo weg. | 3 | 15 | block, kaffee, mehrfach, pfuetze, platte, saugen |
| 2 | Das Blatt fängt dich, der Fleck fängt dein Echo: Erst trägt dich das Blatt zur Platte, dann reißt du es auf und springst ins Netz. | 3 | 16 | kaffee, mehrfach, papier, pfuetze, platte, saugen, spikes |
| 3 | Der Block ist der Deckel über der Lücke, und unter ihr liegt die Pfütze: Schieb ihn weg, füll durch die Lücke, dann kommt er von der Seite auf die Platte. | 3 | 13 | block, mehrfach, pfuetze, platte, zahnluecke |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).
