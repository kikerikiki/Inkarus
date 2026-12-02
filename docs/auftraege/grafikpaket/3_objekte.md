# Fallen und Objekte (Fassung 2)

Streifen mit 144 x 144 px pro Bild, ein Bild ist eine Zelle (im Spiel auf 72 px
skalieren). Bildzahl, fps und Schleife stehen in `meta.json`. Reine Darstellung, keine
Regeländerung. Zeichen in Klammern = Zellzeichen aus `LEGEND.md`.

## Tödlich

| Datei | Bilder | Wofür |
|---|---|---|
| `stacheln.png` (`^`) | 6, Schleife | Zittern leicht, rote Spitzen, Glanz wandert drüber. |
| `radiergummi.png` (`x`) | 6, Schleife | Roter Radiergummi rubbelt hin und her, Krümel fliegen. |
| `pfuetze_wasser.png` (`~`) | 8, Schleife | Wellen und aufsteigende Blasen. Kein Rot. Die mit Tinte gefüllte, sichere Pfütze bleibt wie bisher. |
| `presse_ruhe.png` (`z`) | 4, Schleife | Presse oben, zittert. |
| `presse_schlag.png` (`z`) | 6, einmal | Fährt runter (Bild 4 = Aufschlag) und wieder hoch. **Hängt am Takt:** bei jedem ungeraden Takt abspielen, nicht an einem Ereignis. Im Zug davor zittert sie stärker, damit man den Schlag kommen sieht. |
| `gefahr_rand.png` | 4, Schleife | Roter Strichrand um die Zelle. Zusatz für tödliche Zellen, die sonst nicht eindeutig sind. NICHT auf die Pfütze legen. |

## Mechanik

| Datei | Bilder | Wofür |
|---|---|---|
| `tuer_auf.png` (`D`/`F`) | 6, einmal | Tür fährt nach OBEN auf, rückwärts schließt sie. Gruppe 2 über `modulate` einfärben. |
| `druckplatte.png` (`P`/`Q`) | 4, einmal | Senkt sich, leuchtet im letzten Bild. Gruppe 2 in derselben Farbe wie ihre Tür. |
| `leiter.png` (`H`) | 1 | Senkrecht kachelbar. |
| `schiebeblock.png` (`B`) | 1 | Rutscht per Code. |
| `brocken.png` (`O`) | 6, Schleife | Roll-Animation, nur abspielen solange er rollt, Richtung links = rückwärts. |
| `waage_schale.png`, `waage_kette.png` (`<` `>`) | je 1 | Schale, darüber die Kette senkrecht gekachelt. |
| `rift.png` (`R`) | 8, Schleife | Wirbel dreht sich. Der Partner dreht in die Gegenrichtung (rückwärts abspielen). |
| `zahnluecke.png` (`j`) | 2 | Bild 1 leer, Bild 2 mit gebundenem Echo gefüllt. |
| `lampe.png` (`l`) | 1 | Lampe oben in der Zelle. |
| `lichtkegel.png` | 4, Schleife | Unter der Lampe senkrecht kacheln bis zum ersten Hindernis, flackert leicht. |
| `wurfpunkt.png` (`o`) | 6, Schleife | Pulsiert. |

## Untergrund

| Datei | Bilder | Wofür |
|---|---|---|
| `sand.png` (`a`) | 6, Schleife | Körner rieseln, nichts hält. |
| `sand_fest.png` | 1 | Sand mit versunkener Tinte, fester Boden. |
| `kaffeefleck.png` (`c`) | 1 | Der Fleck. |
| `kaffeefleck_klebt.png` | 4, einmal | Abspielen, wenn Tinte hängen bleibt. |
| `duennes_papier.png` (`p`) | 3 | Bild 1 heil, Bild 2 Riss (kurz zeigen, wenn es bricht), Bild 3 gebrochen. |
| `sticky_note.png` (`N`) | 4 | Bild 1 heil, Bild 2 löst sich (sobald Inky draufsteht), Bild 3 und 4 fällt ab. |

## Ziel und Sammeln

| Datei | Bilder | Wofür |
|---|---|---|
| `ausgang.png` (`E`) | 6, Schleife | Heller Bogen, Pfeile laufen nach oben. |
| `ausgang_geheim.png` (`X`) | 6, Schleife | Riss im Papier, schimmert kurz blau. Klein und ruhig, aber sichtbar. |
| `fetzen.png` (`*`) | 8, Schleife | Papierstück mit Tintentropfen, Glanz zieht drüber. Schweben macht der Code. |
| `tintenfass.png` (`i`) | 2 | Bild 1 voll, Bild 2 leer nach dem Einsammeln. |

## Einbau

- Diese Bilder ersetzen die bisherigen Grafiken und gezeichneten Platzhalter dieser
  Objekte in allen drei Welten.
- Rot heißt überall und nur "tödlich". Blau heißt "gut für dich".
- Schleifen der tödlichen Zellen laufen immer, versetzt gestartet (Startbild aus der
  Zellposition), damit nicht alle im Takt zucken.
- Animationen laufen parallel zum Spielzug, der Zug wartet nicht. Eingaben puffern.
- Mit "Bewegung reduzieren": Schleifen auf Bild 1, einmalige Animationen bleiben.
- Nicht enthalten, weil in keinem Raum verbaut: Lichtfalle, Sperrzone, Zahnrad, Magnet,
  Förderband, Tintensauger, Klebestreifen, Tintenfresser, Redacted. Die bleiben wie sie
  sind.

## Abnahme

- Screenshot je Objekt im Spiel unter `docs/screenshots/objekte/`, dazu ein Raum mit
  Stacheln, Radiergummi, Pfütze und Presse nebeneinander.
- In allen drei Welten prüfen: Hebt sich jede tödliche Zelle klar vom Hintergrund ab?
- flow_test und Parity-Check grün. Dann Halt.
