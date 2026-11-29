# Runde 6, Phase 4: Anhang, alle Räume von Welt 2

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w02_01 „Treibsand“ (normal)

Zustände 142 / 297 / 338 (Median 297), Sackgassen-Anteil Median 0.54.

### w02_01_01 (Lehrraum)

```
##########
#........#
#......E.#
#S....####
#####a####
##########
```

- **Idee:** Sand trägt nichts: Erst ein Echo darin macht ihn zu Boden.
- **Irrweg:** Der Spieler läuft los, als wäre der Sand Boden, und sinkt in die Mulde. Von dort unten ist die Kante zum Ausgang zu hoch.
- **Gedanke:** Sand trägt nichts, aber er behält Tinte. Ein Echo im Sand ist fester Boden.
- **Strafe:** Keine Gefahr: Aus der Mulde steigt Inky nach links wieder heraus.
- **Art:** stuetze
- **Kennzahlen:** 10x6, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 142, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: sand
- **Lösung:** `R R R T5,1 R R R`

### w02_01_02

```
##########
#S......X#
###a######
###.######
#*.....E##
##.....###
##.....###
#####~####
```

- **Idee:** Diesmal nicht füllen: Der Sand ist deine Falltür nach unten.
- **Irrweg:** Der Spieler füllt den Sand, wie eben gelernt, und geht oben weiter. Der Gang endet in einer Nische, und nach unten führt kein Weg mehr.
- **Gedanke:** Was den Sand trägt, sperrt ihn auch zu. Lass ihn offen und fall hindurch: Unten warten Pfütze und Kante, und beide wollen Tinte.
- **Strafe:** Der gefüllte Sand bleibt für immer zu: Sackgasse. Wer unten in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 297, tödliche Schritte 42, route_danger 1, Sackgassen 0.56, verlorene Tinte 0, Falle (`trap: 3,1`): unloesbar, Mechaniken: geheim, pfuetze, sand
- **Lösung:** `R R R T5,4 R T6,4 R R`

### w02_01_03

```
#########
#SH..####
##H#.####
##H#a..E#
##.....##
##.....##
##.#~####
```

- **Idee:** Unter dem Sand wartet die Pfütze: Füll sie von der Leiter aus, bevor du springst.
- **Irrweg:** Der Spieler springt durch den Sand, wie eben gelernt, und landet in der Pfütze. Oder er wirft sein Echo von oben in den Schacht, um sie zu füllen: Es bleibt im Sand stecken und verschließt ihn.
- **Gedanke:** Durch Sand fällst nur du, Tinte nicht. Von der Leiter aus wirfst du unter dem Sand hindurch in die Pfütze; erst dann ist der Schacht dein Weg.
- **Strafe:** Tod in der Pfütze. Gefüllter Sand ist für immer zu: Sackgasse. Wer von der untersten Sprosse absteigt, stürzt ab; ein Echo dorthin ist verloren.
- **Art:** reihenfolge
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 338, tödliche Schritte 90, route_danger 2, Sackgassen 0.54, verlorene Tinte 214, Falle (`trap: 4,1`): unloesbar, Mechaniken: leiter, pfuetze, sand
- **Lösung:** `R D D T4,4 U R R R T6,3 R R`

## w02_02 „Felsbrocken“ (normal)

Zustände 211 / 417 / 776 (Median 417), Sackgassen-Anteil Median 0.68.

### w02_02_01 (Lehrraum)

```
##########
#SO.....E#
###.....##
###.....##
#####.####
#####.####
##########
```

- **Idee:** Ein Stoß genügt: Der Brocken rollt und fällt, bis ihn etwas aufhält.
- **Irrweg:** Der Spieler sucht einen Weg am Brocken vorbei, weil er den Gang versperrt: Es gibt keinen.
- **Gedanke:** Ein Stoß genügt. Der Brocken rollt, fällt in den tiefen Schacht und füllt ihn; über seinen Rücken führt der Weg.
- **Strafe:** Keine Gefahr.
- **Art:** richtung
- **Kennzahlen:** 10x7, par 1, ink 2, Länge 8, Minimallösungen 1, Zustände 211, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: boulder
- **Lösung:** `R R R R R T7,1 R R`

### w02_02_02

```
##########
#.....*###
#.SO...D.#
####~P##.#
######E..#
#######..#
#######..#
##########
```

- **Idee:** Im Wasser versinkt der Brocken: Füll die Pfütze über ihn hinweg, dann rollt er bis auf die Platte.
- **Irrweg:** Der Spieler stößt den Brocken sofort an, wie eben gelernt, und er versinkt in der Pfütze vor der Platte.
- **Gedanke:** Wirf über den Brocken hinweg in die Pfütze. Dann rollt er über sie in die Mulde auf die Platte, und das zweite Echo bleibt für die Stufe hinter der Tür.
- **Strafe:** Der Brocken ist weg. Ein Echo auf der Platte hält die Tür auf, aber für Pfütze und Stufe reicht die Tinte dann nicht: Sackgasse. Wer in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 417, tödliche Schritte 40, route_danger 0, Sackgassen 0.71, verlorene Tinte 0, Falle (`trap: m3,2`): unloesbar, Mechaniken: boulder, pfuetze, platte
- **Lösung:** `T4,1 R R R R R R T7,4 L L`

### w02_02_03

```
##########
#........#
#P.SO....#
##x###D#~#
#####....#
#E..F....#
##~#####Q#
##########
```

- **Idee:** Die Falltür ist eine Weiche: Offen schickt sie den Brocken nach unten auf die zweite Platte.
- **Irrweg:** Der Spieler stößt den Brocken an. Er rollt über die geschlossene Falltür hinweg und versinkt in der Pfütze am Ende des Gangs.
- **Gedanke:** Erst ein Echo über den Radiergummi auf die Platte: Die Falltür geht auf, der Brocken fällt hindurch, rollt unten weiter in die Mulde und öffnet die Tür. Du springst hinterher; das zweite Echo füllt die Pfütze vor dem Ausgang.
- **Strafe:** Ohne Brocken bleibt die untere Tür zu: Sackgasse. Ein zu kurz geworfenes Echo löscht der Radiergummi; wer hineintritt oder in eine Pfütze läuft, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 776, tödliche Schritte 240, route_danger 3, Sackgassen 0.68, verlorene Tinte 145, Falle (`trap: m4,2`): unloesbar, Mechaniken: boulder, pfuetze, platte, radierer
- **Lösung:** `T1,1 R R R L L L T2,5 L L`

## w02_03 „Dornen“ (normal)

Zustände 153 / 383 / 1416 (Median 383), Sackgassen-Anteil Median 0.59.

### w02_03_01 (Lehrraum)

```
#########
#*.....E#
#..######
#S.^^^###
#########
```

- **Idee:** Dornen töten, auch von der Seite, und fressen jedes Echo: Geh über sie hinweg.
- **Irrweg:** Der Spieler wirft ein Echo in die Dornen, um sie zu füllen wie eine Pfütze, oder er läuft hinein.
- **Gedanke:** Dornen lassen sich nicht füllen. Eine Stufe bringt dich auf die Mauer über ihnen.
- **Strafe:** Das Echo ist verloren; wer die Dornen berührt, stirbt.
- **Art:** knappheit
- **Kennzahlen:** 9x5, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 153, tödliche Schritte 21, route_danger 0, Sackgassen 0.10, verlorene Tinte 36, Falle (`trap: 3,3`): nein, Mechaniken: spikes
- **Lösung:** `T2,1 R R R R R R`

### w02_03_02

```
##########
#.S......#
#.###a..E#
#.......##
#.......##
#.....####
#....^####
##########
```

- **Idee:** Am Fuß der Kante stehen Dornen: Der Weg führt oben über den Sand.
- **Irrweg:** Der Spieler springt hinunter, weil unten der Fuß der Kante liegt, und will dort seine Stufe hinstellen: Genau dort stehen die Dornen und fressen sie. Zurück nach oben führt kein Weg.
- **Gedanke:** Am Fuß der Kante ist kein Platz für eine Stufe. Bleib oben: Füll den Sand über den Dornen, geh hinüber und lass dich auf den Absatz fallen; dort steht die Stufe sicher.
- **Strafe:** Sackgasse am Grund; das Echo in den Dornen ist verloren, und wer hineintritt, stirbt. Wer oben auf den offenen Sand tritt oder vom Absatz zurücktritt, fällt in die Dornen.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 383, tödliche Schritte 99, route_danger 3, Sackgassen 0.84, verlorene Tinte 78, Falle (`trap: m1,1`): unloesbar, Mechaniken: sand, spikes
- **Lösung:** `R R T5,1 R R T7,2 R R`

### w02_03_03

```
##########
#H.##....#
#H..^...E#
#SO..#~~##
##########
```

- **Idee:** Unter dem Dorn steigt niemand: Lass den Brocken liegen und geh von der Leiter über ihn hinweg.
- **Irrweg:** Der Spieler stößt den Brocken an. Er rollt bis an die Stufe und bleibt genau unter dem Dorn liegen; wer dort über ihn steigen will, steigt in den Dorn.
- **Gedanke:** Der Brocken liegt gut, wo er ist. Von der Leiter aus trittst du auf seinen Rücken und gehst über ihn hinweg; beide Echos bleiben für die zwei Pfützen oben.
- **Strafe:** Der Brocken versperrt die Stufe für immer: Sackgasse. Wer unter dem Dorn hinaufsteigt oder in eine offene Pfütze tritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x5, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 1416, tödliche Schritte 388, route_danger 3, Sackgassen 0.59, verlorene Tinte 246, Falle (`trap: m2,3`): unloesbar, Mechaniken: boulder, leiter, pfuetze, spikes
- **Lösung:** `U R R R R T6,1 R T7,1 R R`

## w02_04 „Wüstenwind“ (normal)

Zustände 88 / 260 / 1514 (Median 260), Sackgassen-Anteil Median 0.32.

### w02_04_01 (Lehrraum)

```
########
#.....E#
#S....##
###..###
####.###
########
```

- **Idee:** Der Wind trägt jeden Wurf eine Zelle weiter: Ziele davor.
- **Irrweg:** Der Spieler wirft sein Echo auf das Loch in der Grube, und der Wind trägt es eine Zelle weiter auf den Rand.
- **Gedanke:** Der Wind verschiebt jeden Wurf um eine Zelle. Ziele eine Zelle davor.
- **Strafe:** Keine Gefahr: Das Echo lässt sich zurückholen.
- **Art:** richtung
- **Kennzahlen:** 8x6, par 1, ink 2, Länge 6, Minimallösungen 1, Zustände 88, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,2`): umweg, Mechaniken: wind
- **Lösung:** `R R T3,1 R R R`

### w02_04_02

```
##########
#*...#####
###..#####
##...S..##
######aa##
######...E
######...#
######^..#
##########
```

- **Idee:** Der Wind füllt das Feld dahinter: Tritt zurück, wenn du den nahen Sand treffen willst.
- **Irrweg:** Der Spieler wirft auf den Sand über dem Dorn, der direkt vor ihm liegt. Der Wind trägt das Echo ein Feld weiter und füllt den Sand daneben: Das war der Weg nach unten.
- **Gedanke:** Was der Wind verschiebt, ziehst du vorher ab. Einen Schritt zurück und auf die eigene alte Stelle zielen: Dann füllt sich der nahe Sand, und der hintere bleibt deine Falltür. Unten steht die Stufe an der Wand; dort kann der Wind sie nicht weitertragen.
- **Strafe:** Der gefüllte Sand ist für immer zu: Sackgasse. Wer auf den offenen Sand über dem Dorn tritt oder unten nach links geht, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 260, tödliche Schritte 43, route_danger 3, Sackgassen 0.32, verlorene Tinte 1, Falle (`trap: 6,3`): unloesbar, Mechaniken: sand, spikes, wind
- **Lösung:** `L T5,3 R R R T7,5 R R`

### w02_04_03

```
##########
#.....^^E#
#SO.....##
##########
```

- **Idee:** Mit Rückenwind fliegt die Bremse über den Brocken: Leg sie, bevor du schiebst.
- **Irrweg:** Der Spieler stößt den Brocken an. Er rollt bis unter die Dornen an die Stufe zum Ausgang und bleibt dort liegen.
- **Gedanke:** Am Brocken vorbei wirfst du nicht, aber schräg über ihn hinweg, und der Wind trägt das Echo ein Feld weiter. Dort hält es den Brocken an, wo die Decke noch frei ist; mit dem zweiten Echo als Stufe gehst du über beide hinweg.
- **Strafe:** Unter den Dornen kommt niemand über den Brocken: Sackgasse, und wer es versucht, steigt in die Dornen. Ein Echo in die Dornen ist verloren.
- **Art:** reihenfolge
- **Kennzahlen:** 10x4, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 1514, tödliche Schritte 159, route_danger 0, Sackgassen 0.34, verlorene Tinte 561, Falle (`trap: m2,3`): unloesbar, Mechaniken: boulder, spikes, wind
- **Lösung:** `T3,1 R L T1,1 R R R R R R R`

## w02_05 „Waage“ (normal)

Zustände 21 / 4052 / 231 (Median 231), Sackgassen-Anteil Median 0.25.

### w02_05_01 (Lehrraum)

```
##########
#........#
#....##..#
#..S.##.E#
##<#>#####
##########
```

- **Idee:** Ein Echo auf der einen Schale hebt die andere, und dich mit ihr.
- **Irrweg:** Der Spieler stellt sich auf die Schale vor der Mauer und will von dort hinauf: Sie sinkt unter ihm.
- **Gedanke:** Die schwerere Schale sinkt, die leichtere steigt. Das Echo gehört auf die andere Schale, dann ist deine die Stufe.
- **Strafe:** Keine Gefahr: Aus der gesenkten Schale steigt Inky wieder heraus.
- **Art:** stuetze
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 6, Minimallösungen 1, Zustände 21, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,3`): umweg, Mechaniken: waage
- **Lösung:** `T2,1 R R R R R`

### w02_05_02

```
##########
#......*##
#.OS...###
#<####>.##
##E...#.##
###.....##
###.....##
#####~####
```

- **Idee:** Du bist das Gewicht: Deine Schale sinkt und öffnet den Stollen. Der Brocken ist ein Köder.
- **Irrweg:** Der Spieler stößt den Brocken auf die linke Schale, weil eine Schale ein Gewicht verlangt. Er bleibt dort für immer liegen, und die rechte Schale hängt für immer oben.
- **Gedanke:** Nach unten kommst du nur, wenn die rechte Schale unter dir sinkt: Hinter ihr liegt der Stollen. Ein Gewicht, das du nicht zurückholen kannst, sperrt ihn zu. Die Echos brauchst du erst unten, für Pfütze und Stufe.
- **Strafe:** Der Stollen bleibt verschlossen: Sackgasse. Wer unten in die offene Pfütze tritt, stirbt.
- **Art:** nicht_zurueckholen
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 4052, tödliche Schritte 230, route_danger 1, Sackgassen 0.60, verlorene Tinte 0, Falle (`trap: m2,2`): unloesbar, Mechaniken: boulder, pfuetze, waage
- **Lösung:** `R R R R L T5,4 L L T3,4 L L`

### w02_05_03

```
##########
#........#
###.....P#
E.DS....##
#~##<#>.##
#######^##
##########
```

- **Idee:** Die gehobene Schale bringt dich in Wurfweite: Von ihr aus triffst du die Platte über den Dornen.
- **Irrweg:** Der Spieler wirft vom Boden aus nach der Platte. Sie liegt zu hoch und zu weit, und was davor herunterfällt, landet in den Dornen.
- **Gedanke:** Ein Echo auf der linken Schale hebt die rechte. Von dort oben reicht der Wurf bis über die Platte. Danach ist das Gewicht frei: Hol es zurück, es füllt die Pfütze hinter der Tür.
- **Strafe:** Ein Echo in den Dornen ist verloren, und für Platte und Pfütze reicht eines nicht: Sackgasse. Wer von der gehobenen Schale nach rechts tritt oder in die offene Pfütze läuft, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 231, tödliche Schritte 58, route_danger 3, Sackgassen 0.25, verlorene Tinte 71, Falle (`trap: 6,3`): umweg, Mechaniken: pfuetze, platte, spikes, waage
- **Lösung:** `R R T4,1 R T8,1 L L L S4,4 L T1,3 L L`

## w02_06 „Geröll“ (normal)

Zustände 277 / 200 / 414 (Median 277), Sackgassen-Anteil Median 0.22.

### w02_06_01

```
##########
#.......##
#......P##
#....#####
#..S.#####
##<#>.D.##
#######..E
#######..#
######^..#
##########
```

- **Idee:** Dein eigenes Gegengewicht hält dich oben: Hol es zurück, dann sinkt die Schale in den Stollen.
- **Irrweg:** Der Spieler tritt gleich auf die rechte Schale, sinkt und geht in den Stollen: Die Tür ist zu, und hinter ihm steigt die Schale wieder auf. Oder er lässt später sein Echo auf der linken Schale liegen und wundert sich, dass die rechte nicht mehr sinkt.
- **Gedanke:** Die Schale hebt dich zum Sims mit der Platte, solange das Echo gegenüber liegt, und sie senkt dich in den Stollen, sobald es weg ist. Erst die Platte von oben, dann das Gewicht zurückholen, dann sinken; unten ist es deine Stufe.
- **Strafe:** Sackgasse im Stollen vor der geschlossenen Tür. Solange das Gewicht liegt, trägt dich die Schale nicht hinunter. Wer unten sein Echo in den Dorn wirft, hat keine Stufe mehr; wer dort nach links tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x10, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 277, tödliche Schritte 7, route_danger 2, Sackgassen 0.10, verlorene Tinte 2, Falle (`trap: 2,4`): nein, Mechaniken: platte, spikes, waage
- **Lösung:** `T2,2 R R T7,1 L L S2,5 R R R R T8,6 R R`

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
- **Art:** gefahr_als_werkzeug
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
- **Art:** richtung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 414, tödliche Schritte 93, route_danger 3, Sackgassen 0.62, verlorene Tinte 11, Falle (`trap: m4,2`): unloesbar, Mechaniken: boulder, platte, sand, spikes
- **Lösung:** `L T3,1 R R T5,1 S3,2 R L R T6,1 R R R`

## w02_07 „Flugsand“ (normal)

Zustände 220 / 299 / 194 (Median 220), Sackgassen-Anteil Median 0.44.

### w02_07_01

```
##########
#......S.#
#####a####
E..D.P^^.#
##~#####P#
##########
```

- **Idee:** Unter dem Sand liegt die Platte: Nur du fällst hindurch. Halte die Tür mit den Füßen auf und wirf dein Echo zur zweiten Platte.
- **Irrweg:** Der Spieler wirft sein Echo auf den Sand, weil die Platte darunter ein Gewicht verlangt. Es bleibt im Sand stecken und verschließt den Schacht. Oder er springt hinunter und läuft zur Tür: Sobald er die Platte verlässt, ist sie wieder zu.
- **Gedanke:** Durch Sand fällst nur du, also bist du selbst das Gewicht. Solange du auf der Platte stehst, ist die Tür offen. Von dort wirfst du über die Dornen in die Mulde mit der zweiten Platte: Sie hält die Tür für dich auf. Das zweite Echo füllt die Pfütze dahinter.
- **Strafe:** Gefüllter Sand ist für immer zu: Sackgasse. Ein zu kurzer Wurf fällt in die Dornen und ist verloren, für Mulde und Pfütze reicht eines nicht. Wer von der Platte nach rechts tritt oder in die offene Pfütze läuft, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 220, tödliche Schritte 70, route_danger 3, Sackgassen 0.71, verlorene Tinte 43, Falle (`trap: 5,1`): unloesbar, Mechaniken: pfuetze, platte, sand, spikes
- **Lösung:** `L L T2,3 T8,3 L L L L L`

### w02_07_02

```
#########
#....####
###.....#
E.DS...P#
#~#######
#########
```

- **Idee:** Gegenwind vor der Platte: Dein erstes Echo landet davor und wird dein Podest.
- **Irrweg:** Der Spieler wirft auf die Platte an der Wand, und der Wind trägt das Echo ein Feld zurück. Steht er selbst dort, fiele es ihm auf den Kopf: Der Wurf geht gar nicht.
- **Gedanke:** Das Echo vor der Platte ist kein Fehlwurf. Steig hinauf: Dort oben stehst du dem zweiten Wurf im Wind, und es fällt auf die Platte. Das Podest holst du zurück, es füllt die Pfütze hinter der Tür.
- **Strafe:** Keine Sackgasse, solange beide Echos zurückzuholen sind. Wer hinter der Tür in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 9x6, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 299, tödliche Schritte 7, route_danger 1, Sackgassen 0.15, verlorene Tinte 0, Falle (`trap: 6,3`): umweg, Mechaniken: pfuetze, platte, wind
- **Lösung:** `R R T7,2 R T7,2 L L L S6,3 L T1,3 L L`

### w02_07_03

```
##########
#...######
#.......DE
#..*..#~##
#PS.a.####
##########
```

- **Idee:** Stell dich in den Sandhaufen: Dort hält dein Körper den Wind von der Stufe ab.
- **Irrweg:** Der Spieler wirft seine Stufe aus sicherem Abstand an den Fuß der Kante. Der Wind trägt sie ein Feld zurück in den Sandhaufen, und der behält sie.
- **Gedanke:** Der Haufen ist für dich nur Luft. Stell dich hinein, dann kann der Wind das Echo nicht an dir vorbeitragen, und es bleibt am Fuß der Kante stehen. Das andere Echo liegt auf der Platte; die Stufe holst du von oben zurück für die Pfütze.
- **Strafe:** Die Tinte im Sand ist gebunden, für Platte, Stufe und Pfütze reicht eine nicht: Sackgasse. Wer oben in die offene Pfütze tritt, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 194, tödliche Schritte 19, route_danger 2, Sackgassen 0.44, verlorene Tinte 0, Falle (`trap: 5,4`): unloesbar, Mechaniken: pfuetze, platte, sand, wind
- **Lösung:** `R R T2,3 T5,4 R R S5,4 T7,2 R R R`

## w02_08 „Gleichgewicht“ (normal)

Zustände 233 / 617 / 720 (Median 617), Sackgassen-Anteil Median 0.42.

### w02_08_01

```
##########
#..#....E#
#*.#....##
##.^....##
#.S.##~###
#<#>######
##########
```

- **Idee:** Unter dem Dorn darf die Schale nicht steigen: Leg dein Echo auf die eigene.
- **Irrweg:** Der Spieler legt sein Echo auf die linke Schale, wie er es gelernt hat. Die rechte hebt sich unter den Dorn, und wer auf sie steigt, steht in ihm.
- **Gedanke:** Hier gehört das Gewicht auf die Schale, über die du selbst gehst. Sie sinkt mit dem Echo, und sein Rücken liegt eben mit dem Boden: Von dort reicht ein Schritt auf den Absatz. Oben holst du es zurück, für Pfütze und Stufe.
- **Strafe:** Tod im Dorn. Ohne Echo sinkt die Schale unter dir, und aus der Mulde ist der Absatz zu hoch; wer oben in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 233, tödliche Schritte 97, route_danger 3, Sackgassen 0.42, verlorene Tinte 46, Falle (`trap: 1,4`): umweg, Mechaniken: pfuetze, spikes, waage
- **Lösung:** `T3,4 R R T6,2 S3,5 R R T7,1 R R`

### w02_08_02

```
##########
####.....#
E..DSO.P.#
#~~###<#>#
##########
```

- **Idee:** Die gehobene Schale ist eine Wand: Sie hält den Brocken genau auf der Platte an.
- **Irrweg:** Der Spieler stößt den Brocken an. Er rollt über die Platte und beide Schalen hinweg bis an die Wand und bleibt auf der hinteren Schale liegen.
- **Gedanke:** Wirf erst ein Echo schräg über den Brocken auf die vordere Schale: Sie sinkt, die hintere hebt sich und steht dem Brocken im Weg. Er bleibt auf der Platte liegen, die Tür ist offen, und das Echo holst du zurück für die Pfützen.
- **Strafe:** Der Brocken liegt für immer neben der Platte. Ein Echo auf der Platte hält die Tür auf, aber für zwei Pfützen reicht eines nicht: Sackgasse. Wer in eine offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x5, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 617, tödliche Schritte 47, route_danger 1, Sackgassen 0.62, verlorene Tinte 0, Falle (`trap: m5,2`): unloesbar, Mechaniken: boulder, pfuetze, platte, waage
- **Lösung:** `T6,1 R T2,2 S6,3 L L L T1,2 L L`

### w02_08_03

```
#########
#...H...#
#...H..E#
#...H#~##
#...H####
#.......#
#..S....#
##<#>^^^#
#########
```

- **Idee:** Unter der Leiter liegt eine Schale: Deine Sprosse versinkt mit ihr, das Gewicht gehört gegenüber.
- **Irrweg:** Der Spieler wirft sein Echo unter die Leiter, weil ein Echo die fehlende Sprosse ist. Die Schale sinkt unter ihm, und die Sprosse liegt so tief wie zuvor der Boden.
- **Gedanke:** Die Schale selbst ist die Sprosse, wenn die andere schwerer ist. Das Echo gehört auf die linke Schale; die rechte hebt dich an die Leiter. Das zweite Echo füllt oben die Pfütze.
- **Strafe:** Keine Sackgasse: Die versunkene Sprosse lässt sich zurückholen. Wer von der gehobenen Schale nach rechts tritt, fällt in die Dornen; ein Echo dorthin ist verloren, und oben tötet die offene Pfütze.
- **Art:** stoeren
- **Kennzahlen:** 9x9, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 720, tödliche Schritte 152, route_danger 2, Sackgassen 0.17, verlorene Tinte 234, Falle (`trap: 4,6`): umweg, Mechaniken: leiter, pfuetze, spikes, waage
- **Lösung:** `T2,4 R U U R T6,1 R R`

## w02_09 „Oase“ (normal)

Zustände 297 / 332 / 1279 (Median 332), Sackgassen-Anteil Median 0.36.

### w02_09_01

```
##########
#.....S.##
#D#####.FE
#.......##
#Q^^^^P..#
##########
```

- **Idee:** Die Platte jenseits der Dornen erreicht kein Wurf: Leg dein Echo oben auf die Falltür und tritt unten auf den Auslöser.
- **Irrweg:** Der Spieler springt gleich hinunter, weil dort Platte und Tür liegen, und wirft von unten nach der Platte jenseits der Dornen. Sie liegt zu weit, das Echo fällt in die Dornen. Zurück nach oben führt kein Weg.
- **Gedanke:** Die Falltür über der fernen Platte ist deine verlängerte Hand. Leg das Echo auf sie, solange du noch oben bist. Unten öffnet dein eigener Tritt auf die Platte die Falltür, und das Echo fällt dorthin, wo kein Wurf hinreicht. Das zweite ist die Stufe zur Tür.
- **Strafe:** Wer zuerst hinunterspringt, kommt nie mehr an die Falltür: Sackgasse. Ein Echo in den Dornen ist verloren; wer von der Platte nach links tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 297, tödliche Schritte 49, route_danger 2, Sackgassen 0.47, verlorene Tinte 89, Falle (`trap: m7,1`): unloesbar, Mechaniken: platte, spikes
- **Lösung:** `L L T1,1 R R R L T7,2 R R R`

### w02_09_02

```
##########
#........#
#..H...P.#
#..H...#.#
###....#.#
E.D.S^^#^#
#~########
##########
```

- **Idee:** Vom Boden trägt der Wind dein Echo in die Dornen: Von der Leiter aus trägt er es bis auf die Platte.
- **Irrweg:** Der Spieler wirft vom Boden aus nach der Platte auf dem Pfeiler. Sie liegt zu hoch, und der Wind trägt das Echo über die Dornen, wo es hineinfällt.
- **Gedanke:** Der Wind verlängert deinen Arm um ein Feld, aber nur auf gleicher Höhe. Ein Echo ist die fehlende Sprosse; von oben auf der Leiter zielst du ein Feld vor die Platte. Die Sprosse holst du zurück, sie füllt die Pfütze hinter der Tür.
- **Strafe:** Das Echo in den Dornen ist verloren, für Sprosse und Platte reicht eines nicht: Sackgasse. Wer vom Start nach rechts geht, stirbt in den Dornen; hinter der Tür tötet die offene Pfütze.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 332, tödliche Schritte 66, route_danger 4, Sackgassen 0.32, verlorene Tinte 496, Falle (`trap: 5,3`): unloesbar, Mechaniken: leiter, pfuetze, platte, spikes, wind
- **Lösung:** `T3,5 L U U T6,2 R L S3,5 L T1,5 L L`

### w02_09_03

```
##########
######...E
#......#~#
#.*....###
#.SO...###
##########
```

- **Idee:** Der Brocken ist der Sockel: Mit einem Echo davor und einem auf seinem Rücken wird er zur Treppe.
- **Irrweg:** Der Spieler stößt den Brocken an die hohe Wand und stellt eine Stufe davor: Von ihr kommt er auf den Brocken, aber die Kante ist noch eine Stufe höher. Oder er baut seine Treppe ohne ihn, und zwei Echos reichen nicht für drei Stufen.
- **Gedanke:** Auf den Brocken selbst gehört das zweite Echo. Stufe davor, Echo auf seinen Rücken, hinauf; von oben holst du das obere zurück für die Pfütze.
- **Strafe:** Keine Sackgasse, solange beide Echos zurückzuholen sind. Wer oben in die offene Pfütze tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 11, Minimallösungen 2, Zustände 1279, tödliche Schritte 15, route_danger 2, Sackgassen 0.36, verlorene Tinte 0, Falle (`trap: 5,4`): nein, Mechaniken: boulder, pfuetze
- **Lösung:** `R R T5,2 R T6,1 R R S6,3 T8,1 R R`

## w02_10 „Karawane“ (normal)

Zustände 272 / 1071 / 342 (Median 342), Sackgassen-Anteil Median 0.35.

### w02_10_01

```
##########
########.E
#....##..#
#.SO.....#
#####P#D##
#######^##
##########
```

- **Idee:** Der Brocken darf nicht in die Mulde: Dort drückt er die Platte, und die reißt dir die Brücke ein. Steig über ihn.
- **Irrweg:** Der Spieler stößt den Brocken an, weil er im Weg liegt. Er rollt in die Mulde auf die Platte, und die Falltür über den Dornen bleibt für immer offen.
- **Gedanke:** Dieser Brocken liegt gut, wo er ist. Ein Echo ist die Stufe über ihn hinweg; hol es von seinem Rücken aus zurück. Durch die Mulde gehst du selbst: Die Falltür ist nur offen, solange du darin stehst. Am Ende ist dasselbe Echo die Stufe zum Ausgang.
- **Strafe:** Über die offene Falltür kommt niemand: Sackgasse. Wer es versucht, stürzt in die Dornen, und ein Echo dorthin ist verloren.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 12, Minimallösungen 1, Zustände 272, tödliche Schritte 14, route_danger 0, Sackgassen 0.35, verlorene Tinte 15, Falle (`trap: m3,3`): unloesbar, Mechaniken: boulder, platte, spikes
- **Lösung:** `L T2,2 R R S2,3 R R R R T8,1 R R`

### w02_10_02

```
##########
#....#####
#....#####
#PSO.O.D.E
######~#~#
##########
```

- **Idee:** Zwei Brocken, die sich berühren, bewegt niemand mehr: Steig über den ersten und schieb beide von der Mitte aus auseinander.
- **Irrweg:** Der Spieler stößt den ersten Brocken an, weil er vor ihm liegt. Er rollt bis an den zweiten und bleibt dort liegen: Von links klemmt der eine, von rechts der andere.
- **Gedanke:** Der vordere Brocken gehört nach links auf die Platte hinter dir, der hintere ist nur im Weg. Stell die Stufe auf deinen eigenen Platz, steig über den ersten und hol sie von seinem Rücken aus zurück. Von der Mitte aus rollt der eine auf die Platte und der andere durch die offene Tür davon.
- **Strafe:** Die Platte bleibt für immer leer, und für Platte und zwei Pfützen reichen zwei Echos nicht: Sackgasse. Wer in eine offene Pfütze tritt, stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 15, Minimallösungen 1, Zustände 1071, tödliche Schritte 93, route_danger 2, Sackgassen 0.44, verlorene Tinte 0, Falle (`trap: m3,3`): unloesbar, Mechaniken: boulder, pfuetze, platte
- **Lösung:** `L T2,1 R R S2,3 R L R R T6,3 R R T8,3 R R`

### w02_10_03

```
##########
#..*.^...#
#........E
#S.##>#~~#
##<#######
##########
```

- **Idee:** Was die eine Schale senkt, hebt die andere in den Dorn: Hol dein Gewicht zurück, bevor du weitergehst.
- **Irrweg:** Der Spieler legt sein Echo auf die erste Schale, geht darüber auf den Absatz und läuft weiter. Die zweite Schale hängt jetzt gehoben unter dem Dorn; wer auf sie steigt, steht in ihm.
- **Gedanke:** Solange dein Echo links liegt, ist die rechte Schale eine Stufe in den Tod. Hol es vom Absatz aus zurück: Dann liegt sie flach, sinkt unter dir, und du steigst drüben wieder heraus. Beide Echos füllen die Pfützen.
- **Strafe:** Tod im Dorn. Ohne Echo auf der ersten Schale ist der Absatz aus ihrer Mulde zu hoch; wer in eine offene Pfütze tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 342, tödliche Schritte 84, route_danger 2, Sackgassen 0.25, verlorene Tinte 42, Falle (`trap: 2,3`): nein, Mechaniken: pfuetze, spikes, waage
- **Lösung:** `T2,1 R R S2,4 R R R T7,1 R T8,1 R R`

## w02_11 „Fata Morgana“ (normal)

Zustände 508 / 309 / 191 (Median 309), Sackgassen-Anteil Median 0.50.

### w02_11_01

```
##########
#######.E#
######..##
#####...##
#.....####
#....a####
#.S.aa####
#####^####
##########
```

- **Idee:** Gefüllter Sand schwebt: Füll nur die Stufen, auf die du trittst.
- **Irrweg:** Der Spieler füllt zuerst den Sand über den Dornen, weil dort der Boden fehlt. Die Tinte ist gebunden, und für die Treppe darüber und die Stufe oben reichen zwei Echos nicht mehr.
- **Gedanke:** Sand braucht keinen Boden unter sich. Der Haufen vorn und das Feld schräg darüber sind zwei Stufen; das Feld über den Dornen bleibt leer. Das dritte Echo ist oben die Stufe zum Ausgang.
- **Strafe:** Was im Sand steckt, kommt nicht zurück: Sackgasse. Wer in den leeren Sand über den Dornen tritt, fällt hinein.
- **Art:** umdeutung
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 9, Minimallösungen 1, Zustände 508, tödliche Schritte 77, route_danger 1, Sackgassen 0.50, verlorene Tinte 34, Falle (`trap: 5,6`): unloesbar, Mechaniken: sand, spikes
- **Lösung:** `R T4,4 R T5,3 R R T7,1 R R`

### w02_11_02

```
##########
#........#
#..#.....#
#.SP.O...#
#####DQ#F#
#####^#E.#
########~#
##########
```

- **Idee:** Auch deine Füße drücken die Platte: Im Stollen liegt der Auslöser für die Falltür unter dem Brocken. Nimm den Weg oben herum.
- **Irrweg:** Der Spieler geht den ebenen Weg durch den Stollen und tritt dabei auf die Platte. Die Falltür unter dem Brocken klappt auf, und er stürzt in die Dornen.
- **Gedanke:** Eine Platte fragt nicht, wer auf ihr steht. Geh über den Block: Ein Echo ist die Stufe hinauf, und du landest hinter der Platte. Dann stößt du den Brocken in die Mulde; er hält die zweite Falltür offen, und dein Echo füllt die Pfütze an ihrem Grund.
- **Strafe:** Ohne Brocken hält nur ein Echo die zweite Falltür offen, und für die Pfütze darunter bleibt keines: Sackgasse. Wer in den offenen Schacht springt, bevor die Pfütze gefüllt ist, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 12, Minimallösungen 1, Zustände 309, tödliche Schritte 12, route_danger 1, Sackgassen 0.71, verlorene Tinte 17, Falle (`trap: m3,3`): unloesbar, Mechaniken: boulder, pfuetze, platte, spikes
- **Lösung:** `L T2,1 R R R R S2,3 R R T8,1 R L`

### w02_11_03

```
##########
#.########
#.######.E
#....*...#
#SO......#
###a##P#D#
###^####^#
##########
```

- **Idee:** Diesmal soll der Brocken versinken: Auf der Platte in der Mulde risse er dir die Brücke ein.
- **Irrweg:** Der Spieler füllt zuerst den Sand über den Brocken hinweg, wie er es bei der Pfütze gelernt hat. Dann rollt der Brocken hinüber bis in die Mulde auf die Platte, und die Falltür vor dem Ausgang bleibt für immer offen.
- **Gedanke:** Hier ist der Brocken nur eine Gefahr. Stoß ihn in den offenen Sand, dann füll den Sand. Durch die Mulde gehst du selbst: Die Falltür schließt sich wieder, sobald du heraussteigst. Erst dann stellst du die Stufe auf sie.
- **Strafe:** Über die offene Falltür kommt niemand: Sackgasse. Wer die Stufe zu früh auf die Falltür stellt und dann durch die Mulde geht, verliert sie an die Dornen; wer auf den offenen Sand tritt, fällt hinein.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 191, tödliche Schritte 34, route_danger 1, Sackgassen 0.46, verlorene Tinte 17, Falle (`trap: 3,3`): unloesbar, Mechaniken: boulder, platte, sand, spikes
- **Lösung:** `R T3,3 R R R R R T8,2 R R`

## w02_12 „Der Sandsturm“ (boss)

Zustände 277 / 453 / 430 / 223 / 447 (Median 430), Sackgassen-Anteil Median 0.46.

### w02_12_01

```
##########
#......S.#
#D..####.#
#...ED...#
#...##...#
#.^^##.P.#
#<####>###
##########
```

- **Idee:** Sturm über der Falltür: Leg dein Echo oben auf sie, und unten lässt die Platte es auf die ferne Schale fallen.
- **Irrweg:** Der Spieler springt gleich hinunter zu Platte und Waage. Von dort reicht kein Wurf über die Dornen auf die ferne Schale, und nach oben führt kein Weg zurück.
- **Gedanke:** Die Falltür hängt über der fernen Schale. Leg das Echo auf sie, solange du oben stehst. Unten öffnet die Platte sie: Das Echo fällt auf die Schale, und deine Schale hebt dich zur Tür. Dieselbe Platte hält auch die Tür auf und braucht das zweite Echo; ziele hinter sie, der Wind trägt es zurück.
- **Strafe:** Wer zuerst hinunterspringt, kommt nie mehr an die Falltür: Sackgasse. Ein Wurf über die Kante fällt in die Dornen und ist verloren; wer oben über die Kante tritt, stürzt hinein.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 277, tödliche Schritte 32, route_danger 0, Sackgassen 0.61, verlorene Tinte 64, Falle (`trap: m8,1`): unloesbar, Mechaniken: platte, spikes, waage, wind
- **Lösung:** `L L T2,1 R R R L L T8,3 L L`

### w02_12_02

```
##########
#...###..E
#........#
#..SO.O..#
#<#####a>#
#######.##
#######^##
##########
```

- **Idee:** Zwei Brocken im Sturm: Der eine gehört hinter dich auf die Schale, der andere in den Sand, und sie dürfen sich nie berühren.
- **Irrweg:** Der Spieler stößt den ersten Brocken nach vorn, zum Ausgang hin. Er rollt bis an den zweiten und klemmt dort für immer: Keiner von beiden erreicht mehr die Schale oder den Sand.
- **Gedanke:** Der vordere Brocken ist das Gewicht für die Schale hinter dir: Sie sinkt, und die Schale unter dem Ausgang steigt. Der hintere ist nur im Weg und soll im offenen Sand versinken. Steig mit einer Stufe über den ersten, hol sie zurück und schieb beide von der Mitte aus auseinander. Dann erst füllt dein Echo den Sand.
- **Strafe:** Klemmen die Brocken, braucht es ein Echo als Gewicht und eines für den Sand, und du hast nur eines: Sackgasse. Wer auf den offenen Sand tritt, fällt in die Dornen.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 13, Minimallösungen 1, Zustände 453, tödliche Schritte 54, route_danger 1, Sackgassen 0.46, verlorene Tinte 4, Falle (`trap: m4,3`): unloesbar, Mechaniken: boulder, sand, spikes, waage, wind
- **Lösung:** `L T2,1 R R S3,3 R L R R T6,2 R R R`

### w02_12_03

```
##########
#........E
#......#~#
#......###
#...S..###
#^^#######
##########
```

- **Idee:** Eine Treppe gegen den Wind: Jede Stufe hält nur, wenn hinter ihr schon etwas steht.
- **Irrweg:** Der Spieler wirft seine Stufen dorthin, wo er sie braucht, an die Wand. Der Gegenwind trägt jede ein Feld zurück, und die Treppe steht verkehrt herum: hoch vorn, niedrig an der Wand.
- **Gedanke:** Was der Wind zurückträgt, ist die erste Stufe. Steig auf sie: Dann stehst du selbst im Wind, und die nächsten zwei bleiben an der Wand übereinander stehen. Von oben holst du die oberste zurück für die Pfütze.
- **Strafe:** Keine Sackgasse, solange die Stufen zurückzuholen sind. Wer vom Plateau nach links tritt, fällt in die Dornen, und ein Echo dorthin ist verloren; oben tötet die offene Pfütze.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 10, Minimallösungen 2, Zustände 430, tödliche Schritte 116, route_danger 2, Sackgassen 0.63, verlorene Tinte 628, Falle (`trap: 5,4`): nein, Mechaniken: pfuetze, spikes, wind
- **Lösung:** `T6,3 R T6,3 T6,3 R R S6,3 T8,1 R R`

### w02_12_04

```
##########
#####...E#
#.*...#~##
#..S..####
#a###>####
#.########
#.########
#<########
##########
```

- **Idee:** Die eine Schale hängt tief im Brunnen unter dem Sand: Ziele durch ihn hindurch.
- **Irrweg:** Der Spieler wirft sein Echo auf den Sand über dem Brunnen. Es bleibt darin stecken, der Brunnen ist zu, und die Schale an seinem Grund bekommt nie ein Gewicht.
- **Gedanke:** Dein Arm reicht durch den Sand. Ziele in den Brunnen darunter: Das Echo fällt bis auf die Schale, sie sinkt, und die andere hebt dich an die Kante. Das zweite füllt oben die Pfütze.
- **Strafe:** Gefüllter Sand ist für immer zu: Sackgasse. Wer selbst in den Brunnen fällt, kommt nicht mehr heraus; oben tötet die offene Pfütze.
- **Art:** umdeutung
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 9, Minimallösungen 2, Zustände 223, tödliche Schritte 11, route_danger 1, Sackgassen 0.40, verlorene Tinte 0, Falle (`trap: 1,3`): unloesbar, Mechaniken: pfuetze, sand, waage, wind
- **Lösung:** `L T1,5 R R R R T7,1 R R`

### w02_12_05

```
##########
#........#
#....H..E#
#....H#~##
#....H####
#.......##
#SO.....##
###a#<#>##
###^######
##########
```

- **Idee:** Sand, Brocken, Schale, Leiter: Der Wind trägt dein Echo über den Brocken in den Sand, und alles andere folgt.
- **Irrweg:** Der Spieler stößt den Brocken an, weil er das Gewicht für die hintere Schale ist. Er rollt auf den Sand und versinkt, und unter dem Sand warten die Dornen.
- **Gedanke:** Erst der Sand: Ziele auf das Feld über dem Brocken, der Wind trägt das Echo ein Feld weiter. Dann rollt der Brocken über den gefüllten Sand und beide Schalen bis an die Wand und bleibt als Gewicht liegen. Die vordere Schale hebt dich an die Leiter; das zweite Echo füllt oben die Pfütze.
- **Strafe:** Ohne Brocken bleibt die Schale unten, und zwei Echos reichen nicht für Sand, Gewicht und Pfütze: Sackgasse. Wer auf den offenen Sand tritt, fällt in die Dornen; oben tötet die offene Pfütze.
- **Art:** reihenfolge
- **Kennzahlen:** 10x10, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 447, tödliche Schritte 52, route_danger 1, Sackgassen 0.43, verlorene Tinte 7, Falle (`trap: m2,6`): unloesbar, Mechaniken: boulder, leiter, pfuetze, sand, spikes, waage, wind
- **Lösung:** `T2,4 R R R R U U R T6,1 R R`

## w02_13 „Spuren im Sand“ (bonus)

Zustände 470 / 2694 / 498 (Median 498), Sackgassen-Anteil Median 0.70.

### w02_13_01

```
##########
#...######
#P.SO....#
##x##D#~.E
#####.##.#
#####....#
#####....#
##########
```

- **Idee:** Die Falltür ist erst Weiche, dann Brücke: Der Brocken fällt hindurch, du gehst darüber.
- **Irrweg:** Der Spieler stößt den Brocken an. Er rollt über die geschlossene Falltür und versinkt in der Pfütze dahinter; unten fehlt dann der Sockel unter dem hohen Ausgang.
- **Gedanke:** Ein Echo auf der Platte öffnet die Falltür: Der Brocken fällt hindurch und rollt unten an die Wand unter dem Ausgang. Hol das Echo zurück, dann ist die Falltür wieder Boden. Füll die Pfütze, geh hinüber bis an das Loch, wirf dein Echo hinunter auf den Brocken und spring hinterher.
- **Strafe:** Ohne Brocken ist der Ausgang von unten drei Stufen hoch: Sackgasse. Ein zu kurz geworfenes Echo löscht der Radiergummi; wer hineintritt oder in die offene Pfütze läuft, stirbt.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 470, tödliche Schritte 136, route_danger 2, Sackgassen 0.80, verlorene Tinte 109, Falle (`trap: m4,2`): unloesbar, Mechaniken: boulder, pfuetze, platte, radierer
- **Lösung:** `T1,1 R T7,2 S1,2 R R R T8,2 R R`

### w02_13_02

```
##########
#........#
#........E
#.......~#
#.......##
#..SO...##
#<#####>##
##########
```

- **Idee:** Der Brocken gehört auf die Schale hinter dir: Steig über ihn, schieb ihn zurück, und die vordere Schale wird zur Stufe.
- **Irrweg:** Der Spieler stößt den Brocken nach vorn. Er rollt bis an die Wand und bleibt auf der Schale unter dem Ausgang liegen: Sie hängt für immer unten.
- **Gedanke:** Die Schale unter dem Ausgang muss steigen, also gehört der Brocken auf die andere. Ein Echo ist die Stufe über ihn; hol es zurück, sonst hält es ihn auf. Von drüben rollt er zurück bis an die linke Wand. Dann stehen ein Echo, die gehobene Schale und ein zweites Echo darauf als Treppe.
- **Strafe:** Mit der Schale unten sind es drei Stufen bis zur Kante, und zwei Echos reichen nicht: Sackgasse. Wer oben in die offene Pfütze tritt, stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 16, Minimallösungen 1, Zustände 2694, tödliche Schritte 103, route_danger 2, Sackgassen 0.39, verlorene Tinte 0, Falle (`trap: m4,5`): unloesbar, Mechaniken: boulder, pfuetze, waage
- **Lösung:** `L T3,3 R R T6,3 S3,5 R L R R T7,2 R S6,5 T8,1 R R`

### w02_13_03

```
##########
#.*..S...#
####.##..#
#E.D.OP.^#
##~#######
##########
```

- **Idee:** Der Brocken rollt, bis ihn etwas aufhält: Die Bremse muss liegen, bevor du hinuntersteigst.
- **Irrweg:** Der Spieler springt zum Brocken hinunter und schiebt ihn zur Platte; er rollt darüber hinweg in die Dornen.
- **Gedanke:** Von unten ist der Brocken im Weg, von oben nicht. Wirf die Bremse durch die Lücke hinter die Platte, dann erst hinunter.
- **Strafe:** Von unten kommt kein Echo mehr an die Bremsstelle: Sackgasse. Durch die falsche Lücke fällt das Echo in die Dornen.
- **Art:** reihenfolge
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 498, tödliche Schritte 93, route_danger 1, Sackgassen 0.70, verlorene Tinte 127, Falle (`trap: m4,1`): unloesbar, Mechaniken: boulder, pfuetze, platte, spikes
- **Lösung:** `T7,1 L R L L T2,3 L L`
