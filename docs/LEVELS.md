# Level-Katalog

Erzeugt von `tools/solver/make_levels_md.py` aus den Manifesten und den
Solver-Kennzahlen. Nicht von Hand ändern. Pro Raum: Ideenzeile, `par`
(Echos der Minimallösung), Länge der Minimallösung in Aktionen, Mechaniken.
Stand: 65 Level, 207 Räume.

## Welt 1 — Notizbuch

13 Level, 41 Räume.

### w01_01 — Erste Schritte

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tippe auf das Ziel: kleine Stufen steigt Inky von selbst. | 0 | 5 | laufen |
| 2 | Hinunter fällst du gratis, auf die hohe Stufe hilft dir ein Echo. | 1 | 4 | Kern |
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
| 1 | Die Tür bleibt nur offen, solange etwas auf der Platte steht. | 1 | 7 | platte, tuer |
| 2 | Diese Grube hat keinen Boden: Das Echo auf der Platte ist zugleich deine Stufe nach oben. | 2 | 8 | mehrfach, platte, tuer |
| 3 | Die geschlossene Tür ist eine Stufe, und sie darf unter dir aufgehen. | 2 | 9 | mehrfach, platte, tuer |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w01_05 — Pfützen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zwei Pfützen, eine Stufe: Was die Pfütze nimmt, gibt sie nicht zurück. | 2 | 12 | mehrfach, pfuetze, saugen |
| 2 | Du stehst auf einer Falltür über der Pfütze: Erst offen wird die Pfütze zum Boden. | 2 | 10 | mehrfach, pfuetze, platte, saugen, tuer |
| 3 | Die Brücke ist eine Tür: Das Echo auf der Platte, das den Ausgang öffnet, reißt sie ein. | 2 | 9 | mehrfach, pfuetze, platte, tuer |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_06 — Radiergummi

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Auf dieser Seite klebt der Radiergummi an der Kante: Geh unter ihm durch und bau die Stufen drüben. | 2 | 11 | mehrfach, radierer |
| 2 | Vor der Tür hängt der Radiergummi über deinem Kopf: Steig nicht über sie, geh durch sie hindurch. | 2 | 11 | mehrfach, platte, radierer, saugen, tuer |
| 3 | Die Tür liegt im Boden: Erst ist sie das Loch, durch das du hinaufkommst, dann trägt sie deine letzte Stufe. | 2 | 14 | mehrfach, platte, radierer, saugen, tuer |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).

### w01_07 — Leitern

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter hängt zu hoch: ein Echo ist die fehlende Sprosse. | 1 | 7 | leiter |
| 2 | Die Platte liegt tief im Leiterschacht: Dein Arm reicht nicht hin, aber dein Echo fällt. | 2 | 8 | leiter, mehrfach, pfuetze, platte, tuer |
| 3 | Unter dieser Leiter ist kein Boden: Die Stufe gehört daneben, und von der Sprosse holst du sie zurück. | 2 | 9 | leiter, mehrfach, pfuetze, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr). Geheimer Ausgang: Raum 3.

### w01_08 — Schiebeblöcke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Block füllt die Grube, das Echo bleibt dir für die Stufe. | 1 | 8 | block |
| 2 | Nur der Block passt unter den Radiergummi auf die Platte: Füll erst die Pfütze, sonst versinkt er. | 2 | 10 | block, mehrfach, pfuetze, platte, radierer, tuer |
| 3 | Diesmal steht der Block nur im Weg: Lass ihn in der Pfütze versinken. | 2 | 8 | block, mehrfach, pfuetze |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

### w01_09 — Markierte Stellen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Tinte hält hier nur an den markierten Stellen. | 1 | 4 | punkte |
| 2 | Der Punkt hängt über der Falltür: Wirf erst, wenn du von der Platte herunter bist, und hol die Stufe, bevor sie fällt. | 2 | 11 | mehrfach, pfuetze, platte, punkte, saugen, tuer |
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
| 2 | Der Fresser ist der Einzige, der die Platte wieder freigibt: Lass ihn dein Echo holen, wenn du unten bist. | 2 | 10 | fresser, mehrfach, platte, tuer |
| 3 | Das Fass in der Grube ist ein Köder: Zwei Echos reichen, wenn du die Stufe aus der ersten Grube zurückholst. | 2 | 9 | fass, mehrfach, pfuetze, saugen |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w01_12 — Die letzte Seite (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Riss führt in eine Kammer ohne Ausweg: Stopf ihn mit dem Block von oben zu. | 2 | 11 | block, leiter, mehrfach, pfuetze, rift |
| 2 | Der Block bleibt auf der Platte liegen, dein Echo nicht: Schieb ihn durch die Tür in den Radiergummi. | 1 | 10 | block, platte, radierer, saugen, tuer |
| 3 | Der Zettel trägt dein Echo, solange du ihn nicht selbst betrittst. | 2 | 11 | mehrfach, notiz, pfuetze, saugen |
| 4 | Die Platte öffnet die Brücke unter dir: Wirf erst, wenn du an der Leiter hängst, und nimm deine Stufe vorher mit. | 2 | 13 | leiter, mehrfach, pfuetze, platte, saugen, tuer |
| 5 | Eine fast leere Seite: Von der Leiter aus baust du den Turm, und oben lässt du dich auf ihn fallen. | 2 | 13 | leiter, mehrfach, pfuetze, saugen |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w01_13 — Randnotizen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Leiter ist Brücke und Wurfplatz: Von ihren Sprossen triffst du die Platte, über sie kommst du hinüber. | 2 | 10 | leiter, mehrfach, platte, tuer |
| 2 | Die geschlossene Tür trägt dein Echo: Bau den Turm darauf und drück die Platte zuletzt. | 2 | 11 | mehrfach, platte, saugen, tuer |
| 3 | Auf diese Platte kommt kein Echo: Stell dich selbst darauf und lass die Falltür für dich arbeiten. | 2 | 8 | mehrfach, pfuetze, platte, radierer, tuer |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).

## Welt 2 — Wüste

13 Level, 41 Räume.

### w02_01 — Treibsand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Sand trägt nichts: Erst ein Echo darin macht ihn zu Boden. | 1 | 7 | sand |
| 2 | Diesmal nicht füllen: Der Sand ist deine Falltür nach unten. | 2 | 8 | mehrfach, pfuetze, sand |
| 3 | Unter dem Sand wartet die Pfütze: Füll sie von der Leiter aus, bevor du springst. | 2 | 11 | leiter, mehrfach, pfuetze, sand |

Tropfen: Raum 2 (kostet 6 Aktionen mehr).

### w02_02 — Felsbrocken

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | An der ersten Lücke fällt der Brocken senkrecht und bleibt liegen: Genau dort ist er deine Stufe. | 1 | 6 | boulder |
| 2 | Ein fallender Brocken zerschlägt die rissige Wand und fällt weiter, bis auf die Tür: Stoß ihn von dort auf die Platte, dann geht sie auf. | 1 | 8 | boulder, platte, risswand, tuer |
| 3 | Im Wasser versinkt der Brocken: Füll die Pfütze über ihn hinweg, dann rollt er durch die rissige Wand und bleibt in der Mulde dahinter liegen. | 2 | 10 | boulder, mehrfach, pfuetze, risswand |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w02_03 — Dornen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Dornen töten, auch von der Seite, und fressen jedes Echo: Geh über sie hinweg. | 1 | 7 | spikes |
| 2 | Am Fuß der Kante stehen Dornen: Der Weg führt oben über den Sand. | 2 | 8 | mehrfach, sand, spikes |
| 3 | Stößt du den Brocken an, wird er zur Brücke in den Dorn: Lass ihn liegen, steig von der Leiter über ihn hinweg und geh unter dem Dorn hindurch. | 2 | 11 | boulder, leiter, mehrfach, pfuetze, spikes |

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
| 1 | Die schwerere Schale sinkt, gleich schwer ruhen beide: Erst zwei Echos gegenüber heben dich. | 2 | 5 | mehrfach, waage |
| 2 | Du bist das Gewicht: Deine Schale sinkt und öffnet den Stollen. Der Brocken ist ein Köder. | 2 | 11 | boulder, mehrfach, pfuetze, waage |
| 3 | Der Brocken wiegt so viel wie du: Erst mit einem Echo auf ihm trägt dich die gehobene Schale in Wurfweite der Platte. | 2 | 11 | boulder, mehrfach, pfuetze, platte, saugen, spikes, tuer, waage |

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w02_06 — Glut

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Glut frisst den Boden auf dich zu, eine Zelle alle zwei Züge. Steh auf dem Sims, bevor sie unter deiner Stufe ankommt. | 1 | 7 | glut |
| 2 | Die Glut liegt mitten im Weg. Wirf dein Echo auf sie: Es löscht sie und ist weg, aber die Zelle bleibt Boden. | 1 | 7 | glut |
| 3 | Die Glut frisst sich zum Ausgang, und dein Weg dorthin führt unten herum. Lösch sie, bevor du springst. | 1 | 11 | glut, leiter |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w02_07 — Schwelbrand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter dem Sand brennt die Glut. Lass sie ausbrennen: Dann ist der Sand deine Tür nach unten. | 1 | 7 | glut, pfuetze, sand |
| 2 | Zwei Gluten, dazwischen Sand. Lösch die linke, bevor sie dir den Boden unter den Füßen frisst. Durch den Sand fällst du nach unten, und das zweite Echo füllt die Pfütze. | 2 | 9 | glut, mehrfach, pfuetze, sand |
| 3 | Zwei Gluten fressen sich unter dir aufeinander zu. Lösch die, auf die dich der Sand fallen lässt, und halte die zweite auf, bevor sie unter dich kommt. Wo sie schon gebrannt hat, ist dein Weg nach unten. | 2 | 7 | glut, mehrfach, pfuetze, sand |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w02_08 — Gleichgewicht

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter dem Dorn darf die Schale nicht steigen: Leg dein Echo auf die eigene. | 2 | 10 | leiter, mehrfach, pfuetze, saugen, spikes, waage |
| 2 | Die gehobene Schale ist eine Wand: Sie hält den Brocken genau auf der Platte an. | 2 | 10 | boulder, mehrfach, pfuetze, platte, saugen, tuer, waage |
| 3 | Zwei Fenster, zwei Echos und eine Schale, die mit dir steigt. | 2 | 9 | leiter, mehrfach, platte, spikes, tuer, waage |

Tropfen: Raum 1 (kostet 6 Aktionen mehr). Geheimer Ausgang: Raum 3.

### w02_09 — Funkenflug

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter der Glut liegt dein Weg nach unten, aber sie frisst sich auch zu dir. Der Wind weht dir entgegen: Ziel auf die Glut selbst. | 1 | 6 | glut, wind |
| 2 | Der Wind trägt jedes Echo eine Zelle nach rechts. Riegel die Glut auf deiner Seite ab und lass sie nach rechts brennen: Sie stürzt den Brocken in den Gang, und dein zweites Echo wird die Stufe über ihn. | 2 | 9 | boulder, glut, mehrfach, wind |
| 3 | Die Glut frisst die Decke über dir weg, und durch ihr Loch steigst du hinauf. Aber sie frisst auch auf den Ausgang zu. Der Wind weht nach links. | 2 | 11 | glut, mehrfach, saugen, wind |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w02_10 — Karawane

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Brocken darf nicht in die Mulde: Dort drückt er die Platte, und die reißt dir die Brücke ein. Steig über ihn. | 1 | 12 | boulder, platte, saugen, spikes, tuer |
| 2 | Ein Brocken rollt nur auf Boden: Steig über ihn, füll die Mulde hinter dir bis zum Rand und stoß ihn dann zurück, durch die rissige Wand auf die Platte. | 2 | 12 | boulder, mehrfach, platte, risswand, saugen, tuer |
| 3 | Was die eine Schale senkt, hebt die andere in den Dorn: Hol dein Gewicht zurück, bevor du weitergehst. | 2 | 12 | mehrfach, pfuetze, saugen, spikes, waage |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w02_11 — Fata Morgana

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Gefüllter Sand schwebt: Füll nur die Stufen, auf die du trittst. | 3 | 9 | mehrfach, sand, spikes |
| 2 | Auch deine Füße drücken die Platte: Im Stollen liegt der Auslöser für die Falltür unter dem Brocken. Nimm den Weg oben herum. | 1 | 12 | boulder, pfuetze, platte, saugen, spikes, tuer |
| 3 | Diesmal soll der Brocken versinken: Auf der Platte in der Mulde risse er dir die Brücke ein. | 2 | 10 | boulder, mehrfach, platte, sand, spikes, tuer |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w02_12 — Zorn (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Brocken liegt hinter dir, und am Ende des Gangs glüht der Rand. Lösch ihn, solange dein Wurf hinreicht, dann steig über den Brocken und stoß ihn in den Schacht. | 2 | 14 | boulder, glut, mehrfach, risswand, saugen, spikes |
| 2 | Der Brocken auf der linken Schale wiegt nur so viel wie du. Das Feuer, das ihn fallen lässt, brennt dir auch das Fenster frei, durch das du nachlegst. | 3 | 9 | boulder, glut, mehrfach, sand, spikes, waage |
| 3 | Der Wind trägt jedes Echo ein Feld nach rechts. Die Glut vor dem Schacht triffst du nur, wenn du links neben sie zielst. | 2 | 9 | glut, mehrfach, spikes, wind |
| 4 | Der Sand ist deine Falltür, und darunter brennt der Boden, auf dem du landest. Lösch ihn, ohne den Sand zu treffen. | 3 | 9 | glut, mehrfach, sand, spikes |
| 5 | Alles brennt, und unter dem Sims wartet der Ausgang. Die Glut neben dir muss durchbrennen, sonst kommst du nie hinunter. | 2 | 8 | glut, mehrfach, spikes |

Tropfen: Raum 1 (kostet 3 Aktionen mehr).

### w02_13 — Alte Seite (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Wie damals steht der Block nur im Weg: Lass ihn in der Pfütze versinken. | 2 | 8 | block, mehrfach, pfuetze |
| 2 | Dieselbe Grube, aber an ihrem Grund brennt Glut: Lösch sie, bevor der Brocken hineinfällt. | 2 | 8 | boulder, glut, mehrfach |
| 3 | Wieder soll der Brocken in die Grube, aber noch trägt ihn die Glut: Lass sie ausbrennen, dann stoß ihn und spring ihm nach. | 2 | 13 | boulder, glut, mehrfach, pfuetze, risswand, saugen |

Tropfen: Raum 2 (kostet 2 Aktionen mehr).

## Welt 3 — Origami

13 Level, 41 Räume.

### w03_01 — Der erste Knick

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Gefaltetes ist Luft: Erst ein Echo auf der Platte faltet den Boden auf. | 1 | 8 | faltboden, platte |
| 2 | Eine Platte auf ihrem eigenen Faltboden hält sich selbst: Dein Echo ist dort Gewicht und Stufe zugleich. | 1 | 8 | faltboden, platte, spikes |
| 3 | Ein Echo, drei Aufgaben: Platte, Stufe, und von oben durch den offenen Faltboden zurück auf die Platte. | 1 | 16 | faltboden, pfuetze, platte, saugen |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w03_02 — Auf und zu

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Auf, zu, auf: Drück die Platte erst, wenn du in der Falte stehst, und lass sie los, damit der Block unter die Tür fällt. | 2 | 10 | block, faltboden, mehrfach, platte, saugen, tuer |
| 2 | Dieselbe Platte faltet den Boden auf und öffnet die Klappe, auf der du stehst: Geh erst von ihr herunter. | 2 | 9 | faltboden, mehrfach, pfuetze, platte, spikes, tuer |
| 3 | Nimm dir den Boden selbst weg: Stell dich über die trockene Stelle und hol dein Echo zurück. | 2 | 9 | faltboden, mehrfach, pfuetze, platte, saugen |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w03_03 — Schiffchen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Steig von der Seite aufs Schiff: Es trägt dich bis ans Ende des Wassers. | 1 | 4 | pfuetze, schiff |
| 2 | Das Schiff liegt am falschen Ufer: Geh oben hin, es fährt dich unten zurück. | 2 | 8 | mehrfach, pfuetze, sand, schiff |
| 3 | Eine geschlossene Tür über dem Wasser hält das Schiff auf: Öffne sie, bevor du hinuntersteigst. | 2 | 11 | mehrfach, pfuetze, platte, schiff, tuer |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w03_04 — Wie damals

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Was im Faltboden liegt, hält ihn offen: Erst wenn du dein Echo aus der Nische holst, faltet sie sich zu und trägt die letzte Stufe. | 3 | 12 | faltboden, mehrfach, platte, saugen, spikes |
| 2 | Mitten im Wasser aussteigen: Ein Echo im Wasser hält das Schiff unter der Leiter an. | 2 | 11 | leiter, mehrfach, pfuetze, schiff |
| 3 | Von oben gelandet fährt das Schiff nicht: Füll das Wasser hinter dir, das ist dein Anlauf. | 3 | 10 | mehrfach, pfuetze, schiff |

Tropfen: Raum 2 (kostet 1 Aktionen mehr).

### w03_05 — Faltfrosch

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Was auf dem Frosch landet, fliegt: drei Felder weit, über die Grube hinweg. | 1 | 5 | frosch |
| 2 | Der Frosch wirft dich nur hinüber, nie zurück: Was drüben die Tür öffnen soll, legst du vorher hin. | 2 | 6 | frosch, mehrfach, platte, tuer |
| 3 | Die Platte faltet auch den Boden, auf dem der Frosch dich landen lässt: Flieg zuerst, drück sie danach. | 2 | 8 | faltboden, frosch, mehrfach, platte, spikes |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w03_06 — Weitwurf

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Auch dein Echo fliegt: Schick es über den Frosch auf die Platte, die du nicht erreichst. | 2 | 6 | frosch, mehrfach, pfuetze, platte, tuer |
| 2 | Auch der Block fliegt: Schieb ihn über den Frosch auf die Platte. Dein Echo brauchst du als Stufe, zweimal. | 1 | 12 | block, faltboden, frosch, platte, saugen, spikes |
| 3 | Die gefüllte Pfütze am Ziel ist ein Prellbock: Erst wenn sie gefüllt ist, prallt der Block an ihr ab in die Kerbe, und du landest auf ihm. | 2 | 9 | block, frosch, mehrfach, pfuetze, platte, tuer |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w03_07 — Seidenpapier

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Seidenpapier trägt dich, aber kein Echo: Reiß es dort auf, wo du hinunter willst. | 1 | 7 | papier |
| 2 | Zerreiß das Papier hinter dem Ausgang: Zwei Echos füllen den Schacht, bis du daraus zur Tür hinaufsteigen kannst. | 2 | 10 | mehrfach, papier, saugen, spikes |
| 3 | Erst das Echo über den Frosch: Es zerreißt das Papier und füllt das Wasser darunter, dann fliegst du hinterher. | 1 | 7 | frosch, papier, pfuetze |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w03_08 — Schnipp

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Zu Fuß kommst du im falschen Takt an der Schere an: Ein Wurf dreht den Takt. | 1 | 10 | lichtfalle, saugen |
| 2 | Die Grube mit der Schere füllt kein Echo: Geh oben herum, über ein Echo unter dem offenen Faltboden. Den Block vor dem Ausgang trägt erst die freie Platte an seinen Platz. | 2 | 11 | block, faltboden, lichtfalle, mehrfach, platte, saugen |
| 3 | Das Schiff fährt dich in die Schere: Stell vorher den Takt, dann leg dein Echo als Fracht darauf. | 2 | 9 | lichtfalle, mehrfach, pfuetze, schiff |

Tropfen: Raum 3 (kostet 16 Aktionen mehr).

### w03_09 — Gegenwind

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Wind treibt jeden Wurf am Schacht vorbei, der Frosch nicht: Er wirft dein Echo an die geschlossene Tür, und es fällt davor auf ihre Platte. | 2 | 8 | frosch, mehrfach, platte, saugen, spikes, tuer, wind |
| 2 | Ziel auf den hinteren Dorn: Der Fächer trägt dein Echo über ihn hinweg in die Lücke dahinter. | 2 | 13 | lichtfalle, mehrfach, papier, saugen, spikes, wind |
| 3 | Die Platte liegt unter einer Decke, die kein Wurf durchdringt: Der Wind trägt dein Echo hin, und der Faltboden trägt dich über die Dornen. | 2 | 7 | faltboden, mehrfach, platte, spikes, wind |

Tropfen: Raum 3 (kostet 2 Aktionen mehr).

### w03_10 — Fähre

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Ausgang liegt jetzt oben links, und die Platte sitzt auf ihrem eigenen Faltboden: Nur wer auf ihr steht, hält den Boden unter sich. | 2 | 9 | faltboden, mehrfach, platte, saugen |
| 2 | Das Schiff soll liegen bleiben: Der Frosch setzt dich von oben darauf, dann fährt es nicht. | 1 | 10 | faltboden, frosch, leiter, pfuetze, platte, schiff |
| 3 | Füll das Wasser nicht: Der Faltboden hält das Schiff an, und dasselbe Echo trägt dich oben. | 2 | 9 | faltboden, leiter, mehrfach, pfuetze, platte, schiff |

Tropfen: Raum 2 (kostet 5 Aktionen mehr).

### w03_11 — Faltplan

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Dein Echo reißt das Papier und fällt in die Schere: Hol es heraus, bevor sie zuschnappt, dann kommst du im ruhigen Takt hinunter. | 2 | 13 | frosch, lichtfalle, mehrfach, papier, saugen, spikes |
| 2 | Zwei Platten, zwei Böden, ein Schiff: Das erste Echo opferst du dem Wasser, damit du überhaupt zum Schiff kommst. | 3 | 12 | faltboden, mehrfach, pfuetze, platte, schiff |
| 3 | Stell dich in die Bahn des Froschs: Dann hüpft dein Echo nur, bleibt liegen und wird die Stufe zum Ausgang. | 2 | 14 | faltboden, frosch, mehrfach, platte, saugen |

Tropfen: Raum 2 (kostet 4 Aktionen mehr). Geheimer Ausgang: Raum 3.

### w03_12 — Tausend Kraniche (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Frosch bringt dich hinüber und wieder zu sich zurück: Erst beim zweiten Flug liegt dein Echo auf der Platte, auf der du angefangen hast. | 2 | 9 | frosch, mehrfach, pfuetze, platte, tuer |
| 2 | Rückblick auf w03_11_03 (stell dich in seine Bahn), jetzt mit Platte und Stufe: Stell dich in seinen Flug: Der Frosch legt dein Echo neben sich ab, und dann ruht er, wenn du auf ihn trittst. | 2 | 10 | frosch, mehrfach, platte, saugen, tuer |
| 3 | Der Frosch wirft auch dein Echo: Es landet in der Kuhle hinter dem Schacht, und du landest darauf. Hinüber kommt keins ohne ihn. | 3 | 12 | frosch, mehrfach, papier, pfuetze, saugen |
| 4 | Drei Würfe hat der Frosch noch, und alle drei gehen in dieselbe Grube: zwei Echos füllen sie, dann trägt er dich hinüber und taucht ab. Erst dann fährt das Schiff durch seine Stelle. | 2 | 4 | frosch, mehrfach, pfuetze, schiff |
| 5 | Rückblick auf w03_08_03 (Takt drehen, Echo als Fracht), jetzt mit der leeren Stelle: Allein weiter: Dein erstes Echo reißt das Papier und hält die Platte, das zweite fährt als Fracht mit dir zurück bis zu der Stelle, wo der Frosch saß. | 2 | 15 | lichtfalle, mehrfach, papier, pfuetze, platte, saugen, schiff, tuer |

Tropfen: Raum 2 (kostet 15 Aktionen mehr).

### w03_13 — Verkehrt gefaltet (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Hier ist die Platte der Schlüssel zum Loch: Steig in den offenen Boden und hol dein Echo zurück, dann schließt er sich unter dir. | 2 | 14 | falt_verkehrt, faltboden, mehrfach, platte, saugen |
| 2 | Ein Echo auf der Platte öffnet dir das Loch nach unten; hol es zurück, bevor du zur Fähre gehst, sonst fehlt drüben der Boden. | 2 | 14 | falt_verkehrt, faltboden, mehrfach, papier, pfuetze, platte, saugen, schiff |
| 3 | Zwei Echos fliegen voraus und bauen dir drüben die Landung; das untere hält die Platte, die dir den Boden öffnet. Dann fliegst du hinterher und gehst im offenen Takt durch die Schere. | 2 | 8 | falt_verkehrt, faltboden, frosch, lichtfalle, mehrfach, platte, saugen, spikes |

Tropfen: Raum 1 (kostet 1 Echo mehr).

## Welt 4 — Regen

13 Level, 41 Räume.

### w04_01 — Es regnet

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Es regnet durch jede Lücke im Dach. Ein Echo im Regen hält drei Züge, du auch. | 1 | 6 | regen |
| 2 | Du stehst schon im Regen. Das nahe Dach liegt links, der Ausgang rechts. | 1 | 7 | regen |
| 3 | Unter dem Boden liegt ein trockener Keller. Hinein kommt man leicht. | 1 | 8 | regen |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w04_02 — Unterstand

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Wand ist drei hoch, davor liegt eine Stufe. Hier unten regnet es nicht. | 2 | 5 | mehrfach, regen |
| 2 | Vom Vorsprung siehst du die tiefe Grube unter dem Dach. Dazwischen liegen zwei Regenfelder. | 2 | 7 | mehrfach, regen |
| 3 | Die Stufe unter dem Vordach bleibt liegen. Oben wartet eine Grube im Regen. | 1 | 10 | regen, saugen |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w04_03 — Rüberschieben

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Vor dem Ausgang liegt eine Grube, und über dir ist offener Himmel. Ein nasser Stein ist keine Stufe, aber er lässt sich schieben. | 1 | 5 | regen |
| 2 | Die Platte liegt hinter dir unter der niedrigen Decke. Darauf werfen kann man nicht. | 1 | 10 | platte, regen, tuer |
| 3 | Hier drin ist alles trocken. Über dem Platz vor der Nische sitzt eine Klappe im Dach. | 1 | 6 | platte, regen, tuer |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w04_04 — Aufgehängt

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Vier Regenfelder am Stück. In der Mitte hängt ein Haken. | 1 | 7 | haken, regen |
| 2 | Vor der Wand ist kein Boden, nur ein Haken über dem Schacht. | 1 | 4 | haken, regen |
| 3 | Die Platte liegt im Regen. Ein nasser Stein drückt sie nicht. Über ihr hängt ein Haken. | 2 | 7 | haken, mehrfach, platte, regen, tuer |

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w04_05 — Durchweicht

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Weichpapier trägt dich ein einziges Mal. Hinter dir reißt es. | 1 | 8 | regen, weichpapier |
| 2 | Ein Bogen Weichpapier hängt als Vordach über der Grube. Er hält den Regen ab, solange nichts auf ihm liegt. | 1 | 8 | regen, weichpapier |
| 3 | Zwei Stege aus Weichpapier über dem Wasser. Die Platte für die Tür liegt links unten. | 1 | 7 | pfuetze, platte, regen, tuer, weichpapier |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w04_06 — Zu schwer

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Block steht im Gang, dahinter liegt ein Bogen Weichpapier über einem Schacht. | 1 | 8 | block, regen, weichpapier |
| 2 | Im Schacht hängt ein Bogen Weichpapier. Wer hineinspringt, steht darauf und kommt nicht mehr weg. | 1 | 5 | regen, weichpapier |
| 3 | Der Block muss hinunter zur Platte. Unter der Kante liegt Weichpapier, und daneben hängt ein Haken. | 1 | 10 | block, haken, platte, regen, saugen, tuer, weichpapier |

Tropfen: Raum 3 (kostet 7 Aktionen mehr).

### w04_07 — Schirm

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Oben steht ein Block neben einem Haken. Unten liegen drei Felder Regen vor dem Ausgang. | 1 | 13 | block, haken, regen |
| 2 | Die Platte liegt links im Regenschacht. Die Tür ist tief unten rechts. | 2 | 6 | haken, mehrfach, platte, regen, tuer |
| 3 | Durch ein Loch im Boden fällt der Regen in eine Grube. Der Block daneben soll unten zur Platte. | 1 | 16 | block, platte, regen, tuer |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w04_08 — Löschblatt

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Vor der hohen Stufe liegt ein Löschblatt im Regen. | 1 | 6 | loeschblatt, regen |
| 2 | Das Löschblatt liegt schon in Wurfweite. Davor ist eine Grube im Regen. | 1 | 9 | loeschblatt, regen, saugen |
| 3 | Unten liegt ein Brocken, am Ende des Gangs die Platte, dahinter ein Löschblatt im Regen. | 1 | 10 | boulder, loeschblatt, platte, regen, tuer |

Tropfen: Raum 2 (kostet 5 Aktionen mehr).

### w04_09 — Die Wolke

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Es regnet nur unter der Wolke, und die Wolke folgt dir. | 1 | 5 | regen, wolke |
| 2 | Die Platte liegt unter der Wolke, und über ihr hängt ein Haken. Was du zurücklässt, trocknet. | 1 | 9 | haken, platte, regen, tuer, wolke |
| 3 | Zwei Platten öffnen dieselbe Tür. Die eine liegt unter einem Dach, die andere im Freien. | 1 | 9 | platte, regen, tuer, wolke |

Tropfen: Raum 2 (kostet 8 Aktionen mehr).

### w04_10 — Weglocken

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Stopper hält die Wolke auf. Dahinter bleibt es trocken. | 1 | 6 | regen, wolke |
| 2 | Über dir hängt ein Haken auf der Höhe der Wolke. Der Ausgang liegt oben auf dem Steg, auf dem Rückweg. | 1 | 13 | haken, leiter, regen, wolke |
| 3 | Die Platte liegt in einer Nische, davor ein Oberlicht über Weichpapier. Die Wolke steht hinter dir. | 1 | 8 | platte, regen, tuer, weichpapier, wolke |

Tropfen: Raum 1 (kostet 8 Aktionen mehr).

### w04_11 — Es wird dunkel

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Das Dunkel steht direkt neben dir. Alle drei Züge nimmt es ein Feld, auch das, auf dem du eben noch gestanden hast. Lauf, es kommt. | 1 | 9 | dunkel |
| 2 | Das Dunkel sitzt über dem Steg zum Ausgang. Dein Weg führt unten herum und die Leiter hinauf. | 1 | 8 | dunkel, leiter |
| 3 | Neben der Leiter fällt ein Schacht ohne Boden in die Tiefe. Das Dunkel kriecht von der Seite herein und füllt ihn Feld für Feld. | 1 | 6 | dunkel, leiter |

Tropfen: Raum 3 (kostet 3 Aktionen mehr). Geheimer Ausgang: Raum 3.

### w04_12 — Wolkenbruch (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Inky steht unter der Wolke vor einer tiefen Grube. In der Decke über dem Gang schläft das Dunkel, und hinten wartet die hohe Stufe zum Ausgang. | 1 | 10 | dunkel, regen, wolke |
| 2 | Inky steht auf einem Sims. Vor ihm hängt ein leerer Haken über einer Grube, unten in der Grube liegt die Platte im Regen. Hinter dem Sims führt ein Schacht hinab zur Tür. | 2 | 10 | haken, mehrfach, platte, regen, tuer |
| 3 | Vier Felder Regen bis zur hohen Stufe am Ausgang. Über dem Gang hängen zwei Haken, und neben dem Ausgang kriecht das Dunkel herab. | 2 | 9 | dunkel, haken, loeschblatt, mehrfach, regen |
| 4 | Inky steht oben neben einem Brocken. Links fällt ein Schacht ab: erst ein Bogen Weichpapier, darunter ein Haken, ganz unten die Platte für die Tür. Rechts ist über einem zweiten Haken die Decke offen, dort regnet es. | 2 | 16 | boulder, haken, mehrfach, platte, regen, tuer, weichpapier |
| 5 | Kein Regen mehr. Inky steht am Grund einer Mulde, Stufen führen nach beiden Seiten hinauf. Oben in beiden Ecken sitzt das Dunkel. | 0 | 3 | dunkel, laufen |

Tropfen: Raum 2 (kostet 5 Aktionen mehr).

### w04_13 — Platzregen (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein einziges Regenfeld im Gang. Darunter eine flache Grube mit Löschblatt, darüber ein Haken. | 1 | 6 | haken, loeschblatt, regen |
| 2 | Durch ein Loch im Dach regnet es bis in den unteren Gang. Im Boden des oberen Gangs hängt dort ein Haken, davor steht ein Block. | 1 | 12 | block, haken, regen |
| 3 | Zwei Regenfelder nebeneinander, über jedem ein Haken. Über dem Ausgang wartet das Dunkel. | 2 | 8 | dunkel, haken, mehrfach, regen |

Tropfen: Raum 2 (kostet 5 Aktionen mehr).

## Welt 5 — Tuschebild

13 Level, 43 Räume.

### w05_01 — Ein Strich

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Echo auf dem Pinselpunkt zieht die ganze Brücke. | 1 | 7 | pinsel |
| 2 | Der Strich endet vor dem Block: Erst muss er ins Wasser, und schieben kannst du nur von hinten. | 1 | 14 | block, pfuetze, pinsel |
| 3 | Der Strich als Deckel: Er hält den Block über dem Schacht, bis er auf der Platte liegt. | 1 | 7 | block, pfuetze, pinsel, platte, tuer |

Tropfen: Raum 3 (kostet 6 Aktionen mehr).

### w05_02 — Nach oben

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Ein Echo auf dem Pinselpunkt, eine Leiter bis unter die Decke. | 1 | 10 | pinsel_hoch |
| 2 | Das alte Echo auf dem Block kommt nicht zurück: Steig darauf, und wenn der Block weicht, fällt es dir als Stufe hin. | 1 | 12 | altes_echo, block, pfuetze, saugen |
| 3 | Die Leiter hält dich auf Höhe des Blocks. Danach wird sie zur Stufe im Schacht. | 1 | 9 | block, pinsel_hoch, platte, saugen, tuer |

Tropfen: Raum 3 (kostet 4 Aktionen mehr).

### w05_03 — Wegwischen

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Hol das Echo unter deinen Füßen zurück: Du fällst mit allem, was auf dem Strich liegt. | 2 | 9 | mehrfach, pfuetze, pinsel, saugen |
| 2 | Du stehst deinem eigenen Strich im Weg: Wisch ihn weg und zieh ihn neu, wenn du woanders stehst. | 2 | 13 | mehrfach, pfuetze, pinsel, pinsel_hoch, saugen |
| 3 | Ein kurzer Strich lässt ein Fenster: Stell erst ein Echo in seine Bahn. | 2 | 13 | mehrfach, pfuetze, pinsel, saugen |

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w05_04 — Frische Tusche

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Frische Tusche trägt nicht: Wirf, warte zwei Aktionen, dann steig. | 1 | 13 | nass, saugen |
| 2 | Nasse Tusche drückt die Platte noch nicht: Solange sie trocknet, trägt dich die Klappe über dem Wasser. | 2 | 10 | mehrfach, nass, pfuetze, platte, tuer |
| 3 | Der Strich kommt erst beim Trocknen: Lass das alte Echo erst fallen, wenn die Brücke liegt. Dann ist es deine Stufe. | 1 | 11 | altes_echo, nass, pinsel, platte, tuer |

Tropfen: Raum 1 (kostet 6 Aktionen mehr).

### w05_05 — Papierlaterne

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Unter der Laterne ist frische Tusche sofort trocken: Dort brauchst du nicht zu warten. | 1 | 6 | lampe, nass |
| 2 | Das Pinsel-Echo im Licht wirft Schatten in den Schacht: Erst die Stufe unten, dann die Brücke oben. | 2 | 13 | lampe, mehrfach, nass, pinsel, saugen |
| 3 | Am Rand ist kein Platz zum Warten: Nur der Pinselpunkt im Licht zieht den Strich sofort. | 1 | 10 | lampe, nass, pfuetze, pinsel, saugen |

Tropfen: Raum 1 (kostet 1 Echo mehr).

### w05_06 — Koi

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Koi trägt dich über den Teich: Steig auf, wenn er am Ufer liegt oder gerade ankommt. | 1 | 7 | koi, pfuetze |
| 2 | Der Koi schwimmt unter der Tür durch, du nicht: Dein Echo hält sie auf, und du holst es zurück, während du in der Tür steckst. | 1 | 10 | koi, pfuetze, platte, saugen, tuer |
| 3 | Wirf das Echo auf den Koi: Er trägt es unter die Kante, und dort ist es deine Stufe. | 2 | 10 | koi, mehrfach, pfuetze, saugen |

Tropfen: Raum 2 (kostet 4 Aktionen mehr).

### w05_07 — Gezeiten

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Nur dein Echo fährt: Der Koi trägt es durch den Tunnel zum Pinselpunkt, und der Strich, der dort wächst, ist deine Brücke. | 2 | 9 | koi, mehrfach, pfuetze, pinsel |
| 2 | Hol den Pinselpunkt zurück, während dein Echo auf dem Strich liegt und du obendrauf: Ihr fallt zusammen auf den Koi. | 2 | 9 | koi, mehrfach, pfuetze, pinsel, saugen, spikes |
| 3 | Wieder trägt der Koi ein Echo zum Pinselpunkt, aber ein altes: Es zieht keinen Strich, es bleibt nur. Reite hin und steig darauf. | 1 | 16 | altes_echo, koi, pfuetze, pinsel, saugen |

Tropfen: Raum 2 (kostet 1 Echo mehr).

### w05_08 — Bambus

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Neben dir wacht der Bambus auf, unter dir hält er still: Steig ab, damit er wächst, und im richtigen Moment wieder auf. | 1 | 10 | bambus |
| 2 | Der Spross im Gang wächst zu, sobald du ihn verlässt: Was du davor liegen lässt, bekommst du nicht mehr zurück. | 2 | 13 | bambus, mehrfach, pinsel, saugen, spikes |
| 3 | Den Deckel brauchst du später: Erst trägt dein Echo dich über den Schacht, dann holst du es zurück, und der Bambus wächst darunter als Säule herauf. | 2 | 12 | bambus, mehrfach, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr).

### w05_09 — Das Siegel

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Das Siegel stampft jede zweite Aktion. Zu Fuß kommst du im falschen Takt an: Ein Wurf dreht ihn. | 1 | 8 | presse |
| 2 | Das Siegel zerstört das Echo, das man hindurchschieben will: Wirf über das offene Siegel hinweg und schieb drüben. | 1 | 9 | nass, platte, presse, tuer |
| 3 | Siegel und Bambus schlagen im selben Takt: Dein Echo dreht erst den Takt am Siegel und wird dann die Stufe neben dem wachsenden Bambus. | 2 | 13 | bambus, mehrfach, presse, saugen |

Tropfen: Raum 1 (kostet 2 Aktionen mehr).

### w05_10 — Bildaufbau

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Solange du auf dem Spross stehst, schläft er: Zieh den Strich über deinen Kopf, bevor du gehst. Er ist Deckel und Brücke zugleich. | 2 | 16 | bambus, leiter, mehrfach, pinsel |
| 2 | Der Koi braucht freie Bahn, der Strich nimmt sie ihm: Mit dem Strich pendelt er im halben Teich und kommt im Takt unter die Lücke. Danach holst du dir die Tinte zurück. | 2 | 13 | koi, mehrfach, nass, pfuetze, pinsel, saugen |
| 3 | Erst die Treppe aus Bambus, dann die Leiter aus Tusche: Für den Pinselpunkt holst du dir ein Echo von der Treppe zurück. | 2 | 14 | bambus, mehrfach, pinsel_hoch, saugen |

Tropfen: Raum 1 (kostet 1 Echo mehr). Geheimer Ausgang: Raum 1.

### w05_11 — Leere

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Der Pinselpunkt liegt am Grund des Schachts: Wirf von oben. Wer zuerst hinunterspringt, steht selbst auf dem Punkt. | 2 | 7 | mehrfach, pinsel_hoch |
| 2 | Zwei Pinselpunkte ziehen dieselbe Brücke: Nimm den drüben. Nur dort, wo du ankommst, holst du dein Echo zurück. | 3 | 12 | mehrfach, pfuetze, pinsel, saugen |
| 3 | Ruhe vor dem Ende: Hier kann dich nichts töten. Der Pinselpunkt hält dein erstes Echo fest, und der Bambus wächst neben deiner Treppe mit. | 2 | 9 | bambus, mehrfach, pinsel |

Tropfen: Raum 1 (kostet 4 Aktionen mehr).

### w05_12 — Unter der Lampe (Abschlusslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Die Presse ist die Decke für den Bambus: Er wächst bis knapp unter sie und keine Zelle höher. Die zweite Stufe baust du dir, indem du den Block unter deinem Echo wegschiebst. Die Nische hinter dem Spross schluckt den Block, wenn du ihn zu weit schiebst. | 2 | 16 | bambus, block, mehrfach, nass, presse, saugen |
| 2 | Schirm und Brücke: Dein Echo ist zuerst der Schirm unter der Lampe und am Ende die Brücke vor dem Ausgang. Zwei Echos liegen in der Mulde, und nur das untere darf das Licht sehen. | 3 | 16 | lampe, leiter, mehrfach, nass, pinsel_hoch, platte, saugen, spikes, tuer |
| 3 | Das alte Echo trägt dich über das Wasser, aber eine Stufe zu hoch, und zurückholen kannst du es nicht: Halt ihm den Pinselpunkt zu, dann versinkt es unter dir. Den Zug dafür gibt dir dein eigenes Echo am Ufer. | 2 | 15 | altes_echo, koi, mehrfach, pfuetze, pinsel_hoch, platte, saugen, tuer |
| 4 | Die Lampe hängt über dem Pinselpunkt hinter dem Teich, nicht über deinem Weg: Nur dort wird eine Stufe trocken, und nur der Koi bringt dich hin. | 3 | 11 | koi, lampe, mehrfach, nass, pfuetze, pinsel |
| 5 | Das offene Blatt: Pinselpunkte über das ganze Blatt, ein Bambus in der Ecke und mehr Tinte, als du brauchst. Mal, was du willst: Fünf Wege führen hinaus, über die Leiter in der Mitte, über zwei Leitern am rechten Rand, über eine Ranke knapp über dem Boden, über den Bambus oder hoch oben unter der Decke. | 2 | 11 | bambus, leiter, mehrfach, pinsel, pinsel_hoch |

Tropfen: Raum 4 (kostet 1 Echo mehr).

### w05_13 — Die leere Seite (Bonuslevel)

| Raum | Idee | par | Länge | Mechaniken |
|---|---|---|---|---|
| 1 | Notizbuch: Zwei Echos, drei Aufgaben. Eins füllt das Wasser unter der Falltür, das andere hält die Platte und wird danach deine Stufe. Zurück holst du es durch den Radiergummi hindurch. | 2 | 14 | mehrfach, pfuetze, platte, radierer, saugen, tuer |
| 2 | Wüste: Lösch nicht die Glut, lösch den Boden neben ihr. Sie brennt dir das Loch nach unten, und dein Echo hält das Feuer von deinen Füßen fern. Das zweite fällt durch das Loch in den Sand. | 2 | 8 | glut, mehrfach, sand, spikes |
| 3 | Origami: Der Frosch wirft weiter als du. Dein erstes Echo fliegt über ihn in den Schacht, landet auf der Platte und faltet den Boden darüber zu. Erst dann springst du selbst. | 2 | 6 | faltboden, frosch, mehrfach, platte |
| 4 | Regen: Wirf vom trockenen Sims in den Regen und schieb das nasse Echo im Gehen bis auf das Löschblatt. Deine zweite Stufe bleibt nur unter der Finsternis trocken, und die kommt herunter. | 2 | 9 | dunkel, loeschblatt, mehrfach, punkte, regen |
| 5 | Tusche: Ruhe am Ende. Die Brücke hat zwei Hälften: Die eine malst du, die andere wächst. Weck erst den Bambus in der Grube, dann wirf dein Echo auf den Pinselpunkt. | 1 | 13 | bambus, pinsel |

Tropfen: Raum 5 (kostet 4 Aktionen mehr).
