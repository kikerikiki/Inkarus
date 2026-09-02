# Level-Katalog — Runde 3 (5 Welten, 100 Level)

Format je Zeile: `id | die EINE Idee | Mechaniken | Kennzahlen [| Mindfuck: kontraintuitive Handlung]`.
Erzwungen durch tools/solver/check_variety.py (keine doppelte Idee pro Welt) und check_curve.py.

## Welt 1 — Notizbuch

# Welt 1 (Notizbuch) — Ideenzeilen

w1_01 | Erstes Laufen: Stufen von einer Zelle steigt der Player selbst, ganz ohne Tinte | kern | par 0, score 9, depth 6, minsol 1
w1_02 | Erstes Fallen: beliebig tief hinunter ist gratis, nur hinauf braucht es etwas | kern | par 0, score 9, depth 6, minsol 1
w1_03 | Die Notiz ersetzt die zweite Statue — eine Stufe muss man selbst bauen, die andere liegt schon da | notiz, punkte | par 1, score 9, depth 4, minsol 1
w1_04 | Lehrlevel Platzierungspunkt: der Wurf geht nur auf den markierten Punkt, die Statue wird zur Stufe | punkte | par 1, score 10, depth 4, minsol 1
w1_05 | Das Rift-Paar als Abkürzung nach unten: der Riss ersetzt den ganzen Rückweg | rift, punkte | par 1, score 10, depth 4, minsol 1
w1_06 | Lehrlevel Radiergummi: die tödliche Zeile wird nicht gefüllt, sondern oben herum umgangen | radierer, punkte | par 1, score 14, depth 7, minsol 1
w1_07 | Lehrlevel Rift: wer die Rissstelle betritt, steht am Partnerriss — die Statue ist nur die Stufe dorthin | rift, punkte | par 1, score 11, depth 5, minsol 1
w1_08 | Der Block wandert auf die Platte, die Statue trägt den Player darüber | block, platte, punkte | par 1, score 10, depth 4, minsol 1
w1_09 | Zwei Punkte, eine Tinte: die Seite entscheidet, welcher Vorsprung erreichbar wird | punkte | par 1, score 14, depth 7, minsol 2
w1_10 | Lehrlevel Sticky Note: die Notiz trägt genau einmal, danach ist der Weg zurück fort | notiz, punkte | par 1, score 14, depth 6, minsol 1
w1_11 | Lehrlevel Pfütze: ein geopfertes Echo macht das Loch dauerhaft begehbar | pfuetze, punkte | par 1, score 12, depth 6, minsol 1
w1_12 | Lehrlevel Druckplatte: die Tür bleibt nur offen, solange etwas auf der Platte steht | platte | par 1, score 17, depth 7, minsol 1
w1_13 | Lehrlevel Leiter: die Leiter hängt zu hoch — eine Statue baut die fehlende Sprosse nach unten | leiter, punkte, nass | par 1, score 21, depth 10, minsol 1
w1_14 | Lehrlevel Schiebeblock: anschieben, fallen lassen, und der Schacht ist überbrückt | block, punkte | par 1, score 24, depth 6, minsol 2
w1_15 | Zwei Pfützen nacheinander: erst zuschütten, dann darüber weiterlaufen | pfuetze, punkte, nass | par 2, score 18, depth 8, minsol 1
w1_16 | Der Riss bringt nur den Player weiter — die Pfütze davor muss trotzdem zugeschüttet werden | rift, pfuetze, punkte | par 2, score 21, depth 9, minsol 1
w1_17 | Drei Pfützen, aber der verlockende Punkt über der Mauer ist eine Sackgasse | pfuetze, punkte, nass | par 4, score 35, depth 11, minsol 1 | Mindfuck: die naheliegende Statue auf der Mauer bringt nichts und muss erst wieder zurückgesaugt werden
w1_18 | Lehrlevel Ink Eater: der Fresser pendelt und frisst jede Tinte auf seiner Bahn — die Stufe entsteht hinter ihm | fresser, punkte | par 1, score 17, depth 4, minsol 1
w1_19 | Lehrlevel nass: frisch geworfene Tinte trägt noch nicht, man muss auf das Trocknen warten | nass, punkte | par 2, score 22, depth 9, minsol 1
w1_20 | Rift-Finale: hinter die Pfützen-Mauer klettern und in den Riss treten — nur der Teleport führt in die vermauerte Ziel-Kammer | pfuetze, punkte, rift | par 4, score 34, depth 10, minsol 1 | Mindfuck: der frühe Wurf auf den Punkt vor der Mauer wirkt naheliegend, verbrennt aber das eine Echo, das der Kletterweg zum Riss braucht

## Welt 2 — Wüste

# Welt 2 (Wüste) — Ideenzeilen

w2_01 | Lehrlevel Sand: Sand trägt nichts — erst ein geopfertes Echo macht ihn zu festem Boden | sand | par 1, score 15, depth 7, minsol 2
w2_02 | Lehrlevel Waage: die schwerere Schale sinkt — eigene Tinte auf die eine Seite hebt die andere zum Ausgang | scale | par 1, score 15, depth 5, minsol 1
w2_03 | Lehrlevel Wind: jeder Wurf driftet eine Zelle mit dem Wind — der Punkt ist nur die halbe Wahrheit | wind, points | par 1, score 16, depth 8, minsol 1
w2_04 | Sand gegen die Gewohnheit: nicht zufüllen, sondern als Falltür hindurchfallen | sand, points | par 1, score 16, depth 8, minsol 1
w2_05 | Lehrlevel Spikes: seitlich passierbar, aber tödlich für alles, was hineinfällt | spikes | par 1, score 18, depth 8, minsol 1
w2_06 | Nasses Echo gegen die Gewohnheit: als Schiebeklotz in die Pfütze stoßen statt als Plattform nutzen | wetpush, puddle, points | par 2, score 21, depth 9, minsol 1
w2_07 | Der Boulder ist das Gewicht: er beschwert die Schale, damit die andere zum Ausgang steigt | scale, boulder, puddle | par 1, score 23, depth 8, minsol 1
w2_08 | Der Boulder hält die Platte dauerhaft, das Echo opfert sich in die Pfütze | boulder, plate, door, puddle | par 1, score 25, depth 8, minsol 1
w2_09 | Die Leiter endet über dem Sand: oben klettern, unten die Sandlücke schließen | sand, ladder | par 1, score 27, depth 10, minsol 1
w2_10 | Erst die Tinte durch den Rift schicken, dann selbst hinterher | rift, sand | par 2, score 27, depth 12, minsol 1
w2_11 | Gegen den Wind: der Drift versetzt jeden Wurf um eine Zelle, also liegt der richtige Punkt immer eine Spalte vor der Luecke, die er fuellen soll | wind, puddle, points | par 3, score 31, depth 12, minsol 1
w2_12 | Boulder rollt bis zum Anschlag: die Platte am Ende des Weges hält die Tür offen | boulder, plate, door | par 1, score 30, depth 10, minsol 1
w2_13 | Die Sticky Note über den Dornen trägt genau einmal — der Rückweg ist gesperrt | note, spikes | par 1, score 31, depth 8, minsol 1
w2_14 | Wind und Sand zugleich: der Drift entscheidet, welche Sandzelle sich füllt | wind, sand | par 2, score 34, depth 9, minsol 2
w2_15 | Der Boulder öffnet die Falltür im Boden — folge ihm in die Tiefe | boulder, plate, door | par 1, score 36, depth 9, minsol 1
w2_20 | Das Sandtor: der Sand oben ist kein Weg, sondern ein Koeder — die Treppe muss unten aus vier Echos wachsen | sand, puddle, points, stack | par 4, score 49, depth 10, minsol 1 | Mindfuck: den verlockenden Punkt neben dem Sand NICHT bewerfen, sondern das erste Echo in die Pfuetze am Boden opfern
w2_17 | Waagentreppe: die Schalen sind nicht der Aufzug, sondern der Boden — vier Echos bauen die Stufen ueber die Pfuetze zwischen den Schalen | scale, points, puddle, stack | par 4, score 39, depth 14, minsol 1 | Mindfuck: den einzigen erreichbaren Punkt oben NICHT bewerfen, sondern erst hinabsteigen und die Treppe von unten nach oben setzen
w2_19 | Notiz im Treibsand: die Sticky Note traegt genau einmal, also muss die ganze Treppe stehen, bevor der Fuss sie beruehrt | note, sand, points, puddle, stack | par 4, score 49, depth 12, minsol 1 | Mindfuck: nicht auf die rettende Notiz zusteuern, sondern zuerst das unterste Echo in die Pfuetze werfen und die Notiz bis zuletzt unbetreten lassen
w2_18 | Der Sandschacht: das nasse Echo wird nicht bestiegen, sondern seitlich in den Schacht geschoben, damit es unten als Stufe landet | puddle, wetpush, points, stack | par 4, score 49, depth 17, minsol 1
w2_16 | Leiter, Sand und Stein: der Boulder muss ueber das Sandbett rollen, bevor der Sand ihn verschluckt — die Leiter bringt nur den Spieler hinunter | ladder, sand, boulder, plate, door, stack | par 1, score 38, depth 6, minsol 1

## Welt 3 — Schreibtisch

# Welt 3 (Schreibtisch / Zeitung) — Ideenzeilen

w3_01 | Lehrlevel Lampe: der Lichtkegel trocknet ein nasses Echo sofort zur tragfähigen Statue | lamp | par 1, score 30, depth 15, minsol 1
w3_02 | Lehrlevel dünnes Papier: es trägt den Player, bricht aber unter der Statue — der Durchschlag fällt auf die Platte | paper, plate | par 1, score 32, depth 10, minsol 1
w3_03 | Lehrlevel Presse: die Stempel schlagen im ungeraden Takt, der Weg darunter ist nur jede zweite Aktion frei | press, ladder | par 2, score 32, depth 18, minsol 1
w3_04 | Lehrlevel Kaffeefleck: hier bleibt die Tinte über dem Loch kleben — dasselbe Echo trägt nacheinander über zwei Spalten | coffee, points | par 1, score 33, depth 21, minsol 1
w3_05 | Zwei Papierstege über der Pfütze: das Papier trägt dich, aber nicht dein Echo — die Lücken dazwischen musst du fluten | puddle, paper | par 2, score 39, depth 9, minsol 1
w3_06 | Der Riss liegt hinter dem geschwärzten Balken: erst die Tinte durch die Pfütze, dann selbst durch den Riss | rift, redacted, puddle | par 3, score 43, depth 7, minsol 1
w3_07 | Vier Echos in die nasse Zeile, aber jeder Schritt liegt unter einem Stempel im Gegentakt | puddle, press | par 4, score 44, depth 11, minsol 1
w3_08 | Die Lampe trocknet das Echo, bevor es die Pfütze erreicht — wirf so, dass es unter dem Kegel durchfällt | lamp, puddle, redacted | par 3, score 47, depth 10, minsol 1
w3_09 | Der Notizzettel trägt genau einmal: er ist der Hinweg, der Kaffeefleck muss der Rückweg sein | note, puddle, coffee | par 3, score 47, depth 10, minsol 2
w3_10 | Drei Papierstege über der Pfütze, aber die Lampe trocknet das falsche Echo zu früh fest | puddle, paper, lamp | par 3, score 48, depth 10, minsol 1
w3_11 | Der Riss verschiebt das geworfene Echo: der Fleck fängt es auf der anderen Seite auf | rift, coffee, puddle | par 3, score 49, depth 12, minsol 1
w3_12 | Die Leiter endet über dem Papier — oben klettern, unten die Pfütze schließen, ohne das Papier zu brechen | ladder, paper, puddle | par 3, score 49, depth 11, minsol 1
w3_13 | Gegen die Gewohnheit: der Schiebeblock ist keine Plattform, sondern das Gewicht, das vom Fleck fällt | block, coffee, puddle | par 3, score 49, depth 12, minsol 1
w3_14 | Der Kaffeefleck spart ein Echo: er hält die Tinte über der Pfütze, statt sie zu schlucken | puddle, coffee | par 3, score 50, depth 12, minsol 1
w3_15 | Die Leiter steht im Lichtkegel: jedes Echo trocknet sofort — Timing gibt es hier nicht, nur Reihenfolge | lamp, ladder, puddle | par 3, score 54, depth 12, minsol 1
w3_16 | Der Stempel steht neben der Leiter: klettern kostet eine Aktion, und die zählt für den Takt | lamp, ladder, press | par 3, score 54, depth 13, minsol 1
w3_17 | Balken und Stempel wechseln sich ab: jede zweite Lücke ist nur im geraden Takt betretbar | puddle, redacted, press | par 4, score 55, depth 11, minsol 1 | Mindfuck: NICHT die nächstliegende Pfützenzelle fluten — dieses Echo fehlt später unter dem zweiten Stempel und ist nicht mehr rückholbar
w3_18 | Zwischen zwei geschwärzten Balken liegt Papier — es trägt dich, aber nicht dein Echo | puddle, redacted, paper | par 4, score 57, depth 11, minsol 1
w3_19 | Der Fleck hinter dem Balken ist der einzige Halt, den die Pfütze nicht schluckt | puddle, redacted, coffee | par 4, score 58, depth 13, minsol 1 | Mindfuck: den offensichtlichen Wurf vor die Füße auslassen und stattdessen zuerst den Fleck hinter dem Balken belegen, obwohl er unerreichbar aussieht
w3_20 | Weltfinale: Stempel am Rand, Balken in der Mitte — die Reihenfolge der vier Echos ist die ganze Aufgabe | puddle, press, redacted | par 4, score 63, depth 19, minsol 1 | Mindfuck: ein Echo absichtlich unter den Stempel werfen und zerstören lassen, damit der Takt für den letzten Schritt kippt

## Welt 4 — Maschine

# Welt 4 (Maschine) — Ideenzeilen

w4_01 | Lehrlevel Zahnrad: der Takt ist geometrisch fixiert — nur ein Wurf verschiebt ihn, sonst frisst die Grube | gear | par 1, score 48, minsol 1
w4_02 | Lehrlevel Zahnluecke: ein Echo fuellt die Luecke dauerhaft — auch unter den eigenen Fuessen | gap | par 3, score 47, minsol 1
w4_03 | Lehrlevel Sperrzone: nur Nasses ueberlebt — das nasse Echo als Schild vor sich herschieben | forbidden | par 1, score 52, minsol 1
w4_04 | Zahnluecke am Zahnrad: die Luecke oeffnen, waehrend das Rad den Rueckweg taktet | gap, gear | par 3, score 60, minsol 1
w4_05 | Drei Luecken im Zickzack, jede in richtiger Reihenfolge oeffnen | gap | par 3, score 60, minsol 1
w4_06 | Magnet am Zickzackwerk: die Wurfreihenfolge gegen den Sog planen | gap, magnet | par 3, score 61, minsol 1
w4_07 | Laengere Kette gleicher Luecken: der Weg zwingt zur Treppe nach unten | gap | par 3, score 62, minsol 1
w4_08 | Mindfuck: die naechstliegende Luecke ist die falsche — sie bindet das Echo, das fuer den Abstieg fehlt | gap | par 4, score 71, minsol 1, trap 1,2
w4_09 | Mindfuck: der Sog des Magneten lockt zum falschen ersten Wurf, der das Budget verbraucht | gap, magnet | par 4, score 71, minsol 1, trap 1,2
w4_10 | Mindfuck: die offensichtliche Randluecke ist eine Sackgasse fuer das gebundene Echo | gap | par 4, score 71, minsol 1, trap 1,2
w4_11 | Mindfuck: der letzte naheliegende Griff bindet das Echo, das den Ausgang oeffnen muss | gap, magnet | par 4, score 71, minsol 1, trap 1,2
w4_12 | Langer Serpentinenschacht: vier erzwungene Abstiege in genau einer Reihenfolge | gap | par 3, score 72, minsol 1
w4_13 | Serpentine mit Magnetzug: jeder Abstieg gegen den Sog getaktet | gap, magnet | par 3, score 72, minsol 1
w4_14 | Tiefer Fall durch den ganzen Block: der Weg kreuzt sich nie doppelt | gap | par 3, score 72, minsol 1
w4_15 | Steile Serpentine mit Magnet: die Bahn zwingt zum vollen Querlauf je Etage | gap, magnet | par 3, score 72, minsol 1
w4_16 | Kehrschacht: der Abstieg wechselt jede Etage die Seite | gap | par 3, score 72, minsol 1
w4_17 | Radkette mit Magnet: langer eindeutiger Faden durch die Maschine | gap, magnet | par 3, score 72, minsol 1
w4_18 | Fallwerk: jede Luecke traegt genau einmal, dann ist der Rueckweg zu | gap | par 3, score 72, minsol 1
w4_19 | Zugkette mit Magnet: der Sog haelt die Reihenfolge starr | gap, magnet | par 3, score 72, minsol 1
w4_20 | Maschinenherz: der laengste Schacht, ein einziger Loesungsfaden bis zum Ausgang | gap | par 3, score 72, minsol 1

## Welt 5 — Leuchtturm

# Welt 5 - Wasser/Leuchtturm: Ideenzeilen (Reihenfolge = Dateiname)

w5_01 | Lehrlevel Tintensauger: V frisst beim ersten Betreten 1 Tinte | sauger, wet | leicht
w5_02 | Lehrlevel Pfuetzen-Furt: jedes Echo in einer Pfuetze ist fuer immer weg | pfuetze, wet | leicht
w5_03 | Ein Sauger, ein Zahnrad taktet die Abstiegsspalte | sauger, zahnrad, pfuetze, wet
w5_04 | Ein Sauger im Pfad zieht die letzte Tinte ab | sauger, pfuetze, wet
w5_05 | Gespiegelte Furt, der Wurf driftet dem Sauger entgegen | sauger, wind, pfuetze, wet
w5_06 | Zwei Sauger takten den Abstieg gegeneinander | sauger, pfuetze, wet
w5_07 | Gespiegelte Doppelmole, die Gischt schiebt jeden Wurf | sauger, wind, pfuetze, wet
w5_08 | Die zwei Sauger sitzen auf getrennten Ebenen | sauger, pfuetze, wet
w5_09 | Die Lampe trocknet ein nasses Echo sofort - Timing der Brueckenteile | sauger, lamp, pfuetze, wet
w5_10 | Der Magnet an der Wand zerrt an den Statuen der Fahrrinne | sauger, magnet, pfuetze, wet
w5_11 | Das Zahnrad sperrt die Abstiegsspalte im ungeraden Takt | sauger, zahnrad, pfuetze, wet
w5_12 | Mindfuck: der bequeme Erstwurf auf die naechste Pfuetze verbrennt das Budget | sauger, pfuetze, wet | Mindfuck: kontraintuitiver Erstwurf
w5_13 | Der Magnet unten reisst getrocknete Bruecken wieder ein | sauger, magnet, pfuetze, wet
w5_14 | Das Zahnrad an der Kaimauer taktet den letzten Sprung | sauger, zahnrad, pfuetze, wet
w5_15 | Mindfuck: der Erstwurf landet in der Magnetlinie und wird zerrissen | sauger, magnet, pfuetze, wet | Mindfuck: kontraintuitiver Erstwurf
w5_16 | Der Magnet mitten im Becken diktiert die Wurffolge | sauger, magnet, pfuetze, wet
w5_17 | Gespiegelte Furt im Rueckenwind, jeder Wurf traegt eine Zelle weit | sauger, wind, pfuetze, wet
w5_18 | Mindfuck: der bequeme Erstwurf am Magnet vorbei kostet das Budget | sauger, magnet, pfuetze, wet | Mindfuck: kontraintuitiver Erstwurf
w5_19 | Drei Sauger, ein Budget: die Reihenfolge ist alles | sauger, pfuetze, wet
w5_20 | Mindfuck: das teure Echo fuer den zweiten Sauger opfern statt zuerst zu queren | sauger, pfuetze, wet | Mindfuck: kontraintuitiver Erstwurf
