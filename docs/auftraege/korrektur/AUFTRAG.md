# Auftrag: Korrekturen nach dem ersten Spielen am Gerät

Stand: Grafikpaket, Nachtrag und Wurf/Echo sind eingebaut. Dieser Auftrag behebt Fehler
in den gelieferten Grafiken (Teil A und B) und setzt Kikis Rückmeldungen vom iPhone um
(Teil C). Die Bilder unter `vorschau/` zeigen, wie es gemeint ist, und werden nicht ins
Spiel übernommen.

## Regeln für diesen Lauf

- `puzzle_rules.gd`, Solver und Raumdateien bleiben unberührt. Einzige mögliche Ausnahme
  ist Punkt C6 (Brocken), und nur unter der dort genannten Bedingung.
- Nach jedem Teil committen, `flow_test` und Parity-Check fahren. Bei Rot anhalten.
- Kein Zug wird langsamer. Alte Bilder ins Archiv.
- **Bleibt ausdrücklich, wie es ist:** das Aussehen der Stacheln (schwarz mit roten
  Spitzen), die roten Kritzel in Welt 1, die rote Randlinie der Karten, der rote
  Stempel-Skin. Daran nichts ändern.
- Screenshots erst am Ende, keine Bildraten-Messung, kurzer Bericht.

---

## Teil A: Grafiken ersetzen

Gleiche Dateinamen wie im Spiel, außer wo anders vermerkt.

1. **`objekte/zahnluecke.png`** (2 Bilder zu 144). Das alte Bild zeigte das Gegenteil
   der Regel. Neu: Bild 1 = zu und fest, ein Zahn fehlt (blau gestrichelt). Bild 2 =
   offen und begehbar, das gebundene Echo sitzt als grauer Zahn unten in der Reihe.
2. **`erklaerkarten/`**: `werfen`, `steigen`, `riss`, `presse`, `zahnluecke` neu.
   Dazu die Texte anpassen (höchstens 12 Wörter je Karte):
   - werfen: „Zieh von Inky zum Ziel und lass los.“
   - presse: „Offen und rot schraffiert: Wer hineingeht, wird zerdrückt.“
   - undo: „Unten: links ein Schritt zurück, rechts Raum neu.“
   - platte: Zusatz „… solange Inky, Echo oder Block daraufsteht.“
   - punkte: „Hier wirfst du nur auf Ringe oder Pfützen.“
   `LEGEND.md` an den drei im letzten Bericht genannten Stellen nachziehen.
3. **`effekte/spritzer_landung.png`, `spritzer_tod.png`**: waren am Bildrand
   abgeschnitten. Neue Bildgrößen und der Ursprungspunkt stehen in `effekte/meta.json`
   (`ursprung` = der Punkt im Bild, der auf Inkys Füße bzw. Mitte gehört).
4. **`karte/welt_1.png` bis `welt_3.png`**: nichts berührt mehr den Bildrand. Auf der
   Weltkarte so setzen, dass kein Klecks einen Weltnamen überdeckt.
5. **`knoepfe/`**: kompletter Satz, ersetzt alle Knopf-Bilder. Neu: jede Form hat ihr
   eigenes Gedrückt-Bild (`..._gedrueckt.png` mit derselben Nummer), die Form springt
   beim Antippen nicht mehr. Neu: siebte runde Form `knopf_rund_7`. Damit hat jede der
   sieben runden Aufgaben ihre eigene Form.
6. **`icons/zurueck_*.png`, `neustart_*.png`**: sauber neu gezeichnet. Im Level-HUD
   mittig auf dem Knopf ausrichten und prüfen, dass nichts vom Symbol über den Knopf
   hinausragt.
7. **`skins/leuchtstift/`**: alle Streifen neu, der Leuchtrand liegt jetzt innen in der
   Figur, nichts wird mehr abgeschnitten.

## Teil B: Echo

1. **Neues trockenes Echo** (`echo/echo_spawn.png`, `echo_dry.png`,
   `echo_dissolve.png`): hell, rissig, mit papierhellem Rand und dünner dunkler Kante,
   wie eingetrocknete Tinte, die aufplatzt. Es unterscheidet sich jetzt klar vom
   verblassten Inky. Inkys Verblassen bleibt unverändert.
2. **Echos spiegeln den Skin.**
   - Farb-Skins: Das trockene Echo wird in der Skin-Farbe getönt. Vorschlag:
     Farbe = Skin-Farbe, aufgehellt und halb mit Weiß gemischt, als `modulate` auf die
     neuen Echo-Bilder. Bei „Tinte“ bleibt es grau. Der papierhelle Rand soll hell
     bleiben, wenn das nur mit einem kleinen Shader geht, dann so.
   - Stil-Skins: Jeder Stil-Ordner unter `skins/<stil>/` hat jetzt eigene Streifen für
     `throw`, `suck`, `ink_shot`, `echo_spawn`, `echo_dry`, `echo_dissolve`. Damit wird
     Inky beim Wurf nicht mehr kurz zur schwarzen Figur, und das Echo sieht aus wie der
     Skin in getrocknet.
   - Nasse Echos (Welt 3) nutzen weiter das letzte nasse Bild von `echo_spawn` des
     jeweiligen Skins.
3. **Inky schwebt nicht mehr über dem Echo.** Steht Inky auf einem Echo, wird er so
   viel tiefer gezeichnet, dass seine Füße auf dem Kopf des Echos aufsitzen (rund ein
   Fünftel Zelle). Nur die Zeichnung, keine Regel. Die Tintenanzeige wandert mit und
   darf nicht mehr in der Lücke sitzen. Gilt nur für Echos, nicht für andere Objekte,
   außer dort ist dieselbe Lücke zu sehen.

## Teil C: Rückmeldungen vom Gerät (iPhone 15)

1. **Sicherer Bereich.** Oben ragen Elemente in die Kamera-Aussparung und sind nicht
   antippbar. Auf ALLEN Bildschirmen (Titel, Karten, Level-HUD, Menüs, Levelende,
   Skins, Notizen, Einstellungen) müssen alle antippbaren Elemente und Texte innerhalb
   des sicheren Bereichs liegen (`DisplayServer.get_display_safe_area()`), oben und
   unten (Home-Balken). Hintergründe dürfen weiter bis zum Rand laufen. Es muss auf
   jedem Gerät stimmen, nicht nur am iPhone 15: mit mindestens drei simulierten
   Rändern prüfen (kein Rand, 59 px oben / 34 px unten bei 393 pt Breite, 47 px oben).
2. **Levelkarte: Hintergrund scrollt mit.** Das Weltbild hinter den Leveln bewegt sich
   mit den Knoten, die Level liegen also auf dem Hintergrund. Ist der Pfad länger als
   das Bild, das Bild passend kacheln oder strecken, ohne sichtbare Naht.
3. **Levelkarte: selbst scrollen.** Mit dem Finger frei nach oben und unten ziehen, mit
   Nachlauf und weichem Anschlag an beiden Enden. Beim Öffnen steht die Karte beim
   aktuellen Level. Ein Tipp ohne Ziehen wählt weiter das Level.
4. **Skin-Auswahl im selben Stil.** `menue/hintergrund_menue.jpg` als Hintergrund für
   Skin-Auswahl und Einstellungen (und für jeden anderen Bildschirm, der noch den alten
   Hintergrund hat). Der Titel der Skin-Auswahl heißt „Skins“, nicht mehr „Farben“.
   Kein Skin-Name darf auf dunkler Schraffur liegen.
5. **Wind-Level: Wurfvorschau wie überall.** Die Vorschau zeigt in Wind-Leveln nur noch
   die Zelle, in der das Echo am Ende landet, mit derselben Markierung wie in allen
   anderen Leveln. Keine eigene Anzeige für die Verschiebung (kein zweiter Marker, kein
   Pfeil). Verschoben wird weiterhin, die Regel bleibt.
6. **Brocken und Echo sind gleich groß, verhalten sich aber verschieden.** Auf ein Echo
   kann Inky steigen, auf einen Brocken per Tipp nicht, über ein davor gesetztes Echo
   aber schon. Das wirkt falsch. Vorgehen:
   - Prüfe mit dem Solver, was passiert, wenn Inky einen Brocken genauso besteigen darf
     wie ein Echo.
   - **Wenn alle 123 Räume lösbar bleiben und kein Raum dadurch eine kürzere oder
     billigere Lösung bekommt:** Regel in `puzzle_rules.gd` UND `solver.py` gleich
     ändern, Parity-Check, `replay_all` und `playthrough_all` grün.
   - **Sonst:** Regel bleibt. Dann optisch lösen: Tippt man auf einen Brocken, läuft
     Inky hin, versucht hochzukommen und rutscht ab (kurze Bewegung, kein Zug wird
     verbraucht), und der Brocken wird sichtbar runder und glatter gezeichnet als ein
     Echo. Im Bericht die betroffenen Räume nennen.
7. **Stacheln sehen in allen Welten gleich aus.** In Welt 1 und Welt 2 unterscheiden sie
   sich derzeit. Überall dasselbe Bild, ohne Welt-Färbung und ohne Welt-Variante.
8. **Wasser braucht einen Rahmen.** Ist links oder rechts neben einer Wasserzelle
   nichts (keine Wand, kein Wasser), kommt an diese Seite ein Rahmenstück:
   `objekte/pfuetze_rand_links.png` bzw. `pfuetze_rand_rechts.png` (144 px, deckungsgleich
   über die Wasserzelle legen). Nur Zeichnung, keine Kollision.
9. **Zurück- und Neustart-Knopf im Level.** Die Symbole in der Mitte waren unsauber.
   Mit den neuen Icons aus A6 beheben und am Gerät-Maßstab prüfen.

## Nebenbei

- Die App ist von 43,5 auf 93 MB gewachsen. Die großen Hintergrund-Ebenen auf halbe
  Kantenlänge verkleinern und verlustbehaftet importieren. Ziel: unter 60 MB, ohne
  sichtbaren Unterschied am Handy. Größe im Bericht nennen.
- Inkys Zittern beim letzten Stück beachtet „Bewegung reduzieren“.

## Abschluss

- `flow_test`, Parity-Check, `smoke`, `room_flow`, `replay_all`, `playthrough_all` grün.
- Screenshots unter `docs/screenshots/korrektur/`: Titel, Level-HUD und Levelkarte je
  mit simuliertem iPhone-Rand; Levelkarte oben und unten gescrollt; Skin-Auswahl;
  ein Wind-Level mit Vorschau; Wasser mit Rahmen; Stacheln in Welt 1 und 2; Inky auf
  einem Echo; Echo in drei Farb-Skins und drei Stil-Skins; Brocken-Lösung.
- Bericht: je Punkt eine Zeile, dazu was am Brocken entschieden wurde und warum.
- iOS-Projekt neu exportieren (aktueller Stand), APK bauen. Dann Halt.
