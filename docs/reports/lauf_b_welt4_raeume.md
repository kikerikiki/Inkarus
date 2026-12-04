# Lauf B: Anhang, alle Räume von Welt 4

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w04_01 „Ein Strich“ (normal)

Zustände 43 / 140 / 156 (Median 140), Sackgassen-Anteil Median 0.54.

### w04_01_01 (Lehrraum)

```
#########
#S.....E#
###e...##
####...##
#####..##
#########
```

- **Idee:** Ein Echo auf dem Pinselpunkt zieht die ganze Brücke.
- **Irrweg:** Der Spieler stellt das Echo als Stufe in die Grube, wie er es kennt. Die Wand drüben ist drei Zellen hoch, eine Stufe reicht nicht.
- **Gedanke:** Das Echo gehört nicht in die Grube, sondern auf den Punkt am Rand. Von dort zieht es den Strich bis an die Wand gegenüber.
- **Strafe:** Keine: Aus der Grube führt die Treppe zurück, und das Echo holt man wieder. Der erste Strich soll nichts kosten.
- **Art:** umdeutung
- **Kennzahlen:** 9x6, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 43, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: pinsel
- **Lösung:** `R T3,1 R R R R R`

### w04_01_02

```
##########
#..S....E#
##eB....##
#####...##
#####...##
#####...##
#####...##
#####~~~##
##########
```

- **Idee:** Der Strich endet vor dem Block: Erst muss er ins Wasser, und schieben kannst du nur von hinten.
- **Irrweg:** Der Spieler springt vom Block nach vorn zum Wasser hinunter. Von dort lässt sich der Block nur auf den Pinselpunkt schieben, und dort liegt er für immer. Oder er wirft zuerst auf den Punkt: Der Strich endet vor dem Block, kein einziges Feld weit.
- **Gedanke:** Der Block ist das Hindernis des Strichs. Steig hinter ihm ab, schieb ihn ins Wasser, geh zurück aufs Ufer und wirf erst dann: Jetzt reicht der Strich bis hinüber.
- **Strafe:** Der Block auf dem Pinselpunkt ist nicht mehr wegzubekommen: Sackgasse. Wer vorn weitergeht, stürzt in die Schlucht und ertrinkt.
- **Art:** richtung
- **Kennzahlen:** 10x9, par 1, ink 1, Länge 14, Minimallösungen 1, Zustände 140, tödliche Schritte 34, route_danger 1, Sackgassen 0.54, verlorene Tinte 0, Falle (`trap: m4,1`): unloesbar, Mechaniken: block, pfuetze, pinsel
- **Lösung:** `L R R L L L T2,1 R R R R R R R`

### w04_01_03

```
##########
#..*....##
##SB....P#
####e..D##
#####~~.E#
##########
```

- **Idee:** Der Strich als Deckel: Er hält den Block über dem Schacht, bis er auf der Platte liegt.
- **Irrweg:** Der Spieler schiebt den Block gleich los, zur Platte hin. Er fällt in das Loch mit dem Pinselpunkt und verstopft es.
- **Gedanke:** Erst der Strich, dann der Block. Wirf über den Block hinweg auf den Punkt: Echo und Strich schließen Loch und Schacht, der Block rollt darüber auf die Platte, und die Falltür unter dir geht auf.
- **Strafe:** Der Block im Pinselloch ist verloren, die Platte bleibt leer: Sackgasse. Wer selbst in den offenen Schacht tritt, fällt ins Wasser.
- **Art:** reihenfolge
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 156, tödliche Schritte 37, route_danger 1, Sackgassen 0.70, verlorene Tinte 0, Falle (`trap: m3,2`): unloesbar, Mechaniken: block, pfuetze, pinsel, platte
- **Lösung:** `T4,1 R R R R R R`

## w04_02 „Nach oben“ (normal)

Zustände 50 / 137 / 142 (Median 137), Sackgassen-Anteil Median 0.32.

### w04_02_01 (Lehrraum)

```
########
#E...###
####.###
####.###
####.###
##...###
#S..n###
########
```

- **Idee:** Ein Echo auf dem Pinselpunkt, eine Leiter bis unter die Decke.
- **Irrweg:** Der Spieler wirft das Echo an den Fuß des Schachts, als Stufe wie immer. Eine Stufe hebt ihn eine Zelle, der Schacht ist vier Zellen hoch.
- **Gedanke:** Wirf auf den Punkt: Das Echo zieht einen Strich nach oben, und der ist eine Leiter. Steig aufs Echo und kletter hinauf.
- **Strafe:** Keine: Das Echo kommt zurück, und der Punkt liegt offen da. Der erste Strich nach oben soll nichts kosten.
- **Art:** umdeutung
- **Kennzahlen:** 8x8, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 50, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: pinsel_hoch
- **Lösung:** `R R T4,4 R U U U L L L`

### w04_02_02

```
#########
##S...###
###.#####
##..##.E#
###....##
###n#e..#
#...#~###
#########
```

- **Idee:** Ein Echo für zwei Striche: erst die Leiter hinunter, dann die Stufe drüben.
- **Irrweg:** Der Spieler springt in den Schacht, unten liegt ja der Pinselpunkt. Aus der Grube kommt er nicht mehr heraus: Ein Echo auf dem Punkt über seinem Kopf versperrt den Schacht, statt ihn zu tragen.
- **Gedanke:** Wirf von oben auf den Punkt: Die Leiter trägt dich sicher hinunter. Unten holst du das Echo zurück und ziehst mit ihm den Strich nach rechts. Der Strich hebt den Boden, und die letzte Stufe zum Ausgang reicht.
- **Strafe:** Wer in den Schacht springt, sitzt in der Grube fest: Sackgasse.
- **Art:** knappheit
- **Kennzahlen:** 9x8, par 1, ink 1, Länge 11, Minimallösungen 1, Zustände 137, tödliche Schritte 20, route_danger 2, Sackgassen 0.56, verlorene Tinte 0, Falle (`trap: m3,1`): unloesbar, Mechaniken: pfuetze, pinsel, pinsel_hoch
- **Lösung:** `T3,1 R D D D R S3,5 T5,4 R R R`

### w04_02_03

```
########
#*..####
#.S..###
###.B.##
#EDn#..#
###.#..#
###.#P##
########
```

- **Idee:** Die Leiter hält dich auf Höhe des Blocks. Danach wird sie zur Stufe im Schacht.
- **Irrweg:** Der Spieler läuft zum Schacht und springt hinunter, um die Tür von unten zu erreichen. Unten ist die Tür zu, und den Block oben erreicht er nicht mehr.
- **Gedanke:** Erst die Leiter: Wirf auf den Punkt, steig hinunter bis zum Block und schieb ihn auf die Platte. Dann hol das Echo zurück und wirf es in den Schacht: Unten ist es die Stufe zur offenen Tür.
- **Strafe:** Im Schacht ohne geschobenen Block bleibt die Tür zu: Sackgasse.
- **Art:** reihenfolge
- **Kennzahlen:** 8x8, par 1, ink 1, Länge 9, Minimallösungen 1, Zustände 142, tödliche Schritte 0, route_danger 0, Sackgassen 0.32, verlorene Tinte 0, Falle (`trap: m3,2`): unloesbar, Mechaniken: block, pinsel_hoch, platte
- **Lösung:** `T3,1 R D R S3,4 T3,5 L L L`

## w04_03 „Wegwischen“ (normal)

Zustände 367 / 504 / 370 (Median 370), Sackgassen-Anteil Median 0.48.

### w04_03_01 (Lehrraum)

```
#########
#.....###
#Se....##
##....E##
##....###
##...####
#..#.####
##.#....#
##..##~~#
#########
```

- **Idee:** Hol das Echo unter deinen Füßen zurück: Du fällst mit allem, was auf dem Strich liegt.
- **Irrweg:** Der Spieler zieht den Strich und läuft auf ihm nach rechts. Der Ausgang liegt unter dem Strich, und wer dort das Pinsel-Echo zurückholt, fällt in den Schacht, wo die Stufe fehlt. Wer gleich ohne Strich losgeht, fällt links in die Grube.
- **Gedanke:** Leg das zweite Echo auf den Strich über den Schacht und hol erst dann das Pinsel-Echo zurück. Strich weg: Echo und du fallen zusammen, unten ist das Echo deine Stufe.
- **Strafe:** Aus der linken Grube und aus dem Schacht ohne Stufe führt kein Weg zum Ausgang: Sackgasse.
- **Art:** stuetze
- **Kennzahlen:** 9x10, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 367, tödliche Schritte 56, route_danger 0, Sackgassen 0.80, verlorene Tinte 0, Falle (`trap: m2,2`): unloesbar, Mechaniken: pfuetze, pinsel
- **Lösung:** `T2,1 R R T4,1 S2,2 T4,3 R R R`

### w04_03_02

```
#########
##.######
#E.######
##.######
##......#
#....Sw##
#.n..#*##
###~~#.##
#########
```

- **Idee:** Du stehst deinem eigenen Strich im Weg: Wisch ihn weg und zieh ihn neu, wenn du woanders stehst.
- **Irrweg:** Der Spieler wirft auf den Punkt neben sich und läuft auf die Brücke nach links los. Der Strich ist an ihm selbst geendet, kein Feld weit: Er tritt ins Wasser. Fehler mitten im Raum: nach T6,4 tötet L.
- **Gedanke:** Erst die Leiter links, damit du hinüber und oben am Rand stehen kannst. Von dort holst du das Echo zurück und wirfst es neu: Jetzt steht dir nichts im Weg, der Strich reicht bis an die Leiter.
- **Strafe:** Tod im Wasser. Wer rechts in die Grube springt, kommt nicht mehr heraus.
- **Art:** stoeren
- **Kennzahlen:** 9x9, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 504, tödliche Schritte 98, route_danger 3, Sackgassen 0.48, verlorene Tinte 0, Falle (`trap: m6,5`): unloesbar, Mechaniken: pfuetze, pinsel, pinsel_hoch
- **Lösung:** `T6,4 T2,5 R R S6,5 T6,4 L L L L L U L`

### w04_03_03

```
##########
#...S....#
#..###...#
######e..#
###.E...##
#####~~~##
##########
```

- **Idee:** Ein kurzer Strich lässt ein Fenster: Stell erst ein Echo in seine Bahn.
- **Irrweg:** Der Spieler wirft durch die Lücke rechts hinunter, um den Teich zu füllen, wie gewohnt. Das Echo landet ganz rechts, wo niemand es braucht, und ist für immer gebunden. Wer den Strich ganz zieht, deckelt den Gang und sieht von oben nicht mehr hinunter.
- **Gedanke:** Wirf zuerst ein Echo ans Ende der Bahn: Der Strich endet davor und lässt rechts ein Fenster. Über den kurzen Strich gehst du hinüber, steigst durchs Fenster ab und füllst von unten genau die zwei Zellen vor dem Ausgang.
- **Strafe:** Das falsche Wasser ist für immer gefüllt: Sackgasse. Wer unten ins Wasser tritt, ertrinkt.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 370, tödliche Schritte 85, route_danger 4, Sackgassen 0.21, verlorene Tinte 0, Falle (`trap: 7,1`): unloesbar, Mechaniken: pfuetze, pinsel
- **Lösung:** `R T8,1 T6,1 R R R S8,3 T6,4 L L S6,3 T5,4 L L`

## w04_04 „Frische Tusche“ (normal)

Zustände 83 / 434 / 426 (Median 426), Sackgassen-Anteil Median 0.23.

### w04_04_01 (Lehrraum)

```
##########
#####....#
#.......E#
#......###
#......###
#*..######
#.S.######
##########
```

- **Idee:** Frische Tusche trägt nicht: Wirf, warte zwei Aktionen, dann steig.
- **Irrweg:** Der Spieler wirft das Echo an die Wand und will sofort hinauf. Nasse Tinte trägt nicht: Er schiebt nur gegen das Echo.
- **Gedanke:** Geh einen Schritt weg und wieder zurück: Nach zwei Aktionen ist das Echo trocken und eine Stufe. Oben dasselbe noch einmal, mit dem zurückgeholten Echo.
- **Strafe:** Keine: Die Wand hält das nasse Echo fest. Wer wartet, kommt hinauf.
- **Art:** stuetze
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 13, Minimallösungen 1, Zustände 83, tödliche Schritte 0, route_danger 0, Sackgassen 0.13, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: nass
- **Lösung:** `T3,4 L R R R S3,6 R T6,2 L R R R R`

### w04_04_02

```
##########
##..E.####
#..###..##
#.S...####
#~###..###
##########
```

- **Idee:** Zwei nasse Echos übereinander: Schieb das untere ins Wasser, das obere fällt nach und wird deine Stufe.
- **Irrweg:** Der Spieler wirft ein Echo ins Wasser und baut dann mit dem zweiten die Stufe. Am Wasser ist kein Platz zum Warten: Jeder Schritt gegen das nasse Echo schiebt es weg, der andere führt ins Wasser.
- **Gedanke:** Wirf beide Echos auf denselben Fleck, solange du noch Platz hast. Schieb den Stapel an: Das untere fällt nass ins Wasser und füllt es, das obere fällt auf den Boden und trocknet, während du davor stehst.
- **Strafe:** Wer ins Wasser tritt, ertrinkt. Ein einzelnes Echo im Wasser lässt dich am Ufer ohne Platz zum Warten zurück: Sackgasse.
- **Art:** opfern
- **Kennzahlen:** 10x6, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 434, tödliche Schritte 46, route_danger 1, Sackgassen 0.23, verlorene Tinte 0, Falle (`trap: 1,3`): unloesbar, Mechaniken: nass, pfuetze
- **Lösung:** `R T2,1 T2,1 L L R R R`

### w04_04_03 (Lehrraum)

```
#########
#.......#
#.e....S#
#.#....##
#E#..####
###~~####
#########
```

- **Idee:** Der Strich kommt erst beim Trocknen: zwei Aktionen ohne Brücke.
- **Irrweg:** Der Spieler wirft auf den Pinselpunkt und läuft sofort über die Lücke los. Frische Tusche zeichnet nicht: Er fällt ins Wasser. Fehler mitten im Raum: nach L T5,1 R L L T2,2 tötet L. Wer die Lücke gleich mit einem Echo füllen will, wirft es ins Wasser und hat keins mehr für die Stufe.
- **Gedanke:** Erst die Stufe aus dem Graben, dann der Strich. Wirf auf den Punkt, geh einen Schritt weg und wieder zurück. Wo du dann stehst, endet der Strich, und er reicht genau bis zu dir.
- **Strafe:** Tod im Wasser. Ein Echo im Wasser ist für immer gebunden: Sackgasse.
- **Art:** zeit
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 426, tödliche Schritte 136, route_danger 2, Sackgassen 0.31, verlorene Tinte 0, Falle (`trap: 4,2`): unloesbar, Mechaniken: nass, pfuetze, pinsel
- **Lösung:** `L T5,1 R L L T2,2 R L L L L L`

## w04_05 „Papierlaterne“ (normal)

Zustände 282 / 468 / 58 (Median 282), Sackgassen-Anteil Median 0.52.

### w04_05_01 (Lehrraum)

```
#######
##E.l##
####..#
##*S..#
##.####
#..####
##..###
#######
```

- **Idee:** Unter der Laterne ist frische Tusche sofort trocken: Dort brauchst du nicht zu warten.
- **Irrweg:** Der Spieler wirft die Stufe an die Kante und will warten wie gewohnt. Neben der Wand ist kein Platz dafür: Jeder Schritt schiebt das nasse Echo weg oder führt in die Grube.
- **Gedanke:** Wirf ins Licht der Laterne: Das Echo ist im selben Augenblick trocken, und du steigst sofort hinauf.
- **Strafe:** Wer nach links geht, fällt in die Grube. Mit einem Echo allein kommt er nicht mehr heraus.
- **Art:** umdeutung
- **Kennzahlen:** 7x8, par 1, ink 2, Länge 6, Minimallösungen 1, Zustände 282, tödliche Schritte 0, route_danger 0, Sackgassen 0.47, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: lampe, nass
- **Lösung:** `R R T4,1 L L L`

### w04_05_02

```
#########
##..l...#
###..##.#
#S...##E#
##.#.####
##.######
##..#####
#########
```

- **Idee:** Erst der Steg über die Grube, dann die Treppe im Licht: Neben der Treppe ist kein Platz zum Warten.
- **Irrweg:** Der Spieler wirft ein Echo in die Grube und steigt hinein. Die Grube ist drei Zellen tief: Mit einem Echo darin liegt der Rand drüben noch zwei Zellen über ihm, und er kommt nicht mehr heraus. Fehler nach dem ersten Wurf: nach T2,3 ist R unlösbar. Wer gleich ohne Echo nach rechts läuft, fällt ganz hinein.
- **Gedanke:** Zwei Echos machen die Grube flach, und du gehst hinüber. Das untere bleibt für immer dort, an das obere kommst du vom Rand drüben noch heran. Drüben wirfst du dein drittes Echo in den Lichtkegel, holst das obere aus der Grube zurück und setzt es obendrauf. Beide sind sofort trocken, sonst stündest du ohne Platz zum Warten davor.
- **Strafe:** In der Grube sitzt du fest: Sackgasse.
- **Art:** knappheit
- **Kennzahlen:** 9x8, par 3, ink 3, Länge 11, Minimallösungen 1, Zustände 468, tödliche Schritte 0, route_danger 0, Sackgassen 0.59, verlorene Tinte 0, Falle (`trap: m2,3`): unloesbar, Mechaniken: lampe, nass
- **Lösung:** `T2,3 T2,3 R R T4,1 S2,5 T4,1 R R R R`

### w04_05_03

```
##########
#E...l####
##.#.....#
#..##e..S#
#.###~~~##
##########
```

- **Idee:** Am Rand ist kein Platz zum Warten: Nur der Pinselpunkt im Licht zieht den Strich sofort.
- **Irrweg:** Der Spieler wirft das Echo als Stufe ins Wasser vor sich, wie gewohnt. Es füllt eine Zelle von dreien und ist für immer gebunden.
- **Gedanke:** Wirf auf den Pinselpunkt unter der Laterne: Er ist sofort trocken und zieht die Brücke bis zu dir. Drüben holst du das Echo zurück und wirfst es als Stufe an den Ausgang. Über das nasse Echo kannst du hinweggehen.
- **Strafe:** Gebundene Tinte im Wasser: Sackgasse. Wer vom Rand ins Wasser tritt, ertrinkt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 58, tödliche Schritte 17, route_danger 2, Sackgassen 0.52, verlorene Tinte 0, Falle (`trap: 6,2`): unloesbar, Mechaniken: lampe, nass, pfuetze, pinsel
- **Lösung:** `T5,3 L L L L S5,3 L T2,1 L L`

## w04_06 „Koi“ (normal)

Zustände 178 / 80 / 480 (Median 178), Sackgassen-Anteil Median 0.38.

### w04_06_01 (Lehrraum)

```
##########
#S..######
###.######
#.......E#
#.......##
#.......##
####~C~###
##########
```

- **Idee:** Der Koi trägt dich über den Teich: Steig auf, wenn er am Ufer liegt oder gerade ankommt.
- **Irrweg:** Der Spieler läuft einfach los, auch wenn der Koi am anderen Ende des Teichs ist, oder wirft sein Echo ins Wasser, um eine Stufe zu bauen. Drei Zellen Wasser füllt ein Echo nicht.
- **Gedanke:** Der Koi schwimmt hin und her. Am Ufer ist Platz: Geh hin und her, bis er da ist, und tritt auf ihn. Wer mit ihm geht, bleibt oben. Drüben steigst du ab und baust die Stufe wie immer.
- **Strafe:** Tod im Wasser. Der Takt steht nie gegen dich: Vom Ufer aus kommst du in jedem Takt auf den Koi.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 178, tödliche Schritte 43, route_danger 2, Sackgassen 0.38, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: koi, pfuetze
- **Lösung:** `R R R R T7,4 R R`

### w04_06_02

```
##########
#####...##
#####...E#
#..*#...##
#PS.D...##
###C~~####
##########
```

- **Idee:** Der Koi schwimmt unter der Tür durch, du nicht: Dein Echo hält sie auf, und du holst es zurück, während du in der Tür steckst.
- **Irrweg:** Der Spieler steigt auf den Koi, der gerade am Ufer liegt, und fährt los. Die Tür über dem Wasser ist zu: Der Koi schwimmt darunter durch, Inky wird abgestreift. Oder er legt das Echo auf die Platte und holt es zu früh zurück, eine Zelle vor der Tür.
- **Gedanke:** Erst das Echo auf die Platte, dann aufsteigen. Eine Tür schließt nie auf etwas: In der Türzelle kannst du das Echo gefahrlos zurückholen, und drüben ist es deine Stufe. Danach ist die Tür hinter dir zu: am Ende absteigen, bevor der Koi umkehrt.
- **Strafe:** Tod im Wasser an der geschlossenen Tür, beim ersten Zug, beim zu frühen Zurückholen und bei der Rückfahrt.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 80, tödliche Schritte 22, route_danger 5, Sackgassen 0.34, verlorene Tinte 0, Falle (`trap: m3,4`): tot, Mechaniken: koi, pfuetze, platte
- **Lösung:** `L R T1,3 R R S1,4 R T7,2 R R`

### w04_06_03

```
#########
#.E..####
####..###
#S.....##
##..#..##
##..#####
##~C#####
#########
```

- **Idee:** Wirf das Echo auf den Koi: Er trägt es unter die Kante, und dort ist es deine Stufe.
- **Irrweg:** Der Spieler lässt sich vom Sims auf den Koi fallen, wie er es in diesem Level gelernt hat. Der Koi allein trägt ihn nicht hoch genug: Die Kante ist eine Stufe zu hoch, und zurück auf den Sims sind es zwei Zellen. Schon der erste Schritt nach rechts ist unlösbar. Wer das Echo ins Becken wirft, während der Koi auf der anderen Seite ist, füllt das Wasser, und der Koi bleibt am falschen Platz.
- **Gedanke:** Die Stufe muss auf dem Koi stehen, nicht im Wasser und nicht du selbst. Wirf das Echo auf den Koi, solange er unter der Lücke liegt, und tritt vom Sims hinunter aufs Echo: Der Koi trägt euch beide unter die Kante, und von dort steigst du hinauf. Oben holst du es zurück und baust aus beiden Echos die Treppe zum Ausgang.
- **Strafe:** Auf dem Koi allein sitzt du fest: Sackgasse. Gefülltes Wasser ist für immer gefüllt: Sackgasse.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 480, tödliche Schritte 0, route_danger 0, Sackgassen 0.62, verlorene Tinte 0, Falle (`trap: m2,3`): unloesbar, Mechaniken: koi, pfuetze
- **Lösung:** `T3,3 R R T5,2 S3,5 R T4,1 L L L`

## w04_07 „Gezeiten“ (normal)

Zustände 223 / 2385 / 1017 (Median 1017), Sackgassen-Anteil Median 0.53.

### w04_07_01

```
##########
########.E
########.#
#######..#
#S......n#
###~~~~C##
##########
```

- **Idee:** Ein Echo füllt keinen Teich, und vom Ufer reicht kein Wurf bis zum Pinselpunkt: Lauf auf dem Koi mit und wirf von seinem Rücken.
- **Irrweg:** Der Spieler macht, was die Welt ihm bisher beigebracht hat, und wirft sein Echo in den Teich, um sich eine Brücke zu bauen. Ein gefülltes Feld reicht nicht hinüber, und die einzige Tinte liegt im Wasser.
- **Gedanke:** Der Koi ist die Brücke. Steig auf, wenn er am Ufer ist, und geh auf seinem Rücken mit. Am anderen Ende bist du nah genug am Pinselpunkt: Wirf von dort, das Echo zeichnet die Leiter nach oben, und vom Koi kletterst du hinauf.
- **Strafe:** Die Tinte im Teich ist verloren: Sackgasse am Ufer. Wer neben den Koi tritt, ertrinkt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 11, Minimallösungen 1, Zustände 223, tödliche Schritte 107, route_danger 5, Sackgassen 0.53, verlorene Tinte 0, Falle (`trap: 4,4`): unloesbar, Mechaniken: koi, pfuetze, pinsel_hoch
- **Lösung:** `R L R R R R R T8,3 R U R`

### w04_07_02

```
##########
#.S.######
#.#.######
##*.######
##..##...#
##..#..#E#
##e....X##
###...####
###~~C~~##
##########
```

- **Idee:** Dein Echo fährt auf dem Koi gegen die Wand: Sie streift es ab, und es füllt den Teich dort, wo du die nächste Stufe brauchst.
- **Irrweg:** Der Spieler läuft los und springt den Schacht hinunter, um nach unten zu kommen. Unten ist kein Boden, nur der Teich.
- **Gedanke:** Der Pinselpunkt am Fuß des Schachts zieht dir einen Boden über den Teich. Wirf zuerst auf ihn, dann ein zweites Echo in den Schacht, und spring hinterher. Holst du den Strich zurück, fällt dein Echo auf den Koi und du mit. Der Koi fährt es gegen die Wand, die Wand streift es ab, und es füllt das Wasser. Mit der zurückgeholten Tinte baust du die Stufe zum Ausgang.
- **Strafe:** Tod im Teich.
- **Art:** opfern
- **Kennzahlen:** 10x10, par 2, ink 3, Länge 11, Minimallösungen 1, Zustände 2385, tödliche Schritte 736, route_danger 3, Sackgassen 0.67, verlorene Tinte 0, Falle (`trap: m3,1`): tot, Mechaniken: geheim, koi, pfuetze, pinsel
- **Lösung:** `L T2,3 R T3,1 R S2,6 R T6,5 R R R`

### w04_07_03

```
##########
#######.S#
E.#####.##
#..####.##
##.......#
##.#.#..##
##.#~C~w##
##########
```

- **Idee:** Der Strich ist dein Boden über dem Teich und hält den Koi im Takt: Hol ihn zurück, wenn der Koi unter dir ist, dann fällst du auf seinen Rücken.
- **Irrweg:** Der Spieler springt den Schacht hinunter, um nachzusehen, und landet selbst auf dem Pinselpunkt. Ohne Strich gibt es dort unten keinen Halt, und hinauf kommt er nicht mehr.
- **Gedanke:** Wirf zuerst von oben auf den Pinselpunkt. Der Strich endet vor dem Koi und lässt ihm nur die linke Hälfte des Teichs. Unten legst du ein Echo als Stufe in den linken Schacht. Dann stellst du dich auf den Strich und holst die Tinte zurück: Der Koi ist gerade unter dir, trägt dich zur Wand, und mit dem zweiten Echo steigst du hinauf.
- **Strafe:** Sackgasse unten am Teich, oder Tod im Wasser, wenn du den Strich zur falschen Zeit zurückholst.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 1017, tödliche Schritte 354, route_danger 4, Sackgassen 0.53, verlorene Tinte 0, Falle (`trap: m7,1`): unloesbar, Mechaniken: koi, pfuetze, pinsel
- **Lösung:** `T7,1 L L L T2,4 R S7,6 L L L T2,3 L L L`

## w04_08 „Bambus“ (normal)

Zustände 147 / 531 / 871 (Median 531), Sackgassen-Anteil Median 0.51.

### w04_08_01 (Lehrraum)

```
##########
#E.......#
####.....#
####...*.#
####Y...S#
##########
```

- **Idee:** Neben dir wacht der Bambus auf, unter dir hält er still: Steig ab, damit er wächst, und im richtigen Moment wieder auf.
- **Irrweg:** Der Spieler steigt auf den Spross und wartet, dass er ihn hochträgt. Solange er oben steht, schläft der Bambus.
- **Gedanke:** Der Bambus wächst nur, wenn keiner auf ihm steht. Stell dir ein Echo daneben, tritt hinüber und lass ihn wachsen. Dann steigst du wieder auf ihn und von dort auf den Sims.
- **Strafe:** Nichts passiert: Der Spross bleibt klein, bis du absteigst.
- **Art:** zeit
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 147, tödliche Schritte 0, route_danger 0, Sackgassen 0.51, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: bambus
- **Lösung:** `L L L R T5,2 L L L L L`

### w04_08_02

```
########
#E...###
##.#..##
##.....#
####..##
###.YS.#
########
```

- **Idee:** Der Bambus wächst nur, wenn keiner auf ihm steht: Bau dir daneben einen Turm aus Echos, warte drüben, bis er hoch genug ist, und nimm dir dann ein Echo aus dem Turm für die letzte Stufe.
- **Irrweg:** Der Spieler bleibt auf dem Bambus stehen und wirft seine Echos als Treppe nach links zum Ausgang. Der Bambus wächst nicht, solange er oben steht, und zwei Echos reichen nicht hinauf.
- **Gedanke:** Tritt auf den Spross und gleich wieder herunter, dann wacht er auf. Steig auf den ersten Wuchs, stapel zwei Echos rechts daneben und geh auf den Sims dahinter. Jetzt ist der Bambus frei und wächst. Zurück über deinen Turm auf seine Spitze, hol dir das obere Echo und wirf es als Stufe vor den Ausgang.
- **Strafe:** Sackgasse: Wer seine Tinte links verbaut, bevor der Bambus gewachsen ist, kommt nicht mehr hinauf.
- **Art:** umdeutung
- **Kennzahlen:** 8x7, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 531, tödliche Schritte 0, route_danger 0, Sackgassen 0.65, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: bambus
- **Lösung:** `L L R T5,2 T5,2 R R L L S5,4 L T2,1 L L`

### w04_08_03

```
#########
###...E##
##..#.###
#.....S.#
#..##.#.#
#.###.#.#
#.###Y#.#
#########
```

- **Idee:** Den Deckel brauchst du später: Erst trägt dein Echo dich über den Schacht, dann holst du es zurück, und der Bambus wächst darunter als Säule herauf.
- **Irrweg:** Der Spieler geht über den Schacht nach links, wo die Tinte liegt, die er braucht, und fällt hinein. Unten steht er auf dem Spross, und solange er dort steht, schläft der Bambus: Hinauf kommt er nicht mehr.
- **Gedanke:** Wirf dein Echo zuerst in den Schacht. Es liegt auf dem Spross wie ein Deckel, und du kannst darauf landen und hinausklettern. Links legst du eine Stufe. Dann holst du den Deckel zurück: Der Spross wacht auf und wächst bis an den Rand. Mit der zweiten Stufe steigst du hinauf, gehst über die Säule und bist am Ausgang.
- **Strafe:** Sackgasse am Grund des Schachts.
- **Art:** richtung
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 871, tödliche Schritte 0, route_danger 0, Sackgassen 0.47, verlorene Tinte 0, Falle (`trap: m5,3`): unloesbar, Mechaniken: bambus
- **Lösung:** `T5,1 L L T2,2 S5,5 L L T3,1 R R R R`

## w04_09 „Das Siegel“ (normal)

Zustände 47 / 94 / 475 (Median 94), Sackgassen-Anteil Median 0.24.

### w04_09_01 (Lehrraum)

```
##########
#.......E#
#.*....###
#S..z..###
##########
```

- **Idee:** Das Siegel stampft jede zweite Aktion. Zu Fuß kommst du im falschen Takt an: Ein Wurf dreht ihn.
- **Irrweg:** Der Spieler geht geradeaus auf das offene Siegel zu und hinein. Es stampft, bevor er auf der anderen Seite ist.
- **Gedanke:** Jeder Schritt im Gang ist eine Aktion, am Siegel kommst du immer offen an. Ein Wurf ist eine Aktion ohne Schritt: Wirf die Stufe für die Wand schon jetzt hinüber. Dann ist das Siegel zu, du steigst darauf, sinkst mit dem Öffnen hinein und gehst hinaus, bevor es wieder stampft.
- **Strafe:** Tod im Siegel.
- **Art:** zeit
- **Kennzahlen:** 10x5, par 1, ink 1, Länge 8, Minimallösungen 1, Zustände 47, tödliche Schritte 7, route_danger 1, Sackgassen 0.13, verlorene Tinte 11, Falle (`kein trap`): None, Mechaniken: presse
- **Lösung:** `R R T6,3 R R R R R`

### w04_09_02

```
##########
###..#####
#S..z...DE
######P###
##########
```

- **Idee:** Das Siegel zerstört das Echo, das man hindurchschieben will: Wirf über das offene Siegel hinweg und schieb drüben.
- **Irrweg:** Der Spieler stopft das Siegel mit seinem Echo oder schiebt es frisch hinein, damit er den Takt dreht und die Stufe gleich mitnimmt. Das Siegel stampft, und die einzige Tinte ist fort.
- **Gedanke:** Offen ist das Siegel kein Hindernis für einen Wurf: Wirf dein Echo über das Siegel auf die andere Seite. Der Wurf dreht zugleich den Takt. Dann steigst du auf das geschlossene Siegel, sinkst hinein, gehst hinaus und schiebst das frische Echo in die Grube auf die Platte. Wenn es trocknet, geht die Tür auf.
- **Strafe:** Das zerdrückte Echo ist verloren: Sackgasse vor der Tür. Wer offen ins Siegel geht, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x5, par 1, ink 1, Länge 9, Minimallösungen 1, Zustände 94, tödliche Schritte 8, route_danger 1, Sackgassen 0.24, verlorene Tinte 10, Falle (`trap: 4,2`): unloesbar, Mechaniken: nass, platte, presse
- **Lösung:** `R R T5,2 R R R R R R`

### w04_09_03

```
#########
######.E#
#####..##
####...##
#...#..##
##Sz..Y.#
#########
```

- **Idee:** Siegel und Bambus schlagen im selben Takt: Dein Echo dreht erst den Takt am Siegel und wird dann die Stufe neben dem wachsenden Bambus.
- **Irrweg:** Der Spieler läuft vom Start direkt ins offene Siegel, oder er stellt sein Echo als Stufe neben das Siegel und bleibt damit auf der falschen Seite stehen.
- **Gedanke:** Der Wurf hinter das Siegel dreht den Takt: Inky kommt am geschlossenen Siegel an und sinkt hindurch. Drüben holt er das Echo zurück, weckt den Bambus und braucht es zweimal als Stufe: erst neben dem Spross, dann oben auf dem Sims, damit er den gewachsenen Bambus noch erreicht.
- **Strafe:** Tod im Siegel. Wer das Echo auf der falschen Seite liegen lässt, kommt nicht mehr hinauf.
- **Art:** reihenfolge
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 475, tödliche Schritte 106, route_danger 2, Sackgassen 0.77, verlorene Tinte 125, Falle (`trap: m3,5`): tot, Mechaniken: bambus, presse
- **Lösung:** `T5,5 R R S5,5 R R T5,2 L L T5,2 R R R`

## w04_10 „Bildaufbau“ (normal)

Zustände 7317 / 1597 / 914 (Median 1597), Sackgassen-Anteil Median 0.50.

### w04_10_01

```
#########
E......H#
###e..#H#
###S.*.H#
###Y...H#
####....#
####....#
#########
```

- **Idee:** Solange du auf dem Spross stehst, schläft er: Zieh den Strich über deinen Kopf, bevor du gehst. Er ist Deckel und Brücke zugleich.
- **Irrweg:** Der Spieler springt vom Sockel und läuft zur Leiter. Hinter ihm wächst der Bambus durch die Lücke im oberen Boden bis in den Gang: Der Pinselpunkt ist überwachsen, der Weg oben versperrt.
- **Gedanke:** Dein eigenes Gewicht hält den Bambus klein. Wirf zuerst auf den Punkt über dir: Das Echo deckelt den Spross, sein Strich schließt die Lücke. Das zweite Echo ist der Hocker unter der kurzen Leiter.
- **Strafe:** Gewachsener Bambus bleibt für immer: Sackgasse, die man von unten sieht.
- **Art:** stuetze
- **Kennzahlen:** 9x8, par 2, ink 3, Länge 16, Minimallösungen 1, Zustände 7317, tödliche Schritte 0, route_danger 0, Sackgassen 0.50, verlorene Tinte 0, Falle (`trap: m4,3`): unloesbar, Mechaniken: bambus, leiter, pinsel
- **Lösung:** `T3,1 R R R T7,4 R U U U L L L L L L L`

### w04_10_02

```
##########
#S.#######
##.####.E#
#.......##
##..#.#.##
##e~C~#.##
##########
```

- **Idee:** Der Koi braucht freie Bahn, der Strich nimmt sie ihm: Mit dem Strich pendelt er im halben Teich und kommt im Takt unter die Lücke. Danach holst du dir die Tinte zurück.
- **Irrweg:** Der Spieler läuft gleich hinunter an den Teich, um den Koi zu beobachten, und hebt sich den Pinselpunkt für später auf. Unten fällt er neben dem Pinselpunkt in die Ecke und kommt nicht mehr hinauf.
- **Gedanke:** Wirf dein Echo vom Start aus auf den Pinselpunkt. Nass zeichnet es noch nicht; wenn es trocknet, liegt der Strich am linken Ufer, und der Koi pendelt nur noch zwischen den beiden Lücken. Stell die erste Stufe in die rechte Lücke, steig auf den Strich und hol das Echo zurück, wenn der Koi gerade darunter schwimmt: Dann stehst du auf ihm. In der mittleren Lücke ist er dann deine Stufe, wenn er im Takt unter ihr steht; mit dem zurückgeholten Echo baust du die rechte Stufe fertig.
- **Strafe:** Wer ohne Koi über eine Lücke geht, fällt ins Wasser. Wer den Strich zur falschen Zeit wegnimmt, auch.
- **Art:** zeit
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 1597, tödliche Schritte 613, route_danger 4, Sackgassen 0.46, verlorene Tinte 0, Falle (`trap: m2,1`): unloesbar, Mechaniken: koi, nass, pfuetze, pinsel
- **Lösung:** `T2,1 R R R T7,3 L S2,5 R R R T7,2 R R`

### w04_10_03

```
#########
###E.####
####.####
####.####
###..####
##..n####
#..#..###
#.#S....#
####....#
#####Y..#
#########
```

- **Idee:** Erst die Treppe aus Bambus, dann die Leiter aus Tusche: Für den Pinselpunkt holst du dir ein Echo von der Treppe zurück.
- **Irrweg:** Der Spieler weckt den Bambus und steigt auf, wie er es kennt, weicht dann aber vom Bambus nach rechts in den Graben aus, um Platz für den nächsten Wurf zu haben. Ohne ihn wächst der Bambus an seiner Echo-Stufe vorbei. Mitten im Raum: nach R R T4,6 L R ist R unlösbar.
- **Gedanke:** Steh auf dem Spross, wirf das Echo daneben und tritt hinüber: Jetzt wächst er. Steig zurück auf ihn, wirf das zweite Echo auf das erste und tritt wieder hinüber, bis du den Sims erreichst. Oben fehlt dir Tinte für den Pinselpunkt: Hol das obere Echo der Treppe zurück und wirf es auf den Punkt. Seine Leiter führt zum Ausgang.
- **Strafe:** Bambus, der ohne dich gewachsen ist, bleibt stehen: Sackgasse im Graben. Wer sein Echo in die linke Nische wirft, bekommt es nicht wieder.
- **Art:** reihenfolge
- **Kennzahlen:** 9x11, par 2, ink 2, Länge 14, Minimallösungen 1, Zustände 914, tödliche Schritte 0, route_danger 0, Sackgassen 0.60, verlorene Tinte 0, Falle (`trap: 1,6`): unloesbar, Mechaniken: bambus, pinsel_hoch
- **Lösung:** `R R T4,6 L R T4,6 L L S4,7 T4,3 R U U L`

## w04_11 „Leere“ (normal)

Zustände 529 / 564 / 733 (Median 564), Sackgassen-Anteil Median 0.58.

### w04_11_01

```
##########
#E.......#
##.......#
##.......#
###..*...#
#...S....#
###.######
###.######
###.######
###n######
##########
```

- **Idee:** Der Pinselpunkt liegt am Grund des Schachts: Wirf von oben. Wer zuerst hinunterspringt, steht selbst auf dem Punkt.
- **Irrweg:** Der Spieler sieht den Punkt im Schacht und springt hinunter, um ihn aus der Nähe zu treffen. Unten steht er selbst auf dem Pinselpunkt: Kein Echo findet mehr Platz, und der Schacht ist zu tief, um mit Echos hinauszuklettern. Schon der erste Schritt nach links ist unlösbar.
- **Gedanke:** Die Leiter wächst aus dem Punkt nach oben, also muss das Echo vor dir unten sein: Wirf es vom Rand in den Schacht und spring hinterher. Die Leiter endet eine Stufe unter dem Sims: Das zweite Echo wirfst du von der Leiter aus als letzte Stufe hinauf.
- **Strafe:** Gefangen am Grund des Schachts.
- **Art:** richtung
- **Kennzahlen:** 10x11, par 2, ink 2, Länge 7, Minimallösungen 1, Zustände 529, tödliche Schritte 0, route_danger 0, Sackgassen 0.10, verlorene Tinte 0, Falle (`trap: m3,5`): unloesbar, Mechaniken: pinsel_hoch
- **Lösung:** `T3,3 L U U T2,1 L L`

### w04_11_02

```
##########
###......#
###.#.w.S#
#El.#.#.##
##..#.#.##
##..#.####
#####~####
##########
```

- **Idee:** Im Schatten braucht die Tusche zwei Züge, unten im Schacht hast du die nicht: Nimm dir ein Echo mit hinunter und wirf es unter die Lampe.
- **Irrweg:** Der Spieler füllt die Spalte, geht über den Strich und lässt sich in den Schacht fallen. Unten hat er kein Echo mehr, und keins liegt in Reichweite: Fehler mitten im Raum, nach T6,1 T7,1 T7,1 L L L L ist L unlösbar. Wer gleich zu Beginn auf den Pinselpunkt zugeht, fällt in die Spalte und kommt nicht mehr heraus.
- **Gedanke:** Wirf zuerst auf den Pinselpunkt: Er trocknet im Schatten, während du die Spalte mit zwei Echos füllst, und zieht die Brücke über die Lücke. Über die nasse Tusche in der Spalte gehst du hinweg. Vom Pinsel-Echo aus holst du das obere Echo aus der Spalte zurück, bevor du springst. Unten am Schacht ist kein Platz zum Warten: Wirf es unter die Lampe, dort ist es sofort trocken, und du steigst zum Ausgang.
- **Strafe:** Ohne Echo am Grund des Schachts: Sackgasse. In der leeren Spalte ebenso. Ein Echo in der Lücke vor dem Pfeiler versinkt im Wasser.
- **Art:** knappheit
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 12, Minimallösungen 1, Zustände 564, tödliche Schritte 123, route_danger 0, Sackgassen 0.58, verlorene Tinte 0, Falle (`trap: m7,2`): unloesbar, Mechaniken: lampe, nass, pfuetze, pinsel
- **Lösung:** `T6,1 T7,1 T7,1 L L S7,3 L L L T2,3 L L`

### w04_11_03

```
#########
##S...###
###.#.###
###....##
###..#.E#
##...####
#...e.###
###Y..###
#########
```

- **Idee:** Ruhe vor dem Ende: Hier kann dich nichts töten. Der Pinselpunkt hält dein erstes Echo fest, und der Bambus wächst neben deiner Treppe mit.
- **Irrweg:** Der Spieler weckt den Bambus und geht dann ein Stück zur Seite, um in Ruhe zu überlegen. Der Bambus wächst ohne ihn weiter, über die Höhe der Echo-Treppe hinaus. Mitten im Raum: nach R L T4,5 ist L unlösbar.
- **Gedanke:** Lass dich auf den Spross fallen und tritt herunter: Jetzt wächst er. Wirf dein Echo auf den Pinselpunkt daneben, steig auf den Bambus, und wirf das zweite Echo oben auf das erste. Der Bambus trägt dich hoch, die Echo-Treppe führt dich weiter zum Sims.
- **Strafe:** Sackgasse unten neben dem ausgewachsenen Bambus. Wer ein Echo oben in den Schacht wirft, bekommt es nicht zurück.
- **Art:** stuetze
- **Kennzahlen:** 9x9, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 733, tödliche Schritte 0, route_danger 0, Sackgassen 0.69, verlorene Tinte 0, Falle (`trap: 5,1`): unloesbar, Mechaniken: bambus, pinsel
- **Lösung:** `R L T4,5 R T4,3 R R R R`

## w04_12 „Unter der Lampe“ (boss)

Zustände 979 / 2065 / 962 / 3984 / 1840 (Median 1840), Sackgassen-Anteil Median 0.60.

### w04_12_01

```
#########
###...###
#S..#####
##..#####
##..#####
##.n##.E#
##..#..##
###....##
##~~C~~##
#########
```

- **Idee:** Die Leiter aus Tusche ist dein Wartezimmer: Steig hinauf, bis der Koi unter dir ist, und lass sie los.
- **Irrweg:** Der Spieler springt vom Hocker auf den unteren Boden und läuft zum Teich. Der Koi ist woanders, der nächste Schritt geht ins Wasser.
- **Gedanke:** Unten kommst du nur im Takt auf den Koi. Zeichne die Leiter über dem Pinselpunkt, hol den Hocker zurück und steig hinauf. Wenn du die Leiter zurückholst, fällst du durch den Pinselpunkt genau auf den Koi. Vom Koi aus füllst du die Pfütze vor dem Ufer und setzt ein Echo darauf: Das ist die Stufe zum Ausgang.
- **Strafe:** Tod im Teich.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 9x10, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 979, tödliche Schritte 478, route_danger 3, Sackgassen 0.60, verlorene Tinte 0, Falle (`trap: m2,2`): umweg, Mechaniken: koi, pfuetze, pinsel_hoch
- **Lösung:** `T2,2 R T3,3 R S2,6 U S3,5 T6,7 T6,6 R R`

### w04_12_02

```
##########
#........#
#.....E..#
#...z#####
#....#####
#SB..#####
####Y#####
##########
```

- **Idee:** Die Presse ist die Decke für den Bambus: Er wächst bis knapp unter sie und keine Zelle höher. Die zweite Stufe baust du dir, indem du den Block unter deinem Echo wegschiebst.
- **Irrweg:** Der Spieler wirft sein erstes Echo vor die Mauer, als Stufe zum Bambus. Dort liegt es genau da, wo der Block hin muss.
- **Gedanke:** Leg ein Echo auf den Block und schieb den Block darunter weg: Jetzt hast du zwei Stufen, das Echo am Boden und den Block davor. Vom Block aus weckst du den Bambus mit einem Echo, das du auf seinen Spross wirfst und zurückholst. Er wächst, bis die Presse ihn aufhält. Stapel dir auf dem Block noch eine Stufe, lass sie trocknen und tritt in die Presse, wenn sie oben ist.
- **Strafe:** Sackgasse: Das Echo versperrt dem Block den Weg.
- **Art:** stuetze
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 16, Minimallösungen 1, Zustände 2065, tödliche Schritte 84, route_danger 0, Sackgassen 0.62, verlorene Tinte 48, Falle (`trap: 3,4`): unloesbar, Mechaniken: bambus, block, nass, presse
- **Lösung:** `T2,3 R L R R T4,4 S2,5 S4,5 R T3,2 T3,2 S3,3 L R R R`

### w04_12_03

```
#########
#SB.#####
###....E#
###..#.##
##...#.##
##.#.####
####...##
#########
```

- **Idee:** Ewig nass trägt nur, was bündig liegt: Füll den Schacht bis zum Rand, dann gehst du über deine Echos. Der Block ist die einzige Stufe, die es gibt.
- **Irrweg:** Der Spieler springt vom Block aus gleich nach rechts weiter, oder er wirft ein Echo als Stufe in den Schacht und will hinaufsteigen. Auf ein nasses Echo steigt man nicht; im leeren Schacht sitzt er fest.
- **Gedanke:** Schieb den Block vom Sims, dann landest du auf ihm in Höhe des Schachtrands. Drei Echos füllen den Schacht, bis das oberste bündig liegt: Darüber gehst du wie über Boden. Das oberste holst du zurück und wirfst es in den zweiten Schacht, er braucht nur eins.
- **Strafe:** Wer ohne volle Füllung in den Schacht tritt, sitzt unten fest.
- **Art:** knappheit
- **Kennzahlen:** 9x8, par 3, ink 3, Länge 11, Minimallösungen 1, Zustände 962, tödliche Schritte 0, route_danger 0, Sackgassen 0.91, verlorene Tinte 0, Falle (`trap: m4,3`): nein, Mechaniken: block, nass
- **Lösung:** `R R T4,2 T4,2 T4,2 R R S4,4 T6,2 R R`

### w04_12_04

```
#########
###l#####
E...#####
##..#..S#
#*.e..###
#~~#~C###
#########
```

- **Idee:** Die Lampe hängt über dem Pinselpunkt hinter dem Teich, nicht über deinem Weg: Nur dort wird eine Stufe trocken, und nur der Koi bringt dich hin.
- **Irrweg:** Der Spieler wirft sich gleich vom Sims aus eine Stufe vor die Wand unter dem Ausgang. Im Dunkeln bleibt sie nass, und auf ein nasses Echo steigt man nicht.
- **Gedanke:** Trocken wird nur, was unter der Lampe liegt. Reite den Koi hinüber, füll vom Koi aus die Pfütze und geh ans andere Ufer. Dein zweites Echo fällt unter der Lampe auf den Pinselpunkt, trocknet und ist die Stufe. Das dritte bleibt nass und liegt bündig vor der Wand: Darüber gehst du zum Ausgang.
- **Strafe:** Tod im Teich, wenn der Koi nicht unter dir ist.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 9x7, par 3, ink 4, Länge 11, Minimallösungen 1, Zustände 3984, tödliche Schritte 565, route_danger 2, Sackgassen 0.31, verlorene Tinte 0, Falle (`trap: m6,3`): nein, Mechaniken: koi, lampe, nass, pfuetze, pinsel
- **Lösung:** `L L T2,4 L L T3,2 R T2,2 L L L`

### w04_12_05

```
##########
#..l...###
#.E....H.#
#.#nU##H.#
#.S....H.#
###.#DD#.#
###P#^^###
##########
```

- **Idee:** Das letzte Stück: Dein Echo ist zuerst der Schirm über dem Fenster und am Ende der Boden darin. Dazwischen muss das Licht einmal hindurch.
- **Irrweg:** Der Spieler wirft sein Echo zuerst in die Mulde, damit er hinüberkommt. Im Licht trocknet es sofort, drückt die Platte, und die Falltüren vor der Leiter klappen auf.
- **Gedanke:** Erst schließt du das Fenster: Ein Echo auf dem Pinselpunkt unter der Lampe trocknet und wirft Schatten. Darunter bleibt das zweite Echo in der Mulde nass, trägt dich und drückt nichts, die Falltüren bleiben zu. Oben vor dem Faltboden holst du den Schirm zurück: Das Licht fällt durch, das Echo unten trocknet, drückt die Platte, und der Faltboden wird fest. Der letzte Wurf geht zurück ins Licht: Das Echo trocknet auf dem Pinselpunkt, und du gehst über den Faltboden und über dein Echo zum Ausgang.
- **Strafe:** Wer ohne Deckel in die Mulde läuft, sitzt fest. Wer das Licht zu früh hereinlässt, steht vor offenen Falltüren über den Dornen. Ohne Echo im Fenster fällst du oben zurück in die Mulde.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 15, Minimallösungen 2, Zustände 1840, tödliche Schritte 90, route_danger 0, Sackgassen 0.19, verlorene Tinte 108, Falle (`trap: m3,4`): unloesbar, Mechaniken: faltboden, lampe, leiter, nass, pinsel_hoch, platte, spikes
- **Lösung:** `T3,2 T3,4 R R R R R U L L S3,3 L T3,1 L L`

## w04_13 „Die leere Seite“ (bonus)

Zustände 82 / 838 / 899 (Median 838), Sackgassen-Anteil Median 0.78.

### w04_13_01

```
##########
#.......*#
#...PS...#
#####U##U#
#####.##E#
##########
```

- **Idee:** Hier ist die Falte umgekehrt: Solange die Platte frei ist, trägt der Boden. Geh zuerst hinüber, dann leg dein Echo auf die Platte, und der Boden vor dem Ausgang klappt weg.
- **Irrweg:** Der Spieler wirft das Echo gleich vom Start auf die Platte, wie er es von der Falte kennt. Der Boden unter ihm klappt weg, und er fällt in eine Grube, aus der er nicht mehr herauskommt.
- **Gedanke:** Die Platte öffnet hier, statt zu schließen. Geh einen Schritt nach rechts, weg vom Faltboden, und wirf dann dein Echo auf die Platte. Drüben ist der Boden über dem Ausgang jetzt offen: Geh hin und lass dich fallen.
- **Strafe:** Sackgasse in der Grube unter dem Start.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 4, Minimallösungen 1, Zustände 82, tödliche Schritte 0, route_danger 0, Sackgassen 0.11, verlorene Tinte 0, Falle (`trap: 4,1`): unloesbar, Mechaniken: falt_verkehrt, faltboden, platte
- **Lösung:** `R T4,1 R R`

### w04_13_02

```
##########
######..##
##E.###.S#
###.UP..##
###..##.##
#...Y...##
##########
```

- **Idee:** Die Platte öffnet ein Loch im Boden, und durch das Loch wächst der Bambus zu dir herauf. Wecken musst du ihn von oben.
- **Irrweg:** Der Spieler läuft vom Start nach links und fällt in den rechten Schacht, oder er steht auf der Platte und wartet, dass der Bambus von selbst kommt.
- **Gedanke:** Zuerst brauchst du einen Hocker im rechten Schacht, sonst kommst du nicht zur Platte. Auf der Platte klappt der Boden links weg. Leg ein Echo neben den Spross und eins auf seine Spitze, dann hol das obere zurück: Was die Spitze verlässt, weckt ihn, und er wächst dir durch das Loch entgegen.
- **Strafe:** Ohne Hocker sitzt du im Schacht fest.
- **Art:** stuetze
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 838, tödliche Schritte 0, route_danger 0, Sackgassen 0.78, verlorene Tinte 0, Falle (`trap: m7,2`): unloesbar, Mechaniken: bambus, falt_verkehrt, faltboden, platte
- **Lösung:** `T7,1 L L S7,5 L T3,3 T4,3 S4,4 L T3,2 L L`

### w04_13_03

```
##########
#...######
#E#..##.S#
###..UP.##
#####.#.##
###......#
##########
```

- **Idee:** Auf der Platte klappt der Boden vor dir weg: Füll das Loch mit zwei Echos und geh drüber. Danach baust du aus denselben Echos die Stufe zum Ausgang.
- **Irrweg:** Der Spieler geht vom Start nach links und fällt in den Schacht, ohne etwas darin. Unten kommt er nicht mehr hinauf.
- **Gedanke:** Wirf zuerst einen Hocker in den Schacht, dann steigst du von unten auf die Platte. Auf der Platte ist der Faltboden weg: Wirf ein Echo ins Loch, hol den Hocker zurück und wirf ihn hinterher. Über den Stapel gehst du nach links. Dort holst du die Echos wieder und baust dir die Stufe unter dem Ausgang. Gib dem letzten Echo Zeit zum Trocknen, nass trägt es dich nicht.
- **Strafe:** Sackgasse im Schacht.
- **Art:** knappheit
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 15, Minimallösungen 1, Zustände 899, tödliche Schritte 0, route_danger 0, Sackgassen 0.79, verlorene Tinte 0, Falle (`trap: m7,2`): unloesbar, Mechaniken: falt_verkehrt, faltboden, nass, platte
- **Lösung:** `T7,2 L L T5,3 S7,5 T5,3 L L S5,4 T3,1 S5,5 T5,4 L L L`
