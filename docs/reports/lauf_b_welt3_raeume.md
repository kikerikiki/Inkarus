# Lauf B: Anhang, alle Räume von Welt 3

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w03_01 „Der erste Knick“ (normal)

Zustände 273 / 47 / 47 (Median 47), Sackgassen-Anteil Median 0.28.

### w03_01_01 (Lehrraum)

```
##########
#.....*..#
#S.P....E#
####UUU###
#####..###
######.###
##########
```

- **Idee:** Gefaltetes ist Luft: Erst ein Echo auf der Platte faltet den Boden auf.
- **Irrweg:** Der Spieler läuft los. Auf der Platte faltet sich der Boden vor ihm auf, aber mit dem nächsten Schritt lässt er sie los: Der Boden klappt weg, und er sackt in die Mulde.
- **Gedanke:** Gefaltetes ist Luft, bis ein Gewicht auf der Platte liegt, und zwar eines, das bleibt. Ein Echo auf der Platte hält den Boden aufgefaltet; über seinen Rücken steigst du hinüber.
- **Strafe:** Keine Gefahr: Aus der Mulde führen Stufen nach links zurück.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 1, ink 2, Länge 8, Minimallösungen 1, Zustände 273, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: faltboden, platte
- **Lösung:** `R R R T3,1 R R R R`

### w03_01_02

```
##########
#........E
#....#####
#.S.P#####
#.#UU#####
#.#..#####
#.#^^#####
#P########
##########
```

- **Idee:** Eine Platte auf ihrem eigenen Faltboden hält sich selbst: Dein Echo ist dort Gewicht und Stufe zugleich.
- **Irrweg:** Der Spieler sieht die Platte unten im Schacht und lässt sein Echo hineinfallen. Der Boden vor ihm faltet sich auf, er geht trocken hinüber und steht vor einer Kante, für die ihm die Stufe fehlt. Das Echo liegt zu tief, um es zu holen.
- **Gedanke:** Die Platte vor der Kante liegt auf dem Boden, den sie hält. Ein Echo auf ihr trägt sich selbst: Es hält den Faltboden auf und ist die Stufe an der Kante.
- **Strafe:** Das Echo im Schacht ist außer Reichweite: Sackgasse. Wer auf den offenen Faltboden tritt, stürzt in die Dornen.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x9, par 1, ink 1, Länge 8, Minimallösungen 1, Zustände 47, tödliche Schritte 10, route_danger 1, Sackgassen 0.32, verlorene Tinte 9, Falle (`trap: 1,3`): unloesbar, Mechaniken: faltboden, platte, spikes
- **Lösung:** `T4,2 R R R R R R R`

### w03_01_03

```
#########
##E.....#
###UU#..#
#S.....##
##UUP####
##~~#####
#########
```

- **Idee:** Ein Echo, drei Aufgaben: Platte, Stufe, und von oben durch den offenen Faltboden zurück auf die Platte.
- **Irrweg:** Der Spieler holt sein Echo von der Platte, weil er es drüben als Stufe braucht, steigt hinauf und läuft los. Aber die Platte unten ist jetzt frei und der Faltboden vor ihm Luft: Er fällt hindurch bis in die Mulde zurück.
- **Gedanke:** Das eine Echo wandert mit. Es hält die Platte, bis du drüben bist, dann ist es deine Stufe, und von oben wirfst du es durch den offenen Faltboden zurück in die Mulde: Es fällt durch genau den Boden, den es danach auffaltet.
- **Strafe:** Der Sturz in die Mulde ist harmlos, die Stufe steht noch. Wer aus der Mulde nach links tritt, lässt die Platte los und fällt ins Wasser. Ein Echo im Wasser unter dem Faltboden ist für immer gebunden: Sackgasse.
- **Art:** knappheit
- **Kennzahlen:** 9x7, par 1, ink 1, Länge 16, Minimallösungen 1, Zustände 47, tödliche Schritte 12, route_danger 1, Sackgassen 0.28, verlorene Tinte 0, Falle (`trap: 2,3`): unloesbar, Mechaniken: faltboden, pfuetze, platte
- **Lösung:** `T4,3 R R R R S4,4 R R T6,1 L L S6,3 T4,1 L L L`

## w03_02 „Auf und zu“ (normal)

Zustände 172 / 458 / 169 (Median 172), Sackgassen-Anteil Median 0.40.

### w03_02_01

```
##########
#........#
#.......##
#PS......E
##D#U##~##
##.#^#####
##.#######
##########
```

- **Idee:** Dieselbe Platte faltet den Boden auf und öffnet die Klappe, auf der du stehst: Geh erst von ihr herunter.
- **Irrweg:** Der Spieler sieht die Brücke im Plan und die Platte neben sich, und wirft sofort sein Echo auf sie. Die Brücke faltet sich auf, aber die Klappe unter seinen Füßen gehört zur selben Platte.
- **Gedanke:** Was auf derselben Platte liegt, geht zugleich auf und zu. Solange du die Klappe als Boden brauchst, muss die Platte frei bleiben: Geh erst auf die Säule hinter ihr und wirf von dort zurück.
- **Strafe:** Du fällst in den Schacht, und das Echo auf der Platte ist von unten nicht zu erreichen: Sackgasse. Wer ohne Gewicht auf die Brücke tritt, stürzt in die Dornen, wer in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 172, tödliche Schritte 56, route_danger 2, Sackgassen 0.40, verlorene Tinte 71, Falle (`trap: 1,2`): unloesbar, Mechaniken: faltboden, pfuetze, platte, spikes
- **Lösung:** `R T1,2 R R R T7,1 R R R`

### w03_02_02

```
##########
#######O##
#.....#F##
#PS.....##
####U##.##
####Q##..E
########~#
##########
```

- **Idee:** Die Klappe soll zu bleiben: Falte die Brücke über die zweite Platte, statt das Loch zu füllen.
- **Irrweg:** Der Spieler füllt die Mulde vor sich mit einem Echo, um darüberzugehen. Das Echo landet auf der Platte am Grund der Mulde, und die gehört zur Klappe unter dem Brocken.
- **Gedanke:** Zwei Gruppen, und nur eine davon willst du. Ein Echo auf die Platte hinter dir faltet die Brücke über der Mulde auf, die Platte darunter bleibt frei, und der Brocken bleibt oben liegen.
- **Strafe:** Der Brocken fällt in den Schacht und versperrt den Gang zum Ausgang: Sackgasse. Wer selbst in die Mulde steigt, löst ihn genauso aus. Wer unten in die offene Pfütze tritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 458, tödliche Schritte 6, route_danger 1, Sackgassen 0.76, verlorene Tinte 0, Falle (`trap: 4,3`): unloesbar, Mechaniken: boulder, faltboden, pfuetze, platte
- **Lösung:** `R T1,2 R R R R T8,5 R R`

### w03_02_03

```
##########
##...*..##
##PS....##
####UU####
####....E#
####....##
####....##
####~##~##
##########
```

- **Idee:** Nimm dir den Boden selbst weg: Stell dich über die trockene Stelle und hol dein Echo zurück.
- **Irrweg:** Der Spieler füllt das Wasser unter dem offenen Faltboden und springt hinterher, wie er es kennt. Unten braucht er dann zwei Echos, für die Pfütze und für die Stufe, und hat noch eines.
- **Gedanke:** Der Faltboden trägt dich über das Wasser hinweg, und weggeklappt lässt er dich genau dort fallen, wo du stehst. Das Echo von der Platte kommt dabei mit: Unten hast du beide.
- **Strafe:** Tinte im Wasser ist für immer gebunden: Sackgasse. Wer auf den offenen Faltboden tritt oder ihn über dem Wasser wegklappt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 169, tödliche Schritte 52, route_danger 3, Sackgassen 0.40, verlorene Tinte 0, Falle (`trap: 4,1`): unloesbar, Mechaniken: faltboden, pfuetze, platte
- **Lösung:** `T2,1 R R S2,2 R T7,4 T7,4 R R`

## w03_03 „Schiffchen“ (normal)

Zustände 173 / 210 / 440 (Median 210), Sackgassen-Anteil Median 0.59.

### w03_03_01 (Lehrraum)

```
##########
#######.E#
######..##
#S......##
##b~~~~###
##########
```

- **Idee:** Steig von der Seite aufs Schiff: Es trägt dich bis ans Ende des Wassers.
- **Irrweg:** Der Spieler will das Wasser füllen, wie er es gewohnt ist. Vier Felder, zwei Echos: Das reicht nicht, und schon das erste gefüllte Feld hält das Schiff an.
- **Gedanke:** Das Schiff ist die Brücke. Ein Schritt von der Seite darauf, und es gleitet mit dir, bis das Wasser endet. Vom Deck aus wirfst du die Stufe ans Ufer.
- **Strafe:** Gefülltes Wasser hält das Schiff für immer an: Sackgasse. Wer vom Schiff ins offene Wasser tritt, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x6, par 1, ink 2, Länge 4, Minimallösungen 1, Zustände 173, tödliche Schritte 91, route_danger 2, Sackgassen 0.65, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: pfuetze, schiff
- **Lösung:** `R T7,1 R R`

### w03_03_02

```
##########
#........#
#......#.#
#...S..#.#
#####a##.#
E........#
#~~~~~~b##
##########
```

- **Idee:** Das Schiff liegt am falschen Ufer: Geh oben hin, es fährt dich unten zurück.
- **Irrweg:** Der Spieler füllt das Wasser unter dem Sand, um hindurchzuspringen, wie er es aus der Wüste kennt. Links und rechts von ihm ist danach immer noch Wasser, und das Schiff kommt an der gefüllten Stelle nicht mehr vorbei.
- **Gedanke:** Der Ausgang liegt links, das Schiff rechts, und es fährt nur in deine Schrittrichtung. Also füll den Sand, nicht das Wasser, geh oben über die Mauer ans andere Ufer und steig von rechts auf.
- **Strafe:** Gefülltes Wasser hält das Schiff für immer an: Sackgasse. Wer durch den offenen Sand fällt oder vom Schiff ins Wasser tritt, stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 210, tödliche Schritte 56, route_danger 2, Sackgassen 0.33, verlorene Tinte 0, Falle (`trap: 5,5`): unloesbar, Mechaniken: pfuetze, sand, schiff
- **Lösung:** `T5,1 R T6,1 R R R L L`

### w03_03_03

```
##########
####.*..##
#..S...P##
#..#######
#..####..E
#.####...#
#....D...#
##b~~~~~##
##########
```

- **Idee:** Eine geschlossene Tür über dem Wasser hält das Schiff auf: Öffne sie, bevor du hinuntersteigst.
- **Irrweg:** Der Spieler lässt sich gleich zum Schiff hinunterfallen, es liegt ja bereit. Von unten erreicht er die Platte nicht mehr, und das Schiff bleibt mitten im Wasser vor der Tür stehen.
- **Gedanke:** Die Fahrt ist eine einzige Aktion, unterwegs öffnest du nichts. Erst von oben das Echo auf die Platte werfen, dann hinunter: Das zweite bleibt für die Stufe am anderen Ufer.
- **Strafe:** Vor der Tür gibt es kein Ufer, und hinauf führt kein Weg: Sackgasse. Wer vom Schiff ins Wasser tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 440, tödliche Schritte 126, route_danger 2, Sackgassen 0.59, verlorene Tinte 0, Falle (`trap: m2,2`): unloesbar, Mechaniken: pfuetze, platte, schiff
- **Lösung:** `R R T7,1 L L L L R T8,4 R R`

## w03_04 „Halbe Fahrt“ (normal)

Zustände 492 / 865 / 476 (Median 492), Sackgassen-Anteil Median 0.57.

### w03_04_01 (Lehrraum)

```
##########
####H....#
####H...E#
##..H#~###
##..H#####
#.*.H...##
#S..H...##
##b~~~~~##
##########
```

- **Idee:** Mitten im Wasser aussteigen: Ein Echo im Wasser hält das Schiff unter der Leiter an.
- **Irrweg:** Der Spieler steigt aufs Schiff. Es fährt unter der Leiter hindurch bis ans Ende des Wassers, und dort ist kein Ufer.
- **Gedanke:** Gefülltes Wasser ist keine Brücke, sondern eine Bremse. Ein Echo gleich hinter der Leiter, und das Schiff hält genau unter ihr; das andere bleibt für die Pfütze oben.
- **Strafe:** Am Ende des Wassers sitzt du fest: Sackgasse. Wer vom Schiff ins Wasser oder oben in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 492, tödliche Schritte 208, route_danger 4, Sackgassen 0.41, verlorene Tinte 0, Falle (`trap: m2,6`): unloesbar, Mechaniken: leiter, pfuetze, schiff
- **Lösung:** `T4,6 R R U U U R T6,1 R R R`

### w03_04_02

```
##########
#S.......#
##......E#
#.......##
#.......##
#~b~~#~###
##########
```

- **Idee:** Von oben gelandet fährt das Schiff nicht: Füll das Wasser hinter dir, das ist dein Anlauf.
- **Irrweg:** Der Spieler füllt das Wasser vor dem Schiff, weil dort das Ziel liegt. Das Echo hilft ihm ein Feld weiter und sperrt dem Schiff für immer den Weg.
- **Gedanke:** Das Schiff fährt nur, wenn du es von der Seite betrittst. Füll die Stelle auf der falschen Seite, tritt zurück und wieder auf: Dort, wo du nicht hinwillst, entsteht das Ufer, das dir fehlt.
- **Strafe:** Das gefüllte Wasser bleibt für immer zu: Sackgasse. Jeder Schritt vom Schiff ins Wasser tötet, der in die Pfütze am anderen Ufer auch.
- **Art:** opfern
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 865, tödliche Schritte 536, route_danger 4, Sackgassen 0.57, verlorene Tinte 0, Falle (`trap: 3,2`): unloesbar, Mechaniken: pfuetze, schiff
- **Lösung:** `R T1,3 L R R T6,2 R T7,2 R R`

### w03_04_03

```
##########
######..E#
######..##
#....D..##
#....D#~##
#PS..D####
###b~~####
##########
```

- **Idee:** Nimm die Stufe mit: Ein Echo auf dem Schiff fährt mit dir und hebt dich drüben auf die Kante.
- **Irrweg:** Der Spieler öffnet das Tor oder steigt gleich aufs Schiff, um drüben weiterzusehen. Drüben ist aber kein Ufer, nur eine Wand, und nichts, worauf eine Stufe stehen könnte.
- **Gedanke:** Die Stufe muss vorher aufs Schiff. Steig vom Ufer auf das Echo an Deck: Schiff, Echo und du fahren zusammen, und oben holst du es wieder zu dir. Eines hält das Tor, zwei reichen für Pfütze und Wand.
- **Strafe:** Wer ohne Fracht fährt, sitzt im Wasser fest, vor dem geschlossenen Tor oder vor der Wand: Sackgasse. Ein Echo im Wasser hält das Schiff zu früh an. Wer daneben tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 9, Minimallösungen 1, Zustände 476, tödliche Schritte 157, route_danger 2, Sackgassen 0.87, verlorene Tinte 0, Falle (`trap: m3,5`): unloesbar, Mechaniken: pfuetze, platte, schiff
- **Lösung:** `T1,3 T3,3 R R T7,1 S5,5 T7,1 R R`

## w03_05 „Faltfrosch“ (normal)

Zustände 364 / 198 / 564 (Median 364), Sackgassen-Anteil Median 0.50.

### w03_05_01 (Lehrraum)

```
##########
#####..###
#.....*.E#
#..#)..###
#S.##..###
##########
```

- **Idee:** Was auf dem Frosch landet, fliegt: drei Felder weit, über die Grube hinweg.
- **Irrweg:** Der Spieler hält die Grube für das Hindernis und wirft sein zweites Echo hinein, um sie zu überbrücken. Es liegt zwei Felder zu tief und hilft nicht hinüber.
- **Gedanke:** Das Echo ist nur die Stufe auf die Kante. Über die Grube trägt dich der Frosch: Wer auf ihm landet, fliegt drei Felder weit.
- **Strafe:** Keine Gefahr. Wer von drüben in die Grube zurücksteigt, braucht ein Echo als Stufe heraus.
- **Art:** knappheit
- **Kennzahlen:** 10x6, par 1, ink 2, Länge 5, Minimallösungen 1, Zustände 364, tödliche Schritte 0, route_danger 0, Sackgassen 0.19, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: frosch
- **Lösung:** `T2,2 R R R R`

### w03_05_02

```
##########
#......###
#S.....###
###)~.####
#####.####
#E.##.####
##..#.####
##....####
###~######
##########
```

- **Idee:** Der Frosch wirft dich über den Schacht hinaus: Komm von drüben zurück. Die Pfütze neben ihm geht dich nichts an.
- **Irrweg:** Der Spieler füllt die Pfütze hinter dem Frosch, wie er es immer tut, um zu Fuß zum Schacht zu kommen. Der Frosch schleudert ihn trotzdem darüber hinweg, und unten fehlt das Echo.
- **Gedanke:** Über die Pfütze trägt dich der Frosch von selbst, sogar zu weit. Vom anderen Ufer aus liegt der Schacht nur einen Schritt zurück. Beide Echos gehören nach unten: eines in die Pfütze, eines als Stufe zum Ausgang.
- **Strafe:** Die Tinte in der oberen Pfütze ist für immer gebunden; unten reicht ein Echo nicht für Pfütze und Stufe: Sackgasse. Wer unten in die offene Pfütze tritt, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x10, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 198, tödliche Schritte 48, route_danger 2, Sackgassen 0.59, verlorene Tinte 0, Falle (`trap: 4,2`): unloesbar, Mechaniken: frosch, pfuetze
- **Lösung:** `R R L L T2,6 T3,6 L L L`

### w03_05_03

```
##########
#........E
#P...S...#
##~#)###.#
########U#
########.#
##########
```

- **Idee:** Der Frosch ist zahm, solange dein Echo an seinem Ziel steht: Hin zu Fuß, zurück im Flug.
- **Irrweg:** Der Spieler wirft sein Echo in das Loch vor dem Ausgang, um es zu füllen. Der Faltboden darin ist noch Luft, und das Echo fällt hindurch bis auf den Grund.
- **Gedanke:** Das Loch braucht seinen Boden, und die Platte liegt hinter dem Frosch. Wirf dein Echo über ihn an sein Ziel: Dort sperrt es ihm den Flug, und du gehst über ihn hinweg. Hol es von drüben zurück, leg es auf die Platte, und der Frosch bringt dich heim.
- **Strafe:** Das Echo am Grund ist außer Reichweite, eines allein reicht nicht für Platte und Stufe: Sackgasse. Auch die Pfütze links bindet Tinte für nichts; wer hineintritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 564, tödliche Schritte 68, route_danger 2, Sackgassen 0.50, verlorene Tinte 0, Falle (`trap: 8,2`): unloesbar, Mechaniken: faltboden, frosch, pfuetze, platte
- **Lösung:** `T4,1 L S7,2 L T1,1 R T8,1 R R`

## w03_06 „Weitwurf“ (normal)

Zustände 158 / 582 / 484 (Median 484), Sackgassen-Anteil Median 0.44.

### w03_06_01 (Lehrraum)

```
##########
####*...##
E..DS....#
#~###)##.#
#####.##.#
########P#
##########
```

- **Idee:** Auch dein Echo fliegt: Schick es über den Frosch auf die Platte, die du nicht erreichst.
- **Irrweg:** Der Spieler tritt selbst auf den Frosch, um zur Platte zu kommen. Er fliegt in den Schacht, steht auf ihr, und die Tür geht auf: drüben, wo er nicht mehr ist.
- **Gedanke:** Wirf dein Echo auf den Frosch und bleib hier. Es fliegt weiter, als du werfen kannst, hält drüben die Tür auf, und der Weg hinaus liegt hinter dir.
- **Strafe:** Aus dem Schacht führt kein Weg zurück: Sackgasse. Wer in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 6, Minimallösungen 1, Zustände 158, tödliche Schritte 7, route_danger 1, Sackgassen 0.44, verlorene Tinte 0, Falle (`trap: m5,2`): unloesbar, Mechaniken: frosch, pfuetze, platte
- **Lösung:** `T5,1 L L T1,2 L L`

### w03_06_02

```
##########
#####....#
###.###..E
#.......##
#S.##...##
##)##.#~##
#####.####
#####.####
##########
```

- **Idee:** Schick deine Echos voraus: Wo du landen wirst, muss vorher Boden sein.
- **Irrweg:** Der Spieler tritt auf den Frosch, der einzige Weg über die Mauer. Er fliegt um die Ecke in einen Schacht, den er von drüben nicht sehen konnte, drei Felder tief und ein Feld breit.
- **Gedanke:** Was du auf den Frosch wirfst, landet genau da, wo du landen würdest. Zwei Echos füllen den Schacht, bevor du selbst fliegst; eines davon holst du vom Rand wieder herauf.
- **Strafe:** Im Schacht kann niemand eine Stufe unter sich stellen: Sackgasse, auch wenn nur ein Echo vorausgeflogen ist. Wer in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 582, tödliche Schritte 28, route_danger 1, Sackgassen 0.34, verlorene Tinte 0, Falle (`trap: m3,4`): unloesbar, Mechaniken: frosch, pfuetze
- **Lösung:** `T2,3 T2,3 R R T7,2 S5,6 T7,2 R R R`

### w03_06_03

```
##########
####.....X
#........#
E...S..P.#
#U)##).###
#.####^###
#.########
#.########
##########
```

- **Idee:** Zwei Frösche, zweimal derselbe Bogen: Das erste Echo zähmt den zweiten Frosch, das zweite den ersten.
- **Irrweg:** Der Spieler geht nach rechts zur Platte, um sie zu drücken oder sein Echo auf sie zu werfen. Der Frosch davor schleudert ihn über sie hinweg ans Ende des Gangs, und zurück führt kein Weg über die Dornen.
- **Gedanke:** Ein Frosch steht still, wenn sein Ziel besetzt ist. Das erste Echo springt über beide Frösche bis ans Ende und macht dir den rechten zur Stufe; das zweite bleibt auf dem linken liegen, weil du selbst an seinem Ziel stehst. Dann wandert das erste auf die Platte, und über das zweite gehst du hinaus.
- **Strafe:** Hinter den Dornen sitzt du fest: Sackgasse. Wer zurückgeht, ohne dass der linke Frosch zahm ist, fliegt wieder nach rechts; wer den Faltboden offen betritt, fällt in den Schacht. In den Dornen endet jeder Sturz tödlich.
- **Art:** nicht_zurueckholen
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 484, tödliche Schritte 156, route_danger 4, Sackgassen 0.66, verlorene Tinte 252, Falle (`trap: m5,3`): unloesbar, Mechaniken: faltboden, frosch, geheim, platte, spikes
- **Lösung:** `T5,1 R T2,3 S8,3 T7,2 L L L L L`

## w03_07 „Seidenpapier“ (normal)

Zustände 79 / 255 / 42 (Median 79), Sackgassen-Anteil Median 0.64.

### w03_07_01 (Lehrraum)

```
##########
#.......E#
#......###
#S.....###
##ppp#####
##...#####
##...#####
##########
```

- **Idee:** Seidenpapier trägt dich, aber kein Echo: Stell deine Stufe auf festen Boden.
- **Irrweg:** Der Spieler wirft sein Echo gleich vor sich auf das Papier, um die Stufe bereitzuhaben. Das Papier reißt, das Echo fällt in die Grube und lässt ein Loch zurück.
- **Gedanke:** Seidenpapier trägt dich, aber kein Echo. Lauf über das Papier bis auf den festen Boden und stell die Stufe dort unter die Kante.
- **Strafe:** Wer über das Loch weitergeht, fällt in die Grube; aus ihr führt kein Weg heraus: Sackgasse.
- **Art:** umdeutung
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 8, Minimallösungen 1, Zustände 79, tödliche Schritte 0, route_danger 0, Sackgassen 0.65, verlorene Tinte 0, Falle (`trap: 3,3`): unloesbar, Mechaniken: papier
- **Lösung:** `R R R R T6,1 R R R`

### w03_07_02

```
########
##^^...#
##..##p#
#..S.E.#
####^#.#
######.#
#####..#
####..##
########
```

- **Idee:** Zerreiß das Papier neben dem Ausgang: Zwei Echos füllen den Schacht, bis du auf Höhe der Tür landest.
- **Irrweg:** Der Ausgang liegt zwei Felder entfernt, nur eine Dornengrube dazwischen: Der Spieler wirft sein Echo in die Lücke, um sie zu überbrücken. Die Dornen fressen es, und ein Echo allein füllt den Schacht nicht.
- **Gedanke:** Der Weg zum Ausgang führt von oben durch den Schacht dahinter. Ein Echo zerreißt das Papier und fällt auf den Grund, ein zweites legt sich darauf; dann landest du auf Höhe der Tür. Die Stufe, über die du hinaufgestiegen bist, holst du dafür zurück.
- **Strafe:** Das Echo in den Dornen ist verloren, wer hineintritt, stirbt. Mit nur einem Echo im Schacht fällst du am Ausgang vorbei in die Kammer darunter: Sackgasse.
- **Art:** knappheit
- **Kennzahlen:** 8x9, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 255, tödliche Schritte 55, route_danger 4, Sackgassen 0.64, verlorene Tinte 103, Falle (`trap: 4,3`): unloesbar, Mechaniken: papier, spikes
- **Lösung:** `L T3,2 R R T6,1 S3,3 R T6,1 R L`

### w03_07_03

```
##########
#*....####
#.S.##.###
###)##p###
######.###
#E.....###
######~###
##########
```

- **Idee:** Erst das Echo über den Frosch: Es zerreißt das Papier und füllt das Wasser darunter, dann fliegst du hinterher.
- **Irrweg:** Der Spieler läuft auf den Frosch, wie er es kennt, und fliegt auf das Seidenpapier. Es trägt ihn, aber von dort führt kein Weg weiter: Das Papier unter seinen Füßen kann kein Echo mehr zerreißen.
- **Gedanke:** Das Papier muss reißen, bevor du ankommst. Wirf dein Echo auf den Frosch: Es fliegt auf das Papier, reißt es und fällt bis in die Pfütze darunter. Dann fliegst du hinterher, fällst durch das Loch und landest auf der gefüllten Pfütze.
- **Strafe:** Auf dem Papier sitzt du fest: Sackgasse. Zurück über den Frosch geht es nicht, er wirft dich immer wieder hinüber.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 42, tödliche Schritte 0, route_danger 0, Sackgassen 0.17, verlorene Tinte 0, Falle (`trap: m3,2`): unloesbar, Mechaniken: frosch, papier, pfuetze
- **Lösung:** `T3,1 R L L L L L`

## w03_08 „Schnipp“ (normal)

Zustände 54 / 307 / 594 (Median 307), Sackgassen-Anteil Median 0.25.

### w03_08_01 (Lehrraum)

```
##########
#####...E#
#####...##
#S..L...##
##########
```

- **Idee:** Zu Fuß kommst du im falschen Takt an der Schere an: Ein Wurf dreht den Takt.
- **Irrweg:** Der Spieler geht geradeaus durch die offene Schere. Er kommt genau im Schnapp-Takt in ihr an und wird zerschnitten.
- **Gedanke:** Im Gang dreht jeder Schritt den Takt mit, und Warten gibt es nicht. Ein Wurf ist eine Aktion ohne Schritt: Danach kommst du offen an. Hinter der Schere holst du das Echo zurück, denn du brauchst es als Stufe zum Ausgang.
- **Strafe:** Tod in der Schere. Ein Echo, das in ihr liegt, wird zerschnitten.
- **Art:** zeit
- **Kennzahlen:** 10x5, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 54, tödliche Schritte 8, route_danger 2, Sackgassen 0.13, verlorene Tinte 8, Falle (`kein trap`): None, Mechaniken: lichtfalle
- **Lösung:** `R R T2,3 R R S2,3 R T7,1 R R`

### w03_08_02

```
##########
#.....#..#
#..##....#
##U^..#.##
#..S.P#E##
#.##L#.U##
##########
```

- **Idee:** Die Grube mit der Schere füllt kein Echo: Geh oben herum, über ein Echo unter dem offenen Faltboden.
- **Irrweg:** Der Spieler will die Grube vor sich füllen wie eine Pfütze und wirft ein Echo hinein. Die Schere zerschneidet es.
- **Gedanke:** Die Grube ist keine Brücke. Wirf das erste Echo durch den offenen Faltboden in die Mulde und steig darauf; das zweite legst du auf die Platte. Jetzt faltet sich der Boden unter dem Ausgang auf, und hinter dir der Boden, auf dem du oben hinübergehst.
- **Strafe:** Ein Echo in der Grube ist zerschnitten, das zweite reicht nicht für Stufe und Platte: Sackgasse. Wer in die Grube steigt, landet im Schnapp-Takt in der Schere und stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 307, tödliche Schritte 116, route_danger 4, Sackgassen 0.51, verlorene Tinte 99, Falle (`trap: 4,4`): unloesbar, Mechaniken: faltboden, lichtfalle, platte, spikes
- **Lösung:** `T2,2 L T5,3 L R R R R R R`

### w03_08_03

```
##########
##...*.#.#
#####...##
##.......#
#..L##..E#
##S..#####
##b~######
##########
```

- **Idee:** Das Schiff fährt dich in die Schere: Stell vorher den Takt, dann leg dein Echo als Fracht darauf.
- **Irrweg:** Der Spieler will die Schere am Ufer unschädlich machen und wirft ein Echo hinein. Sie zerschneidet es, und das eine Echo, das bleibt, kann nicht Fracht und Takt zugleich sein.
- **Gedanke:** Vom Absatz aus fällst du nur auf das Schiff, und dann fährt es nicht. Erst ein Echo auf dem Schiff macht deinen Schritt zur Fahrt. Die Fahrt endet in der Schere: Dreh vorher mit dem ersten Echo den Takt, dann kommst du offen an.
- **Strafe:** Wer ohne den gedrehten Takt fährt, landet im Schnapp-Takt in der Schere und stirbt. Ein zerschnittenes Echo ist verloren: Sackgasse. Wer vom Schiff ins Wasser tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 594, tödliche Schritte 101, route_danger 3, Sackgassen 0.25, verlorene Tinte 6, Falle (`trap: 3,4`): unloesbar, Mechaniken: lichtfalle, pfuetze, schiff
- **Lösung:** `T4,5 L T2,3 R R R R R R`

## w03_09 „Gegenwind“ (normal)

Zustände 571 / 357 / 405 (Median 405), Sackgassen-Anteil Median 0.79.

### w03_09_01

```
##########
#^......##
##S.#...##
##).#.(..#
#.....#.E#
##########
```

- **Idee:** Der Frosch ist windfest, dein Wurf nicht: Den linken Frosch nutzt du, den rechten zähmt ein Echo, das der Wind in seinen Bogen legt.
- **Irrweg:** Der Spieler steigt gleich hinunter in die Senke vor sich. Von unten kommt er an keinen der beiden Frösche mehr heran, die ihn weitertragen könnten.
- **Gedanke:** Der linke Frosch wirft, was auf ihm landet, unbeirrt vom Wind drei Felder weit: erst dein zweites Echo, dann dich selbst. Der rechte Frosch würde dich zurückwerfen. Ein Echo, gegen den Wind über ihm gezielt, landet in seinem Bogen und macht ihn zur Stufe.
- **Strafe:** Unten in der Senke sitzt du fest: Sackgasse. Wer nach links auf die Dornen steigt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 571, tödliche Schritte 9, route_danger 2, Sackgassen 0.79, verlorene Tinte 16, Falle (`trap: m3,2`): unloesbar, Mechaniken: frosch, spikes, wind
- **Lösung:** `T4,1 R T3,1 L S3,4 T5,1 R R R`

### w03_09_02

```
########
##E....#
#####..#
#S.^^..#
##L..#.#
####p###
##....##
#.###.##
########
```

- **Idee:** Ziel auf die Dornen: Der Fächer trägt dein Echo über sie hinweg auf den Absatz.
- **Irrweg:** Der Spieler wirft sein Echo in den Gang unter den Dornen, um dort eine Stufe zu haben. Der Wind trägt es ein Feld weiter auf das Seidenpapier; es reißt und fällt in die Kammer darunter.
- **Gedanke:** Der Wind trägt jedes Echo ein Feld nach rechts. Ziel auf die Dornen, und das Echo landet dahinter auf dem Absatz: deine Stufe aus dem Gang. Derselbe Wurf dreht den Takt, so fällst du offen in die Schere. Oben ziel noch einmal auf die Dornen; das andere Echo wird die Stufe im Schacht rechts.
- **Strafe:** Das Echo in der Kammer ist verloren: Sackgasse. Wer gleich losgeht, fällt im Schnapp-Takt in die Schere und stirbt.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 8x9, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 357, tödliche Schritte 92, route_danger 3, Sackgassen 0.79, verlorene Tinte 101, Falle (`trap: 3,4`): unloesbar, Mechaniken: lichtfalle, papier, spikes, wind
- **Lösung:** `T4,3 R R R S5,3 R T5,1 R T4,3 L L L L`

### w03_09_03

```
##########
#U......##
#S###.*.##
##.#....E#
#...PUU.##
##..#^#..#
##########
```

- **Idee:** Die Platte liegt unter einer Decke, die kein Wurf durchdringt: Der Wind trägt dein Echo hin, und der Faltboden trägt dich über die Dornen.
- **Irrweg:** Der Spieler zielt von unten in die Mulde vor der Platte, um sie von dort zu erreichen. Das Echo bleibt in der Mulde liegen, unerreichbar, und für Platte und Stufe fehlt ihm eines.
- **Gedanke:** Steig hinauf über die Decke. Von oben siehst du die Platte nicht, aber der Wind treibt jedes Echo ein Feld nach links: Ziel rechts neben die Platte, und das Echo fällt genau auf sie. Jetzt ist der Faltboden über den Dornen fest. Das zweite Echo wird die Stufe in der Senke vor dem Ausgang.
- **Strafe:** Ein Echo in der Mulde ist verloren: Sackgasse. Wer auf den offenen Faltboden tritt, stürzt in die Dornen.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 405, tödliche Schritte 76, route_danger 1, Sackgassen 0.78, verlorene Tinte 58, Falle (`trap: 2,3`): unloesbar, Mechaniken: faltboden, platte, spikes, wind
- **Lösung:** `R R R T5,3 R R T7,3 R R`

## w03_10 „Fähre“ (normal)

Zustände 261 / 190 / 1128 (Median 261), Sackgassen-Anteil Median 0.76.

### w03_10_01

```
##########
#E.#######
##.....###
##..S....#
##UU#b~~p#
##^^####P#
##########
```

- **Idee:** Die Platte liegt am anderen Ufer unter Seidenpapier: Das Papier trägt dich, drücken kann sie nur ein Echo, das hindurchfällt.
- **Irrweg:** Der Spieler stellt seine Stufe gleich unter den Ausgang. Dort ist der Faltboden noch Luft: Das Echo fällt hindurch in die Dornen.
- **Gedanke:** Der Faltboden braucht zuerst die Platte, und die liegt drüben unter dem Papier, außer Wurfweite. Fahr mit dem Schiff hinüber; auf dem Papier stehend drückst du nichts. Vom Schiff aus wirfst du das Echo durch das Papier auf die Platte, dann fährst du zurück und stellst die Stufe auf den festen Faltboden.
- **Strafe:** Das Echo in den Dornen ist verloren, für Platte und Stufe reicht eines nicht: Sackgasse. Wer auf den offenen Faltboden tritt, stürzt in die Dornen. Gefülltes Wasser hält das Schiff für immer an.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 261, tödliche Schritte 136, route_danger 4, Sackgassen 0.81, verlorene Tinte 86, Falle (`trap: 2,3`): unloesbar, Mechaniken: faltboden, papier, pfuetze, platte, schiff, spikes
- **Lösung:** `R R L T8,3 L L T2,1 L L`

### w03_10_02

```
##########
E.....####
##UU#H####
#.*..H...#
#...S....#
#P)##b~~~#
##########
```

- **Idee:** Das Schiff soll liegen bleiben: Der Frosch setzt dich von oben darauf, dann fährt es nicht.
- **Irrweg:** Der Spieler steigt aufs Schiff, wie er es gelernt hat. Es fährt mit ihm an der Leiter vorbei bis ans Ende des Wassers, und von dort führt kein Schritt zurück.
- **Gedanke:** Nur ein Schritt von der Seite setzt das Schiff in Fahrt. Wer von oben darauf fällt, bleibt liegen: Der Frosch in deinem Rücken wirft dich genau unter die Leiter. Vorher gehört das Echo in die Mulde hinter ihm, denn von oben erreichst du die Platte nicht mehr.
- **Strafe:** Am Ende des Wassers sitzt du fest: Sackgasse. Ohne Echo auf der Platte ist der Faltboden oben Luft: Du fällst hindurch, harmlos, aber wieder unten. Ein Echo auf dem Schiff hält es nicht an: Wer darauf steigt, fährt mit beiden davon.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 190, tödliche Schritte 66, route_danger 2, Sackgassen 0.36, verlorene Tinte 0, Falle (`trap: m5,4`): unloesbar, Mechaniken: faltboden, frosch, leiter, pfuetze, platte, schiff
- **Lösung:** `L T1,3 L U U L L L L L`

### w03_10_03

```
##########
#######.E#
######..##
####H...##
####H#UU##
####H...##
#.S..U..##
#P#b~~~###
##########
```

- **Idee:** Füll das Wasser nicht: Der Faltboden hält das Schiff an, und dasselbe Echo trägt dich oben.
- **Irrweg:** Der Spieler füllt das Wasser hinter der Leiter, damit das Schiff unter ihr hält, wie es die Karte sagt. Oben fehlt ihm dann ein Echo: Platte und Stufe brauchen zwei, er hat noch eines.
- **Gedanke:** Der Faltboden über dem Wasser ist auch eine Schranke. Ein Echo auf der Platte faltet ihn auf, das Schiff hält unter der Leiter, und dieselbe Platte trägt oben die Brücke. So bleibt das zweite Echo für die Stufe.
- **Strafe:** Tinte im Wasser ist für immer gebunden: Sackgasse. Wer danach oben weitergeht, fällt durch den offenen Faltboden ins Wasser. Ohne Halt fährt das Schiff bis ans leere Ufer gegenüber.
- **Art:** knappheit
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 1128, tödliche Schritte 404, route_danger 1, Sackgassen 0.76, verlorene Tinte 0, Falle (`trap: 5,6`): unloesbar, Mechaniken: faltboden, leiter, pfuetze, platte, schiff
- **Lösung:** `T1,6 R U U R R T7,1 R R`

## w03_11 „Faltplan“ (normal)

Zustände 359 / 490 / 588 (Median 490), Sackgassen-Anteil Median 0.42.

### w03_11_01

```
#########
#S.^....#
#pp###.##
##.....E#
##L....##
###.....#
###).#..#
###.L####
###...###
#########
```

- **Idee:** Dein Echo reißt das Papier und fällt in die Schere: Hol es heraus, bevor sie zuschnappt, dann kommst du im ruhigen Takt hinunter.
- **Irrweg:** Der Spieler wirft sein Echo gleich durch das Papier vor sich, um den Schacht zur Schere zu öffnen. Es landet im Schnapp-Takt in der Schere und wird zerschnitten; ohne dieses Echo fehlt dir hinter dem Frosch die Stufe.
- **Gedanke:** Reiß zuerst das Papier unter dir auf, steig hinunter und schick ein Echo über den Frosch auf die andere Seite. Das zweite Echo fällt in die Schere, solange sie offen ist; hol es sofort zurück. Der Sog dreht den Takt, und du fällst in die offene Schere statt in die zuschnappende.
- **Strafe:** Ein zerschnittenes Echo ist verloren: Sackgasse. Wer im falschen Takt in die Schere fällt, stirbt.
- **Art:** zeit
- **Kennzahlen:** 9x10, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 359, tödliche Schritte 48, route_danger 3, Sackgassen 0.78, verlorene Tinte 45, Falle (`trap: 2,1`): unloesbar, Mechaniken: frosch, lichtfalle, papier, spikes
- **Lösung:** `R T1,1 L S1,2 T3,3 T2,1 S2,4 R R L T6,3 R R`

### w03_11_02

```
##########
#*.....E.#
#S...Q.WW#
##~#UU.P.#
####...###
###.#b~###
##########
```

- **Idee:** Zwei Platten, zwei Böden, ein Schiff: Das erste Echo opferst du dem Wasser, damit du überhaupt zum Schiff kommst.
- **Irrweg:** Der Spieler läuft los zum Schiff, wie es ihm der Weg anbietet, und tritt in das Wasser vor seinen Füßen.
- **Gedanke:** Das Wasser vor dir ist die einzige Lücke, die zählt: Füll sie mit deinem ersten Echo, es bleibt dort für immer. Dann trägt dich das Schiff hinüber zur ersten Platte. Ein Echo hält sie, damit der Boden unter dem Ausgang bleibt; das letzte Echo wirfst du von dort auf die zweite Platte.
- **Strafe:** Wer ins Wasser tritt, stirbt.
- **Art:** opfern
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 12, Minimallösungen 1, Zustände 490, tödliche Schritte 83, route_danger 2, Sackgassen 0.36, verlorene Tinte 0, Falle (`trap: m2,2`): tot, Mechaniken: faltboden, pfuetze, platte, schiff
- **Lösung:** `T2,1 R R R R R R T7,2 L T5,1 R L`

### w03_11_03

```
########
#E...###
#U...^.#
#.S##..#
#.)#..##
#..#P###
########
```

- **Idee:** Stell dich in den Bogen des Froschs: Dann bleibt dein Echo liegen und wird die Stufe zum Ausgang.
- **Irrweg:** Der Spieler steigt nach links hinunter, um an den Ausgang heranzukommen. Unten in der Grube führt kein Weg mehr hinauf.
- **Gedanke:** Der Frosch wirft dich über die Wand, und drüben hält ein Echo auf der Platte den Boden unter dem Ausgang. Zurück wirfst du dein letztes Echo vor den Frosch. Allein würde er es fortschleudern; stehst du selbst in seinem Bogen, bleibt es liegen, und du steigst darüber hinauf.
- **Strafe:** Wer in die Grube steigt, sitzt fest: Sackgasse.
- **Art:** stoeren
- **Kennzahlen:** 8x7, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 588, tödliche Schritte 82, route_danger 2, Sackgassen 0.42, verlorene Tinte 70, Falle (`trap: m1,3`): unloesbar, Mechaniken: faltboden, frosch, platte, spikes
- **Lösung:** `R L R T5,3 L T4,4 L S5,4 L T2,1 L L`

## w03_12 „Tausend Kraniche“ (boss)

Zustände 1112 / 1339 / 1194 / 498 / 1718 (Median 1194), Sackgassen-Anteil Median 0.79.

### w03_12_01

```
#########
#.....#.#
#.....UU#
###..#..#
#.EP.#S##
#.U#..#.#
##.##.#D#
#......P#
####..###
#########
```

- **Idee:** Die Platte unter deinen Füßen öffnet die Tür: Dein Echo fällt hindurch auf die zweite Platte und hält den Boden unter dem Ausgang.
- **Irrweg:** Der Spieler wirft sein Echo hinunter in den Schacht, um damit die untere Platte zu erreichen. Es fällt bis auf den Grund, und von dort kommt es nie auf die Platte.
- **Gedanke:** Faltboden und Tür hängen an derselben Platte. Leg dein Echo oben auf die Tür und steig hinüber zur Platte vor dem Ausgang. Sobald du darauf trittst, springt die Tür auf, das Echo fällt hindurch auf die zweite Platte und hält den Boden fest, wenn du weitergehst.
- **Strafe:** Ein Echo auf dem Grund ist verloren: Sackgasse.
- **Art:** nicht_zurueckholen
- **Kennzahlen:** 9x10, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 1112, tödliche Schritte 0, route_danger 0, Sackgassen 0.87, verlorene Tinte 0, Falle (`trap: 5,5`): unloesbar, Mechaniken: faltboden, platte
- **Lösung:** `T7,5 R T6,2 L L L L L`

### w03_12_02

```
##########
#.....E.##
##.##.U###
#.P.S.L..#
#.##b~##.#
######...#
#####..###
##########
```

- **Idee:** Die Fähre kostet dich einen Schritt: Ein Wurf, und du kommst im offenen Takt durch die Schere.
- **Irrweg:** Der Spieler geht nach rechts auf das Wasser zu, als läge die Fähre schon bereit.
- **Gedanke:** Tritt von der Seite auf das Schiff, dann fährt es dich hinüber, aber die Fahrt bringt dich im Schnapp-Takt vor die Schere. Wirf dein Echo davor in den Schacht, das dreht den Takt. Drüben hol es wieder; der Sog dreht den Takt ein zweites Mal, und du gehst offen zurück durch die Schere. Das letzte Echo gehört auf die Platte.
- **Strafe:** Wer ins Wasser tritt, stirbt, ebenso wer im Schnapp-Takt in die Schere geht.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 1339, tödliche Schritte 336, route_danger 4, Sackgassen 0.79, verlorene Tinte 98, Falle (`trap: m5,3`): tot, Mechaniken: faltboden, lichtfalle, pfuetze, platte, schiff
- **Lösung:** `L R T8,3 R R T5,2 S8,5 L L L T2,1 R R`

### w03_12_03

```
##########
#####....#
####.....#
#........#
#SL).##..#
####.L.)##
#......E.#
#...L#.###
#..###.###
#....#.###
##########
```

- **Idee:** Erst fliegt dein Echo, dann du: Zweimal trägt dich der Frosch, und unten wartet die Schere auf deinen Takt.
- **Irrweg:** Der Spieler wirft sein Echo in die Schere neben sich, um sie zu blockieren. Sie schnappt zu, und das Echo ist zerschnitten.
- **Gedanke:** Schick ein Echo über den Frosch: Es landet in seinem Bogen und zähmt ihn, sodass du ruhig auf ihn steigen kannst. Leg es oben zurecht und hol es wieder. Dann wirft dich der Frosch hinüber, und du fällst durch den Schacht im offenen Takt in die untere Schere.
- **Strafe:** Ein zerschnittenes Echo ist verloren: Sackgasse. Wer im Schnapp-Takt in eine Schere geht, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x11, par 2, ink 2, Länge 15, Minimallösungen 1, Zustände 1194, tödliche Schritte 134, route_danger 4, Sackgassen 0.75, verlorene Tinte 209, Falle (`trap: 2,4`): unloesbar, Mechaniken: frosch, lichtfalle
- **Lösung:** `T3,3 R R S6,3 T5,2 L R L S5,3 L R T6,5 T6,5 R R`

### w03_12_04

```
#########
#S...#..#
##.#....#
#..##ppp#
#..##..*#
#..##.#.#
#####.###
#....E.##
####pp###
####....#
#########
```

- **Idee:** Drei Echos sind deine Treppe, doch nach unten führt nur das Papier: Eines holst du zurück und reißt es damit auf.
- **Irrweg:** Der Spieler steigt gleich in die Grube vor sich. Ohne Treppe kommt er nicht mehr heraus.
- **Gedanke:** Füll die Grube mit allen drei Echos und steig darüber hinaus. Das oberste holst du zurück und wirfst es auf das Seidenpapier: Es reißt und bleibt darunter liegen. Stell dich darauf, hol es zurück, und du fällst durch zum Ausgang.
- **Strafe:** In der Grube sitzt du fest: Sackgasse.
- **Art:** knappheit
- **Kennzahlen:** 9x11, par 3, ink 3, Länge 12, Minimallösungen 1, Zustände 498, tödliche Schritte 0, route_danger 0, Sackgassen 0.82, verlorene Tinte 0, Falle (`trap: m2,1`): unloesbar, Mechaniken: papier
- **Lösung:** `T2,1 T2,1 T2,1 R R S2,3 R R T6,1 R S6,4 L`

### w03_12_05

```
##########
#....##..#
##...L...#
#..#...#E#
#P)##.U###
##.LS...##
####b~####
##########
```

- **Idee:** Alle vier Falten auf einmal: Ein Wurf dreht den Takt der Schere, die Fähre trägt dich, ein Echo hält den Boden, und der Frosch wirft dich über die Wand.
- **Irrweg:** Der Spieler wirft sein Echo vor sich in die Senke, um eine Stufe zu haben. Es fällt ins Wasser, und die Fähre fährt nicht mehr.
- **Gedanke:** Wirf zuerst ein Echo hinüber unter den Faltboden: Das dreht den Takt, und du trittst offen in die Schere. Von dort steigst du seitlich aufs Schiff, und es fährt dich hinüber. Das zweite Echo legst du aufs Schiff, es ist deine Stufe nach oben; das erste holst du zurück und wirfst es weit nach links auf die Platte. Jetzt ist der Boden fest, und der Frosch wirft dich über die Wand zurück auf deine Stufe.
- **Strafe:** Mit einem Echo im Wasser sitzt du fest: Sackgasse. Wer im Schnapp-Takt in die Schere geht, stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 1718, tödliche Schritte 434, route_danger 3, Sackgassen 0.50, verlorene Tinte 145, Falle (`trap: 5,3`): unloesbar, Mechaniken: faltboden, frosch, lichtfalle, pfuetze, platte, schiff
- **Lösung:** `T6,4 L R R T5,2 L S6,5 L L T1,3 L R R R`

## w03_13 „Verkehrt gefaltet“ (bonus)

Zustände 954 / 1019 / 948 (Median 954), Sackgassen-Anteil Median 0.80.

### w03_13_01

```
#########
#..E...##
###U...U#
#......S#
####P..##
#####U.##
##......#
#####.#.#
####..#.#
#########
```

- **Idee:** Hier ist die Platte der Schlüssel zum Loch: Steig in den offenen Boden und hol dein Echo zurück, dann schließt er sich unter dir.
- **Irrweg:** Der Spieler steigt links in den Schacht hinunter, um an die Platte zu kommen. Er fällt bis in den Gang am Grund, und von dort führt kein Weg mehr hinauf.
- **Gedanke:** Verkehrt gefaltet sind die Böden fest, solange die Platte frei ist. Ein Echo auf der Platte öffnet sie. Steig in das offene Feld unter dem Ausgang, und hol das Echo zurück: Der Boden faltet sich um dich herum zu und trägt dich hinauf.
- **Strafe:** Im Gang am Grund sitzt du fest: Sackgasse.
- **Art:** umdeutung
- **Kennzahlen:** 9x10, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 954, tödliche Schritte 0, route_danger 0, Sackgassen 0.80, verlorene Tinte 0, Falle (`trap: m6,3`): unloesbar, Mechaniken: falt_verkehrt, faltboden, platte
- **Lösung:** `T6,1 L L S6,6 L L T4,1 R T3,2 L S4,4 L R`

### w03_13_02

```
##########
##U.S...E#
#*.##..###
#..^.....#
##P...UU##
#.#b~~####
##########
```

- **Idee:** Ein Echo auf der Platte öffnet dir das Loch nach unten; hol es zurück, bevor du zur Fähre gehst, sonst fehlt drüben der Boden.
- **Irrweg:** Der Spieler wirft sein Echo gleich hinüber in die Senke, als Stufe für später. Es fällt ins Wasser und versperrt der Fähre den Weg.
- **Gedanke:** Ein Echo auf der Platte faltet den Boden neben dir weg: Jetzt kommst du hinunter. Hol es zurück, sobald du unten stehst; erst dann sind drüben die Böden wieder fest. Die Fähre bringt dich hinüber, und zwei Echos werden deine Treppe.
- **Strafe:** Mit dem Echo im Wasser fährt die Fähre nicht mehr: Sackgasse.
- **Art:** reihenfolge
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 1019, tödliche Schritte 312, route_danger 6, Sackgassen 0.73, verlorene Tinte 103, Falle (`trap: 5,1`): unloesbar, Mechaniken: falt_verkehrt, faltboden, pfuetze, platte, schiff, spikes
- **Lösung:** `L T2,2 L S2,4 R R T5,1 T5,1 L S5,3 T6,1 R R R`

### w03_13_03

```
##########
##..#.#^.#
#..L..LP.#
#)S#.##U##
####..#.E#
#.....##U#
#####....#
##########
```

- **Idee:** Zwei Echos fliegen voraus und bauen dir drüben die Landung; dann fliegst du, gehst im offenen Takt durch die Schere und trittst auf die Platte, die dir den Boden öffnet.
- **Irrweg:** Der Spieler wirft sein Echo in die Schere neben sich, um sie aufzuhalten. Sie schnappt zu, und das Echo ist zerschnitten.
- **Gedanke:** Wirf beide Echos auf den Frosch: Er trägt sie hinüber, und sie stapeln sich zur Landung. Flieg hinterher, steig hinauf und hol das obere Echo zurück; der Sog bringt dich im offenen Takt durch die Schere. Verkehrt gefaltet öffnet die Platte den Boden unter dir, und du fällst zum Ausgang.
- **Strafe:** Mit einem Echo zu wenig fehlt dir drüben die Landung: Sackgasse. Wer im Schnapp-Takt in die Schere geht, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 948, tödliche Schritte 11, route_danger 3, Sackgassen 0.97, verlorene Tinte 8, Falle (`trap: 3,2`): unloesbar, Mechaniken: falt_verkehrt, faltboden, frosch, lichtfalle, platte, spikes
- **Lösung:** `T1,2 T1,2 L R S4,4 R R R`
