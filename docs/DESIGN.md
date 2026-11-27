# Inkarus — Design

Ein Puzzle-Spiel für Touch, Portrait, eine Hand. Der Spieler ist Inky, ein
Tintenwesen, das Teile von sich selbst in die Welt wirft, um sie begehbar zu
machen — und sie wieder in sich aufsaugt.

Stand: Runde 5. Drei Welten, je 13 Level und 41 Räume, zusammen 123 Räume,
mit Tutorials, Karte, Farben und einer Geschichte.

## Die Geschichte

Inky ist ein Tintenritter in einem Notizbuch. Seine Geschichte hat kein Ende,
weil jemand die letzte Seite herausgerissen hat. Weit oben sieht er ein
goldenes Leuchten und macht sich auf den Weg: durch das Heft, über eine
Postkarte aus der Wüste, auf den Schreibtisch. Das Leuchten ist die Lampe,
und Licht trocknet Tinte. Vor ihm ist schon ein Ritter ganz hineingegangen.
Inky wirft am Ende nur ein Stück von sich ins Licht; es trocknet, bleibt und
wird zur fehlenden Seite.

Erzählt wird fast ohne Text:

- **Fetzen.** Der versteckte Tropfen jedes Levels ist ein Fetzen der
  herausgerissenen Seite. Am Level-Ende steht sein Text in der Zeile des
  dritten Sterns; unter „Notizen → Geschichte“ setzt sich pro Welt eine Seite
  zusammen. Texte: `game/data/story.json`.
- **Vier Bildfolgen** (`StorySequence`): vor dem ersten Level und nach jedem
  Abschlusslevel. Tap geht weiter, ein Knopf überspringt. Nach der letzten
  folgt ein Abspann.
- **Das Licht auf der Karte** wächst mit jedem geschafften Level. Gold gehört
  dem Licht und den Sternen, sonst nichts.
- **Der Erste** taucht ab Welt 2 als dunkler Fleck in Helmform in einzelnen
  Wandflächen auf, in Welt 3 mit goldenem Rand.

## Pillars

1. **Das Echo ist ein Teil von dir.** Echos entstehen sichtbar aus dem Player
   (Wurfbogen), kehren sichtbar zurück (Saugstrom), und das Budget ist am
   Player selbst ablesbar: Er wird blasser und schmaler, je mehr von ihm in
   der Welt steckt (Alpha 1,0 bis 0,35; ist nur noch Inky selbst übrig, 0,26, und er zittert).
2. **Ein Raum, ein Gedanke.** Ein Raum trägt genau eine Idee, passt ohne
   Scrollen auf den Bildschirm (maximal 10×14 Zellen à 72 px) und ist in 4 bis
   12 Aktionen lösbar.
3. **Ein Level ist eine kleine Reise.** Drei Räume, die aufeinander aufbauen:
   zeigen, umdrehen, kombinieren.
4. **Direkte Manipulation, ein Daumen.** Tap läuft, Ziehen bewegt Tinte.
5. **Denken statt Reflexe.** Vollständig diskret, keine Zeit im Scoring,
   keine Timing-Fenster.
6. **Fehler kosten Sekunden, nie Minuten.** Undo, Checkpoint an jedem
   Raumübergang, sofortiger Raum-Reset.
7. **Tinte ist dein Körper. Gib nicht alles her.** Das Spiel verhindert
   keinen Fehler mehr: Tödliches ist betretbar, schlechte Würfe sind
   erlaubt, und wer ohne Tinte wirft, wirft sich selbst (Runde 6).

## Level, Räume, Checkpoints

Ein Level ist eine Strecke aus Räumen. Am Handy ist immer genau ein Raum
sichtbar. Erreicht Inky den Ausgang, fließen die Echos zurück, die Kamera
fährt 0,35 s zum nächsten Raum, Inky tritt dort am Spawn ein.

- **Jeder Raumübergang ist ein Checkpoint.** Die Tinte ist wieder voll; jeder
  Raum hat eigenes `par` und `ink` und ist einzeln vom Solver geprüft.
- **Tod und Reset betreffen nur den aktuellen Raum.**
- **App verlassen und zurückkommen** öffnet das Level im höchsten erreichten
  Raum, mit dem Zwischenstand der Sterne.
- Oben zeigt eine schmale Punktreihe die Räume des Levels und ob der Tropfen
  gefunden ist.

Umfang: 3 Welten. Pro Welt 11 normale Level mit je 3 Räumen, ein
Abschlusslevel mit 5 Räumen, ein Bonuslevel mit 3 Räumen.

| Welt | Neue Mechaniken | Sonderregel im Abschlusslevel |
|---|---|---|
| 1 Notizbuch | Platte, Pfütze, Radiergummi, Leiter, Block, Punkte, Riss, Notiz, Tintenfass | Reichweite 2 statt 3 (wird angesagt) |
| 2 Wüste | Sand, Felsbrocken, Dornen, Wind, Waage | Wind in jedem Raum |
| 3 Schreibtisch | nasse Tinte, Papier, Kaffeefleck, Lampe, Presse, Zahnlücke | Tinte trocknet nur im Licht |

Ist das Abschlusslevel einer Welt zum ersten Mal geschafft, erzählt eine
Bildfolge den Übergang, und die nächste Welt ist offen. Jedes Abschlusslevel
ist das schwerste Level seiner Welt, das von Welt 3 das schwerste des Spiels;
Bonuslevel liegen über jedem normalen Level und unter dem Abschlusslevel. Weicht eine
Raumregel vom Standard ab (Wurfweite, Wind, Dauernass), steht sie dauerhaft
im HUD und eine Karte sagt sie beim Betreten an.

## Steuerung (ein Daumen)

1. **Tippen** auf eine erreichbare Zelle läuft dorthin. Ein Tap verbraucht
   oder holt niemals Tinte, auch innerhalb der Wurfreichweite.
2. **Vom Ritter zum Ziel ziehen und loslassen** wirft. Die Live-Vorschau
   zeigt Ziel, Landeposition und den konkreten Ablehnungsgrund.
3. **Vom Echo zurück zum Ritter ziehen** saugt, wenn Reichweite und Sicht
   passen. Ein Tap auf eine trockene Statue läuft auf sie hinauf.
4. Loslassen außerhalb des Feldes oder Abbruch durch das Betriebssystem
   verändert nichts. Ablehnungen erklären den Grund und kosten nichts.
5. **Undo** (unten links der Mitte) nimmt die letzte Aktion zurück, beliebig
   oft bis zum Raumanfang, auch nach einem Tod oder einem Reset. **Restart**
   (rechts daneben) setzt den Raum zurück.
6. **Eingaben gehen nie verloren.** Eine Eingabe während einer Animation oder
   Kamerafahrt wird vorgemerkt (höchstens eine) und direkt danach ausgeführt;
   die laufende Animation spielt dann schneller zu Ende.

Desktop-Zweitbelegung: A/D Schritt, R Restart, Z Undo.
Gestenentscheidung und Nachweise: [GESTURE_TEST.md](GESTURE_TEST.md).

## Die Regeln (verbindlich, vom Solver gespiegelt)

**Bewegung.** Zellweise links/rechts. Stufen von genau 1 Zelle hoch
(Zielzelle fest, Kopffreiheit). Fallen beliebig tief, ohne Schaden. Kein
Sprung über Lücken. **Tödliche Zellen sind begehbar und töten** (Runde 6,
R1): ungefüllte Pfütze, Radiergummi, Sperrzone, der Tintenfresser, die
Presse und die Lichtfalle im Stempeltakt. Dornen bleiben seitlich
passierbar und töten nur, was hineinfällt. Die Wegsuche führt nie DURCH
Tödliches: Ein Tipp auf eine sichere Zelle, die nur über den Tod erreichbar
wäre, tut nichts („Kein sicherer Weg“). Nur ein Tipp direkt AUF die tödliche
Zelle (oder ein Tastenschritt) geht hinein; steht Inky nicht daneben, läuft
er hin und macht den letzten Schritt mit.

**Werfen.** Das Ziel muss frei, in Manhattan-Reichweite (Standard 3, pro Raum
per `radius:` änderbar) und in Sichtlinie (Bresenham, Endpunkte frei) sein.
Kein direktes Ziel: Ausgang, geheimer Ausgang, Druckplatten (Echos landen
dort durch Fallen), der Player selbst. Das Echo fällt vom Ziel
senkrecht, bis es aufliegt. Ohne `wet: on` entsteht eine tragfähige Statue.
Mit `wet: on` entsteht zunächst ein schiebbares, nicht besteigbares Echo, das
nach `wet_actions` Aktionen trocknet. Ein Wurf, der einen Ausgang blockieren
oder auf dem Player landen würde, ist ungültig.

**Schlechte Würfe sind erlaubt** (Runde 6, R3). Ein Echo, das auf dem
Radiergummi oder den Dornen landet, in etwas Tödliches oder aus dem Raum
fällt, ist verloren, und seine Tinte ist für diesen Raum verbraucht. Die
Vorschau zeigt den Landepunkt ehrlich mit einem roten Kreuz („Dieses Echo
geht verloren“), sie verhindert nichts. Auch ein verlorener Wurf ist eine
Aktion und dreht den Takt.

**Der letzte Wurf** (Runde 6, R2). Ein Wurf ohne verfügbare Tinte ist
gültig: Das Echo landet, dann löst Inky sich auf. `ink` und `par` behalten
ihre Bedeutung, der Solver wirft nie über das Budget. Ist nur noch Inky
selbst übrig, ist er fast durchsichtig und zittert leicht, die Wurfvorschau
umrandet ihn gestrichelt („Das ist dein letztes Stück“). Kein Dialog, keine
Sperre. Die Tinte steht als Tropfenreihe unter Inky und oben im Bild; das
letzte Zeichen der Reihe ist Inky selbst. Wer ohne verfügbare Tinte in den
Tintensauger läuft, löst sich ebenfalls auf.

**Zurücksaugen.** Nur in Reichweite und Sichtlinie (gleiche Regeln wie
Werfen). Das Budget kommt vollständig zurück.

**Statuen.** Fest, begehbar, stapelbar, drücken Druckplatten, blockieren
Sichtlinien, unterliegen der Schwerkraft.

**Platten und Türen.** Zwei Gruppen: `P`→`D`, `Q`→`F`. Türen der Gruppe sind
offen, solange eine Platte gedrückt ist oder jemand in der Türzelle steht.
Türen im Boden sind Falltüren.

**Pfützen.** Für den Player tödlich (hineinlaufen oder hineinfallen). Ein Echo füllt sie
dauerhaft zu festem Boden; das Budget bleibt verbraucht.

**Tintentropfen (`*`), der Fetzen.** Genau einer pro Level. Eingesammelt, wenn Inky die
Zelle betritt oder hindurchfällt. Kein Einfluss auf Budget oder Regeln. Er
zählt erst, wenn sein Raum mit ihm verlassen wird: Tod, Reset und Undo legen
ihn zurück. Er liegt sichtbar, aber er muss verdient sein: Seine kürzeste Lösung braucht
mehr Echos als die Hauptlösung oder legt Tinte an anderen Stellen ab. Ein
bloßer Umweg zählt nicht (Solver: `drop_reachable`, `drop_extra`).

**Geheimer Ausgang (`X`).** Genau einer pro Welt, unmarkiert, in einem
normalen Level. Beendet den Raum wie `E`, schaltet das Bonuslevel der Welt
frei. Zählt für par und Metriken nie als Lösung.

**Tod.** Sterben ist ein gültiger Zug. Jede Todesart, die im Spiel vorkommt,
hat ihre eigene kurze Animation (unter 0,6 s): in der Pfütze zerfließen,
ausradiert werden, an Dornen zerplatzen, von der Presse gestampft, in den
Abgrund fallen, sich auflösen. Danach sofortiger Raum-Reset, kein
Game-Over-Screen. Der tödliche Zug bleibt per Undo rücknehmbar. Sperrzone,
Tintenfresser und Lichtfalle haben nur die allgemeine Animation und dürfen
in keinem Raum stehen, bis sie eine eigene haben (`check_rooms`, D1).

**Schwerkraft-Auflösung.** Nach jeder Aktion bis zum Fixpunkt; Türzustände
wirken sofort. Alle weiteren Mechaniken: `game/levels/LEGEND.md`.

## Sterne

Drei Sterne, drei verschiedene Ziele. Sie sind unabhängig voneinander, werden
einzeln gespeichert und bleiben, sobald sie einmal verdient sind.

1. **Geschafft.** Das Level wurde beendet.
2. **Sparsam.** In jedem Raum des Durchgangs war der Peak gleichzeitig
   verbrauchter Echos höchstens `par`. Zurücksaugen senkt den aktuellen
   Verbrauch, nie den Peak. Undo und Reset nehmen den Peak mit zurück.
3. **Tropfen.** Der versteckte Tintentropfen wurde eingesammelt.

Zeit wird nirgends gemessen, gespeichert oder bewertet. `par` ist per
Definition die Solver-Minimallösung des Raums, `ink` ist `par` oder `par+1`.

## Spielgefühl

- Jede Eingabe hat innerhalb eines Frames eine sichtbare Antwort: Der
  Regelzustand ändert sich sofort, die Animation folgt.
- Schritt 0,09 s, bei Laufwegen pro weiterem Schritt 7 ms schneller bis
  0,058 s. Wurf 0,2 s. Saugen 0,18 s. Fall beschleunigt, Landung staucht.
- **Klettern:** Eine Stufe von einer Zelle bleibt begehbar. Inky greift an
  die Kante, zieht sich hoch und richtet sich auf (0,23 s); an einem eigenen
  Echo fließt er als Tintenstrang hinauf. Vor einer zwei Zellen hohen Wand
  streckt er sich und gibt auf. Inky ist 80 % einer Zelle hoch; Echos
  stehen auf einem Sockel.
- **Kamera:** Kleine Räume werden vergrößert, bis sie den Bildschirm nutzen
  (höchstens 1,7-fach).
- Ein Echo staucht beim Aufsetzen und federt nach. Inky schaut in
  Wurfrichtung.
- **Raum geschafft** ist ein Moment unter 0,5 s (Puls am Ausgang, Punkt
  springt auf, Kamerafahrt), kein Overlay.
- **Level geschafft** zeigt die drei Sterne nacheinander mit ihrem Ziel.
- Haptik bei Wurf-Landung, Einsaugen, Tod, Stern, Tropfen, Raum geschafft;
  abschaltbar. Ton-Slots: [SOUND_SLOTS.md](SOUND_SLOTS.md).

## Lernen

Jede Mechanik und jede Falle hat einen Einführungsraum: klein, nur diese
eine Sache. Im Einführungsraum einer Gefahr ist der Tod angesagt und echt:
Die Karte nennt ihn, man kann dort an ihr sterben, und nach dem ersten Tod
kommt die Karte wieder (`check_rooms`, T2). Die frühere Regel „keine
Sackgasse im Einführungsraum“ gilt seit Runde 6 nicht mehr. Beim ersten Betreten liegt eine Erklärkarte am
oberen Rand (Symbol, Name, ein Satz mit höchstens 10 Wörtern). Sie
verschwindet mit der ersten Aktion und kommt über das Fragezeichen zurück.
Alle gesehenen Karten stehen unter „Notizen“. Wo Tinte von selbst etwas
zeigen kann (Pfütze, Radiergummi), fällt zuerst ein Vorführ-Klecks. Die
Grundlagen stehen in den ersten drei Leveln, je ein Raum pro Schritt.

## Karte und Farben

Zwischen den Leveln steht Inky auf einer gezeichneten Karte. Ein Tap auf
einen Knoten lässt ihn dorthin laufen, ein zweiter Tap oder „Start“ beginnt
das Level. Nach einem Level fliegen die neuen Sterne an ihren Knoten und
Inky geht einen Schritt weiter. Die Weltkarte zeigt alle Welten; die nächste
öffnet nach dem Abschlusslevel. Der Abzweig zum Bonuslevel erscheint erst
mit dem geheimen Ausgang.

Sterne schalten Farben für Inky frei (sechs, über Gesamtsterne). Echos,
Wurfbogen und Saugstrom tragen die Farbe mit.

## Balance-Stellschrauben

Pro Raum im Header: `par`, `ink`, `radius`. Global `PuzzleGrid.CELL_SIZE` und
die Zeiten in `level_animator.gd`. Fortschritt: erstes Level jeder Welt frei,
danach linear.
