# Grafik für Welt 3 „Origami“ und Welt 4 „Tuschebild“

Ersetzt die Platzhalter aus Lauf A. Aufbau und Formate wie im Grafikpaket der ersten
Welten. Reine Darstellung, keine Regeländerung. Die Bilder unter `vorschau/` zeigen, wie es
gemeint ist.

Gemeinsam: Objekt-Streifen haben 144 x 144 px pro Bild (eine Zelle, im Spiel auf 72 px),
Bildzahl und fps stehen in `objekte/meta.json`. Hintergründe 1290 x 2796 in drei Ebenen
mit denselben Parallaxe-Faktoren wie in Welt 1 und 2 (0,03 / 0,08 / 0,16), Ebene 3 nie über
dem Spielfeld. Rot heißt nur „tödlich“, Blau „gut für dich“, Gold ist dem Licht
vorbehalten.

## welt3_origami/

### objekte/

| Datei | Bilder | Wofür |
|---|---|---|
| `faltboden.png` (`U`/`W`) | 4, einmal | Bild 1 gefaltet (gestrichelter Umriss, Zelle ist Luft), Bild 4 aufgefaltet und fest. Vorwärts beim Auffalten, rückwärts beim Wegklappen. Bewusst hell und neutral: Gruppe 1 und 2 über `modulate` in der Farbe ihrer Platte, dazu das Gruppenzeichen wie bei Türen. |
| `papierschiff.png` (`b`) | 4, Schleife | Schaukelt. Liegt deckungsgleich über der Wasserzelle. Bei der Fahrt gleitet es weich mit Inky, nicht in Zellsprüngen. |
| `faltfrosch.png` (`(` `)`) | 4, einmal | Schaut nach rechts, für `(` spiegeln. Bild 1 Ruhe, 2 duckt sich, 3 schnellt, 4 federt aus. Abspielen, wenn etwas geschleudert wird. Ist der Bogen blockiert, kurz nur Bild 2. |
| `faltfrosch_blinzeln.png` | 4, einmal | Blinzeln in Ruhe: offen, halb, zu, halb, danach zurück auf Bild 1 von `faltfrosch.png`. Zufällig alle 3 bis 5 Sekunden abspielen, jeder Frosch mit eigenem Zufall. Nie während des Schleuderns. Rein optisch, keine Regel hängt daran, im Solver nicht abbilden. |
| `schere.png` (`L` in Welt 3) | 4 | Bild 1 offen und harmlos. Bild 2 = schnappt bei der NÄCHSTEN Aktion zu (zittert, rote Striche). Bild 3 schnappt, Bild 4 zu und tödlich. |
| `seidenpapier.png` (`p` in Welt 3) | 3 | heil, Riss, gerissen. Wie das dünne Papier. |
| `faecher.png` | 4, Schleife | Steht am Raumrand auf der Seite, von der der Wind kommt. Weht nach rechts, für Wind nach links spiegeln. |
| `kranich.png` | 1 | Deko, hängt an einem Faden. Sparsam im Raum, nie auf einer Zelle mit Spielelement. |
| `spur_w3.png` | 1 | Die Spur des Ersten in Welt 3: zerdrückte Faltfigur mit Tintenfleck. Nur Deko. |

### Rest

- `hintergrund/w3_1_hinten.jpg`, `w3_2_mitte.png`, `w3_3_vorne.png`
- `wand/w3_falt_voll.png` (deckend) und `w3_falt_linien.png` (nur Knicklinien), 256 px,
  nahtlos. Als `wall_fill_texture` wie in den anderen Welten.
- `karte/welt_3.png` (900 px): Weltbild für die Weltkarte.
- `boss/boss_w3_kraniche.png`: Zusatzebene für Level 12, „Tausend Kraniche“.
- `erklaerkarten/`: `faltboden`, `schiff`, `schiff_stopp`, `frosch`, `frosch_wurf`,
  `schere`.

## welt4_tusche/

### objekte/

| Datei | Bilder | Wofür |
|---|---|---|
| `pinselpunkt_rechts.png` (`e`, gespiegelt `w`) | 4, Schleife | Der Punkt, der blaue Pfeil zeigt die Strichrichtung. |
| `pinselpunkt_hoch.png` (`n`) | 4, Schleife | Strich nach oben. |
| `strich_waagerecht.png` | 3 Kacheln | Bild 1 Anfang (an der Quelle), Bild 2 Mitte (beliebig oft), Bild 3 Ende. Nach links gespiegelt. Bei einer einzigen Zelle nur Bild 3. Der Strich zieht sich beim Entstehen in etwa 0,25 s von der Quelle her auf (Maske aufziehen) und verschwindet beim Zurückholen in 0,15 s zur Quelle hin. |
| `strich_leiter.png` | 3 Kacheln | Bild 1 unten, Bild 2 Mitte, Bild 3 oben. |
| `koi.png` (`C`) | 6, Schleife | Gefalteter Papierfisch. Schwimmt nach rechts, für links spiegeln. Liegt über der Wasserzelle, der Rücken ist die Trittfläche. Gleitet weich von Zelle zu Zelle. Die Blickrichtung ist die Schwimmrichtung. |
| `bambus.png` (`Y`) | 3 Kacheln | Bild 1 Spross, Bild 2 Halm (beliebig oft), Bild 3 Spitze. Beim Wachsen schiebt sich die Spitze eine Zelle hoch. |
| `bambus_waechst_gleich.png` | 2, Schleife | Statt der Spitze, wenn der Bambus bei der NÄCHSTEN Aktion wächst. Nicht zeigen, wenn er gedeckelt oder ausgewachsen ist. |
| `laterne.png` (`l` in Welt 4) | 1 | Papierlaterne. Der Lichtkegel darunter ist der bestehende. |
| `siegel_ruhe.png`, `siegel_schlag.png` (`z` in Welt 4) | 4 Schleife, 6 einmal | Wie die Presse: hängt am Takt, bei ungeradem Takt bleibt es unten. Im Zug davor stärker zittern. |
| `spur_w4.png` | 1 | Die Spur des Ersten in Welt 4: trockener Fleck in Helmform mit Goldrand. Nur Deko. |

### Rest

- `hintergrund/w4_1_hinten.jpg`, `w4_2_mitte.png`, `w4_3_vorne.png`. Oben im Hintergrund
  liegt das warme Leuchten der Lampe, es bleibt in allen Leveln sichtbar.
- `wand/w4_tusche_voll.png` und `w4_tusche_linien.png`: Wände sind breite schwarze
  Pinselstriche. Die Tuschekante des Wandzeichners darf hier rauer sein als in den anderen
  Welten.
- `karte/welt_4.png`: Rollbild mit Bergen.
- `boss/boss_w4_lampe.png`: für das Finale, alles dunkel, nur der Lichtkegel der Lampe.
  Der Kegel darf langsam atmen.
- `erklaerkarten/`: `pinsel`, `pinsel_hoch`, `pinsel_weg`, `pinsel_nass`, `koi`, `bambus`.

## Was beide Welten von anderswo nehmen

Platten, Türen, Wasser, Stacheln, Leiter, Block, Ausgang, Fetzen, Echo, Effekte und
Menüs: die bestehenden Grafiken, unverändert. Stacheln sehen in allen Welten gleich aus.

## Lesbarkeit prüfen

- **Welt 4:** Wände, Inky und Striche sind alle schwarz. Der Tuschestrich muss sich von
  einer Wand unterscheiden lassen (ausgefranster Rand, trockenes Ende) und Inky sich von
  beidem (Papierrand um Inky wie auf den Karten, falls nötig).
- **Welt 3:** Faltboden gefaltet gegen aufgefaltet muss auf einen Blick klar sein, auch
  in beiden Gruppenfarben.
- Koi und Schiff sehen sich als Trittfläche ähnlich: Der Koi bewegt sich, das Schiff nie.

## Abnahme

- Je Mechanik ein Screenshot im Raum, je Welt ein voller Raum und das Boss-Level, die
  Weltkarte mit vier Welten. `flow_test` und Parity-Check grün. Dann Halt.


Hinweis: die Sammelbilder `vorschau/objekte_welt3.jpg` und `vorschau/erklaerkarten.jpg` zeigen den Frosch noch mit den alten Augen. Gültig sind die Dateien in `welt3_origami/` und `vorschau/frosch_blinzeln.jpg`.