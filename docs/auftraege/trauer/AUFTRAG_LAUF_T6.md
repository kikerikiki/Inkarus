# Auftrag Lauf T6: Welt 1 und was sich durchs ganze Spiel zieht

Grundlage: `MASTERPLAN_TRAUER.md` (Teil 2, Teil 7 und Teil 8) und dein Bericht
`lauf_t5.md`. Die Regie hat alle 41 Räume von Welt 5 mit deinem Solver nachgerechnet:
keine Abweichung. T5 ist abgenommen.

**Geparkt bleiben:** die Fragen aus T4 und T5 und Kikis Spieltest. Sie kommen danach als
ein Bündel. Nichts davon in diesem Lauf umsetzen. Welt 2 bis 5 in Räumen und Regeln nicht
anfassen.

Wo dieser Auftrag dem Masterplan widerspricht, gilt dieser Auftrag. Nichts aus T7
vorziehen (keine Texte, keine Story-Bilder).

## 0. Arbeitsweise

Wie in `CLAUDE.md`, „Arbeitsweise mit Subagents“. Es gibt in diesem Lauf keine neue Regel.

- **raum-bauer** + **raum-pruefer** nur für Teil A2 (ein Raum).
- **darstellung** in zwei parallelen Strängen: Teil A1, A3, B2, B3, B5 (Bilder) und
  Teil C (das Bild von Welt 5).
- Ein dritter Strang für B6 bis B9 (Geschichte, stumme Szenen, Stille, Karten). Er
  braucht Spiel-Code und darf das starke Modell nehmen.
- Danach test-laeufer und `/abgabe t6`.

## Teil A: Welt 1 „Notizblock“ (Leugnen)

### A1. Halbe Zeichnungen

`grafik/welt1/halbe_zeichnung_1.png` bis `_4.png`, je 1290×2796, Bleistift auf
durchsichtigem Grund. Sie liegen über dem Raumhintergrund und unter dem Spielfeld.

| Level | Stufe |
|---|---|
| 1 bis 3, Bonus | 1 (fast fertig gezeichnet) |
| 4 bis 6 | 2 |
| 7 bis 9 | 3 |
| 10 bis 12 | 4 (die meisten Linien brechen ab) |
| letzter Raum des Abschlusses | keine Zeichnung |

### A2. Der letzte Raum des Abschlusses: eine fast leere Seite

- Neu bauen. Ein echtes Rätsel mit genau einer kürzesten Lösung, volle Sorgfalt.
- So wenig Wand wie möglich: weniger Innenwand als jeder andere Raum von Welt 1. Der Rand
  bleibt.
- Nur Mechaniken aus Welt 1. Der bisherige Raum wird geparkt.
- Alle anderen 40 Räume von Welt 1 bleiben in Lösung, par und Länge unverändert.

### A3. Blässe

Inky wird heller, je mehr Tinte er geworfen hat: in Welt 1 bis 0,4, in allen anderen
Welten nur bis 0,85. Prüfen, ob das schon so ist, sonst einbauen.

## Teil B: Was sich durchs ganze Spiel zieht (Masterplan Teil 7)

### B1. Umstellung auf fünf Welten

Ist seit T1 gemacht. Nur prüfen und im Bericht bestätigen: Zähler, Skin-Schwellen
(Verhältnis zu 195 Sternen), Audio-Ordner, Abspann. Was fehlt, nachziehen.

### B2. Inkys Merkmale je Welt

Eine Ebene über dem Skin, Bilder in `grafik/inky/` (`meta.json` nennt Größe und Anker):

| Welt | Merkmal | Umsetzung |
|---|---|---|
| 1 | starke Blässe beim Werfen | A3 |
| 2 | angesengter Umhang, Spritzer bei jedem Schritt | Shader: unteres Drittel des Sprites mit Rauschen angekohlt (dunkelbraun, ausfransend). Bei jedem Schritt `w2_spritzer` am Fußpunkt. |
| 3 | Klebestreifen am Umhang | `w3_klebestreifen`: Bild 0 ab Level 1, Bild 1 ab Level 7 |
| 4 | Träne, nasser Umhang | `traene_inky` unter dem Auge. Shader: Umhang etwas dunkler mit leichtem blauem Glanz. Alle 1 bis 2 s fällt `w4_tropfen` vom Saum. |
| 5 | Träne, weicher Rand | `traene_inky`. Shader: Rand des Sprites 1,5 px weich. |

- Die Träne erscheint mit der Bildfolge am Ende von Welt 3 und bleibt danach in jedem
  Menü (Weltkarte, Skin-Auswahl, Levelauswahl).
- Die Lage der Träne folgt dem Auge. Wie (fester Versatz je Animation und Blickrichtung
  oder anders) selbst entscheiden, mit Bildern aus jeder Animation belegen.
- Alle Merkmale folgen der Skin-Farbe, außer Träne und Klebestreifen.

### B3. Tod und Neustart

| Welt | Tod | Bild |
|---|---|---|
| 1 | verblassen | im Code: in 0,35 s durchsichtig, leicht größer |
| 2 | zerplatzen | gibt es |
| 3 | zerknittern | `grafik/tod/tod_knitter` (neu, 8 Bilder) |
| 4 | zerfließen, im Dunkel schließen | gibt es |
| 5 | in einen Strich übergehen | gibt es |

- Jeder Tod unter 0,4 s, dann sofort der neue Raum.
- **Kein Todeszähler, kein Vorwurf, nirgends.** Falls es einen gibt (Anzeige, Statistik,
  Text), entfernen.
- Ein Zug zurück bleibt.

### B4. Bonuslevel sind Rückfälle

Prüfen und bestätigen: Welt 1 unverändert, Welt 2 Leugnen, Welt 3 Wut, Welt 4 Verhandeln,
Welt 5 Depression.

### B5. Levelauswahl

Jede Welt zeigt ihren Stand als Bild. Die Knoten bleiben Tippflächen.

| Welt | Bild |
|---|---|
| 1 | `grafik/auswahl/w1_heft_00` bis `_13`: je geschafftem Level eine Kritzelei, unten rechts bleibt die Seite immer leer |
| 2 | `w2_rolle_00` bis `_13`: brennt von unten weiter |
| 3 | die Kraniche aus T4, bleibt |
| 4 | `w4_blatt_00` bis `_13`: wird vom Rand her dunkler |
| 5 | das Bild aus Teil C |

Die Zahl ist die der geschafften Level der Welt, der Bonus zählt mit. Wo das Bild sitzt
(Kopf der Levelauswahl oder hinter den Knoten), selbst entscheiden. Es darf keinen Knoten
verdecken.

### B6. Geschichte: nur die Plätze

Prüfen, dass alle Plätze da sind und als Platzhalter erkennbar („[Fetzen 2.3]“):

- **30 Fetzen**, 6 je Welt, am Ende von Level 1, 3, 5, 7, 9 und 12.
- **6 Bildfolgen ohne Text.** Die Zahl der Bilder je Folge steht in `story.json`, nicht
  im Code. Stand der Regie:

| Folge | Wo | Bilder |
|---|---|---|
| `intro` | vor Welt 1 | 4 |
| `welt1` | Ende Welt 1 | 3 |
| `welt2` | Ende Welt 2 | 2 |
| `welt3` | Ende Welt 3 | 2 |
| `welt4` | Ende Welt 4 | 4 |
| `finale` | Ende Welt 5 | 5 |

Bilder 900×1560, je eins pro Bildschirm, Tipp blättert weiter. Platzhalter: ein leeres
Blatt mit der Nummer.

### B7. Stumme Szenen

Ein neues System (Masterplan 7.6): ein Moment im Raum, den der Spieler nicht steuert,
höchstens 3 Sekunden, mit einem Tipp überspringbar, je Spielstand nur beim ersten Mal. Er
ändert nie den Zustand des Rätsels. Eine Datei je Szene (Raum, Auslöser, Schritte: Figur
schaut, Figur bewegt sich, Objekt spielt Animation, Pause).

Die 16 Szenen, mit Anpassungen an den heutigen Stand:

| Welt | Wo | Szene |
|---|---|---|
| 1 | Level 1, Raum 1 | Inky schaut nach oben aus dem Bild. Dann ist er steuerbar. |
| 1 | erstes Level mit dem Tintenfresser | Der Tintenfresser frisst ein Echo. Inky weicht zurück. |
| 1 | Level 12, letzter Raum | Die leere Seite. Inky bleibt kurz stehen. |
| 2 | Level 1, Raum 1 | Inky tritt gegen einen Stein. |
| 2 | Level 2 (erste rissige Wand) | Der Brocken zerschlägt die Wand. Inky schaut auf die Trümmer. |
| 2 | Level 12, letzter Raum | Nach dem Brand dreht sich Inky zum Ausgang um. |
| 3 | Level 5, Raum 1 | Der Frosch taucht auf, blinzelt, wirft Inky ein Stück nach vorn. |
| 3 | Level 8, Raum 1 | Der Frosch sitzt tiefer und blinzelt langsam. |
| 3 | Level 12, Raum 4 | Der Frosch taucht ab. Ringe im Wasser. (Nach dem dritten Wurf, nicht am Anfang.) |
| 3 | Level 12, Raum 5 | Inky schaut auf die leere Stelle. |
| 4 | Level 1, Raum 1 | Inky bleibt im Regen stehen, bevor man ihn steuern kann. |
| 4 | Level 9, Raum 1 | Die Wolke erscheint und rückt über ihn. |
| 4 | Level 12, Raum 5 | Das Dunkel erreicht Inky und schließt sich. Die Träne leuchtet. (Am Ende, als Teil des Siegs.) |
| 5 | Level 2, Raum 2 | Inky tippt das alte Echo an und schüttelt den Kopf. |
| 5 | Level 6, Raum 1 | Der Koi kommt ans Ufer und wartet. |
| 5 | Level 12, Raum 5 | Vor dem leeren Blatt schaut Inky nach oben wie in Welt 1. Dann ist er steuerbar. |

Wo eine Szene im heutigen Raum nicht geht (etwa kein Koi in Level 6, Raum 1), den nächsten
passenden Raum desselben Levels nehmen und im Bericht nennen.

### B8. Stille

Eine Funktion: Die Musik blendet in 0,5 s aus und nach einem Ereignis wieder ein. An fünf
Stellen:

| Welt | Wann |
|---|---|
| 1 | im letzten Raum (leere Seite) |
| 2 | nach dem Brand im letzten Raum, bis zum Ausgang |
| 3 | sobald der Frosch weg ist, bis zum Ende der Welt |
| 4 | im letzten Raum (Dunkel), schon gebaut |
| 5 | vor dem ersten Strich im letzten Raum |

### B9. Kleinigkeiten

- **Erklärkarten:** alle prüfen. Bild zuerst, darunter ein sachlicher Satz, höchstens
  zwölf Wörter. Kein Satz nennt ein Gefühl oder eine Phase der Trauer.
- **Tintenfresser und Dunkelheit** sind dasselbe Motiv: Der Tintenfresser in Welt 1
  bekommt Farbe und ausfransenden Rand der Dunkelheit aus Welt 4 (Farbe `#100e18`, Rand
  wie `dunkel_rand`). Ton später gleich.
- Ton-Slots, die noch fehlen, stumm anlegen.

## Teil C: Das Bild von Welt 5, neu

Das Bild aus T5 trägt nicht: in 41 Räumen liegen beim Sieg nur 19 Striche, 17 Räume
haben gar keinen Pinselpunkt. Neu: Das Bild zeigt alles, was der Spieler in einem Raum
hergibt, nicht nur die Striche.

### C1. Was gespeichert wird

Beim Sieg in einem Raum von Welt 5, je Raum, nochmal spielen überschreibt:

- **Weg:** Inkys Zelle nach jeder Aktion, mit der Startzelle.
- **Echos:** jede Zelle, in der ein Echo zur Ruhe kam (nach Wurf, Fall, Schub), einmal je
  Zelle, mit `bleibt` (liegt beim Sieg noch dort).
- **Striche:** jeder Strich, der im Lauf entstand, mit `bleibt` (liegt beim Sieg noch).
- **Träne:** Zelle, wenn eingesammelt.

Spielstand-Version 6, mit Umstellung: Aus Version 5 werden die gespeicherten Striche als
bleibende Striche übernommen, Weg und Echos bleiben leer. Test dazu.

### C2. Lage

- `grafik/bild/bild_v2_lage.json`: Blatt 1290×7098, je Raum `x`, `y` (linke obere Ecke
  des Raums im Blatt), `zelle` (Pixel je Zelle). Unten Level 1, dann aufwärts. Der Bonus
  liegt nach Level 10 (er kommt über den geheimen Ausgang von Level 10), dann Level 11,
  der Abschluss in zwei Bändern und ganz oben das offene Blatt.
- Die Vorlage aus T5 (`vorlage.png`) auf die neue Höhe strecken und mit 25 Prozent zeigen.
- Die Knoten sitzen am linken oder rechten Rand ihres Bandes und verdecken nichts.
- `felder.json` aus T5 entfällt.

### C3. Stil

Genau nach `grafik/bild/bild_v2.py` (Vorgabe, in Python mit cairo) und dem Beispiel
`bild_v2_beispiel.jpg`. Es ist mit den gespeicherten Lösungen aus T5 gerechnet
(`striche_w05.json` hat dieselbe Form wie C1 und dient als Testdaten).

| Teil | Wie |
|---|---|
| Weg | geglättet (Chaikin, 3 Durchgänge), Pinsellinie aus 3 Borsten, Breite 0,16 Zelle, in der Mitte am dicksten, Deckkraft 0,5 |
| Echo, bleibt | Tupfen mit Hof, Radius 0,34 Zelle, Deckkraft 0,9 |
| Echo, geholt | Tupfen mit Hof, Radius 0,26 Zelle, Deckkraft 0,28 |
| Strich, bleibt | kräftiger Pinselstrich, Breite 0,42 Zelle, Deckkraft 0,95 |
| Strich, weggewischt | derselbe Strich, Deckkraft 0,18 |
| Träne | warmer Lichthof, Radius 1,4 Zellen |

- Keine Wände, keine Rahmen.
- Zufall je Raum fest aus der Raumkennung, damit dasselbe Spiel dasselbe Bild gibt.
- Einmal in eine Textur rechnen (beim Öffnen der Levelauswahl, wenn sich etwas geändert
  hat), nicht in jedem Bild.
- Das Ende (T5 4.3) zeigt dieses Bild.

### C4. Prüfen

- Mit `striche_w05.json` muss das Bild im Spiel dem Beispiel gleichen (Bild davon
  beilegen).
- Einmal alle Räume über die echte Siegeslogik durchspielen und das fertige Bild
  beilegen.
- Ein Raum zweimal gespielt mit verschiedenen Lösungen: nur die zweite bleibt.

## Bericht und Abgabe

Halt nach diesem Lauf. Bericht `lauf_t6.md` wie T5:

- **Spieltest-Liste für Kiki** ganz oben, höchstens zehn Punkte
- welcher Subagent was gemacht hat, Rückläufe
- was fertig ist, was nicht, was nur geprüft wurde (B1, B4, B6)
- der neue letzte Raum von Welt 1 mit Tabelle wie immer
- Liste der 16 stummen Szenen: Raum, Auslöser, Dauer, wo verschoben
- Auslegungen im Wortlaut, vor allem zur Lage der Träne und zur Stille
- zwei Fragen besonders: Ergibt das neue Bild nach einem echten Durchspielen etwas, das
  man anschauen will? Stören die stummen Szenen den Fluss, wenn man schnell spielt?
- Tests: alles grün, Welt 2 bis 5 in Räumen unverändert, Welt 1 bis auf A2 unverändert
  (Zahlen nennen), Kikis Spielstand unverändert

In die Abgabe-Zip `handoff/lauf_t6.zip`: Bericht, Raum- und Level-Dateien von Welt 1,
`solver.py`, `solutions.json`, `LEGEND.md`, `story.json`, die Szenen-Dateien, Bilder je
Merkmal, Tod, Levelauswahl und Szene, das fertige Bild, `APK.txt`.
