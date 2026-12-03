# Lauf A: Anhang, die Pilot-Räume von Welt 3 (Origami)

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w03_01 „Der erste Knick“ (normal)

Zustände 273 / 126 / 47 (Median 126), Sackgassen-Anteil Median 0.28.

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
#####...E#
##....#~##
##PS.P####
####UU####
####^^####
##########
```

- **Idee:** Die Platte liegt auf dem Faltboden, den sie halten soll: Dein Echo fällt hindurch. Erst muss ein anderes ihn auffalten.
- **Irrweg:** Die hintere Platte liegt genau dort, wo die Stufe hin muss: Der Spieler wirft sein Echo auf sie, eines für beides. Aber unter ihr ist der Boden noch Luft, und das Echo fällt durch die Platte hindurch in die Dornen.
- **Gedanke:** Der Faltboden trägt kein Echo, das ihn erst auffalten soll. Zuerst hält ein Echo auf der Platte neben dir den Boden; dann steht das zweite fest auf der hinteren Platte und ist deine Stufe. Von da an hält es den Boden selbst, und eines der beiden ist frei für die Pfütze oben.
- **Strafe:** Das Echo in den Dornen ist verloren, eines allein reicht nicht für Platte und Stufe: Sackgasse. Wer auf den offenen Faltboden tritt, stürzt in die Dornen; wer oben in die offene Pfütze tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 9, Minimallösungen 2, Zustände 126, tödliche Schritte 51, route_danger 3, Sackgassen 0.42, verlorene Tinte 52, Falle (`trap: 5,2`): unloesbar, Mechaniken: faltboden, pfuetze, platte, spikes
- **Lösung:** `T2,2 R T5,1 R R S5,3 T7,1 R R`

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

## w03_05 „Faltfrosch“ (normal)

Zustände 364 / 198 / 46 (Median 198), Sackgassen-Anteil Median 0.19.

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
#.......E#
#.....####
#.S....###
###.##.###
###)##^###
##########
```

- **Idee:** Ein Echo in seiner Flugbahn macht den Frosch zahm: Dann ist er nur eine Stufe.
- **Irrweg:** Der Spieler steigt in die Senke zum Frosch, wie er es gelernt hat. Der schleudert ihn über den Absatz hinweg in die Dornen.
- **Gedanke:** Der Frosch springt nur, wenn seine Bahn frei ist. Ein Echo hinten auf dem Absatz steht ihm im Bogen: Jetzt ist der Frosch eine gewöhnliche Stufe, und dasselbe Echo ist die Stufe zum Ausgang.
- **Strafe:** Tod in den Dornen. Ein Echo vorn auf dem Absatz zähmt den Frosch auch, versperrt aber den Aufstieg aus der Senke. Ein Echo auf den Frosch fliegt selbst in die Dornen und ist verloren: Sackgasse.
- **Art:** stoeren
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 46, tödliche Schritte 17, route_danger 1, Sackgassen 0.13, verlorene Tinte 11, Falle (`trap: m3,3`): tot, Mechaniken: frosch, spikes
- **Lösung:** `T5,3 R R R R R R`

## w03_10 „Fähre“ (normal)

Zustände 173 / 188 / 1044 (Median 188), Sackgassen-Anteil Median 0.65.

### w03_10_01 (Lehrraum)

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
- **Strafe:** Am Ende des Wassers sitzt du fest: Sackgasse. Ohne Echo auf der Platte ist der Faltboden oben Luft: Du fällst hindurch, harmlos, aber wieder unten. Ein Echo auf dem Schiff hält es auch an, doch dann fehlt es auf der Platte.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 188, tödliche Schritte 64, route_danger 2, Sackgassen 0.35, verlorene Tinte 0, Falle (`trap: m5,4`): unloesbar, Mechaniken: faltboden, frosch, leiter, pfuetze, platte, schiff
- **Lösung:** `L T1,3 L U U L L L L L`

### w03_10_03 (Lehrraum)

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
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 1044, tödliche Schritte 319, route_danger 1, Sackgassen 0.84, verlorene Tinte 0, Falle (`trap: 5,6`): unloesbar, Mechaniken: faltboden, leiter, pfuetze, platte, schiff
- **Lösung:** `T1,6 R U U R R T7,1 R R`
