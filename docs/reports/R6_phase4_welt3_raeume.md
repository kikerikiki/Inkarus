# Runde 6, Phase 4: Anhang, alle Räume von Welt 3

Zahlen aus `tools/solver/challenge.json` (Zustände ohne Tropfen). Lösung: `R`/`L` Schritt,
`Tx,y` Wurf auf die Zelle, `Sx,y` Zurückholen. Zellen zählen ab 0, links oben.

## w03_01 „Nasse Tinte“ (normal)

Zustände 76 / 872 / 1777 (Median 872), Sackgassen-Anteil Median 0.23.

### w03_01_01 (Lehrraum)

```
#########
#*.#...E#
##....###
#.....###
#S#######
#########
```

- **Idee:** Frische Tinte ist nass: Sie trägt dich erst nach zwei Zügen.
- **Irrweg:** Der Spieler stellt die Stufe vor die Kante und will sofort hinauf. Nass trägt sie ihn nicht, und an der Wand lässt sie sich auch nicht weiterschieben.
- **Gedanke:** Die Tropfen am Echo zeigen, wie lange es noch nass ist. Wirf die Stufe früh und geh ihr nach: Solange sie nass ist, schiebst du sie vor dir her, an der Kante ist sie trocken.
- **Strafe:** Keine. Wer zu spät wirft, muss zwei Schritte auf und ab gehen.
- **Art:** zeit
- **Kennzahlen:** 9x6, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 76, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: m2,3`): nein, Mechaniken: nass
- **Lösung:** `R T3,2 R R R R R`

### w03_01_02 (Lehrraum)

```
##########
#.....####
#.......##
#...##..##
#..S.P..DE
####~##~##
##########
```

- **Idee:** Die Platte liegt unter dem Dach, und dein Echo auf ihr versperrt den Gang: Geh obenherum und schieb es von hinten darauf.
- **Irrweg:** Der Spieler füllt die Pfütze vor der Platte, um von dort ein nasses Echo unter das Dach zu schieben. Im niedrigen Gang käme er an dem Echo auf der Platte nicht vorbei, und die Tinte in der Pfütze fehlt ihm.
- **Gedanke:** Die Pfütze vor der Platte brauchst du nicht. Eine Stufe bringt dich über das Dach auf die andere Seite. Dort füllst du die Pfütze, auf der du stehen musst, holst die Stufe durch den Gang zurück und schiebst sie nass von hinten auf die Platte.
- **Strafe:** Gefüllt bleibt gefüllt: Für die zweite Pfütze und die Platte reicht ein Echo nicht mehr, Sackgasse. Wer in eine offene Pfütze tritt, stirbt.
- **Art:** richtung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 16, Minimallösungen 1, Zustände 872, tödliche Schritte 271, route_danger 2, Sackgassen 0.28, verlorene Tinte 0, Falle (`trap: 4,4`): unloesbar, Mechaniken: nass, pfuetze, platte
- **Lösung:** `L T3,2 L R R R R R T7,2 S3,4 R T6,2 L R R R`

### w03_01_03

```
##########
#####...DE
#.....#~##
#.S...####
#.#DDD####
#.#^^^####
#P########
##########
```

- **Idee:** Zeitzünder: Die Stufe steht mit dir auf der Falltür. Erst die Stufe, dann vom letzten Feld der Zünder.
- **Irrweg:** Der Spieler wirft zuerst in den Schacht auf die Platte, weil sie die Tür öffnet. Aus dem Schacht holt er das Echo nicht mehr heraus, und während er noch die Stufe stellt, trocknet es: Der Boden geht unter ihm auf.
- **Gedanke:** Nass trägt die Stufe dich nicht, also muss sie zuerst stehen und trocknen. Den Zünder wirfst du erst vom Feld neben ihr: ein Schritt auf die Stufe, einer auf die Kante, dann fällt die Falltür und nimmt die Stufe mit. Das dritte Echo füllt oben die Pfütze.
- **Strafe:** Tod in den Dornen. Wer sich nach links auf festen Boden rettet, steht vor der offenen Grube: Sackgasse. Oben tötet die offene Pfütze.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 1777, tödliche Schritte 492, route_danger 3, Sackgassen 0.23, verlorene Tinte 515, Falle (`trap: 1,3`): unloesbar, Mechaniken: nass, pfuetze, platte, spikes
- **Lösung:** `R T4,2 R T1,3 R R T7,1 R R R`

## w03_02 „Dünnes Papier“ (normal)

Zustände 404 / 2121 / 366 (Median 404), Sackgassen-Anteil Median 0.25.

### w03_02_01 (Lehrraum)

```
##########
#...######
#....*..E#
#......###
#S.....###
###p######
##########
```

- **Idee:** Papier trägt dich, aber kein Echo: Wirf deine Stufe erst dahinter.
- **Irrweg:** Der Spieler wirft sein Echo vom Start aus voraus, und es landet auf dem Papier. Das Blatt reißt, das Echo sackt in das Loch.
- **Gedanke:** Über das Papier gehst du selbst. Die Stufe gehört hinter das Blatt, an den Fuß der Kante.
- **Strafe:** Keine. Das Echo im Loch lässt sich zurückholen, das Blatt bleibt gerissen.
- **Art:** stoeren
- **Kennzahlen:** 10x7, par 1, ink 2, Länge 8, Minimallösungen 1, Zustände 404, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 3,4`): nein, Mechaniken: papier
- **Lösung:** `R R R R T6,2 R R R`

### w03_02_02

```
##########
#......S.#
##pp####.#
ED.......X
##.......#
##.^^P...#
##~#######
##########
```

- **Idee:** Reiß dir dein eigenes Loch: Das erste Echo fällt durchs Blatt in die Pfütze, das zweite ist unten deine Stufe.
- **Irrweg:** Der Spieler nimmt den Schacht hinunter, weil dort unten Platte und Tür liegen. Er landet neben der Platte, aber zwischen ihm und der Tür liegen die Dornen, und hinauf führt kein Weg zurück.
- **Gedanke:** Über der Tür liegt Papier. Wirf dein Echo darauf: Es bricht durch und füllt die Pfütze darunter. Das zweite fällt durch dasselbe Loch und bleibt als Stufe stehen. Du springst hinterher, landest auf ihm und wirfst von dort das dritte über die Dornen auf die Platte.
- **Strafe:** Sackgasse hinter den Dornen; dort liegt nur der geheime Ausgang, für den eine Stufe an der rechten Wand genügt. Wer von der Stufe oder von der Platte aus in die Dornen tritt, stirbt, und ein Echo auf dem Blatt über den Dornen bricht durch und ist verloren.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 2121, tödliche Schritte 480, route_danger 2, Sackgassen 0.89, verlorene Tinte 869, Falle (`trap: m8,1`): unloesbar, Mechaniken: geheim, papier, pfuetze, platte, spikes
- **Lösung:** `L L L L T2,1 T2,1 L T5,4 L L`

### w03_02_03

```
##########
#.......##
#S......DE
##p#~#~###
##.#######
##.#######
##P#######
##########
```

- **Idee:** Das Blatt ist deine Brücke und der Deckel über der Platte: Erst hinüber, dann von drüben reißen.
- **Irrweg:** Der Spieler wirft sein Echo gleich auf das Blatt, weil die Platte darunter die Tür öffnet. Die Tür ist offen, aber die Brücke ist gerissen, und der Schacht ist zu tief, um ihn aufzufüllen.
- **Gedanke:** Papier trägt dich, bis ein Echo darauf fällt. Geh zuerst hinüber und wirf dann zurück auf das Blatt. Die beiden anderen Echos füllen die Pfützen vor der Tür.
- **Strafe:** Wer in den Schacht springt, kommt nicht mehr heraus, und auch zwei Echos füllen ihn nicht: Sackgasse. Wer in eine offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 11, Minimallösungen 1, Zustände 366, tödliche Schritte 75, route_danger 3, Sackgassen 0.25, verlorene Tinte 0, Falle (`trap: 2,2`): unloesbar, Mechaniken: papier, pfuetze, platte
- **Lösung:** `R R T2,1 T4,1 R R T6,1 R R R R`

## w03_03 „Kaffeefleck“ (normal)

Zustände 166 / 492 / 448 (Median 448), Sackgassen-Anteil Median 0.26.

### w03_03_01 (Lehrraum)

```
#########
#...*.###
#S.....E#
####c####
####.####
```

- **Idee:** Am Kaffeefleck bleibt Tinte kleben: eine Brücke mitten in der Luft.
- **Irrweg:** Der Spieler hält die Lücke für eine Grube und wirft sein Echo nicht dorthin, weil es doch fallen müsste; oder er läuft hinein.
- **Gedanke:** Am Fleck bleibt dein Echo hängen, auch ohne Boden darunter. Wirf es in die Lücke und geh hinüber.
- **Strafe:** Wer in die Lücke tritt, fällt aus dem Raum.
- **Art:** stuetze
- **Kennzahlen:** 9x5, par 1, ink 2, Länge 7, Minimallösungen 1, Zustände 166, tödliche Schritte 55, route_danger 1, Sackgassen 0.02, verlorene Tinte 12, Falle (`trap: m2,2`): nein, Mechaniken: kaffee
- **Lösung:** `R R T4,1 R R R R`

### w03_03_02

```
##########
#.......##
#...S...##
##.####.##
##..###.##
###.###c##
###.##..##
ED.....P.#
####~#^#^#
##########
```

- **Idee:** Von oben fängt der Fleck dein Echo ab: Geh erst hinunter und wirf unter ihm hindurch.
- **Irrweg:** Der Spieler wirft von oben in den Schacht, weil die Platte an seinem Grund liegt und er es gewohnt ist, vor dem Sprung zu werfen. Das Echo bleibt am Fleck hängen: zu tief, um es von oben, und zu hoch, um es von unten zurückzuholen.
- **Gedanke:** Was von oben kommt, hält der Fleck fest. Die Platte erreichst du nur von unten: Füll die Pfütze, geh bis an den Rand der Dornen und wirf in das Feld über der Platte, unter dem Fleck hindurch.
- **Strafe:** Das Echo am Fleck ist für immer fort, und für Pfütze und Platte reicht eines nicht: Sackgasse. Wer ihm in den Schacht nachspringt, steht auf der Platte zwischen den Dornen. Unten töten die offene Pfütze und die Dornen.
- **Art:** richtung
- **Kennzahlen:** 10x10, par 2, ink 2, Länge 12, Minimallösungen 1, Zustände 492, tödliche Schritte 213, route_danger 3, Sackgassen 0.59, verlorene Tinte 75, Falle (`trap: 7,2`): unloesbar, Mechaniken: kaffee, pfuetze, platte, spikes
- **Lösung:** `L L R T4,7 R R T7,6 L L L L L`

### w03_03_03

```
##########
#......###
#.......E#
#.......##
#Sc...c.##
##~#~#~###
##########
```

- **Idee:** Wo ein Fleck über der Pfütze hängt, ist dein Echo eine Brücke, die du zurückholst: Füll nur die Pfütze ohne Fleck.
- **Irrweg:** Der Spieler füllt die erste Pfütze vor seinen Füßen, wie er es gewohnt ist. Die Tinte bleibt in ihr, und für die mittlere Pfütze, die letzte Brücke und die Stufe an der Kante reichen zwei Echos nicht.
- **Gedanke:** Über der ersten und der dritten Pfütze hängt ein Fleck: Dort ist dein Echo eine Stufe über das Wasser. Die erste Brücke holst du von drüben zurück, und von der letzten aus stellst du die Stufe an die Kante. Gefüllt wird nur die Pfütze in der Mitte.
- **Strafe:** Gefüllt bleibt gefüllt: Sackgasse. Wer in eine offene Pfütze tritt, stirbt.
- **Art:** knappheit
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 12, Minimallösungen 2, Zustände 448, tödliche Schritte 272, route_danger 3, Sackgassen 0.26, verlorene Tinte 0, Falle (`trap: 2,5`): unloesbar, Mechaniken: kaffee, pfuetze
- **Lösung:** `T2,2 R R T4,2 R R T6,2 S2,4 R T7,2 R R`

## w03_04 „Schreibtischlampe“ (normal)

Zustände 63 / 682 / 3270 (Median 682), Sackgassen-Anteil Median 0.21.

### w03_04_01 (Lehrraum)

```
#########
###l#####
#E..#####
###....*#
###....S#
#########
```

- **Idee:** Im Licht der Lampe trocknet Tinte sofort.
- **Irrweg:** Der Spieler wirft die Stufe schon von weitem, ein Feld vor die Wand in den Schatten, und wartet, bis sie trocknet.
- **Gedanke:** Unter der Lampe ist das Echo sofort trocken: Wirf es in den Lichtkegel an die Wand und steig gleich hinauf.
- **Strafe:** Keine. Er holt die Stufe zurück und wirft neu.
- **Art:** umdeutung
- **Kennzahlen:** 9x6, par 1, ink 1, Länge 7, Minimallösungen 1, Zustände 63, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 4,4`): umweg, Mechaniken: lampe, nass
- **Lösung:** `L L L T3,2 L L L`

### w03_04_02

```
#####l##
#.....##
#..S.c##
####..##
ED....P#
###~#p##
#####^##
########
```

- **Idee:** Im Licht trocknet dein Echo auf dem Blatt und bricht durch: Wirf erst deinen Schatten an den Fleck, dann schieb es nass auf die Platte.
- **Irrweg:** Der Spieler wirft von der Kante hinunter auf das Blatt vor der Platte, um das Echo von dort unter das Dach zu schieben. Im Lichtkegel trocknet es sofort; mit dem nächsten Zug bricht es durch das Papier und fällt in die Dornen.
- **Gedanke:** Nass darf das Echo auf dem Blatt liegen, aber unter der Lampe bleibt nichts nass. Ein Echo am Fleck im Lichtkegel wirft Schatten: Darunter bleibt das zweite nass, und du schiebst es auf die Platte. Den Schatten holst du danach zurück, er füllt die Pfütze vor der Tür.
- **Strafe:** Das Echo ist verloren und das Blatt gerissen: Sackgasse. Wer in das Loch oder in die offene Pfütze tritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 8x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 682, tödliche Schritte 110, route_danger 5, Sackgassen 0.30, verlorene Tinte 12, Falle (`trap: 5,3`): unloesbar, Mechaniken: kaffee, lampe, nass, papier, pfuetze, platte, spikes
- **Lösung:** `R T5,2 T5,3 R L S5,2 T3,4 L L L L`

### w03_04_03

```
#l########
#.......##
#c......DE
#.....#~##
#P.S.#####
###DD#####
###^^#####
##########
```

- **Idee:** Im Licht zündet die Platte sofort: Erst dein Schatten am Fleck gibt dir die zwei Schritte über die Falltür.
- **Irrweg:** Der Spieler wirft von der Falltür aus auf die Platte und geht los, wie er es vom Zeitzünder kennt. Unter der Lampe ist das Echo sofort trocken: Der Boden geht mit seinem nächsten Schritt auf.
- **Gedanke:** Die Lampe macht aus dem Zünder einen Schalter. Wirf zuerst ein Echo an den Fleck über der Platte: In seinem Schatten bleibt das zweite nass, und zwei Schritte tragen dich von der Falltür auf die Stufe dahinter. Das dritte füllt oben die Pfütze.
- **Strafe:** Tod in den Dornen. Wer das Echo sofort zurückholt, steht wieder am Anfang; oben tötet die offene Pfütze.
- **Art:** zeit
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 11, Minimallösungen 2, Zustände 3270, tödliche Schritte 684, route_danger 3, Sackgassen 0.21, verlorene Tinte 751, Falle (`trap: 1,3`): umweg, Mechaniken: kaffee, lampe, nass, pfuetze, platte, spikes
- **Lösung:** `L T1,2 R T1,3 R R R T7,1 R R R`

## w03_05 „Presse“ (normal)

Zustände 32 / 114 / 158 (Median 114), Sackgassen-Anteil Median 0.29.

### w03_05_01 (Lehrraum)

```
#########
#####...#
#.....#.#
#.S...#E#
####z####
####.####
####.####
```

- **Idee:** Die Presse ist nur bei jedem zweiten Zug ein Boden: Tritt auf sie, wenn sie offen steht.
- **Irrweg:** Der Spieler läuft einfach los. Beim zweiten Schritt steht er auf der Presse, sie fährt hoch, und er fällt in den Schacht.
- **Gedanke:** Jeder Zug schaltet die Presse um. Die Stufe für die Mauer brauchst du ohnehin: Wirf sie zuerst, dann stampft die Presse genau unter deinem Schritt zu und trägt dich.
- **Strafe:** Tod im Schacht.
- **Art:** zeit
- **Kennzahlen:** 9x7, par 1, ink 1, Länge 6, Minimallösungen 1, Zustände 32, tödliche Schritte 6, route_danger 1, Sackgassen 0.16, verlorene Tinte 8, Falle (`trap: m3,3`): nein, Mechaniken: presse
- **Lösung:** `R T5,2 R R R R`

### w03_05_02

```
##########
#...##..E#
#...##..##
#S......##
###z##z~##
###.##.###
###.##.###
```

- **Idee:** Hin und her laufen dreht den Takt nicht, nur ein Wurf oder ein Zurückholen: Leg dein Echo hinter dir ab und hol es auf der Insel zurück.
- **Irrweg:** Der Spieler sieht die offene Presse und wirft sein Echo als Brücke hinein: Es fällt durch sie in den Schacht. Oder er läuft los und versucht, mit Schritten zurück den Takt zu treffen: Er kommt immer im falschen an.
- **Gedanke:** Schritte ändern nichts daran, in welchem Takt du ankommst. Jeder Wurf und jedes Zurückholen ist ein Takt mehr: Leg ein Echo hinter dir ab, dann trägt dich die erste Presse. Auf der Insel holst du es zurück, dann trägt dich die zweite. Dazwischen füllt das andere Echo die Pfütze.
- **Strafe:** Das Echo im Schacht ist verloren, für Pfütze und Stufe reicht eines nicht: Sackgasse. Wer im falschen Takt auf eine Presse tritt, fällt in den Schacht.
- **Art:** umdeutung
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 114, tödliche Schritte 57, route_danger 3, Sackgassen 0.29, verlorene Tinte 107, Falle (`trap: 3,3`): unloesbar, Mechaniken: pfuetze, presse
- **Lösung:** `R T1,1 R R T7,3 S1,3 R T7,2 R R R`

### w03_05_03

```
##########
#.......##
#....#..DE
#.*..#..##
#S.B.z..P#
##########
```

- **Idee:** Allein kommst du nie durch die Presse: Schieb den Block hinein und geh im nächsten Zug hinter ihm her.
- **Irrweg:** Der Spieler schiebt den Block in die offene Presse und wagt sich nicht hinterher, weil sie über ihm zuschlägt. Er wartet einen Zug ab und geht dann: Jetzt steht er im falschen Takt in ihr.
- **Gedanke:** Den Block zerdrückt die Presse nicht. Steckt er in ihr, darfst du ihn weiterschieben, auch wenn sie geschlossen ist, und stehst im offenen Takt in der Presse: Der nächste Schritt bringt dich hinaus. Drüben schiebst du ihn bis auf die Platte unter dem Dach und steigst über dein Echo zur Tür.
- **Strafe:** Tod in der Presse. Auch wer später ohne Block zurück in die offene Presse geht, wird zerdrückt.
- **Art:** gefahr_als_werkzeug
- **Kennzahlen:** 10x6, par 1, ink 1, Länge 11, Minimallösungen 1, Zustände 158, tödliche Schritte 25, route_danger 1, Sackgassen 0.44, verlorene Tinte 5, Falle (`trap: m2,4`): nein, Mechaniken: block, platte, presse
- **Lösung:** `R R R R R R L T7,2 R R R`

## w03_06 „Zahnlücke“ (normal)

Zustände 43 / 1363 / 504 (Median 504), Sackgassen-Anteil Median 0.49.

### w03_06_01 (Lehrraum)

```
########
#..E...#
####..*#
#S.j...#
########
```

- **Idee:** Die Lücke will ein Echo: Gib es ihr, dann ist der Weg für immer frei.
- **Irrweg:** Der Spieler sucht einen Weg um die Lücke herum oder will sein Echo wieder aus ihr herausholen.
- **Gedanke:** Wirf dein Echo in die Lücke: Sie ist danach offen, aber die Tinte bleibt in ihr. Das zweite Echo ist die Stufe zum Ausgang.
- **Strafe:** Keine. Was in der Lücke steckt, kommt nicht zurück.
- **Art:** opfern
- **Kennzahlen:** 8x5, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 43, tödliche Schritte 0, route_danger 0, Sackgassen 0.00, verlorene Tinte 0, Falle (`trap: 3,3`): nein, Mechaniken: zahnluecke
- **Lösung:** `R T3,3 R R R T4,1 L L`

### w03_06_02

```
##########
#.S.jj...#
#.######.#
#..j.....#
######.###
#E.......#
##~##~####
##########
```

- **Idee:** Zähl deine Tinte: Der kurze Weg oben kostet zwei Echos für immer, und unten warten noch zwei Pfützen.
- **Irrweg:** Der Spieler stopft die erste Lücke vor seiner Nase, weil dahinter der kurze Weg liegt. Hinter ihr steckt gleich die zweite, und für die beiden Pfützen vor dem Ausgang bleibt dann nur ein Echo.
- **Gedanke:** Was eine Lücke bekommt, gibt sie nicht zurück. Links führt ein Schacht hinunter zu einer einzelnen Lücke: eine Lücke und zwei Pfützen, das sind genau drei.
- **Strafe:** Die Tinte in der Lücke ist gebunden: Sackgasse. Wer unten in eine offene Pfütze tritt, stirbt.
- **Art:** knappheit
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 14, Minimallösungen 1, Zustände 1363, tödliche Schritte 142, route_danger 2, Sackgassen 0.58, verlorene Tinte 0, Falle (`trap: 4,1`): unloesbar, Mechaniken: pfuetze, zahnluecke
- **Lösung:** `L R T3,3 R R R R T5,5 L L L T2,5 L L`

### w03_06_03

```
#########
#######B#
#####..j#
ED...SjP#
###cc####
###^^####
#########
```

- **Idee:** Nicht die Wand, der Boden: Stopf die Lücke unter dem Block, dann fällt er auf die Platte.
- **Irrweg:** Der Spieler stopft die Lücke in der Wand vor der Kammer, um an die Platte zu kommen. Die Kammer ist offen, aber auf die Platte gehört ein Gewicht, das bleibt, und über ihr ist kein Platz für einen Wurf.
- **Gedanke:** Über der Platte steht ein Block auf einer zweiten Lücke. Gib ihr dein Echo: Der Boden unter dem Block ist fort, und er fällt auf die Platte. Die beiden anderen Echos hängst du an die Flecken über den Dornen.
- **Strafe:** Eine Lücke zu viel: Für den Block und zwei Brücken reichen zwei Echos nicht, Sackgasse. Wer von der Insel in die Dornen tritt, stirbt.
- **Art:** umdeutung
- **Kennzahlen:** 9x7, par 3, ink 3, Länge 8, Minimallösungen 1, Zustände 504, tödliche Schritte 239, route_danger 3, Sackgassen 0.49, verlorene Tinte 64, Falle (`trap: 6,3`): unloesbar, Mechaniken: block, kaffee, platte, spikes, zahnluecke
- **Lösung:** `T7,2 T3,3 T4,3 L L L L L`

## w03_07 „Kleckse“ (normal)

Zustände 1198 / 608 / 1044 (Median 1044), Sackgassen-Anteil Median 0.60.

### w03_07_01

```
##########
#.......DE
#......~##
#.SB...###
####cc####
####^P####
##########
```

- **Idee:** Am Fleck bleibt nur Tinte hängen: Über den ersten braucht der Block dein Echo, durch den zweiten soll er fallen.
- **Irrweg:** Der Spieler schiebt den Block an, weil der Fleck über den Dornen wie eine Brücke aussieht. Der Block fällt durch den Fleck hindurch in die Dornen.
- **Gedanke:** Ein Fleck hält Tinte, sonst nichts. Häng erst ein Echo an den ersten Fleck: Über diese Brücke schiebst du den Block. Den zweiten Fleck lässt du leer, dort fällt er auf die Platte darunter. Danach ist auch der zweite deine Brücke, und die Echos holst du nacheinander zurück: eines als Stufe, eines für die Pfütze in der Kante.
- **Strafe:** Ohne Block bleibt die Platte leer, denn jedes Echo bleibt über ihr am Fleck hängen: Sackgasse. Wer von der Stufe in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 1198, tödliche Schritte 584, route_danger 4, Sackgassen 0.68, verlorene Tinte 97, Falle (`trap: m3,3`): unloesbar, Mechaniken: block, kaffee, pfuetze, platte, spikes
- **Lösung:** `T4,2 R R T5,1 R S4,4 T6,1 R S5,4 T7,1 R R R`

### w03_07_02

```
########
#*....##
#..SB.##
#####.##
#####.##
#####.##
#####c##
##....##
ED....P#
##c~####
##^#####
########
```

- **Idee:** Der Fleck im Schacht fängt dein Echo, den Block nicht: Diesmal fällt der Block zuerst.
- **Irrweg:** Der Spieler wirft sein Echo in den Schacht, bevor er hinuntergeht, wie er es gewohnt ist. Es bleibt tief unten am Fleck hängen, außer Reichweite. Schiebt er den Block nach, bleibt der auf dem Echo liegen, mitten im Schacht.
- **Gedanke:** Tinte klebt am Fleck, ein Block fällt hindurch. Schieb ihn in den Schacht und spring hinterher: Du landest auf ihm, steigst herunter und schiebst ihn unter das Dach auf die Platte. Dorthin käme kein Echo. Deine beiden füllen die Pfütze und hängen als Brücke am Fleck über den Dornen.
- **Strafe:** Mit dem Echo am Fleck ist der Schacht verstopft: Sackgasse. Wer unten in die offene Pfütze oder in die Dornen tritt, stirbt.
- **Art:** stoeren
- **Kennzahlen:** 8x12, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 608, tödliche Schritte 163, route_danger 3, Sackgassen 0.60, verlorene Tinte 4, Falle (`trap: 5,1`): unloesbar, Mechaniken: block, kaffee, pfuetze, platte, spikes
- **Lösung:** `R R L R L T2,7 T3,7 L L L L`

### w03_07_03

```
##########
#.......##
#.......##
#......E##
#...c#~###
#S.c.#####
##c..#####
##^^^#####
##########
```

- **Idee:** Treppe aus Flecken über den Dornen: Eine nasse Stufe stößt du weg. Wirf voraus, solange du festen Boden hast.
- **Irrweg:** Der Spieler wirft die nächste Stufe an den Fleck vor sich und steigt sofort darauf zu. Sie ist noch nass: Er stößt sie vom Fleck, und er fällt in die Dornen.
- **Gedanke:** Über den Dornen ist kein Platz zum Warten. Die Tropfen am Echo zeigen dir, wann es trägt, und jeder Wurf und jedes Zurückholen ist auch ein Zug: Wirf die zweite Stufe schon vom Boden aus, die dritte von der ersten, und hol die unterste zurück, während die oberste trocknet. Sie füllt oben die Pfütze.
- **Strafe:** Tod in den Dornen.
- **Art:** zeit
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 11, Minimallösungen 1, Zustände 1044, tödliche Schritte 1110, route_danger 4, Sackgassen 0.17, verlorene Tinte 264, Falle (`trap: 2,5`): nein, Mechaniken: kaffee, nass, pfuetze, spikes
- **Lösung:** `T2,3 T2,3 R T4,4 R S2,6 R R T6,1 R R`

## w03_08 „Ablage“ (normal)

Zustände 424 / 585 / 1327 (Median 585), Sackgassen-Anteil Median 0.43.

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
- **Art:** umdeutung
- **Kennzahlen:** 10x8, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 424, tödliche Schritte 13, route_danger 1, Sackgassen 0.43, verlorene Tinte 16, Falle (`trap: 3,4`): unloesbar, Mechaniken: lampe, nass, papier, spikes, zahnluecke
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
- **Art:** stoeren
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 14, Minimallösungen 1, Zustände 585, tödliche Schritte 118, route_danger 2, Sackgassen 0.71, verlorene Tinte 31, Falle (`trap: 8,1`): unloesbar, Mechaniken: block, papier, pfuetze, platte, spikes, zahnluecke
- **Lösung:** `L T7,1 L T5,3 R R R L L L L T2,3 L L`

### w03_08_03

```
#########
####...DE
#..SB..##
###DDP###
###c.####
###^#####
#########
```

- **Idee:** Der Block zündet sofort, dein nasses Echo erst nach zwei Zügen: Wirf über den Block auf die Platte und tritt zurück, dann fällt er als Brücke in die Grube.
- **Irrweg:** Der Spieler schiebt den Block in die Mulde auf die Platte, weil er eben gelernt hat, dass auf die Platte der Block gehört. Ein Block drückt sofort: Die Falltür geht unter seinen Füßen auf, und er sitzt in der Grube.
- **Gedanke:** Die Platte öffnet die Falltür, auf der du mit dem Block stehst. Ein nasses Echo lässt dir zwei Züge: Wirf es über die Schulter des Blocks in die Mulde und tritt zurück. Geht die Falltür auf, fällt der Block in die Grube und ist deine Brücke. Über die Dornen daneben hängst du das zweite Echo an den Fleck und steigst über Echo, Block und Echo zur Tür.
- **Strafe:** Sackgasse: Auf einen Block steigt man von der Seite nicht, und für Fleck und Grube reichen zwei Echos nicht mehr. Wer nach dem Wurf auf der Falltür stehen bleibt oder ohne Brücke in das offene Loch tritt, fällt in die Dornen.
- **Art:** zeit
- **Kennzahlen:** 9x7, par 2, ink 2, Länge 9, Minimallösungen 1, Zustände 1327, tödliche Schritte 213, route_danger 1, Sackgassen 0.31, verlorene Tinte 52, Falle (`trap: m4,2`): unloesbar, Mechaniken: block, kaffee, nass, platte, spikes
- **Lösung:** `T5,1 L T3,2 R R R R R R`

## w03_09 „Überstunden“ (normal)

Zustände 1125 / 1714 / 464 (Median 1125), Sackgassen-Anteil Median 0.53.

### w03_09_01

```
##########
#.S...####
#.###.*###
#.###.####
#.###...DE
#.###c#~##
#.###.####
#....P####
##########
```

- **Idee:** Diesmal ist der Fleck im Schacht dein Netz: Wirf von oben, spring hinterher, und du landest vor dem Gang.
- **Irrweg:** Der Spieler nimmt links den Weg hinunter, weil die Platte am Grund des Schachts liegt und er gelernt hat, dass der Fleck jeden Wurf von oben abfängt. Unten steht er neben der Platte, aber der Gang zum Ausgang liegt hoch über ihm.
- **Gedanke:** Was dein Echo auffängt, fängt auch dich: Wirf in den Schacht und spring hinterher, du landest auf dem Echo am Fleck, genau vor dem Gang. Aus dem Gang holst du es zurück, denn es versperrt dir den Wurf nach unten, und wirfst unter dem Fleck hindurch auf die Platte. Das zweite Echo füllt die Pfütze vor der Tür.
- **Strafe:** Sackgasse am Grund, von dort führt kein Weg hinauf. Wer ohne Echo in den Schacht springt, fällt am Fleck vorbei bis auf die Platte und sitzt ebenso fest. Im Gang tötet die offene Pfütze.
- **Art:** richtung
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 11, Minimallösungen 1, Zustände 1125, tödliche Schritte 35, route_danger 3, Sackgassen 0.86, verlorene Tinte 0, Falle (`trap: m1,1`): unloesbar, Mechaniken: kaffee, nass, pfuetze, platte
- **Lösung:** `R R T5,1 R R S5,5 T5,6 T7,4 R R R`

### w03_09_02

```
##########
####....##
#.S...c.##
#.#DDDD.##
#.#.....DE
#P#^^^^~##
##########
```

- **Idee:** Der Boden fällt, der Fleck hält: Steh auf deinem Echo am Fleck, wenn die Falltür aufgeht.
- **Irrweg:** Der Spieler wirft vom festen Boden am Start in den Schacht auf die Platte, weil sie die Tür öffnet und er dort sicher steht. Aus dem Schacht holt er das Echo nicht mehr heraus; die Falltür klappt weg, und er steht vor vier Feldern Dornen.
- **Gedanke:** Über dem Ende der Falltür hängt ein Fleck, und was an ihm klebt, bleibt hängen, wenn der Boden fällt. Häng zuerst dein Echo dorthin, zünde dann und geh ihm nach: Bis du davorstehst, ist es trocken, und du steigst hinauf, bevor die Falltür aufgeht. Von dort oben füllst du die Pfütze im Schacht dahinter und springst ihr nach.
- **Strafe:** Sackgasse am Start. Wer zündet und losläuft, wie er es vom Zeitzünder kennt, ist einen Schritt zu langsam und fällt in die Dornen; eine Stufe, die nur auf der Falltür steht, fällt mit ihm.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x7, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 1714, tödliche Schritte 463, route_danger 4, Sackgassen 0.24, verlorene Tinte 348, Falle (`trap: 1,2`): unloesbar, Mechaniken: kaffee, nass, pfuetze, platte, spikes
- **Lösung:** `R R T5,1 T1,2 R R T7,1 R R R`

### w03_09_03

```
##########
#..S.#####
####.#####
####...###
####c^P###
####.#####
####.#####
####...DE#
#####~~###
##########
```

- **Idee:** Hol das Echo zurück, auf dem du stehst: Du fällst weiter, und die Tinte kommt mit.
- **Irrweg:** Der Spieler springt in den Schacht, weil unten der Ausgang liegt und Fallen nichts kostet. Er fällt am Fleck vorbei bis auf den Grund: Die Tür ist zu, und die Platte liegt hoch über ihm hinter dem Fenster.
- **Gedanke:** Am Fleck fängt dein Echo dich auf halber Höhe, und von dort triffst du durch das Fenster die Platte. Weiter geht es nur nach unten: Hol das Echo zurück, auf dem du stehst. Du fällst bis auf den Grund und hast es wieder, und dort wollen zwei Pfützen Tinte.
- **Strafe:** Sackgasse am Grund. Wer vom Echo ins Fenster tritt, fällt in die Dornen, und ein Wurf dorthin ist verloren; unten tötet die offene Pfütze.
- **Art:** stuetze
- **Kennzahlen:** 10x10, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 464, tödliche Schritte 175, route_danger 4, Sackgassen 0.53, verlorene Tinte 32, Falle (`trap: m4,1`): unloesbar, Mechaniken: kaffee, nass, pfuetze, platte, spikes
- **Lösung:** `T4,1 R T6,3 S4,4 T5,7 R T6,7 R R R`

## w03_10 „Eselsohren“ (normal)

Zustände 447 / 433 / 1222 (Median 447), Sackgassen-Anteil Median 0.45.

### w03_10_01

```
##########
#.....*###
#.BS....DE
#p##~#####
#P########
#~########
##########
```

- **Idee:** Der Block geht über das Blatt hinweg, statt hindurchzufallen: Reiß es auf, bevor du ihn schiebst.
- **Irrweg:** Der Spieler schiebt den Block auf das Blatt über der Platte, weil Papier den Block trägt und die Platte ein Gewicht will. Der Block steht dann auf dem Blatt an der Wand, und kein Echo kommt mehr an das Blatt heran.
- **Gedanke:** Erst muss das Blatt weg. Wirf dein Echo über die Schulter des Blocks darauf: Es bricht durch und füllt die Pfütze unter der Platte. Jetzt fällt der Block durch das Loch auf die Platte. Das zweite Echo füllt die Pfütze vor deinen Füßen.
- **Strafe:** Der Block auf dem Blatt lässt sich nicht mehr bewegen: Sackgasse. Wer vom Start nach rechts in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 10x7, par 2, ink 2, Länge 10, Minimallösungen 1, Zustände 447, tödliche Schritte 38, route_danger 3, Sackgassen 0.56, verlorene Tinte 0, Falle (`trap: m2,2`): unloesbar, Mechaniken: block, papier, pfuetze, platte
- **Lösung:** `T1,1 L R T4,1 R R R R R R`

### w03_10_02

```
##########
#.....####
#.SB..####
####.....E
####.~~###
####.#####
####.#####
####.#####
####p#####
####^#####
##########
```

- **Idee:** Auf dem Blatt steht nur der Block, und auf dem Block deine Echos: ein Pfeiler bis an die Kante.
- **Irrweg:** Der Spieler wirft sein Echo in den Schacht, um ihn aufzufüllen, wie er es von jeder Grube kennt. Es bricht durch das Blatt am Grund und fällt in die Dornen; schiebt er den Block nach, fällt der durch dasselbe Loch.
- **Gedanke:** Das Blatt trägt den Block, und der Block trägt deine Echos. Schieb ihn in den Schacht, stell zwei Echos auf ihn und spring auf den Pfeiler. Von dort füllst du die erste Pfütze, und von drüben holst du ein Echo aus dem Pfeiler zurück für die zweite.
- **Strafe:** Das Echo ist verloren, das Blatt gerissen und der Block danach auch: Sackgasse. Wer vom Pfeiler oder vom Sims in eine offene Pfütze tritt, stirbt.
- **Art:** stuetze
- **Kennzahlen:** 10x11, par 3, ink 3, Länge 12, Minimallösungen 1, Zustände 433, tödliche Schritte 64, route_danger 3, Sackgassen 0.45, verlorene Tinte 63, Falle (`trap: 4,1`): unloesbar, Mechaniken: block, papier, pfuetze, spikes
- **Lösung:** `R T4,1 T4,1 R T5,2 R S4,5 T6,3 R R R R`

### w03_10_03

```
##########
#.......E#
#......###
#S.....###
####.#~###
####.#####
####p#####
####^#####
##########
```

- **Idee:** Der nasse Tritt auf dem Blatt hält zwei Züge: Was trocknen muss, wirfst du vorher, den Tritt zuletzt und vom Rand.
- **Irrweg:** Der Spieler wirft den Tritt vom Start aus voraus in die Grube, wie er es bei der nassen Stufe gelernt hat. Bis er am Rand steht, ist das Echo trocken, bricht durch das Blatt und fällt in die Dornen.
- **Gedanke:** Nass bleibt das Echo auf dem Blatt liegen, und nass trägt es dich von oben. Du hast genau zwei Züge: hinauf und hinüber. Drüben ist kein Platz zum Warten, also müssen Pfütze und Stufe vorher liegen: beide vom Rand aus werfen, dann erst den Tritt.
- **Strafe:** Das Echo ist verloren und das Blatt gerissen: Sackgasse. Wer drüben einen Schritt zurück macht, fällt durch das Loch in die Dornen.
- **Art:** zeit
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 10, Minimallösungen 1, Zustände 1222, tödliche Schritte 220, route_danger 1, Sackgassen 0.43, verlorene Tinte 314, Falle (`trap: 4,3`): unloesbar, Mechaniken: nass, papier, pfuetze, spikes
- **Lösung:** `R R T6,3 T6,3 T4,1 R R R R R`

## w03_11 „Lochzange“ (normal)

Zustände 304 / 329 / 323 (Median 323), Sackgassen-Anteil Median 0.48.

### w03_11_01

```
########
#..S...#
###j####
###.####
###p####
#......E
###~#~##
########
```

- **Idee:** Zwei Böden unter dir, Lücke und Blatt: Schick erst dein Echo durch beide, dann spring.
- **Irrweg:** Der Spieler stopft die Lücke unter seinen Füßen, weil sie der einzige Weg nach unten ist. Er fällt hindurch und landet im Schacht auf dem Blatt: Es trägt ihn, und von dort kommt er weder vor noch zurück.
- **Gedanke:** Das Blatt hält dich auf, ein Echo nicht. Tritt zur Seite, öffne die Lücke und wirf ein Echo durch das Loch: Es reißt das Blatt und füllt die Pfütze darunter. Erst jetzt springst du. Das dritte Echo füllt unten die zweite Pfütze.
- **Strafe:** Sackgasse auf dem Blatt im Schacht. Wer unten in die offene Pfütze tritt, stirbt.
- **Art:** reihenfolge
- **Kennzahlen:** 8x8, par 3, ink 3, Länge 9, Minimallösungen 1, Zustände 304, tödliche Schritte 10, route_danger 1, Sackgassen 0.15, verlorene Tinte 0, Falle (`trap: 3,2`): unloesbar, Mechaniken: papier, pfuetze, zahnluecke
- **Lösung:** `L T3,1 T3,2 R R T5,5 R R R`

### w03_11_02

```
##########
#S..R##R##
#######j##
#######.##
#*......##
E..cc...##
###^^#####
##########
```

- **Idee:** Durch den Riss kommt dein Echo nicht in die Lücke: Geh selbst, du landest auf ihr, und wirf es dir unter die Füße.
- **Irrweg:** Der Spieler wirft sein Echo in den Riss, weil der andere Riss über der Lücke hängt und er in Welt 1 gelernt hat, seine Tinte durch den Riss vorauszuschicken. Das Echo fällt drüben auf die Lücke und bleibt auf ihr liegen: Es steckt im anderen Riss, und der Riss ist zu.
- **Gedanke:** Die Lücke nimmt nur einen Wurf, den du selbst auf sie richtest, nicht, was auf sie fällt. Geh durch den Riss: Du stehst drüben auf der Lücke. Wirf ihr das Echo unter deine Füße, dann fällst du durch sie hinunter. Die beiden anderen hängst du unten an die Flecken über den Dornen.
- **Strafe:** Das Echo im Riss holt niemand zurück, die Kammer ist zugemauert: Sackgasse am Start. Wer unten ohne Brücke in die Grube tritt, fällt in die Dornen, und ein Wurf in die Dornen ist verloren.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x8, par 3, ink 3, Länge 13, Minimallösungen 1, Zustände 329, tödliche Schritte 114, route_danger 2, Sackgassen 0.48, verlorene Tinte 40, Falle (`trap: 4,1`): unloesbar, Mechaniken: kaffee, rift, spikes, zahnluecke
- **Lösung:** `R R R T7,2 L L T3,4 T4,4 L L L L L`

### w03_11_03

```
##########
#######R##
#SR..^^j##
####D##.##
#.......##
#E.c....##
##~^###.##
#######P##
##########
```

- **Idee:** Ein Echo, drei Aufgaben: erst der Stöpsel im Riss, dann das Gewicht auf der Platte, zuletzt deine Brücke.
- **Irrweg:** Der Spieler tritt in den Riss vor seiner Nase, weil ein Riss bisher der Weg war und er eben gelernt hat, selbst zu gehen. Er steht drüben in der Kammer auf der Lücke. Stopft er sie, fällt er durch den Schacht auf die Platte in der Grube: Die Falltür geht auf, aber er sitzt unten fest.
- **Gedanke:** Diesmal soll der Riss zu sein. Wirf dein Echo hinein: Es liegt drüben auf der Lücke und verstopft ihn, und du gehst über den Riss hinweg. Von der Falltür aus triffst du die Lücke über die Dornen: Sie lässt dein Echo auf die Platte fallen, und die Falltür öffnet sich unter dir. Unten holst du es vom Grubenrand zurück, denn eines allein reicht nicht für Pfütze und Fleck.
- **Strafe:** Sackgasse in der Kammer oder in der Grube. Wer oben in die Dornen tritt oder unten in die offene Pfütze, stirbt; ein Wurf in die Dornen ist verloren, und dann fehlt unten ein Echo.
- **Art:** umdeutung
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 15, Minimallösungen 1, Zustände 323, tödliche Schritte 83, route_danger 3, Sackgassen 0.59, verlorene Tinte 49, Falle (`trap: m2,2`): unloesbar, Mechaniken: kaffee, pfuetze, platte, rift, spikes, zahnluecke
- **Lösung:** `T2,2 R R R T7,2 R R T3,5 S7,7 L L L T2,4 L L`

## w03_12 „Abgabetermin“ (boss)

Zustände 39 / 1014 / 525 / 195 / 1286 (Median 525), Sackgassen-Anteil Median 0.41.

### w03_12_01 (Lehrraum)

```
##########
######l###
######..E#
#......###
#S.....###
###.######
###.######
###p######
###^######
##########
```

- **Idee:** Hier trocknet nichts von selbst: Im Dunkeln bleibt dein Echo weich und liegt auf dem Blatt, erst im Licht wird es zur Stufe.
- **Irrweg:** Der Spieler wirft die Stufe an die Kante und wartet, dass sie trocknet, wie überall sonst. Sie bleibt nass, und auf ein nasses Echo steigt er nicht.
- **Gedanke:** Nur die Lampe trocknet. Weich ist dein Echo der Tritt in der Grube: Es bleibt auf dem Blatt liegen, und du gehst von oben darüber. Hol es von drüben zurück und wirf es ins Licht an die Kante: Dort ist es sofort eine Stufe.
- **Strafe:** Keine. Wer ohne Tritt in die Grube springt, steht auf dem Blatt und kommt nicht mehr heraus.
- **Art:** umdeutung
- **Kennzahlen:** 10x10, par 1, ink 1, Länge 10, Minimallösungen 1, Zustände 39, tödliche Schritte 0, route_danger 0, Sackgassen 0.15, verlorene Tinte 0, Falle (`trap: 3,4`): nein, Mechaniken: lampe, nass, papier, spikes
- **Lösung:** `R T3,3 R R S3,6 R T6,2 R R R`

### w03_12_02

```
##########
######l###
#......###
#.S....###
#.####p.E#
#......~##
#.....c###
######^###
##########
```

- **Idee:** Das Blatt ist der Lampenschirm: Wirf von oben darauf. Dein Echo trocknet, bricht durch und bleibt trocken am Fleck hängen.
- **Irrweg:** Der Spieler springt durch den Schacht in die Kammer, weil dort unten Fleck und Ausgang liegen. Unter dem Blatt ist es dunkel: Sein Echo am Fleck bleibt weich, er steigt nicht darauf, und hinauf führt kein Weg zurück.
- **Gedanke:** Über dem Blatt brennt die Lampe. Ein Echo auf dem Blatt trocknet sofort, bricht mit dem nächsten Zug durch und fällt bis an den Fleck über den Dornen: eine trockene Stufe im Dunkeln. Spring durch das Loch auf sie und füll von ihr aus die Pfütze vor dem Ausgang.
- **Strafe:** Sackgasse in der Kammer. Wer von der Stufe in die offene Pfütze tritt, stirbt.
- **Art:** sicherer_weg_falsch
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 8, Minimallösungen 1, Zustände 1014, tödliche Schritte 177, route_danger 1, Sackgassen 0.64, verlorene Tinte 28, Falle (`trap: m1,3`): unloesbar, Mechaniken: kaffee, lampe, nass, papier, pfuetze, spikes
- **Lösung:** `R R R T6,1 R T7,4 R R`

### w03_12_03

```
##########
###l######
###D######
#S....####
###.#...DE
###.#P..##
###p##cc##
###P##^^##
##########
```

- **Idee:** Die Tür ist der Lampenschirm, und dein Tritt auf die Platte öffnet sie: Lass den Tritt in der Grube liegen, er wird dein Gewicht.
- **Irrweg:** Der Spieler holt den Tritt aus der Grube zurück, sobald er drüben ist, wie er es immer tut, und springt zur Platte hinunter. Die Tür geht nur auf, solange er selbst auf der Platte steht.
- **Gedanke:** Die Platte öffnet auch die Tür unter der Lampe. Stehst du unten auf ihr, fällt Licht in die Grube: Dein Tritt trocknet, bricht durch das Blatt und fällt auf die zweite Platte darunter. Von jetzt an hält er die Tür für dich auf. Die beiden anderen Echos hängst du an die Flecken über den Dornen.
- **Strafe:** Sackgasse auf der Platte. Wer ohne Brücke über die Flecken geht, fällt in die Dornen.
- **Art:** nicht_zurueckholen
- **Kennzahlen:** 10x9, par 3, ink 3, Länge 11, Minimallösungen 1, Zustände 525, tödliche Schritte 228, route_danger 2, Sackgassen 0.42, verlorene Tinte 43, Falle (`trap: 3,3`): nein, Mechaniken: kaffee, lampe, nass, papier, platte, spikes
- **Lösung:** `R T3,3 R R R T6,4 R T7,4 R R R`

### w03_12_04

```
##########
########l#
########z#
#*..S....E
##.###~#.#
##.#####.#
########p#
########^#
##########
```

- **Idee:** Die Presse ist der Lampenschirm, und sie blinkt: Wirf deinen Tritt, solange das Licht brennt. Dein Wurf macht es aus.
- **Irrweg:** Der Spieler wartet mit dem Wurf, bis die Presse geschlossen und die Grube dunkel ist, und wirft einen Schritt früher. Sein Wurf öffnet sie wieder: Das Echo trocknet im Licht und bricht durch das Blatt, bevor er am Rand steht.
- **Gedanke:** Jeder Zug schaltet die Presse um. Steht sie offen, schließt dein Wurf sie: Dein Echo liegt weich im Dunkeln. Mit dem Schritt darauf geht das Licht an, mit dem Schritt hinüber bist du fort, bevor es durchbricht. Die Pfütze davor füllst du mit dem anderen Echo.
- **Strafe:** Tod in den Dornen unter dem Blatt. Wer in die offene Pfütze tritt, stirbt.
- **Art:** zeit
- **Kennzahlen:** 10x9, par 2, ink 2, Länge 7, Minimallösungen 1, Zustände 195, tödliche Schritte 30, route_danger 1, Sackgassen 0.41, verlorene Tinte 2, Falle (`trap: 8,3`): nein, Mechaniken: lampe, nass, papier, pfuetze, presse, spikes
- **Lösung:** `R T6,3 R R T8,1 R R`

### w03_12_05

```
#########
####l####
#ED....H#
####j##H#
###S...H#
####PDD##
#####^^##
#########
```

- **Idee:** Die Lücke ist der Lampenschirm: Im Dunkeln ist dein Echo der Deckel über der Platte, im Licht ihr Gewicht. Öffne das Fenster zuletzt und von oben.
- **Irrweg:** Der Spieler stopft zuerst die Lücke unter der Lampe, weil er Licht für sein Echo will. Jetzt trocknet jedes Echo in der Mulde sofort, drückt die Platte, und die Brücke dahinter klappt weg, bevor er hinüber ist.
- **Gedanke:** Weich liegt das Echo auf der Platte, ohne sie zu drücken: Über diesen Deckel und die Brücke kommst du zur Leiter. Oben gehst du über die Lücke zurück bis vor die Tür und gibst ihr erst dann dein zweites Echo. Das Licht fällt durch den Boden, das Echo unten trocknet und hält die Tür für dich auf. Es bleibt im Licht zurück.
- **Strafe:** Sackgasse vor der offenen Brücke. Wer zu Fuß durch die Mulde geht, drückt die Platte selbst und fällt hinter ihr in die Dornen; wer die Lücke von der falschen Seite öffnet, steht vor dem Loch.
- **Art:** reihenfolge
- **Kennzahlen:** 9x8, par 2, ink 2, Länge 13, Minimallösungen 1, Zustände 1286, tödliche Schritte 88, route_danger 0, Sackgassen 0.33, verlorene Tinte 176, Falle (`trap: 4,3`): unloesbar, Mechaniken: lampe, leiter, nass, platte, spikes, zahnluecke
- **Lösung:** `T4,4 R R R R U L L L L T4,3 L L`

## w03_13 „Randnotizen“ (bonus)

Zustände 738 / 498 / 992 (Median 738), Sackgassen-Anteil Median 0.53.

### w03_13_01

```
#########
#....####
#.SB.####
#.##.####
#.##.####
#.##c####
#.##.####
#...P..DE
##~~##~##
#########
```

- **Idee:** Das Netz hält auch den Block: Park ihn am Fleck, geh unter ihm durch und zieh ihm von drüben das Echo weg.
- **Irrweg:** Der Spieler schiebt den Block zuerst in den Schacht, wie er es beim Fleck im Schacht gelernt hat. Der Block fällt durch den Fleck bis auf die Platte und versperrt dort den niedrigen Gang; von links lässt er sich nur von der Platte herunterschieben.
- **Gedanke:** Was am Fleck klebt, trägt auch den Block. Wirf dein Echo über die Schulter des Blocks in den Schacht und schieb ihn hinterher: Er bleibt auf dem Echo liegen, hoch über dem Gang. Jetzt gehst du links hinunter, füllst die beiden Pfützen, gehst unter ihm hindurch und holst von rechts das Echo zurück. Der Block fällt hinter dir auf die Platte, und du hast die Tinte für die letzte Pfütze wieder.
- **Strafe:** Mit dem Block im Gang reicht die Tinte nicht für die Platte und drei Pfützen: Sackgasse. Wer dem Block nachspringt, wenn er schon auf der Platte liegt, sitzt im Schacht auf ihm fest; wer das Echo schon von links zurückholt, hat den Block vor sich statt hinter sich. In den offenen Pfützen stirbt man.
- **Art:** stuetze
- **Kennzahlen:** 9x10, par 3, ink 3, Länge 15, Minimallösungen 1, Zustände 738, tödliche Schritte 141, route_danger 4, Sackgassen 0.88, verlorene Tinte 0, Falle (`trap: m4,2`): unloesbar, Mechaniken: block, kaffee, pfuetze, platte
- **Lösung:** `T4,1 R L L T2,7 R T3,7 R R R S4,5 T6,7 R R R`

### w03_13_02

```
##########
#####.S###
#..#*.####
#P....####
###c#p####
###^#.####
#####.####
#####...DE
#####c~~##
#####^####
##########
```

- **Idee:** Das Blatt fängt dich, der Fleck fängt dein Echo: Erst trägt dich das Blatt zur Platte, dann reißt du es auf und springst ins Netz.
- **Irrweg:** Der Spieler wirft sein Echo in den Schacht, bevor er springt, wie er es vom Netz am Fleck kennt. Es bricht durch das Blatt und bleibt tief unten am Fleck hängen. Springt er hinterher, fällt er durch das Loch am Gang mit der Platte vorbei.
- **Gedanke:** Das Blatt hält dich, aber kein Echo; der Fleck hält dein Echo, aber nicht dich. Spring zuerst: Du landest auf dem Blatt vor dem oberen Gang. Dort hängst du eine Brücke an den Fleck, legst ein Echo auf die Platte und holst die Brücke zurück. Erst dann wirfst du auf das Blatt: Es reißt, dein Echo hängt am Fleck, und du springst hinterher. Unten füllst du die erste Pfütze und holst dir das Netz für die zweite.
- **Strafe:** Der Gang mit der Platte ist von unten nicht mehr zu erreichen: Sackgasse vor der Tür. Wer oben ohne Brücke über den Fleck geht, fällt in die Dornen; wer die Brücke hängen lässt, dem fehlt unten ein Echo. In den offenen Pfützen stirbt man.
- **Art:** reihenfolge
- **Kennzahlen:** 10x11, par 3, ink 3, Länge 16, Minimallösungen 1, Zustände 498, tödliche Schritte 243, route_danger 7, Sackgassen 0.53, verlorene Tinte 48, Falle (`trap: 5,2`): unloesbar, Mechaniken: kaffee, papier, pfuetze, platte, spikes
- **Lösung:** `L L T5,1 T3,3 L T1,2 R S3,4 R T6,7 R S5,8 T7,7 R R R`

### w03_13_03

```
#########
#.SB..###
###j#..DE
###P...##
###~##~##
#########
```

- **Idee:** Der Block ist der Deckel über der Lücke, und unter ihr liegt die Pfütze: Schieb ihn weg, füll durch die Lücke, dann kommt er von der Seite auf die Platte.
- **Irrweg:** Der Spieler stopft die Lücke unter dem Block, wie er es zweimal gelernt hat, damit der Block auf die Platte fällt. Unter der Platte liegt eine Pfütze: Der Block versinkt.
- **Gedanke:** Erst muss die Pfütze voll sein, und an sie kommst du nur durch die Lücke. Schieb den Block von ihr herunter und weiter in den Schacht. Dann öffnest du die Lücke und wirfst durch das Loch: Die Pfütze wird Boden. Spring dem Block nach, füll von seinem Rücken aus die Pfütze neben ihm und schieb ihn von rechts auf die Platte.
- **Strafe:** Ohne Block reicht die Tinte nicht für Lücke, zwei Pfützen und die Platte: Sackgasse. Wer auf der Lücke steht, während er sie stopft, in das offene Loch tritt oder vom Block in die offene Pfütze steigt, stirbt. Wer selbst durch das Loch springt, steht auf der falschen Seite des Blocks.
- **Art:** umdeutung
- **Kennzahlen:** 9x6, par 3, ink 3, Länge 13, Minimallösungen 1, Zustände 992, tödliche Schritte 153, route_danger 1, Sackgassen 0.46, verlorene Tinte 0, Falle (`trap: 3,2`): unloesbar, Mechaniken: block, pfuetze, platte, zahnluecke
- **Lösung:** `R R T3,1 T3,2 R T6,2 R L L R R R R`
