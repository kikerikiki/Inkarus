# Level-Übersicht

Pro Level eine Zeile: Nummer, Name, par, Budget, Mechaniken und **die eine
Idee, die es lehrt**. Konnte diese Zeile nicht ohne Wiederholung geschrieben
werden, ist das Level rausgeflogen (siehe REBUILD_LOG, Phase 5).

Alle Werte sind Solver-verifiziert (`tools/solver/verify_all.sh`, grün).
par = minimale gleichzeitig verbrauchte Echos. Kürzeste Lösung in Aktionen.

## Welt 1 — Notizbuch (Wände, Lücken, tödliche Zellen, Platten, Türen)

| # | Name | par | ink | Mechanik | Die eine Idee |
|---|---|---|---|---|---|
| 1 | Der erste Wurf | 1 | 2 | throw, climb | Tippe eine Zelle: dein Echo wird zur Stufe. |
| 2 | Wieder flüssig | 1 | 2 | suck, climb | Eine Statue kann zurückgesaugt und neu geworfen werden. |
| 3 | Türsteher | 1 | 2 | plate, door | Eine Statue auf der Platte hält die Tür dauerhaft offen. |
| 4 | Über den Riss | 1 | 1 | deadly, drop, recycle | Nimm dein Echo wieder mit, bevor du springst — unten kommst du nicht mehr ran. |
| 5 | Turmbau | 3 | 4 | stack | Echos landen auch auf Echos: baue Treppen. |
| 6 | Teile dein Budget | 2 | 3 | plate, door, climb | Zwei Aufgaben, zwei Echos — die Reichweite entscheidet, was verloren ist. |
| 7 | Türen sind Böden | 2 | 3 | trapdoor, plate | Eine Tür im Boden ist eine Falltür — öffnen heißt fallen. |
| 8 | Wurf aus der Höhe | 2 | 3 | vantage, groups | Von oben wirfst du weiter: kauf dir Höhe für die Sichtlinie. |
| 9 | Nimm es wieder mit | 1 | 1 | door, recycle | Saug die Statue DURCH die offene Tür — die Tür bleibt offen, solange du drinstehst. |
| 10 | Erst das Echo, dann du | 2 | 3 | trapdoor, order, deadly | Schick die Statue vor: sie landet, wo du zerschellen würdest. |
| 11 | Fallende Statuen drücken auch | 2 | 3 | trapdoor, chain | Eine fallende Statue drückt die Platte, die du nie erreichst. |
| 12 | Ein Echo, zwei Jobs | 4 | 5 | dualuse, stack | Eine Statue kann gleichzeitig Schalter UND Stufe sein. |
| 13 | Alles muss mit | 3 | 3 | recycle, stack | Ohne Recycling reicht das Budget nicht: hol den Türwächter zurück und verbau ihn. |
| 14 | Unten links | 2 | 3 | trapdoor, groups, recycle | In der Türöffnung stehend saugst du den Riegel hinter dir weg. |
| 15 | Aussichtsturm | 3 | 4 | stack, vantage, plate | Bau dir den Turm, von dem aus der entscheidende Wurf erst möglich wird. |
| 16 | Statuenregen | 3 | 4 | trapdoor, stack, order | Stapel auf der geschlossenen Falltür — der ganze Turm fällt aufrecht hindurch. |
| 17 | Mit einem einzigen Echo | 1 | 2 | recycle, mastery | Ein einziges Echo trägt dich den ganzen Berg hoch — wenn du es immer wieder holst. |
| 18 | Hohe Mauer, hoher Turm | 3 | 4 | stack, climb | Von der Mauerkrone kannst du deine eigene Treppe diagonal zurücksaugen. |
| 19 | Mauer und Wächter | 3 | 4 | stack, plate, door | Hinter der Mauer wartet die zweite Aufgabe — wirf sparsam davor. |
| 20 | Die doppelte Mauer | 4 | 5 | stack, finale | Zwei Mauern, ein Vorrat: alles, was Welt 1 gelehrt hat, in einem Zug geplant. |

## Welt 2 — Schreibtisch (+ Pfützen)

Gewählte Zusatzmechanik: **Pfützen** (`~`). Ein Echo, das hineingerät, füllt
die Pfütze dauerhaft zu festem Boden — das Budget bleibt verbraucht, Zurücksaugen
unmöglich. Begründung: Pfützen kontern gezielt die Kernerkenntnis aus Welt 1
(alles ist rückholbar) und machen aus dem Puzzle eine Ökonomie-Frage:
Was gebe ich für immer her, was behalte ich flüssig?

| # | Name | par | ink | Mechanik | Die eine Idee |
|---|---|---|---|---|---|
| 1 | Nasse Füße | 1 | 2 | puddle | Ein geopfertes Echo wird zu festem Boden. |
| 2 | Es bleibt drin | 2 | 3 | puddle, climb | Gefüllte Pfützen lassen sich nicht zurücksaugen — geplant ist geplant. |
| 3 | Tiefes Wasser | 2 | 3 | trench | Ein Graben braucht eine Füllung pro Zelle. |
| 4 | Regenrinne | 2 | 3 | trapdoor, puddle | Wasser unter Deckeln erreichst du nur durch den Schacht. |
| 5 | Treppe im Wasser | 3 | 4 | puddle, stack | Erst füllen, dann draufbauen: Wasser ist ein Fundament. |
| 6 | Pflastersteine | 2 | 3 | puddle, recycle | Die Kletterstatue wird nach dem Aufstieg zum zweiten Pflasterstein. |
| 7 | Regen ins Wasser | 3 | 4 | trapdoor, puddle, stack | Durch dasselbe Loch: erst die Füllung, dann die Stufe darauf. |
| 8 | Wasser blockt Sicht | 3 | 3 | puddle, door | Gefüllte Pfützen sind Mauern — auch für deine Saug-Sichtlinie. |
| 9 | Opfere das Werkzeug | 1 | 1 | door, recycle, puddle | Dieselbe Tinte öffnet erst die Tür und wird dann zur Brücke. |
| 10 | Nicht jede Pfütze will gefüllt werden | 1 | 2 | trap | Manche Pfützen sind Köder — der Weg führt oben drüber. |
| 11 | Erst fluten, dann springen | 2 | 3 | order, drop | Flute die Landezone, BEVOR du abspringst. |
| 12 | Du musst nicht hinüber | 2 | 3 | throw, plate | Nicht du musst über das Wasser — nur dein Echo. |
| 13 | Steigendes Wasser | 2 | 3 | trapdoor, puddle | Füllen hebt den Boden im Schacht an: du landest höher. |
| 14 | Der Rückweg ist geflutet | 3 | 4 | trapdoor, puddle | Der Ausgang liegt hinter zwei Fluten — rationiere rückwärts. |
| 15 | Trockendock | 3 | 4 | puddle, stack, climb | Der Turm an der Mauer steht auf einer gefüllten Pfütze. |
| 16 | Wirf hinüber, geh zurück | 2 | 3 | throw, groups | Der Fernwurf über das Wasser öffnet die Tür neben dir. |
| 17 | Wasser ist eine Stufe | 2 | 3 | puddle, recycle, mastery | Eine Füllung im Hang ersetzt eine ganze Statue der Kletterkette. |
| 18 | Über Mauer und Meer | 4 | 5 | stack, puddle | Von der Mauerkrone aus flutest du das Land, das du nicht sehen konntest. |
| 19 | Der Turm im Wasser | 5 | 6 | stack, puddle, finale | Das große Bauwerk: Fundament fluten, Turm stapeln, Treppe anlegen. |
| 20 | Inkarus | 3 | 4 | alles, finale | Beide Welten in einem Bild: Riegel oben setzen, Regen opfern, trocken ankommen. |
