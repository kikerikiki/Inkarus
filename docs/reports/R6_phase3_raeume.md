# Runde 6, Phase 3: Anhang, die neun Pilot-Räume

Zahlen aus `tools/solver/challenge.json`. Lösung: `R`/`L` Schritt, `Tx,y` Wurf auf die Zelle,
`Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w01_05 „Pfützen“

Zustände 301 / 128 / 323 (Median 301), Sackgassen-Anteil Median 0.22.

### w01_05_01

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
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 301, tödliche Schritte 104, route_danger 2, Sackgassen 0.34, verlorene Tinte 0, Falle (`trap: 3,3`): unloesbar, Mechaniken: pfuetze
- **Lösung:** `L T2,1 R R R R T6,1 S2,3 R T7,1 R R`

### w01_05_02

```
##########
#....#####
#.P.S#####
####D..E##
####~#####
##########
```

- **Idee:** Du stehst auf einer Falltür über der Pfütze: Erst offen wird die Pfütze zum Boden.
- **Irrweg:** Der Spieler wirft sofort ein Echo auf die Platte, weil eine Platte nach einem Echo verlangt, und die Platte öffnet die Falltür unter ihm.
- **Gedanke:** Die Platte öffnet alles, was ihr gehört. Tritt erst zur Seite. Ist die Falltür offen, lässt sich die Pfütze darunter füllen, und die Grube ist der Weg nach unten.
- **Strafe:** Tod in der Pfütze.
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 7, Minimallösungen 1, Zustände 128, tödliche Schritte 6, route_danger 1, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 2,1`): tot, Mechaniken: pfuetze, platte
- **Lösung:** `L T2,1 T4,1 R R R R`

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
- **Kennzahlen:** 10x5, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 323, tödliche Schritte 80, route_danger 3, Sackgassen 0.22, verlorene Tinte 99, Falle (`trap: 2,1`): umweg, Mechaniken: pfuetze, platte
- **Lösung:** `R R R T2,1 T5,2 R R R R`

## w02_06 „Geröll“

Zustände 498 / 200 / 809 (Median 498), Sackgassen-Anteil Median 0.62.

### w02_06_01

```
##########
#....S...#
####.##..#
#E.D.OP.^#
##~#######
##########
```

- **Idee:** Der Brocken rollt, bis ihn etwas aufhält: Die Bremse muss liegen, bevor du hinuntersteigst.
- **Irrweg:** Der Spieler springt zum Brocken hinunter und schiebt ihn zur Platte; er rollt darüber hinweg in die Dornen.
- **Gedanke:** Von unten ist der Brocken im Weg, von oben nicht. Wirf die Bremse durch die Lücke hinter die Platte, dann erst hinunter.
- **Strafe:** Von unten kommt kein Echo mehr an die Bremsstelle: Sackgasse. Durch die falsche Lücke fällt das Echo in die Dornen.
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 498, tödliche Schritte 93, route_danger 1, Sackgassen 0.70, verlorene Tinte 127, Falle (`trap: m4,1`): unloesbar, Mechaniken: boulder, pfuetze, platte, spikes
- **Lösung:** `T7,1 L R L L T2,3 L L`

### w02_06_02

```
##########
#....#####
#.SO....E#
###FQ#aa##
###^##^^##
##########
```

- **Idee:** Der Brocken liegt auf einer Falltür: Ein Echo auf der Platte daneben räumt ihn für dich weg.
- **Irrweg:** Der Spieler schiebt den Brocken an; er fällt auf die Platte, und die öffnet die Falltür, auf der der Spieler jetzt steht.
- **Gedanke:** Die Falltür unter dem Brocken ist das Werkzeug. Wirf ein Echo auf die Platte, der Brocken stürzt in die Dornen, dann hol das Echo zurück.
- **Strafe:** Tod in den Dornen.
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 200, tödliche Schritte 83, route_danger 5, Sackgassen 0.22, verlorene Tinte 64, Falle (`trap: m3,2`): tot, Mechaniken: boulder, platte, sand, spikes
- **Lösung:** `T4,1 S4,3 R R R T6,2 R T7,2 R R`

### w02_06_03

```
##########
#*......##
#P.SO....#
#####aa#D#
#####..#E#
#####^^###
##########
```

- **Idee:** Der Brocken gehört auf die Platte hinter dir: Steig über ihn und schieb ihn zurück.
- **Irrweg:** Der Spieler schiebt den Brocken nach vorn, weil er im Weg liegt; er versinkt im Sand.
- **Gedanke:** Nicht weg mit ihm, sondern zurück. Ein Echo ist die Stufe über den Brocken, gefüllter Sand der einzige Boden dahinter.
- **Strafe:** Der Brocken ist verloren, die Tür im Boden bleibt zu: Sackgasse. Wer auf offenen Sand tritt, fällt in die Dornen.
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 809, tödliche Schritte 186, route_danger 3, Sackgassen 0.62, verlorene Tinte 22, Falle (`trap: m4,2`): unloesbar, Mechaniken: boulder, platte, sand, spikes
- **Lösung:** `L T3,1 R R T5,1 S3,2 R L R T6,1 R R R`

## w03_08 „Ablage“

Zustände 848 / 585 / 675 (Median 675), Sackgassen-Anteil Median 0.43.

### w03_08_01

```
##########
#.l..l...#
#*......E#
#..#...###
#S.j...###
######p###
######^###
##########
```

- **Idee:** Im Licht wird das Echo zur Stufe, im Schatten bleibt es nass: Über das Papier trägt dich nur das nasse.
- **Irrweg:** Der Spieler stopft zuerst die Zahnlücke, weil sie den Weg versperrt, und hat dahinter nur noch ein Echo für Stufe und Brücke.
- **Gedanke:** Die Lücke will dein Echo nicht: Steig über die Wand. Dahinter trägt eine trockene Stufe im Licht dich auf das nasse Echo über dem Papier.
- **Strafe:** Die Tinte in der Lücke ist gebunden: Sackgasse. Ein Echo, das auf dem Papier trocknet, bricht durch und fällt in die Dornen.
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 848, tödliche Schritte 26, route_danger 1, Sackgassen 0.43, verlorene Tinte 32, Falle (`trap: 3,4`): unloesbar, Mechaniken: lampe, nass, papier, spikes, zahnluecke
- **Lösung:** `T2,2 R R T5,1 S2,4 R R T6,1 R R R`

### w03_08_02

```
##########
####..S..#
####.##..#
#EjD..B.P#
#####~#~p#
########^#
##########
```

- **Idee:** Papier trägt dich und den Block, aber kein trockenes Echo: Auf diese Platte gehört der Block.
- **Irrweg:** Der Spieler wirft von oben ein Echo auf die Platte, wie er es gelernt hat; es bricht durch das Papier.
- **Gedanke:** Die Platte liegt auf Papier. Nur der Block darf dorthin, und jede Tinte hat genau einen anderen Platz: zwei Pfützen, eine Lücke.
- **Strafe:** Das Echo ist verloren, das Papier unter der Platte gerissen: Der Block fände dort keinen Halt mehr.
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 14, Minimallösungen 1, Zustände 585, tödliche Schritte 118, route_danger 2, Sackgassen 0.71, verlorene Tinte 31, Falle (`trap: 8,1`): unloesbar, Mechaniken: block, papier, pfuetze, platte, spikes, zahnluecke
- **Lösung:** `L T7,1 L T5,3 R R R L L L L T2,3 L L`

### w03_08_03

```
##########
#........#
#......###
#P..S...DE
###DD#~###
###^^#####
##########
```

- **Idee:** Zeitzünder: Nass drückt das Echo die Platte noch nicht. Du hast zwei Schritte, bis der Boden aufgeht.
- **Irrweg:** Der Spieler geht erst von der Falltür herunter und will von der sicheren Seite auf die Platte werfen; sie ist zu weit weg.
- **Gedanke:** Wirf von der Falltür aus und geh los: Zwei Schritte tragen dich hinüber, dann erst trocknet das Echo und öffnet Boden und Tür.
- **Strafe:** Wer beim Trocknen noch auf der Falltür steht, fällt in die Dornen.
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 675, tödliche Schritte 180, route_danger 3, Sackgassen 0.15, verlorene Tinte 120, Falle (`trap: m5,3`): umweg, Mechaniken: nass, pfuetze, platte, spikes
- **Lösung:** `L T1,2 R R T6,1 R R R R`
