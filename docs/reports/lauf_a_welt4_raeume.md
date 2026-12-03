# Lauf A: Anhang, die Pilot-Räume von Welt 4 (Tuschebild)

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

## w04_06 „Koi“ (normal)

Zustände 104 / 80 / 62 (Median 80), Sackgassen-Anteil Median 0.39.

### w04_06_01 (Lehrraum)

```
##########
#S.#######
##.#######
##.###..E#
##.....###
##......##
###~~C####
##########
```

- **Idee:** Der Koi trägt dich über den Teich: Steig auf, wenn er am Ufer ankommt.
- **Irrweg:** Der Spieler läuft einfach weiter, bevor der Koi da ist, oder geht auf dem Koi gegen die Schwimmrichtung.
- **Gedanke:** Der Koi schwimmt hin und her. Wer mit ihm geht oder still auf ihm wirft, bleibt oben; am anderen Ufer steigt man ab und baut die Stufe wie immer.
- **Strafe:** Tod im Wasser.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 104, tödliche Schritte 33, route_danger 2, Sackgassen 0.39, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: koi, pfuetze
- **Lösung:** `R R R T6,4 R R R`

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
#..S...##
####...E#
####...##
####...##
####C~~##
#########
```

- **Idee:** Das Echo fährt mit: Wirf es auf den Koi, nicht ins Wasser, und spring darauf, wenn er ankommt.
- **Irrweg:** Der Spieler will eine Stufe am hohen Ufer drüben und wirft das Echo dorthin. Der Koi ist gerade nicht dort: Das Echo versinkt und füllt das Wasser. Oder er springt selbst zum Koi hinunter, der unter ihm liegt: Der schwimmt weg, bevor Inky landet.
- **Gedanke:** Die Stufe muss auf dem Koi stehen. Wirf, wenn der Koi unter dem Ziel ist, und spring auf das Echo, wenn er auf dich zukommt. Dann geh mit ihm mit bis ans andere Ufer.
- **Strafe:** Die Tinte im Wasser ist gebunden: Sackgasse. Wer auf den Koi springt, der gerade da ist, oder dem Echo zu früh nachspringt, ertrinkt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 9x7, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 62, tödliche Schritte 19, route_danger 3, Sackgassen 0.53, verlorene Tinte 0, Falle (`trap: 6,1`): unloesbar, Mechaniken: koi, pfuetze
- **Lösung:** `L R T6,1 R R R R`

## w04_10 „Bildaufbau“ (normal)

Zustände 1532 / 689 / 111 (Median 689), Sackgassen-Anteil Median 0.62.

### w04_10_01 (Lehrraum)

```
#########
E......H#
###e..#H#
###S...H#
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
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 16, Minimallösungen 1, Zustände 1532, tödliche Schritte 0, route_danger 0, Sackgassen 0.62, verlorene Tinte 0, Falle (`trap: m4,3`): unloesbar, Mechaniken: bambus, leiter, pinsel
- **Lösung:** `T3,1 R R R T7,4 R U U U L L L L L L L`

### w04_10_02

```
##########
#.S.######
###.###.E#
###.....##
###.....##
###e~~C~##
##########
```

- **Idee:** Der Strich endet vor dem Koi: Wirf erst, wenn er drüben ist. Dann bleibt ihm kein Wasser mehr, und er steht still als Sockel.
- **Irrweg:** Der Spieler wirft sofort auf den Punkt, eine Brücke wie immer. Der Koi ist mitten im Teich, der Strich endet vor ihm, und der Koi pendelt weiter im Rest: Auf ein fahrendes Echo kommt man von der Brücke aus nicht hinauf.
- **Gedanke:** Der Koi ist das Hindernis des Strichs, und der Strich nimmt ihm die Bahn. Wirf, wenn der Koi am anderen Ufer ist: Die Brücke reicht bis zu ihm, er steht still, und das zweite Echo auf seinem Rücken ist die Stufe hinauf.
- **Strafe:** Der Wurf vom Kliff lässt sich von oben nicht zurückholen; unten kostet der Ausweg einen langen Umweg. Wer ohne Brücke vom Kliff springt, sitzt im Pinselloch fest; der nächste Schritt führt ins Wasser.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 689, tödliche Schritte 273, route_danger 0, Sackgassen 0.65, verlorene Tinte 0, Falle (`trap: 3,1`): umweg, Mechaniken: koi, pfuetze, pinsel
- **Lösung:** `L T3,1 R R R R R T7,2 R R`

### w04_10_03 (Lehrraum)

```
#######
#.....#
#....E#
#....##
#*....#
#...n.#
###..##
###..##
###S###
###Y###
#######
```

- **Idee:** Stufe aus Bambus, Leiter aus Tusche: Der Bambus hebt dich nur, solange du ihn noch erreichst.
- **Irrweg:** Der Spieler steigt auf den Sims und wartet ab, was der Bambus tut, oder zeichnet von dort schon die Leiter und holt das Echo wieder. Nach der dritten Wachstumsstufe steht der Bambus zwei Zellen über ihm.
- **Gedanke:** Tritt zur Seite, damit er wächst, und steig wieder auf, bevor er dir davonwächst: erst vom rechten Sims, dann vom linken. Ganz oben reicht der Wurf zum Pinselpunkt: Das Echo ist die letzte Stufe, sein Strich die Leiter.
- **Strafe:** Ausgewachsener Bambus ist vom unteren Sims nicht mehr zu ersteigen: Sackgasse, die man sieht.
- **Art:** zeit
- **Kennzahlen:** 7x11, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 111, tödliche Schritte 0, route_danger 0, Sackgassen 0.12, verlorene Tinte 0, Falle (`kein trap`): None, Mechaniken: bambus, pinsel_hoch
- **Lösung:** `R L R L L R T4,3 R U R`
