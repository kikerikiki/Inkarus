# Raum-Review Welt 2 (Wüste)

Stand 27.11.2026. Alle 41 Räume wurden über Eingabe-Ereignisse gespielt
(`playthrough_all.gd -- w02`: 13 Level, 41 Räume, 737 Aktionen, 0 Fehler) und
jede Lösung als Spur gelesen (`room_lab.py --trace`). Am Gerät hat niemand
gespielt.

## Die sechs schwächsten Räume, und was an ihrer Stelle steht

| Raum (alt) | Warum schwach | Ersatz |
|---|---|---|
| w02_02_03 „Der Brocken hält die Platte für immer“ | Dritter Raum mit Brocken auf Platte in der Welt, kein eigener Gedanke. | An seine Stelle rückt der leichtere Falltür-Raum aus Level 6 (jetzt w02_02_03). Level 6 beginnt dafür neu mit **w02_06_01: „Zwei Echos reichen nicht bis zur hohen Kante: roll erst den Brocken hin, er ist die dritte Stufe.“** Reihenfolge zählt: wer zuerst baut, dem liegt der Brocken davor und ist von der Seite nicht besteigbar. |
| w02_03_02 „Mitten durch die Dornen, dahinter die Stufe“ | Wiederholt den Einführungsraum davor fast wörtlich. | **„Der Brocken versperrt den Gang: stoß ihn in die Dornen, sie zerbrechen ihn.“** Zeigt die zweite Eigenschaft der Dornen; das Bonuslevel dreht sie später um (dort darf der Brocken nicht hinein). |
| w02_11_02 „Der Stoß öffnet den Boden hinter dir“ | Derselbe Gedanke wie der Falltür-Raum aus Level 6, nur gespiegelt. | **„Die Wand ist nur Sand: geh hindurch, und wirf nichts hinein.“** Sand zum ersten Mal senkrecht; ein Echo in der Säule macht sie zur echten Wand. |
| w02_12_02 „Gegenwind am Turm im Loch“ | Wiederholt w02_04_02 (sich selbst in den Wind stellen). | **„Der Wind verlängert deinen Arm: über die Pfützen hinweg bis auf die Platte.“** Die Platte liegt vier Zellen weit, ohne Wind unerreichbar. |
| w02_12_03 „Durch die Dornen, der Wind trägt das Echo auf den Sand“ | Sechs Aktionen, keine Entscheidung; zu leicht für ein Abschlusslevel. | **„Eine Treppe gegen den Wind: jede Stufe hält nur, wenn hinter ihr schon etwas steht.“** Drei Echos; das erste fliegt absichtlich davon und wird zum Windschutz. |
| w02_13_02 „Zweimal derselbe Wurf“ | Derselbe Aufbau wie w02_04_03 (zwei Sandfelder, Wind), drei gleich kurze Lösungen. | **„Der Brocken rollt über die Platte hinweg: stell ihm vorher ein Echo in den Weg.“** Echo als Bremse; die Platte liegt unter einem Dach und ist per Wurf nicht erreichbar. |

Die alten Räume stehen in der Git-Historie des Bauplans nicht (sie waren nie
committet); ihre Ideenzeilen stehen oben.

## Schwach, aber nicht ersetzt

- **w02_08_02** (die Schale als Schranke im Gang): eigener Gedanke, aber nur
  sieben Aktionen und nichts, was man falsch machen kann.
- **w02_07_02 und w02_07_03**: beide „stell dich in den Wind“, einmal über
  Dornen, einmal in der Mulde. Level 7 ist das schwächste Level der Welt.
- **w02_04_03**: zwei Sandfelder und Wind; lösbar durch Probieren.
- **w02_05_01** (Einführung Waage): der Raum zeigt nicht, dass du selbst auf
  einer gehobenen Schale nicht als Gewicht zählst. Das ist eine Eigenheit der
  Regel (`scale_pans` zählt nur auf Höhe der Schale und eine darüber) und
  steht in keiner Karte.
- **Tropfen**: Die Tropfen in w02_01_03, w02_04_02 und w02_13_03 sind Umwege
  (zwei bis drei Schritte mehr), keine andere Lösung.
- **Der Wind ist unsichtbar erklärt**: Ob ein Raum Rücken- oder Gegenwind
  hat, zeigt nur die Wurfvorschau. Am Gerät prüfen.

## Was die Zahlen sagen, und was nicht

Weltmittel 41,9 (Welt 1: 35,4). Levelmittel 38 bis 50, das Abschlusslevel
liegt oben. Alle 41 Räume haben genau eine kürzeste Lösung. Das sagt
nichts darüber, ob ein Raum Spaß macht; die Liste oben ist mein Urteil, kein
Messwert.
