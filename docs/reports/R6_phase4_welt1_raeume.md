# Runde 6, Phase 4: Anhang, alle Räume von Welt 1

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w01_01 „Erste Schritte“ (normal)

Zustände 28 / 13 / 39 (Median 28), Sackgassen-Anteil Median 0.00.

### w01_01_01 (Lehrraum)

```
########
#####.E#
####..##
###..###
##..####
#S.#####
########
```

- **Idee:** Tippe auf das Ziel: kleine Stufen steigt Inky von selbst.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 8x7, par 0, ink 1, Länge 5, Minimallösungen 1, Zustände 28, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R R R R R`

### w01_01_02 (Lehrraum)

```
######
#S..##
###.##
###.##
###.##
###.##
#...##
#.####
#E####
######
```

- **Idee:** Fallen ist gratis, egal wie tief.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 6x10, par 0, ink 1, Länge 4, Minimallösungen 1, Zustände 13, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R R L L`

### w01_01_03 (Lehrraum)

```
##########
#....#####
##..*#####
###S....##
#######.##
#######E.#
##########
```

- **Idee:** Links oder rechts: der Tropfen liegt abseits des Ausgangs.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 10x7, par 0, ink 1, Länge 4, Minimallösungen 1, Zustände 39, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R R R R`

## w01_02 „Ein Teil von dir“ (normal)

Zustände 119 / 50 / 40 (Median 50), Sackgassen-Anteil Median 0.00.

### w01_02_01 (Lehrraum)

```
#########
#S.....E#
###..####
####.####
#########
```

- **Idee:** Wirf ein Stück von dir in das Loch, dann trägt es dich.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 9x5, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 119, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R R T4,1 R R R R`

### w01_02_02 (Lehrraum)

```
#######
#.....#
#E....#
##...##
##..S##
#######
```

- **Idee:** Ein Echo ist fest: steig darauf.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 7x6, par 1, ink 2, Länge 4, Minimallösungen 1, Zustände 50, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `L T2,2 L L`

### w01_02_03 (Lehrraum)

```
##########
#####...##
#####..E##
#*.....###
#S.....###
###..#####
####.#####
##########
```

- **Idee:** Ein Echo, zwei Aufgaben: erst füllt es die Grube, dann holst du es zurück.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 9, Minimallösungen 1, Zustände 40, tödliche Schritte 0, route_danger 0, Sackgassen 0.10, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R R T4,3 R R S4,6 T6,2 R R`

## w01_03 „Tinte ist Budget“ (normal)

Zustände 27 / 36 / 117 (Median 36), Sackgassen-Anteil Median 0.33.

### w01_03_01 (Lehrraum)

```
######
#....#
#...E#
#...##
#...##
#S#.##
######
```

- **Idee:** Zwei Echos übereinander sind ein Turm, und Inky wird blass.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 6x7, par 2, ink 2, Länge 5, Minimallösungen 1, Zustände 27, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R T3,2 T3,2 R R`

### w01_03_02 (Lehrraum)

```
#########
#.......#
#.......#
#*..#..E#
#S..#..##
#####..##
#########
```

- **Idee:** Wer springt, bevor er sein Echo zurückholt, kommt nicht weiter: nimm den Schritt zurück.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 9x7, par 1, ink 1, Länge 9, Minimallösungen 1, Zustände 36, tödliche Schritte 0, route_danger 0, Sackgassen 0.33, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `R T3,2 R R S3,4 R T6,3 R R`

### w01_03_03

```
##########
#S...#####
##.#.....#
##.#....E#
####...###
####...###
####.#.###
##########
```

- **Idee:** Erst Grube, dann Turm: dieselbe Tinte muss zweimal arbeiten.
- **Irrweg:** -
- **Gedanke:** -
- **Strafe:** -
- **Art:** -
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 117, tödliche Schritte 0, route_danger 0, Sackgassen 0.45, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: 
- **Lösung:** `T2,1 R R S2,3 R R T6,3 T6,3 R R R`

## w01_04 „Platte und Tür“ (normal)

Zustände 137 / 165 / 304 (Median 165), Sackgassen-Anteil Median 0.20.

### w01_04_01 (Lehrraum)

```
#########
#....#..#
#S.P.D.E#
#########
```

- **Idee:** Die Tür bleibt nur offen, solange etwas auf der Platte steht.
- **Irrweg:** Der Spieler läuft zur Tür, stellt sich selbst auf die Platte und sieht die Tür wieder zufallen, sobald er losgeht.
- **Gedanke:** Die Platte braucht ein Gewicht, das bleibt: Ein Echo hält die Tür offen, während du hindurchgehst.
- **Strafe:** Keine: Die Tür ist zu, bis das Echo liegt.
- **Art:** stuetze
- **Kennzahlen:** 9x4, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 137, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,2`): umweg, Mechaniken: platte
- **Lösung:** `R R R T3,1 R R R`

### w01_04_02

```
#########
#*....###
#..##.###
#SP...###
####..DE#
####..###
####..###
####.####
```

- **Idee:** Diese Grube hat keinen Boden: Das Echo auf der Platte ist zugleich deine Stufe nach oben.
- **Irrweg:** Der Spieler füllt die Grube vor der Tür mit einem Echo, wie er es in Level 2 gelernt hat, und das Echo fällt aus dem Raum.
- **Gedanke:** Über den Abgrund führt nur der Sims. Das Echo auf der Platte öffnet die Tür und hebt dich auf den Sims; das zweite wirfst du in den Schacht, bevor du springst, und landest darauf.
- **Strafe:** Die Tinte ist verloren, mit einem Echo fehlt unten die Stufe zur Tür: Sackgasse. Wer in die Grube läuft oder neben dem Absatz hinuntertritt, stürzt ab.
- **Art:** knappheit
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 165, tödliche Schritte 51, route_danger 1, Sackgassen 0.42, verlorene Tinte 65, Falle (`trap: 4,3`): unloesbar, Mechaniken: platte
- **Lösung:** `T2,1 R R R T5,1 R R R`

### w01_04_03

```
#########
#ED..####
####...##
#....D..#
#.S.##.P#
######.##
```

- **Idee:** Die geschlossene Tür ist eine Stufe, und sie darf unter dir aufgehen.
- **Irrweg:** Der Spieler stellt sein Echo als Stufe auf den Absatz vor der Tür und kommt nicht hinauf: Dort steht es zwei hoch. Die Platte hinter dem Abgrund trifft er von nirgends.
- **Gedanke:** Steig auf die Tür: Von dort legst du die Stufe auf den Absatz und triffst die Platte. Die Tür geht unter dir auf, du fällst nur in den Rahmen, und die Stufe bringt dich wieder hinaus.
- **Strafe:** Ein Wurf neben die Nische fällt in den Abgrund und ist verloren; wer aus dem offenen Türrahmen weitergeht, stürzt ab.
- **Art:** umdeutung
- **Kennzahlen:** 9x6, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 304, tödliche Schritte 74, route_danger 3, Sackgassen 0.20, verlorene Tinte 70, Falle (`trap: 4,3`): umweg, Mechaniken: platte
- **Lösung:** `R R R T4,1 T7,3 L L L L`

## w01_05 „Pfützen“ (normal)

Zustände 301 / 128 / 165 (Median 165), Sackgassen-Anteil Median 0.23.

### w01_05_01 (Lehrraum)

```
##########
#.......E#
#..##...##
#.S.....##
###~##~###
##########
```

- **Idee:** Zwei Pfützen, eine Stufe: Was die Pfütze nimmt, gibt sie nicht zurück.
- **Irrweg:** Der Spieler füllt die erste Pfütze vor seinen Füßen, dann die zweite, und steht ohne Tinte vor der hohen Kante.
- **Gedanke:** Gefüllt bleibt gefüllt. Die erste Pfütze lässt sich über den Sims umgehen, und die Stufe dafür holst du zurück.
- **Strafe:** Sackgasse vor der Kante; wer trotzdem wirft, löst sich auf.
- **Art:** knappheit
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 301, tödliche Schritte 104, route_danger 2, Sackgassen 0.34, verlorene Tinte 0, Falle (`trap: 3,3`): unloesbar, Mechaniken: pfuetze
- **Lösung:** `L T2,1 R R R R T6,1 S2,3 R T7,1 R R`

### w01_05_02

```
##########
#...######
#.P.S#####
####D..###
####~#..E#
#######~##
```

- **Idee:** Du stehst auf einer Falltür über der Pfütze: Erst offen wird die Pfütze zum Boden.
- **Irrweg:** Der Spieler wirft sofort ein Echo auf die Platte, weil eine Platte nach einem Echo verlangt, und die Platte öffnet die Falltür unter ihm.
- **Gedanke:** Die Platte öffnet alles, was ihr gehört. Tritt erst zur Seite. Ist die Falltür offen, lässt sich die Pfütze darunter füllen, und die Grube ist der Weg nach unten. Dort holst du das Echo von der Platte zurück: Die zweite Pfütze braucht es.
- **Strafe:** Tod in der Pfütze. Wer unten weitergeht, ohne das Echo zurückzuholen, steht ohne Tinte vor der zweiten Pfütze.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 128, tödliche Schritte 10, route_danger 2, Sackgassen 0.23, verlorene Tinte 0, Falle (`trap: 2,1`): tot, Mechaniken: pfuetze, platte
- **Lösung:** `L T2,1 T4,2 R S2,2 R R T7,4 R R`

### w01_05_03

```
##########
#..*.#####
#SP....DE#
###D#~####
###.######
```

- **Idee:** Die Brücke ist eine Tür: Das Echo auf der Platte, das den Ausgang öffnet, reißt sie ein.
- **Irrweg:** Der Spieler legt zuerst ein Echo auf die Platte, die Brücke klappt weg, und er wirft das zweite Echo in den Abgrund, als wäre er eine Pfütze.
- **Gedanke:** Erst über die geschlossene Brücke gehen, dann von drüben auf die Platte werfen. Nur die Pfütze behält, was man ihr gibt.
- **Strafe:** Das Echo fällt aus dem Raum und ist verloren; wer in die Lücke läuft, stürzt ab.
- **Art:** stoeren
- **Kennzahlen:** 10x5, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 165, tödliche Schritte 40, route_danger 3, Sackgassen 0.22, verlorene Tinte 53, Falle (`trap: 2,1`): umweg, Mechaniken: pfuetze, platte
- **Lösung:** `R R R T2,1 T5,2 R R R R`

## w01_06 „Radiergummi“ (normal)

Zustände 135 / 205 / 119 (Median 135), Sackgassen-Anteil Median 0.28.

### w01_06_01 (Lehrraum)

```
#########
#......E#
#......##
#...S..##
#.#######
#x#######
#########
```

- **Idee:** Der Radiergummi löscht, was hineinfällt: sieh zu und halte Abstand.
- **Irrweg:** Der Spieler probiert aus, was der Vorführ-Klecks zeigt, und wirft ein Echo in den Schacht mit dem Radiergummi.
- **Gedanke:** Was der Radiergummi berührt, ist weg, auch die Tinte dafür. Die Stufe gehört an die Kante rechts.
- **Strafe:** Das Echo ist gelöscht und kommt nicht zurück; wer in den Schacht tritt, wird ausradiert.
- **Art:** richtung
- **Kennzahlen:** 9x7, par 1, ink 2, Länge 4, Minimallösungen 1, Zustände 135, tödliche Schritte 27, route_danger 0, Sackgassen 0.04, verlorene Tinte 53, Falle (`trap: 6,3`): nein, Mechaniken: radierer
- **Lösung:** `R T6,1 R R`

### w01_06_02

```
#########
#.S.....#
###..P###
###.x####
#*....DE#
##...####
##...####
#########
```

- **Idee:** Die Platte triffst du nur von oben, die Stufe nur von unten: Am Schacht klebt der Radiergummi.
- **Irrweg:** Der Spieler springt hinunter, weil unten Stufe, Tür und Ausgang liegen, und erreicht die Platte auf dem Sims nicht mehr. Oder er wirft beide Echos von oben, und das zweite fällt durch den Radiergummi.
- **Gedanke:** Von oben nur das Echo für die Platte. Die Stufe wirfst du erst unten, flach unter dem Radiergummi hindurch.
- **Strafe:** Unten ohne offene Tür: Sackgasse. Ein Echo, das durch den Radiergummi fällt, ist gelöscht.
- **Art:** reihenfolge
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 7, Minimallösungen 1, Zustände 205, tödliche Schritte 0, route_danger 0, Sackgassen 0.79, verlorene Tinte 41, Falle (`trap: m3,1`): unloesbar, Mechaniken: platte, radierer
- **Lösung:** `T5,1 R T4,4 R R R R`

### w01_06_03

```
##########
#...x...E#
#.S.D..Q##
#P####D###
#F####x###
#x########
```

- **Idee:** Dein Echo liegt auf der Platte fest: Die zweite Platte lässt es in den Radiergummi fallen, und die Brücke schließt sich.
- **Irrweg:** Der Spieler geht durch die offene Tür, steht vor der aufgeklappten Brücke und wirft sein zweites Echo in die Lücke, als wäre sie eine Grube.
- **Gedanke:** Die Platte hält Tür und Brücke zugleich offen, und zurückholen kannst du das Echo von drüben nicht. Wirf das zweite auf die Platte hinter der Lücke: Sie öffnet die Falltür unter dem ersten. Es ist geopfert, die Brücke ist zu.
- **Strafe:** Das Echo in der Lücke ist gelöscht: Sackgasse. Wer gegen die geschlossene Tür läuft, steigt in den Radiergummi über ihr; wer in die Lücke tritt, fällt hinein.
- **Art:** opfern
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 119, tödliche Schritte 41, route_danger 3, Sackgassen 0.28, verlorene Tinte 37, Falle (`trap: 6,2`): nein, Mechaniken: platte, radierer
- **Lösung:** `R T1,1 R R T7,1 R R R`

## w01_07 „Leitern“ (normal)

Zustände 494 / 440 / 564 (Median 494), Sackgassen-Anteil Median 0.09.

### w01_07_01 (Lehrraum)

```
########
#...HE##
#...H###
#...H###
#.*....#
#S.....#
########
```

- **Idee:** Die Leiter hängt zu hoch: ein Echo ist die fehlende Sprosse.
- **Irrweg:** Der Spieler tippt auf die Leiter und kommt nicht hinauf: Die unterste Sprosse hängt zu hoch.
- **Gedanke:** Ein Echo unter der Leiter ist die fehlende Sprosse.
- **Strafe:** Keine: Inky bleibt unten stehen.
- **Art:** stuetze
- **Kennzahlen:** 8x7, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 494, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,5`): nein, Mechaniken: leiter
- **Lösung:** `R R T4,3 R U U R`

### w01_07_02

```
#########
#.....#.#
#S.H..DE#
###H#.###
###H#~###
###H#####
###.#####
###P#####
#########
```

- **Idee:** Die Platte liegt tief im Leiterschacht: Dein Arm reicht nicht hin, aber dein Echo fällt.
- **Irrweg:** Der Spieler steigt die Leiter hinunter, um die Platte zu erreichen, lässt sich fallen und sitzt im Schacht fest: Die unterste Sprosse hängt zu hoch.
- **Gedanke:** Du musst nicht hinunter. Ein Echo, das du in den Schacht wirfst, fällt bis auf die Platte.
- **Strafe:** Sackgasse im Schacht; wer oben in die Grube mit der Pfütze läuft, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 9x9, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 440, tödliche Schritte 38, route_danger 2, Sackgassen 0.09, verlorene Tinte 0, Falle (`trap: m2,2`): nein, Mechaniken: leiter, pfuetze, platte
- **Lösung:** `R R R T3,1 T5,1 R R R`

### w01_07_03

```
########
#...H..#
#.##H.E#
#X##H.##
##..H.##
#S...~##
####.###
```

- **Idee:** Unter dieser Leiter ist kein Boden: Die Stufe gehört daneben, und von der Sprosse holst du sie zurück.
- **Irrweg:** Der Spieler wirft ein Echo unter die Leiter, weil ein Echo die fehlende Sprosse ist, und es fällt in den Abgrund.
- **Gedanke:** Stell die Stufe neben das Loch und steig seitlich auf die Sprosse. Von dort holst du sie zurück: Drüben warten Pfütze und Kante, und beide wollen Tinte.
- **Strafe:** Die Tinte ist verloren, für Pfütze und Stufe reicht ein Echo nicht: Sackgasse. Wer unter die Leiter tritt, von der untersten Sprosse absteigt oder in die Pfütze läuft, stirbt.
- **Art:** richtung
- **Kennzahlen:** 8x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 564, tödliche Schritte 316, route_danger 4, Sackgassen 0.28, verlorene Tinte 346, Falle (`trap: 4,5`): unloesbar, Mechaniken: geheim, leiter, pfuetze
- **Lösung:** `R T3,4 R R T5,2 S3,5 T5,2 R R`

## w01_08 „Schiebeblöcke“ (normal)

Zustände 204 / 188 / 143 (Median 188), Sackgassen-Anteil Median 0.57.

### w01_08_01 (Lehrraum)

```
##########
######..E#
######..##
#S.B....##
#####.####
#####.####
##########
```

- **Idee:** Der Block füllt die Grube, das Echo bleibt dir für die Stufe.
- **Irrweg:** Der Spieler wirft ein Echo in die Grube, wie er es gewohnt ist, statt den Block hineinzuschieben.
- **Gedanke:** Der Block füllt die Grube von selbst. Das Echo bleibt frei für die Stufe.
- **Strafe:** Keine Gefahr: Mit zwei Echos geht auch der Umweg.
- **Art:** knappheit
- **Kennzahlen:** 10x7, par 1, ink 2, Länge 8, Minimallösungen 1, Zustände 204, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 2,3`): umweg, Mechaniken: block
- **Lösung:** `R R R R R T7,1 R R`

### w01_08_02

```
##########
#x.*...#.#
#P.BS..DE#
##~##~####
##########
```

- **Idee:** Nur der Block passt unter den Radiergummi auf die Platte: Füll erst die Pfütze, sonst versinkt er.
- **Irrweg:** Der Spieler schiebt den Block sofort zur Platte, und er versinkt in der Pfütze davor. Will er die Platte dann mit einem Echo drücken, wie in Level 4, löscht es der Radiergummi darüber.
- **Gedanke:** Auf diese Platte kommt kein Wurf. Erst die Pfütze füllen, über den Block hinweg, dann den Block hinüberschieben; die zweite Pfütze vor der Tür braucht das andere Echo.
- **Strafe:** Der Block ist weg, die Tür bleibt zu: Sackgasse. Das Echo im Radiergummi ist verloren; wer in eine offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x5, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 188, tödliche Schritte 79, route_danger 3, Sackgassen 0.60, verlorene Tinte 16, Falle (`trap: m3,2`): unloesbar, Mechaniken: block, pfuetze, platte, radierer
- **Lösung:** `T2,1 L L R R T5,1 R R R R`

### w01_08_03

```
#########
######.E#
##..#..##
#SB....##
###~#####
```

- **Idee:** Diesmal steht der Block nur im Weg: Lass ihn in der Pfütze versinken.
- **Irrweg:** Der Spieler füllt zuerst die Pfütze, wie er es eben gelernt hat, und schiebt den Block hinüber: Im niedrigen Gang klemmt er vor der Kante.
- **Gedanke:** Nicht jeder Block wird gebraucht. Die Pfütze räumt ihn weg; danach füllst du sie und hast das zweite Echo für die Stufe.
- **Strafe:** Der Block versperrt den Gang für immer: Sackgasse. Wer in die offene Pfütze tritt, stirbt.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 9x5, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 143, tödliche Schritte 11, route_danger 1, Sackgassen 0.57, verlorene Tinte 0, Falle (`trap: 3,2`): unloesbar, Mechaniken: block, pfuetze
- **Lösung:** `R T3,2 R R R T6,1 R R`

## w01_09 „Markierte Stellen“ (normal)

Zustände 18 / 61 / 322 (Median 61), Sackgassen-Anteil Median 0.44.

### w01_09_01 (Lehrraum)

```
#########
#..###..#
#E.###..#
##.....*#
##o.S..o#
#########
```

- **Idee:** Tinte hält hier nur an den markierten Stellen.
- **Irrweg:** Der Spieler will sein Echo dorthin werfen, wo er es braucht, aber Tinte hält nur an den zwei Punkten.
- **Gedanke:** Der linke Punkt ist die Stufe zum Ausgang, der rechte die zum Tropfen.
- **Strafe:** Keine: Ein Wurf neben den Punkt geht nicht.
- **Art:** richtung
- **Kennzahlen:** 9x6, par 1, ink 1, Länge 4, Minimallösungen 1, Zustände 18, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 2,4`): nein, Mechaniken: punkte
- **Lösung:** `L T2,4 L L`

### w01_09_02

```
##########
#.....####
#.o....DE#
#S..o#~###
##P..#####
####D#####
####.#####
```

- **Idee:** Der Punkt hängt über der Falltür: Wirf erst, wenn du von der Platte herunter bist, und hol die Stufe, bevor sie fällt.
- **Irrweg:** Der Spieler landet auf der Platte, sieht den Punkt in Reichweite und wirft: Die Falltür ist offen, das Echo fällt in den Abgrund. Oder er lässt die Stufe auf der Falltür stehen und wirft das zweite Echo auf die Platte.
- **Gedanke:** Solange etwas auf der Platte steht, ist der Punkt eine Falle. Einen Schritt weiter trägt die Falltür dein Echo. Von der Kante holst du es zurück, füllst die Pfütze und wirfst erst dann durch den anderen Punkt auf die Platte.
- **Strafe:** Verlorene Tinte: Für Pfütze und Platte reicht ein Echo nicht, Sackgasse. Wer bei offener Falltür weitergeht, stürzt ab; wer in die offene Pfütze tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 61, tödliche Schritte 16, route_danger 2, Sackgassen 0.44, verlorene Tinte 18, Falle (`trap: 2,2`): umweg, Mechaniken: pfuetze, platte, punkte
- **Lösung:** `R R T4,3 R R T6,3 S4,4 T2,2 R R R`

### w01_09_03

```
#########
######.E#
#####..##
##.o.oo##
#SB....##
###.#####
#########
```

- **Idee:** Der Punkt hängt über dem Block: Dort landet dein Echo eine Stufe höher.
- **Irrweg:** Der Spieler läuft los und schiebt den Block in die Grube. Dort liegt er fest, und zwei Echos reichen nicht mehr bis zur hohen Kante.
- **Gedanke:** Tinte hält nur an den Punkten, aber sie fällt, bis etwas sie aufhält. Füll erst die Grube über den Block hinweg, schieb ihn unter den letzten Punkt und hol das Echo aus der Grube zurück: eines als Stufe davor, eines auf den Block.
- **Strafe:** Der Block in der Grube ist verloren: Sackgasse. Für Inky selbst gibt es hier keine Gefahr.
- **Art:** umdeutung
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 322, tödliche Schritte 0, route_danger 0, Sackgassen 0.63, verlorene Tinte 0, Falle (`trap: m2,4`): unloesbar, Mechaniken: block, punkte
- **Lösung:** `T3,3 R R R R L T5,3 S3,5 R T6,3 R R`

## w01_10 „Fundstücke“ (normal)

Zustände 26 / 200 / 66 (Median 66), Sackgassen-Anteil Median 0.38.

### w01_10_01 (Lehrraum)

```
##########
#S....R#R#
###..###.#
####.###E#
##########
```

- **Idee:** Wer in den Riss tritt, steht am anderen Riss.
- **Irrweg:** Der Spieler sucht einen Weg um die Wand herum und baut Stufen, wo keine helfen.
- **Gedanke:** Der Riss ist der Weg: Wer hineintritt, steht am anderen.
- **Strafe:** Keine Gefahr, keine Sackgasse.
- **Art:** umdeutung
- **Kennzahlen:** 10x5, par 1, ink 1, Länge 6, Minimallösungen 1, Zustände 26, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,1`): nein, Mechaniken: rift
- **Lösung:** `R R T4,1 R R R`

### w01_10_02 (Lehrraum)

```
#########
######.E#
#####..##
#*.....##
#..#N#.##
#S.#.####
####.####
####.####
```

- **Idee:** Der Zettel trägt dich genau einmal: Hol deine Stufe zurück, bevor du ihn betrittst.
- **Irrweg:** Der Spieler steigt über sein Echo hinauf, geht über den Zettel und merkt drüben, dass er zwei Echos braucht: Das erste steht noch unten, und der Zettel ist weg.
- **Gedanke:** Hinter dir verschwindet der Zettel. Was du drüben brauchst, nimmst du vorher mit: Von der Kante aus erreichst du die Stufe noch.
- **Strafe:** Drüben reicht ein Echo nicht für Grube und Kante: Sackgasse. Wer zurückgeht, stürzt durch das Loch, wo der Zettel war; ein Echo auf dem Zettel fällt mit ihm.
- **Art:** zeit
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 200, tödliche Schritte 41, route_danger 2, Sackgassen 0.60, verlorene Tinte 45, Falle (`trap: 4,3`): nein, Mechaniken: notiz
- **Lösung:** `T2,3 R R T6,3 S2,5 R R T6,1 R R`

### w01_10_03

```
##########
####R...E#
####....##
####....##
#..#.##~##
#SR#.#####
##########
```

- **Idee:** Der andere Riss hängt über einem Loch: Schick deine Stufe voraus und hol sie oben zurück.
- **Irrweg:** Der Spieler tritt in den Riss, wie er es gelernt hat, und landet in einem Loch, aus dem kein Schritt herausführt.
- **Gedanke:** Was in den Riss fällt, kommt drüben heraus. Das Echo liegt dann im Loch, du landest darauf und steigst hinaus. Von oben holst du es zurück: Pfütze und Kante wollen beide Tinte.
- **Strafe:** Sackgasse im Loch. Wer die Stufe im Loch lässt, hat für die Kante keine Tinte; wer in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 66, tödliche Schritte 13, route_danger 0, Sackgassen 0.38, verlorene Tinte 0, Falle (`trap: m2,5`): unloesbar, Mechaniken: pfuetze, rift
- **Lösung:** `T2,4 R R T7,2 S4,5 R T7,1 R R`

## w01_11 „Tintenfässer“ (normal)

Zustände 129 / 269 / 100 (Median 129), Sackgassen-Anteil Median 0.37.

### w01_11_01 (Lehrraum)

```
##########
###......#
###E.....#
####.....#
####.S..i#
####.#####
##########
```

- **Idee:** Zwei Echos zugleich, Tinte für eines: hol dir erst das Fass.
- **Irrweg:** Der Spieler wirft sein einziges Echo als Stufe und will ein zweites daraufsetzen: Dafür fehlt die Tinte.
- **Gedanke:** Das Fass gibt dir ein Stück Tinte dazu. Hol es zuerst.
- **Strafe:** Wer ohne Tinte wirft, löst sich auf.
- **Art:** knappheit
- **Kennzahlen:** 10x7, par 2, ink 1, Länge 10, Minimallösungen 1, Zustände 129, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,4`): nein, Mechaniken: fass
- **Lösung:** `R R R L L L T4,2 T4,2 L L`

### w01_11_02

```
#########
#...#...#
#i..#..E#
##.....##
##.S...##
####N#~##
####.####
```

- **Idee:** Das Fass steht hinter dir: Hol es, bevor du den Zettel betrittst.
- **Irrweg:** Der Spieler geht nach vorn über den Zettel zum Ausgang und steht mit einem Echo vor Pfütze und Kante. Zurück zum Fass führt kein Weg mehr.
- **Gedanke:** Erst zurück und hinauf zum Fass; die Stufe dafür holst du von drüben wieder. Dann trägt dich der Zettel einmal, und zwei Echos reichen für Pfütze und Stufe.
- **Strafe:** Sackgasse auf der Insel zwischen Abgrund und Pfütze; wer ohne Tinte wirft, löst sich auf.
- **Art:** reihenfolge
- **Kennzahlen:** 9x7, par 2, ink 1, Länge 12, Minimallösungen 1, Zustände 269, tödliche Schritte 109, route_danger 4, Sackgassen 0.44, verlorene Tinte 79, Falle (`trap: m4,4`): unloesbar, Mechaniken: fass, notiz, pfuetze
- **Lösung:** `T2,2 L L R R R R T6,2 S2,4 T6,2 R R`

### w01_11_03

```
#########
####...E#
####...##
#*S....##
#.#.#~###
#i#.#####
#########
```

- **Idee:** Das Fass in der Grube ist ein Köder: Zwei Echos reichen, wenn du die Stufe aus der ersten Grube zurückholst.
- **Irrweg:** Der Spieler zählt Grube, Pfütze und Kante, kommt auf drei Echos und holt zuerst das Fass: Aus dessen Grube kommt er nicht mehr heraus.
- **Gedanke:** Mehr Tinte brauchst du nicht. Das Echo in der ersten Grube ist nur eine Stufe: Von drüben holst du es zurück, dann reichen zwei für Pfütze und Kante.
- **Strafe:** Sackgasse in der Grube beim Fass, mit drei Tinten und ohne Weg; wer in die offene Pfütze tritt, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 100, tödliche Schritte 14, route_danger 1, Sackgassen 0.37, verlorene Tinte 0, Falle (`trap: m1,3`): unloesbar, Mechaniken: fass, pfuetze
- **Lösung:** `T3,3 R R T5,1 S3,5 R T6,1 R R`

## w01_12 „Die letzte Seite“ (boss)

Zustände 907 / 102 / 106 / 792 / 474 (Median 474), Sackgassen-Anteil Median 0.44.

### w01_12_01

```
########
#HB.####
#H#.#.E#
#H#...##
#HSR..##
#####~##
##R#####
########
```

- **Idee:** Der Riss führt in eine Kammer ohne Ausweg: Stopf ihn mit dem Block von oben zu.
- **Irrweg:** Der Spieler tritt in den Riss, wie er es kennt, und steht in einer zugemauerten Kammer. Oder er stopft den Riss mit einem Echo, und drüben fehlt es ihm.
- **Gedanke:** Ein Riss nimmt nur auf, solange drüben Platz ist. Schieb den Block von oben hinein: Er verstopft die Kammer, und du gehst über den Riss wie über Boden. Beide Echos bleiben für Pfütze und Stufe.
- **Strafe:** Sackgasse in der Kammer. Mit einem Echo im Riss reicht die Tinte nicht für Pfütze und Stufe; wer in die Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 8x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 907, tödliche Schritte 89, route_danger 1, Sackgassen 0.51, verlorene Tinte 0, Falle (`trap: m3,4`): unloesbar, Mechaniken: block, leiter, pfuetze, rift
- **Lösung:** `L U U U R R R T5,2 T5,2 R R`

### w01_12_02

```
##########
###.#...E#
#...#...##
#SB.D...##
###P#D####
#####x####
```

- **Idee:** Der Block bleibt auf der Platte liegen, dein Echo nicht: Schieb ihn durch die Tür in den Radiergummi.
- **Irrweg:** Der Spieler läuft los und schiebt den Block in die Mulde auf die Platte. Tür und Brücke gehen auf und nie wieder zu.
- **Gedanke:** Ein Block auf der Platte bleibt liegen, ein Echo nicht. Wirf das Echo über den Block in die Mulde, schieb den Block durch die offene Tür in die Lücke und hol das Echo aus dem Türrahmen zurück: Die Brücke schließt sich.
- **Strafe:** Die Brücke über dem Radiergummi bleibt offen: Sackgasse. Ein Echo in der Lücke ist gelöscht; wer hineintritt, auch.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 102, tödliche Schritte 8, route_danger 1, Sackgassen 0.44, verlorene Tinte 9, Falle (`trap: m2,3`): unloesbar, Mechaniken: block, platte, radierer
- **Lösung:** `T3,2 R R R S3,4 R R T7,1 R R`

### w01_12_03

```
##########
#...*....#
#.......E#
#..#~#~###
#S.#######
##N#######
##.#######
```

- **Idee:** Der Zettel trägt dein Echo, solange du ihn nicht selbst betrittst.
- **Irrweg:** Der Spieler geht einen Schritt auf die Kante zu und steht auf dem Zettel. Hinauf kommt er von dort nicht, und hinter ihm verschwindet der einzige Platz für die Stufe.
- **Gedanke:** Wirf die Stufe auf den Zettel und steig über sie, ohne ihn zu berühren. Oben holst du sie zurück: Zwei Pfützen wollen zwei Echos.
- **Strafe:** Unter dem Zettel ist der Abgrund: Sackgasse. Ein Echo, das unten stehen bleibt, fehlt bei der zweiten Pfütze; wer in eine offene Pfütze tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 106, tödliche Schritte 47, route_danger 2, Sackgassen 0.45, verlorene Tinte 35, Falle (`trap: m2,4`): unloesbar, Mechaniken: notiz, pfuetze
- **Lösung:** `T2,2 R R T4,1 S2,4 R R T6,1 R R R`

### w01_12_04

```
#########
#ED...H##
###~##H##
####..H.#
###S...P#
#####D.##
#####..##
```

- **Idee:** Die Platte öffnet die Brücke unter dir: Wirf erst, wenn du an der Leiter hängst, und nimm deine Stufe vorher mit.
- **Irrweg:** Der Spieler wirft von der Brücke aus auf die Platte, weil sie von dort in Reichweite ist, und die Brücke klappt unter ihm weg. Oder er wirft unter die Leiter, und das Echo fällt in den Abgrund.
- **Gedanke:** An der Leiter fällst du nicht. Stell die Stufe auf die Brücke, steig seitlich auf die Sprosse und hol die Stufe zurück, bevor die Platte den Boden öffnet. Oben füllt das zweite Echo die Pfütze.
- **Strafe:** Sturz in den Abgrund. Eine Stufe, die auf der Brücke stehen bleibt, fällt mit; ohne sie bleibt die Pfütze oben offen.
- **Art:** reihenfolge
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 792, tödliche Schritte 312, route_danger 2, Sackgassen 0.33, verlorene Tinte 582, Falle (`trap: 6,4`): unloesbar, Mechaniken: leiter, pfuetze, platte
- **Lösung:** `R T5,3 R R U S5,4 T7,3 L L T3,1 L L L`

### w01_12_05

```
##########
#ED..R...#
###~#...##
####..D.R#
#.S..#..P#
######..##
```

- **Idee:** Von der Tür aus triffst du den Riss, aber sie geht unter dir auf: Wirf erst von der Kante.
- **Irrweg:** Der Spieler steht auf der Tür, sieht den Riss in Reichweite und wirft: Das Echo fällt drüben auf die Platte, die Tür klappt weg, und unter ihr ist nichts.
- **Gedanke:** Die geschlossene Tür ist deine Stufe nach oben. Leg von ihr aus das Echo auf den Absatz, steig hinauf und hol es zurück. Erst von der Kante füllst du die Pfütze und schickst das zweite Echo durch den Riss auf die Platte.
- **Strafe:** Sturz in den Abgrund. Wer von der Kante in den Riss tritt, sitzt drüben in der Nische fest; wer in die offene Pfütze tritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 474, tödliche Schritte 150, route_danger 3, Sackgassen 0.42, verlorene Tinte 202, Falle (`trap: 5,3`): nein, Mechaniken: pfuetze, platte, rift
- **Lösung:** `R R R R T5,2 L L T3,1 S5,3 L T5,1 L L`

## w01_13 „Randnotizen“ (bonus)

Zustände 1248 / 381 / 164 (Median 381), Sackgassen-Anteil Median 0.34.

### w01_13_01

```
#########
#.....#.#
#.PH...##
###H..DE#
#..H.####
#S.H.####
###.#####
```

- **Idee:** Die Leiter ist Brücke und Wurfplatz: Von ihren Sprossen triffst du die Platte, über sie kommst du hinüber.
- **Irrweg:** Der Spieler wirft ein Echo in die Lücke unter der Leiter, um sie zu füllen, und es fällt in den Abgrund.
- **Gedanke:** Die Leiter trägt dich über die Lücke, du musst sie nicht füllen. Von oben auf der Leiter erreichst du die Platte über dem Gang; das zweite Echo ist die Stufe drüben.
- **Strafe:** Die Tinte ist verloren, für Platte und Stufe reicht ein Echo nicht: Sackgasse. Wer von der untersten Sprosse absteigt, stürzt ab.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 1248, tödliche Schritte 124, route_danger 1, Sackgassen 0.19, verlorene Tinte 622, Falle (`trap: 3,5`): unloesbar, Mechaniken: leiter, platte
- **Lösung:** `R R U U T2,1 T4,1 R R R R`

### w01_13_02

```
##########
#......DE#
#.....####
#.....####
#S.P.D...#
######.###
######.###
```

- **Idee:** Die geschlossene Tür trägt dein Echo: Bau den Turm darauf und drück die Platte zuletzt.
- **Irrweg:** Der Spieler legt zuerst ein Echo auf die Platte, weil eine Platte ein Echo verlangt: Die Tür geht auf, dahinter ist der Abgrund, und für die hohe Kante fehlt der Boden.
- **Gedanke:** Solange die Tür zu ist, steht dein Echo auf ihr. Stufe davor, Echo auf die Tür, hinauf; oben holst du eines zurück und wirfst es auf die Platte.
- **Strafe:** Hinter der offenen Tür ist kein Boden: Ein Echo dorthin ist verloren; wer hindurchgeht, stürzt ab.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 11, Minimallösungen 2, Zustände 381, tödliche Schritte 46, route_danger 0, Sackgassen 0.41, verlorene Tinte 59, Falle (`trap: 3,3`): umweg, Mechaniken: platte
- **Lösung:** `R R T4,2 R T5,1 R R S5,3 T3,1 R R`

### w01_13_03

```
##########
#..*x..###
#...P...##
#..##.D###
#S..#..###
##F##.Q###
#E.##.####
##~##.####
#####.####
```

- **Idee:** Auf diese Platte kommt kein Echo: Stell dich selbst darauf und lass die Falltür für dich arbeiten.
- **Irrweg:** Der Spieler wirft ein Echo auf die Platte am Abgrund, weil eine Platte ein Echo verlangt, und der Radiergummi darüber löscht es. Mit einem Echo reicht es nicht mehr für die untere Platte und die Pfütze.
- **Gedanke:** Du bist das Gewicht. Solange du auf der Platte stehst, fällt dein Wurf durch die offene Falltür auf die Platte darunter. Die öffnet den Boden am Start: Lass die Stufe dort stehen, sie fällt in die Pfütze und füllt sie.
- **Strafe:** Ein Echo im Radiergummi ist gelöscht. Wer von der Platte weitergeht, stürzt ab; wer durch die Falltür in die offene Pfütze springt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 164, tödliche Schritte 50, route_danger 2, Sackgassen 0.34, verlorene Tinte 67, Falle (`trap: 4,1`): nein, Mechaniken: pfuetze, platte, radierer
- **Lösung:** `T2,2 R R R T6,1 L L L`
