# Raum-Review Welt 3 (Schreibtisch)

Stand 27.11.2026. Alle 41 Räume wurden über Eingabe-Ereignisse gespielt
(`playthrough_all.gd`: alle drei Welten, 39 Level, 123 Räume, 2204 Aktionen,
0 Fehler) und jede Lösung als Spur gelesen (`room_lab.py --trace`). Am Gerät
hat niemand gespielt.

## Die sechs schwächsten Räume, und was an ihrer Stelle steht

| Raum (alt) | Warum schwach | Ersatz |
|---|---|---|
| w03_03_03 „Spring hinterher, und nimm dein Echo mit zur nächsten Lücke“ | Zweimal dasselbe hintereinander, keine Entscheidung. | **„Die Platte ist eine Finte: der Fleck über ihr fängt jedes Echo ab, aber er ist die Stufe über die Tür.“** Zwei Echos, die Tür bleibt zu. |
| w03_04_02 „Zwei Aufgaben: im Schatten schieben, im Licht die Stufe“ | Die Lampe war nicht nötig; ohne sie löst man den Raum genauso, nur mit Warten. | **„Im Licht wird dein Echo sofort fest: geh unter dem Dach hindurch und schieb es von der dunklen Seite.“** Die Lampe steht jetzt im Weg. |
| w03_06_03 „Zwei Lücken: eine zum Ausgang, eine zum Tropfen“ | War nur ein Behälter für den Tropfen. | **„Zähl deine Tinte: der kurze Weg oben kostet zwei Echos für immer, und unten wartet noch die Pfütze.“** Zwei Wege, einer ist zu teuer. Der Tropfen des Levels liegt jetzt in Raum 2. |
| w03_07_03 „Im Takt über die eine Presse, am Fleck über die andere“ | Der Wurf an den Fleck dreht den Takt von selbst; der Satz versprach mehr, als der Raum verlangt. | Level 7 hat neu als Raum 2 **„Dein Echo am Fleck ist eine Brücke, auch für den Block: schieb ihn hinüber bis unter das Dach.“** Das ist die Umkehrung von Raum 1 (dort fällt der Block durch den Fleck). Die Flecken-Treppe ist jetzt Raum 3. |
| w03_13_01 „Zeitzünder durchs Fenster“ | Verband nur zwei bekannte Räume (w03_09_02 und w03_11_03), sechs Aktionen. | **„Die Falltür ist zwei Felder breit: stell dich auf sie, bevor du zündest.“** |
| w03_13_03 „Vom Punkt übers Papier schieben“ | Für ein Bonuslevel zu leicht und dem Abschlusslevel-Raum w03_12_03 zu ähnlich. | **„Das Papier hält den Block aus, dein Echo nicht: er ist die Stufe, und über dein Echo steigst du auf ihn.“** |

Vor dem Durchspielen hatte ich schon 15 Räume umgebaut, weil Welt 3 zu
leicht war (Mittel 40,0, weniger als Welt 2). Die meisten haben eine zweite
Stufe bekommen, bei der dasselbe Echo noch einmal gebraucht wird. Das steht
im `REBUILD_LOG.md`.

## Schwach, aber nicht ersetzt

- **w03_12_01** (erster Raum des Abschlusslevels): derselbe Gedanke wie die
  Lampen-Einführung. Er muss die Sonderregel des Levels zeigen und hat dafür
  jetzt eine eigene Erklärkarte („Dauernass“). Ersetzt habe ich ihn nicht.
- **Das Abschlusslevel ist nicht das schwerste Level der Welt** (Mittel 45,6;
  Level 9 bis 11 liegen bei 50). Die Sonderregel trägt, die Räume sind kurz.
- **w03_08_02** (Keller unter dem Papier): hübsch, aber die Reihenfolge ist
  erzwungen.
- **w03_02_03** und **w03_06_02**: beide „erst Stufe, dann zurückholen, dann
  für immer abgeben“. Derselbe Gedanke mit anderer Mechanik.
- **Die Presse** (Level 5, w03_08_01): Schritte zählen ist die schwächste
  Art von Rätsel in diesem Spiel. Wer falsch zählt, stirbt und zählt neu. Ob
  das am Handy Spaß macht, weiß ich nicht.
- **Die Zeitzünder-Räume** (w03_09_02, w03_09_03, w03_13_01) verlassen sich
  darauf, dass man in w03_01_02 gemerkt hat: nasse Tinte drückt keine Platte.
  Das steht auf keiner Karte.
- **Tropfen**: sieben der dreizehn sind Umwege von zwei bis vier Schritten
  (Level 1, 2, 4, 5, 8, 12 und 13), keine andere Lösung.

## Was am Gerät zuerst geprüft werden sollte

- **w03_03_01 und w03_05_01 haben unten ein offenes Loch** (man fällt aus dem
  Raum). Die Regel gab es schon, benutzt wird sie hier zum ersten Mal. Ob das
  als Abgrund lesbar ist, habe ich nicht gesehen.
- **w03_05_01 hat Wurfweite 2** statt 3, damit das Echo in der Einführung
  der Presse nicht verloren gehen kann. Angezeigt wird das nirgends.
- **Die Lampe**: ob der Lichtkegel so deutlich ist, dass man sieht, welche
  Zelle hell ist.
- **Nasse und trockene Echos** müssen auf einen Blick unterscheidbar sein,
  im Abschlusslevel bleibt Tinte dauerhaft nass.

## Was die Zahlen sagen, und was nicht

Weltmittel 46,2 (Welt 2: 41,9, Welt 1: 35,4). Alle 41 Räume haben genau eine
kürzeste Lösung. Sechs Mechaniken sind neu in der Welt:
nasse Tinte, Papier, Kaffeefleck, Lampe, Presse, Zahnlücke. Zahnrad,
Sperrzone, Tintensauger und Magnet kommen nicht vor (Begründung in
`DECISIONS.md`). Die Liste oben ist mein Urteil, kein Messwert.

## Runde 5: der zweite Gedanke der verlängerten Räume (Teil A7)

In Runde 4 hatte ich rund 15 Räume verlängert, damit Welt 3 über Welt 2
liegt. Diese Regel ist entfallen. Für jeden Raum steht hier, ob die
Verlängerung einen eigenen Gedanken hatte. Wo nicht, ist der Raum wieder kurz.

| Raum (Stand Runde 4) | Zweiter Gedanke | Entscheidung |
|---|---|---|
| w03_01_02 Tür selbst aufhalten und Echo zurückholen | Ein Griff aus Welt 1, hier nur angehängt. | Zurückgebaut: nur noch „schieb das nasse Echo unter das Dach“. Der Raum trägt jetzt die Karte „Nass auf der Platte“. |
| w03_01_03 Zwei Punkte, zwei Aufgaben | Ja: Die zwei Echos brauchen verschiedene Schubrichtungen, und man muss wählen, welches wohin gehört. | Bleibt. |
| w03_02_02 Stufe, danach Pfütze füllen | Nein, dieselbe Tinte noch einmal ohne Entscheidung. | Zurückgebaut. |
| w03_02_03 Erst Stufe, dann von oben aufs Papier | Ja, es ist der einzige Gedanke des Raums: Das Echo, das unten Stufe ist, muss von oben hinab. | Bleibt. |
| w03_03_02 Brücke am Fleck, dann halbe Treppe | Nein, die Brücke war Raum 1 noch einmal. | Zurückgebaut auf „der Fleck spart eine Stufe“. |
| w03_04_03 Durchs Papier, Stufe, Pfütze | Nein. | Zurückgebaut, die Pfütze ist weg. |
| w03_06_02 Stufe, holen, Lücke, Pfütze | Nein, die Pfütze war nur ein zweiter Abnehmer. | Zurückgebaut auf Stufe, holen, Lücke. |
| w03_07_01 Block durch den Fleck, Brücke, Stufe | Nein, die Stufe war angehängt. | Zurückgebaut. |
| w03_10_01 Papier füllen, Stufe, Pfütze | Nein. | Zurückgebaut: zwei Echos, eines füllt das Loch im Papier, eines ist die Stufe. |
| w03_11_02 Lücke unter dem Block, unten zweite Stufe | Nein. | Zurückgebaut. |
| w03_11_03 Fenster, Wurf hindurch, unten Stufe | Nein. | Zurückgebaut auf zwei Echos. |
| w03_12_03, w03_12_04 (altes Abschlusslevel) | – | Das Abschlusslevel ist in Runde 5 ganz neu gebaut. |

Außerdem in Runde 5 ersetzt: **w03_08_01** („Auf der Leiter zählt jeder
Tritt“). Seit die Presse zeigt, was der nächste Schritt bringt, blieb von
dem Raum nichts als Zählen. An seiner Stelle steht „Zeitzünder durchs
Fenster“. Die übrigen Presse-Räume (w03_05_02, w03_05_03) habe ich behalten:
Ihr Gedanke ist nicht das Zählen, sondern dass nur Werfen und Zurückholen
den Takt drehen, Hin- und Herlaufen nicht.

## Runde 5: das neue Abschlusslevel

| Raum | Einsicht | Gegen die Gewohnheit |
|---|---|---|
| 1 | Nasse Tinte bleibt auf dem Papier liegen: schieb sie hinüber ins Licht, das zweite Echo bleibt weich daneben. | Ein Echo, auf das man nicht steigen kann, absichtlich neben die Stufe legen. |
| 2 | Im Dunkeln bleibt dein Echo weich: hinauf kommst du nicht, aber hinüber. | – |
| 3 | Im Licht bleibt dein Echo stecken: wirf erst deinen Schatten an den Fleck, dann schieb das zweite hindurch. | Der erste Wurf geht scheinbar ins Leere, an die Decke. |
| 4 | Jeder Wurf und jedes Zurückholen dreht den Takt: hol dein Echo auf der Insel und wirf es gleich voraus. | Das Echo nach vorn werfen, bevor man dort ist. Hier liegt der Fetzen; er kostet zwei Echos für immer. |
| 5 | Dein Schatten hält die Platte still. Hol ihn von drüben zurück, lass das Echo im Licht trocknen, gib der Lücke eines und dem Licht ein letztes. | Etwas zurückholen, um etwas auszulösen; und am Ende drei Echos nicht zurückholen. |

Raum 5 ist ohne ein im Lampenlicht getrocknetes, zurückgelassenes Echo
nicht lösbar (`check_rooms`, Regel A4). Inky geht mit drei von drei Echos
weniger hinaus, blasser als in jedem anderen Raum.

**Schwäche:** Nach dem Solver-Wert steigen die Räume (45, 49, 52, 54, 71),
aber der Sprung zu Raum 5 ist groß, und Raum 1 und 2 teilen sich einen
Gedanken (weich neben fest).
