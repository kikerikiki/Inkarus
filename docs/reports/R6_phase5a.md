# Runde 6, Phase 5a: Nacharbeit vor dem Spieltest

Branch `redo/rooms`, 29.11.2026, nach a6d04aa. Bilder: `5a_*.jpg` im Paket. APK: `build/inkarus-r6-test.apk`.

## 1. Was fertig ist
1. **Platten und Falltüren.** Platten waren nicht dünn, sondern praktisch unsichtbar (das Sprite erschien gar nicht). Jetzt:
   erhabener farbiger Knopf mit Schatten, gedrückt deutlich flacher. Zwei Gruppen (mehr kennt die Legende nicht): Orange mit Raute,
   Blauviolett mit Ring; Tür und Falltür tragen Farbe und Zeichen ihrer Platte. Das Zeichen steht auch in der Wand unter der Platte,
   damit man es sieht, wenn etwas darauf steht. Die Falltür ist eine farbige Planke an der Oberkante der Zelle mit Scharnier und
   Naht. Bilder der sechs Räume: `5a_platten_*.jpg`.
2. **Türregel.** Entschieden: Vorschlag (a), eine Tür schließt nie auf etwas. Sie bleibt offen, solange Inky, ein Echo, ein Block
   oder ein Brocken in ihrer Zelle ist. Neu ist `door_open` in beiden Regeldateien; die Darstellung zeichnet die Tür jetzt danach.
   15 neue Regelfälle, zwei neue Paritätsräume, Parität grün. Alle 123 Räume neu gerechnet: **kein Raum ändert Lösung, par, Länge
   oder Zustände, kein Raum hatte eine Abkürzung** (31 Räume mit Tür und Schiebbarem über den ganzen Zustandsraum durchsucht).
3. **w03_11_02 und w03_11_03 neu**, beide mit dem Riss aus Welt 1 als Störer. Raum 2: Das vorausgeschickte Echo landet auf der Lücke
   und verstopft den Riss; man muss selbst hindurch und die Lücke unter den eigenen Füßen füttern (329 Zustände, route_danger 2,
   Falle unlösbar, par 3). Raum 3: ein Echo, drei Aufgaben; es verstopft den Riss, fällt durch die Lücke auf die Platte und wird
   unten zurückgeholt (323 Zustände, route_danger 3, Falle unlösbar, par 3, vier Höhen).
4. **w03_13_01 im Spiel angesehen.** Die Regel stimmt: Der Block bleibt über Inky liegen, bis er weggeht, und fällt dann auf die
   Platte. Falsch sah aus, dass Blöcke gar nicht fielen: Sie verblassten am alten Platz und erschienen am neuen. Behoben für alle
   Räume: Block und Brocken gleiten und fallen sichtbar, ein zurückgeholtes Echo verschwindet sofort (`5a_w03_13_01.jpg`).
5. **Wind.** Bis zu 16 Tintenstriche mit Pfeilspitze treiben in Windrichtung durch die Luftzellen, nur in Räumen mit Wind
   (`5a_wind.jpg`). Die Regeln kennen keine Stärken, nur links und rechts.
6. **Türen gehen nach oben auf.** Mit Wand darüber fährt das Blatt in den Sturz, die gezahnte Unterkante bleibt sichtbar. Ohne Wand
   darüber zieht sie sich zu einer Leiste an der Oberkante zusammen. Ohne festen Grund darunter klappt sie als Falltür nach unten
   und bleibt dort hängen (`5a_tueren.jpg`, `5a_tueren_halb.jpg`). Keine Regel, kein Raum geändert.
7. **Inky schaut nach vorn.** Ursache: Die Bilder schauen nach rechts, der Code nahm links an (zwei Stellen, auch Levelkarte und
   Weltkarte). Ein zweiter Fehler drehte ihn nach dem Zurückholen wieder um. Neuer Test `facing_test`: misst die Blickrichtung der
   Bilder an den Pixeln und vergleicht Blick mit Bewegung für Gehen, Stufe, Fallen und Landen, Leiter, Block und Brocken schieben,
   Strecken, Wurf, Zurückholen, je in beide Richtungen, und alle sechs Farben. Dazu eine Prüfung der Levelkarte in `flow_test`.
   Bilder: `5a_inky.jpg`.
8. **Zielwerte:** Median 300 (Welt 2) und 450 (Welt 3). Damit treffen 6 / 5 / 5 Level alle Werte.
**Tests, alle grün auf dem Endstand:** `check_rooms` (0 Fehler, 38 Warnungen), Parität, `verify_all`, `test_death`, `test_extras`,
`facing_test`, `death_test`, `smoke_test`, `room_flow_test`, `gesture_test`, `story_test`, `flow_test`, `replay_all`,
`playthrough_all`.

## 2. Was nicht fertig ist
- **Die Türregel ändert kein Verhalten.** Was als Fehler aussah, war die Regel (a), nur falsch gezeichnet: Die Tür stand zu, während
  die Regeln sie als verklemmt behandelten. Ein nasses Echo lässt sich also weiter aus der Türzelle hinausschieben, und Inky folgt;
  man sieht jetzt eine offene Tür mit etwas darin. Wolltet ihr Vorschlag (b), ist das eine echte Regeländerung.
- **Level 11 verfehlt zwei Werte:** Median 323 statt 450 und route_danger ≥ 2 in zwei von drei Räumen (Raum 1, nicht angefasst).
  Eine Spalte mehr in Raum 2 gäbe 461 Zustände ohne neuen Gedanken; nicht gebaut. Beide neuen Räume nutzen dieselbe Mechanik (Riss);
  eine zweite mit einem Zusammenstoß, der kein Verwandter eines vorhandenen Raums ist, fand sich nicht.
- **Kein Mensch hat es gesehen.** Bewegung von Tür, Platte und Wind kenne ich nur aus Standbildern. Klettern, Leiter, Schieben und
  Strecken prüft nur der Test, kein Bild. Die Weltkarte hat keine eigene Prüfung der Blickrichtung. Der Titel ist ein festes Bild
  ohne Sprite.

## 3. Abweichungen vom Plan
1. **Sichtbarkeit der Platte gedrückt:** Eine Platte zeigt sich nur gedrückt, wenn auf IHR etwas steht; vorher schalteten alle
   Platten einer Gruppe gemeinsam.
2. **Vier Platten ohne Wand darunter** (Tür, Papier oder Pfütze) haben kein Zeichen in der Wand.
3. **Der Wind ist zurückhaltend gezeichnet;** ob er am Handy stark genug ist, weiß ich nicht.
4. **Farbenblindheit:** Orange liegt nahe am Rot der Dornen; es trennt die Form, nicht die Farbe. Keine Simulation gerechnet.

## 4. Fragen an die Regie
1. **Türregel (a) so lassen?** *Vorschlag:* ja; sie gilt genauso für Inky, Block und Brocken.
2. **Die geschlossene Tür mit Rahmen** ist ein orangefarbenes Gitter und könnte neben der Kiste als „orangefarbene Kiste“ gelesen
   werden. Im Spieltest ansehen? *Vorschlag:* ja.
3. **Bild 0 der Lande-Animation** ist in der Vorlage beschädigt (nur ein Fragment). Soll ich es überspringen? *Vorschlag:* ja,
   sofern Kiki es am Gerät sieht.
