# Auftrag Lauf T3: Nachbesserung Welt 4, dann Welt 2 „Wüste“ (Wut)

Grundlage: `MASTERPLAN_TRAUER.md` (Teil 3 und Teil 8), dein Bericht `lauf_t2.md` und
Kikis Spieltest von Welt 4. Die Regie hat alle 41 Räume von Welt 4 mit deinem Solver
nachgerechnet: keine Abweichung. T2 ist abgenommen.

Der Lauf hat zwei Teile. Erst Teil A fertig und grün, dann Teil B. Wo dieser Auftrag
dem Masterplan widerspricht, gilt dieser Auftrag. Nichts aus T4 bis T7 vorziehen.

Das Spielprinzip bleibt: Rätsel mit einer klaren Idee je Raum, teilweise schwer, volle
Sorgfalt wie in Lauf A.

## Teil A: Welt 4 nachbessern

### A1. Antworten auf deine sieben Fragen

| Nr | Frage | Entscheidung |
|---|---|---|
| 1 | Alte Spielstände | Eine Welt, in der schon ein Level geschafft ist, bleibt offen. Die Kette 3 → 4 → 5 gilt nur für Welten ohne geschafftes Level. |
| 2 | Wolke langsamer | Nein. Die Wolke bleibt, wie sie ist. Die verlangte Kette entfällt. |
| 3 | Brocken und Weichpapier | Ja: Ein rollender Brocken reißt jedes Weichpapier, über das er rollt, und fällt hinein. |
| 4 | Ansage des Dunkels | Ja, in Stufen (A3). |
| 5 | Abschlussraum | Recht so. Die Stille reicht über den Siegbildschirm. |
| 6 | Echo hält die Wolke auf | Gewollt. |
| 7 | Türen als Klappe in 03_03 | Bleibt. |

### A2. Aus Kikis Spieltest

1. **Nass schieben muss erklärt werden.** Kiki hat nicht von selbst gemerkt, dass man ein
   Echo im Regen schieben kann.
   - Eigene Erklärkarte „Nass schieben“ vor w04_03_01, mit Bild der Mechanik.
   - w04_03_01 so bauen, dass der Raum nichts anderes verlangt als diesen einen Schub,
     mit Tipp oben in der Mitte beim ersten Betreten.
   - Darstellung: Steht Inky neben einem nassen Echo, zeigt es einen kleinen Pfeil in
     Schubrichtung (wie die Pfeile an den Strichen).
2. **Die Dunkelheit muss schon im ersten Raum eine Gefahr sein.** In w04_11_01 hat die
   Lösung 5 Züge, der Ausgang wird nach 12 dunkel. Das ist Kulisse.
   - w04_11_01 neu bauen: Die Lösung hat höchstens einen Zug Luft. Das Dunkel nimmt
     während der Lösung mindestens zwei Zellen, die der Spieler gerade verlassen hat.
   - Er bleibt Lehrraum (keine Falle nötig, eine Idee: „lauf, sie kommt“), aber wer
     einen Zug verschenkt, verliert.
   - Im ganzen Level 11 soll der Regen mehr sein als eine offene Spalte, oder das Level
     hat keinen Regen. Selbst entscheiden und begründen.
3. **Level 12, Raum 1 bis 4 sind zu leicht.** Neu bauen oder verschärfen.
   - Jeder der vier Räume: Länge mindestens 9, Zustände über dem Median der Welt.
   - Jeder verbindet mindestens zwei Mechaniken so, dass keine nur Kulisse oder Frist ist
     (das betrifft vor allem 12_03).
   - Zusammen kommen Haken, Weichpapier, Löschblatt, Wolke und Dunkelheit je mindestens
     einmal vor.
   - Die vier Räume sind nach Gewicht die schwersten der Welt (Warnungen A1 und A5 von
     `check_rooms` verschwinden).
   - **w04_12_05 bleibt unverändert.** Der Raum gefällt.
4. **Der Haken sieht unfertig aus** und **das nasse Echo ist nicht gut von einem
   trockenen und von Inky zu unterscheiden.** Neue Grafik in A3.

### A3. Neue Grafik für Welt 4

In `grafik_welt4/objekte/` (144 px je Bild, `meta.json` dabei, Vorschau liegt bei):

| Datei | Bilder | Zweck |
|---|---|---|
| `haken` | 2 | Ersetzt den alten Haken. Bild 0 leer, Bild 1 belastet. |
| `echo_nass_form` | 4, Schleife | **Ersetzt den Echo-Sprite, solange das Echo nass ist.** Weiße Form: mit der Skin-Farbe einfärben. Durchscheinend, der Umriss schwimmt. |
| `echo_nass_auflage` | 4, Schleife | Liegt über `echo_nass_form`: Tropfen, Lache, Glanz. Nicht einfärben. Die alte Auflage `echo_nass` entfällt. |
| `dunkel_stufe` | 4 | Auf der Zelle, die als nächste dunkel wird. Bild 3 = der nächste Zug frisst, Bild 2 = noch zwei Züge, und so weiter. Bei `dark: k` die letzten k Bilder benutzen. In der letzten Stufe pulsiert zusätzlich `dunkel_ansage` wie bisher. |
| `regenschleier` | 3 | Ersetzt den alten, deutlich stärker. |

Dazu:

- **Tod und Skin:** `tod_regen` und `tod_dunkel` sind als schwarzer Inky gezeichnet. Mit
  demselben Verfahren einfärben, das die Skins für Inky benutzen. Geht das mit den
  Streifen nicht, im Bericht sagen, was die Regie liefern muss.
- Die Platzhalterbilder der Karten `haken` und `wolke` neu aufnehmen, sodass Echo und
  Wolke ganz im Bild sind.

### A4. Prüfung von Teil A

- Alle geänderten Räume mit voller Sorgfalt, `check_rooms` 0 Fehler.
- Welt 1 bis 3 und Welt 5 unverändert, alle übrigen Räume von Welt 4 unverändert in
  Lösung, par und Länge (Zahlen nennen). Ausnahme: Räume, die durch A1 Punkt 3 anders
  rechnen, im Bericht einzeln nennen.

## Teil B: Welt 2 „Wüste“ (Wut)

Vollständig beschrieben in `MASTERPLAN_TRAUER.md`, Teil 3, und in
`KONZEPT_WELT2_WUT.md` (liegt bei). Kurz:

### B1. Regeln (Masterplan 3.1)

- **Rissige Wand:** Erst in `LEGEND.md` prüfen, was „Riss“ heute tut, und im Bericht
  nennen. Gebraucht: eine feste Zelle, die nur ein rollender oder fallender Brocken
  zerschlägt. Sie wird für immer Luft, der Brocken bleibt dabei stehen.
- **Glut:** brennende Bodenzelle. Fest, tötet Inky, der auf ihr steht. Frisst sich alle
  zwei Aktionen in die Bodenzellen links und rechts, die gebrannte Zelle wird Luft. Ein
  Echo, das auf ihr landet, löscht sie und ist verloren, die Zelle bleibt fest und
  verkohlt. Wand ohne freie Zelle darüber, Wasser und Verbranntes halten sie auf, Sand
  brennt nicht.
- Regelfälle und Paritätsräume für beide, auch für: Glut unter Block, Glut unter Brocken,
  Glut neben Sand, Glut und Wind, Brocken durch zwei rissige Wände hintereinander.

### B2. Räume (Masterplan 3.2)

- Drei bestehende Level durch Glut-Level ersetzen: ein Lehrlevel, eines mit Sand, eines
  mit Wind. Die drei schwächsten nach `check_challenge` vorschlagen und begründen. Die
  ersetzten Räume parken, nicht löschen.
- Rissige Wände in zwei bis drei Brocken-Level, ohne deren Idee zu zerstören.
- **Abschluss neu, fünf Räume:** jeder enger und heißer. Im letzten brennt der Boden,
  und der Ausgang wird erst erreichbar, wenn eine bestimmte Stelle weggebrannt ist: Die
  Lösung verlangt, die Glut an einer Stelle **nicht** zu löschen. Eindeutige Lösung,
  echte Falle (zu früh gelöscht). Lehre aus Welt 4: Der Abschluss muss nach Gewicht das
  schwerste Level der Welt sein.
- **Bonuslevel als Rückfall ins Leugnen:** ein Raum aus Welt 1, Grundriss unverändert, in
  der Optik von Welt 1, mitten in Welt 2. Dazu zwei Räume, die ihn mit Mechaniken von
  Welt 2 fortsetzen.
- Erklärkarten für Glut und rissige Wand. Jede Regel, die der Spieler nicht von selbst
  sieht, bekommt eine Karte oder einen Tipp (Lehre aus A2 Punkt 1).

### B3. Gefühl (Masterplan 3.3, nur Darstellung, nur Welt 2)

Wurf 20 Prozent schneller, größerer Spritzer, Spritzfleck an der Wand dahinter. Nach
einem Fall kurzes Wackeln. Presse und Brocken wackeln doppelt so stark. Beim Tod
zerplatzt Inky. Beim Neustart brennt das Bild vom Rand her weg. Alles hält sich an
„Bewegung reduzieren“.

### B4. Grafik für Welt 2

In `grafik_welt2/` (Vorschau liegt bei):

- `objekte/`: `glut_ruhig`, `glut_lodert`, `glut_frisst`, `glut_geloescht`, `verbrannt`
  mit `meta.json`.
- `hintergrund/`: drei Ebenen mit Brandlöchern und Rußspuren, ersetzen die alten.
- `wand/`: `w2_sandstein_voll` und `w2_sandstein_linien`, ersetzen die alten.
- `karte/welt_2.png`: neues Weltbild.
- Rissige Wand: Platzhalter (die Wandkachel mit einem dunklen Riss), bis die Regie
  liefert.
- Ton: Slots `ember` und `crack` anlegen, stumm.
- Geschichte: Plätze für sechs Fetzen (Level 1, 3, 5, 7, 9, 12) und die Bildfolge am
  Ende anlegen, leer.

## Bericht und Abgabe

Halt nach diesem Lauf. Bericht `lauf_t3.md` wie T2, getrennt nach Teil A und Teil B:

- was fertig ist, was nicht
- Teil A: die geänderten Räume von Welt 4 mit denselben Spalten wie in T2
- Teil B: Tabelle aller Räume von Welt 2 (neu, geändert, unverändert), mit Größe,
  Länge, par, Tinte, Zuständen, Falle, Muster, Rechenzeit
- Auslegungen im Wortlaut, vor allem zur Glut (Reihenfolge je Aktion) und zum Riss
- Regeln, die sich als schlecht erweisen, mit Beleg und Vorschlag
- zwei Fragen besonders: Ist die Glut mit Takt 2 planbar oder nur hektisch? Trägt „nicht
  löschen“ den letzten Raum, oder findet der Spieler die Lösung aus Versehen?
- Tests: alles grün, Welt 1, 3 und 5 unverändert (Zahlen nennen)

In die Abgabe-Zip `handoff/lauf_t3.zip`: Bericht, alle Raumdateien und Level-Dateien von
Welt 2 und Welt 4, `solver.py`, `solutions.json`, `LEGEND.md`, Bilder je Mechanik und je
neuem oder geändertem Raum, `APK.txt`.
