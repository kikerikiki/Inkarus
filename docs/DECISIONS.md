# Entscheidungen (Runde 4)

Wo der Auftrag eine Lücke ließ oder eine Vorgabe dem Spielgefühl geschadet
hätte. Jede Entscheidung mit Grund; keine lockert eine Qualitätsregel.

## Lauf E

### Der Tropfen zählt erst, wenn sein Raum mit ihm verlassen wird
Der Tropfen ist Teil des Raumzustands. Tod, Reset und Undo legen ihn zurück.
**Grund:** Sonst holt man ihn im Fallen, stirbt und behält ihn. F5 verlangt
aber „eine andere Lösung als die naheliegende“. Der Solver prüft genau das:
`drop_reachable` verlangt eine Lösung, die mit dem Tropfen am Ausgang ankommt.

### `drop_extra` vergleicht nur über den normalen Ausgang
Die Tropfen-Lösung wird mit der Minimallösung über `E` verglichen, nicht über
`X`. **Grund:** Sonst wird im einen Raum pro Welt, der beides hat, Ungleiches
verglichen. Im Spiel zählt ein Tropfen trotzdem, wenn man über `X` geht.

### Der geheime Ausgang beendet den Raum wie `E` und der Durchgang läuft weiter
`X` führt in den nächsten Raum (oder beendet das Level) und schaltet zugleich
das Bonuslevel der Welt frei. Er wirft nicht aus dem Level heraus.
**Grund:** Ein Fund soll belohnen, nicht den laufenden Durchgang abbrechen.
Auf der Karte erscheint danach der Abzweig (G1). Für par, Länge und alle
Metriken zählt `X` nie als Lösung; er hat eigene Solver-Werte
(`secret_reachable`, `secret_par`).

### Der geheime Ausgang hat einen kaum sichtbaren Tintenspritzer
Drei Punkte mit 16 % Deckung. Kein Rahmen, kein Glühen, kein Sprite.
**Grund:** „Nicht markiert“ bleibt wahr, aber eine Zelle, die ohne jedes
Zeichen den Raum beendet, würde sich wie ein Fehler anfühlen. Am Gerät prüfen;
wenn es zu deutlich ist, `SecretHint` in `room_view.gd` auf null setzen.

### Undo nimmt einen ganzen Tipp zurück, auch Reset und Tod
Ein Tap, der fünf Schritte läuft, ist eine Aktion und ein Undo. Ein Reset
und ein Tod legen den Stand davor auf den Stapel, statt ihn zu leeren.
**Grund:** Pillar 6 („Fehler kosten Sekunden“). Ein versehentlicher Tipp auf
Restart direkt neben Undo wäre sonst der teuerste Fehler im Spiel.

### Undo beeinflusst keine Sterne, weil der Peak zum Zustand gehört
Der Schnappschuss enthält `peak`. Ein zurückgenommener Fehlwurf zählt also
nicht gegen „Sparsam“. Es gibt keinen Undo-Zähler.

### Vorgemerkte Eingaben beschleunigen die laufende Animation
Wartet eine Eingabe, läuft der Rest mit 1,7-facher Geschwindigkeit.
**Grund:** Wer schon weiß, was er will, soll nicht auf Tweens warten. Die
Regeln sind davon unberührt (der Zustand steht vor der Animation fest).

### Gesten werden erst gedeutet, wenn der Zustand feststeht
Beginnt eine Geste während einer Animation, entscheidet sich „werfen, saugen
oder laufen“ beim Ausführen. **Grund:** Wer den Finger dorthin legt, wo Inky
gleich ankommt, meint einen Wurf von dort.

### Kamera als verschobener Container, kein `Camera2D`
Alle Räume hängen in einem Node, der verschoben wird. **Grund:** Raum-lokale
Koordinaten sind dann exakt Bildschirmkoordinaten; Eingabe, Tests und HUD
brauchen keine Umrechnung.

### Haptik auch bei Tropfen und Raum geschafft
Der Auftrag nennt Wurf-Landung, Einsaugen, Tod, Stern. Tropfen und Raum
geschafft bekamen ebenfalls einen kurzen Puls. In den Einstellungen
abschaltbar. Am Gerät prüfen, ob es zu viel ist.

## Lauf F

### Alle 100 alten Level sind geparkt, nicht nur Welt 4 und 5
Auch die übernommenen Ideen aus Welt 1 bis 3 werden als Räume neu gesetzt
(`ROOM_POOL.md`: 37 Kandidaten aus 48 eigenständigen Rastern). Ablage
`game/levels/_parked_worlds/runde3/`, per `.gdignore` und Export-Filter
ausgeschlossen. Die Prüfwerkzeuge von Runde 3 liegen unter
`tools/solver/_parked/`.

### slack wird gegen das echte Tintenbudget gemessen, nicht gegen par
Runde 3 fragte: „Bleibt der Raum mit par Echos lösbar?“ Runde 4 fragt: „Ist
der Raum im Spiel verloren?“ Das hängt am `ink` des Raums. **Grund:** Die
Regel soll verhindern, dass der erste Zug den Raum verliert. Ein Zug, der nur
den Stern „Sparsam“ kostet, verliert nichts. Die übrigen Kennzahlen (Länge,
Zustandsraum, Minimallösungen) bleiben bei Budget par.

### Die Duplikatregel gilt wörtlich, plus Zuschnitt auf den Inhalt
Verglichen wird das Raster, wie es ist, und das auf den Inhalt zugeschnittene
Raster (reine Wandzeilen und -spalten am Rand entfernt), jeweils auch
gespiegelt. So wird ein Raum nicht dadurch neu, dass er eine Wandspalte mehr
hat. Raster, die auch zugeschnitten verschieden groß sind, gelten als
verschieden.

**Was ich versucht und verworfen habe:** Ein Vergleich über jede Verschiebung
hinweg, bezogen auf den kleineren Raum, meldete 23 von 27 Räumen als
Duplikat, darunter „Treppe“ gegen „Turm im Spalt“. Kleine Räume bestehen zu
60 % aus Wand; übereinstimmende Wand sagt nichts. Ein Vergleich nur über den
Inhalt wäre umgekehrt lockerer als der Auftrag. Beides taugt nicht als Test.
**Was davon bleibt:** `rooms_lib.likeness` zeigt in `room_lab` als Hinweis,
welchem Raum ein neuer am ähnlichsten SIEHT. Der Hinweis hat einen wahren
Kern: Viele Räume von Welt 1 sind „Kasten mit einem Element“. Das ist eine
Schwäche in der Architektur der Räume, kein Duplikat der Aufgabe. Sie gehört
in die Selbstkritik der Welt und in den Test am Gerät.

### Zwei Techniken zählen zum Mechanik-Set
„Kein Mechanik-Set öfter als 4-mal“ würde reine Kern-Räume (nur Wand und
Echo) alle als dasselbe Set zählen. Zum Set gehören deshalb neben den
Zellzeichen zwei aus der Solver-Lösung abgeleitete Techniken: `saugen` (die
Minimallösung holt ein Echo zurück) und `mehrfach` (par ≥ 2). Beides ist
prüfbar und nicht vom Levelbauer deklariert. Der geheime Ausgang zählt nicht
als Mechanik.

### Platzierungspunkte kommen erst in Level 9
Runde 3 brauchte `o` in 17 von 20 Leveln der Welt 1, damit die Lösung
eindeutig war. Jetzt sorgt die Geometrie dafür, und `o` ist eine eigene Idee.

### Textlose Gesten-Hinweise in den Lehrräumen
Header `hint: throw|suck|tap x,y`. Ein gezeichneter Fingerring führt die
Geste in einer Schleife vor und verschwindet, sobald sie einmal gelungen ist.
**Grund:** Ziehen vom Ritter ist keine Geste, auf die man von allein kommt.
Seit dem Nachtrag ergänzen die Erklärkarten den Ring, sie ersetzen ihn nicht. Reine Darstellung, der
Solver ignoriert den Header. Verwendet in w01_01_01 (tippen), w01_01_02
(werfen, seit Lauf R1, vorher w01_02_01), w01_02_03 (zurückholen).

### Tap auf Block, Boulder oder nasses Echo schiebt
Ein Tap auf etwas Schiebbares läuft hin und einmal dagegen. Vorher wurde er
abgelehnt, weil die Zelle belegt ist. **Grund:** Es ist die naheliegende
Geste, und ohne sie wäre Schieben nur über die Nachbarzelle dahinter
auszulösen. Keine Regeländerung.

## Nachtrag (Tutorials, Skins, Karte)

### Abschlusslevel von Welt 1: Reichweite 2 statt 3
Jeder Raum von `w01_12` hat `radius: 2`. **Grund:** Die Besonderheit bleibt
vom Solver prüfbar, braucht keinen neuen Code und verändert, wie jeder
bekannte Griff funktioniert: Eine Stufe für eine zwei Zellen hohe Mauer lässt
sich von oben nicht mehr zurückholen. **Schwäche:** Im Spiel wird das
nirgends angesagt; nur die Ideenzeile nennt es. Am Gerät prüfen.

### „Nicht in eine Sackgasse spielbar“ als Test, mit zwei Ausnahmen
Für jeden Raum mit Erklärkarte berechnet `check_rooms` alle erreichbaren
Zustände und verlangt, dass aus jedem der Ausgang erreichbar bleibt (T2).
Tod zählt nicht, er setzt nur zurück. Zwei Karten sind ausgenommen:

- **`undo`**: Der Raum soll in die Sackgasse führen, sonst gibt es nichts
  zurückzunehmen.
- **`saugen`**: Zurückholen lehren heißt, dieselbe Tinte zweimal zu
  brauchen. Wer sie beim zweiten Mal an eine Stelle wirft, die er danach
  verlässt, steht fest. Ich habe vier Bauformen probiert; jede hatte diesen
  Rückweg. Der Raum hat 8 Sackgassen-Zustände unter 79, alle hinter einem
  absichtlichen Fehlwurf nach dem Zurückholen.

**Folge für den Bau:** Einführungsräume benutzen nur Formen, in denen kein
Echo außer Reichweite geraten kann: getreppte Gruben (nach links immer
verlassbar) und Mauern, auf deren Kante nur der Ausgang liegt.

### Der Einführungsraum des Radiergummis hat ihn neben dem Weg
Jede Fassung mit dem Radiergummi auf dem Weg hatte Sackgassen. Der Raum
lehrt deshalb über Karte und Vorführ-Klecks; die Aufgabe selbst ist eine
einzelne Stufe. Steht als Schwäche in `ROOM_REVIEW_W1.md`.

### „Zeigen vor Sagen“ ist ein Vorführ-Klecks, kein vorplatziertes Objekt
Header `demo: x,y`: Ein blauer Probe-Klecks fällt von der Zelle und zeigt,
was mit fallender Tinte geschieht (gelöscht, versunken, liegen geblieben).
**Grund:** Ein echtes vorplatziertes Echo wäre ein neuer Startzustand in
Regeln UND Solver. Der Klecks ist reine Darstellung und gehört nicht zum
Regelzustand. Verwendet für Pfütze und Radiergummi. Für Platte, Leiter,
Block, Riss, Notiz und Fass gibt es nichts, was ohne Zutun des Spielers
passieren könnte; dort lehren Karte und Raum.

### Silhouetten-Regel: 40 % hintereinander, 20 % in der Welt
Silhouette = Wand gegen Nicht-Wand, verglichen über jede Lage und
gespiegelt, bezogen auf alle Zellen, die in mindestens einem Raum offen
sind. Zwei Räume hintereinander müssen sich in mindestens 40 % davon
unterscheiden (S1), zwei beliebige der Welt in mindestens 20 % (S2). Die
Schwellen stammen aus der Verteilung der ersten Fassung (Median 46 %) und
sind von mir gesetzt, nicht aus dem Auftrag. Sie haben rund 25 Umbauten
erzwungen. Ob 40 % am Gerät als „andere Form“ wirkt, ist ungetestet.

### Drei Techniken zählen zum Mechanik-Set
Zu `saugen` und `mehrfach` kommt `laufen` (par 0). Sonst zählten die
Lauf-Räume aus Level 1 als dasselbe Set wie die ersten Echo-Räume.

### Tintenfass, Riss und Notiz sind in Welt 1, der Fresser nicht
Das Tintenfass trägt „zwei Echos zugleich, Tinte für eines“, der Riss
„wohin du nicht kommst“ (auch für Echo und Block), die Notiz „tritt
herunter, dann ist dort ein Loch“. Für das Fass rechnet der Solver jetzt
`ink` plus Zahl der Fässer als Budget. **Der Fresser fehlt:** Er bewegt sich
bei jeder Aktion und tötet bei Berührung. Ich habe keinen kleinen Raum
gefunden, in dem man ihn gefahrlos kennenlernt und der zugleich eine Aufgabe
ist. Er bleibt in Regeln und Solver.

### Einfärben per Shader, nicht per Modulation
Inkys Grafiken sind schwarz; Modulation multipliziert und lässt Schwarz
schwarz. `shaders/ink_tint.gdshader` ersetzt dunkle Pixel durch die
Skin-Farbe. Das ist die „Einfärbung“ aus dem Nachtrag, kein Detail-Shader.
Nasse Echos sind dieselbe Farbe, um 45 % aufgehellt, mit dem blauen
Tropfenrand; vorher waren sie fest blau.

### Kein Skin wurde verworfen, fünf Farben wurden aufgehellt
`skin_check.gd` misst für jede Farbe auf jedem der drei Hintergründe den
Kontrast gegen das Papier: voll mindestens 3,0, blass (Alpha 0,4) mindestens
1,45, nass mindestens 1,6. Alle 18 Kombinationen bestehen. Die ersten
Farbwerte waren so dunkel, dass sie auf dem Bildschirm wie Schwarz aussahen;
ich habe alle fünf aufgehellt. Altgold liegt mit 3,6 am nächsten an der
Schwelle.

### Karte: eine Szene, zwei Ansichten, alles gezeichnet
Es gibt kein Karten-Artwork. Pfad, Knoten, Sterne, Weltblätter und die
Details am Wegrand (Büroklammer, Stern, Spirale; Düne, Kaktus; Kaffeering,
Bleistift) sind Tuschestriche auf dem Hintergrund der Welt. Was als echtes
Artwork fehlt, steht in `ART_INVENTORY.md`.

### Der erste Tap läuft hin, der zweite startet
Ein Tap auf einen anderen Knoten lässt Inky laufen. Ein Tap auf den Knoten,
auf dem er steht, oder auf „Start“ beginnt das Level. Ein Tap während des
Laufens überspringt nur die Bewegung und startet nichts. **Grund:** So
verlangt es der Nachtrag; und ein versehentlicher Tap beim Scrollen startet
kein Level.

### Welt 2 und 3 stehen auf der Weltkarte als „noch nicht gebaut“
Sichtbar und blass, aber mit einer ehrlichen Bedingung statt „nach
Abschluss von Welt 1“ — denn auch danach gäbe es dort nichts zu spielen.
Sobald die Welten Level haben, erscheint die echte Bedingung.

### Verlassen eines Levels über die Pause behält den Checkpoint
„Zur Karte“ im Pausemenü lässt den erreichten Raum stehen. Beim nächsten
Start öffnet das Level dort. Von Raum 1 beginnt es erst wieder nach dem
Abschluss über „Nochmal“.

## Schritt 6 (Welt 2 und 3)

### Welt 3 benutzt sechs Mechaniken; Zahnrad, Sperrzone, Sauger und Magnet nicht
Neu in Welt 3: nasse Tinte, Papier, Kaffeefleck, Lampe, Presse, Zahnlücke.
**Grund:** Die Sperrzone tut in einem Raum mit nasser Tinte fast nichts
(alles Geworfene ist nass und fällt hindurch); Zahnrad und Presse sind beide
Takt-Mechaniken, eine reicht; Sauger und Magnet haben beim Probieren keinen
Raum getragen. Ihre Erklärkarten habe ich aus `notes.json` entfernt. Welt 2
benutzt wie verlangt Sand, Boulder, Waage, Wind und Spikes.

### Sonderregel der Abschlusslevel
Welt 2 („Der Sandsturm“): **Wind in jedem der fünf Räume.** Welt 3
(„Abgabetermin“): **Tinte trocknet nicht von selbst, nur im Licht einer
Lampe** (Header `wet: forever`). Beides prüft der Solver; für Welt 3 war
eine Regeländerung nötig, sie steht in `puzzle_rules.gd` UND `solver.py`,
mit eigenem Paritäts-Level (`par_wet_forever`). Der erste Raum hat die
Erklärkarte „Dauernass“. Welt 1 bleibt bei Reichweite 2 und sagt es
weiterhin nicht an.

### Die Lampe darf zusammen mit nasser Tinte eingeführt werden (G2)
G2 verlangt, dass der erste Raum einer Mechanik keine andere enthält. Die
Lampe trocknet nur nasse Tinte; ohne `wet` tut sie nichts. `check_rooms`
kennt deshalb `G2_REQUIRES = {"lampe": {"nass"}}`: Eine Mechanik darf mit
ihrer Voraussetzung zusammen auftreten, wenn die Voraussetzung schon
eingeführt ist. **Das ist eine Änderung an einer Prüfregel.** Ohne sie wäre
die Lampe nicht baubar; ich nenne sie ausdrücklich, damit Kiki sie kippen
kann. Für keine andere Mechanik gilt die Ausnahme.

### Der Einführungsraum der Presse hat Wurfweite 2
Drei Regeln stehen sich bei der Presse im Weg: der Raum darf nur die Presse
enthalten (G2), er darf keine Sackgasse haben (T2), und er darf nicht ohne
Echo lösbar sein. Ein Echo, das auf die Presse gerät, ist für immer weg.
`w03_05_01` löst das über die Form: Das Echo wird als Stufe gebraucht,
BEVOR die Presse erreichbar ist, und mit `radius: 2` lässt es sich von oben
nicht zurückholen und weiterwerfen. Keine Regel wurde gelockert; die
Wurfweite wird im Spiel aber nicht angezeigt.

### Zwei Räume haben unten ein offenes Loch
`w03_03_01` (Kaffeefleck) und `w03_05_01` (Presse). **Grund:** G2 verbietet
dort Pfütze, Radiergummi und Dornen als Gefahr unter dem Fleck oder der
Presse, und eine Grube ohne Tod wäre eine Sackgasse. „Aus dem Raum fallen“
ist seit Runde 1 eine der zwei Todesarten; benutzt wird sie hier zum ersten
Mal. Am Gerät prüfen, ob man das als Abgrund liest.

### Welt 3 wurde nach dem ersten Entwurf schwerer gemacht, nicht die Regel leichter
Der erste vollständige Entwurf von Welt 3 hatte ein Mittel von 40,0 und lag
unter Welt 2 (41,9); G3 verlangt mindestens 4 Punkte mehr. Ich habe rund 15
Räume umgebaut: Die meisten haben eine zweite Stufe bekommen, bei der
dasselbe Echo noch einmal gebraucht wird (holen und neu werfen), oder ein
zweites Echo, das für immer weg ist (Lücke, Pfütze). Level 8 und 10 haben
die Plätze getauscht, damit die Kurve steigt. Stand: 46,2. **Risiko:** Das
ist nah an dem, wovor D4 gewarnt hat. Ich habe keine Wege verlängert und
keine Serpentinen gebaut; jede zweite Stufe hat einen eigenen Satz. Aber
„erst das, was zurückkommt, dann das, was bleibt“ kommt in Welt 3 mehrfach
vor (w03_02_02, w03_02_03, w03_06_02, w03_08_02, w03_08_03). Das steht auch in `ROOM_REVIEW_W3.md`.

### Level 2 und 6 von Welt 2 haben einen Raum getauscht
Der Raum „Der Brocken ist die dritte Stufe“ (zwei Echos, Reihenfolge zählt)
lag zuerst in Level 2 und machte das erste Drittel schwerer als das zweite.
Er liegt jetzt in Level 6; der leichtere Falltür-Raum ist in Level 2.

### Abschlussmoment: ein Blatt über der Karte, einmal pro Welt
Nach dem ersten Abschluss eines Abschlusslevels fliegen die Sterne an, dann
erscheint ein Blatt: „Welt geschafft!“, Name, Sterne, „Die nächste Welt ist
offen“, ein Button zur Weltkarte. Nach Welt 3: „Alle Welten geschafft!“.
**Grund:** Der Auftrag will einen Moment, keinen Screen. Es gibt dafür
keinen Ton und keine eigene Grafik (Slot `world_done`, siehe
`SOUND_SLOTS.md`).

### Die Formregeln haben in Welt 2 und 3 rund 60 Umbauten erzwungen
Welt 3 hat viele kleine Räume; fast jede schlichte Form gab es in Welt 1
oder 2 schon. `tools/dev/shape_check.py` prüft G1, S1 und S2 in Sekunden
ohne Solver. Die Schwellen sind unverändert.

## Runde 5 (Geschichte, Fetzen, Finale, Optik)

### Abweichende Raumregeln sagen sich selbst an
Wurfweite, Wind und Dauernass hängen an den Header-Werten des Raums, nicht
an `note:`. `PuzzleLevelScene.rule_notes` leitet daraus die Karte ab
(„Kurzer Arm“, „Wind nach rechts/links“, „Dauernass“), das HUD zeigt die
Regel dauerhaft unter den Raumpunkten. **Grund:** So kann kein Raum die
Ansage vergessen, auch kein künftiger. Die Karte erscheint, wenn sich die
Regel gegenüber dem vorigen Raum des Levels ändert; im Abschlusslevel also
einmal, nicht fünfmal. `wet_actions` weicht in keinem der 123 Räume ab.

### Die Presse zeigt den nächsten Schritt, nicht den Takt
Offen: gestrichelter Stempel mit Pfeilen nach unten („beim nächsten Schritt
ist sie zu“). Zu: voller Stempel mit Pfeil nach oben. **Grund:** Der Auftrag
will, dass niemand zählt. Die Regel selbst ist unverändert. Ersetzt wurde
nur w03_08_01, dessen einziger Reiz das Zählen war.

### Offener Boden hat Zähne
Unter jeder offenen Zelle der untersten Reihe sitzt eine rote Zackenkante.
Betrifft w03_03_01 und w03_05_01.

### Der sechste Skin ist Petrol, nicht mehr Altgold
Gold ist für das Licht und die Sterne reserviert. Schwellen: 0, 12, 25, 45,
70, 100 von 117 Sternen.

### `drop_extra` gibt es nur im Solver
Der Auftrag sagt „in Solver und Regeln“. Das Spiel kennt keine Prüfung, ob
ein Tropfen verdient ist; es zählt ihn, wenn der Raum mit ihm verlassen
wird. Verschärft ist deshalb `solver.py` (`placement_sets`, `drop_why`) und
damit `check_rooms`. An `puzzle_rules.gd` ändert sich nichts, die Parität
ist unberührt.

### Was „Echos an anderen Stellen“ heißt
Verglichen werden die Mengen der Zellen, an denen im Lauf einer Lösung Tinte
abgelegt wurde: jede kürzeste Tropfen-Lösung gegen jede kürzeste
Hauptlösung. Ein Tropfen ist verdient, wenn er mehr Echos braucht oder wenn
keine kürzeste Tropfen-Lösung mit denselben Ablagestellen auskommt wie eine
Hauptlösung. Rund 20 Tropfen sind umgebaut; die meisten liegen jetzt eine Zelle
über dem Boden und verlangen ein Echo darunter, das man danach zurückholt.
**Schwäche:** Das ist verdient im Sinn der Regel, aber oft derselbe Griff.

### Der erste Fetzen des Spiels braucht ein Echo
In Welt 1, Level 1 gibt es noch kein Werfen. Ein verdienter Tropfen ist
dort nur mit einem Echo möglich; man holt ihn also erst, wenn man aus
Level 2 zurückkommt. Das Abschlusslevel von Welt 1 hat seinen Tropfen jetzt
in Raum 4, w01_10_03 hat dafür ein Echo mehr Budget.

### Drei Fetzen-Texte liegen in einem anderen Level
Innerhalb der Welt getauscht, damit der Text zur Mechanik passt
(`story.json`, Feld `order`): Welt 1 Texte 6 und 7 (Radiergummi liegt in
Level 6), Welt 2 Texte 1 und 2 (Sand liegt in Level 1), Welt 3 Texte 1 und 2
(nasse Tinte liegt in Level 1) sowie 5 und 6 (Presse liegt in Level 5). Die
Texte 9 bis 13 liegen an ihrem Platz. Im Reiter „Geschichte“ stehen sie in
der Reihenfolge der Texte, nicht der Level.

### Gesehene Bildfolgen stehen bei den Notizen im Spielstand
Schlüssel `seq:<name>` im vorhandenen Notizen-Feld. **Grund:** kein neues
Feld im Savefile, alte Spielstände bleiben lesbar.

### Kamera statt größerer Zellen
Kleine Räume füllen den Bildschirm, weil die Kamera sie vergrößert (bis
1,7-fach, Mindestrand 22 px). Die Zellgröße bleibt 72 px; Eingaben werden
über `to_field` zurückgerechnet. **Grund:** `PuzzleGrid.CELL_SIZE` ist eine
Konstante, die an 31 Stellen steht; ein Maßstab pro Raum hätte jede
Zeichenroutine berührt.

### Echos stehen auf einem Sockel
Inky ist 80 % einer Zelle hoch. Ein Echo ist dieselbe Figur auf einem
flachen Tintensockel; zusammen füllen sie die Zelle. **Grund:** Sonst
schwebt Inky über einem kleineren Echo, auf dem er steht.

### Der letzte Raum hat eine eigene Blässe
In w03_12_05 fällt Inkys Deckkraft bis 0,24 statt 0,35. Der Raum endet mit
drei von drei Echos im Raum (Platte im Licht, Lücke, Stufe im Licht). Ohne
die Sonderstufe wäre er nicht blasser als jeder Raum, den man mit vollem
Verbrauch verlässt.

### Abschluss- und Bonuslevel: was dafür umgebaut wurde
Die Regeln A1 bis A5 in `check_rooms` verlangen: Abschlusslevel am
schwersten in der Welt, Bonuslevel über jedem normalen Level und darunter,
das Finale über allem. Dafür sind neu: in Welt 1 drei Räume des
Abschlusslevels und zwei des Bonuslevels, in Welt 2 ein Raum des
Abschlusslevels, in Welt 3 das ganze Abschlusslevel und ein Raum des
Bonuslevels. **Schwäche:** Das Abschlusslevel von Welt 1 (Mittel 53) ist
damit schwerer als das von Welt 2 (52,6). Verlangt war nur der Vergleich
innerhalb der Welt.

### Bonuslevel drehen keine Regel um
Der Auftrag erlaubt es („dürfen“). Ich habe es nicht getan: Der eigene
Papier-Look ist gebaut, eine umgedrehte Regel hätte neue Räume und neue
Solver-Fälle gebraucht.

### Kein Zeichen-Skill benutzt
Alle Elemente sind in der Engine gezeichnet (`element_run.gd`,
`mech_cell.gd`). Ich habe keinen Skill installiert und keine SVG-Dateien
angelegt.

## Runde 6 (Sterben können)

### Dornen bleiben seitlich passierbar
R1 nennt „Dornen“ in der Liste der tödlichen Zellen. Dornen waren aber nie
gesperrt: Man läuft seit Welt 2 seitlich hindurch, nur Hineinfallen tötet,
und genau das sagt ihre Karte. **Grund:** Seitlich tödliche Dornen machten
acht Räume in Welt 2 unlösbar und nähmen der Mechanik ihren Witz (der Weg
ist frei, der Sturz nicht). Die Todesart „Dornen“ gibt es über den Sturz.
Als Frage an die Regie im Bericht zu Phase 1.
**Von der Regie abgelehnt (Antwort auf Phase 1):** Dornen töten immer, auch
seitlich: Was tödlich aussieht, tötet. Vier Räume wurden dadurch unlösbar
(w02_03_01, w02_03_02, w02_07_02, w02_09_03) und mit dem kleinsten Eingriff
repariert (`tools/dev/spike_fix.py`): Die Dornen stehen jetzt neben dem Weg
oder hängen an Wand und Decke. Phase 3 und 4 bauen die Räume neu.

### Kurvenregeln sind bis Phase 4 Warnungen
W6, A1, A2, A5 und die Score-Vergleiche in A3 melden `WARN`, nicht `FAIL`.
**Grund (Regie):** Sie werden am Ende von Phase 4 mit neuen Zielwerten neu
gefasst. Alle anderen Regeln bleiben Fehler.

### Die offene Presse sagt „nicht drunter“
Offen hängt der Stempel sichtbar oben, die Zelle darunter ist rot schraffiert
mit Pfeilen nach unten. **Grund (Regie):** Die Presse war für Inky nie
passierbar; die Zeichnung muss das sagen. Kandidat zum Streichen in Phase 3.

### „Das letzte Stück“ kommt nach dem ersten Auflösen wieder
Beim ersten Auflösen überhaupt (Merker `_aufgeloest` im Spielstand) zeigt
`on_death` die Karte noch einmal, egal in welchem Raum.

### Presse und Lichtfalle: unten fest, oben tödlich
Bei ungeradem Takt ist der Stempel unten und die Zelle fest; der Schritt
bleibt ungültig, weil dort eine Wand ist, nicht weil er gefährlich wäre. Bei
geradem Takt ist die Zelle offen, und wer hineingeht, wird mit diesem Schritt
gestampft. **Grund:** So war die Regel immer; neu ist nur, dass der Schritt
unter den offenen Stempel nicht mehr verweigert wird.

### Die Wegsuche geht nie durch den Tod
`pathfind` verwirft jeden Zwischenzustand, in dem Inky tot ist, und nimmt
einen tödlichen Zustand nur an, wenn Inky genau auf der angetippten Zelle
stirbt. Ein Tipp auf die Luft über einer Pfütze oder auf eine Zelle hinter
ihr tut nichts („Kein sicherer Weg“). **Grund:** Der Tod in der Pfütze muss
sich nach eigener Schuld anfühlen, nicht nach Fehleingabe.

### Einführungsräume: der Tod ist echt
T2 („keine Sackgasse im Einführungsraum“) ist ersetzt: Im Raum, der eine
Gefahr einführt, muss man an ihr sterben können (`check_rooms` rechnet es
nach), die Karte nennt den Tod, und `on_death` zeigt sie danach wieder.

### Die Karte zum letzten Stück steht im Turm-Raum
„Das letzte Stück“ hängt an w01_03_01 (zwei Echos, Budget zwei): Der dritte
Wurf dort löst Inky auf, der Raum beginnt neu, die Karte kommt wieder. Mehr
als ein paar Sekunden kostet der Versuch nicht.

### Tintenreihe statt Balken
Unter Inky und oben im Bild steht die Tinte als Tropfenreihe: voll = noch in
ihm, hohl = hergegeben. Das letzte Zeichen ist Inky selbst (ein kleiner
Helm). Ist alles hergegeben, ist der Helm blass und rot gestrichelt umrandet.

## Runde 6, Phase 3 (Pilot)

### Räume entstehen vom Irrweg her
Im Bauplan stehen unter der Ideenzeile drei Zeilen `! irrweg:`, `! gedanke:`,
`! strafe:`. `mkrooms.py` schreibt sie als Kommentar ins Manifest
(`# irrweg w01_05_01: …`), `levels.py` liest sie, das Spiel ignoriert sie.

### `trap: mx,y` meint einen Schritt
Ohne `m` prüft der Solver zuerst einen Wurf auf die Zelle. In w02_06_01 ist
der erste Zug des Irrwegs aber der Sprung hinunter, und auf dieselbe Zelle
wäre auch ein Wurf gültig. Als Falle zählt nur `trap_kind` „tot“ oder
„unlösbar“; die mechanisch gesetzten Einträge der übrigen Räume zählen nicht.

### Länge bis 16, W4 nur Warnung
R2 erlaubt jetzt 4 bis 16 Aktionen (Zielwerte der Regie für Welt 2 und 3).
W4 (höchstens 20 % der Räume ohne Spielraum) ist Warnung: Die Zielwerte
verlangen ink == par, also das Gegenteil.

### Der Abgrund in w01_05_03
Ein offener Raumrand unter der Brücke. Vor dem Radiergummi kann in Welt 1
sonst keine Tinte verloren gehen, und er ist das Gegenstück zur Pfütze: Sie
behält, was man ihr gibt, er nicht.

### Welt 3 ohne „tot“ im ersten Zug
Ein erster Zug, der sofort tötet, geht ehrlich nur über eine Falltür unter
dem Start. Das Muster tragen w01_05_02 (Wurf auf die Platte) und w02_06_02
(Brocken auf die Platte). Für Welt 3 wäre es die dritte und vierte
Wiederholung gewesen; der Zielwert ist deshalb verfehlt, nicht erschummelt.

## Runde 6, Phase 4 (alle Welten vom Irrweg her)

- **Kurvenregeln neu gefasst.** Maß ist nicht mehr der alte Score, sondern das
  Gewicht eines Levels: der Median der Zustände ohne Tropfen, Lehrräume
  ausgenommen (`challenge.json`). Fehler: W6 (der Median steigt von Welt zu
  Welt), I4 (jedes Level ab Welt 1, Level 4 ist vom Irrweg her gebaut).
  Warnung bis zur Antwort der Regie: A1, A2, A3, A5, W6d. W4 ist gestrichen
  (die Zielwerte verlangen ink == par).
- **Presse bleibt in Welt 3** (zwei Räume mit echtem Irrweg in Level 5, einer
  im Finale). Keine alte Mechanik kam zurück.
- **Zielwerte ehrlich verfehlt statt erzwungen:** 14 von 36 Leveln treffen
  alle. Keine Nischen oder Gefahren ohne Aufgabe für eine Kennzahl.
- **Decken-Dornen** werden hängend gezeichnet (`element_run.gd`).

## Runde 6, Phase 5a

- **Eine Tür schließt nie auf etwas.** Sie bleibt offen, solange Inky, ein
  Echo, ein Block oder ein Brocken in ihrer Zelle ist (`door_open` in beiden
  Regeldateien). Das war schon das Verhalten; neu ist, dass die Darstellung
  danach zeichnet.
- **Platten und Türen tragen Gruppenfarbe und Zeichen** (Orange mit Raute,
  Blauviolett mit Ring). Türen öffnen nach oben, Falltüren klappen nach unten.
- **Inkys Vorlage schaut nach rechts** (`InkySprite.ART_FACING`); `facing_test`
  hält das fest.
- **Zustands-Median als Zielwert:** 300 (Welt 2), 450 (Welt 3).

## Animierter Titelscreen (Auftrag `auftraege/titel_und_icon.md`, Teil 2)

- **Ein Zeitstrahl.** `title_screen.gd` setzt jeden Zustand aus der Zeit `t`
  seit Start (`_apply`). Überspringen stellt `t` auf das Ende; der zweite
  Besuch beginnt dort, mit ausgeflossener Tinte.
- **Ein Shader für Papier, Lasur, Tinte und Welt** (`title_ink.gdshader`) aus
  gebackenen Karten. Die Tinte bewegt sich nur über zwei Schwellwerte
  (Aufplatzen, Weiterfließen). Nichts wird verzerrt.
- **Die Rohebenen liegen in `textures/title/quelle/`** (mit `.gdignore`), damit
  sie nicht doppelt im Export landen. Im Spiel sind nur die gebackenen Karten.
- **Kurze Displays (16:9):** Die Vorlage ist auf die Breite skaliert und oben
  verankert; reicht die Höhe nicht, rückt sie bis 110 Design-Pixel nach oben,
  und Inky, Lache und Knöpfe rücken verkleinert (bis 80 %) nach. Die Tinte
  endet dann über der Lache.
- **Inky auf dem Titel** nutzt dieselben Bilder wie im Spiel, aus denselben
  Quellsheets in 384 statt 96 Pixeln gerechnet (`textures/title/inky/`), sonst
  wäre er neunfach vergrößert und unscharf. Ein Skin mit eigener Form
  (`anim_dir`) nimmt seine eigenen Strips.
- **Die Welt verschiebt sich um 5 Design-Pixel** hinter der Tinte (langsam,
  `PARALLAX_PX`). Das Vorlage-Video zeigt das nicht; der erste Auftragstext
  verlangt es, die Ergänzung verbietet nur Verzerren und Pulsieren. Mit
  "Bewegung reduzieren" ist es aus.
- **"Bewegung reduzieren"** ist eine neue Einstellung (`reduce_motion`): kein
  Kamerastoß, keine Parallaxe, kein Atmen der Knöpfe, keine Lichtpunkte, das
  Leuchten des Schriftzugs steht auf mittlerer Stärke.

## Origami und Tuschebild, Lauf A, A0: Welt 3 „Schreibtisch“ geparkt

Auftrag `auftraege/origami_tusche/PLAN.md`, Teil 6.

- **Ort.** Alles der alten Welt 3 liegt unter
  `game/levels/_parked/schreibtisch/`: die 13 Manifeste, `rooms/` (41 Räume),
  `plans/w03.txt`, der Katalog `LEVELS.md` und unter `theme/` das Welt-Thema
  `world_3.tres` mit Hintergrund, Vordergrund, Wandkachel, Boss-Ebene (Lampe)
  und Weltkartenbild. Nichts ist gelöscht. Der Ordner hat dieselbe Form wie
  `game/levels`, darum lesen ihn die Werkzeuge ohne Sonderweg
  (`levels.parked_manifests()`).
- **Nicht im Export.** `levels/_parked/*` steht im `exclude_filter` aller drei
  Presets (`export_presets.example.cfg`, `.ci.cfg`, lokales `export_presets.cfg`).
- **Der Code der alten Mechaniken bleibt** (nass, Lampe, Presse, Kaffeefleck,
  dünnes Papier, Zahnlücke), ebenso ihre Erklärkarten in `notes.json`.
- **Die geparkten Räume laufen weiter:** `tools/dev/parked_replay.gd` (spielt
  jede gespeicherte Lösung aus `tools/dev/solutions_parked.json` durch die
  echten Regeln und lädt das geparkte Thema) und
  `python tools/solver/verify_all.py --parked`. Beides blockiert nichts.
  `export_solutions.py` schreibt beide Lösungsdateien.
- **Spielstand Version 3.** Version 2 wird migriert (`GameState._migrate_v2`):
  Einträge `w03_*` (Sterne, Fetzen, laufender Durchgang), der geheime Ausgang
  von Welt 3, die Bildfolge `finale` und die Erklärkarten, die es nur in der
  alten Welt 3 gab (nass, lampe, papier, presse, kaffee, zahnluecke,
  dauernass, nassplatte), verfallen. Welt 1 und 2 bleiben unverändert. Der
  gewählte Skin bleibt, wenn die Sterne noch reichen, sonst Tusche.
  Getestet in `smoke_test`.
- **Die Fetzen-Texte der alten Welt 3** stehen in `story.json` unverändert
  unter dem Schlüssel `geparkt_schreibtisch` statt `3` (in `scraps` und
  `order`). Sonst hätten die neuen Level von Welt 3 die Schreibtisch-Texte
  gezeigt. Kein Wort ist geändert.
- **Das Finale gehört zur LETZTEN Welt** (`LevelCatalog.is_finale`): die
  Inszenierung „Das letzte Stück“, die Bildfolge `finale`, der Abspann, der
  goldene Rand der Spur des Ersten und in `check_rooms` die Regeln A2 bis A4.
  Solange die letzte Welt kein Abschlusslevel hat, spielt nichts davon; nach
  Welt 2 kommt `welt2` und dann die Weltkarte, kein Abspann.
- **Unvollständige Welten** sind in `check_rooms` und `check_challenge` ein
  Hinweis („Welt N unvollstaendig“), kein Fehler, aber nur für die Welten in
  `levels.WORLDS_IN_PROGRESS`. Welt 1 und 2 werden ohne Abstriche geprüft,
  `--partial` wird dafür nicht gebraucht.

## Origami und Tuschebild, Lauf A, A1: vier Welten

- **Vier Welten:** 1 Notizbuch, 2 Wüste, 3 Origami, 4 Tuschebild
  (`LevelCatalog.WORLD_COUNT`, `WorldInfo.NAMES`, gespiegelt in
  `tools/solver/levels.py`). Vollständig sind das 52 Level, 164 Räume,
  52 Fetzen, 156 Sterne. Welt 3 und 4 sind im Bau
  (`levels.WORLDS_IN_PROGRESS`).
- **Gezählt wird, was es gibt.** Sterne einer Welt und im Abspann: vorhandene
  Level mal drei. Fetzen: vorhandene Level, deren Welt Texte hat
  (`Story.has_scrap`); eine Welt ohne Texte hat im Reiter „Geschichte“ keine
  Seite, ihre Level haben trotzdem den Tropfen als dritten Stern. Geheime
  Ausgänge im Abspann: Welten mit Bonuslevel.
- **Freischaltung über die Lücke, ohne Dev-Schalter.** Eine Welt öffnet, wenn
  alle Welten davor „durch“ sind (`LevelCatalog.world_done`): mit
  Abschlusslevel, wenn es geschafft ist; ohne Abschlusslevel (im Bau), wenn
  alle ihre vorhandenen Level geschafft sind; eine Welt ganz ohne Level hält
  niemanden auf, ist selbst aber zu („noch nicht gebaut“). Innerhalb einer
  Welt öffnet ein Level nach dem vorigen VORHANDENEN; Lücken in den Nummern
  zählen nicht. Folge für den Pilot (Level 1, 5, 10): nach dem Abschlusslevel
  von Welt 2 kommt w03_01, dann w03_05, w03_10, dann die Level von Welt 4.
  Sobald Welt 3 ein Abschlusslevel hat, gilt von selbst wieder nur dieses.
- **Weltkarte.** Vier Welten in zwei Spalten, Welt 1 unten. Der Abstand der
  Zeilen folgt der Höhe; Bilder, Abstände und Trefferflächen haben einen
  gemeinsamen Maßstab (`OverviewCanvas.zoom`: 0.67 auf 16:9, 0.92 ab 20:9),
  die Schrift bleibt gleich groß. Geprüft in `worlds_test` (16:9, 20:9, 21:9)
  und `safe_area_test` (mit Rändern): kein Name unter einem fremden Bild oder
  auf einem anderen Namen. Das Licht liegt über Welt 4.
- **Platzhalter** für Welt 3 und 4 (Weltkartenbild, Hintergrund, Wände):
  im Code gezeichnet oder eingefärbt, siehe `ART_INVENTORY.md`. Rot bleibt
  tödlich, Blau gut, Gold dem Licht und den Sternen vorbehalten: Die Themen
  nutzen Mint, Flieder, Creme, Petrol (Welt 3) und Reispapier, Schwarz
  (Welt 4); das rote Siegel steht nur im Weltkartenbild von Welt 4.
- **Raumwechsel:** Welt 1 Tintenwisch, Welt 2 Schriftrolle, Welt 3 und 4
  vorerst Tintenwisch (`scroll_wipe` nur in `world_2.tres`).
- **Skin-Schwellen:** Farben 0, 12, 25, 45, 70, 100; Stile 20, 35, 55, 80,
  105, 130, 150 (vorher endeten sie bei 110 und 117). Mit den 78 Sternen, die
  es in Lauf A gibt, sind die letzten vier Stile und Petrol nicht erreichbar.
- **Geschichte.** `finale` läuft nach dem Abschlusslevel von Welt 4. Das gibt
  es noch nicht: Es spielt nichts. `welt2` läuft weiter nach Welt 2. An den
  Texten in `story.json` ist nichts geändert. Offen für Lauf B: Fetzen `3` und
  `4` (PLAN 5.2, 5.3) mit `order`, Welt 2 Fetzen 11, `welt2` Bild 3, neue
  Folge `welt3` (dazu `Story.SEQUENCES` und `SEQUENCE_TITLES`), `when` von
  `finale`, der Hinweistext `_hinweis`.
- **Zielwerte** (`check_challenge.TARGETS`): Welt 3 etwas unter Welt 2
  (Zustände min 160, Median 250, Sackgassen 0.18, ein Raum mit par 2,
  ink == par in 2 von 3), Welt 4 mit den Werten der alten Welt 3. Beide sind
  vorläufig (`PROVISIONAL`).
- **`worlds_test`** prüft das alles. Solange Welt 3 und 4 keine Level haben,
  stellt er ihnen erfundene in den Katalog (nur im Speicher).

## Lauf A, A2: Regeln der Welten 3 und 4

Die Regeln aus `docs/auftraege/origami_tusche/PLAN.md`, Teil 2, stehen in
`puzzle_rules.gd` und `tools/solver/solver.py`. Der Zustand trägt neu:
Schiffe, Koi mit Richtung, Bambushöhen, Strichzellen je Pinsel-Echo. Bewiesen
durch `tools/solver/test_new_rules.py` (Regelfälle), den Paritätscheck (ganzer
Zustandsraum der Paritätsräume und aller Testräume, mit Wurfvorschau) und
`tools/dev/new_rules_test.gd` (Ereignisse, Vorschau, Szene). Wo der Plan etwas
offen ließ, gilt das Folgende. Jede Auslegung ist ein Vorschlag an die Regie,
keine stille Änderung.

### Faltboden
- **Platte direkt über einem Faltboden ihrer Gruppe:** Ein Objekt, das in die
  Plattenzelle fällt, fällt durch (im Fall drückt es die Platte noch nicht).
  Inky bleibt stehen (er drückt sie mit dem Schritt). **Grund:** Der Faltboden
  wird wie die Tür abgeleitet; ein fallendes Objekt steht nirgends.
- **`fold: inverse`:** Auch der verkehrte Boden faltet sich nie in etwas
  hinein. Ein offener Faltboden ist Luft und damit ein gültiges Wurfziel.

### Papierschiff
- **Ein Schritt, der etwas vom Schiff schiebt, zählt als Schritt aufs Schiff:**
  Inky schiebt Block oder nasses Echo hinunter, steht auf dem Schiff, es fährt.
  Ein Kletterschritt (Leiter) startet keine Fahrt.
- **Überfahrene Zellen gelten als betreten, mit allem:** Tropfen, Fass, Sauger,
  Tod (R1), Ausgang (Ende mit Sieg), Riss (versetzt Inky, die Fahrt endet).
- **„Frei“ über dem Wasser heißt: nicht fest.** Tödliche Zellen sind frei.
- **Die Fahrt läuft vor der Pipeline.** Für die Schere über dem Wasser zählt
  der Takt VOR der Aktion: offen bei geradem Takt.
- Die Schiffszelle ist fest und kein Wurfziel; Tinte fürs Schiff wirft man auf
  die Zelle darüber.

### Faltfrosch
- **„Landet“ ist die Ankunft, nicht der Zustand.** Wer auf einem blockierten
  Frosch steht, fliegt nicht, wenn der Bogen später frei wird. Was beim
  Raumstart über einem Frosch steht, bleibt stehen. **Grund:** Der Plan sagt
  „landet“ und „bleibt auf dem Frosch stehen wie auf einer normalen Stufe“.
- **Der Sprung läuft sofort, vor der Pipeline,** und am Ziel fällt Inky oder
  das Objekt sofort weiter (Ketten auch über einen Sturz hinweg). Für eine
  Schere im Bogen oder Ziel zählt der Takt vor der Aktion. Landet Inky erst in
  der Schwerkraft am Ende der Aktion auf einem Frosch, springt er dort.
- **Bogenzellen und Ziel sind durchflogen wie Zellen eines Sturzes:** Inky
  sammelt den Tropfen, stirbt an `x`, `^`, Wasser, Sperrzone; ein Echo geht an
  `x`/`^` verloren. Ein Riss wirkt nur am Ziel. Ein WURF, dessen Echo dabei
  einen Ausgang berührt, bleibt ungültig (wie bisher).
- **Festgeklebte Tinte wird nicht geschleudert** (Kaffeefleck oder Pinselpunkt
  über dem Frosch). Vom Magneten Gezogenes „landet“ nicht.
- **Nach acht Sprüngen** bleibt es auf dem Frosch stehen, auf dem es zuletzt
  gelandet ist. Ein nasses Echo behält im Flug seinen Trockentimer.

### Schere
- Keine neue Regel, der Code entspricht dem Plantext. **Aber:** Wie die Presse
  ist sie bei ungeradem Takt fest und schneidet, wer bei geradem Takt
  hineingeht, mit diesem Schritt. Zu Fuß ist sie nie passierbar (Test „BEFUND“
  in `test_new_rules.py`). Hindurch geht es nur innerhalb einer Aktion: mit
  dem Schiff, im Froschbogen, im Fall. Siehe Bericht A2, Frage an die Regie.

### Pinselpunkt
- **Hindernisse:** die Liste des Plans, dazu jede Zelle eines schon gezogenen
  Strichs (Striche kreuzen sich nie), Schiff, Koi, gefülltes Wasser (alle
  fest) und ein Tintenfresser. Alles andere Nichtfeste wird überstrichen:
  Platte, Leiter, Riss, Kaffeefleck, Ring, Sand, offene Tür, offener
  Faltboden. Ein waagerechter Strich macht die Zelle fest, ihre Funktion ruht
  (eine überstrichene Platte lässt sich nicht drücken).
- **Kleben wie am Kaffeefleck:** auch Tinte, die hineinfällt, hineingeschoben
  oder vom Koi hineingetragen wird. Nass lässt sich das Pinsel-Echo vom Punkt
  schieben, trocken nicht.
- **Der Strich entsteht, sobald ein trockenes Echo ohne Strich auf dem Punkt
  steht** (geprüft nach dem Wurf und nach jedem Schritt der Pipeline), einmal
  und endgültig, auch wenn er leer bleibt. Er verschwindet, sobald dort kein
  trockenes Echo mehr steht, auch durch Magnet oder Fresser.
- **`stroke: inverse`:** Der Strich liegt auf der Gegenseite und läuft auf das
  Echo zu. Seine Zellen sind dieselben wie beim Gegen-Zeichen (`e` wie `w`);
  neu ist nur `n`: die Leiter hängt nach unten. Die andere Lesart (Strich
  beginnt an der fernen Wand) unterscheidet sich im 10 Zellen breiten Raum
  fast nie und ist nicht gebaut.
- Senkrechte Strichzellen sind Leitern: Würfe und Objekte gehen hindurch.

### Koi
- **Eingeklemmt** (weder vor noch zurück) dreht er jede Aktion um, wörtlich
  nach Plan. Mehrere Koi ziehen nach Zeile, dann Spalte.
- **Er trägt nur, was direkt auf ihm steht** (auch einen Brocken). Was darauf
  gestapelt ist, fällt. Festgeklebte Tinte trägt er nicht.
- **Getragen betritt Inky die Zielzelle** wie bei der Schiffsfahrt. Stirbt er
  dabei, endet die Aktion dort.

### Bambus
- **„Ganz leer“ ist die Klammer des Plans, wörtlich:** Er wächst in jede nicht
  feste Zelle ohne Objekt, Inky, Strich, `E`, `X`, `*`, also auch in `x`,
  `^`, eine offene Tür, einen offenen Faltboden, eine Platte, einen
  Pinselpunkt. Die Zelle ist danach für immer Bambus.
- Er wächst nach Presse und Schere: Im selben Takt sind sie fest, er wächst
  nie in sie hinein.

### Sonstiges
- **Wegsuche:** Ein Tipp auf die Zelle über Schiff, Frosch oder Koi gilt als
  Ziel, auch wenn Inky von dort weitergetragen wird (`_carried_from`).
- **Erklärkarten:** die zwölf Texte aus PLAN 5.4 wörtlich; die Titel sind neu
  gesetzt. Kartenlänge jetzt höchstens zwölf Wörter.
- **D1 bleibt:** Die Schere (`L`, Todesart „light“) darf in keinem Raum
  stehen, bis A3 ihr die Todes-Animation gibt.

## Lauf A, A3: Darstellung der neuen Mechaniken als Platzhalter

Alle neuen Zellen sind im Code gezeichnet (`paper_art.gd`, eine Zeichenfunktion
je Mechanik), bis das Grafikpaket kommt. Was gezeichnet ist und was das Paket
bringen muss: `docs/ART_INVENTORY.md`, Abschnitt A3. Geprüft durch
`tools/dev/new_view_test.gd`. Regeln und Solver sind unberührt. Wo der Auftrag
etwas offen ließ, gilt das Folgende.

- **Welche Einkleidung gilt, sagt das Welt-Thema** (`WorldTheme.look`: 3 oder
  4). Die Schere ist die Lichtfalle `L` nur in Welt 3, das Siegel die Presse
  `z` nur in Welt 4, die Papierlaterne die Lampe `l` nur in Welt 4. In den
  anderen Welten bleiben alle drei, wie sie waren.
- **Die Todesart „light“ hat ihre eigene Animation** (geschnitten) und steht
  in `DEATH_OWN`: `check_rooms` D1 lässt `L` jetzt zu. Sie gilt für jede
  Lichtfalle, auch außerhalb von Welt 3.
- **Die offene Schere ist rot schraffiert wie die offene Presse.** Offen heißt
  bei beiden: Die nächste Aktion schlägt zu (`takt_strikes_next`). Der
  Kartentext „Offen ist sie harmlos“ passt dazu nicht (Befund aus A2, Frage an
  die Regie): Wer bei offener Schere hineingeht, wird mit diesem Schritt
  geschnitten.
- **Standflächen fast bündig:** Schiff, Koi und Frosch tragen 4, 5 und 6 px
  unter der Zelloberkante (im 72er-Raster), Inky wird dort um genau so viel
  tiefer gezeichnet (`support_drop`). Bewusst klein gehalten, weil Echo und
  Block auf ihnen NICHT tiefer gezeichnet werden (das werden sie nirgends).
- **Nichts wird langsamer.** Froschflug und Schiffsfahrt gehören zur
  auslösenden Aktion wie ein Sturz (Flug 0,2 s, Fahrt wie Schritte). Alles
  andere läuft nebenher: Klappen, Strich aufziehen, Bambus, Koi. Trägt der Koi
  Inky, läuft auch das nebenher (0,12 s); gewartet wird nur, wenn Inky danach
  in derselben Aktion noch fällt, stirbt oder den Raum verlässt.
- **Was der Zustand schon weiß, zeigt der Raum erst, wenn es sichtbar so weit
  ist:** Faltboden und Strich folgen dem Echo erst, wenn das Geschoss
  angekommen ist (wie Platte und Tür); die Koi schwimmen bei ihrem Ereignis,
  mit dem, was sie tragen; ein Echo, das auf einen Koi geworfen wird, kommt
  gleich dort an, wohin er es in derselben Aktion trägt.
- **Wurfvorschau:** Rahmen und Ring liegen auf der Endzelle (wie bei Wind).
  Nach Froschsprüngen endet die Wurflinie auf dem Frosch, der Bogen ist blass
  angedeutet. Am Pinselpunkt zeigt sie die Zellen des Strichs, im nassen Raum
  blasser und gestrichelt.
- **Erklärkarten:** `papier`, `wind`, `nass`, `lampe`, `presse` tragen in Welt
  3 und 4 den Titel der Einkleidung (Seidenpapier, Fächer, Frische Tusche,
  Papierlaterne, Siegel). Text und Zeichnung bleiben; eigene Zeichnungen je
  Welt gehören ins Grafikpaket.
- **Der Fächer** steht in Welt 3 auf der Wand am Raumrand, auf der Seite, von
  der der Wind kommt, auf halber Raumhöhe. Die Windstriche bleiben.

## Lauf B, Teil 0: Regeländerungen nach Lauf A

Auftrag: `docs/auftraege/origami_tusche/lauf_b/…/AUFTRAG_LAUF_B.md`, Teil 0.
Umgesetzt in `puzzle_rules.gd` und `tools/solver/solver.py`, bewiesen durch
`test_new_rules.py`, 13 neue Paritätsräume (ganzer Zustandsraum) und
`new_rules_test.gd`/`new_view_test.gd`. 0.2, 0.11 und 0.12 ändern nichts am
Code. Was Lauf A, A2 dazu sagte und hier anders steht, ist überholt.

### 0.1 Schere
- **Sie schnappt nach der Schwerkraft, nicht an der Stelle der Presse.** Der
  Auftrag sagt „am Ende jeder Aktion“ und „nur der Stand am Ende zählt“. Vor
  der Schwerkraft stünde Inky, der in ihre Zelle FÄLLT, am Ende einer ungeraden
  Aktion unversehrt in der zugeschnappten Schere, und wer seitlich in eine
  Schere über einem Schacht tritt, stürbe im Durchfallen. So gilt ohne
  Ausnahme: Am Ende einer ungeraden Aktion steht nie Inky oder Tinte in ihr.
  Die Presse bleibt, wo sie war.
- **Was durch den Schnitt nachfällt, fällt sofort** (zweite Schwerkraft); liegt
  es dann wieder in einer Schere, wird es auch geschnitten. Wer auf einem Echo
  in der Schere steht, stirbt also mit ihm.
- Blöcke und Brocken bleiben heil. Ein Strich endet weiter vor ihr. **Bambus
  wächst nie in sie hinein** (bisher, weil sie dann fest war; jetzt als Tabu
  wie `E`, `X`, `*`).
- Hindurchfallen, Fahrt, Bogen: frei. `takt_strikes_next` bleibt (nächster Takt
  ungerade). Die Wegsuche braucht keine Sonderregel: Sie rechnet mit dem Takt.

### 0.3 und 0.4 Koi
- **Landung vor dem Schwimmen, nur in der Spalte eines Koi:** Was dort freien
  Weg bis auf den Koi (oder auf seine Säule) hat, fällt zuerst, alles andere wie
  bisher in der Schwerkraft. **Grund:** Eine ganze Schwerkraft vor dem Koi hätte
  in Räumen mit Koi die Reihenfolge gegen Presse und Bambus verschoben (dieselbe
  Stelle verhielte sich je nach Raum anders) und den Fallenden ertränkt, unter
  den ein Koi erst noch schwimmt. So fängt er beide.
- Alle Koi: erst landet alles, dann schwimmen sie nacheinander.
- **Säule:** von der Zelle über ihm nach oben alles bis zur ersten Lücke, auch
  was auf Inkys Kopf liegt, und auch Inky an einer Leiter, wenn er lückenlos
  darüber ist. Festgeklebte Tinte beendet sie. Abgestreift wird ab dem untersten
  Stück, dessen Zielzelle nicht frei ist; geprüft vor dem Schwimmen.
- **Fracht in `x`/`^` geht verloren, in offenem Wasser oder Sand wie beim
  Hineinfallen, trocken auch in `f`.** Bisher überlebte ein getragenes Echo im
  Radiergummi; jetzt dieselbe Regel wie beim Schiff.

### 0.5 Schiff
- **Säule wie beim Koi, aber ganz oder gar nicht:** Passt ein Stück nicht, hält
  die Fahrt. Nach jeder Zelle wird sie neu bestimmt: Geht Fracht verloren oder
  klebt sie fest, fährt nur weiter, was lückenlos auf dem Schiff steht; gehört
  Inky nicht mehr dazu, endet die Fahrt und er fällt.
- Risse wirken auf Fracht nicht (sie wird getragen, sie fällt nicht).
- Festgeklebte Tinte über dem Schiff ist keine Fracht: kein Start von ihr aus.

### 0.6 und 0.7 Bambus
- **Geweckt wird am Ende der Aktion** (nach Schwerkraft, Schere, Lampe), er
  wächst also frühestens in der nächsten. **Grund:** Die Ankündigung muss eine
  Aktion lang zu sehen sein.
- **„Neben dem obersten Stück“ ist genau die Zelle links oder rechts auf dessen
  Höhe.** Ein bodengleicher Spross hat dort Wand: Ihn weckt nur, wer ihn verlässt.
- **Beim Raumstart schläft er immer,** auch neben oder unter Inky.
- **„Verlassen“** heißt: Zu Beginn der Aktion stand dort Inky, Tinte (nass oder
  trocken), Block oder Brocken, und zu einem der drei Zeitpunkte (nach dem Zug,
  vor dem Wachsen, am Ende) nicht mehr diese Art. Trocknen ist kein Verlassen;
  gefressen oder zerschnitten werden schon; das untere von zwei Echos wegnehmen
  auch. Hindurchfahren oder -fliegen innerhalb einer Aktion zählt nicht.
- Wach steht im Zustandsschlüssel, nur in Räumen mit wachem Bambus.

### 0.8 Platte über ihrem Faltboden
- Gilt im Fall für trockene Echos, Blöcke, Brocken (auch geschleudert, gerollt,
  geschoben). Nasses fällt hindurch. Nur die EIGENE Gruppe: Über einem Boden der
  anderen Gruppe fällt es weiter, wenn den nichts hält. `fold: inverse`
  unverändert: Das Gewicht öffnet den Boden.

### 0.9 und 0.10
- `H` ist Hindernis für waagerechte und senkrechte Striche. `stroke: inverse`
  ist überall entfernt; der Header wird wie jeder unbekannte ignoriert.

### Werkzeuge
- `check_challenge.py` speichert je Raum (`.challenge_cache.json`, `--fresh`
  rechnet neu). `solver._solvable_from` schlägt in einer einmal je Raum und
  Budget gerechneten Karte nach (`_alive_map`), dieselben Antworten.
- `export_solutions.py` lässt unlösbare Räume einer Welt im Bau aus (HINWEIS).

## Lauf B, Teil 1: Grafik (nur Darstellung)

- **Stehflächen nach den Streifen gemessen:** Schiff 9, Koi 6, Frosch 23 px (von
  72) unter der Zelloberkante. Der Frosch ist um 1,12 vergrößert, sonst füllt er nur die
  halbe Zelle. Fracht auf Schiff, Koi und Frosch ist um denselben Wert
  tiefer gezeichnet (`PuzzleLevelScene.cargo_drop`), damit kein Stapel schwebt.
- **Strich:** Zeilen 38 bis 110 des Streifens, bündig an der Zelloberkante, 60 von
  72 px hoch; so bleibt unten Luft und er sieht nie wie eine Wand aus. Nach links
  gespiegelt. Aufziehen 0,25 s, Rückzug 0,15 s zur Quelle.
- **Schere:** Bild 2 mit roter Schraffur, wenn die nächste Aktion schnappt
  (`takt_strikes_next`), sonst Bild 1. Das Schnappen hängt am ungeraden Takt am
  Ende der Aktion; ein zerschnittenes Echo bleibt bis dahin zu sehen. Kein Zustand
  zeichnet die Zelle als fest.
- **Bambus:** schläft um 0,17 rad geneigt und blasser, wacht sichtbar auf;
  „wächst gleich“ nur, wenn `bamboo_grows_next` es sagt.
- **Faltboden:** gefaltet = schmales Paket plus gestrichelter Umriss in
  Gruppenfarbe, fest = volle, dunkel gerandete Fläche mit Plakette.
- **Wand Welt 4:** `wall_fill_modulate` 2,2 (die Kachel hat im Mittel Helligkeit
  25 von 255). `w4_tusche_voll.png` ist waagerecht nicht nahtlos, deshalb legt
  `wall_fill_mirror` sie an jeder Kante gespiegelt. Welt 1 bis 3 unverändert
  gekachelt. Welt 3: Modulate weiß.
- **Hintergrund Welt 4** ist oben ausgerichtet (`background_top`), damit das
  Leuchten der Lampe auf jedem Seitenverhältnis im Bild bleibt. Der Kegel der
  Boss-Ebene atmet (`boss_breathes`).
- **Kranich:** nur Welt 3, höchstens einer je Raum, in etwa zwei von drei Räumen mit
  mindestens drei freien Zellen unter der Decke, Deckkraft 0,6.
- **Nicht benutzt:** `w3_falt_linien.png`, `w4_tusche_linien.png` (wie in Welt 1 und 2).
- **Raumwechsel** in Welt 3 und 4: Tintenwisch von Welt 1.

## Lauf B, Teil 3: Geschichte

Auftrag `auftraege/origami_tusche/lauf_b/.../AUFTRAG_LAUF_B.md`, Teil 3; PLAN Teil 5.
Alle Texte wörtlich aus PLAN 5.1 bis 5.3 (aus der Datei übernommen, nicht abgetippt).

- **Fetzen `3` und `4`** in `story.json`, je 13 Texte mit `order`. Ein Fetzen gehört wie
  bisher zum Tropfen (dritter Stern) seines Levels; das Bonuslevel 13 (über den geheimen
  Ausgang) trägt Text 13, das Abschlusslevel Text 12. Nichts an der Bindung geändert.
- **Welt 3, Text 6 und 8 getauscht** (Text 6 in Level 8, Text 8 in Level 6). Text 6
  nennt die Schere; die Schere kommt in Welt 3 erst in Level 8 („Schnipp“, so auch im
  Levelplan PLAN Teil 3), in Level 1 bis 6 gibt es keine. Die zwei Regeln aus 5.3
  („liegt in einem Level mit der Mechanik“ und „Texte 7 bis 13 bleiben“) lassen sich hier
  nicht beide halten. Gewählt: der Tausch mit Level 8, dem nächsten Scheren-Level. Text 8
  („Tausend Kraniche … vierzig“) nennt keine Mechanik; im Reiter „Geschichte“ stehen die
  Texte ohnehin in Textreihenfolge, die Erzählung liest sich dort unverändert. Die
  Alternative wäre Text 6 in Level 6 ohne Schere. **Regie entscheidet; Rücktausch ist eine
  Zeile in `order`.**
- **Welt 4, Text 1 und 6 getauscht** (Text 1 in Level 6, Text 6 in Level 1). Text 1 nennt
  den Koi, der in Level 6 eingeführt wird; Text 6 nennt keine Mechanik.
- Ohne Tausch passend: Welt 3 Text 4 Schiff (Level 4), Text 5 Frosch (Level 5), Text 10
  Seidenpapier (Level 10, Raum 1); Welt 4 Text 2 Strich (Level 2), Text 4 frische Tusche
  (Level 4), Text 5 Laterne (Level 5). Knick, Kranich, Wegwischen gelten nicht als
  Mechanik aus der Liste in 5.3.
- **`story_test`:** `FULL_WORLDS = [1, 2, 3, 4]` (52 Fetzen). Texte an ihrem Platz ab 9
  (Welt 1 und 2, wie Runde 5) bzw. ab 7 (Welt 3 und 4, PLAN 5.3), Ausnahme `MOVED`
  (w03_06, w03_08). `welt3` muss nach w03_12 kommen.
- **Welt 2, Fetzen 11** und **`welt2`, Bild 3** neu (Lauf B erlaubt beides). Der Titel
  „Der Erste“ für `welt2` bleibt.
- **Bildfolge `welt3`** nach dem Abschlusslevel von Welt 3, drei Bilder. Bilder gibt es
  keine: `StorySequence` zeigt wie bei allen Folgen ohne Datei den gezeichneten
  Platzhalter („Bild n fehlt noch“ plus Beschreibung). Titel im Reiter „Der Kranich“
  (von mir), Knopfform 4 (`UiKit.PILL_FORMS`, neben 3 und 1). Pfade in `ART_INVENTORY.md`.
- **`finale`** läuft nach Welt 4 (`when` angepasst; der Code tat das seit A1 schon über
  `LevelCatalog.is_finale`). Die Beschreibung von Bild 1 sagt jetzt, dass die Lampe über
  dem großen Tuschebild hängt; die Textzeilen sind unverändert. Das Licht auf der
  Weltkarte lag schon über Welt 4 (`world_map.gd`, `center_of(WORLD_COUNT)`).
- Die Spur des Ersten in Welt 3 und 4 (5.1, letzter Punkt) war schon aus Teil 1 da
  (`spur_w3`, `spur_w4`).
- `geparkt_schreibtisch` unangetastet. `_hinweis` nennt die neuen Regeln.

## Lauf C, Teil 2 bis 4

Auftrag `auftraege/origami_tusche/lauf_c/Inkarus_Lauf_C/AUFTRAG_LAUF_C.md`. Nur
Darstellung; `puzzle_rules.gd` und `solver.py` unverändert.

### Teil 2: keine Tintenleiste mehr unter Inky

- `MiniInkbar` (Kind von Inkys Node, `puzzle_level.gd`) ist weg, samt `INKBAR_Y`
  und `INKBAR_SINK`. Die Tropfenreihe in der Kopfzeile (`LevelHud.InkRow`) ist die
  einzige Tintenanzeige im Raum, in allen vier Welten. Damit verdeckt nichts mehr
  Schiff oder Koi unter Inky.
- Beide Reihen zeichneten dasselbe (`InkDrops`: voll = frei, leerer Umriss = liegt
  in einem Echo, Umriss mit Klecks = verbraucht, Helm = Inky, rot gestrichelt und
  pulsierend = der nächste Wurf löst ihn auf). Nur die Leiste unten hatte einen
  hellen Streifen dahinter; den braucht die Kopfzeile nicht (heller Zettel).
- **Neu oben: nass.** Liegt ein Echo, das noch nicht getrocknet ist, ist sein
  Platz wasserblau gefüllt (`COLOR_WATER`) mit zwei blauen Spritzern darüber, wie
  auf der Karte „Nasse Tinte“. Nass steht vor trocken. Gezählt werden nasse
  Echos, die sich zurückholen lassen (`PuzzleLevelScene.wet_ink`, nicht auf `t`).
  Die Kopfzeile wird nach jeder Aktion neu gesetzt (`_update_hud`), Trocknen
  ohne Tintenänderung erscheint also sofort.
- Die Reihe ist etwas größer (Faktor 2,0 statt 1,7, `InkRow.SCALE`), Unterkante
  wie bisher bei 232 (die Erklärkarten liegen darunter, SafeArea wie bisher).
- Farben unverändert: rot nur für tödlich, blau für gut bzw. Wasser.
- Tests: `safe_area_test` prüft, dass unter Inky nichts hängt und die Reihe oben
  steht; `echo_anim_test` statt „die Tintenreihe rückt mit“ jetzt „keine Leiste
  unter Inky“; `new_view_test` prüft nass und trocken in der Kopfzeile;
  `menu_shot` stellt die Zustände nur noch oben. Erklärkarten, Tutorial und
  Titelbild zeigen keine Leiste (angesehen).

### Teil 3: Grafik

- Knoten: `special_form` kennt vier Formen (`SPECIAL_FORMS = 4`), Welt 4 nimmt
  `knoten_boss_4` und `knoten_bonus_4`. Welt 1 bis 3 unverändert.
- Bildfolge `welt3`: die drei Bilder liegen unter den Pfaden, die `story.json`
  schon nannte; `StorySequence` nimmt eine Datei, sobald `ResourceLoader.exists`
  sie findet. Kein Code.
- Bambus-Streifen und Karte `bambus` ersetzt, `object_strips.json` unverändert.
- Neue Karte `bambus_schlaf` („Schlafender Bambus“, Text wörtlich aus dem Auftrag,
  11 Wörter). Die alte Karte `bambus` sagte das Schlafen schon; ihr Text heißt
  jetzt wie ihr neues Bild: „Wach wächst er jede zweite Aktion. Ein Deckel hält
  ihn klein.“ (11 Wörter; T1 hält). In der Kartenliste steht `bambus_schlaf` vor
  `bambus`.
- Reihenfolge der Karten im Raum: wie im Header (`note: a,b` → a links, b
  rechts, `PuzzleLevelData` → `_show_notes` → `HBoxContainer`). Für w04_08_01
  also `note: bambus_schlaf,bambus` (im Plan `note bambus_schlaf,bambus`).

### Teil 4: Darstellungsfehler

- **Sterne auf der Weltkarte:** Der Zähler war richtig (`WorldInfo.stars_of`:
  drei je Level, das es gibt). `weltkarte.png` aus Lauf B stammt aus Teil 1, als
  Welt 3 und 4 nur ihre drei Pilot-Level hatten (9 Sterne). Neu aufgenommen:
  39 je Welt, 156 gesamt.
- **Echo auf gefülltem Wasser:** Die Tinte einer gefüllten Pfütze stand am
  Wasserspiegel (halbe Zelle), wer darauf stand, an der Zelloberkante. Jetzt
  steigt die Tinte bis an die Oberkante (`PuddleCell.FILLED_TOP`); Echo und Inky
  stehen bündig. Gilt in allen Welten, weil es derselbe Fehler war (in Welt 1
  und 2 schwebte Inky auf gefüllten Pfützen genauso); Regeln unberührt.
- **Strich über eine Zelle:** zweimal die Hälfte des trockenen Endes, eine
  gespiegelt (`StrokeLayer._draw_stroke`); beide Enden laufen aus. Längere
  Striche unverändert.
- **Schlafender Bambus:** mit dem neuen, dickeren Halm angesehen (geneigt 0,17
  rad, `SLEEP_TONE`): Knoten und Blätter sind klar zu sehen, er liest sich als
  Bambus. Nichts geändert.
- Bilder: `tools/dev/lauf_c_shot.gd` (`-- doc` nach `docs/screenshots/lauf_c/`).

## Lauf D, Teil 1: Regeln

Auftrag: `docs/auftraege/origami_tusche/lauf_d/AUFTRAG_LAUF_D.md`, Teil 1.
Umgesetzt in `puzzle_rules.gd` und `tools/solver/solver.py`, bewiesen durch
`test_new_rules.py` (Abschnitt „Lauf D, Teil 1“, die Testräume gehen über
`--export` in `parity/new_rule_cases.txt`), zwei neue Paritätsräume mit ganzem
Zustandsraum (`par_los_corner`, `par_frog_impact`), `new_rules_test.gd` und
`new_view_test.gd`. `rooms_lib.CACHE_VERSION` 15.

### 1.1 Sichtlinie nicht durch geschlossene Ecken
- `line_of_sight` (Bresenham wie bisher): Geht ein Schritt in x **und** y
  zugleich, ist er gesperrt, wenn beide Eckzellen `(x+sx, y)` und `(x, y+sy)`
  fest sind (`is_solid`: Wand, Objekt, Block, geschlossene Tür, Faltboden …).
  Eine feste Ecke allein sperrt nicht. Start- und Zielzelle der Linie können
  keine Eckzelle sein.
- Eine Funktion für alles: Werfen (`throw_outcome`, damit auch die Wurfziele
  der Vorschau, `valid_throw_targets`), Zurückholen (`can_suck`) und die
  Gesten-Begründung in `level_input.gd` rufen dieselbe `line_of_sight`.

### 1.2 Der Frosch wirft immer
- Neu `frog_path`: die freien Bahnzellen `(P.x+fd, P.y-1)`, `(P.x+2fd, P.y-1)`,
  `(P.x+3fd, P.y)` bis vor die erste belegte. Belegt heißt: außerhalb des Raums,
  fest, Objekt oder Inky (wie bisher im Bogen). Ersetzt `arc_free`.
- Der Flug endet in der letzten freien Bahnzelle; von dort fällt der Flieger
  normal. Die Endzelle wirkt wie eine Landezelle (Inky: `_fall_cell`, also
  Tropfen, Riss, Tödliches; Objekte: der Anfang der Fallschleife, also auch
  Pfütze, Sand, Klebendes). Die durchflogenen Zellen davor wirken wie bisher
  der Bogen (Tropfen, Tödliches; ein Riss wirkt nur an der Endzelle).
- Ist schon die erste Bahnzelle belegt, hüpft er nur und bleibt auf dem Frosch,
  ohne zweiten Wurf in derselben Aktion. Der Hüpfer zählt als Wurf der Kette.
- Ereignis `frog` hat jetzt eine Bahn von 0 bis 3 Zellen (`path`), `to` ist die
  Endzelle (beim Hüpfer der Start) und `hit` die Zelle, an der der Flug
  anstößt (`(-1, -1)` beim vollen Flug). Der Hüpfer steht als Ereignis in der
  Liste (Animation), auch in der Wurfvorschau (`flings`, im Solver als
  `(von, von)`).
- Gleich für Inky, Echos (auch nass) und Blöcke. Brocken bleiben ungeworfen.
- Darstellung: Der Flug folgt den Bahnzellen (`PaperArt.flight_point`: gerade
  bis an die Zellgrenze, ein Viertelbogen um jede Zellmitte), berührt also
  Nachbarzellen höchstens in einer Ecke und schneidet keine feste Zelle. Der
  alte Parabelbogen (`arc_point`) streifte die Zelle über dem Frosch und über
  dem Ziel. Am Hindernis stößt der Flieger an (`impact_point`, ein Stück auf
  die Zelle zu und zurück, Staub), dann fällt er. Gilt für Inky, das
  Wurfgeschoss, geschobene Objekte und die Vorschau-Linie.
- Neue Karte `frosch_aufprall` („Aufprall“: „Steht etwas im Weg, endet der
  Flug davor. Dann fällst du.“), Bild vorerst das Froschbild. Eine Karte
  „Ein Echo im Bogen zähmt ihn“ gab es in `notes.json` nicht; der zahme Frosch
  steckt in Ideen-, Gedanken- und Strafzeilen von w03_05_03, w03_06_03,
  w03_09_01 und w03_12_03 (Teil 3).

### 1.3 Prüfung F1 in `check_rooms`
- Fehler, wenn ein Frosch, der in der Lösung, der Tropfen- oder der
  Geheim-Lösung des Solvers oder im Fallen-Zug (Header `trap`, dieselbe Zugwahl
  wie `trap_kind`) wirft, im Moment des Wurfs eine feste Zelle
  `(P.x+2fd, P.y)` hat. Gemessen durch Nachspielen und Mitschreiben jedes
  `frog_path`-Aufrufs.
- Näherung: je Linie die eine Lösung, die der Solver ausgibt (nicht alle
  Minimallösungen), und von der Falle nur der erste Zug. Wörtlich nach
  Auftrag zählt auch ein verkürzter Flug, der die Zelle gar nicht erreicht
  (w03_12_03: Flug endet in der ersten Bahnzelle).

## Lauf D, Teil 2 und 4

### Teil 2: Steuerung („Ein Tipp ist ein Auftrag“)

- Neue Wegsuche `TapPath` (`game/scripts/puzzle/tap_path.gd`). Die Spielregeln
  und `PuzzleRules.pathfind` bleiben unberührt (dort arbeitet parallel der
  Regel-Lauf); das Spiel ruft `pathfind` nicht mehr auf. Der Solver kennt weiter
  nur Einzelschritte.
- Breitensuche über Inkys Zelle statt über den ganzen Zustand: jede Zelle
  höchstens einmal. Damit gibt es kein Warten, kein Hin und Her und keinen Umweg
  für Schere, Koi, Presse oder ein nasses Echo, in allen Welten (2.2).
- Die Schritte laufen über `apply_move`/`apply_climb` auf den echten
  Folgezuständen. Kommt Inky in einer betretenen Zelle nicht zum Stehen, obwohl
  sie vor dem Schritt Boden hatte (er stirbt dort, eine Platte faltet den Boden
  weg, Frosch, Schiff oder Koi tragen ihn fort), sucht `TapPath` von dort weiter,
  als stünde die Welt still („Geist“). Ausgeführt wird der Weg nur bis zu diesem
  Schritt; dort tun die Regeln, was sie tun (Tod, Sturz, Flug). Bei gleicher
  Länge gewinnt der Weg ohne Geist-Schritt.
- Tödliches ist Ziel und Durchgang (2.1): Schere, Dornen, Radiergummi, Fresser.
  Wasser nur als Ziel: Die Luft über der Pfütze und die Pfütze selbst sind
  antippbar (Inky geht hinein und stirbt), dahinter gibt es keinen Weg, weil
  über dem Wasser kein Boden ist. Meldung ohne Weg: „Kein Weg“ statt „Kein
  sicherer Weg“.
- Ziel erreicht heißt: Inky betritt die Zelle (Schritt, Stufe, Leiter) oder
  endet in ihr. Tipp auf Frosch, Schiff oder Koi = Zelle darüber, wie bei der
  Statue (`TapPath.tap_cell`, 2.3).
- Die Ausgangs-Anzeige („erreichbar“) fragt `TapPath.clean`: ein Weg ohne Tod
  und ohne Geist-Schritt, also ebenfalls ohne Warten.
- Schieben (Tipp auf Block, Brocken, nasses Echo): Endet der Weg zur
  Schiebe-Zelle vorher, wird nicht mehr geschoben.
- **2.4, Ursache (w03_13_03):** Die Platte (7,2) liegt auf dem Faltboden U (7,3),
  der Raum ist `fold: inverse`: Wer auf die Platte tritt, öffnet U unter sich und
  fällt in derselben Aktion nach (7,4). Die Zelle rechts daneben (8,2) erreicht
  man nur über die Platte. `PuzzleRules.pathfind` zählte als Ankunft nur die
  Zelle, in der Inky eine Aktion beendet (oder von Schiff, Frosch, Koi
  weitergetragen wird). Jeder Weg nach (8,2) endete aber schon auf der Platte mit
  dem Sturz, also gab es nie einen Weg: „Kein sicherer Weg“. Behoben durch die
  Ankunft beim Betreten und den Geist-Schritt: Ein Tipp auf (8,2) schickt Inky
  los, er tritt auf die Platte und fällt (das ist, was die Regeln tun), ein Tipp
  auf die Platte ebenso. Nachgeprüft: Mit dem Code von Lauf C war in keinem der
  948 erreichbaren Zustände des Raums die Platte oder (8,2) per Tipp erreichbar;
  dass die Platte antippbar wirkte, ließ sich mit diesem Code nicht nachstellen.
- Tests: neu `tools/dev/tap_path_test.gd`; `death_test` (Pfütze, Schere ohne
  Warten), `smoke_test` und `playthrough_all` auf `TapPath` umgestellt.
  `new_rules_test` prüft weiter `PuzzleRules.pathfind` (Regel-Datei, nicht
  angefasst).

### Teil 4: Darstellung ohne neue Grafik

- **4.1 Seidenpapier:** Das Echo erschien schon unter dem Papier, weil der Raum
  es beim ersten Abgleich an seine Endzelle setzte, während das Geschoss noch
  flog. Jetzt hält der Raum Echo und Riss fest (`hold_echo` an der Endzelle,
  `hold_paper`); das Geschoss schlägt auf dem Papier auf, das Papier reißt
  (`release_paper`), nach `TEAR_PAUSE` (0,14 s) fällt das Geschoss durch das Loch,
  erst unten entsteht das Echo. Fällt es in eine Pfütze, füllt sie sich erst dann.
  Das Papier wartet nicht mehr pauschal auf jeden fliegenden Wurf, sondern nur
  auf seinen eigenen.
- **4.2 Koi:** um `KOI_SINK` (38 von 72) tiefer gezeichnet; zwei Masken an der
  Wasserlinie (`WATERLINE`, 12 von 72 unter der Zellmitte, gemessen am
  Wasserstreifen) und am Zellboden: Über Wasser der Rücken voll, darunter der
  Leib blass und bläulich, nichts ragt in die Wand. `KOI_DROP` = 6 + 38: Was auf
  ihm steht, steht bündig auf dem Rücken. Kein neues Bild.
- **4.3 Karten:** immer oben mittig im sicheren Bereich, direkt unter der
  Kopfzeile (`card_top`), in jeder Welt gleich. Die Wahl des Platzes nach
  verdeckter Fläche (`_card_spot`) ist weg. Mehrere Karten liegen nacheinander an
  derselben Stelle, mit Seitenzahl „1 / 2“ oben links auf der Karte; die nächste
  kommt nach 4 s (`CARD_NEXT`) oder mit der nächsten Aktion, nach der letzten
  verschwinden sie mit der nächsten Aktion. Karten fressen weiter keine Taps
  (Antippen zum Blättern hätte Tipps auf die Zellen darunter geschluckt).
  Reihenfolge wie im Header.
- **4.4 Block und Brocken im Wasser:** Der Animator merkt sich, welcher Block
  oder Brocken in dieser Aktion im offenen Wasser endet (Schieben, Rollen,
  Fallen); der Raum lässt ihn dort auflösen statt verblassen: an die
  Wasserlinie (0,1 s), einsinken (0,12 s), dann zerläuft er flach, breit und
  tintenfarben mit dem vorhandenen Spritzer `spritzer_landung` (0,18 s), zusammen
  rund 0,4 s. Regel unverändert.
- Bilder: `tools/dev/lauf_d_shot.gd` (`-- doc` nach `docs/screenshots/lauf_d/`).

## Lauf D, Teil 3: Räume

- **Reparieren vor Neubau.** Je Raum der kleinste Eingriff, der Idee, Irrweg und
  Falle hält (Einzelzellen-Suche mit gleicher Lösung, par, Länge, Falle).
  Neu von Hand gebaut, wo das nicht ging: w03_05_03, w03_06_03, w03_07_01,
  w03_09_01, w03_11_03, w03_12_03, linke Hälfte w03_13_02, w04_03_03,
  w04_04_02. Liste und Tabellen: `docs/reports/lauf_d.md`, Anhang
  `lauf_d_raeume.md`.
- **Welt 1 und 2** nur, wo Teil 1 sie brach oder 3.5/3.6 es verlangt: w01_08_03,
  w01_09_03 (Ecke wieder offen), w01_07_03 (geheimer Ausgang höher), w02_01_02 →
  w02_08_03 (geheimer Ausgang).
- **3.5 Bonus nur mit Bekanntem (G5).** Bekannt = alle Mechaniken früherer Welten
  und der normalen Level bis einschließlich des Levels mit dem geheimen
  Ausgang. Die Header-Umkehrung hat die eigene Karte `falt_verkehrt` („Verkehrt
  gefaltet: Ohne Druck ist der Boden fest, gedrückt wird er Luft.“, Bild bis
  Lauf E der Faltboden) im ersten Raum beider Bonuslevel; `check_rooms` T3
  verlangt sie, wo die Umkehrung zuerst vorkommt. Geheime Ausgänge: W1 bleibt
  in Level 7, W2 Level 1 → 8, W3 Level 6 → 11, W4 Level 7 → 10.
- **3.6 Geheimer Ausgang schwerer (G6).** Geprüft wird `secret_par > par` oder
  gleiches par mit längerer Geheim-Lösung. Ob die längere Lösung die Idee
  „zweimal verlangt“, prüft keine Maschine; das steht je Raum im Bericht.
- **3.4 Löcher.** `tools/dev/hole_scan.py`: offene Zellen `.`, die keine Regel in
  irgendeinem erreichbaren Zustand abfragt (Aufzeichnung jeder `is_solid`- und
  `Level.at`-Abfrage gültiger Aktionen, dazu alle Zellen von Inky und Objekten).
  Die Luft direkt über jeder Zelle, auf der Inky steht, zählt nicht als Loch.
  Sicherheitsnetz: gefüllt nur, wenn solve() und die Zahl der Zustände gleich
  bleiben. Nicht gefüllt, wo die Füllung den Raum zum Duplikat oder zur
  gleichen Silhouette macht (G1, S1, S2): w01_01_03, w01_09_01, w03_11_02.
- **W6 nach der Eckenregel.** Die Regel nahm vielen Räumen Würfe; die Mediane
  fielen (W3 405 → 273, W4 475 → 320 bei denselben Räumen). Behoben ohne
  Polster: w03_06_03 und w03_08_02 bekamen eine echte zweite Entscheidung
  (Block, Reihenfolge), w04_09_03 eine Zelle zurück, die ihm die Ecke nahm
  (gleiche Lösung, Falle, Tropfen). Mediane jetzt 135 / 314 / 326 / 452.
- Geparkte alte Welt 3: Ablage 3 war unter der Eckenregel unlösbar; eine Zelle
  (3,1) geöffnet, gleiche Lösung wie vorher.

## Lauf E: Grafik aus dem Spieltest

Auftrag: `docs/auftraege/origami_tusche/lauf_e/AUFTRAG_LAUF_E.md`. Nur Darstellung, Regeln und Räume unverändert. Bilder: `docs/screenshots/lauf_e/`.

### Punkte 1 bis 4 (Grafikbauer A)

- **1 Ausgang.** `ExitCell` zeichnet nur noch den Streifen `ausgang` (alle vier
  Welten, kein Glühen aus dem Code). `set_reachable` merkt sich den Zustand
  weiter, zeichnet aber nichts. Der kurze Tintenring beim Geschafft-Puls bleibt:
  Er ist Rückmeldung für „Raum geschafft“, kein Leuchtkranz dahinter.
- **2 Striche.** Strich und Ansatz werden unbeschnitten gezeichnet, um 9/144
  Zelle nach oben verschoben (Trittkante Zeile 9 = Zelloberkante); der Ansatz
  liegt in denselben Bildzeilen wie der Strich. Zeichnen in
  `PaperArt.draw_stroke` / `draw_ansatz`, gemeinsam für den liegenden Strich
  und die Vorschau.
- **Aufziehen:** 0,25 s für Ansatz + Zellen zusammen; der Ansatz zählt als eine
  Einheit (bei 4 Zellen also 0,05 s Ansatz, dann je Zelle 0,05 s), er wird vom
  Echo her zum Strich hin freigelegt. Zurückziehen (0,15 s) läuft rückwärts.
- **Ansatz nach oben:** um 90° gegen den Uhrzeigersinn gedreht (das Ende zeigt
  zur Leiter) und um 17/144 Zelle nach rechts geschoben, weil das Ende des
  Ansatzes im Bild (Zeilen 19 bis 65) sonst links neben dem Halm (Spalten 60
  bis 84) ankäme. Der Schwung liegt damit rechts neben dem Echo.
- **Sockel:** Ein Echo (nass oder trocken) im Pinselpunkt steht 10/144 Zelle
  höher (`PuzzleLevelScene.cargo_drop`, `PaperArt.BRUSH_DROP`), auch über
  Luft; was darauf steht, steht mit. Der Pinselpunkt wird weiter blass, wenn
  ein Echo darauf steht, aber nur Kreis und Pfeil: Der Sockelstrich bleibt satt
  (zweiter Teil des Streifens ab Zeile 126), sonst stünde das Echo auf einem
  blassen Strich.
- **Vorschau:** dieselben Bilder mit Alpha 0,5; nass (der Strich kommt erst
  beim Trocknen) 0,3, damit der Unterschied von vorher bleibt.
- **3 Lichtkegel.** Drei Bilder als Teile eines Streifens (`StripSprite.parts`
  kann jetzt je Teil ein festes Bild tragen). Das erste Bild beginnt direkt
  unter dem Schirm (BULB, Zeile 100 der Lampe) und ist bis zum Boden seiner
  Zelle gestreckt (Faktor 1,31), sonst klaffte unter Lampe und Laterne eine
  Lücke von gut einer Drittelzelle. Der goldene Grund mit Randlinien ist weg.
- **4 Fächer.** Maßstab 1,0 statt 1,25 (ganz in seiner Zelle); das Bild bläst
  nach links, also für Wind nach rechts gespiegelt. Geprüft in allen drei
  Wind-Räumen der Welt 3 (w03_09_01 bis 03): Zelle, Raum und Bildschirm
  schneiden ihn nicht.
- **Windwellen.** `WindLayer` neu: alle 0,4 bis 0,9 s eine Welle, 6 Bilder bei 9
  fps (0,67 s), höchstens 6. Freie Stelle = `.` oder `S`, nicht der Ausgang,
  die Nachbarzelle in Windrichtung ist Luft, und beim Erscheinen steht dort
  weder Inky noch ein Objekt. 55 % der Wellen starten vor dem Fächer (zwei
  Spalten vor ihm, seine Reihe ±1), wo es einen gibt. Weg 1,5 Zellen samt der
  Drift im Bild (33/144). Windstärke 2 sieht aus wie 1 (der Auftrag nennt kein
  Tempo). Zufall mit festem Startwert je Raum.
- **Keine Pfeile:** Erklärkarten `wind`, `wind_rechts`, `wind_links` neu
  erzeugt (`tools/dev/make_wind_cards.py`: Pfeile heraus, Papier von daneben,
  je eine Welle, Maßstab 0,85, für links gespiegelt); das Ersatzsymbol in
  `Notes.draw_symbol` zeichnet ebenfalls Wellen. Die Regelzeile im Kopf hieß
  „Wind →“ / „← Wind“, jetzt „Wind nach rechts“ / „Wind nach links“.

### Punkte 5 bis 9 (Grafikbauer B)

- **5 Nass-Anzeige.** `EchoSprite.Drops` zeichnet jetzt `nass_anzeige` in
  Zellgröße (wie alle Streifen: 144 px = 1 Zelle). Lage: Kopfmitte und Scheitel
  aus echo_spawn Bild 7 gemessen (x 42, y 13 im 96er-Bild, gespiegelt mit der
  Blickrichtung); die Spitze des Schildchens (Zeile 61 von 144) liegt 2 px über
  dem Scheitel, das Schildchen also in der Zelle darüber. Bild 1 bei noch ≥ 2
  Aktionen (auch Dauernass, auch `wet_actions` 3: höchstens zwei Tropfen), Bild
  2 bei noch einer. Trocknen: ein eigener Node `DryMark` mit Bild 3, nach 0,3 s
  weg; `drops.visible` bleibt die Regelanzeige (sichtbar = nass), damit die
  Tests ihre Bedeutung behalten. Tropfenreihe im Kopf unverändert.
- **6 Klebestreifen.** Nur die Hinweiskarten im Raum (LevelHud._put_card), nicht
  der Notizen-Bildschirm. Streifen 40 % der Kartenbreite (wie in der Vorschau),
  Mitte auf dem Papierrand der Karte. Die Karte gleitet nicht mehr von oben
  herein: sie liegt gleich an ihrem Platz, fällt in 0,12 s von 1,06 auf 1 (in
  0,04 s sichtbar), der Streifen blendet in den letzten 0,05 s ein. Der
  Streifen ragt rund 18 px über die Karte, bis an den unteren Rand der
  Kopfzeile; die Karte wurde dafür nicht verschoben.
- **7 Block und Brocken.** Beide kamen schon in allen Welten aus den Streifen
  (`RoomView._make_object_node`); Welt 1 und 2 zeichnen nichts eigenes. Die
  Stehhöhen (BLOCK_DROP 12, BOULDER_DROP 17 von 144) passen zu den neuen
  Bildern (Block-Oberkante 12–13, Brocken je nach Bild 15–21) und blieben.
  Auflösen: Der Block fällt wie bisher in 0,1 s bis an die Wasserlinie, dort ist
  er sofort weg und `aufloesen` spielt einmal in der Wasserzelle (Zellmitte).
  Einsinken, Zerlaufen und `LevelFx.ink_splash` sind entfernt. Undo/Neustart
  räumen laufende Auflösungen mit weg (`_purge_stray_echoes`, Meta
  `dissolving`). Karten `block` und `boulder`: alte Kiste und alter Stein mit
  Papier überdeckt und durch Bilder der neuen Streifen ersetzt
  (`tools/dev/compose_note_cards.py`, wiederholbar). Titelbild: zeigt keine
  Kiste, nichts zu tun. Die Symbole in `Notes.draw_symbol` sind nur Ersatz ohne
  PNG und blieben.
- **8 Bambus.** Gleiche Größe (1290 x 2796), gleiche Parallaxe; nichts im Code
  hängt an den Maßen. Levelauswahl Welt 4 wiederholt das Mittelstück wie
  bisher (Welt 4 hat keine eigenen Schnitte in MapGround.CUTS).
- **9 Frosch-Karte.** NoteCard nimmt das PNG, sobald es da ist; nur der
  Kommentar „Platzhalter“ in notes.gd ist angepasst.

## Lauf F: Nacharbeit zu Lauf D und E

### Teil 1 und 3 (Regeln und Räume)

- **1.2 Froschbahn prüft Ecken.** `frog_path` in `puzzle_rules.gd` und
  `solver.py`: Sind beim ersten Bahnschritt `P → (P.x+fd, P.y-1)` die Ecken
  `(P.x+fd, P.y)` und `(P.x, P.y-1)` beide fest, ist es ein Hüpfer; sind beim
  letzten Schritt zum Ziel `(P.x+3fd, P.y-1)` und `(P.x+2fd, P.y)` beide fest,
  endet der Flug in der zweiten Bahnzelle. „Fest“ wie bei der Sichtlinie
  (`is_solid`, also auch Echo und Block, 1.1). Die Aufprallzelle für die
  Darstellung bleibt die nächste Bahnzelle. Sieben Regelfälle in
  `test_new_rules.py`, Paritätsraum `par_frog_corner`, `CACHE_VERSION` 16.
  Ergebnis: keine Lösung, kein par, keine Falle anders; Zustände nur in
  w03_06_01 (262 → 254), w03_06_02 (148 → 149), w03_13_03 (932 → 924).
- **1.3 F1** prüft nur Flüge, die die zweite Bahnzelle erreichen. Der Frosch in
  w03_12_03 bleibt draußen: Der alte Raum hätte 19 Züge (R2), mit dem Frosch
  im jetzigen Raum bleibt die Lösung gleich und nur die Zustände steigen
  (384 → 825), das wäre aufgeblasen.
- **1.4 W6** ist Warnung. Derzeit steigt der Median ohnehin von Welt zu Welt.
- **1.5 Kerben.** Lauf D 3.4 hat 31 Zellen in 20 Räumen gefüllt (nicht 31
  Räume). Behalten wird eine Füllgruppe nur, wenn sie höchstens eine offene
  Seite hat (geschlossene Tasche oder Nische am Rand). Zurück: 22 Zellen in 12
  Räumen (w01_03_02, w01_09_02, w02_05_01, w02_09_01, w02_09_02, w02_12_05,
  w03_06_02, w03_11_01, w03_12_05, w04_04_01, w04_11_01, w04_12_02).
  Behalten: w01_06_02, w01_13_01, w03_06_01, w03_08_03, w03_09_02,
  w03_12_03, w03_13_02, w04_09_03. Alle Zahlen danach wie vorher.
- **3.2 Prüfung F2** (Fehler): In Räumen mit `fold: inverse` liegt keine Platte
  auf einem Faltboden ihrer Gruppe. Betroffen war nur w03_13_03. Dort liegt
  die Platte jetzt unter der Landung (4,5), das untere der beiden
  geworfenen Echos hält sie, der Boden vor dem Ausgang ist dann offen. Unter
  dem Ausgang ist Wand statt Faltboden (sonst fiel Inky durch den Ausgang).
  Lösung, par 2, Länge 8 und Falle unverändert, Zustände 924 → 1068. Raumtext
  und Gedanke angepasst. `tap_path_test` prüft statt „rechts neben der
  Platte“ jetzt den Tipp über den offenen Faltboden.
- **3.3 Texte** der Lauf-D-Räume nachgespielt und gelesen: stimmen.

### Grafik, Bauer A (2.1, 2.2, 2.4, 2.7)

#### 2.1 Der neue Lichtkegel braucht keinen Code
`mech_cell.gd` `_set_cone` bleibt, wie es ist (drei Teile, oberes Stück auf
1,31 Zellen gestreckt). Geprüft in den echten Lampenräumen w04_05_02,
w04_12_03 und w04_05_01. Die helle Kante liest sich dort, wo der Kegel auf
festem Boden endet (w04_12_03 deutlich); endet er am Raumboden oder hinter
einem Echo, ist sie schwächer zu sehen. **Grund:** Kein Glühen aus dem Code,
solange das Bild selbst trägt.

#### 2.2 Ansatz nach oben ist ein eigenes Bild, nicht mehr gedreht
`PaperArt.draw_ansatz` zeichnet für den Strich nach oben `strich_ansatz_hoch`
ungedreht in der Pinselpunkt-Zelle: Die breite Seite liegt auf der Oberkante
der Zelle (dort beginnt der Halm der Leiter, beide in Spalte 60 bis 84 von
144), die Spitze steckt im Kopf des Echos. Aufgezogen wird vom Kopf her
(Spitze zuerst), über die Tintenhöhe des Bildes (86 von 144 Zeilen), sonst
wäre 40 % der Zeit nichts zu sehen. 0,25 s wie bisher. `ANSATZ_UP_SHIFT` ist
weg, dafür `ANSATZ_UP_LEN`. Nach unten senkrecht gespiegelt (breite Seite an
der Unterkante); keine Regel kennt einen Strich nach unten, das ist nur fürs
Bild vorbereitet.

#### 2.4 Wind: Wellen leben 1,1 s statt 0,67 s
Abstände, Weg und Obergrenzen wie bestellt (Stärke 1: 0,2–0,4 s, 1,5 Zellen,
höchstens 6; Stärke 2+: 0,1–0,2 s, 2,5 Zellen, höchstens 10). **Abweichung:**
Mit der Streifenlänge von 0,67 s (6 Bilder bei 9 fps) lagen bei Stärke 2 nur
gut 4 Wellen zugleich, die Obergrenzen griffen nie, und Stärke 2 sah kaum
dichter aus. Jetzt laufen die sechs Bilder über 1,1 s: Stärke 1 rund 4,
Stärke 2 rund 8 Wellen zugleich, und Stärke 2 zieht sichtbar schneller.
Wellen starten nicht näher als 1,2 Zellen an einer anderen (verteilt), nie
so, dass ihr Weg unter der Kopfzeile (bis `LevelHud.card_top`) oder der
liegenden Erklärkarte liegt. Bei Stärke 2 braucht eine Startzelle zwei freie
Zellen in Windrichtung (gibt es keine, wie bei Stärke 1 eine). Fächeranteil
0,55 bleibt. Stärke ist `abs(# wind:)` (Vorzeichen = Richtung); kein echter
Raum hat Stärke 2, Bilder dafür aus Kopien von w03_09_01/w02_04_01 mit
`wind: ±2` und einem Testraum.

#### 2.7 Bewegung reduzieren
Fächer und Wirbel im Ausgang sind Schleifen-Streifen; der `StripPlayer`
fragt die Einstellung jedes Bild ab und hält sie auf Bild 1 — das war schon
so und gilt auch, wenn man die Einstellung im offenen Raum umschaltet. Neu:
`WindLayer` zeigt keine Wellen und löscht laufende sofort; schaltet man
zurück, kommen sie ohne Raumwechsel wieder. Einmal-Streifen (Auflösen,
Nass-Anzeige) laufen unberührt weiter. Prüfung in `new_view_test` (`_wind`).

### Grafik, Bauer B (2.3, 2.5, 2.6, 3.1)

- **2.3 Auflösen.** Code unverändert. `RoomView._dissolve_in_water` legt
  `aufloesen` weiter auf die Zellmitte der Wasserzelle; der neue Streifen setzt
  selbst tiefer an (Bild 1: Fleck von Zeile 57 bis 139 von 144, früher 25 bis
  125). Im Raum (Welt 1 und 4, Block und Brocken) steht der Fleck in Bild 1 mit
  der Unterkante am Wasserboden und der Mitte an der Wasserlinie, der Block ist
  davor mit seiner Unterkante an der Wasserlinie: Das schließt an. Tiefer geht
  nicht, ohne dass der Fleck unter den Boden ragt. Der Fleck liegt vor dem
  Wasser (nicht bläulich hinter der Oberfläche wie der Koi); das wäre eine
  neue Ebene, keine Lage, und blieb.
- **2.5 Klebestreifen.** `LevelHud.CARD_TOP` 240 → 266. Der Streifen ragt
  17,2 px über die Karte (Breite 120, Höhe 38,4, Mitte 2 px unter der
  Oberkante); die Kopfzeile endet bei 236 (neu als `HEAD_BOTTOM`, auch von
  `HeadPaper._draw` benutzt). Frei bleiben 12,8 px, in allen Safe-Area-Fällen,
  weil Kopfzeile und Karte um dasselbe `level_push` rücken. Die Karte liegt
  damit ganz auf dem Raum. `safe_area_test` prüft den Abstand (Streifen-Ober-
  kante ≥ Kopfzeilen-Unterkante + 10) in jedem Fall; mit dem alten Wert
  schlägt die Prüfung an (222,8 gegen 236).
- **2.6 Inky grau.** Ursache ist nicht Welt 4, sondern Inkys Tintenblässe
  (`PuzzleLevelScene._ink_alpha_base`, `player_sprite.modulate.a`): In den
  Strichbildern aus Lauf E (alle in Welt 4, Tinte 3, zwei Echos geworfen) stand
  Inky bei Alpha 0,6. Halb durchsichtiges Schwarz auf hellem Papier ergibt das
  Grau des trockenen Echos. Gemessen: In Welt 1 und 4 ist Inky bei gleicher
  Tinte gleich dunkel (Mittel 65 von 255 voll, beide), keine Wand-Aufhellung,
  keine Ebene, kein Nass-Schimmer, kein Thema-Ton auf Inky (Kette der Eltern
  alle Modulate Weiß, Material gleich). Änderung: Solange Tinte übrig ist,
  blasst Inky nur noch bis 0,7 ab (`lerpf(1.0, 0.7, frac)`, vorher bis 0,4).
  Unverändert: nur noch Inky übrig 0,26 (Runde 6, R2), letzter Raum des
  Finales eigene Stufe. Nach der Änderung bei zwei von drei Tinten: Inky
  Mittel 70, trockenes Echo 116 (Welt 4) bzw. 129 (Welt 1).
- **3.1 scroll_test.** Der Test war falsch, nicht das Spiel. Er zählte Bilder,
  lief aber laut Aufruf im Auftrag ohne `--fixed-fps`; headless sind Bilder
  dann kein Zeitmaß. Tintenwisch und Rolle sind gleich lang angelegt (0,1 +
  0,3 + 0,3 s und 0,3 + 0,1 + 0,3 s), der Bildvergleich ohne Spiel war ein
  Münzwurf; das Warten von 40 Bildern nach dem Neustart im Aufrollen war
  kürzer als die 0,4 s Aufrollen. Jetzt misst der Test Spielzeit (Summe der
  Bild-Deltas), erlaubt beim Vergleich zwei Bilder (mindestens 1/30 s) und
  wartet nach dem Neustart 0,7 s Spielzeit. Grün mit und ohne `--fixed-fps 60`.

## Ton: Musik und Welt-Klänge

1. **Musik als eigener Autoload `Music`** (`scripts/universally/music_player.gd`), nicht in SoundBank: zwei Spieler zum Überblenden, eigener Bus. SoundBank ruft nur `Music.duck`.
2. **Busse** in `game/default_bus_layout.tres` (Master, Effekte, Musik). Effekte laufen über Bus `Effekte`, Lautstärke weiter pro Stimme aus `settings.volume`.
3. **Mischung**: Bus Musik = `linear_to_db(music_volume) + MIX_DB`, `MIX_DB = -5,5 dB`. Bei den Vorgaben 0,8 / 0,6 steht die Musik so genau 8 dB unter den Effekten (Verstärkung, nicht Lautheit; die Musikdateien liegen bei rund -21,5 dB RMS).
4. **Menü-Welt** = zuletzt im Spiel gespielte Welt (in der Sitzung), sonst `GameState.map_pos.world`, sonst Welt 1. Skins-Bildschirm zählt als Menü (leiser).
5. **Leiser**: Menüs über `play_menu()`, Bildfolgen und Abspann über `hold_quiet(node)` (-6 dB, solange der Node lebt). Pegelwechsel gleiten 0,4 s.
6. **Pause**: `NOTIFICATION_APPLICATION_PAUSED/RESUMED`; Fokusverlust nur auf Mobilgeräten (am Desktop läuft die Musik beim Fensterwechsel weiter). Music und SoundBank laufen mit `PROCESS_MODE_ALWAYS` (Feedback-Menü pausiert den Baum).
7. **Keine neuen Regelereignisse.** Alle 13 Mechanik-Momente erkennt die Darstellung (Element-Nodes melden ihren animierten Wechsel; Undo/Neustart/Aufbau zeichnen ohne Animation und bleiben stumm). puzzle_rules.gd und solver.py unverändert, darum kein Paritätslauf nötig.
8. **Vorrang** bei 6 Stimmen: (a) im selben Bild nur die höchste Stufe, (b) nach `death` schweigt jeder Ton mit Stufe bis zur nächsten Aktion (auch das `echo_lost` der Presse im selben Bild), (c) Stimmenraub nur von gleicher oder niedrigerer Stufe. Stufen: death 4, echo_lost 3, echo_land 2, Mechanik 1 (13 neue + push, fill, dried), Schritt 0 (step, step_up, land). Ohne Stufe sofort: throw, suck, drop, Menü, Raum/Level, Stern, Titel. Folge: Landet ein Echo auf einer Platte, klingt nur echo_land, nicht plate/door (selbes Bild).
9. **obj_gone eines Blocks/Brockens** spielt nicht mehr `echo_lost` (vorher falsch); im Wasser klingt stattdessen `dissolve` beim Auflösen. Ein geworfenes Echo, das verloren geht, spielt jetzt `echo_lost` bei der Ankunft (vorher stumm).
10. **Koi**: Landung = Sturz/Fall eines Objekts/Schritt auf eine Zelle über einem Koi (Startposition aus koi_move/koi_turn), Abstreifen = koi_move mit `shed`. Ein Wurf, der auf dem Koi landet, klingt als echo_land (Vorrang).
11. **Waage** klingt als `plate`, ein Ton für beide Schalen.
12. **Einstellungen**: Regler „Effekte“ (vorher „Lautstärke“, Knoten weiter `Volume`) und „Musik“ (`Music`); Musik zieht beim Schieben live am Bus, gespeichert beim Loslassen.

### Ton-Korrektur


# Ton-Korrektur (Dez. 2026)

13. **Limiter**: `AudioEffectHardLimiter` auf Master, Decke -1 dBFS (default_bus_layout.tres). Bei den Vorgaben bleibt jeder einzelne Effekt darunter (höchste Spitze nach Verstärkung -3,9 dBFS, Musik höchstens -13,8 dBFS); auch mit Effekte-Regler auf 1,0 noch -2,0. Greifen kann er nur bei level_clear + bis zu 3 Sternen in ungünstiger Lage in Welt 2 und 3 (Summe der Effekte bis -1,1/-1,5 dBFS, mit geduckter Musik als obere Schranke -0,3/-0,5).
14. **Echo auf Platte**: Fallen echo_land und plate ins selbe Bild, spielt echo_land sofort und plate 90 ms danach (Timer, `PLATE_AFTER_ECHO`). Nur dieser Fall; Tür und Schritt im selben Bild bleiben stumm wie bisher. Stirbt Inky in derselben Aktion vorher, entfällt die Platte.
15. **Koi bei Wurf**: Landet ein geworfenes Echo auf dem Koi (häufigster Koi-Fall in den Lösungen: w04_06_03, w04_07_03, w04_12_01), klingt weiter nur echo_land (Vorrang). Der Koi klingt beim Abstreifen und wenn Inky/ein Objekt auf ihn fällt. Falls gewünscht: wie bei der Platte nachziehen.
16. **Auslöse-Fälle** in sound_test: je Slot ein echter Raum, Lösung bis zum Zug nachgespielt (fold w03_01_01 #1, ship w03_03_01 #0, koi w04_07_02 #7, brush w04_01_03 #1, paper_rip w03_07_01 #4, bamboo w04_08_01 #4, frog w03_05_01 #3, frog_bonk w03_06_03 #2, dissolve w01_08_03 #0).

# Trauer, Lauf T1 (Dez. 2026)

## Lauf T1, T1.1: Regeln von Welt 4 „Regen“

1. **Zustand**: Der Zustand hat ein 19. Feld `rn` = `None` oder `(Inkys Zähler, Wolkenspalte, dunkle Zellen, Dunkel-Takt)`. In Räumen ohne `rain`, `dark`, `u`, `v` bleibt es `None` und hängt nicht am Schlüssel: Welt 1 bis 3 und Tusche behalten Zustände und Schlüssel.
2. **Dach** ist alles, was `is_solid` fest nennt: Wand, Block, Brocken, fester Faltboden, geschlossene Tür, Schiff, heiles Seidenpapier, Weichpapier, ein Echo (nass oder trocken), Dunkelheit. Inky ist kein Dach. Der obere Raumrand ist kein Dach: Regen fällt, wo die oberste Zeile offen ist.
3. **Nasses Echo im Regen** nutzt das alte `wet` mit Zähler (schiebbar, kein Tritt, drückt keine Platte). `rain` und `wet` in einem Raum sind ein Parse-Fehler.
4. **Reihenfolge am Ende der Aktion**: Takt +1, Regen-Abgleich, Wolke zieht, alte Pipeline (Schwerkraft, Platten, Türen …), dann zählt der Regen, dann die Dunkelheit. **Abweichung vom Vorschlag in 5.1:** Gezählt wird nach der Schwerkraft, nicht davor. Grund: Es muss dort gezählt werden, wo Inky und die Echos die Aktion beenden; sonst zählt ein Sturz unter ein Dach als Regenzug.
5. **Der Wurf zählt mit**: Ein Echo, das in den Regen geworfen wird, hat nach dem Wurf n−1. Ein Echo auf null ist in dieser Aktion noch Dach, dann verläuft es, die Tinte ist sofort bei Inky.
6. **Ausgang vor Regen**: Steht Inky am Ende der Aktion im Ausgang, ist der Raum gewonnen, bevor Regen und Dunkelheit zählen.
7. **Wolke** (`K` = Mitte, drei Spalten breit): nicht fest. Es regnet nur unter ihrer Zeile in ihren drei Spalten. Sie zieht je Aktion eine Zelle zu Inkys Spalte, wenn die neu bedeckte Zelle im Raum liegt, nicht fest und kein Stopper `I` ist. `K` ohne `rain` und `K` am Rand sind Parse-Fehler.
8. **Weichpapier** `u`: fest, bis etwas darauf stand und wieder weg ist (auch ein verlaufenes Echo). Block und Brocken reißen es sofort. Geprüft in der Schwerkraft.
9. **Löschblatt** `v`: Ein Echo in der Zelle ist immer trocken und nicht zurückholbar. Kein eigener Zustand.
10. **Dunkelheit** `d` mit Kopfzeile `dark: k`: fest wie Wand (man kann darauf stehen, sie ist Dach). Alle k Aktionen wächst sie am Ende der Aktion in jede freie Nachbarzelle; steht dort Inky, stirbt er (`dark`); steht dort ein Echo, frisst sie das Echo statt der Zelle. `d` ohne Kopfzeile ist ein Parse-Fehler. `end: dark` ist nicht gebaut (T2).
11. **Regelfälle und Parität**: 64 neue Fälle in `test_new_rules.py` (408 gesamt), neun Paritätsräume `par_rain_*`, `par_cloud*`, `par_dark_*`.
12. **`rooms_lib`**: Mechaniken `regen` (Kopfzeile), `weichpapier`, `loeschblatt`, `wolke`, `dunkel`. `CACHE_VERSION` 17.
## Masterplan „Trauer“, T1.0: Umstellung auf fünf Welten

- **Fünf Welten:** 1 Notizbuch, 2 Wüste, 3 Origami, 4 Regen, 5 Tuschebild
  (`LevelCatalog.WORLD_COUNT`, `WorldInfo.NAMES`, `levels.WORLD_COUNT`,
  `make_levels_md.WORLDS`). Welt 4 ist im Bau (`levels.WORLDS_IN_PROGRESS =
  (4,)`), wie Welt 3 und 4 in Lauf A. Vollständig sind das 65 Level, 205
  Räume, 195 Sterne; gezählt wird weiter, was es gibt (heute 52 Level, 164
  Räume, 156 Sterne, sobald die Pilot-Level da sind 55 Level und 165 Sterne).
- **Tusche wandert als Ganzes:** Manifeste, Räume, Plan, Thema, Hintergrund,
  Wand, Boss-Ebene, Weltkartenbild, Abschluss- und Bonusknoten, Spur
  (`spur_w4` wird `spur_w5`), Musik und Welt-Klänge heißen jetzt `w05`/`w5`/
  `_5`. Alles mit `git mv`, an den Raumdateien ist kein Zeichen geändert, in
  Manifesten und Plan nur die Kennungen. Die Tondateien sind unverändert
  (reine Umbenennung, die `.import` behalten ihre Einstellungen und UIDs).
  Warum auch die Spur und die Knoten: Sie sind nach der Welt nummeriert, und
  eine `_4`, die Welt 5 meint, wäre die nächste Falle.
- **`look` bleibt 4.** `WorldTheme.look` ist die Kennung der Einkleidung
  (3 = Origami, 4 = Tuschebild), keine Weltnummer. `world_5.tres` behält
  `look = 4`, damit `room_view.gd`, `mech_cell.gd`, `paper_art.gd` und
  `level_animator.gd` unberührt bleiben (dort arbeitet die Regie parallel).
  `world_4.tres` (Regen) hat `look = 0`.
- **Freischaltung:** Neu ist `LevelCatalog.world_blocks(w)`: Eine Welt hält die
  Welten nach ihr nur zu, wenn sie ein Abschlusslevel hat und es nicht
  geschafft ist. Eine Welt ohne Abschlusslevel (oder ganz ohne Level) hält
  niemanden auf. Folge: Welt 4 öffnet nach dem Abschlusslevel von Welt 3
  (sobald sie Level hat), Welt 5 öffnet wie bisher nach Welt 3, solange
  Welt 4 kein Abschlusslevel hat. Sobald `w04_12` existiert, gilt von selbst
  die Kette 3 → 4 → 5. Das ändert die Regel aus Lauf A („ohne Abschlusslevel
  ist eine Welt durch, wenn alle ihre vorhandenen Level geschafft sind“):
  `world_done` rechnet weiter so, sperrt aber nicht mehr. Grund: Sonst müsste
  ein Spieler mit altem Spielstand erst die drei Pilot-Level spielen, bevor
  er zurück ins Tuschebild darf. Der Hinweis auf der Weltkarte nennt deshalb
  immer „das Abschlusslevel“.
- **Spielstand Version 4.** `GameState.migrate_v3` (statisch, arbeitet auf dem
  rohen Inhalt der Datei): Level-Schlüssel `w04_NN` werden `w05_NN` (Sterne,
  Tropfen und damit der Fetzen, laufender Durchgang), der geheime Ausgang
  `"4"` wird `"5"`, die Kartenposition Welt 4 wird Welt 5. Notizen
  (Erklärkarten, gesehene Bildfolgen wie `seq:finale`) und Einstellungen
  hängen an keiner Weltnummer und bleiben. Die Umstellung hängt an der
  Versionsnummer: Ein Stand der Version 4 wird nie umgestellt, auch wenn er
  `w04_...` (Regen) enthält; `migrate_v3` auf einen Stand der Version 4 gibt
  ihn unverändert zurück. Version 2 läuft weiter über `_migrate_v2` und wird
  dann als Version 4 gespeichert. „Zuletzt gespielte Welt“ (`Music.last_world`)
  steht in keinem Spielstand.
- **Skin-Schwellen** im Verhältnis 195/156 = 1,25, auf Fünfer gerundet:
  Farben 0, 15, 30, 55, 90, 125 (vorher 0, 12, 25, 45, 70, 100); Stile 25, 45,
  70, 100, 130, 165, 190 (vorher 20, 35, 55, 80, 105, 130, 150). Mit den 165
  Sternen, die es mit den Pilot-Leveln gibt, ist der Leuchtstift (190) noch
  nicht erreichbar, der Stempel (165) nur mit allen Sternen.
- **Niemand verliert einen Skin.** Weil die Schwellen steigen, merkt sich die
  Umstellung, welche Skins mit den alten Schwellen schon frei waren
  (`owned_skins` im Spielstand, `GameState.owns_skin`, `Skins.is_unlocked`).
  Das stand nicht im Auftrag; ohne es hätte „nichts geht verloren“ für die
  Skins nicht gegolten (Beispiel: 128 Sterne, Tipp-Ex alt 105, neu 130).
- **Welt 4 ohne Musik:** `Music.play_world(4)` blendet aus, was läuft (0,8 s),
  und merkt sich Welt 4 NICHT als zuletzt gespielte: Die Menüs spielen danach
  die zuletzt gespielte Welt mit Musik (sonst Kartenposition, sonst Welt 1,
  wie bisher). Liegt später `musik_w4.ogg` da, spielt sie ohne Codeänderung.
- **Welt-Klänge von Welt 4:** kein Ordner `sfx/w4`, also der allgemeine
  Ordner. Dort gibt es `room_clear`, `level_clear`, `star` und `world_done`
  nicht (sie liegen nur je Welt vor): In Welt 4 sind diese vier bis zur
  Lieferung stumm. Nicht still von einer anderen Welt geborgt, weil der
  Auftrag den allgemeinen Ordner nennt und jede Welt ihren eigenen Klang hat.
- **Geschichte:** In `story.json` sind nur die Schlüssel `"4"` unter `scraps`
  und `order` zu `"5"` geworden, dazu `when` von `finale` und zwei Sätze im
  `_hinweis`. Kein Text ist geändert (geprüft: alle Texte und Bilder vorher
  und nachher gleich). Welt 4 hat keine Texte: keine Seite im Reiter, kein
  Fetzen am Level-Ende, keine Bildfolge nach ihrem Abschlusslevel
  (`Story.SEQUENCES` kennt kein `welt4`), der Abspann zählt, was es gibt. Das
  Finale bleibt das Abschlusslevel der letzten Welt (5). Die Folge `welt3`
  zeigt weiter die Ankunft am Tuschebild; das ist jetzt die übernächste Welt
  und gehört zu den Plätzen, die der Masterplan in T6/T7 neu setzt.
- **Die Spur des Ersten** (`RoomView.trace_level`) lag in jeder Welt ab 3.
  Jetzt nur in Welt 3 und 5: Welt 4 bekäme sonst in Level 1 den Helmfleck der
  alten Geschichte, den dort niemand bestellt hat. Eine Zeile in
  `room_view.gd`.
- **Grafik Welt 4:** der Entwurf der Regie als `w4_1_hinten.jpg`,
  `w4_2_mitte.png`, `w4_3_vorne.png`, `map/welt_4.png`,
  `walls/w4_regen_voll.png` (Wandfüllung) und `walls/w4_regen_linien.png`
  (liegt bereit, unbenutzt: Das Bild ist leer, und keine Welt nutzt eine
  Linien-Kachel). Wandfarbe ein dunkles Schiefergrau, kein Rot, Blau oder
  Gold. Kein Blatt hinter dem Spielfeld, keine Boss-Ebene. Abschluss- und
  Bonusknoten von Welt 4 nehmen die Bilder von Welt 1, bis es eigene gibt
  (`WorldMap.special_form` schaut, ob die Datei da ist).
- **Zielwerte:** `check_challenge.TARGETS` und `HARD_ONLY` der alten Welt 4
  stehen unter 5. Welt 4 hat keine: Ihre Level werden gemessen, aber gegen
  nichts geprüft. `difficulty.BANDS` ist nicht angefasst: Die Tabelle hat
  schon fünf Stufen aus dem alten Fünf-Welten-Plan, nur geparkte Werkzeuge
  lesen sie, und sie meint mit 4 nicht das Tuschebild.
- **Tests und der echte Spielstand.** Der Autoload lädt beim Start jedes Tests
  `user://progress.save` und stellt ihn seit T1.0 auf Version 4 um. Ältere
  Stände des Codes verwerfen Version 4. Für die Läufe dieses Schritts zeigt
  `APPDATA` deshalb auf einen eigenen Ordner (`build/t1/appdata`). Dazu: Wer
  `GameState.save_path` umlenkt (alle Tests), fängt ohne mitgebrachte Skins
  an, sonst hängt `flow_test` am Spielstand der Maschine.
## Lauf T1, T1.2: Darstellung von Welt 4 „Regen“

### Der Regen wird aus `PuzzleRules.in_rain` gezeichnet, nicht aus den Raumdaten
`RainLayer.refresh` fragt nach jeder Aktion, jedem Undo und Neustart jede freie
Zelle. **Grund:** Dach ist alles Feste, auch Echo, Block, Schiff, Faltboden,
Dunkelheit. Eine eigene Rechnung in der Darstellung läge irgendwann daneben.

### Ein blasser kühler Schleier in jeder Regenzelle
Zusätzlich zu den Strichen aus `regen` liegt ein Rechteck mit 7,5 % Deckung in
jeder Zelle, die im Regen liegt. **Grund:** Die Striche sind am Telefon unter
einem Pixel breit. Ohne Schleier sieht man nicht, welche Spalte nass ist, und
genau das muss der Spieler lesen. Unter der Wolke wirkt er wie ein Kasten:
gemeldet.

### Ein Echo als oberstes Dach trägt den Schleier in seiner eigenen Zelle
Die Striche enden auf seinem Kopf, der Schleier liegt über der ganzen Zelle.
**Grund:** Das Echo steht selbst im Regen (deshalb ist es nass). Ohne Schleier
stand es in einem hellen Kasten.

### Zähler: Bild 1 = 3 Tropfen, Bild 2 = 2, Bild 3 = 1; andere `rain` gezeichnet
Für `rain: 3` kommt das Schildchen aus `regen_anzeige`. Für jeden anderen Wert
zeichnet `RainArt.draw_counter` es im selben Stil: so viele Tropfen wie `rain`,
volle links; ab sechs ein Tropfen mit Zahl. **Grund:** Der Streifen kennt nur
drei Tropfen. Mit ihm sähe `rain: 2` aus wie „einer von dreien fehlt schon“.

### Inkys Zähler ist weg, sobald er trocken und voll ist
Sichtbar, solange der Zähler unter `rain` steht oder Inky im Regen steht.
Unter einem Dach steht er sofort wieder auf `rain`, also ist die Anzeige dort
weg. Beim Tod und im Ausgang ist sie auch weg.

### Die Vorschau rechnet den Wurf auf einer Kopie
`RainArt.throw_wet` wendet `apply_throw` auf `state.clone()` an und liest, ob
das Echo danach in `wet` steht. Am Ring: Regenstriche und das Schildchen mit
dem Zähler NACH dem Wurf (bei `rain: 3` also zwei Tropfen). **Grund:** Die
Wolke zieht in derselben Aktion; „liegt das Ziel jetzt im Regen“ wäre bei ihr
falsch. Bei `rain: 1` zeigt das Schildchen einen leeren Tropfen: Es verläuft
sofort. Keine Regel geändert, kein Helfer in `puzzle_rules.gd`.

### Das verlaufende Echo ist abgedunkelt
`echo_verlaeuft` ist hellgrau wie ein trockenes Echo. Es wird mit 50 %
Helligkeit gezeichnet. **Grund:** Was verläuft, ist immer nass, also dunkel;
das helle erste Bild blitzte auf.

### Gerissenes Weichpapier: die Reste bleiben blass stehen
Bild 4 mit halber Deckung. **Grund:** Man sieht, wo der Boden war; fest wirkt
es nicht mehr.

### Dunkelheit und Wolken-Stopper sind Platzhalter
Dunkel: schwarze Fläche mit weichem Rand, neue Zellen blenden in 0,3 s ein.
Ansage: In der Aktion vor dem Schritt (`dark_steps_left == 1`) pulsiert ein
dunkler Schleier in jeder Zelle, nach der sie greift, auch in der mit einem
Echo. Stopper: blasser gestrichelter Pfosten.

### Tod „rain“ und „dark“ ohne Spritzer
Beide haben eine eigene Animation (`DEATH_OWN`). Der allgemeine Spritzer
`spritzer_tod` entfällt bei beiden. **Grund:** 5.3 sagt „zerfließen“; der
Spritzer sah nach Zerplatzen aus.

### Kein neuer Ton
`dried` und `echo_lost` (Echo von der Dunkelheit gefressen) kommen über die
bestehende Zuordnung. `washed`, `soaked`, `soft_tear`, Wolke: still.

### Tinte auf dem Löschblatt zählt in der Kopfzeile nicht als zurückholbar
`bound_ink` lässt Echos auf `v` aus, wie schon die auf dem Klebestreifen `t`.

## Lauf T1, T1.3: Neun Pilot-Räume

1. **Level 1 nur mit nassen Steinen.** In w04_01 liegt jede Grube unter offenem Himmel: Jedes Echo dort ist nass und hält drei Züge. „Trocken unter einem Dach“ ist laut Level-Bogen (5.2) Stoff von Level 2. Ausnahme: der Tropfen in w04_01_01 braucht denselben nassen Stein an einer zweiten Stelle.
2. **Tropfen:** einer je Level (L2). w04_01_01 „stellen“ (zweiter Wurf in die Lücke links), w04_05_02 und w04_09_02 „echos“ (Tinte 2 bei par 1; der Tropfen braucht das zweite Echo). Ein reiner Umweg zählt nach `drop_extra` nicht.
3. **G2:** Wolke, Weichpapier und Löschblatt dürfen zusammen mit dem Regen eingeführt werden (`G2_REQUIRES`), weil es in Welt 4 in jedem Raum regnet. Der Regen selbst wird in w04_01_01 allein eingeführt.
4. **T2/D1:** `regen` und `wolke` sind Gefahren-Karten (in ihrem Raum muss man sterben können). D1 prüft die Kopfzeile `rain` gegen die Todes-Animation `rain`, `d` gegen `dark`.
5. **Form:** Nach G1/S1 umgebaut: w04_01_02 hat hängende Dächer unter offenem Himmel, w04_05_01 eine niedrige Decke, w04_09_01 eine Grube statt einer Wand und eine Senke links, w04_09_03 einen tieferen Ausgang.
6. **Spielstand beim Testen:** Jeder Godot-Lauf mit dem neuen Code stellt den lokalen Spielstand auf Version 4 um. Alle Testläufe in T1 liefen deshalb mit `APPDATA=build/t1/appdata`; der echte Spielstand steht wieder auf Version 3 (Sicherungen in `build/t1/user_progress_*.save`).

## Lauf T2, Abschnitt 2: Regeländerungen in Welt 4

### 2.1 Haken: Zeichen `J`, hält genau ein Echo, nur Tinte
- Die Hakenzelle ist Luft. Ein Echo hängt, wenn es **in die Zelle geworfen** wird, **hineinfällt** (von oben, auch nach einem Schubs) oder **nass hineingeschoben** wird. `settle` lässt ein Echo in einer Hakenzelle nie fallen.
- Das hängende Echo ist fest: Es ist Dach, es trägt Inky, und es versperrt die Zelle. **Grund:** „verhält sich sonst wie jedes Echo“. Ein Echo, durch das man hindurchläuft, gibt es sonst nicht.
- Ein zweiter Wurf auf einen besetzten Haken ist kein gültiger Zug (die Zelle ist fest). Ein Echo, das von oben auf ein hängendes Echo fällt, bleibt darauf liegen.
- Unter einem Dach hängt das Echo trocken: Es ist dann eine feste Stufe in der Luft und nicht schiebbar. Im Regen ist es nass, schiebbar und hat den Zähler. Geschoben verlässt es den Haken und fällt aus der Nachbarzelle.
- Block und Brocken fallen durch den Haken.

### 2.2 Zähler: „Ein Echo, das in einer Wurf-Aktion nass wird, hat danach n“
Umgesetzt in `_rain_sync`: Wird ein Echo in einer Wurf-Aktion frisch nass, bekommt es n statt n−1. Das gilt für das geworfene Echo. Es gilt auch für ein anderes Echo, das durch denselben Wurf sein Dach verliert (zum Beispiel, weil der Wurf einen Weichpapier-Bogen reißen lässt). **Grund:** eine Regel ohne Ausnahme; „der Wurf zählt für das Echo nicht mit“. Für Inky zählt der Wurf wie bisher. Ein Echo, das schon nass war, zählt in der Wurf-Aktion normal herunter.

### 2.3 Wolke: nur Zug `m`
Die Wolke zieht am Ende von Aktionen mit Zug `m`. Werfen, Zurückholen und ein Schritt auf der Leiter (`c`) bewegen sie nicht. **Grund:** Der Auftrag nennt den Zug `m`. Ein Schritt gegen eine Wand ist kein Zug und bewegt sie nicht. Ein Schritt, der nur schiebt, ist ein Zug `m`.

### 2.4 Dunkelheit: tödlich für Inky, Wand für alles andere
- Inky stirbt, wenn er hineinläuft, hineinsteigt (Stufe hinauf in eine dunkle Zelle), auf der Leiter hineinklettert oder hineinfällt. Er steht im Todeszustand in der dunklen Zelle.
- Für alles andere bleibt das Dunkel wie eine Wand: Sichtlinie und Flug eines Echos enden davor, ein fallendes Echo bleibt darauf liegen, ein nasses Echo lässt sich nicht hineinschieben. Sie ist Dach.
- Block und Brocken, die hineingeschoben werden, hineinrollen oder hineinfallen, sind weg.
- **Randfälle, selbst entschieden:** Schiff und Koi kehren vor dem Dunkel um wie vor einer Wand. Der Froschflug endet vor dem Dunkel wie vor einer Wand. Eine Zelle mit Schiff oder Koi, die das Dunkel schluckt, verliert sie (wie in T1). **Grund:** Diese Mechaniken kommen in Welt 4 nicht vor. Die Wand ist das, was der Solver schon rechnete; ein eigenes Verhalten ohne Raum, der es braucht, wäre ungetestet.
- Inky kann auf dem Dunkel nicht stehen: Ist die Zelle unter ihm dunkel, fällt er hinein und stirbt.

### 2.5 `end: dark`
- Jede Berührung setzt „gewonnen“: wenn das Dunkel Inkys Zelle nimmt und wenn Inky hineinläuft, hineinsteigt oder hineinfällt. Ereignis `dark_end`, danach `win` mit `dark: true`.
- Parse-Fehler: `end: dark` mit Ausgang, mit `rain`, ohne `d` oder ohne `dark`, mit tödlicher Zelle, Fresser, Schiff oder Koi.
- `check_rooms`: E1 (Flutfüllung vom Dunkel über alle Zellen, die keine Wand sind, deckt jede Zelle, die Inky in irgendeinem erreichbaren Zustand betritt), E2 (kein erreichbarer Zustand ohne Folgezug), E3 (kein Folgezustand ist tot), E4 (genau ein Raum, der letzte von w04_12). Der Raum ist von R2, R3, R4, Falle und Tropfen befreit und hat par 0. `verify_all` befreit ihn von Eindeutigkeit und „ohne Echos lösbar“.

### Tropfen-Prüfung über gleiche Zustände
`placement_sets` rechnet je Zustand einmal aus, welche Mengen von Ablagezellen von dort bis zum Ziel möglich sind, und setzt sie zusammen. Vorher lief die Suche jeden kürzesten Weg einzeln ab. w04_01_01: 14,6 s → 0,5 s. Die Ergebnisse aller 167 Räume der Welten 1, 2, 3 und 5 sind unverändert (`solutions.json` verglichen).
## Lauf T2, Abschnitt 4: Darstellung von Welt 4 „Regen“ (Builder P)

### Regenschleier: Bild nach Lage zur Wolke, ohne Wolke das mittlere
`RainLayer.veil_frame`: Zelle links von der Wolkenspalte Bild 0, in der Spalte
Bild 1, rechts Bild 2; Regen ohne Wolke nimmt Bild 1. Das T1-Rechteck ist weg.
**Grund:** Die drei Bilder sind linker Rand, Mitte, rechter Rand. Gemeldet: Die
Grafik deckt höchstens rund 12 %, der Schleier ist am Telefon kaum zu sehen.

### Echo am Haken hängt 6 px tiefer, über `cargo_drop`
`PuzzleLevel.cargo_drop` liefert `RainArt.HOOK_DROP` (6 von 144 px), wenn ein
Echo auf `J` steht; der Haken zeigt dann Bild 1. Geprüft wird nur in Räumen mit
Haken (`RoomView.has_hook`). **Grund:** Der Auftrag nennt 6 px. Über
`cargo_drop` sinkt alles mit, was auf dem Echo steht, auch Inky.

### `echo_nass` liegt als eigene Schicht über dem Echo
Sichtbar, solange das Echo nass ist und sein Zähler über 0 steht; spiegelt mit
der Blickrichtung. **Grund:** Der Auftrag nennt es Überlagerung. Gemeldet: Die
Grafik ist schwarz gezeichnet und folgt der Skin-Farbe nicht.

### `echo_verlaeuft` wird mit der aufgehellten Skin-Farbe eingefärbt
`RainArt.wash_tone()` = Skin-Farbe, um 38 % zum Papier hin aufgehellt.
**Grund:** Auftrag 4.5. Ohne Aufhellung sähe das Verlaufen bei dunklen Skins
wie ein neuer Fleck aus statt wie Auswaschen.

### Weiches Papier: Umriss aus acht versetzten Kopien
`SoftCell.Outlined` zeichnet das Bild achtmal um 1,3 px versetzt in
Dunkelblau, dann das Bild selbst. **Grund:** Die Grafik darf ich nicht ändern,
ein Shader wäre für drei Zellen viel. So gilt der Umriss für heil, belastet und
gerissen, auch in anderen Welten.

### Dunkelheit: Fläche über den Figuren, Rand und Ansage darunter
`DarkLayer` zeichnet `dunkel_rand` (gedreht, je freie Nachbarseite) und
`dunkel_ansage` auf Höhe der Objekte; das Kind `Fill` (z 5) zeichnet `dunkel`,
`dunkel_frisst` und das Zuschnappen. **Grund:** Was das Dunkel frisst, muss
darunter verschwinden; Rand und Ansage dürfen Inky nicht verdecken.

### Der Rand wird nicht in Wandzellen gezeichnet
`dunkel_rand` kommt nur an Seiten, deren Nachbar frei und nicht dunkel ist.
**Grund:** In der Wand sieht man ihn nicht, und er würde über den Wandrand
malen.

### Die Ansage steht nur in der Aktion vor dem Schritt
`dunkel_ansage` auf allen Zielzellen, sobald `dark_steps_left == 1`.
**Grund:** So war es in T1 (dort als blasse Fläche). Früher angesagt stünde sie
bei `dark: 3` zwei Aktionen lang und sagte nicht mehr „jetzt“.

### Ein gefressenes Echo: `dunkel_frisst` schnappt zu und geht wieder auf
Hält ein Echo das Dunkel auf (`obj_gone` mit `dark`), läuft auf seiner Zelle
die Folge 0–4–0 und das Echo verschwindet beim vierten Bild. Die Zelle bleibt
hell. **Grund:** Regel: Das Echo stirbt, das Dunkel wächst dort nicht.

### `tod_dunkel` beginnt bei Bild 2, wenn die Zelle schon dunkel ist
Läuft Inky ins Dunkel, ist die Zelle schon schwarz; das Zuwachsen (Bild 0–1)
entfällt. Wächst das Dunkel auf Inky, läuft alles ab Bild 0. Das letzte Bild
(nur die Träne) bleibt stehen. **Grund:** Sonst würde eine dunkle Zelle kurz
hell und wieder dunkel.

### `end: dark`: Inky weg, `tod_dunkel`, Träne 0,9 s allein, dann normaler Sieg
`LevelAnimator._dark_end` blendet Inky aus, spielt `RainArt.dark_death` und
wartet `TEAR_HOLD` (0,9 s). Danach kommt das Ereignis `win` wie in jedem Raum.
**Grund:** Auftrag 4.2. 0,9 s ist lang genug zum Sehen, kurz genug, dass es
nicht wie ein Hänger wirkt.

### Stille hängt am Raum mit `end: dark`, nicht an der Levelnummer
`PuzzleLevel._enter_room` setzt `SoundBank.hush = data.end_dark`. Solange das
gilt, spielt `SoundBank.play` nichts (Haptik bleibt). Die Stille hält bis zum
Verlassen des Levels, also auch über den Siegbildschirm. **Grund:** „Der letzte
Raum“ ist der mit `end: dark`; so hängt nichts an der Raumzahl. Ein Jubelton
nach der Träne bräche die Szene. `SoundBank.asked` zählt die Anfragen weiter,
damit Tests sehen, dass die Ereignisse kommen.

### `dunkel_rand_hintergrund`: elf gleiche Stufen, Level aus der ID
`LevelBackdrop.dark_alpha(level)` = (Level − 1) / 10, begrenzt auf 0…1; die
Levelnummer kommt aus `w04_LL_RR`. Level 12 und höher bleiben bei 1.
**Grund:** Auftrag: Level 1 = 0, Level 11 = 1, elf Stufen. Nichts hängt an der
Raumzahl.

### Der Rahmen liegt hinter dem Feld und wird im Feld auf 12 % gedämpft
Die Schicht ist das letzte Kind des Hintergrunds, mit der Feldmaske
(`FIELD_DARK 0.12`, weicher Rand 64 px). **Grund:** Bei Level 11 ragt das
Schwarz bei breiten Räumen sonst ins Feld und man liest Regen und Zähler nicht
mehr. Geprüft an Level 1, 6, 11 und an zwei breiten Räumen.

### Regenvorhang als eigener Wechsel `RainWipe`, über das Thema geschaltet
`WorldTheme.rain_wipe` (nur `world_4.tres`). 54 Strähnen fallen in 0,32 s von
oben zu, laufen in 0,38 s nach unten ab. Bei „Bewegung reduzieren“ der
normale Wechsel. **Grund:** Auftrag 4.4. Über das Thema bleibt Welt 4 der
einzige Ort, kein Welt-Vergleich im Code.

### Tinte auf dem Löschblatt: Tropfen mit kleinem Blatt
`InkDrops` zeichnet für jedes Echo auf `L` einen Tropfen mit einem Blatt mit
Eselsohr in der Akzentfarbe.
Verlorene Tinte bleibt durchgestrichen wie bisher. **Grund:** Auftrag 4.6. Das
Blatt sagt „liegt fest“, der Strich sagt „weg“.

### Vorschau zeigt den Zähler nach dem Wurf
Der Test erwartet jetzt bei `rain: 1` im Regen die Anzeige 1 (nicht 0), und
die Hakenzelle zeigt in der Vorschau den Zähler voll. **Grund:** Regel 2.2 und
2.1; die Vorschau rechnet weiter auf `state.clone()`.

### Erklärkarten in der Reihenfolge, in der die Mechaniken kommen
`notes.json`: regen, haken, weichpapier, loeschblatt, wolke, dunkel, dann
`pinsel`. Texte: Haken „Ein Echo am Haken hängt. Darunter bleibt es trocken.“,
Löschblatt „Ein Echo auf dem Löschblatt bleibt fest. Zurück kommt es nie.“,
Dunkelheit „Das Dunkel wächst. Berühre es nie. Ein Echo hält es auf.“
**Grund:** Auftrag: vor `pinsel`, höchstens zwölf Wörter.

### Kartenbilder sind Ausschnitte aus dem Spiel, 480 × 300
`tools/dev/t2_shot.gd -- doc karten` schreibt sie nach
`game/textures/notes/<id>.png`. Import wie die anderen Kartenbilder.
**Grund:** Auftrag: Platzhalter aus Bildschirmfotos. Mit dem Werkzeug lassen
sie sich nach jeder Grafikänderung neu erzeugen.

### Vier Klangplätze, stumm, an die Regel-Ereignisse gehängt
`wash_out` ← `washed`, `soft_tear` ← `soft_tear`, `dark_step` ← `dark`;
`blot` ruft die Löschblatt-Zelle selbst, wenn sie ein Echo aufnimmt.
**Grund:** Für das Löschblatt gibt es kein eigenes Regel-Ereignis ohne
Nebenbedeutung. Keine Audiodatei angefasst.

### Geschichte: nur leere Plätze, `welt4` als Folge ohne Bilder
`story.json`: `scraps["4"]` sechs leere Texte, `order["4"]` legt sie auf Level
1, 3, 5, 7, 9, 12; `sequences.welt4` mit leerer Bildliste. `Story.SEQUENCES`
kennt `welt4`. Bestehende Texte unverändert (auch `_hinweis`, der jetzt etwas
veraltet ist: gemeldet). **Grund:** Die Texte gehören Kiki.

### Hilfsdateien im Hauptordner unter `build/t2/`
`p_patch_test1.py`, `p_test_sections.gd` und `out_p/` liegen neben dieser
Datei. **Grund:** Lange Befehle nimmt die Shell nicht an; `build/` ist nicht
im Repository. Erlaubt war streng genommen nur diese Notizdatei: gemeldet.

### Nachträge zu Abschnitt 2 (beim Raumbau gefunden)
- **Abschlussraum: Inky wirft sein letztes Stück nicht.** In `end: dark` ist ein Wurf ohne verfügbare Tinte kein gültiger Zug (sonst überall: gültig und tödlich, R2). **Grund:** E3 verlangt, dass in diesem Raum kein Zustand tot ist. Über den Raumbau ist das nicht lösbar: Mit `ink 0` wäre schon der erste Wurf tödlich. `end_dark_problems` zählt jetzt alle Züge (`all_actions`), nicht nur die im Budget.
- **Gerissenes Weichpapier: was in der Zelle liegt, ist fest.** `is_solid` gab für eine `u`-Zelle nur zurück, ob sie gerissen ist, und sah Objekte darin nicht. Ein Echo im Loch war kein Dach und kein Boden, ein Block konnte in dieselbe Zelle rutschen. Behoben in beiden Regeldateien, zwei Regelfälle. Fehler aus T1, gefunden von Builder B.

## Lauf T3, Regeln

### A1.3: Der rollende Brocken reißt Weichpapier und rollt unten weiter
In `_roll_boulder` (beide Regeldateien): Liegt unter der Zelle, auf der der
Brocken gerade ruht, heiles Weichpapier, reißt es sofort, er fällt hinein und
rollt auf der neuen Höhe in seiner Richtung weiter. Von zwei Weichpapieren
nebeneinander reißt deshalb nur das erste. Ein Block reißt es wie bisher erst,
wo er liegen bleibt. **Grund:** Auftrag A1 Punkt 3 („reißt jedes Weichpapier,
über das er rollt, und fällt hinein“). Das Weiterrollen folgt der bestehenden
Regel des Brockens (er rollt Kanten hinab, bis ihn etwas aufhält).

### B1: Rissige Wand `%`
Was „Riss“ bisher hieß: In `LEGEND.md` gibt es keine rissige Wand. „Riss“
meint dort zweierlei: den geheimen Ausgang `X` („ein kleiner, ruhiger Riss im
Papier“) und das Rift-Paar `R`, dessen Erklärkarte die Kennung `riss` trägt
(„Riss versetzt“). Die neue Karte heißt deshalb `risswand`.
- **Bewegung ist Bedingung.** Rollend: Der Brocken trifft seitlich auf sie.
  Ein Brocken direkt vor ihr rollt nicht, der Schub ist kein Zug (wie gegen
  jede Wand). Fallend: mindestens eine Zelle tief. Wer über sie rollt oder auf
  ihr ruht, zerschlägt sie nicht.
- **„Der Brocken bleibt stehen“:** Rollend bleibt er vor der Lücke liegen.
  Fallend kann er nicht über Luft stehen bleiben: Er sackt in die Lücke.
  Damit „zwei hintereinander“ in beiden Richtungen dasselbe heißt, gilt: je
  Stoß und je Sturz zerschlägt ein Brocken höchstens eine (`smashed`, gilt nur
  innerhalb der Aktion und gehört nicht zum Zustand).
- Sie brennt nicht, ist kein Wurfziel und sperrt die Sicht.

### B1: Glut `g`
- **Zustand ohne neues Feld.** Vier Marken in `used`: `gi` (Wand hat Feuer
  gefangen), `gb` (ausgebrannt, für immer Luft), `gc` (gelöscht, verkohlt und
  fest), dazu `cr` für die zerschlagene Wand. Der Takt ist der Takt des Raums
  (`tick`), den es für Presse und Schere schon gibt: Der Schlüssel des
  Solvers bleibt, wie er ist.
- **Reihenfolge je Aktion:** Zug, Takt+1, Pipeline mit Schwerkraft, Sieg, dann
  Löschen, Tod, bei geradem Takt Fressen, Schwerkraft, wieder Löschen und Tod,
  Sieg. **Grund:** (1) Sieg zuerst, wie beim Regen: Wer die Aktion im Ausgang
  beendet, hat sie geschafft. (2) Löschen vor Fressen: Ein Echo, das in dem
  Zug landet, in dem die Glut „lodert“, löscht sie noch. Sonst wäre die
  Ansage gelogen, denn sie verspricht diesen einen Zug. (3) Tod vor Fressen:
  Wer auf der Glut steht, stirbt auf ihr und nicht im Loch darunter. (4) Nach
  dem Fressen noch einmal: Was durch das Loch fällt, landet in derselben
  Aktion, und was dabei auf einer Glut landet, zählt sofort.
- **Alle Gluten fressen zugleich**, beim geraden Takt des Raums, auch die neu
  entzündeten. **Grund:** Eine Uhr im Raum, nicht eine je Zelle. Der Spieler
  liest einen Zustand („ruhig“ oder „lodert“) für alle.
- **Bodenzelle ist nur Wand `#`**, über der kein fester Grund liegt. Türen,
  Platten, Sand, Wasser, rissige Wand brennen nicht. Dinge auf der Zelle
  (Echo, Block, Brocken) und Inky schützen sie nicht. **Grund:** „Bodenzelle:
  fest, darüber nicht fest“ wörtlich genommen hieße, dass ein Echo auf der
  Nachbarzelle das Feuer aufhält, ohne verloren zu gehen. Dann müsste niemand
  mehr löschen. So ist die Regel eine: Echo und Glut heben sich auf, egal wer
  zuerst da war.
- **Echo auf der Nachbarzelle:** Fängt die Zelle unter einem Echo Feuer,
  löscht das Echo sie sofort und ist verloren. Die Zelle verkohlt.
- **Inky auf der Nachbarzelle, wenn sie frisst:** Er stirbt. Das ist angesagt
  („lodert“).
- **Nur waagerecht.** Eine Stufe hält die Glut auf.
- **Der Wind bewegt die Glut nicht.**

## Lauf T3, Räume

### Teil A
- **w04_03_01 neu, Karte `nass_schieben` davor.** Der Raum verlangt nur den einen
  Schub: Stein in den Regen werfen, weitergehen, der nasse Stein rutscht in die Grube
  und trägt dort. Lehrraum ohne Falle.
- **Level 11 ohne Regen.** In 11_02 war der Regen Kulisse (230 gegen 231 Zustände mit
  und ohne). Mehr als eine offene Spalte hätte den Raum umgebaut, der Auftrag lässt die
  Wahl. 11_02 verliert nur die Kopfzeile `rain 3`, Lösung, par und Länge bleiben.
- **w04_11_01 neu:** Lösung 9 Züge, kein Zug Luft. Das Dunkel nimmt (5,1) im 3. und
  (4,1) im 6. Zug, beide hat Inky gerade verlassen.
- **w04_11_03 neu, geheimer Ausgang mit eigener Grube.** Die erste Fassung erreichte
  `X` ohne Echo (G6-Fehler). Eine zwei Felder tiefe Grube im Gang zu `X` verlangt jetzt
  ein Echo, der Weg ist 9 statt 6 Züge lang.
- **Level 12, Räume 1 bis 4 neu.** Gewicht 1658 (Median von 101, 330, 1658, 3395,
  9433), schwerer als w04_07 (1071). In 12_04 regnete es in der ersten Fassung ohne
  Wirkung (gleiche Lösung ohne Regen, 555 gegen 1268 Zustände). Er ist deshalb neu
  gebaut: Es regnet nur auf den Haken, ein Stein dort ist nass und keine Stufe. Ohne
  Regen hat der Raum par 1 und Länge 13, mit Regen par 2 und Länge 16.
- **A5 für w04_13 bleibt stehen.** Das Bonuslevel ist nach dem Auftrag unverändert;
  schwerer als w04_07 würde es nur mit einem Neubau.

### Teil B
- **Ersetzt:** w02_06 „Geröll“ (Gewicht 252), w02_07 „Flugsand“ (220), w02_09 „Oase“
  (332), dazu w02_12 und w02_13. Neu: „Glut“ (Lehre), „Schwelbrand“ (Glut mit Sand),
  „Funkenflug“ (Glut mit Wind), „Zorn“, „Alte Seite“. Die alten Level liegen
  vollständig in `game/levels/_parked/wueste_t2/`, ebenso die alten Fassungen von
  w02_02 und w02_10.
- **Rissige Wand:** eigener Lehrraum w02_02_02 (nur Brocken und Wand). Der Raum von
  Builder R rückt auf 02_03, der alte Raum 02_03 ist geparkt. Dazu w02_10_02. G2 kennt
  jetzt „risswand braucht boulder“: ohne Brocken bricht sie nie.
- **Lösungszählung:** `count_min_solutions` unterscheidet in Glut- und Rissräumen jetzt
  auch, welche Glut gelöscht oder ausgebrannt und welche Wand zerschlagen ist. Vorher
  galten zwei Lösungen, die verschiedene Gluten löschen, als eine. Andere Räume zählen
  wie bisher.
- **w02_06_03 hat zwei kürzeste Lösungen (min 2).** Beide bauen dieselbe Brandschneise,
  eine Zelle versetzt. Der Builder schlug `radius 2` vor; abgelehnt, weil kein anderer
  Raum eine eigene Wurfweite hat und der Spieler sie nicht sieht. R3 erlaubt bis 3.
- **Bonus „Alte Seite“:** w01_08_03 zeichengleich mit `look: 1` (check_rooms L1 prüft die
  Gleichheit), dann zwei Räume, in denen derselbe Gang mit Glut weitergeht. Das Gewicht
  (212) liegt unter allen normalen Leveln: A5 bleibt als Warnung stehen. Mehr Zustände
  gäbe es nur über leere Flächen.

## Lauf T3, Teil A: Darstellung Welt 4 nachgebessert (Builder P)

### Neue Streifen 1:1 kopiert, Einträge aus meta.json
`haken`, `echo_nass_form`, `echo_nass_auflage`, `dunkel_stufe`, `regenschleier` liegen
bytegleich in `game/textures/objects/`, Bildzahl/fps/loop in `object_strips.json` wie in
`meta.json`. `echo_nass.png` samt `.import` und Eintrag sind weg; nichts anderes benutzte sie
(nur noch das alte Bildskript `t2_shot.gd` nennt den Namen als Dateinamen eines Bildes).

### Nasses Echo: eigene Gestalt statt Skin-Bild mit Auflage
Steht ein Echo nass in einem Regenraum (`phase == "wet"` und `rain > 0`), ist `fig`
unsichtbar; an seiner Stelle läuft `echo_nass_form` (Schleife), darüber
`echo_nass_auflage` (nicht eingefärbt). Solange es wächst, trocknet oder zerfließt, gilt das
alte Bild. **Grund:** Auftrag „ersetzt den Echo-Sprite, solange das Echo nass ist“; Wachsen
und Trocknen sind eigene Animationen des Skins.

### Die nasse Form wird über `modulate` eingefärbt, nicht mit dem Tinten-Shader
`EchoSprite.wet_tone()` = Skin-Farbe, Alpha 1. **Grund:** Der Tinten-Shader der Skins
färbt Dunkles und lässt Weiß weiß; die Form ist weiß gezeichnet, Multiplizieren ergibt
genau die Skin-Farbe, die Durchsichtigkeit des Bildes bleibt.

### `wet: on` in Welt 5 bleibt, wie es war
Dort ist `rain` 0, also keine nasse Form, keine Auflage, kein Zähler: das Skin-Bild im
Zustand „nass“ wie bisher (Bild `nass_welt5_unveraendert_nah`, Prüfung im
`rain_view_test`). Nur der Pfeil (unten) gilt auch dort.

### Dunkel-Stufen: `stage_for(left) = 4 - left`, sonst nichts
`DarkLayer.stage_for`: `dark_steps_left` 1 → Bild 3, 2 → Bild 2, 3 → Bild 1, 4 → Bild 0,
mehr → keine Stufe. Bei `dark: k` kommen so genau die letzten k Bilder vor. Die Stufe liegt
auf denselben Zellen wie die Ansage (Wachstumsregel aus `_dark_step`), auch auf Zellen mit
Echo; in der letzten Stufe pulsiert `dunkel_ansage` zusätzlich darüber. Bei „Bewegung
reduzieren“ ändert sich nichts (die Stufe ist ein Standbild).

### Tod im Regen: Skin-Material wie Inky
`tod_regen` bekommt `Skins.material()`. Im Streifen ist nur Inky und seine Lache; das färbt
sauber (Bilder `tod_regen_rot`, `tod_regen_nachtblau`).

### Tod im Dunkel: eigener Shader `dark_death_tint`
Im Streifen `tod_dunkel` stehen Inky, das Dunkel und die goldene Träne in einem Bild. Der
Shader färbt wie der Tinten-Shader, lässt aber dunkle bläuliche Pixel (Dunkel) und warme
(Träne) aus und das letzte Bild ganz. Ergebnis sauber (Bilder `tod_dunkel_rot`,
`tod_dunkel_nachtblau`, `tod_dunkel_schwarz` unverändert). **Grund:** Das Skin-Material
hätte das Dunkel mitgefärbt. Die Regie muss nichts nachliefern; schöner wäre aber ein
Streifen mit Inky und Dunkel auf getrennten Ebenen, dann bräuchte es keine Farbtrennung.

### Pfeil am nassen Echo: die Regel entscheidet
`RainArt.push_dir` spielt den Schritt auf einer Kopie des Zustands
(`PuzzleRules.apply_move`) und sucht ein `push`-Ereignis von genau dieser Zelle. Der Pfeil
(`PushHint`) sitzt an der Seite, zu der das Echo rutscht, blau mit hellem Rand wie die
Pfeile der Pinselpunkte, wippt leicht (bei „Bewegung reduzieren“ still), ist weg, solange
eine Aktion läuft. Abgeglichen in `sync_board`, also auch nach Undo und Neustart. Gilt in
jeder Welt mit nassen Echos.

### Tipp: Felder `tip` und `tip_done` in notes.json
Die Karte `nass_schieben` (vor `haken`) trägt `tip` („Lauf gegen das nasse Echo. Es rutscht
weiter.“, acht Wörter) und `tip_done: "push_wet"`. Beim ersten Betreten eines Raums mit
dieser Karte merkt sich der Spielstand `_tipp_<id>` (über `GameState.mark_note`, zählt nicht
als Erklärkarte) und der Tipp steht als Zettel oben in der Mitte unter der Kopfzeile
(`LevelHud.tip_slip`, innerhalb `SafeArea`). Er geht beim Schieben eines nassen Echos
(`push` mit `kind "w"`) oder beim Verlassen des Raums; Undo holt ihn nicht zurück; ein
Neustart im selben Raum nimmt ihn nicht weg. Solange eine Erklärkarte liegt, weicht er ihr
(sie steht an derselben Stelle). **Grund:** `hud.message` schreibt unten und wird von jeder
Meldung überschrieben; der Tipp muss stehen bleiben. Ohne `tip_done` bleibt ein Tipp bis
zum Verlassen des Raums. `check_rooms.py` prüft `tip` noch nicht (macht die Regie).

### Kartenbilder aus dem Spiel
`nass_schieben` (Inky direkt neben dem nassen Echo, Pfeil sichtbar), `haken` (Echo am
Haken und Haken ganz im Bild) und `wolke` (ganze Wolke, Regen, Inky und Echo) neu
aufgenommen mit `tools/dev/t3_shot.gd karten`, 480 × 300.

### Alte Spielstände: geschaffte Welt bleibt offen
`LevelCatalog.world_started(w)` (irgendein Level der Welt geschafft) und
`world_unlocked(w) = hat Level und (world_started oder keine Welt davor sperrt)`. Innerhalb
der Welt öffnen die Level wie vorher der Reihe nach. `worlds_test` und `migrate_test`
prüfen: alter Stand mit Tusche-Fortschritt → Welt 5 offen, Welt 4 offen wie bisher nach
Welt 3; ohne Abschluss von Welt 3 bleibt Welt 5 trotzdem offen, Welt 4 zu; frischer Stand
→ Kette 3 → 4 → 5 wie bisher.

### Urteil zu den Bildern
Das nasse Echo ist jetzt klar zu unterscheiden: Inky ist deckend mit Gesicht und Glanz, das
trockene Echo hat den hellen Umriss und die Risse, das nasse ist eine blasse, durchscheinende
Form mit Tropfen und Lache (Bild `nass_echo_nah_vier_skins`, vier Skins). Schwächster Fall:
schwarzer Skin unter dichtem Schleier, dort wird die nasse Form recht grau, bleibt aber von
Inky (dunkel, deckend) gut zu trennen. Der neue Regenschleier deckt deutlich mehr als der
alte (Test misst über 18 % in der Mitte, alt rund 11 %).

## Lauf T3, Teil B: Welt 2 „Wüste“ als Wut (Builder P)

Branch `worktree-agent-aa326989cecd9cc02` (von `redo/rooms`, 730b4db; redo/rooms 0279571
hineingemergt). Nichts unter
`game/levels/`, an den Regeln, am Solver, an Audio oder an vorhandenen Story-Texten geändert.

### Glut: eigene Ebene `EmberArt.EmberLayer` statt Wand-/Objektlogik in RoomView
Neue Datei `game/scripts/puzzle/ember_art.gd` bündelt alles Neue (Glut, Riss, Gefühl,
Neustart-Brand). RoomView, Animator, MechCell usw. rufen nur einzelne Funktionen.
**Grund:** Welt 2 bleibt an einer Stelle, die anderen Welten laufen durch dieselben Wege
wie vorher (`theme_res.wut == false` → früher Ausstieg).

### Zustände der Glut aus dem Spielstand, nicht aus eigenen Zählern
`EmberLayer.state_of(data, state, cell)` liest nur `PuzzleRules` (`burning_cells`,
`charred_at`, `burnt_at`, `cracked_open`). Ruhig/lodert = `ember_eats_next(s)`: lodert
genau in dem Zug, nach dem sie frisst. **Grund:** Undo und Neustart stimmen ohne Buchhaltung.
Unterscheidung am Telefon: lodert = andere Streifen (`glut_lodert`, große Flammen) **plus**
ein pulsierender orange Warnbalken auf der Oberkante jeder Zelle, die im nächsten Zug Feuer
fängt. Orange, nicht Rot: Rot heißt tödlich, und Betreten ist erst tödlich, wenn sie brennt.

### Verkohlte (gelöschte) Zelle = dunkle Wandkachel
Ausschnitt aus dem letzten Bild von `glut_geloescht` (unteres Dreiviertel), dazu wird die
Zelle im WallPainter über `set_override` als Wand gezeichnet. Ausgebrannter Boden
(`verbrannt`) wird als Neuner-Teilung nur zu festen Nachbarn gezogen. `WallPainter._is_wall`
liest zuerst `override`; ohne Glut-/Riss-Raum ist `override` leer → keine Änderung.

### Ereignisse halten (wie RainArt)
`EmberArt.prepare()` hält die Zellen eines `ember`-, `quench`- oder `crack`-Ereignisses im
alten Bild, bis das Ereignis in der Animation dran ist. Ein Refresh bei Undo/Neustart
räumt alles auf.

### „Dieses Echo geht verloren“
`EmberArt.throw_outcome()` macht aus „rest“ ein „lost“, wenn das Ziel eine Glut ist oder
die Probe ein `quench` ergibt. Board-Vorschau und Hinweistext (`level_input.gd`) nutzen das.
Beim Wurf auf eine Glut übernimmt das Geschoss die Löschung (`ShotFx.quench_at`), das
`quench`-Ereignis gilt als erledigt; Ton = vorhandener `echo_lost`.

### Rissige Wand
Heil = Wandkachel mit gezacktem Tintenriss plus Ast. `crack` → Trümmer (`Rubble`, vier
Kachelstücke plus Krümel, 0,42 s), Staub, Bildruck 5 × jolt. Die Animation wartet bis zu
0,6 s, bis das Bild des Brockens angekommen ist, damit die Wand nicht vor dem Aufprall bricht.

### Tod `ember`; in Welt 2 zerplatzt Inky immer
`ember` in `DEATH_OWN`. In Welt 2 (außer `rain`/`dark`, die eigene Bilder haben) läuft bei
jedem Tod die Darstellung `burst` (Zerplatzen in Skin-Farbe, bei Glut zusätzlich Funken,
Bildruck 6). In anderen Welten hat `ember` eine eigene, ruhigere Animation.

### Gefühl nur in Welt 2 (Schalter `WorldTheme.wut`, nur `world_2.tres` = true)
- Wurf 20 % schneller: Ausholen `* 1.2`, Flug `/ 1.2` (`WUT_THROW`). Gemessen mit
  `--fixed-fps 60`: 16 → 14 Frames Flug (0,265 → 0,221 s). Andere Welten unverändert,
  `echo_anim_test` grün.
- Größerer Spritzer (`spritzer_landung` 0,62) und Spritzfleck hinter dem Echo, Tintenfleck
  unter Inky nach einem Fall. Flecken = Bild 3 von `spritzer_tod` (das letzte Bild ist fast
  leer), in Skin-Farbe, höchstens 14 je Ebene, weg beim Neustart des Raums.
- Wackeln nach einem Fall (stärker bei tieferem Fall, 3–7 px).
- **Auslegung „Presse und Brocken wackeln doppelt so stark“:** Das Zittern der hängenden
  Presse ×2; dazu ein Bildruck beim Schlag der Presse und beim Aufsetzen/Liegenbleiben
  eines Brockens (nur Welt 2). Bitte prüfen, ob das gemeint war.
- **Neustart brennt das Bild vom Rand her weg:** nur der Neustart-Knopf, nicht der Tod
  (der hat schon das Zerplatzen). Aufnahme des letzten Frames auf CanvasLayer 1 (über dem
  Feld, unter der Kopfzeile), Shader mit Rauschen (Domain-Warp, drei Oktaven, Hash ohne
  `sin`, sonst entstehen auf der GPU Treppenkanten), 0,5 s. Darunter steht schon der frische
  Raum, die Eingabe wartet nicht.
- „Bewegung reduzieren“: kein Wackeln, keine Flecken, kein Spritzer; der Brand wird zu einem
  0,15-s-Ausblenden.

### Grafik Welt 2
Alte Dateien mit `git mv` nach `game/textures/_archive/welt2_alt/` (hat `.gdignore`), neue
bytegleich an die alten Pfade kopiert (Ebenen, `w2_sandstein_voll`, `map/welt_2.png`).
`w2_sandstein_linien.png` liegt dabei, wird aber (wie `w4_regen_linien`) nicht benutzt.
Die neuen Ebenen sind 1290 × 2796 statt 1288 × 2792; die Darstellung skaliert, kein Problem
gesehen.

### `look: 1`
Raum mit `look: 1` holt sein Thema über `theme_for_look(1)` (= Thema von w01) und eine
eigene, schlichte Hintergrund-Ebene (`plain`: ohne Boss-Ebene, ohne Dunkel-Rahmen). Die
Gefühl-Effekte hängen am Raum-Thema, sind dort also aus. Die Musik bleibt die von Welt 2
(wird pro Level, nicht pro Raum gewählt). TornSheet nur bei `look <= 0`.

### Karten, Töne, Geschichte
- Karten `glut`, `glut_loeschen`, `risswand` in `notes.json` direkt nach `waage`, Texte
  wörtlich von Kiki. Platzhalterbilder (480 × 300) aus dem Spiel aufgenommen
  (`t3b_shot.gd karten`). Zuordnung zu Räumen hat Kiki im Raumbau gemacht.
- Stumme Slots `ember`, `crack` in `sound_bank.gd` und `docs/SOUND_SLOTS.md`.
- `story.json`: neue leere Plätze `scraps["2_wut"]` (sechs leere Texte), `order["2_wut"]`
  (Fetzen auf Level 1, 3, 5, 7, 9, 12) und Bildfolge `sequences["welt2_wut"]` mit leeren
  Frames. Die vorhandenen Texte und `welt2` sind unverändert; das Spiel liest die neuen
  Plätze noch nicht – Kiki schaltet sie um, wenn die Texte da sind.

### Nach dem Merge von redo/rooms (0279571)
- `check_rooms.py`: 65 Level, 205 Räume, **0 Fehler** (die drei T1-Fehler zu glut,
  glut_loeschen, risswand sind weg), 23 Warnungen (A5 Bonusgewicht, unverändert).
- Tipps aus dem Raumbau übernommen, das Tipp-System trägt sie ohne Umbau (`tip`, ohne
  `tip_done` = bis der Raum verlassen ist): glut „Tinte im Sand löscht nicht. Wirf durch
  den Sand auf die Glut.“, risswand „Ein Echo bricht sie nicht. Lass einen Brocken auf sie
  fallen.“
- Kartenbilder neu aus den Lehrräumen: glut aus w02_06_01 (lodernd, Warnbalken),
  glut_loeschen aus w02_06_02 (Echo landet auf der Glut), risswand aus w02_02_02 (Inky am
  Brocken, darunter die rissige Wand).
- Aufnahmen `echt_*` aus den echten Räumen: w02_06_01, w02_06_02, w02_12_05, w02_02_02,
  w02_02_03 und w02_10_02 (mit den Lösungen aus `tools/dev/solutions.json` bis zum Bruch
  gespielt), w02_13_01 (`look: 1`).

### Bekannt, nicht geändert
Windwellen und Spur (`level_fx.on_step`) prüfen weiter statisch auf `#`; eine verkohlte
Zelle gilt für sie also nicht als Wand. In den aktuellen Räumen ohne Wirkung.

## Lauf T4, Teil A2: Regeln (regel-agent)

### A2.1: Der fallende Brocken bleibt in der zerschlagenen Wand liegen
Neue Marke `ck` in `used` (Zelle, „Brocken steckt“), gesetzt, wenn ein Brocken fallend
eine rissige Wand zerschlägt. Solange er in dieser Zelle liegt, überspringen ihn die
Schwerkraft (`settle`) und das Landen auf dem Koi. `_remove_obj` löscht die Marke, sobald
der Brocken die Zelle verlässt (Schub, Förderband, Schiff, Dunkel); danach gilt die
normale Regel, und die Lücke ist Luft wie jede andere: Ein Brocken, der später hineinrollt
oder -fällt, fällt hindurch. **Grund:** „Fällt er später wieder …, gilt die normale
Regel“ braucht ein Gedächtnis; ein Halt allein aus der Zelle hätte auch jeden späteren
Brocken festgehalten. Wer im Sturz eine Wand zerschlägt, rollt nicht weiter (er „bleibt
liegen“).

Dazu ein Fehler aus T3, ohne den A2.1 nicht geht: `is_solid` gab für eine zerschlagene
Wand immer „Luft“ zurück, auch wenn ein Brocken darin lag (Inky fiel durch ihn hindurch).
Jetzt ist ein Brocken in der Lücke fest wie überall.

### A2.2: Der rollende Brocken rollt nach dem Bruch weiter
Er zerschlägt die Wand, rollt in die Lücke und von dort weiter wie ohne Wand (Kante
hinab, Weichpapier, Dunkel). „Je Stoß höchstens eine“ zählt über Rollen und Fallen
zusammen (`smashed`): Trifft er rollend eine zweite, bleibt er davor liegen; fällt er
nach dem Bruch auf eine zweite, bleibt er auf ihr liegen. Folge: Ein Brocken liegt nach
dem ersten Bruch oft direkt vor der zweiten Wand und lässt sich nicht mehr gegen sie
schieben (bestehende Regel). Zwei rissige Wände in einer Reihe sind damit mit einem
Brocken nicht mehr beide zu brechen.

### A2.3: Der Ausgang zählt beim Betreten auch ohne Boden
Wortlaut: „Endet Inky eine Aktion im Ausgang, hat er gewonnen, auch wenn darunter nichts
trägt.“ Wörtlich genommen änderte das nichts, denn ohne Boden endet Inky die Aktion nie
im Ausgang. Ausgelegt als: **Endet Inkys eigene Bewegung im Ausgang**, fällt er dort nicht
weiter. Umgesetzt in `_player_fall`: Steht Inky zu Beginn eines Sturzes im Ausgang, fällt
er nicht. Damit zählen Schritt, Stufe, Leiter, Riss-Sprung, Schiffsfahrt (endete schon
bisher im Ausgang), Ende eines Froschflugs und Tragen durch Koi/Bambus.
- **Durchfallen zählt nicht.** Wer im Sturz durch den Ausgang fällt oder ihn im
  Froschbogen überfliegt, endet dort nicht (die Überschrift sagt „beim Betreten“; ein
  Sturz ist kein Betreten). Er landet darunter, kein Sieg.
- **Stirbt er im selben Schritt:** Die Reihenfolge bleibt: Zug, Pipeline, Sieg, dann
  Regen/Dunkel/Glut. Was vor dem Sieg tötet (Schritt in ein Dunkel, das den Ausgang schon
  geschluckt hat), tötet wie bei einem Ausgang mit Boden; was danach käme (Glut unter dem
  Ausgang, Regen), zählt nicht mehr.
- Gilt für `E` und `X`.

### A2.4: A5 entfällt
`check_rooms` warnt nicht mehr, wenn ein Bonuslevel leichter ist als ein normales Level.
G6 bleibt.

## Lauf T4, Teil B: Regeln und Raumkopf-Werkzeug (regel-agent)

### B.1 `frog_uses`: Was ein Wurf ist
Wortlaut: „Nach dem dritten Wurf taucht der Frosch ab.“ Ausgelegt als: **Ein Wurf ist
jeder Sprung, bei dem der Flieger (Inky, Echo nass oder trocken, Block) die Zelle über
dem Frosch verlässt**, also jede nicht leere Bahn (`frog_path`), auch ein kurzer Flug, der
am Hindernis endet, und auch einer, dessen Flieger danach verloren geht (`x`, `^`, ins
Wasser). Ein Hüpfer (erste Bahnzelle belegt) ist kein Wurf. Jeder Frosch zählt seine
eigenen Würfe, auch in Ketten. **Grund:** Seit Lauf D, 1.2 „wirft der Frosch immer“; der
Hüpfer ist der einzige Fall, in dem nichts fliegt (der Vorschlag der Regie: „blockierter
Versuch zählt nicht“). Der Zustand trägt je Frosch eine Marke in `used`: `f1`, `f2`, …,
nach dem letzten Wurf `fg` (abgetaucht). Ohne `frog_uses` entsteht keine Marke, der
Zustandsraum aller bestehenden Räume bleibt gleich.

### B.2 `frog_uses`: Wann die Zelle Wasser wird
**Sofort im Moment des n-ten Wurfs**, in derselben Aktion: Die Bahn ist schon bestimmt,
der Flieger hat die Zelle verlassen, dann ist die Froschzelle Wasser, dann fliegt und fällt
der Flieger weiter. **Grund:** „Nach dem dritten Wurf“ ist der Wurf selbst, nicht das Ende
der Aktion; der Sprung läuft seit Lauf A vor der Pipeline. Folge: Trägt eine Kette den
Flieger in derselben Aktion zurück in die Zelle über dem Frosch (Gegenfrosch), fällt er ins
Wasser: Inky stirbt, ein Echo füllt es, ein Block versinkt. Was beim Abtauchen über dem
Frosch steht (nach dem Wurf ist die Zelle leer; später Ankommendes), fällt in der
Schwerkraft hinein wie über jeder Zelle, die Wasser wird.

### B.3 Welches Wasser
**Die Pfütze `~`.** In den Regeln gibt es nur ein Wasser: Das Schiff `b` und der Koi `C`
stehen auf `~` (der Parser macht ihre Zellen zu `~`). Folgen: Inky stirbt darin, ein Echo
füllt es zu Boden, Block und Brocken versinken, Schiff und Koi fahren hinein, wenn es in
ihrer Wasserreihe liegt, die Zelle ist ein Wurfziel wie jede Pfütze. Umgesetzt über
`cell_at` (Solver und Spiel), das für einen abgetauchten Frosch `~` liefert, an allen
Stellen, die bisher `~` aus dem Raster lasen (is_solid, tödlich, offenes Wasser, Fallen,
Fracht, Wurfziel, Glut-Boden).
Würfe, die in Wasser enden oder verloren gehen, werden in `apply_throw` nicht noch einmal
fallen gelassen; ihre Froschwürfe aus der Probe zählen dort nachträglich in derselben
Reihenfolge (`_replay_flings` im Spiel).

### B.4 Die Zahl ohne `frog_uses`
`frog_left` gibt `-1`: unbegrenzt, keine Zahl. `0` heißt abgetaucht.

### B.5 Leere Stelle `_`
Zeichen `_` (liegt flach unten in der Zelle, wie ein Fleck; `:` ging nicht, eine Rasterzeile
mit `#` und `:` gilt als Kopfzeile). Für Solver und Spiel ist die Zelle **Luft** wie `.`, der
Fleck liegt auf der Zelle darunter (`check_rooms` L7 verlangt dort festen Boden).
**Grund:** Der Frosch saß in seiner Zelle, sein Körper füllte sie; ist er weg, ist sie leer.
Eine feste Zelle wäre eine Stufe, also eine Regel; die leere Stelle soll keine haben.

### B.6 `skin`, `fold_of`, `frog_mood`
- `skin: n` als **Raumkopf** (wie `look`, im Bauplan in der `@`-Zeile), ohne L1. Das Spiel
  fragt `PuzzleLevelData.appearance()`: skin, sonst look, sonst 0.
- `fold_of: w01_LL_RR`, reine Prüfangabe, `check_rooms` L3. „Gleicher Grundriss“: gleiche
  Größe; jede Wand bleibt Wand oder wird Faltboden (Teile des Bodens sind Faltboden);
  keine neue Wand; außer Faltboden, Platte, Tür, Start, Ausgang, Tropfen ändern sich
  höchstens 4 Zellen (Echo-Ausstattung, kleine Umbauten); Faltboden auf altem Boden und eine
  Platte seiner Gruppe sind Pflicht. G1 gilt gegen das Vorbild nicht.
- `frog_mood` außerhalb 0–2 ist ein Parse-Fehler. `check_rooms` L4: fällt in Welt 3 nie
  (Fehler); fehlt er in einem Welt-3-Raum mit Frosch, ist das bis zum Ende der Raum-Bauer
  eine **Warnung** (`MOOD_MISSING_IS_ERROR` in `check_rooms.py`); seit dem Zusammenführen aller Raum-Bauer steht der Schalter auf `True`, es ist ein Fehler.
- `frog_uses` nur im Abschluss von Welt 3 (L5), braucht einen Frosch (Parse-Fehler sonst).

### B.7 Nebenbei: LEGEND-Zeile des Froschs
Die Zeile sagte noch „sonst passiert nichts und der Frosch ist eine normale Stufe“ (vor
Lauf D, 1.2). Neu gefasst nach dem Code: Flug bis vor das erste Hindernis, Hüpfer.

## Lauf T4, Teil B3: Darstellung von Welt 3 „Origami“

- **skin und Optik:** `PuzzleLevelData.appearance()` (skin, sonst look, sonst 0) bestimmt
  Thema, Hintergrund, Wände und das Wut-Gefühl (schneller Wurf, Wackeln, Spritzer). Welche
  Objekte erscheinen (Schere, Seidenpapier, Fächer), bestimmt weiter der Look der Welt
  (`own_look`). So bleibt w03_13 „verkehrt gefaltet“ und sieht aus wie Welt 2 (`skin 2`).
  Klebestreifen und Knitterebenen gibt es in einem Raum mit fremder Optik nicht.
- **Frosch:** Stimmung 0/1/2 wählt Streifen und Blinzelpause (3 bis 5 s, doppelt, dreifach).
  Das Wasser nach dem Abtauchen ist eine versteckte Pfützenzelle unter dem Frosch, die
  beim Abtauchen erscheint. Der Streifen `frosch_abtauchen` hat die Wasserlinie bei 78/144,
  unsere Zelle bei etwa 94: ab Bild 2 um 16 px nach unten geschoben. Die Zahl bleibt auf
  dem Stand vor der Aktion, bis der Frosch springt (`left` im Ereignis `frog`).
- **Knitterebenen:** höchstens 12, je Neustart nach einem Zug oder Tod eine; Zurücksetzen
  beim Verlassen des Raums. Bilder auf 540 x 1171 verkleinert (rund 30 MB für zwölf),
  erst bei Bedarf geladen und beim Verlassen freigegeben.
- **Entfalten:** `FoldWipe` (sechs Streifen, Ziehharmonika, 0,3 + 0,1 + 0,3 s wie die Rolle
  in Welt 2). Mit „Bewegung reduzieren“ nur das kurze Ausblenden der InkWipe.
- **Kraniche:** `CraneLine` in der Levelkarte von Welt 3, ein Kranich je geschaffter Raum
  (geschafftes Level: alle Räume, sonst die verlassenen Räume des Durchgangs), Plätze
  = alle Räume der Welt 3 einschließlich Bonuslevel (41).
- **Tipp „Ausgang ohne Boden“:** `exit_floorless` (Ausgang `E` mit nichts Festem darunter
  oder nur Faltboden/Seidenpapier) hängt die Karte `ausgang_luft` an den Raum; Tipps
  kommen jetzt auch von Regelkarten (`rule_notes`), nicht nur von `# note`. Die Karte
  `frosch_muede` hängt ebenso an `frog_uses`.


## Lauf T5, Regeln (regel-agent)

### T5.1 Altes Echo: Zeichen und Zustand
Zeichen `A` (Altes Echo; frei, kein Konflikt mit Bauplan-Syntax). Die Zelle selbst
ist Luft. Im Zustand ist das alte Echo eine Statue (`statues`) mit der Marke
`(Zelle, "A")` in `used`, als Objektart `"A"`. So bleibt das Zustandstupel gleich
lang, und Räume ohne altes Echo haben denselben Schlüssel wie vorher (Welt 1 bis 4
rechnen unverändert). Die Marke wandert mit, wo immer ein Objekt bewegt wird
(`_remove_obj` nimmt sie mit, `_place_obj("A")` setzt sie neu). Alte Echos fallen beim
Start wie alles andere, bis sie liegen.

### T5.2 Altes Echo: was „wie ein trockenes Echo“ heißt
Überall, wo die Regeln „Tinte“ oder „trockene Tinte“ sagen, zählt das alte Echo mit:
fest, Stufe, Dach, trägt, Sichtlinie, Strich-Hindernis, Froschflug, Platte, Tür,
Faltboden unter eigener Platte, Waage, Weichpapier, dünnes Papier, Haken, Kaffeefleck
und Pinselpunkt (es klebt), Koi- und Schiffsfracht, Förderband, Magnet (zieht und
zerreißt), Fresser, Presse/Siegel, Schere, Radierer, Dornen, Sperrzone (löst trockene
Tinte auf), Dunkel (frisst es und wird einen Schritt aufgehalten), Glut (es löscht sie
und ist weg), Wasser und Sand (es füllt sie wie jedes Echo und ist weg). Begründung:
Der Auftrag sagt „verhält sich wie ein trockenes Echo“; jede Ausnahme wäre eine neue
Regel, die der Spieler nicht sieht.

Vier Ausnahmen, alle aus dem Auftrag oder seiner Begründung („schon lange trocken,
seine Zeit ist vorbei“):
1. **Nicht zurückholen:** `can_suck` falsch, `apply_suck` tut nichts.
2. **Keine Tinte:** `spent` ändert sich nie durch ein altes Echo, auch nicht, wenn es
   vergeht (es gibt nichts zurück, es kostet nichts).
3. **Nie nass:** In `wet: on` liegt es trocken da (geworfene Echos sind nass, das alte
   nicht), die Laterne ändert nichts. Im Regen wird es nicht nass, hat keinen Zähler und
   verläuft nie. Sonst hätte ein altes Echo im Regen beim Verlaufen Tinte „zurückgegeben“,
   die nie ausgegeben war, oder wäre spurlos verschwunden: beides widerspricht „bleibt“.
   Dach ist es trotzdem (fest).
4. **Kein Strich:** Auf einem Pinselpunkt klebt es, zieht aber nie einen Strich (Auftrag).
   Der Punkt ist damit besetzt (kein Wurf darauf).

Inky schiebt ein altes Echo nie (trockene Echos sind nicht schiebbar). „Geschoben bleibt
es altes Echo“ gilt deshalb für Förderband und Magnet; Koi, Schiff, Frosch und Fallen
ebenso.

### T5.3 Altes Echo: der Tipp
Ein Tipp darauf ist kein Zug: kein Takt, kein Undo-Schritt, der Zustand bleibt gleich.
Schnittstelle für Darstellung und Eingabe: `PuzzleRules.is_old_echo(data, state, zelle)`
und `PuzzleRules.old_echo_reject(data, state, zelle)` (gibt `[{"t": "reject", "at": zelle}]`
oder `[]`, ändert nichts). Die Regelschicht selbst ruft das nicht auf; wann die Eingabe es
fragt (Tipp, Sauggeste), entscheidet die Darstellung. Hinweis: Heute heißt ein Tipp auf
eine Statue „hinaufsteigen“. Wird der Tipp auf ein altes Echo zum Kopfschütteln, steigt
man per Tipp nicht mehr hinauf (nur per Schritt oder Tipp auf die Zelle darüber).

### T5.4 `free: true`
Kopfzeile `free: true` (`free` allein im Bauplan heißt dasselbe, `free: false` heißt
nein). Einzige Regel: Inky wirft im offenen Blatt sein letztes Stück nicht (wie im
Abschlussraum `end: dark`): „Nichts kann töten“ (Auftrag 2.2) gilt damit auch für das
letzte Stück. `check_rooms` prüft F1 bis F6 (LEGEND, „Der letzte Raum“). Auslegungen:
- **Strichbild:** Menge der Striche beim Sieg, je Strich (Startzelle, Richtung, Länge,
  Art). Startzelle ist die erste Strichzelle neben dem Pinselpunkt; ein Strich der Länge 0
  ist kein Strich. Zwei Striche verschiedener Länge vom selben Punkt sind verschiedene
  Bilder.
- **Lösungen:** alle Siege über `E` bei der Tinte des Raums, nicht nur die kürzesten
  (der Spieler „malt, was er will“). `solver.stroke_images` sucht den ganzen
  Zustandsraum ab (Vorgabe höchstens 200 000 Zustände, in `check_rooms` 300 000) und
  meldet einen Abbruch klar; bei Abbruch ist F2 nicht bewiesen und ein Befund.
- **Tödlich:** keine tödliche Zelle und zusätzlich kein erreichbarer tödlicher Zug (auch
  kein Sturz aus einem offenen Rand).
- **ink:** mehr Tinte als nötig heißt `ink > par`; die Regel `ink` in {par, par+1} gilt
  für diesen Raum nicht (auch nicht in `verify_all`).
- **Gewicht:** Der Raum fehlt in `challenge.json`-Auswertungen (Zusammenfassung,
  Zielwerte), im Gewicht des Levels (W6, W6d, A1, A2) und in A3 (Median, schwerster
  Raum, slack 0). A4 (Lampe im Finale) gilt nicht für ihn. „Tropfen in Raum 4“ und
  „jede Mechanik der Welt im Finale“ zählen weiter alle fünf Räume. Zu groß zum Messen
  ist in `check_challenge` für ihn kein Fehler.
- **F6** verlangt nicht, dass w05_12_05 schon `free` trägt (sonst wäre der Stand vor den
  Raum-Bauern rot); es verbietet `free` überall sonst.

### T5.5 Regen im Bonus von Welt 5
Nichts an Regen, Wolke oder Dunkel ist an Welt 4 gebunden, weder im Solver noch im Spiel
noch in `check_rooms` (D1: Regen hat seine Todes-Animation; L6: `skin 4` ist in Welt 5
erlaubt; G5: `regen` ist aus Welt 4 bekannt). Keine Lockerung nötig. Geprüft mit einem
Raum aus `rain: 3`, `skin: 4`, `fold: inverse`, Pinselpunkt, Koi und altem Echo
(Regelfälle, Paritätsraum `par_bonus_rain`, Szene in `new_rules_test.gd`).

## Lauf T5, Werkzeug: das alte Echo als Mechanik

- **T5.6** `rooms_lib.MECHANIC_OF` kennt `A` jetzt als Mechanik `altes_echo` (Karte `altes_echo`), damit G2, T3 und W5 es sehen. `CACHE_VERSION` 26.
- **T5.7** G2-Ausnahme `G2_REQUIRES["altes_echo"]` = schon bekannte Träger (Block, Pfütze, Tür, Platte, Faltboden, Koi, Pinselpunkte). Grund: Drei Prüfer-Befunde in T5 (L2 erster Lehrraum, L10 zweiter Anlauf, L12 Raum 3) zeigen, dass ein altes Echo, das nichts trägt oder bewegt, genau wie eine Wand rechnet (A und sein Halt → `#` ergibt Zug für Zug dieselbe Lösung). Ein isolierter Lehrraum könnte das alte Echo also nur als Kulisse zeigen. Dieselbe Begründung wie bei der Lampe (`nass`).

## Lauf T5, Teil 4: Darstellung von Welt 5 „Pinsel“ und das Ende
Keine Regel und kein Raum geändert; Welt 1 bis 4 unberührt. Auslegungen:

### Altes Echo
- **Tipp und Sauggeste:** Beides ist ein Nein: Kopfschütteln (drei Blickwechsel, nicht bei
  „Bewegung reduzieren“), Ton `reject` (die Datei gab es schon), Meldung „Dieses Echo
  bleibt“. Kein Zug, kein Takt, kein Undo-Schritt. Auf eine trockene Statue heißt ein Tipp
  „hinaufsteigen“; beim alten Echo nicht: Man steigt per Schritt oder per Tipp auf die
  Zelle darüber.
- **Kein roter Fleck:** Das vorhandene `flash_reject` im Board ist rot. Rot heißt nur
  tödlich, darum wird es für das alte Echo nicht benutzt (und sollte generell weichen).
- **Standhöhe:** Inky steht auf der Oberkante der Kapuze (Zeile 41 von 144).
- **Skin:** Das alte Echo folgt dem Skin nicht (Streifen `altes_echo`, ohne Material).

### Bild aus den Strichen
- Gespeichert werden die Striche beim Sieg nur für Räume `w05_*`, mit `PuzzleRules.strokes`.
  Nochmal spielen ersetzt die Striche des Raums (auch durch weniger). Der Tropfen bleibt,
  wenn er einmal eingesammelt wurde.
- Spielstand-Version 5; Version 4 bekommt ein leeres Bild (`migrate_v4`, Test in
  `migrate_test`).
- Levelauswahl: Blatt 1290 x 3700, Start unten. Die Striche stehen maßstäblich und mittig
  im Feld, mit dem Seitenverhältnis des Raums, ohne Rahmen und Wände. Knotenplätze werden
  aus den Raumrechtecken gesucht (Gitter, Schritt 24), nicht aus den Strichen; so ist der
  Platz von Anfang an fest und verdeckt keinen Strich.
- Das Bild am Ende zeigt dieselben Striche aus dem Spielstand.

### Helligkeit und Gefühl
- Elf Stufen als `modulate` der Wandtextur (1,4 bis 7,0), Level 1 bis 12 = Stufe 0 bis 11.
  Die Faktoren gleichen den Violettstich der Textur aus, damit die hellen Stufen grau sind.
  Bonuslevel = dunkelste Stufe, offenes Blatt (`free`) = hellste.
- Wurf 15 % langsamer, Landung weich (halbes Einsinken, kein Zurückfedern).
- Tod: `tod_tusche`, Neustart: `tod_tusche` rückwärts (Speed 2), eingefärbt über das
  Skin-Material wie die Tode aus Welt 4. Bei „Bewegung reduzieren“ nur das letzte Bild.
- Tropfen in Welt 5: `traene` (Schleife), im Flug zu Inky ebenfalls.

### Ende
- Nach dem letzten Raum von Welt 5 kein `level_clear`, sondern `EndScroll`: das fertige
  Bild fährt in 32 s von unten nach oben (die Landschaft steigt von 25 % auf 100 %), der
  Abspann aus `credits.txt` rollt darüber, danach blendet das Bild zum leeren Blatt über
  („darunter“ gelesen als zeitlich danach) mit `erster_strich` einmal gespielt, dann die
  Weltübersicht. Tipp schaltet nach 1,2 s weiter. Die Musik läuft weiter.
- Bei „Bewegung reduzieren“ stehen drei feste Ausschnitte, der Strich ist sofort fertig.
- Der alte Weg (Bildfolge `finale` und `_show_credits` in der Karte) bleibt im Code, weil
  vier Tests ihn prüfen, ist im Spiel aber nicht mehr erreichbar.
- `credits.txt` kommt als `data/credits.txt` in den Export-Filter beider Vorlagen.

### Plätze und Slots
- `brush_end` und `credits` sind stumm angelegt (`SOUND_SLOTS.md`).
- `story.json`: `scraps.5_pinsel` (6 leere Plätze), `order.5_pinsel`, `sequences.finale_pinsel`
  (leer). Kikis Texte unangetastet.
- Kartenbilder `altes_echo.png` und `offenes_blatt.png` sind aus Testräumen
  (`tools/dev/fixtures_t5/`) aufgenommen. Das offene Blatt hat noch keinen echten Raum:
  nach dem Zusammenführen der Räume mit `t5_shot.gd karten` neu aufnehmen.

## Lauf T6, Strang Bilder

Teile A1, A3, B2, B3, B5 (Welten 1, 2, 4 der Levelauswahl). Test: `tools/dev/bilder_view_test.gd`,
Bilder: `tools/dev/t6_bilder_shot.gd`, Ablage `docs/screenshots/t6/`.

### A1 Halbe Zeichnungen
- Eigene Ebene im `LevelBackdrop`, über den Papier-Ebenen, unter dem Spielfeld.
  Stufe 1 für Level 1-3 und Bonus, 2 für 4-6, 3 für 7-9, 4 für 10-12.
  Im letzten Raum von Level 12 ist sie aus (leere Seite).

### A3 Blässe
- Welt 1 blasst bis 0,4, alle anderen Welten bis 0,85 (`PuzzleLevel.pallor_floor`).

### B2 Merkmale
- Das Auge wurde aus den Pixeln jeder Animation gemessen (`tools/dev/make_inky_eye.py`
  -> `data/inky_eye.json`), Fall, Aufschlag und verborgene Bilder von Hand.
- **Lage der Träne (eigene Auslegung):** Die Träne folgt dem Auge. Ihre Spitze sitzt
  unmittelbar unter dem unteren Augenrand, in jedem Bild jeder Animation und in beiden
  Blickrichtungen. Wo das Auge nicht zu sehen ist (`land` Bild 1, `death` 5-8), ist
  die Träne weg. Belegt mit Bildern jeder Animation.
- Merkmale folgen der Skin-Farbe, nur Träne und Klebestreifen nicht.
- Welt 2: angekohltes unteres Drittel (Shader) und `w2_spritzer` bei jedem Schritt.
  Welt 3: Klebestreifen Bild 0 ab Level 1, Bild 1 ab Level 7. Welt 4: Träne, nasser
  Umhang (Shader), `w4_tropfen` alle 1-2 s. Welt 5: Träne, weicher Rand 1,5 px.
- Die Träne erscheint ab der Bildfolge am Ende von Welt 3 und dann in jedem Menü
  (Weltkarte, Skin-Auswahl, Levelauswahl). Im Skin-Vorschaubild sitzt sie nach
  `data/inky_eye_preview.json`.
- Bei „Bewegung reduzieren“: kein Spritzer, kein Tropfen, Träne steht auf Bild 1.

### B3 Tod
- Welt 1: Verblassen im Code, 0,35 s, leicht größer. Welt 3: neues `tod_knitter`
  (8 Bilder, eingefärbt wie die anderen Tode). Jeder Tod unter 0,4 s, danach sofort der
  neue Raum. Zug zurück bleibt. Kein Todeszähler und kein Vorwurf (gesucht, nichts da).

### B5 Levelauswahl-Bilder
- Heft (W1), Rolle (W2), Blatt (W4) je 00 bis 13; die Zahl ist die Zahl der geschafften
  Level der Welt samt Bonus. Welt 3 bleibt bei den Kranichen, Welt 5 gehört Strang C.
- **Platz (eigene Auslegung):** Das Bild steht fest am Schirm unter der Kopfzeile
  (Breite 540 px, mittig), hinter Pfad und Knoten, nimmt keine Tipps an. Die Knoten
  laufen darüber, kein Knoten wird bedeckt. Beim Wechsel blendet es kurz über, mit
  „Bewegung reduzieren“ sofort.

## Lauf T6, Teil C: das Bild von Welt 5, neu
Keine Regel (`solver.py`, `puzzle_rules.gd`) und kein Raum geändert. Auslegungen:

### Erfassung (C1)
- `PictureTrace` (neu, `game/scripts/puzzle/picture_trace.gd`) liest nur Zustände und
  Ereignisse der Regeln. `puzzle_level.gd` füttert es an den Stellen, an denen die
  Aktionen angewendet werden (`act_walk`, `_run_events`), mehr nicht.
- **Weg:** Position nach jeder Aktion plus Startzelle. Ein Tipp, der mehrere Schritte
  geht, zählt Schritt für Schritt (wie die Lösungen). Gegen `striche_w05.json` ist der
  Weg in allen 41 Räumen Punkt für Punkt gleich.
- **Undo, Neustart, Tod:** Undo schneidet das Protokoll auf die Länge zurück, die beim
  Anlegen des Undo-Schritts galt (Marke am Zustands-Snapshot). Neustart und Tod legen
  einen „reset“-Eintrag an; beim Sieg zählt alles ab dem letzten. Ein verworfener
  Versuch landet also nicht im Bild, auch wenn man ihn danach per Undo zurückholt.
- **Echos:** Zelle jedes Echos (trocken und nass), das nach einer Aktion neu irgendwo
  liegt (Differenz der Zustände vor/nach der Aktion), dazu die Zellen der Ereignisse
  `statue` und `fill` (ein Echo, das eine Grube füllt, kam dort zur Ruhe und ist weg),
  dazu die Echos, die beim Raumbeginn schon liegen (alte Echos). Einmal je Zelle,
  `bleibt` = beim Sieg liegt dort ein Echo. Sortiert nach Spalte, dann Zeile.
  Abweichung von den Testdaten der Regie: Sie führen auch die Zellen geschobener
  Blöcke und lassen nasse Echos aus; wir lassen Blöcke weg (kein Echo) und zählen nasse
  mit. Jedes bleibende Echo der Testdaten liegt auch bei uns (Test).
- **Striche:** jedes Ereignis `stroke` (Pinselpunkt + Zellen), gleiche Striche einmal;
  `bleibt` = der Strich liegt beim Sieg noch so. Gegen die Testdaten gleich.
- **Träne:** Zelle des Tropfens, wenn `state.drop`. Sie bleibt, wenn sie einmal
  eingesammelt war (wie in T5; wie der Stern): nochmal spielen ohne Tropfen löscht sie
  nicht. Alles andere eines Raums wird beim Nochmalspielen ersetzt.
- **Spielstand 6:** `picture[raum] = {weg, echos, striche, tropfen}`, Felder und
  Form wie `striche_w05.json`. Umstellung v5 nach v6 (`migrate_v5`): Striche werden
  bleibende Striche (Pinselpunkt = Zelle vor dem Start, dazu alle Zellen), der
  eingesammelte Tropfen wird die Zelle des Tropfens im Raum, Weg und Echos leer.
  Die Datei, die Strang 3 mit „gesehen“ ergänzt, hat keinen Versionssprung.

### Lage (C2)
- `data/picture_layout.json` ist `bild_v2_lage.json` unverändert (1290 x 7098); die
  Vorlage (`vorlage.png`) wird auf diese Höhe gestreckt, mit 25 %. `picture_fields.json`
  ist weg.
- **Knoten:** je Level am linken oder rechten Rand eines seiner Bänder (Level 12 hat
  drei). Bänder = Räume mit fast gleicher Unterkante. Gesucht wird in einem Streifen am
  Bandrand (Mittelpunkt von ganz links bis 1,5 Knotenbreiten ins Band, entsprechend
  rechts) die Stelle, die am wenigsten von dem verdeckt, was dort gemalt werden kann
  (Zellen der Raumdateien ohne Wand, mit 0,2 Zellen Rand), ohne anderen Knoten und im
  Blatt. Aus den Raumdaten, nicht aus dem Spielstand: Die Knoten bleiben, wo sie sind.
  Der Mittelpunkt bleibt mindestens 62 Schirmpixel vom Rand (Safe-Area-Test verlangt
  60). Ergebnis (Fläche des Knotens samt Sternen, die belegbar ist): 0 % bei zehn
  Leveln, 0,6 % Level 2, 8,2 % Level 3, 14,6 % Level 4 (die Bänder dort lassen am
  Rand keinen freieren Platz); Test mit Grenze 15 %. Mit dem durchgespielten Bild
  verdeckt kein Knoten einen Strich (Bilder `bild_fertig_levelauswahl_*`).

### Stil (C3)
- `PictureBrush` baut `bild_v2.py` Funktion für Funktion nach: Chaikin 3x, Weg aus drei
  Borsten (Breite 0,16 Zelle, in der Mitte am dicksten, Gruppe mit Deckkraft 0,5),
  Echo-Tupfen mit Hof (Radius 0,34 / 0,26 Zellen, Deckkraft 0,9 / 0,28), Striche
  aus fünf Borsten (Breite 0,42 / 0,38, Deckkraft 0,95 / 0,18), Tropfenlicht Radius
  1,4 Zellen. Keine Wände, keine Rahmen.
- cairos Gruppen (`push_group`) sind drei SubViewports je Ausschnitt (Weg, weggewischte
  Striche, bleibende Striche), jede mit ihrer Deckkraft aufgelegt. Unterschied zu cairo: Zwei
  verschiedene Striche derselben Ebene, die sich kreuzen, decken sich nicht, sondern
  verschmelzen. Runde Enden sind gefüllte Formen (`Geometry2D.offset_polyline`), damit
  Körper und Kappe sich nicht doppeln; AA über MSAA 4x im SubViewport.
- **Zufall:** `hash(Raumkennung|Ebene)` als Startwert; Python-Zufall lässt sich in Godot
  nicht nachbauen, die Tupfen (Umriss, Spritzer) sehen deshalb anders aus als im Beispiel,
  die Form ist gleich.
- **Einmal rechnen:** `PictureBake` rechnet das Blatt in 7 Streifen zu je 1024 Einheiten
  (1290 x 1024, mit Mipmaps) und hält sie als Texturen; `PictureSheet` zeichnet nur noch
  diese. Neu gerechnet wird, wenn sich die Prüfsumme der Einträge ändert (beim Öffnen
  der Levelauswahl oder des Endes), sonst bleibt die Textur im Speicher. Die Rechnung
  dauert einige Bilder; bis sie fertig ist, steht das Blatt mit der Vorlage da. Ohne
  Fenster (headless) wird nicht gerechnet (kein Renderer).
- Das Ende (`EndScroll`) nimmt dasselbe Blatt (7098 hoch statt 3700, Fahrtzeit
  unverändert 32 s).

## Lauf T6, Strang Szenen

### Geschichte (B6)
- Neue Blöcke in `story.json`: `fetzen` (6 je Welt, Platzhalter „[Fetzen w.n]“, Liste
  `level` = 1, 3, 5, 7, 9, 12) und `bildfolgen` (nur Bildzahl: intro 4, welt1 3, welt2 2,
  welt3 2, welt4 4, finale 5). Die alten Blöcke `scraps`, `order`, `sequences` (mit Kikis
  Texten, dazu die Agenten-Plätze `4`, `2_wut`, `3_verhandeln`, `5_pinsel`, `welt2_wut`,
  `welt3_verhandeln`, `finale_pinsel`) stehen unverändert in der Datei, werden aber nicht
  mehr gelesen. Kiki entscheidet, was davon in die neuen Plätze wandert.
- Ein Fetzen hängt weiter am Tropfen-Stern seines Levels („Ende Level n“ = mit dem Fund
  des Tropfens im Level n).
- Bildfolgen zeigen keinen Text. Bilder kommen aus `textures/geschichte/<folge>/NN.png`
  (900×1560, eins pro Bildschirm, Tipp blättert). Fehlt eins: leeres Blatt im selben
  Seitenverhältnis mit seiner Nummer.
- `welt4` spielt nach dem Abschluss von Welt 4 auf der Karte wie die anderen. `finale`
  spielt nach dem letzten Raum von Welt 5 vor `EndScroll` (einmal je Spielstand).

### Stumme Szenen (B7)
- Eine Datei je Szene in `game/data/szenen/<id>.json`, abgespielt von `SilentScene`
  (`scripts/puzzle/silent_scene.gd`). Schritte: `schaut`, `bewegt`, `objekt`, `pause`;
  Dauer = Summe (≤ 3 s, im Test geprüft). Tipp oder Taste überspringt.
- Gesehen-Liste im Spielstand unter `scenes` (Standard leer), ohne Versionssprung:
  ein alter Stand ohne Schlüssel lädt mit leerer Liste.
- Die Szene ändert nie den Rätselzustand. Ereignis-Szenen kommen erst nach der Aktion
  (vor dem Raumwechsel), nie wenn Inky in der Aktion stirbt. Gebunden an die Raumkennung,
  nicht an den Inhalt (w01_12_05 wird parallel neu gebaut).
- Im Headless-Lauf sind Szenen aus (`SilentScene.enabled`), damit Durchspiel-Tests nicht
  warten; `szenen_view_test.gd` schaltet sie ein.
- Verschoben: `w3_frosch_muede` von Level 8 (dort kein Frosch) nach w03_07_03 (erster
  müder Frosch). `w1_fresser` hängt an „erster Raum von Welt 1 mit `k`“; heute hat kein
  Raum einen Fresser, die Szene wartet.
- Auslegungen: Frosch „hüpft“ in w03_05_01 nur sichtbar (kein Zug); der Kiesel in
  w02_01_01 und die Wolke in w04_01_01 gehören nur der Szene und verschwinden danach.
- Bei „Bewegung reduzieren“ entfallen Hüpfer und Schritte, Dinge erscheinen ohne Weg.

### Stille (B8)
- Eine Funktion `Music.silence(on)`: blendet in 0,5 s auf stumm, `false` blendet zurück.
  Wo es still ist, bestimmt `SilenceSpots` aus dem Zustand (nach jedem Zug), daher nimmt
  Zug zurück oder Neustart die Stille mit:
  - Welt 1: letzter Raum des Abschlusses, bis er geschafft ist.
  - Welt 2: letzter Raum, sobald Boden weggebrannt ist, bis zum Ausgang.
  - Welt 3: sobald der Frosch abgetaucht ist, und in allen späteren Räumen des Abschlusses.
  - Welt 4: der Raum mit dem Dunkel (wie bisher zusätzlich `SoundBank.hush`).
  - Welt 5: letzter Raum, bis der erste Strich liegt.
  Beim Verlassen des Levels kommt die Musik immer zurück.

### Karten und Tintenfresser (B9)
- 27 Erklärkarten auf einen sachlichen Satz mit höchstens 12 Wörtern gekürzt (Liste
  alt→neu im Bericht). Tipps unverändert.
- Der Tintenfresser trägt in allen Welten `eater_dark.gdshader`: Farbe #100e18, Rand
  franst in Schwaden aus wie `dunkel_rand`, die Augen bleiben hell. Bei „Bewegung
  reduzieren“ stehen die Schwaden still.
- Neuer stummer Ton-Slot `kick` (Kiesel in w2_stein).

## Lauf Playtest: Test-Modus und Notiz-Knopf (darstellung)

Zwei Werkzeuge für Kikis Spieltest, beide nur im Debug-Build. Keine Änderung an Regeln,
Räumen oder Grafik.

### Test-Modus: eigener Spielstand, eine Stelle für „Debug“
- `TestMode.available()` (`game/scripts/universally/test_mode.gd`) ist die einzige Stelle,
  die fragt, ob es ein Debug-Build ist (`OS.is_debug_build()`); Tests überschreiben sie mit
  `TestMode.build_override` (0 = Release, 1 = Debug). `GameState.test_active()` ist
  „Test-Modus an UND `available()`“; nur das fragen `LevelCatalog` und die Karte.
- Der Merker liegt in `user://test_mode.flag`, nicht in `progress.save`. Ein
  Release-Build liest ihn nie (`GameState._ready` prüft `available()` zuerst), auch wenn er
  liegen geblieben ist; `set_test_mode(true)` wird dort abgelehnt.
- Testspielstand `user://progress_test.save`, gleiches Format. Der Test-Modus setzt
  `save_path` auf ihn; `_save()` verweigert zusätzlich das Schreiben von `progress.save`,
  solange der Test-Modus läuft. Das Umschalten lädt mit `_load(false)`: Eine Umstellung
  eines alten Stands wird dabei nicht zurückgeschrieben, `progress.save` wird nur gelesen.
- Beim ersten Einschalten (Testdatei fehlt) übernimmt sie die Einstellungen Vibration,
  Lautstärke, Musiklautstärke, Bewegung reduzieren; nicht Skin, nicht Fortschritt. Danach
  bleibt sie, wie sie war (Ausschalten und Wiedereinschalten löscht nichts).
- Frei sind alle Welten mit Leveln und alle 65 Level samt Bonuslevel
  (`world_unlocked`, `is_unlocked`). `has_secret` bleibt unverfälscht: Die Karte fragt für
  den Bonusknoten `LevelCatalog.bonus_shown(world)` (Test-Modus oder gefunden). Der Hinweis
  an der Risskante und die Zählung im Abspann bleiben beim echten Fund; ein neu gefundener
  geheimer Ausgang läuft im Test-Modus normal ab (Abzweig zeichnet sich neu).
- Skins, Sterne und Räume innerhalb eines Levels bleiben, wie sie sind (Sterne zählt der
  Testspielstand für sich; Skins hängen an seinen Sternen).
- Nach dem Umschalten stellt die Einstellungsseite Regler, Knöpfe, Sternzahl und den
  Löschen-Knopf auf den geladenen Stand (`_refresh_all`); der Musikbus folgt dem Signal
  `GameState.changed`. `WorldMap.reset_after_switch()` leert `pending_result` und
  `open_overview`.
- `GameState` kennt `WorldMap` nicht und `TestMode` kennt `GameState` nicht: Der Autoload
  lädt `TestMode` beim Start; ein Verweis zurück wäre ein Zirkel („Failed to compile
  depended scripts“). Deshalb liegt `switch` nicht in `TestMode`.
- Der Schalter „Testmodus: an/aus“ steht in den Einstellungen unter „Fortschritt löschen“;
  die Seite hat dafür etwas engere Abstände (Zurück bleibt im sicheren Bereich bei 16:9).
  Einen Hinweistext darunter gibt es nicht (16:9 hätte nicht gereicht).
- Kein Zeichen auf Karte oder Titel, dass der Test-Modus an ist (nicht beauftragt); der
  Eintrag der Notizdatei trägt „Test-Modus: ja/nein“.

### Notiz-Knopf: was „Zug-Stand“ heißt (Auslegung)
Der Auftrag sagt nur „zug-stand“. Ausgelegt als:

> Zahl der Züge seit Raumbeginn, die Zugfolge in der Schreibweise des Solvers
> (`R L U D T3,4 S3,4`, Zellen als x,y, wie `solution` in challenge.json), benutzte und
> volle Tinte, Inkys Zelle (x,y) und tot/lebend (bei gewonnenem Raum „lebend, Raum
> geschafft“).

- Ein „Zug“ ist eine Regelaktion (ein Schritt, ein Klettern, ein Wurf, ein Saugen); ein
  Tipp auf ein fernes Feld sind so viele Züge wie Schritte. Das passt zur Folge, die der
  Solver ausgibt.
- Die Folge ist eine reine Mitschrift in `PuzzleLevelScene._moves` (Regeln nur gelesen).
  Jeder Undo-Schnappschuss trägt die Folge seines Zustands (Meta `mv`): Undo stellt sie
  zurück, Neustart und Tod leeren sie, ein Undo danach bringt sie wieder. Mitten in einer
  Animation steht, was die Regeln schon angewendet haben (der Zustand ändert sich vor
  der Animation); ein Undo mitten im Weg nimmt den ganzen Tipp zurück, ein abgelehnter
  Zug (Wand) zählt nicht. Der Raumwechsel beginnt eine neue Folge.
- Der Eintrag hält den Stand fest, wie er beim Antippen von „Notiz“ war (Uhrzeit auch);
  läuft danach noch ein vorgemerkter Zug, steht er nicht darin.
- Probe: `PlaytestNotes.replay(data, folge)` spielt die Folge mit `PuzzleRules` vom
  Anfang nach; der Test vergleicht `state.key()` nach jeder Art von Aktion, nach Undo,
  Neustart, Tod und mitten im Weg. Außerdem spielen alle 208 Lösungen aus `solutions.json`
  über die Notiz-Schreibweise durch.
- Datei `user://playtest_notizen.txt` (auf Android `files/`), UTF-8, nur anhängen. Schlägt
  das Schreiben fehl, steht eine Meldung im Feld, der Text bleibt, und der Eintrag liegt
  in der Zwischenablage.
- „Build“ ist `application/config/version` (neu in project.godot: `0.1.0`, wie der
  Exportname) plus debug/release, Godot-Version und Betriebssystem. Die Version zählt
  niemand hoch; sie unterscheidet zwei APKs nicht. Das ist offen.

### Notizfeld und Teilen
- Das Notizfeld füllt den Bildschirm (fängt jede Eingabe ab, auch Tasten; `LevelInput`
  ignoriert sie solange), die Karte liegt im sicheren Bereich und über der Tastatur:
  nutzbarer Bereich = sicherer Bereich minus `virtual_keyboard_get_height()` (umgerechnet
  in Bühnen-Einheiten); mit Tastatur entfällt die Kurzfassung. Das Feld öffnet die
  Tastatur beim Fokus ausdrücklich (`virtual_keyboard_show`), und zwar über
  `OS.has_feature("mobile")`, nicht über `has_feature(FEATURE_VIRTUAL_KEYBOARD)`.
- Teilen auf Android: ACTION_SEND, `text/plain`, content-URI über
  `androidx.core.content.FileProvider` (Authority `dev.kiki.inkarus.fileprovider`),
  FLAG_GRANT_READ_URI_PERMISSION, `Intent.createChooser`, alles über `JavaClassWrapper`.
  Scheitert die URI, geht der Inhalt als EXTRA_TEXT; scheitert auch das, in die
  Zwischenablage. Am PC: Ordner zeigen, sonst Zwischenablage. „Teilen“ speichert vorher
  nur Text, der noch nicht gespeichert ist.

## Lauf R1, Regeln

Auftrag: `build/r1/auftrag/Inkarus_Lauf_R1/AUFTRAG_LAUF_R1.md`, Punkte A9, A10, A16, B5.
`CACHE_VERSION` 27. Wortlaut der Regeln in `game/levels/LEGEND.md`.

### A9: Der Brocken rollt nur auf Boden
- Boden ist, was einen Brocken schon immer trug (`drop_object`): alles Feste, Inkys Kopf,
  der Faltboden unter der eigenen Platte. Wasser und Sand sind kein Boden.
- Auch die Zelle, in die der Stoß ihn schiebt, und die Zelle der eben zerschlagenen rissigen
  Wand brauchen Boden. Ohne Boden fällt er dort senkrecht und bleibt unten liegen.
- Weichpapier reißt unter ihm, er fällt hinein und bleibt liegen. Ein Riss versetzt ihn;
  hat er am anderen Ende Boden, rollt er weiter.
- Je Stoß zerschlägt er weiter höchstens eine rissige Wand, rollend oder fallend.

### A10: Wind ohne Vorschau
- Vorher hing die Gültigkeit am verschobenen Ziel: Ein Wurf über Inky war gültig, weil der
  Wind vorbeitrug, und eine freie Zelle daneben ungültig. Daran war die Drift abzulesen.
- Jetzt gilt ein Wurf genau dann, wenn er ohne Wind gälte (`throw_preview`); wohin das Echo
  fällt, sagt `throw_outcome`. Würde der Wind es in einen Ausgang oder auf Inky tragen,
  weht er nicht, und es fällt gerade: derselbe Fall wie bisher schon bei einer Nachbarzelle,
  die nicht frei ist.
- Rahmen, Ring, Linie, Verlust- und Regenanzeige rechnen ohne Wind (`EmberArt.throw_preview`,
  `RainArt.throw_wet`). Auch ein Verlust durch den Wind steht nicht in der Vorschau.
- Alle aktiven Windräume behalten ihre Lösung als Folge von Zuständen; nur das Ziel einzelner
  Würfe liegt anders.

### A16: Holen in Säulen von Koi und Schiff
- Nachgestellt in w05_06_02: links, rechts, Wurf (1,3), rechts, rechts. Inky steht in (4,4) auf
  dem Koi, das Echo in (1,4). Ziehen vom Echo auf den gezeichneten Inky wurde abgelehnt.
- Die Regel (`can_suck`) war richtig und bleibt. Auf dem Koi ist Inky 44 px tiefer gezeichnet
  als seine Zelle, seine Bildmitte liegt in der Zelle des Koi; die Eingabe fragte nach der
  Rasterzelle. Zweite Ursache: Eine Geste während der Fahrt wurde erst danach gegen das
  Raster gedeutet.
- Jetzt gilt die Figur, die unter dem Finger zu sehen ist (`figure_at`, `cell_under`),
  beim Aufsetzen und beim Loslassen. Die Zelle über dem Bild gilt weiter.

### B5: Waage
- Der alte Stand in allen aktiven Räumen: In keinem erreichbaren Zustand steckt etwas in einer
  Schale, und Gleichstand gab es nie mit Last. Daraus die Regel: Die Last liegt immer auf ihrer
  Schale und fährt mit, hinab und hinauf.
- Gewicht ist die lückenlose Säule auf der Schale, jedes Stück eins (Inky, trocken, nass, alt,
  Block, Brocken). Was sich selbst hält (Leiter, Kaffeefleck, Pinselpunkt, Haken, Brocken in der
  Wand), wiegt nicht: Sonst pendelte die Schale unter Inky an der Leiter.
- Gleichstand: beide in Ruhe. Stehen also links ein Echo und rechts Inky, gibt es keine
  gehobene Schale mehr.
- Niemand wird zerdrückt: Fehlt der Platz, bleiben beide Schalen stehen.
- Solange etwas fällt, stehen die Schalen still (`W.pans`, `PuzzleState.pans`). Vorher verlor ein
  fallendes Ding sein Gewicht und konnte durch die Schale fallen.

### Räume
- 35 von 286 Räumen rechnen anders, davon 21 aktive. Nachzubauen: w02_02_01, w02_05_01,
  w02_05_03, w02_08_03, w02_10_02, w02_12_02, w02_13_03, w04_12_04. Die übrigen 13 behalten
  ihre Lösung. Welt 1 und alle Räume mit Koi sind unverändert.
- Geparkte Welt `wueste_t2`: vier Räume sind unlösbar (w02_12_01, w02_12_05, w02_13_01,
  w02_13_02). Sie wurden danach mit möglichst kleinen Änderungen wieder lösbar gemacht
  (Vermerk `geaendert` im Bauplan und im Manifest).

## Lauf R1, Prüfungen und feste Bauregeln

### Feste Bauregeln (B8, Entscheidung der Regie)
- Nie zwei rissige Wände hintereinander.
- Der müde Frosch (`frog_uses`) steht nie mit Ketten (Frosch wirft auf Frosch) in einem Raum.
- Der Tipp zum Ausgang (`ausgang_luft`) steht nur dort, wo er gebraucht wird.

### Räume ohne Spielraum (B7)
„Spielraum 0“ heißt: Schon unter den ersten Zügen ist einer, nach dem der Raum nicht mehr
lösbar ist. Genau das verlangt die Regie von jedem Rätselraum, eine echte Falle mit
knapper Tinte. Die alte Grenze „höchstens 5 je Welt“ stammt aus der Zeit, als Räume auf
die Schwierigkeitsformel gebaut wurden, und gilt nicht mehr: Vor diesem Lauf lagen die
Welten bei 19, 30, 35, 33 und 30 von 41. Es gilt:
- Je Welt keine Grenze.
- Im letzten Level von Welt 5 höchstens zwei Räume (A3, Fehler). Das offene Blatt zählt nicht.
- Lehrräume sollen Spielraum haben, wo die Idee es zulässt. Das prüft der raum-pruefer,
  kein Skript.
- Dafür sagt das Spiel, wenn kein Zug mehr geht (Hinweis auf Neustart).

### Prüfungen
- **R4 in Welt 1, Level 1 (A2):** Nur Raum 1 und 3 dürfen ohne Echo lösbar sein.
- **A1 in Welt 3 (B8):** Gewicht ist das Mittel der zwei schwersten Räume des Levels, für
  alle Level der Welt gleich. Lehrräume zählen wie sonst nicht.
- **B6, altes Echo:** Ersetzt man alle `A` eines Raums durch `#`, muss sich die Zugfolge
  der Lösung ändern oder der Raum unlösbar werden. Geprüft wird an der gezeichneten
  Zelle und an der, in der das alte Echo vor dem ersten Zug zur Ruhe kommt. Sonst Fehler in `check_rooms`.
- `export_solutions.py` schreibt die geparkten Welten auch dann, wenn ein aktiver Raum
  unlösbar ist.

### Räume (nach dem Bau)
- **Offenes Blatt, „verschiedener Weg“ (B4):** eine kleinste Menge von Pinselpunkten, mit der
  man hinauskommt; auf jedem dieser Striche steht oder klettert Inky wirklich; zwei Wege teilen
  höchstens die Hälfte der Zellen, in denen Inky steht. Gerechnet von `tools/solver/free_ways.py`.
- **Tintenfresser (B2):** steht in w01_11_02. `check_rooms` G2 lässt ihn mit Platte und Tür
  zusammen einführen, denn allein kann er nur schaden. Todesart `eater` steht in `DEATH_OWN`,
  weil Inky in Welt 1 bei jedem Tod verblasst.
- **D1 prüfte nichts:** Der Filter warf mit den Kopfzeilen auch alle Rasterzeilen weg (beide
  beginnen mit `#`). Behoben; kein aktiver Raum fällt durch.
- **w02_12_02 hat genau so viel Tinte wie par.** Mit einem Echo mehr ginge der Umweg über einen
  Turm auf der rechten Schale wieder auf.
- **A1 in Welt 2 bleibt eine Warnung:** w02_12 wiegt 419. Mehr Zustände gäbe es nur über leere
  Fläche bei gleicher Lösung, darum nicht gemacht.

## Lauf R1, Strang A (Darstellung)

- **A1 Karte „tropfen“:** Text jetzt „In jedem Level liegt einer, aber nicht in jedem Raum.“ Der
  Titel „Tintentropfen“ bleibt und sagt, was der Tropfen ist; der Satz ersetzt den alten.
- **A3 „Das letzte Stück“:** Weg sind der rot gestrichelte, pulsierende Helm in der
  Tintenreihe und der Hinweis „Das ist dein letztes Stück“ beim Ziehen (Inky steht nicht mehr
  in der Reihe). Die Karte kam bisher zweimal: im Header `note: budget,letztes` von
  w01_03_01 (beim Betreten, vor dem Ereignis) und beim ersten Auflösen. Jetzt nur noch beim
  ersten Auflösen, einmal je Spielstand (Merker `_aufgeloest`): `PuzzleLevelData.EVENT_NOTES`
  lädt `letztes` aus keinem Header. Der Plan w01.txt blieb unangetastet. Offen: Der gestrichelte
  Rahmen um Inky in der Raum-Vorschau beim Ziehen bleibt (er ist keine Anzeige „oben“); soll er
  auch weg, ist es ein Block in `RoomView` („das letzte Stück: Inkys Umriss“).
- **A4 Tropfen:** `textures/hud/tinte_{voll,leer,verloren,loeschblatt}`. voll = Tinte da; leer =
  steckt in einem Echo (nass: blau gefüllt, zwei Spritzer wie bisher); Löschblatt; verloren =
  endgültig weg. Alte `menu/tinte_*` raus.
- **A6 Karte „geheimriss“** („Ein Riss im Papier ist ein geheimer Ausgang zum Bonuslevel.“,
  Titel „Geheimer Ausgang“), neben „riss“ (Riss-Paare). Kopfzeile `note: geheimriss` an
  w01_07_03 im Bauplan, Bild neu (`tools/dev/make_r1_cards.py`).
- **A7, A11, A13:** Heft, Rolle, Blatt samt 84 Dateien, `select_picture.gd`, den Zeilen in
  `world_map.gd` und den Tests raus. Die Kraniche in Welt 3 bleiben.
- **A8, A12, A14 Blässe:** in allen Welten bis 0,4 (`PALLOR`), Welt 4 eigene Konstante
  `PALLOR_W4` = 0,6. Entscheidung des Raum-Prüfers: Bei 0,4 steht das nasse Echo
  kräftiger da als Inky (Schwarz: Echo L 47 bis 49, Inky 54; bei 0,6 Inky 41), und in 20 von
  40 Räumen sieht man beide zugleich. Vergleichsbilder: docs/screenshots/r1/blaesse.
- **A12:** `w3_klebestreifen` und der Code weg; der Frosch behält `objects/klebestreifen`.
- **A15 Träne:** `traene_inky` 36 x 48, Anker (17,5 | 17); `objects/traene` ersetzt.
- **A10 Karten:** wind, wind_rechts, wind_links erklären die Drift (die Vorschau zeigt sie
  nicht); boulder und waage neu; Kartenbild boulder neu (rollt, fällt in die Lücke, bleibt
  liegen). Die Bilder wind und waage zeigen schon das Richtige (grau gestrichelt = Ziel, blau =
  Landung; schwerere Schale sinkt) und blieben.
- **B7 Kein Zug mehr:** `StuckCheck.has_move` (nur Lesen der Regeln, alles auf Kopien). Ein Zug
  ist Schritt, Leiter, Wurf, Zurückholen, wenn die Regeln ein Ereignis geben und Inky danach
  lebt. Warten (Takt) und Schritte gegen die Wand zählen nicht, das letzte Stück ohne Tinte und
  jeder tödliche Zug auch nicht (sie führen nur zum Neustart). Geprüft erst, wenn 0,6 s alles
  steht, je Zustand einmal; der Hinweis verschwindet bei jeder Zustandsänderung (Aktion, Zurück,
  Neustart). Der Blitz beim Ablehnen ist grau (`COLOR_REJECT`).
- **Fingerring `hint throw`:** erscheint nur, wenn der Wurf auf die Hinweiszelle von Inkys Platz
  jetzt gilt (`PuzzleRules.throw_outcome`).

## Lauf R1, Teil C: das Bild von Welt 5 „Neuer Morgen“

Auftrag: `build/r1/auftrag/Inkarus_Lauf_R1/AUFTRAG_LAUF_R1.md`, Teil C und D (nur das Bild). Dateien der
Regie: `game/textures/bild/vorzeichnung.png`, `game/textures/bild/stuecke/w05_LL_RR.png` (41),
`game/data/neuer_morgen.json`; Vorschau, fertiges Bild und `morgen.py` liegen unter
`docs/auftraege/r1_bild/`. Code: `picture_sheet.gd` (neu), `world_map.gd`, `end_scroll.gd`,
`game_state.gd`, `puzzle_level.gd`.

### Was entfallen ist
`picture_trace.gd`, `picture_brush.gd`, `picture_bake.gd`, `picture_layout.json`, die Vorlage
`textures/picture/vorlage.png`, `trace` in `puzzle_level.gd` (samt Meta `tr`), die Testdaten
`fixtures_t6/`, `t5_shot.gd`, `t6_raum_shot.gd`, `t6_bild_shot.gd` (Bildskripte der Aufzeichnung),
und die Tests der Aufzeichnung in `picture_view_test.gd`, `pinsel_view_test.gd`, `migrate_test.gd`.
Bleibt: die Zug-Mitschrift `_moves` und das Meta `mv` (Notiz-Knopf).
`bild_v2_*` gab es in `game/` nicht mehr; `select_picture.gd` ist Sache von Strang A.

### Wie das Spiel geschaffte Räume speichert (Befund)
`levels[<level>]` hat `done` (Level ganz geschafft), `room` (Checkpoint: k heißt, Raum 0 bis
k-1 sind in diesem Durchgang geschafft; beim Level-Ende wieder 0) und `run_*`. Einen Eintrag
je Raum gab es nur im Bild (`picture`, T5/T6). Neu: `pieces` = Raum-ID -> bool.
- **Beim ersten Sieg in einem Raum von Welt 5** (`_room_won`, auch im letzten Raum eines
  Levels) kommt das Stück in `pieces` (Wert false = noch nicht eingemalt). Nochmal spielen
  ändert nichts. Räume anderer Welten haben keine Stücke.
- **Verlassenes Level:** Die Stücke der schon gewonnenen Räume bleiben, der Checkpoint auch
  (man spielt beim nächsten Raum weiter). Beim nächsten Öffnen der Levelauswahl von Welt 5
  werden sie eingemalt, wenn sie es noch nicht sind. Nichts verfällt.
- **Die Träne** (Licht) ist das Tropfen-Flag `drop` des Levels; es entsteht erst beim
  Level-Ende. Ein Licht gibt es also nur für ein ganz geschafftes Level.

### Spielstand Version 7
- Feld `pieces`; `picture` entfällt. `levels`, `secrets`, `settings`, `notes`, `map`,
  `owned_skins`, `scenes` bleiben wie sie sind.
- Umstellung 6 -> 7 (`migrate_v6`): Stück für jeden Raum, der im alten Bild einen Eintrag hat,
  für alle Räume eines Levels von Welt 5 mit `done`, und für die Räume 0 bis k-1 eines
  angefangenen Levels (`room` = k). Alle umgestellten Stücke gelten als schon eingemalt: Beim
  ersten Start malt sich nichts neu. Weg, Echos und Striche verfallen (Auftrag).
- Version 2 bis 5 laufen weiter über ihre Umstellungen und dann über 6 -> 7.
- Vor dem Zurückschreiben einer umgestellten Datei bleibt die alte einmal als
  `<datei>.v<alt>.bak` liegen. Die Datei wird erst überschrieben, wenn sie ganz gelesen ist.
  Der Testmodus-Spielstand (`progress_test.save`) geht durch denselben `_load`.
- Test: `migrate_test.gd` (88 Prüfungen), darunter 6 -> 7 mit angefangenem Level, Original
  unberührt, zweimal umstellen, kaputte Felder, Testmodus-Datei, Merker nach Neustart.

### Einmalen
- Beim Öffnen der Levelauswahl von Welt 5 (nach einem Sieg mit `pending_result`, aber auch
  beim normalen Öffnen) malt `PictureSheet.paint_in` alle Stücke ein, die in `pieces` auf
  false stehen. Dem Sieg folgt es nach 0,3 s und vor dem Anfliegen der Sterne.
- **Zeit:** alle neuen Stücke zusammen in 1,2 s. Ein Stück wischt 0,7 s lang (Kante weich,
  nach Borsten ausgefranst, hohe Stücke von unten nach oben, breite von links nach rechts);
  bei n neuen Stücken beginnt jedes um (1,2 - 0,7)/(n-1) s später, in Ebenen-Reihenfolge.
  Begründung: ein Level hat drei bis fünf Räume; 1,2 s sind die Vorgabe der Regie, und ein
  Nacheinander aus lauter 0,7-s-Strichen würde bei fünf Stücken 3,5 s dauern. Überlappend
  bleibt es ein Pinselzug. Ein Level, das auch eine neue Träne bringt, hat danach 0,5 s
  Einblenden des Lichts (zusammen 1,7 s).
- „Bewegung reduzieren“: Stücke und Licht stehen sofort da.
- **Merker:** `GameState.mark_painted` setzt das Stück auf „eingemalt“, bevor es läuft. Ein
  App-Neustart mittendrin verliert nichts (das Stück ist im Bild) und malt nichts doppelt.
  Das Licht braucht keinen Merker (die Träne steht schon im Spielstand); ein Neustart vor
  dem Einblenden zeigt es einfach.
- Das Ende (EndScroll) setzt alle Stücke auf „eingemalt“.

### Levelauswahl Welt 5
- Das Blatt hat die volle Breite des Schirms (1290 x 4400 Einheiten, 0,558 bei 720). Unten
  Level 1, Start unten, darunter Platz für Startleiste und Knöpfe, darüber für die
  Kopfzeile; beides sicherer Bereich wie bisher (`safe_push`).
- Das Wasser (unten) und der Himmel (oben) laufen in der Randfarbe ihrer letzten Zeilen
  (`rand` in `bild_knoten.json`) über das Blatt hinaus, damit unter Level 1 keine harte
  Kante steht; mit dem Stück, nicht vorher.
- **Knoten:** fest in `game/data/bild_knoten.json`, berechnet von `tools/dev/bild_knoten.py`
  aus dem fertigen Bild: nichts mit einer Kante (Linien, Gegenstände, Scheibenrand,
  Bleistift) unter dem Knoten samt drei Sternen, nicht weiter als 330 (nötigenfalls 450, 600)
  Einheiten vom Rechteck der Stücke des Levels, nah am Lichtpunkt, 62 Schirmpixel vom Rand.
  Die Plätze hängen nicht vom Spielstand ab.
- **Geprüft** (`picture_view_test`): Überdeckung von Knoten samt Sternen gegen die Alpha der
  Stücke. Gegenstände (alle Stücke kleiner als 35 % von 1290 x 900) höchstens 3 % (gemessen
  1,2 %); gegen alle Stücke (Dunst) wird nicht verlangt. `bild_knoten.py --pruefe` prüft
  die Kanten im fertigen Bild (höchstens 4 %; gemessen 2,9 % bei Level 3, 2,1 % bei Level 1,
  dünne Wasser- und Gräserlinien).
- **Bonusknoten** (Level 13, Auslegung: sichtbar und antippbar nur nach dem geheimen
  Ausgang oder im Testmodus) hat seinen Platz und seine drei Stücke im Blatt; sie erscheinen
  erst, wenn der Bonus gespielt ist.

### Das Ende
Zeigt das fertige Bild: **alle 41 Stücke**, auch wenn der Bonus (Level 13) nicht gespielt
ist (Wortlaut des Auftrags „das fertige Bild“), und die Lichter der eingesammelten Tränen.
Ablauf aus T5 4.3 bleibt (32 s Schwenk mit Abspann, leeres Blatt, erster Strich); der
Schwenk blendet die Landschaft nicht mehr aus dem Blassen ein, weil das Bild fertig ist.
Wer das Ende lieber nach dem Stand zeigen will, ändert `override_pieces` in
`EndScroll.start` auf `GameState.piece_ids()`.

### Speicher
Gemessen mit `tools/dev/bild_speicher.gd` (Fenster, Windows, Vulkan, Texturspeicher des
Servers): alle 41 Stücke und die Vorzeichnung zusammen **60 MB**, Laden 185 ms am Stück
(langsamstes Stück 21 ms). Zum Vergleich das alte Bild: Vorlage und Streifen auf 1290 x 7098.
- Stücke: verlustfrei, ohne Mipmaps (Dunst ohne Streifenbildung, kein Zuschlag). 3,9 MB im
  Paket. **Nur geladen, was im Bild steht** (Hintergrund-Laden, höchstens drei Stücke je Bild
  angelegt, damit nichts ruckelt); die Stücke ungeschaffter Räume liegen nie im Speicher.
  Höchststand bei fertigem Bild 53 MB.
- Vorzeichnung: VRAM-komprimiert (hohe Qualität: BPTC am Rechner, ASTC auf dem Handy) mit
  Mipmaps: 7,6 MB im Paket und im Speicher statt 22,7 MB unkomprimiert; von den
  unkomprimierten Linien nicht zu unterscheiden (mittlere Abweichung 0,16 von 255).
- **APK-Zuwachs (geschätzt, kein APK gebaut):** Stücke 3,9 MB + Vorzeichnung 7,6 MB (ASTC) =
  11,5 MB; entfällt die alte Vorlage (1,7 MB): netto etwa **+9,8 MB**.

### Vergleich mit dem fertigen Bild der Regie
Das Spiel setzt das Bild aus den 41 Stücken auf dem Papier zusammen; ohne Vorzeichnung weicht
es im Mittel um 0,66 von 255 ab (höchstens 5; Papierkorn, das im Spiel ein glatter Mittelton
ist). Mit Vorzeichnung (so liegt es im Spiel) liegen die Bleistiftlinien unter den Rändern der
Stücke: Mittel 1,46, 99. Perzentil 22, höchstens 39. Das ist so gewollt: Die Linien gehören zum
Bild von Anfang an.


## Lauf S1, Gerüst (darstellung)

Gerüst für zehn neue Skins neben dem Standard-Inky. Regeln, Räume, `story.json` und Töne
unberührt. Anleitung für die vier Stränge: `build/s1/GERUEST.md`.

### Skins als Shader statt als Strips
Ein Skin ist ein Shader auf Inkys einem Strip-Satz (`textures/player/anim`); die alten Skins mit
eigenen Strips (`textures/player/skins/<alt>/`, Menübilder, `inky_eye_preview.json`) und die
Zweige `is_style`, `anim_dir`, `body_filter`, `Skins.fade` sind weg. Der Standard-Inky (`schwarz`,
Anzeigename „Inky“) behält `ink_tint.gdshader`. Gemeinsame Materialien je Skin (und je Ausführung
mit weichem Rand für Welt 5, `soft` = 1,5 als Uniform statt `inky_soft`); Texturen binden sich
über den Namen des Uniforms an die Datei der Regie. Jede Abweichung pro Sprite geht über
`SkinFx.own_material()`.

### Basis (`skin_base.gdshaderinc`)
Tonaufteilung schwarz < 0,06 / dunkel 0,06 bis 0,5 / hell > 0,55 (weich), Koordinaten in der
Figur (52 x 81 im 96er-Bild), Umriss- und Randabstandshilfen, Blässe über die Modulation
(`sk_mod`), Umriss bleibt mit `keep = 1` sichtbar, Uniforms `reduced`, `soft`, `rim`, `rim_px`.
Abweichung: keine Funktions-Makros im `#include` (der Präprozessor der Engine bricht daran,
`sk_mod = COLOR;` steht deshalb in jedem `vertex()`).

### Effekte (`SkinFx`)
Kind von Inkys Sprite, Haken `_setup/_on_standing/_on_frame/_on_facing/_on_reduced/_tick`,
`tear_point`. Ersetzt die Idee eines Felds „traene“ in `skins.json`: ein Skin kann die Träne
über den Haken versetzen oder unterdrücken (Frosch). Regel für Effekte über Inky hinaus
(`reach`): im Level halb durchsichtig (0,5) über Wand und Objekten, geprüft alle 0,12 s
(Zellen aus `data.at` und `PuzzleRules.obj_at`, Inkys eigene Zelle zählt nicht). Unter dem
Vordergrund des Feldes liegen sie, weil sie am Sprite hängen. Der große Inky des Titelbilds
bekommt bewusst keine Effekte.

### Freischaltung und Speicherstand Version 8
- Schwellen: Sterne 15 (Bleistift), 30, 50, 70, 90, 110, 135, 165, 195 (Erste Skizze: alle). Der
  Frosch hat keine Schwelle, sondern `"bildfolge": "welt3"`: frei, wenn die Bildfolge
  gesehen ist (Notiz `seq:welt3`) oder das Abschlusslevel von Welt 3 geschafft ist (gleiche
  Regel wie `InkyTraits.has_tear`).
- Migration `migrate_v7` (Versionen 2 bis 7): alter Skin -> `schwarz` (auch das ALTE `bleistift`),
  `owned_skins` fällt, `skins_shown` füllt sich mit allen Skins, die zum Zeitpunkt der
  Umstellung schon frei sind (keine Meldungsflut). Sicherung `<save>.v7.bak` wie bei 6 -> 7.
  Version 8 mit dem NEUEN `bleistift` bleibt unberührt.

### Echo-Farben
`skins.json` trägt je Skin die Farbe für „schwarz“ (Echo und Effekte). Geprüft mit
`tools/dev/skin_check.gd` auf allen fünf Papieren, nass gegen Papier >= 3,0 und trocken >= 2,4:
alle 55 Kombinationen bestehen (Kontrast nass 5,6 bis 18,2, trocken 3,2 bis 4,7). Helle Skins
(Origami, Brief, Erste Skizze, Morgenlicht) tragen ihre dunkelste passende Rezeptfarbe
(Umrissfarbe) als Echo-Farbe; dass das Echo dadurch dunkler wirkt als der Körper, ist
Absicht (Lesbarkeit vor Treue).

### Skin-Auswahl
Elf echte Inkys (`InkySprite.build`) statt Vorschaubildern; gesperrte Karten blass mit Schloss.
Der Frosch zeigt „Ende von Welt 3“ statt Sternen. Bildzeit headless 6,8 ms je Bild für elf
animierte Karten (nur Skripte; die GPU-Zeit ist nicht gemessen).

## Lauf S1, Strang 4

### Skin-Wechsel (`scripts/ui/skin_change.gd`, `SkinChange`)
- Ein Knoten hält Inky in einem Skin (`hold`) und wechselt (`change_to`, wartbar, Signal `finished`).
  Ablauf 0,8 / 0,2 / 0,8 / 0,7 / 0,5 s = 3,0 s, Uhr über `delta` (`advance`, `seek` für Tests und Bilder).
  Radieren und Füllen laufen über zwei kleine Shader (`shaders/skin_change_erase.gdshader`,
  `skin_change_fill.gdshader`) auf Standbildern; Krümel, Kontur, Stift, Gummi, Schraffurstriche zeichnet
  eine Overlay-Ebene aus der Zeit allein (jede Zeit ist ansteuerbar). Der echte Inky des neuen Skins (mit
  Effekten) blendet erst in „Fertig“ ein.
- Standbilder: `InkyStill.render` mit zwei neuen Parametern am Ende: `effects` (false = nur Form) und
  `frame` (idle-Bild festhalten, damit Standbild und echte Figur dieselbe Pose haben). Bild 640 x 576
  bei Figurhöhe 320, im Speicher je Skin zwischengelegt; beim Halten eines Skins rechnet `_warm` sein Bild
  und die Kontur im Hintergrund vor.
- Kontur: Alpha des Standbilds ohne Effekte, auf die Hälfte verkleinert, Schwelle 0,35, Flächen
  8-zusammenhängend; die größte Fläche und jede ab einem Zehntel davon bekommen eine Kontur
  (Moore-Randverfolgung von der obersten Stelle, erst links hinunter, zweimal geglättet). Nichts über
  Inkys Form angenommen. Rechenzeit in Scheiben zu höchstens 3,5 ms je Bild (gemessen: Kontur Inky 464
  Punkte, 7 bis 8 ms gesamt, größte Scheibe 3,7 bis 4,2 ms; Standbilder rendern kosten bis zum Start rund
  150 bis 250 ms Wartezeit ohne Hänger, der alte Inky steht solange). Ohne Fenster oder bei leerem Bild:
  kein Wechsel, Endzustand sofort.
- Froschkopf: Effekte ohne Unterscheidung fallen im Standbild ganz weg (Rauch, Wolke, Pfütze, Briefmarke,
  Träne). Ein Effekt, dessen Teil zu Inkys Form gehört, überschreibt `func still_part() -> Node` und gibt
  ein Kind von sich zurück (der Froschkopf); alle anderen Kinder des Effekts werden im Standbild
  ausgeblendet. `skin_fx.gd` blieb unberührt (`InkyStill.strip_effects` fragt per `has_method`).
- Bewegung reduzieren: 0,3 s Überblenden zwischen den echten Figuren, keine Standbilder.
- Ton: `erase` beim Start, `draw` beim Start von Umriss und Füllen (stumm, `docs/SOUND_SLOTS.md`).

### Skin-Auswahl
Oben der getragene Inky (Figur 165 px, Rahmen schneidet ab), darunter die Karten (Liste beginnt tiefer).
`_on_chosen`: `Skins.select` speichert sofort, dann `hero.change_to`. Schnelles Antippen: ein laufender
Wechsel springt zu seinem Ende, der letzte gilt. Ein Tipp irgendwo (`_input`) überspringt.

### Siegbildschirm und Frosch (`scripts/ui/skin_reveal.gd`)
- `SkinReveal`: Block unter den Sternen („Neuer Skin: Asche“, Knopf „Anziehen“), mehrere nacheinander
  (der Block wechselt jeweils von der gerade gezeigten Figur zur nächsten; Tipp blättert weiter).
  Gezeigt (`mark_skin_shown`) gilt ein Skin erst, wenn sein Wechsel zu Ende oder übersprungen ist;
  wer sofort „Weiter“ drückt, sieht ihn beim nächsten Sieg. Der getragene Skin bleibt, bis „Anziehen“.
- Frosch: `skin_free("frosch")` ist schon wahr, sobald das Abschlusslevel von Welt 3 geschafft ist, also vor
  der Bildfolge. `pending_for_win` lässt ihn deshalb weg, solange die Bildfolge existiert und nicht gesehen
  ist. Danach zeigt ihn `SkinReveal.show_pending(self, name)` als Karte auf der Weltkarte, eingehängt in
  `WorldMap._show_world_done` direkt nach `seq.finished` (eine Zeile mit `await`; die Karte zeigt nur Skins, deren `bildfolge` die gerade gelaufene Folge ist, andere ungezeigte bleiben dem Siegbildschirm). Fehlt die Bildfolge,
  zeigt ihn der Siegbildschirm. Lücke: wird das Spiel während der Bildfolge beendet, zeigt ihn nur noch
  ein späterer Siegbildschirm, die Auswahl hat ihn ohnehin.

## Lauf S1, Strang 1: Bleistift, Radiert, Erste Skizze

Shader `bleistift`, `radiert`, `erste_skizze` (Feinarbeit nach dem Gerüst), Effekt `radiert_fx.gd`.
Bilder: `docs/screenshots/s1/skins/<id>.png` (Vorschau | Stand | Lauf | Sprung, Zoom 5) und
`docs/screenshots/s1/strang1/` (Werkzeug `tools/dev/s1_strang1_shot.gd`): `<id>_welten.png`
(fünf Welten x Deckkraft 1 / 0,6 / 0,4, mit Merkmalen: angesengt in Welt 2, Träne und nasser
Umhang in Welt 4, weicher Rand in Welt 5), `_zoom1.png` (Spielgröße), `_bewegung.png`
(Laufen, Springen, Fallen, Werfen, Saugen, Tod, Geschoss; je nach rechts und links), `_tod.png`.
Test: `tools/dev/strich_skins_view_test.gd`.

- **Umriss bleibt voll** bei allen dreien über `keep = 1`; nur das Ausblenden unter 0,35 nimmt ihn mit.
- **Bleistift:** Schraffur hängt an `c.fp` (Kacheln 52 / 72 px der Figur, eigene Größe je Muster, damit
  die Strichabstände der Vorschau treffen). „Dunklere Stellen dichter“: Umgebung schwarz -> niedrigere
  Schwelle (dickere Striche) und volle Deckkraft; Glanz und Falten (mittlerer Ton) nur 0,4 mal Deckkraft,
  sie bleiben als hellere Lücken. Auge (heller Ton im Kopf, `fig.y < 0,45`): senkrechte dunkle Striche.
  Lichter weiter unten bleiben Lücken. Schatten: rechts unten versetzt, 0,16, nur außerhalb des Körpers.
- **Schraffur in Spielgröße:** Ist ein Bildschirmpixel mehr als 0,9 Figurpixel groß (`dFdx(c.fp)`),
  werden die Kanten weich und das Muster geht bis 70 % in seinen Mittelwert über. Sonst entsteht
  bei kleiner Figur ein Schachbrett (Moiré), das beim Laufen flimmert.
- **Radiert:** Kante bei `0,40 + 0,18 y + 0,05 sin(7 y + 1)` der Figurbreite, 16 % weich. Die Streifen
  gehen in Figurpixeln (Kachel 44), die Kante liegt im Bild (nicht am Körper): bei Lauf, Sprung und Tod
  wandert sie nicht, bei der Spiegelung wechselt die radierte Seite mit der Figur.
- **Krümel:** `radiert_kruemel.png` mit 0,42 Figurpixel je Texturpixel (die Vorschau zeigt nur einen
  Ausschnitt), 8 px zur radierten Seite, an den Füßen des aktuellen Bildes (`foot_point`), hinter Inky,
  nur im Stand; ohne `reach`, weil sie nur Pixel unter den Füßen berühren. Einblenden 0,25 s, bei
  „Bewegung reduzieren“ sofort voll (sie bewegen sich nie).
- **Erste Skizze:** Hilfslinien einmal (nicht gekachelt) über die Figur: Ursprung (-25, -15), Größe 106 Figurpixel,
  aus der Vorschau gemessen. Mittelton: Papier zu 50 % nach #73737d. Umriss 0,9 bis 2,1 px nach
  `sk_noise`, die dünnen Stellen blasser (0,7 bis 1,0).

### Abweichungen vom Rezept
- **Radiert, Umrisslinie:** `#74727c` statt `#96949c` und Deckkraft 0,9. Auf dem hellgrauen Papier von Welt 4
  trug `#96949c` nur etwa 2:1; die Linie ist alles, was von der Figur rechts bleibt.
- **Radiert, Deckkraft:** 0,07 bis 0,25 statt 0 bis 0,25. Die Lücken zwischen den Streifen bleiben ein Hauch
  Grau, sonst fehlt die ganze rechte Hälfte (in der Vorschau ist sie als Fläche zu sehen).
- **Erste Skizze, Mitteltöne:** Mischung 0,5 nach einem dunkleren Grau statt „0,35“: Mit 0,35 sind Glanz
  und Falten (Augenbraue, Falten) auf dem Papier kaum zu sehen. Das Auge bleibt #28283a laut Rezept
  (in der Vorschau wirkt es grau).
- **Bleistift:** Eine hauchdünne Wäsche unter der Schraffur, wie sie die Vorschau zeigt, gibt es nicht
  („Körper durchsichtig“); dafür sind die Striche dicker.


## Lauf S1, Strang 3

Skins Origami, Brief, Tusche, Morgenlicht. Dateien: `shaders/skins/{origami,brief,tusche,morgenlicht,morgenlicht_schein}.gdshader`,
`scripts/ui/skins/{papier_fx,origami_fx,brief_fx,morgenlicht_fx}.gd`, `data/inky_brust.json` (Werkzeug `tools/dev/make_inky_brust.py`),
Test `tools/dev/papier_skins_view_test.gd`, Bilder `tools/dev/papier_skins_shot.gd` -> `docs/screenshots/s1/{brief,welten,skins}/`.

### Auge und Lichter (Origami, Brief)
Inkys Auge ist im Quellbild genauso hell wie Braue und Schulterglanz; der Shader kann es nicht an der Farbe trennen.
`papier_fx.gd` (Grundlage, keine Skin-Id, nur geerbt) setzt darum je Bild die Lage des Auges aus `inky_eye.json` als
Uniform `eye` (x, y, Radius im 96er-Bild) in ein **eigenes Material des Sprites** (`own_material`-Weg). Nur die hellen
Pixel um diese Stelle werden dunkel (Origami #28203c, Brief #1a1828); die übrigen Lichter werden ein Schatten des Papiers
(Vorschau: Braue und Schulterglanz sind dort grau, nicht schwarz). Tauscht Welt 5 das Material (weicher Rand), nimmt der
Effekt das neue wieder auf (Test). Morgenlicht und Tusche brauchen es nicht: Dort sind Auge und Lichter derselbe helle Ton.

### Brief: Briefmarke im Shader, nicht als Kind-Sprite
Der Auftrag nennt `brief_marke` einen Effekt. Gebaut ist sie **im Körper-Shader** (Uniform `marke_pos`: x, y, Drehung, je Bild
von `brief_fx.gd`). Grund: Sie bleibt so zwingend innerhalb des Umrisses (der Umriss liegt darüber, außerhalb des Körpers
ist Alpha 0), folgt Blässe und Ausblenden von selbst und braucht keine zweite Spiegelung. Anker je Bild: `inky_brust.json`,
gemessen mit `tools/dev/make_inky_brust.py` (Auge + Schwerpunkt des Körpers, Achse und Drehung gegen den Stand; Geschoss in
throw/suck zählt nicht; liegend (death 4 bis 7) Kopf = rechtes Viertel). 95 Bilder, 28 ohne Anker (Echo-Strips, Geschoss, land 0),
alle Körperbilder der acht Inky-Animationen haben einen; der Test prüft, dass jeder Anker im Körper liegt.
**Spiegelung:** Die Marke spiegelt mit dem Körper. Sie ist ein Aufkleber auf der Figur, hat keine Schrift, die verkehrt
herum lesbar wäre, und der Shader rechnet in Texturkoordinaten (nicht zu spiegeln hieße, die Blickrichtung dem Shader
mitzuteilen). Die Marke sitzt dann immer auf der Brustseite vorne.
Die Stempel-Linien der Vorschau ragen dort über den Umriss; hier werden sie am Umriss beschnitten (Auftrag: Marke ragt nicht darüber hinaus).

### Tusche
Alles im Shader. Spritzer (Zellen von 9 px, deterministisch aus Figurkoordinaten) sitzen in einem **festen Ring um die Figur**,
nicht am Umriss des jeweiligen Bildes: sonst gingen sie beim Laufen von Bild zu Bild an und aus (Flackern). Sie werden nur
auf freien Pixeln gezeichnet. Dazu ein trockener Pinselrand (Borstenspur frisst am Rand einzelne Pixel). Die Pinselstrich-Linie
unter den Füßen der Vorschau ist Bühne der Vorschau, nicht Rezept, und fehlt.

### Morgenlicht: Schein als Kopie hinter Inky
Der Schein (#ffd6a0, 0,4) braucht Platz außerhalb des 96er-Bilds (die Füße stehen an dessen Unterkante) und die Regel
„über Wand und Objekt halb durchsichtig“ (`reach`). Darum `morgenlicht_fx.gd`: eine Kopie von Inkys AnimatedSprite2D hinter
ihm, Bild für Bild nachgeführt, mit `morgenlicht_schein.gdshader` (nur der Hof, abgetastet in sechs Ringen bis 10 px). Er
läuft 6 px vor der Bildgrenze auf 0 aus, schneidet also nirgends hart ab; unter den Füßen endet er an der Bildkante weich.
`reach` = Figur + 10 px Hof. Bewegung reduzieren ändert nichts (der Schein bewegt sich nur mit Inky).

### Abweichungen vom Rezept
- Blässe: Der Umriss der drei hellen Skins (Origami, Brief, Morgenlicht) bleibt bei Blässe voll (`keep = 1`), nicht nur bei
  Bleistift, Radiert, Erste Skizze: Bei Alpha 0,4 verschwand Origami sonst auf Papier. Nur die Füllung wird blass.
- Briefmarke im Shader statt als Sprite (siehe oben); Stempelwellen am Umriss beschnitten.
- Tusche ohne Pinselstrich am Boden (Vorschau-Bühne). Morgenlicht: Glanz („dunkel“) nur 12 % aufgehellt, damit die Vorschau getroffen wird.
- `s1_view_test.gd`: `WITH_FX` und die Kartenzählung um Origami und Morgenlicht ergänzt (diese Skins haben jetzt eine `<id>_fx.gd`).

### Keine Zeit im Shader
Die vier Shader benutzen kein `TIME`: Muster liegen in Figurkoordinaten (`c.fp`), nichts bewegt sich außer mit Inky. „Bewegung
reduzieren“ muss deshalb nichts abschalten; `reduced` wird trotzdem ins eigene Material weitergereicht (Test).

### Nachbesserung Strang 3
- **Brief, Lage:** Marke und Siegel stehen jetzt nach der Vorschau: Marke (12 px breit, ein Fünftel der Figur) rechts auf der Brust bei
  rund 55 bis 70 % der Figurhöhe, Siegel (9 px) links darunter bei rund 82 %. Zwei Teile der Grafik mit eigenem Maßstab (0,236 / 0,29).
  Die Lage im Stand steht in `make_inky_brust.py` (`STAMP`), je Bild wandert sie mit Schwerpunkt und Körperachse (Achse zum Kopf
  nur als Richtung; der Anker selbst liegt unter dem Hals, nicht am Auge). Liegt sie im Tod nicht im Körper, rückt sie zum Schwerpunkt,
  nie zum Kopf (`brief_alle_bilder.png`, unterste Reihe).
- **Brief, Schrift:** blaugrau (#61 6b 94 gemischt), Deckkraft 0,62; bei kleiner Figur (Ableitung `dFdx(c.fp)` > 0,55 Figurpixel je
  Bildschirmpixel) blendet sie in den Mittelwert (`textureLod` 8) über: kein Moiré beim Laufen.
- **Morgenlicht, Umriss bei Blässe:** Die Aussage stimmt (`keep = 1`); das Bild `welten/morgenlicht_welten.png` war vor der Änderung
  entstanden und ist neu. Umriss bleibt bei 0,4 voll.
- **Tusche:** Spritzer als feste Liste aus der Vorschau (links Gruppe größerer Kleckse, rechts einzelne), Bahnen in der Rezeptfarbe #403e48,
  senkrecht (Textur in der Höhe gedehnt), Kanten mit Rauschen ausgefranst, etwa ein Drittel der Fläche, sonst Schwarz;
  darüber feine helle Borstenstriche (0,6); Lichter halb deckend #96949c.
- **Schein:** 16 statt 64 Lesezugriffe je freiem Pixel (zwei Ringe zu je acht bei 3 und 7,5 px); Körperpixel werden nicht abgetastet.

## Lauf S1, Strang 2

Skins Asche, Regen, Frosch fertig. Bilder: `docs/screenshots/s1/{asche,regen,frosch}/`,
`enger_raum_asche_regen.png`, `bewegung_reduziert_asche_regen.png`. Test:
`tools/dev/effekt_skins_view_test.gd`. Werkzeug für den Frosch: `tools/dev/make_frosch_hals.py`
(Handwerte für gekippte Bilder in `tools/dev/frosch_hals_hand.py`), Daten `game/data/frosch_hals.json`.

- **Frosch, Hals je Bild.** Für alle 68 Bilder (idle 10, run 10, jump 8, fall 8, land 5 + Bild 0 von
  land übersprungen, throw 10, suck 8, death 8) liegen Halspunkt, Neigung, Gültigkeitsbereich der
  Schnittlinie und Kopfmaßstab in `frosch_hals.json` (Bildkoordinaten 96 px, Blick nach rechts; die
  Spiegelung steckt im Sprite). Aufrechte Bilder misst das Werkzeug selbst (engste Stelle der
  Kapuze, Median je Animation, Tintenklecks bei throw/suck über den Bereich ausgenommen). Gekippte
  Bilder (jump, fall, death, land 1 und 2) sind von Hand gesetzt; Kontrollbilder mit eingezeichneter
  Linie und Anker: `docs/screenshots/s1/frosch/hals_<anim>.png`, Ergebnis je Animation:
  `ergebnis_<anim>.png`.
- **Schnitt im Shader, Kopf als Sprite.** `frosch.gdshader` blendet alles über der Linie weich (0,6 px)
  aus; `frosch_fx.gd` setzt den Kopf (4 Bilder) an den Hals, dreht und skaliert ihn je Bild und
  schiebt ihn 1 Einheit in den Körper (keine Lücke). Eigenes Material per `own_material()`.
- **Merkmale-Ebene (Welt 2 und 4).** Sie lag mit Kapuzenresten über dem Frosch. Der Frosch ersetzt
  ihr Material durch `frosch_ebene.gdshader` (Kopie von `inky_trait.gdshader` mit demselben Schnitt).
- **Blinzeln** alle 2,5 bis 4 s, 0,2 s lang. **Träne:** auf dem Frosch unter dem großen Auge
  (Offset im Kopf-Bild), sieht in Welt 4 und 5 gut aus; ohne Kopf im Bild keine Träne.
- **Echos:** tragen nur die Farbe (`Skins.echo_material`) und haben Inkys Figur samt Kapuze, also
  keinen Froschkopf. Nur gemeldet, nicht geändert.
- **Asche:** Glut je nach Abstand zum Rand (`sk_edge_dist`), Risse aus `glut_risse` nur dort, wo es
  heiß ist, Puls 1,5 Hz (`sk_time`, steht bei reduzierter Bewegung auf halber Stärke). Rauch (8 Bilder)
  hinter Inky an der Kapuzenspitze, folgt weich.
- **Regen:** Wolke über Inky in jeder Animation, Pfütze nur im Stand (blendet weich ein und aus),
  Tropfen vom Saum alle 1 bis 2 s (nicht in Welt 4, dort macht `InkyTraits` schon `w4_tropfen`).
  Töne, hellere Schultern, ausgewaschener Rand im Shader.
- **Bewegung reduzieren.** Asche: kein Rauch, Glut bleibt stehen. Regen: Wolke bleibt als stehendes
  Bild (nur der Kopf der Grafik, kein Regen), keine Tropfen, Pfütze (Bild 0) nur im Stand. Frosch:
  Kopf bleibt mit offenen Augen stehen, kein Blinzeln; der Schnitt bleibt.
- **Reichweite.** Rauch, Wolke und Pfütze setzen `reach`; über Wand oder Objekt sind sie halb
  durchsichtig und liegen unter dem Vordergrund des Feldes (Bild im engen Raum).
- **Mipmaps** für `asche_rauch`, `regen_wolke`, `regen_pfuetze`, `frosch_kopf` (Effekte sind kleiner
  als die Vorlage): `.import` mit `mipmaps/generate=true`.

### Lauf S1, Strang 2: Nachbesserung Frosch
- **Schnitt ohne Grenzen.** Die Halslinie gilt über die ganze Breite (`hals_t` = -60..60): Der
  Schnitt kennt keine Wand mehr mitten in der Kapuze, deshalb gibt es keine senkrechten Reststriche
  (auch nicht mit weichem Rand, Welt 5). Der „helle Kasten“ im Sprung war derselbe Fehler (Rand der
  Kapuze an der Grenze lo/hi). Nur Wurf und Saugen setzen eine Wand (`kr = -1`) mitten in die Luecke
  zwischen Kopf und Geschossflaeche (Tintenkugel, Zunge); sie liegt ausschliesslich im leeren Raum.
- **Kopf deckt die Schnittkante.** Eintrag je Bild: `[x, y, rot, lo, hi, s, an, kl, kr, ov]`; `ov` =
  wie tief der Kopf in den Koerper reicht. Lage, Neigung, Groesse und Tiefe sucht
  `tools/dev/frosch_hals_check.py --fit` (Ergebnis in `tools/dev/frosch_hals_fit/<anim>.json`, wird von
  `make_frosch_hals.py` gelesen). Sprung, Fall, Tod, Landung, Saugen, Wurf und Laufen kippen so mit.
  Sprung 2 bis 7 haben dieselbe Lage (kein Wackeln).
- **Messung** (`python tools/dev/frosch_hals_check.py`, auf den Quellbildern, gleiche Rechnung wie der
  Shader, 67 Bilder, links und rechts, soft 0 und 1,5): Koerperpixel ueber der Halslinie ausser
  Geschossflaechen = 0 (Rest), Streifen an der Wand = 0, frei liegende Schnittkante höchstens 0,9
  Einheiten je Bild (Grenze 2,5).
- **`still_part()`** in `frosch_fx.gd` gibt den Kopf zurueck (Kind des Effekts) fuer InkyStill.

## Lauf S1, Zusammenführung (Haupt-Agent)

- **Frosch, Tod Bild 3:** Die Suche nach einer verdeckten Schnittkante hatte die Halslinie unter die ganze
  Figur gelegt, der Körper war ein Bild lang weg. Die Linie läuft jetzt schräg zwischen Kapuze und Körper
  (56, 77, 48 Grad). `frosch_hals_check.py` meldet seitdem jedes Bild, in dem weniger als ein Viertel der
  Figur stehen bleibt.
- **Skin-Auswahl und Siegbildschirm beschneiden nicht mehr:** Wolke und Rauch wurden hart abgeschnitten.
  Der große Inky ist 155 statt 165 hoch, damit die Wolke unter die Sternzeile passt; der Rauch läuft
  hinter der Überschrift aus.

## Lauf S2

Nachzug zu S1. Keine Regel, kein Raum geändert.

### A1, A3, A5: Antworten der Regie
- Der schwarze Standard-Inky heißt „Inky“. Echos heller Skins behalten die dunkle Umrissfarbe.
- Frosch: Der Origami-Kopf gilt, die Kapuzen-Variante in `uebersicht.jpg` ist veraltet.

### A2: Skin wird beim Aufbau des Siegbildschirms angezogen
- `SkinReveal.claim(ids)`: alle gelten sofort als gezeigt, der letzte der Reihe wird gewählt, gespeichert. Gibt den bisherigen Skin zurück; die Vorführung beginnt dort. Gilt so für jeden Ausgang (Weiter, Nochmal, Karte, Zurück, App zu), ohne einzelne Wege abzufangen.
- Knopf „Anziehen“ und `_wear` entfallen. Signal `worn(id)` je Wechsel.
- Frosch-Karte (`show_pending`) ruft `claim` beim Öffnen. Siegbildschirm führt den Frosch weiter nicht vor, solange die Bildfolge aussteht. Schließt die App zwischen Bildfolge und Karte, bleibt der Frosch ungezeigt und kommt beim nächsten Sieg.
- Inky im Raum: `PuzzleLevel.sync_player_skin()` (Material, Merkmale, Effekt neu) nach jedem fertigen Wechsel (`LevelHud.skin_worn`) und bei „Nochmal“; der nächste Raum/Level baut mit dem getragenen Skin.
### A6: Listenrand der Skin-Auswahl
- Jede Karte blendet sich als Ganzes aus (modulate), bevor Figur/Name den Rand erreichen (Band 30 px); ausgeblendete Karten laufen nicht (process_mode, nicht `visible`, sonst schrumpft das Raster).
- Ausschnitt der Liste 110 px über dem Sichtbereich (Rauch nicht hart abgeschnitten); Liste rastet nach 0,18 s auf ganze Reihen; unten Luft, so dass der größte Scrollwert eine Reihenstellung ist. Liste reicht bis kurz über „Zurück“ (vorher 94 px höher aufgehört), damit zwei Reihen ganz passen (1280 hoch).

### A4: Echos beim Frosch
- **Gebackene Streifen statt Shader.** Die Echos sind fertige Streifen in Inkys Kapuze; das Spiel faerbt sie je Skin. Fuer den Frosch gibt es eigene Streifen (Kapuze ueber der Halslinie weg, Origami-Kopf in der Tonlage des Echos aufgesetzt, grau: das Spiel faerbt nass in der Tinte des Skins, trocken im gedeckten Ton wie bei jedem Echo). Nichts rechnet zur Laufzeit; Zelle, Treffer, Regeln, Material und `_process` bleiben. Auswahl nur in `FroschEcho` (neue Datei `game/scripts/puzzle/frosch_echo.gd`), Anschluesse: `echo_sprite.gd` (frames(), zwei `StripSprite.make`, head_drop), `rain_art.gd` (eine Zeile, `echo_verlaeuft`), `puzzle_level.gd` (support_drop fuer das alte Echo). Andere Skins: dieselben Dateien, Bildvergleich vorher/nachher ohne ein Pixel Unterschied im Echobereich (schwarz, regen).
- **Erzeugen:** `python tools/dev/make_frosch_echo.py [--sheet-dir docs/screenshots/s2/a4]` aus dem Repo-Wurzelordner. Liest die Quellstreifen (textures/player/anim/echo_*.png, textures/objects/echo_nass_form|echo_verlaeuft|altes_echo.png) und `frosch_hals.json`-Handwerte in `tools/dev/frosch_echo_hand.py`; schreibt die Eintraege `echo_*`/`altes_echo` in `frosch_hals.json` (die 67 Inky-Eintraege bleiben gleich) und die Streifen nach `game/textures/player/skins/frosch/echo/` und `game/textures/objects/*_frosch.png`. Zweimal laufen = gleiche Bytes. Danach `godot --headless --path game --import`. `make_frosch_hals.py` behaelt die Echo-Schluessel.
- **Pruefung:** `python tools/dev/frosch_hals_check.py` misst jetzt Inky und die Echos (92 Bilder: Rest, Wand, Kante, mindestens 25 % Koerper; bei den Echos zusaetzlich am gebackenen Streifen: kein Kapuzenrest ueber der Linie ausser dem Kopf). `--nur-echo`, `--nur-inky`. Die Spiegelung im Check spiegelt jetzt auch den Kopf (vorher blieb er ungespiegelt; Inky besteht weiter).
- **Kopf kommt aus dem Echo:** Lache ohne Kopf (spawn 0, dissolve 5-7, verlaeuft 3-5), spawn 1 winziger Kopf auf dem Klecks (s 0,45, ohne Schnitt), spawn 2 s 0,95, ab spawn 3 voll; Zerfliessen umgekehrt (dissolve 3 s 0,9, 4 s 0,45). Verlaufen: Kopf in Bild 0-2, ab Bild 1 mit Spitzen oben und nach unten verwischt.
- **Anmutung:** nass dunkel (Facetten leicht heller als die Tinte, Augen hell), beim Trocknen wandert der Grundton mit dem Koerper nach grau, heller Rand wie am Koerper, Risse auf dem Kopf (aus Bild 9, `dryness`), altes Echo matt und durchscheinend wie sein Koerper, Nassform weiss/durchscheinend (wird vom Spiel mit der Tinte moduliert). Kein Blinzeln, keine Traene.
- **Hoehe:** Froschkopf ist niedriger als die Kapuze: Scheitel Zeile 25 statt 13 (96er Bild) = 8,5 px tiefer in der Zelle (0,711 px je Zeile). Das Schildchen (HEAD_PX unveraendert) haengt dadurch 8,5 px hoeher ueber dem Kopf als bei Inky, kein Zusammenstoss. `head_drop` (Inky steht auf dem Echo) beim Frosch + 11 Zeilen = 7,8 px; altes Echo +10 px (Kopf Zeile 64 statt 44 von 144). Nassform: Kopf nur 3,5 px tiefer, nicht nachgefuehrt.
- **Zustaende, ohne Kopf:** Lache, Spritzer, Tropfen, Fluggeschoss (`ink_shot`), Tintenfresser (Echo verschwindet ohne Bild), Wurfvorschau (zeichnet kein Echo), Erklaerkarten (feste Bilder: `notes/altes_echo.png`), `HalfEcho.png` (nirgends verwendet).
- `skin_check.gd` misst beim Frosch zusaetzlich die Stirn des Echo-Kopfes im Bild (Mittelwert, nass und trocken) gegen das Papier (`MIN_HEAD` 1,6).

### B1: Bild am Ende zeigt nur geschaffte Stücke
- EndScroll nimmt keinen Override mehr: das Blatt liest `GameState.pieces` wie die Levelauswahl (`piece_set`), die Lichter über `PictureSheet.lights_for`. Räume eines begonnenen Levels zählen mit (`mark_piece` läuft beim Sieg im Raum, nicht erst am Levelende).
- Ungeschaffte Räume: nur die Vorzeichnung (liegt immer da), keine Farbe, kein Licht. Die Vorzeichnung wird nicht verändert.
- `mark_painted` am Ende: nur `sheet.piece_set()`. Weil das Blatt im Zustandsmodus nur Stücke aus `pieces` zeigt, ändert sich nichts an Stücken, die es nicht gibt.
- „Ohne Tränenlicht“ bei halb geschafftem Level: Licht = Träne eingesammelt (nur mit geschafftem Level, `drop` wird erst in `complete_level` gesetzt) UND alle Räume des Levels da UND jedes Stück, das unter dem Kern des Lichts liegt (Alpha >= 128 im Umkreis 40 Einheiten, einmal vorberechnet nach `data/bild_licht_deckung.json` durch `tools/dev/bild_licht_deckung.py`). Begründung: Ein Licht über blanker Vorzeichnung wäre ein Licht ohne Bild. Das Spiel lädt für die Frage kein Stück.
- Folge in der Levelauswahl: Ein Licht kann später erscheinen, wenn das Stück eines anderen Levels darunter erst geschafft wird (Licht 2 braucht w05_06_01, Licht 3 w05_04_02/03, Licht 5 w05_06_01, Licht 11 w05_12_05, Licht 4 w05_04_02, Licht 9 w05_09_02, Licht 6 und 7 eigene). `WorldMap` malt solche wartenden Lichter zusammen mit den neuen Stücken ein (`sheet.hold_lights = pending_lights()`).
- Pflichträume: `LevelCatalog.path_ids` jeder Welt (Level 1 bis 12, alle Räume). `is_unlocked` ist linear, Welt N+1 öffnet erst mit dem Abschlusslevel von Welt N, Bonuslevel 13 braucht den geheimen Ausgang und ist nicht nötig. In Welt 5: 38 von 41 Stücken (w05_01 bis w05_12), nicht nötig: w05_13_01 bis _03.
### B2: Stern „sparsam“ im Level w05_12
- Quelle der Wahrheit: `LevelCatalog.has_thrifty(id)` (gecacht; liest nur die Kopfzeilen der Raumdateien, `# free: true` in irgendeinem Raum), dazu `max_stars`, `max_stars_world`, `max_stars_total` und `STARS_PER_LEVEL`. Kein `* 3` mehr im Spiel.
- `GameState.star_flags` behält drei Plätze (Tropfen bleibt der dritte), der zweite ist in w05_12 immer false. `complete_level` schreibt ihn dort nicht. `run_thrifty` läuft weiter mit (stört nicht), `par` bleibt in der Raumdatei.
- Spielstand 9 (`migrate_v8(root, origin)`): löscht `thrifty` in Level ohne den Stern; `skins_kept` bekommt jeden Skin, der mit der alten Zählung frei war und mit der neuen (und der Schwelle aus skins.json) nicht. `skin_free` beachtet `skins_kept`; `wipe` leert es. Gilt für jede ältere Version (Kette über migrate_v7; für Version 2 zählen die verfallenden Welten nicht). Sicherung `.v8.bak` wie bisher, Testspielstand ebenso (`_load` ist derselbe).
- Skins: Erste Skizze 195 -> 194 (einzige Schwelle gleich der vollen Summe).
- HUD: „Ziel: N“ entfällt in w05_12; der Titel rückt 16 px nach unten (kein Loch im Zettel). Level-Ende: zwei Plätze. Karte: zwei Sterne mittig (Plätze 0 und 2 behalten ihre Farbe, Tropfen bleibt blau).
- Notizkarte „Sterne“: „bis zu drei Sterne pro Level“.
- Umstellungen fragen mit der Schwelle von damals (`V8_STARS`: Erste Skizze 195), ob ein Skin frei war. Sonst bekäme ein Stand mit genau 194 alten Sternen die Erste Skizze geschenkt (Haupt-Agent).

### B3: Schildchen über nassem Echo weicht Inky aus
- Neue Dateien: `game/scripts/puzzle/mark_place.gd` (Lagewahl, Gleiten, Zeichnen von Zeiger und seitlichem Schildchen), `game/scripts/puzzle/figure_bounds.gd` (sichtbarer Teil eines Bildes aus den Alpha-Pixeln, Inky je Pose samt Skin-Effekten, Echo). In `echo_sprite.gd` nur die Anschlüsse in `Drops` (`place`, `_process`, `body_size`, `_draw`) und `_flash_dry`; in `rain_art.gd` `counter_size` und `draw_counter(..., shift)`.
- Lagen in fester Reihenfolge: oben (wie vorher), seitlich (zuerst die Seite, die von Inky wegzeigt), schräg oben neben Inky, unter dem Echo. Seitlich bleibt das Schildchen aufrecht, nur der Zeiger wandert an die Seite (Spitze auf dem Echo). Gewählt wird nach Kosten: Inky und außerhalb 100, andere Echos, deren Schildchen, Inkys Zähler 30, Ausgang/Tropfen/Gefahren/Schalter 5.
- Maß: sichtbare Pixel (Alpha >= 0,12) des gezeigten Bildes. Zu Inky zählen Körper und große Effekte (Wolke, Froschkopf); kleine flüchtige Teile (< 900 px², fallende Tropfen vom Umhang) nicht, sonst sprang die Lage. 3 px Rand und 0,22 s Vorausrechnung von Inkys Weg.
- Ruhig: aktuelle Lage hält, solange sie nichts verdeckt; zurück zur besseren Lage erst, wenn sie 0,25 s frei war. Gleiten (Zeitkonstante 0,06 s); springt ans Ziel, wenn es unterwegs auf Inky läge; „Bewegung reduzieren“ sofort.
- Raum: im Raster, oben bis 24 px darüber (Standardlage in der obersten Zeile), nie über dem Rand der Kopfzeile (`LevelHud.HEAD_BOTTOM` + Safe Area).
- Wurfvorschau und Inkys eigener Zähler unverändert (rufen `draw_counter` ohne `shift`).
- Nicht angefasst: Figur des Echos (Strang B).

### B2, Auslegung des Haupt-Agenten: Stern je Level
- Der Auftrag spricht vom Stern des Raums w05_12_05. Sterne gibt es im Spiel nur je Level. Die verlangten
  Folgen (Summe sinkt, vorhandener Stern verfällt, Schwelle der vollen Summe sinkt) treten nur ein, wenn
  das ganze Level w05_12 den Stern verliert. Verworfen: Raum 5 zählt nur nicht mit (Summe bliebe 195).
- Quelle ist die vorhandene Kopfzeile `free: true` des Raums. Deshalb ändert sich keine Raumdatei; `par`
  bleibt stehen, weil Solver und Prüfungen es brauchen.
- Von Kiki am 14.12.2026 bestätigt: Das ganze Level w05_12 bleibt ohne „sparsam“, die volle Summe ist 194.

## Lauf T7

### Zusammenführung (Haupt-Agent)
- Teil D ist mit Lauf S2 erledigt (Schritt 0 des Auftrags): S2 stand vollständig auf `redo/rooms`.
- `check_rooms.py`, G2: Die rissige Wand darf zusammen mit Platte und Tür eingeführt werden. Kikis Idee für w02_02_02 braucht beide.
- Echos dürfen weiter über Radiergummi und Dornen fliegen, nur die Landezelle zählt. Offen für die Regie (siehe Bericht).
- Karte `platte` bleibt auf dem alten Text. Ob dort auch der Brocken genannt wird, entscheidet Kiki.
- Im Lauf neu gebaute Räume behalten ihre IDs. Der Spielstand wird nicht umgestellt: Geschafftes bleibt geschafft.
- w04_12_05 ist durch die neue Regel einen Zug kürzer (`L L L`). Die Idee bleibt: Inky geht dem Dunkel entgegen. Raumdatei unverändert.

### Regeln

#### B1: Stufe hinauf, Reihenfolge
- Erst wird geprüft, ob die Stufe überhaupt geht: Stufe da, kein nasses Echo, Zelle über Inky und Zelle über der Stufe nicht fest. Geht sie nicht, ist es kein Zug, also auch kein Tod.
- Dann die Zelle über Inky: Ist sie tödlich, stirbt er dort. Erst danach zählt das Ziel. Sind beide tödlich, gilt der Tod über ihm.
#### B1: Was über Inky tötet
- Radiergummi, Dornen, offenes Wasser (auch über einem abgetauchten Frosch), Sperrzone, Fresser, Dunkel. Jeweils derselbe Todesgrund wie beim Hineinlaufen.
#### B1: Was über Inky nicht tötet
- Schere und offene Presse: Sie töten nach ihrer Regel nur am Ende einer Aktion. Die geschlossene Presse ist fest, dann gibt es die Stufe nicht.
- Tintensauger, Tintenfass, Tropfen, Ausgang, Riss: lösen beim Durchgang nichts aus und kosten nichts. Auch ohne Tinte tötet der Sauger hier nicht.
- Glut, Regen und Absturz gelten nur dort, wo Inky am Ende ist.
#### B1: Dunkel über Inky ist jetzt ein Zug
- Vorher galt Dunkel über dem Kopf wie eine Wand: Es passierte nichts. Jetzt steigt er hinein und stirbt, wie beim Hineinlaufen.
- Im Raum mit `end: dark` (w04_12_05) ist der Raum damit geschafft. Dadurch ist er einen Zug kürzer (4 auf 3).
#### B1: „Auch mit Schub“
- Eine Stufe mit Schub gibt es in den Regeln nicht: Klemmt der Block, ist es kein Zug. Es war nichts zu ändern. Für Schiff, Koi, Frosch, Echo und Leiter gilt die Regel.
#### B1: Antippen
- Tippt man die Stufe an, bleibt der Zug möglich, auch wenn er auf dem Weg stirbt. Das ist wie bei anderen tödlichen Zielen.
#### B4: Weiterfallen
- Der Brocken fällt durch die Lücke, bis er landet. Wasser, Sand, Radiergummi, Dornen, Dunkel und der Raumrand wirken wie bei jedem Sturz. Auf Inkys Kopf bleibt er liegen.
- Liegt direkt unter der Lücke etwas Festes, liegt er in der Lücke.
#### B4: Höchstens eine Wand je Aktion
- Das gilt je Brocken für die ganze Aktion, auch wenn ihm danach noch einmal der Boden wegbricht. In einer späteren Aktion ist es ein neuer Sturz.
#### B4: Ausnahme gestrichen
- „Steckt in der zerschlagenen Wand“ gibt es nirgends mehr. Der Brocken wiegt jetzt auch in der Lücke auf der Waage, der Koi trägt ihn.
#### B1.4: Froschbogen
- Offen für die Regie: Der Bogen streift in w03_05_03 und w03_13_03 die Ecke einer tödlichen Zelle. Vorschlag: Regel lassen, höchstens den gezeichneten Bogen ändern.

### Geschichte, Fetzen, Skinnamen

#### A1: Geschichte als Video
- `StorySequence` neu: je Bild ein `Slot` (Rand, Standbild, Video, Endbild). Das nächste Bild wird vorgeladen (Standbild, weichgezeichneter Rand, Videodatei), sein Player startet erst beim Übergang: höchstens zwei Player gleichzeitig, der alte wird nach der Blende freigegeben.
- Überblendung 0,5 s: das neue Bild blendet auf dem alten ein, der alte bleibt deckend (kein Schwarz, kein Durchscheinen). Start und Ende der Folge blenden selbst weich (Overlay über der Szene; als eigene Szene über dem Papierhintergrund, nie Schwarz).
- `einmal`: beim Ende wird das letzte Videobild aus der Textur des Players festgehalten (ImageTexture), der Player freigegeben. Tipp im laufenden Einmal-Video blendet in 0,3 s auf `NN_ende.png`.
- `NN_ende.png` (neu, mit ffmpeg aus dem letzten Videobild gezogen, 7 Stück): Das Standbild `NN.png` ist bei den Einmal-Bildern NICHT das letzte Bild des Videos (z. B. intro/01: PNG mit Faden, Video endet ohne). Der Theora-Seek geht zwar, landet aber grob; das Endbild ist verlässlich.
- `NN_klein.png` (neu, 180×312): Galerie; die großen PNGs würden je 5,6 MB Texturspeicher kosten.
- Mindeststandzeit 1,0 s je Bild, Doppeltipp-Sperre 0,35 s: ein Tipp springt ans Ende, ein zweiter gleich danach tut nichts.
- Ausfall: Ein Video, das binnen 3 s kein erstes Bild liefert oder später 2,5 s steht, gilt als gescheitert: Standbild; fehlt auch das, der alte Platzhalter. Nie hängen.
- Vollbild: 900×1560 zentriert, so groß wie möglich (720×1248 auf 9:16, Breite bestimmt). Rand: das Standbild, auf 54×94 verkleinert und dreimal mit Kasten gewischt, einmal je Bild berechnet, als „Cover“ gestreckt.
- „Überspringen“: kleine Papierpille oben rechts in der Safe Area (unten steht oft Inky). Zähler „2 / 4“ bleibt dezent oben links.
- „Bewegung reduzieren“: keine Videos, nur Standbilder (`NN.png`) mit derselben Überblendung.
- App im Hintergrund: Video hält an (Standbild bleibt), nach der Rückkehr läuft es zwei Bilder später weiter (Test: kein Sprung).
- Musik wie bisher (`Music.hold_quiet`), Videos ohne Ton.
- Geschichte-Reiter: Galerie (nur gesehene Folgen, Standbild je Bild), Antippen spielt dieses eine Bild (`StorySequence.play_frame`). Zählt nicht als gesehene Folge. Alte Bilder/Folgen (`sequences`, `textures/story`) werden nirgends mehr gelesen (grep).
#### A2: Fetzen
- Texte per Skript aus `fetzen.json` übernommen und gegengeprüft; längster hat 73 Zeichen. Reiter und Siegbildschirm brauchten keine Änderung (autowrap), Test auf 9:16, 9:20, 9:22, 3:4, 10:16.
#### E: Skinnamen
- Nur `name` in `skins.json`; Kennungen, Schwellen, Spielstand unverändert. „Gefaltete Hoffnung“ ist bei Schrift 26 248 px breit, die Karte 280: eine Zeile reicht. Siegbildschirm: „Neuer Skin: Gefaltete Hoffnung“ bricht ab 400 px auf zwei Zeilen um, Schrift gleich.

#### A1: Nachträge (Messung, Naht, Export)

- Schleifennaht gemessen (intro/04, welt3/02, welt2/01, je zwei Durchläufe): kein Leerbild (kleinste Helligkeit 0,44 bis 0,61), Inhaltssprung an der Naht 0,006 bis 0,015 (Mittel der Nachbarbilder 0,001 bis 0,010), Bildabstand an der Naht höchstens 56 ms gegenüber 33 ms im Takt. Die Naht verliert ein bis zwei Bilder (Godot springt auf 0), wirkt aber nicht als Ruck. Am PC bewertet, nicht am Handy.
- Messung am PC (Ryzen 7 8845HS, RTX 4060, 3 Läufe × 5 Fälle, nebenher 4 bis 6 Godot-Prozesse, 16 bis 38 % CPU gesamt): ein Video 0,15 bis 0,25 CPU-Sekunden je Videosekunde (mehrere Kerne), zwei Player 0,31 bis 0,37; Arbeitsspeicher +13 bis +17 MB je Video, +30 bis +33 MB mit zwei Playern; Ladezeit bis zum ersten Bild 10 bis 16 ms; Bildzeit p99 25 bis 31 ms bei VSync 60 (Ruhe 22 bis 25 ms, Nebenlast). Handy ungeprüft.
- Skip-Knopf und Zähler rücken auf 48 px vom oberen Rand (der Flow-Test verlangt 48 px Randabstand); in der Safe Area kommt der Gerätewert dazu.
- Fokusverlust pausiert das Video nur auf dem Handy (`OS.has_feature("mobile")`); am PC lief sonst jedes Test-Fenster im Hintergrund an.
- Export: Probe mit `--export-pack` und einer vorläufigen Kopie der Vorgaben (include_filter und exclude_filter wörtlich aus dem Hauptordner, danach gelöscht). Die `.ogv` und die `_ende`/`_klein`-Bilder stehen im Pack. Der Filter braucht keine Ergänzung, da `all_resources` die Videos mitnimmt und der Ausschluss `textures/geschichte` nicht trifft.
- Gefunden: Bei den sieben Einmal-Videos ist `NN.png` nicht das letzte Videobild (intro 1 bis 3, welt1/03, welt4/03, finale 03 und 04, PSNR rund 22 dB). Darum `NN_ende.png` (letztes Videobild).

#### A1: Nacharbeit (Rand, Laden)

- Rand weich: Video, Standbild und Endbild laufen dort, wo der Rand mindestens 24 px breit ist, über 80 Szenenpixel in den Rand aus (kleiner Canvas-Shader, Alpha). Auf 9:16 (Rand 16 px) kein Shader.
- Laden: Standbild, Endbild, Video und Rand per `ResourceLoader.load_threaded_request`. `prepare()` baut danach nur die Knoten auf. Der Rand ist vorberechnet (`NN_rand.png`, 54×94, zusammen 140 KB) statt im Hauptthread gerechnet.
- Messung `prepare()` im Hauptthread, 20 Bilder × 3: vorher Median 51,8 ms, schlechtester 58,1 ms; nachher Median 0,2 ms, schlechtester 0,8 ms. Größte Lücke zwischen zwei Bildern beim Zuschauen 60 ms vorher, 33 ms nachher.

### Tempo und Reihenfolge

#### B2: Ein Wert für Inkys Tempo
- `LevelAnimator.INKY_TEMPO = 1.5` (Dauer mal 1,5 = ein Drittel langsamer). Alle Zeiten Inkys leiten sich ab: Schritt, Beschleunigung, Stufe, Leiter, Fall, Waagefahrt, Abrutschen, Koi, Froschflug und Anstoßen (`PaperArt.KOI_TIME`, `FLING_TIME`, `IMPACT_TIME`).
- Würfe, Wind und Bögen eines geworfenen Echos über einen Frosch bleiben wie vorher (die Bögen rechnen INKY_TEMPO heraus).
- Geschobene Blöcke und nasse Echos gleiten im Schritt Inkys mit (nicht mehr 0,05 s voraus). Die Fracht einer Waage fährt mit Inky und Schale in `SCALE_TIME`.
- Füße: Der Laufstreifen zeigt nur etwa 60 px Weg je Zyklus. Rutschfrei geht daher nicht ohne neuen Streifen; das Bildtempo folgt jetzt der Schrittzeit (ein Zyklus = 3 Schritte), Stand davor überholt, siehe Nachtrag „Füße am Weg“.
#### B3: Reihenfolge nach einer Landung
- Allgemein über die Ereignisliste: Auslöser (statue, fill, suck, step, ...) und danach Folgen (fall, obj_fall, scale_ride, ember). Vor der ersten Folge wartet die Darstellung auf Landung/Abheben, gedrückte Platte, Tür/Faltboden; Objekte und Schalen halten ihren Fall (`RoomView._gate`). Regeln, Ereignisse, Zustand unverändert.
- Warten nur, wenn etwas folgt; sonst keine Verzögerung. Türen/Faltböden folgen der Platte um 0,15 s auch ohne Fall (ohne die Eingabe aufzuhalten).
#### B4: Brocken und rissige Wand
- Der fallende Brocken fällt bis auf die Wand, sie bricht, er fällt durch die Lücke weiter (`_crack_stops`). Die Aktion endet erst, wenn er liegt; die stumme Szene `w2_risswand` kommt danach.
- Karte `risswand` Text angepasst, Karte `platte` nennt den Brocken. Kartenbilder unverändert (zeigen den Brocken nicht in der Lücke).
#### B2 (Nachtrag): Füße am Weg
- Das Laufbild hängt am zurückgelegten Weg, nicht an der Zeit: Phase = Weg / Zyklenlänge, `LevelAnimator._foot_phase()` setzt je gezeichnetem Bild `frame` (Sprite steht auf `speed_scale 0`). Zyklenlänge = 84 Streifen-Pixel mal Sprite-Skalierung (59,7 px, 0,83 Zellen); `foot_cells` (static, 0 = so) lässt Vergleiche mit anderen Längen zu.
- Bilder entfallen von selbst, wenn der Streifen sonst schneller als 60 Bilder/s liefe (je gezeichnetem Bild wird nur eine Phase gezeigt). Neue Streifen: keine.
- Gemessenes Verhältnis Weg je Zyklus zu Schrittlänge des Streifens: 1,11 (Messung am laufenden Sprite, Auflösung 1 Bild; rechnerisch 1,0). Vorher 9,6 bis 14,8.
#### B4 (Nachtrag): Brocken, der durch die Lücke ins Nichts fällt
- `crack` mit `fall` und `gone`: Der Brocken bleibt bis zu seinem Ereignis stehen (`RoomView.hold_boulders`), `_crack_fall_gone` lässt ihn in die Kante rutschen, bis auf die Wand fallen, die Wand bricht, er fällt weiter bis `to` und blendet aus. Vorher blendete er am Startort aus, bevor er sich bewegte. Getestet in `wut_view_test` mit Dornen, Wasser und Raumrand.
#### B2/B3 (Nachtrag): Schildchen und Eile
- `mark_place.gd`: Die Geschwindigkeit für die Vorausrechnung kommt vom Knoten Inkys, nicht von der Mitte seines sichtbaren Bildes (das Laufbild folgt jetzt dem Weg, die Mitte spränge von Pose zu Pose). LOOK und HOLD wachsen mit INKY_TEMPO, und das Schildchen kehrt nur zurück, wenn Inky auch einen Schritt weiter nicht hineinliefe (`_calm_for_return`). Grund: `regen_anzeige_view_test` meldete Flackern, seit Inky langsamer geht.
- `level_animator.gd`: Der Abgleich von Platten und Türen bei laufendem Wurf der vorigen Aktion geschieht vor dem Staffeln der neuen (sonst hielte die neue Warteschlange die Tür zurück). `echo_anim_test` "eilig" ist damit wieder grün.
- Test `t7_ablauf_view_test` Teil 3 stellt "Bewegung reduzieren" am Ende über `set_setting` zurück, weil ein fertiges Level die Einstellung in den Spielstand des Laufs (APPDATA) schreibt; vorher steckte das `new_view_test` an (Wind: 0 Wellen).

### Übergänge

#### B5: Farbe der Tinten-Blende
- Die Blende ist ein Tintenfleck (Shader `scene_ink.gdshader`), kein Schablonenkreis: Lappen am Rand, Feinrauschen, Tropfnasen nach unten, dunklerer Tintenrand, Spritzer davor. Er wächst vom letzten Berührpunkt aus (sonst unten Mitte) und zieht sich zum selben Punkt zurück. 0,24 s zu, 0,26 s auf, zusammen 0,5 s ohne Ladezeit.
- Farbe nach der Welt, in die man geht (`WorldInk`): W1 Graphitblau, W2 Siena, W3 Blaugrün, W4 Regengrau, W5 gebrochene Tusche. Nie Schwarz (Helligkeit mindestens 0,17), kein Rot, kein Gelb. Menüs (Titel, Einstellungen, Skins, Bildfolgen, Weltkarte): Papier des Titels mit blaugrauem Tintenrand.
- Level zur Karte: Farbe der Welt des Levels, das man verlässt (die Karte zeigt dieselbe Welt).
- „Bewegung reduzieren“: keine Form, nur Überblendung in derselben Farbe (0,12 s zu, 0,16 s auf).
- Die Raum-Wischer der Welten bleiben. `InkWipe` (W1, W5) war fast schwarz (0,078): jetzt die Tinte der Welt. `ScrollWipe.GROUND` (W2, Holz hinter der Rolle, 40/26/14) war fast schwarz: jetzt 104/72/42. FoldWipe (Papier) und RainWipe (Regengrau) waren nicht schwarz und sind unverändert.

#### B5: Ladebildschirm
- Kommt, wenn nach 0,25 s noch nicht alles geladen ist; einmal gezeigt mindestens 0,4 s. Papier in der Weltfarbe, Inky (getragener Skin) läuft klein auf der Stelle, fünf Tintentropfen füllen sich nach dem Lade-Fortschritt.
- Szene und Beigaben laden im Hintergrund (`ResourceLoader.load_threaded_*`): bei Level und Karte zusätzlich das Thema der Welt samt Bildern und der Lauf-Streifen von Inky. Die Beigaben werden bis zum nächsten Wechsel gehalten, damit `load()` sie aus dem Zwischenspeicher bekommt. Schlägt das Laden fehl, lädt `change_scene_to_file` wie vorher; ein fehlender Pfad hängt nichts.
- Doppel-Tipps: Das Overlay frisst Eingaben, ein zweiter `change_scene` während eines Wechsels zählt nicht.
- Der Aufbau (`_ready`) einer Szene bleibt ein Block von 40 bis 120 ms im Moment des Wechsels; er liegt hinter der vollen Tinte. Ich habe `puzzle_level.gd` nicht zerlegt (Strang T und andere arbeiten daran), nur das Vorladen verkürzt ihn (Karte vorher 110 bis 160 ms, nachher 35 bis 75 ms).

#### B5: Start und Rückkehr
- `boot_splash`: Papierfarbe, kein Bild. Löschfarbe des Fensters ebenfalls Papier (vorher Godot-Grau, in der Messung Helligkeit 0,30 vor dem ersten Bild).
- Rückkehr aus dem Hintergrund (nur Handy, `NOTIFICATION_APPLICATION_RESUMED`): ein Papierschleier in der Farbe der Welt deckt die ersten Bilder und blendet in 0,28 s aus. Auf dem Desktop nur simuliert; ob er auf dem Handy die schwarzen Bilder des Betriebssystems verdeckt, ist nicht geprüft.

#### B5: Messung
- `tools/dev/wechsel_mess.gd` (Fenster, echtes Tempo) liest nach jedem Zeichnen das Bild aus (36×64). Schwarzes Bild = mindestens 85 % der Fläche dunkler als 0,14. Der erste Aufruf je Prozess ist „kalt“ (Schrift und Theme der Vorbereitung sind schon geladen, die Szene des Wechsels nicht), die weiteren „warm“.
- Die Messung bremst etwas (Auslesen jedes Bildes), vorher und nachher gleich.

### Räume w01_06

#### B1: Level Radiergummi (w01_06) neu, drei Gedanken
- Raum 1: Auf der Seite, von der du kommst, klebt der Radiergummi dort, wo du stehen müsstest. Unter ihm hindurch, von drüben hinauf. Der Schacht am Start ist weg.
- Raum 2: Die geschlossene Tür ist hier keine Stufe (Level 4 hat das Gegenteil gelehrt): Die Stufe führt in den Radiergummi. Das Gewicht kommt hinter Inky auf die Platte, er geht flach durch die Tür.
- Raum 3 (zweite Fassung): Die Tür liegt im Boden. Erst ist sie das Loch, durch das Inky hinaufkommt, dann trägt sie seine letzte Stufe. Der Radiergummi verhindert, dass das Gewicht auf der Platte selbst als Stufe dient.
- Raum 3, erste Fassung verworfen: Der Pflichtwurf flog im Bild durch den Radiergummi, und das Echo überlebte. Maßstab jetzt: Die gezeichnete Flugbahn kreuzt in keiner Minimallösung und keiner kürzesten Tropfenlösung eine Radiergummi-Zelle.
- Der alte Gedanke „Falltür verklemmen“ ist nicht mehr dabei. „Die Tür schließt sich und trägt die Stufe“ ist in Raum 3 wieder da, jetzt nach dem Aufstieg durch dieselbe Tür.
- Die neue Stufenregel ist in Raum 2 die Falle, nicht in Raum 1: Im Lehrraum stirbt man nur, wenn man sichtbar in den Radiergummi hineingeht, hineinsteigt oder hineinfällt.
- Der Tropfen liegt jetzt in Raum 3 (vorher Raum 2).
- Der Ausgang von Raum 1 hat Boden. Der Tipp `ausgang_luft` erscheint darum nicht mehr zusammen mit der Karte `radierer`, sondern erst in Raum 2.
- Verworfen: Ausgangszellen, durch die der Weg einer Stufe führt. So war es im alten Raum 3 (Stufe von 4,2 über 4,1 = Ausgang). Beim neuen Raum 3 liegt der Ausgang darum bei (8,1) statt (7,1): Sonst führten 264 von 324 kürzesten Tropfenlösungen durch ihn hindurch.

### Raum w01_13_03

#### B1: w01_13_03, der Tropfen liegt jetzt über dem Schacht

- Der Tropfen rückt von (3,1) nach (1,2). Sonst ist am Raster nichts geändert.
- Grund: Nach (3,1) kam Inky nur über eine Stufe unter dem Radiergummi (4,1). Dort stirbt er seit Lauf T7.
- Neuer Gedanke: Inky wirft ein zweites Echo in den Schacht. Vom Turm aus läuft er nach links über die Kante und holt den Tropfen im Fallen. Danach holt er das obere Echo zurück und löst den Raum wie gewohnt.
- Hauptlösung, Merksatz, Falle und alle Texte im Bauplan bleiben.
- Von allen leeren Zellen ist (1,2) die einzige, auf der der Tropfen bei unverändertem Raster erreichbar ist und nicht als bloßer Umweg gilt.

### Raum w02_02_02

#### B4: w02_02_02 neu um Kikis Tür-Idee

- **Deutung:** Die Stelle ist die rissige Wand. Der Brocken wird von links über die Kante gestoßen, fällt, zerschlägt sie und fällt
  weiter bis auf die geschlossene Tür darunter. Dort liegt er sichtbar. Inky springt ihm nach, landet auf ihm, steigt links hinunter
  und stößt ihn von links auf die Platte. Die Tür geht auf, Inky fällt durch sie zum Ausgang. Der Brocken liegt am Ende auf der Platte.
- **Die rissige Wand ist zugleich Boden eines Gangs**, den Inky zu früh erreichen kann (die Falle). Sie trägt ihn. Wäre dort Luft,
  bräuchte der Raum weder Brocken noch Echo. Darum ist sie keine Kulisse.
- **Die Platte liegt eine Zelle tiefer als die Tür-Oberseite, unter einer Decke.** So kann kein Wurf sie treffen, solange der Brocken auf
  der Tür liegt. In der offenen Fassung stand der Brocken nach einem tödlichen letzten Wurf auf die Platte einen Moment über der offenen Tür.
- **Art des Irrwegs:** „richtung“ statt „umdeutung“ (hinunter statt oben herum).
- **G2:** Die rissige Wand wird hier zusammen mit Platte und Tür eingeführt (beide aus Welt 1 bekannt). Kikis Idee verlangt das.
  `G2_REQUIRES["risswand"]` in `check_rooms.py` muss dafür `{"boulder", "platte", "tuer"}` heißen (macht der Haupt-Agent).

### Raum w02_03_03

#### B1: w02_03_03 „Dornen 3“

- Der linke Boden liegt eine Zelle höher, die rechte Hälfte rückt eine Spalte nach rechts, der Ausgang steht in der Randspalte (wie in w02_04_02). Größe 10x5 und der Dorn auf (4,2) bleiben.
- Idee gleich: Brocken liegen lassen und von der Leiter über ihn hinweggehen. Der Irrweg endet weiter im Dorn auf (4,2): Der gestoßene Brocken fällt hinter die Kante, wer über ihn geht, läuft auf Dornenhöhe.
- Verworfen: nur den Gang um eine Zelle verlängern (`#H..^....E` / `#SO...#~~#`). Das wäre die kleinere Änderung, aber ohne den Dorn bleibt dort die Lösung Zug für Zug gleich (Kulisse). Das galt auch für den alten Raum.
- Der Merksatz „Unter dem Dorn steigt niemand“ ist ersetzt: Der richtige Weg führt jetzt unter dem Dorn hindurch.

### Raum w02_04_03

#### B1: w02_04_03 (Wüstenwind 3), ein Dorn weniger
- Geändert ist eine Zelle: Der Dorn direkt vor dem Ausgang, (7,1), entfällt. Der Dorn (6,1) bleibt.
- Die Lösung ist Zug für Zug die alte. Der letzte Schritt, die Stufe von (7,2) zum Ausgang (8,1), führt jetzt durch freie Luft.
- Die Falle hält durch die neue Regel: Rollt der Brocken ungebremst bis (7,2), müsste die Stufe auf (6,2) stehen, genau unter dem Dorn.
- Im Bauplan sind `irrweg` und `strafe` an den einen Dorn angepasst. Merksatz, `gedanke` und `art` bleiben.
- Verworfen: zwei Dornen um eine Zelle nach links, (5,1) und (6,1), oder ein Dorn auf (5,1). Beides ist lösbar, verlangt aber einen
  Zug mehr: Die Bremse muss man dann von oben zurückholen. Das wäre ein zweiter Gedanke im Raum.

### Raum w02_08_01

#### B1: w02_08_01 „Gleichgewicht 1“, kein Anstieg mehr unter dem Dorn
- Der alte Weg stieg von der eigenen Schale auf den Absatz (4,3), genau durch den Dorn (3,3). Jetzt führt ein ebener Schritt vom Rücken des Echos an eine Leiter (4,4), und erst von ihr geht es hinauf.
- Unter der Leiter liegt ein zweiter Dorn (4,5). Ohne ihn (Wand oder Luft) käme Inky auch ohne Echo an die Leiter, und die Idee wäre weg.
- Warum eine Leiter: Inky steht auf der Schale mit Echo bei y=4, ohne Echo bei y=5. Ein fester Boden auf y=4 ist von beiden aus zu erreichen. Höher geht es nur durch den Dorn. Es braucht also etwas, das ohne Boden trägt.
- Suche über alle Änderungen von einer Zelle und fast alle von zwei Zellen (Zeichen . # ^ ~ H a): Nur Leiter (4,4) mit Dorn oder Pfütze (4,5) trägt die Idee. Gewählt ist der Dorn, er lässt sich nicht füllen.
- Der Tropfen liegt jetzt in einer Nische oben rechts (4,1). In die alte Nische links führte nur eine Stufe unter dem Dorn. Sie ist zugemauert, damit sie nicht lockt.
- Leiter und Dornen sind seit w02_01 und w02_03 bekannt, nichts Neues.

### Raum w03_07_02

#### B1: w03_07_02 (Seidenpapier 2), Deckendornen weg, Papier über der Grube
- Beide Deckendornen (2,1) und (3,1) entfallen. (3,1) lag genau auf der Stufe von (3,2) nach (4,1). (2,1) war auch vorher ohne Aufgabe: Ohne ihn bleiben Lösung, Länge und par gleich, es entsteht keine Abkürzung.
- Die Wand (4,2) über der Dornengrube ist jetzt Seidenpapier. Grund: Nähme man das alte Papier (6,2) weg, blieben Lösung, par und Länge gleich, es war also Kulisse. Jetzt trägt Papier den Weg: Ohne Papier ist der Raum unlösbar.
- Die Lösung bleibt dieselbe wie vorher, Zug für Zug. Neu ist nur ein zweiter falscher Wurf: Wer das Papier über den Dornen zerreißt, kommt nicht mehr hinüber.
- Merksatz: „hinter dem Ausgang“ statt „neben“, weil jetzt auf beiden Seiten Papier liegt. Und man landet eine Stufe unter der Tür, nicht auf ihrer Höhe (das stimmte schon vorher nicht).
- Verworfen: nur (3,1) freimachen (eine Zelle, lösbar, aber Papier bleibt Kulisse); (2,1) als Dorn behalten (ohne Aufgabe, bläht nur die verlorenen Würfe auf); zusätzlich Papier über dem Ausgang (5,2) (Abkürzung: par 1, Länge 8).

### Raum w03_08_02

#### B1: w03_08_02 „Schnipp“, Dornen weg
- Geändert ist eine Zelle: Die Dornen in (3,3) sind Luft. Sie hingen direkt über dem Start, und der zweite Zug (Stufe auf das eigene Echo) führt durch genau diese Zelle.
- Die Dornen waren Kulisse: Auch nach den alten Regeln ändert ihr Wegfall weder Lösung noch Länge (11), par (2) oder Zahl der Minimallösungen (1). Es entsteht keine Abkürzung.
- Die Falle bleibt: das Echo in die Schere, (4,4), ist eine Sackgasse; gleich in die Grube steigen ist der Tod.
- Keine Dornen an anderer Stelle: Jede freie Zelle einzeln probiert. Der Raum wird entweder unlösbar, oder Lösung, Länge und par bleiben gleich (Kulisse).
- Zwei Wörter im Bauplan stimmen jetzt genauer: Das erste Echo liegt „neben dir unter dem offenen Faltboden“ (dort ist keine Mulde), und es stirbt, wer „gleich“ in die Grube steigt (nach einem Wurf ist die Schere offen). Merksatz unverändert.

### Raum w03_09_02

#### B1: w03_09_02 (Gegenwind 2), die Lücke hinter den Dornen
- Geändert sind drei Zellen: (5,4) Wand wird Lücke, (6,4) Grube wird Wand, (4,7) Wand wird Luft (die Kammer ist unter dem Papier eine Zelle tiefer). Größe, Start, Ausgang, Dornen, Schere, Papier und obere Hälfte bleiben.
- Inky steigt erst hinter den Dornen hinauf, von (5,4) durch die freie Zelle (5,3) auf den Absatz (6,3). Vorher stieg er von (4,4) durch den Dorn (4,3).
- „Ziel auf die Dornen“ bleibt und trägt jetzt beide Hälften: unten dreht der Wurf den Takt, oben stapeln zwei Würfe auf die Dornen die Treppe zum Ausgang.
- Die neue Regel ist die zweite Falle: Wer unter den Dornen auf das Echo in der Lücke steigt, stirbt in ihnen.
- Warum die tiefere Kammer: Mit der alten Kammer könnte man vom gefallenen Echo aus wieder in die Lücke steigen, der Irrweg wäre dann nur ein Umweg.
- Verworfen: nur den rechten Dorn weglassen (lösbar, aber man zielt dann nicht mehr auf Dornen); ein Raum mit 9 Spalten, der die Grube rechts behält (Länge 14 bis 15, 694 bis 856 Zustände, vom Irrweg her noch lösbar).

## Lauf T8

Keine Regel und kein Raum geändert. Musik, gezeichnete Flugbögen, Füße, eine Karte, kleinere Standbilder.

### Teil A: Musik der Bildfolgen
- Stücke nach `game/audio/geschichte/<folge>.ogg`; Schleife und `loop_offset` stehen in den `.import`-Dateien (aus den json). `musik.py` und `vorschau/` nicht im Repo.
- `Music` (Autoload) hat drei Rufe: `story_begin` (Folge öffnet: Stück threaded laden, Weltmusik in 0,3 s aus), `story_start` (erstes Bild steht: `picture_shown` des ersten Slots, auch Standbild bei Ausfall und „Bewegung reduzieren“), `story_end` (in 1,5 s ausblenden, danach die Weltmusik zurück). `hold_quiet` bleibt nur für den Abspann.
- Was die Weltmusik danach spielt, merkt sich `Music` selbst (`_ctx`): `play_world`/`play_menu` während der Folge ändern nur diese Merkung; sie wirken erst nach der Ausblendung, genau einmal. Dadurch schneidet ein Szenenwechsel die Ausblendung nicht ab (der Tween gehört dem Autoload).
- Zwei Folgen-Spieler: beginnt eine neue Folge in der Ausblendung, geht das alte Stück in 0,15 s aus.
- Fällt eine Folge aus dem Baum, ohne dass „Überspringen“ lief, ruft `_exit_tree` `story_end`.
- Das Stück ignoriert `Music.silence` (Stille der Räume): Im Finale ist der letzte Raum der Welt 5 still; die Folge darüber soll trotzdem klingen. Regler, Stummschaltung (Regler 0) und Ducken wirken am Bus. Pause im Hintergrund hält das Stück zusammen mit dem Video an.
- Galerie: Einsatz bei `Story.music_offset` (Summe der `dauer` davor). Danach kehrt die Menümusik zurück.
- Videoposition im Moment des ersten Bildes ist 0,000 s, darum startet das Stück bei genau dem Offset ohne Korrektur.
### Teil B5: WebP
- Alle 67 PNG-Importe unter `textures/geschichte/` (inkl. `_ende`, `_klein`, `_rand`): `compress/mode=1`, `lossy_quality=0.9`. Quellen und Pfade bleiben.
- Importierte Dateien vorher 21,58 MB, nachher 2,51 MB (-19,07 MB, Ziel 12 MB erreicht). Die APK selbst habe ich nicht gebaut.

### Bögen und Füße 1: Ausweichen nach unten als Rückfall
Der Auftrag sagt "nach oben". Stacheln hängen aber von der Decke. Wo oben keine Bahn frei ist, wird nach unten gesucht. Wo beides nicht geht, bleibt die alte Bahn. Neu in Runde 2: erst alle senkrechten Beulen, dann (nur bei "bleibt") geneigte Beulen nach oben (15, 30, 45 Grad nach links und rechts), siehe A3.

### Bögen und Füße 2: Gefahr = sichtbare Pixel (Runde 2, ersetzt Kasten und Kreis)
Gemessen wird mit den sichtbaren Pixeln (Alpha >= FigureBounds.ALPHA) des Bildes, das an dieser Stelle der Bahn wirklich gezeichnet wird, gegen die sichtbaren Pixel der Gefahr (alle Bilder des Streifens vereinigt; Schere = die Schere, nicht die rote Schraffur). Je Bild eine Maske aus Spalten von 3 px mit oberstem und unterstem sichtbaren Pixel (`ArcMask`, Quellpixel im Abstand 2). Inky: Sprungbild nach Zeit (Bild = (0,03 s + u * Flugzeit) * fps, plus ein Bild davor und danach), gespiegelt nach Blick, an der Lage des Sprites im Flug (Ruhelage + FROG_DROP 23 px, weil Inky auf dem Frosch einsinkt). Geschoss: alle Bilder von `ink_shot`, in 15-Grad-Stufen gedreht, bei Flug nach links vertikal gespiegelt. Ganze Zelle gelten `f`, `z` (nur wenn kein Streifen), dunkel, Fresser. Eine Überlappung unter 1 px (Rasterrauschen der Spalten) zählt nicht als Berührung.

### Bögen und Füße 3: Form der Bahn
Alte Bahn plus glatte Beule h*u^p*(1-u)^q (13 Formen, Spitze 0,35 bis 0,65), an beiden Enden null; ist `sx` gesetzt, wandert die Beule seitlich um sx*Ausschlag mit (schräg). Start, Landung, Zeit, Ereignisse unverändert. Mit h = 0 bitgleich zur alten Bahn (Test). Geplant wird eindimensional: Die Beule verschiebt nur senkrecht, daraus ergeben sich je Probe gesperrte Verschiebungsintervalle; die kleinste freie Höhe je Form kommt aus einem Sweep, kein Probieren. Schräge Beulen werden Stück für Stück an der wirklichen Bahn geprüft (nur wenn senkrecht nichts geht).

### Bögen und Füße 4: Wandregel (Runde 2)
Keine neue Wandzelle (höchstens 1 px Rasterrauschen), eine schon berührte Zelle höchstens 5 px tiefer als die alte Bahn. Tiefe = kleinere der Überlappungen von Bild und Wandzelle (breit, hoch), je Zellspalte. Sonst gilt der Kandidat nicht.

### Bögen und Füße 5: Fallen (Schere, Presse) bei Wurf und Rückflug
Die alte Bahn darf sie streifen (das war schon so, sie sind bei Wurf kein Tod), die neue darf sie nicht NEU streifen (`trap_mode` 1). Froschflüge zählen sie wie Tödliches (`trap_mode` 0). Test: w03_09_02, `falle_neu` im Scan: 0 Fälle.

### Bögen und Füße 6: Ausnahmen
Tödliche Landezelle und eigene Zelle des Echos beim Rückflug zählen nicht. Gefüllte Wasserzellen sind nicht tödlich. Rückflüge aus dem Raumausgang (ohne `before_state`) und Tests, die `anim.play` direkt rufen, behalten die alte Bahn. Die ersten und letzten zwei von 64 Proben zählen bei der Gefahr nicht (dort lässt sich nichts verschieben).

### Bögen und Füße 7: Froschflug (B3)
`ShotArc.frog_point` = `PaperArt.flight_point` plus Beule auf den Teilstrecken, Landezelle und Zeiten gleich. Gilt für Inky, Echos (Phase 3), Objektflüge (`_frog_dodge`) und die Vorschau. Vorschau und Flug rechnen auf denselben Punkten (Zellboden), mit demselben Zustand und demselben Plan; die Vorschau zeichnet dieselbe Beule über den Zellmitten und plant einmal je Wurf (Zwischenspeicher), nie je Bild. Test: `t8_bogen_view_test` vergleicht die Beule von Vorschau und Flug in w03_13_03.

### Bögen und Füße 8: B1
`foot_cells = 2.0`, `INKY_TEMPO` bleibt 1,5. `t7_tempo_view_test` prüft das Verhältnis 2*CS / Schrittlänge auf **20 %** (nicht 10 %): Die Schritte laufen auf dem Bildraster der Lauf-Animation (20 fps), die Schrittlänge schwankt dadurch bis etwa 15 %. (Der Eintrag stand vorher irrtümlich auf 10 %.)

### Bögen und Füße 9: B4
`platte`: "Die Tür ist offen, solange Inky, Echo, Block oder Brocken daraufdrückt." (11 Wörter). Karte passt auf 360x640, 360x800, 540x960, 768x1024.

### Bögen und Füße 10: Rechenzeit (Runde 2)
Masken einmal je Bild und Skin (Cache), beim Betreten eines Raums vorgewärmt, ein Schritt je Bild (`_warm_arcs`). "Grob vor fein": Liegt keine Gefahrenzelle innerhalb 64 px der Bahn, ist der Plan sofort "frei". Plan je Wurf einmal. Nur Geschoss-Bahnen werden nach dem Fund an der wahren Drehung noch einmal geprüft (`_verify`). Zahlen im Bericht (boegen.md).

### Bögen und Füße 11: Funde beim Nachmessen (Runde 2)
- `ArcMask.box` lieferte leere Masken (Packed-Array-Kopie): `f`, dunkel, Fresser und Objektflüge zählten nicht. Behoben.
- Der Zwischenspeicher der Szenen (`context`) hängt an der Nummer der Raumdaten, die neu vergeben wird; die Szene hält jetzt die Daten fest.
- Der Scan hatte Inky mit dem Ruhe-Sprite gemessen (23 px zu hoch). Behoben: Lage = Ruhelage + FROG_DROP, Bilder nach Zeit.
- Haupt-Agent: Schräge Beulen nur noch beim kleinen Geschoss. Für Inkys Figur fanden sie in keinem Raum etwas, kosteten aber bis 43 ms (jetzt höchstens 1,6 ms). Ergebnis über alle 30 939 Pläne gleich. Alle betroffenen Bahnen der Lösungen planen in höchstens 3 ms; teurer (bis 23 ms am PC) sind nur 59 mögliche Würfe außerhalb der Lösungen.

### Zusammenführung (Haupt-Agent)
- **Ausweichen nach unten:** Der Auftrag sagt „nach oben“. Wo Dornen an der Decke hängen, ist oben Wand, dort geht der Bogen unter den Spitzen durch (w03_09_02, w03_11_01). Das alte Bild zu behalten hätte das Echo sichtbar durch die Dornen fliegen lassen.
- **Zwei Bögen bleiben:** Inkys Froschflug in w03_05_03 und w03_13_03. Ohne Wand geht es nicht, der Auftrag lässt den alten Bogen dann stehen.
- **Galerie:** Die Musik setzt dort an der Stelle ein, die zum angetippten Bild gehört, nicht am Anfang des Stücks.
- **Höhepunkte:** Die Bilder blättern weiter nur auf Tipp, die Musik wartet nicht auf sie.
- **WebP:** Die PNG-Quellen bleiben im Repo, umgewandelt wird beim Import. Kein Pfad ändert sich.

## Lauf W1

Auftrag `AUFTRAG_WELT1.md`: neuer Hintergrund für Welt 1, Levelauswahl auf Heftseiten, korrigierte Musik
der Bildfolgen, Ausweichbögen im Voraus geplant. Keine Regel und kein Raum geändert.

### W1-K1: Raum-Hintergrund als eine Ebene
- `WorldTheme.room_background` (neu), in `world_1.tres` gesetzt. `LevelBackdrop` baut dann nur dieses Bild:
  cover, mittig, ohne Parallaxe. Mittel-, Vorder- und Boss-Ebene von Welt 1 werden nicht mehr gebaut.
- Die alten Ebenen liegen in `game/textures/_archive/welt1_alt/`. Damit fehlt im Abschlussraum w01_12 auch die
  Silhouette des Tintenfressers (sie war Teil der Boss-Ebene mit den Ecken-Klecksen).
- Die halben Zeichnungen (`HalfDrawing`, Lauf T6) bleiben über dem neuen Grund, mit ihrer leichten Parallaxe.
- `w02_13_01` (`look: 1`) bekommt das neue Bild mit, weil es das Thema von Welt 1 nimmt.
- `background` bleibt in `world_1.tres`: die Weltkarte (Übersicht) nimmt ihn noch. Nicht geändert, nur gemeldet.

### W1-K2: Seiten der Levelauswahl
- `MapPages` zeichnet eine Seite je Level (auch Abschluss, Bonus, gesperrt) in einem Knoten über dem Untergrund und
  unter allem anderen. Alle Seiten liegen unter allen Klecksen, darum verdeckt nie eine Seite einen Klecks.
- Seite, Versatz und Drehung aus einem Hash der Level-Kennung (FNV-1a). Nachbarn im Pfad bekommen nie dieselbe Seite.
- „35 bis 40 % der Bildschirmbreite“ gilt für die deckende Fläche der Seite (ohne Schattenrand): fest 37 %.
- Die Prüfung rechnet mit dem größten möglichen Inhalt (alle drei Klecksbilder, drei Sterne, Inky), damit die
  Seite nicht mit dem Spielstand wandert. Rand gegen die deckende Fläche (Alpha ≥ 250), ≥ 24 px bei 720 Breite.
- Die Bonus-Seite erscheint erst mit dem Bonus, damit sie ihn nicht verrät.

### W1-D1: Musik
- Sechs Dateien unverändert aus dem Auftrag, `loop_offset` 46/36/32/32/38/50.
- Befund für die Regie: Nur `intro` ist im Bildteil Probe für Probe gleich. welt1 bis welt3 weichen ab 20/15/15 s,
  welt4 und finale von Anfang an in der Wellenform ab, die Lautstärkekurve stimmt überall (0,992 bis 1,0). Abbruch
  und Glocke liegen an derselben Stelle. Trotzdem wie verlangt eingebaut.

### W1-D2: Ausweichbögen im Voraus
- Planung in Schritten auf dem Hauptfaden (`ShotArc.PlanJob`, `ArcMask.*Job`), kein Thread: Szene, Sprites und
  Masken-Speicher sind nicht gesperrt. Nur `Texture2D.get_image()` (im Fenster beim ersten Mal bis 35 ms, nicht
  teilbar) läuft im `WorkerThreadPool`, und nur innerhalb von `ArcPlans.tick`.
- `ArcPrefetch` spielt nach Betreten und nach jedem Zug alle Aktionen auf Kopien durch und fragt die Pläne an.
  Durchspielen und Planen teilen sich 2 ms je Bild.
- Fehlt beim Wurf der Plan, fliegt sofort der alte Bogen. Zeigte die Vorschau den alten Bogen, fliegt auch der alte.
- Geplant wird von Inkys Hand in Ruhe, geflogen von der wirklichen Hand (bis etwa 2 px Unterschied am Anfang).
- Speicher leer bei Raumwechsel, Neustart, Rückgängig, Tod, Verlassen. Skin-Wechsel braucht es nicht: ein Skin
  tauscht nur das Material, die Figur-Bilder und damit die Masken bleiben gleich.

## Lauf N1

### Strang K: Neue Weltkarte
- Die Übersicht ist jetzt `OverviewCanvas` in `game/scripts/ui/overview_canvas.gd` (vorher innere Klasse in
  `world_map.gd`; `world_map.gd` verliert sie samt `WORLD_PX`, `_cover`, `draw_glow` bleibt für die Levelkarte).
  Sie liegt als Inhalt in einem `MapScroll` (ganzer Schirm, nicht mehr im sicheren Bereich; der Hintergrund läuft
  bis zum Rand). Alles hängt an Bildkoordinaten 1080x1920: `s = max(Breite/1080, Höhe/1920)` (füllt die Breite;
  ist der Schirm schmaler als 9:16, füllt es die Höhe und `ox` beschneidet beide Seiten gleich). Auf 3:4 (Bühne
  960x1280) ist der Inhalt höher als der Schirm und scrollt; Start mit der aktuellen Welt in der Mitte (bei einer
  neu freien Welt mit dieser, damit man die Überblendung sieht; auf 9:16 und 9:22 gibt es nichts zu scrollen).
- Hintergrund je höchster freier Welt: `weltkarte_N.webp`. Frisch frei: altes Bild, nach 0,6 s 1,4 s Überblendung
  (Sinus), gleichzeitig Icon Skizze -> gemalt, Weg Bleistift -> Tinte, Zeile „nach Abschluss…“ -> Sterne in der
  Mitte der Blende. `mark_unlock_seen` beim Beginn der Blende; Welt 1 überblendet nie; im Test-Modus (alles frei)
  auch nicht. „Bewegung reduzieren“: 0,3 s warten, 0,5 s blenden, Icons zeigen nur ihr erstes Bild.
- Bildfolgen (`WorldIcon`): `SpriteFrames` aus Einzelbildern, 15 B/s, Schleife, Mitte (180, 210). Das erste Bild steht
  sofort da, der Rest lädt im Hintergrund (`ResourceLoader.load_threaded_request`, ein paar Hundert ms); erst wenn
  alle da sind, läuft die Folge. Beim Verlassen (`_exit_tree`) gibt jedes Icon alles frei.
- Speicher: gleiche Bilder liegen nur einmal als Datei da und stehen mehrere Bilder lang
  (`tools/dev/n1_icon_runs.py` -> `scripts/ui/world_icon_runs.gd`; Welt 1 hält 5 s lang dasselbe Bild). 346 statt 465
  Dateien. Die Bilder der Folgen sind VRAM-komprimiert importiert (`compress/mode=2`, `high_quality=true`, ASTC am
  Handy, BPTC am PC): 158 KB statt 634 KB je Bild im Speicher. Kosten: größere Dateien im Export (siehe Bericht).
  Die Gegenprobe (verlustfrei, ohne Dedup) brauchte 322 MB Videospeicher bei geöffneter Karte.
- Die Tabelle steht in einer .gd-Datei, nicht als Json: Der Export nähme Json unter `textures/` nicht mit.
- Weg: Kurve (kubisch, S-Form) von Standplatz zu Standplatz, Tupfer im Abstand von 36 Bildpunkten (`pfad_punkt_*`),
  keiner auf einem Icon-Kreis (172 Bildpunkte) oder Namen; zu einer gesperrten Welt Bleistiftkreise. Inky läuft
  auf derselben Kurve (über mehrere Welten über deren Standplätze), Dauer wie bisher (0,5 s je Welt, höchstens 1,2 s).
- Standplatz = Icon-Mitte + (150 zur Bildmitte hin, 150 tiefer). Inky bekommt einen weichen Schatten (`InkyShadow`)
  und schaut im Stand zum Icon.
- Name bei +150, Zeile bei +200 Bildpunkten (Grundlinien), Schrift 30 und 20 Punkte (nicht mit dem Bild skaliert),
  heller Papierrand 6 und 5 px. Die Namen liegen über den Icons (eigene Ebene).
- Auf 9:16 läge die Zeile unter Welt 1 (Grundlinie bei 1157 von 1280) hinter den Knöpfen unten. Darum sind die Knöpfe in
  der Weltkarte 64 statt 96 hoch und 6 px tiefer (`_compact_bar`); in der Levelkarte unverändert.
- Alte Weltbilder `textures/map/welt_1..5.png` nach `game/textures/_archive/weltkarte_alt/` (der Ordner hat
  `.gdignore`, geht also nicht in den Export). `w1_1_hinten.jpg` bleibt, weil `world_1.tres` es als `background`
  führt; die Übersicht nutzt es nicht mehr.

### Strang H: Heftseiten in Welt 1 (Teil 1)

- **Seiten und Bilder.** 13 Seiten als WebP (Qualität 90, Alpha verlustfrei) in `game/textures/map/heftseiten/`:
  `heftseite_NN.webp` (860 x 1100, nur geladen, solange eine Seite groß offen ist) und `heftseite_NN_klein.webp`
  (0,7: Levelkarte, Zettel im Raum, Vorschau in den Notizen; Speicher). Die Masken `_inhalt.png` gehen nicht
  ins Spiel. Die alten Seiten `seite_1..6.png` liegen in `game/textures/_archive/welt1_seiten_w1/`.
  Erzeugt von `tools/dev/n1_heftseiten_lage.py webp`.
- **Seite 13 (herausgerissen) ist ein Streifen**, deckend nur etwa 137 x 876 Bildpixel. Der Klecks des Bonus braucht
  mit Rand 24 px etwa 213 px Breite, also müsste die Seite etwa 1,9fach größer sein als die anderen (Streifen 1650
  px hoch, würde die halbe Karte verdecken). Darum zeigt die **Karte** einen Ausschnitt (`heftseite_13_karte.webp`,
  deckender Kern 122 x 170 Bildpixel um die meiste Zeichnung, oben und unten weich auslaufend); Zettel im Raum und
  Notizen zeigen den ganzen Streifen. Der Streifen steht auf der Karte bei 37 % Breite (wie die anderen), das
  heißt gut doppelt so groß gezeichnet wie die anderen Seiten.
- **Lage (1A.2).** `tools/dev/n1_heftseiten_lage.py lage` rechnet einmal je Level (Versatz <= 12 %, Drehung <= 8
  Grad, Breite 37 %, Rand >= 24 px bei 720 für Klecks, Zahl, Haken, Sterne, Inky in allen Zuständen, auf den Breiten
  720 und 960) die Lage, bei der am wenigsten Zeichnung verdeckt ist. Kosten: Zeichnung unter dem eigenen Inhalt (Gewicht
  1) plus unter den Klecksen der Nachbarn und den Seiten höherer Level (Gewicht 0,6), Breite 720 doppelt, 960 einfach;
  von oben nach unten, damit die höheren Seiten feststehen. Ergebnis fest in `game/scripts/ui/map_pages_lage.gd`
  (erzeugt). Tabelle: `docs/screenshots/n1/h/heftseiten_lage_tabelle.md`. Eingabe des Skripts: Punkte aus
  `tools/dev/n1_lage_dump.gd`. Fehlt eine Lage oder reicht sie nicht, sucht `MapPages.plan_for` wie in Lauf W1.
- **Gesperrt:** Seite mit 35 % Deckkraft (`MapPages.LOCKED_ALPHA`), gelesen aus `LevelCatalog.is_unlocked`, bei jedem
  Zeichnen der Karte neu abgeglichen.
- **Zettel im Raum (1B).** `PageSlip` (`game/scripts/puzzle/page_slip.gd`) in der Anzeige (hinter Kopfzeile-Rest,
  Knöpfen und Meldungen). 22 % der Bildschirmbreite (opake Fläche), 3 bis 6 Grad gedreht (je Level fest), unten
  links oder rechts (Seite je Level bevorzugt, es gilt die, auf der er größer bleibt), 70 % Deckkraft, ohne Material.
  Lage rechnet `PageSlip.layout` ohne Szene aus Raumgröße und Ansicht: Raum und Knöpfe plus 16 px Luft sind Sperrzone.
  Wo der Raum den Platz braucht, schrumpft der Zettel bis auf 55 % (kleinster Wert im Test: 60 %, 3:4). Die
  Tippfläche ist das gedrehte Umschlagrechteck, mindestens 44 x 44 px (die schmale Seite 13 ist nur 33 px breit, die
  Fläche 44).
- **„Halb unter dem Rand des großen Blatts“ ist nicht wörtlich umgesetzt:** Der Zettel liegt ganz im Bild und über dem
  Hintergrund; die Ränder des Blatts im Hintergrund sind je nach Format verschieden (bei 9:22 geht das Blatt bis zum
  Bildrand), ein Darunterschieben hätte den Hintergrund zerschnitten. Der Zettel sitzt dicht am Rand, mit dem
  weichen Schatten der Seite.
- **Antippen:** `PageViewer` (`game/scripts/ui/page_viewer.gd`, auch für die Notizen): gleitet in 0,36 s aus dem
  Zettel in die Mitte (86 % der Breite, höchstens 74 % der Höhe), dahinter ein dunkler Schleier (62 %). Ein Tipp
  schließt (0,26 s zurück), im Raum und in den Notizen. Mit „Bewegung reduzieren“ steht die Seite sofort da und ist
  sofort weg. Der Viewer nimmt jede Eingabe an; die Raum-Eingabe ignoriert zusätzlich Tipps auf dem Zettel und
  bleibt 0,3 s nach dem Schließen gesperrt (der schließende Tipp kommt als Maus- und Touch-Ereignis). Kein Zug,
  kein Neustart; der „Kein Zug mehr“-Hinweis wartet, solange die Seite offen ist.
- **Ton:** Neuer Slot `page` (`SoundBank.SLOTS`, `docs/SOUND_SLOTS.md`). Ohne eigene Datei spielt er `fold.ogg` mit
  −9 dB (`SoundBank.ALIASES`, `SLOT_DB`); legt Kiki `page.ogg` ab, gilt die. Spielt beim Öffnen, Blättern und
  Schließen. Keine Tondatei angelegt.
- **Notizen (1C):** dritter Reiter „Heftseiten“ (die drei Reiter sind 200 statt 250 px breit). 3 Spalten, 13
  Plätze in Level-Reihenfolge; gefunden: kleine Seite, Antippen öffnet groß, Wischen (>= 70 px waagerecht) blättert zur
  nächsten gefundenen (nicht über die Enden); nicht gefunden: blasse leere Seite mit der Levelnummer. Kein Zähler,
  kein Text.
- **Spielstand (1D):** Format nicht angefasst (`pages` und `mark_page` gab es schon). Erstes Antippen im Raum ruft
  `GameState.mark_page(level_id)`; die Seiten in den Notizen sind genau die gefundenen.
- **Rot:** Die Seiten (Auftrag der Regie) tragen Rot und Rosa (roter Schal auf Seite 8, rote Krümel auf Seite 6,
  rosa Herzen auf 1 und 8). Das sind Bilder des Zeichners, kein Zeichen der Oberfläche; ich habe nichts umgefärbt.

### Strang T

#### Titel "Die Skizze" (Teil 4)
- `title_screen.gd` ist neu geschrieben: Video (`VideoStreamPlayer`, `expand`, cover, mittig, Rand `#7d849c`), Text, Zahnrad. Die alte Szene mit Shader, Tintenpillen und Knöpfen "Spielen"/"Einstellungen" ist weg. Ihre Bilder (`textures/title/`) und `backgroundInky.png` (liegt in `textures/_archive/`) bleiben als Dateien liegen, werden aber nicht mehr geladen.
- Dateien: `game/textures/titel/` (`titel_intro.ogv`, `titel_schleife.ogv` unverändert, `titel_standbild.webp` verlustbehaftet 0,9), `game/audio/geschichte/titel.ogg` unverändert, `.import` mit `loop_offset=34.2`.
- Musik über `Music.story_begin/story_start/story_end` (Name "titel"): gleicher Spieler, 0 dB, gleicher Bus wie die Bildfolgen-Stücke; gemessen -15,4 LUFS (titel.ogg) gegen -15,7 LUFS (intro.ogg). Neu in `Music`: `story_end(owner, fade)` (Titel: 0,8 s statt 1,5 s), `story_time()` (hörbare Zeit mit Mischlatenz) und `story_seek(owner, pos, fade_in)`.
- Takt: Intro und Musik starten, wenn das erste Videobild steht. Jedes Bild wird die Sollzeit gegen die Musikzeit gehalten (Schleife: `(t - 26,2) mod 8`). Weicht das Bild um mehr als 0,06 s ab, wird es nachgeführt (`stream_position`), höchstens alle 1,5 s. Ohne Nachführen drifteten Bild und Ton in Runde 5 auf 0,11 s auseinander, mit Nachführen bleiben alle Werte unter 0,06 s.
- Das Intro-Video ist 26,03 s lang, die Schleife beginnt bei Musikzeit 26,2 s: Das letzte Intro-Bild bleibt bis dahin stehen. Die Schleife wird 1,2 s vorher angelegt und angehalten (vorgewärmt), damit der Wechsel nicht ruckelt.
- Antippen im Intro: 0,4 s Blende (Intro-Alpha 1 -> 0 über der Schleife ab Bild 0), Musik springt auf 34,2 s und blendet in 0,4 s aus der Stille ein (sonst hörbarer Schnitt). 0,3 s Schonzeit, danach startet das nächste Antippen das Spiel.
- Zahnrad: `UiKit.IconButton` mit neuem Glyph `settings` (Icon `einstellungen`, vorhanden). Es erscheint zusammen mit dem Text (in der Schleife); im Intro nimmt es keine Taps an, damit das Intro ungestört bleibt. Tippfläche 84 px (Bühne 720 breit), in der Safe Area.
- Text: Schrift 7 % der Breite, schrumpft nur, wenn der Satz breiter als 92 % wird. Die Schrift Reenie Beanie liegt weder im Projekt noch auf dem Rechner und wurde nicht heruntergeladen (Download braucht Freigabe). Platzhalter: `playful.ttf` aus dem Theme-Paket. Sobald `game/fonts/ReenieBeanie-Regular.ttf` existiert, nimmt `TitleScreen._font()` sie von selbst.
- Standbild: nur in der Schleife (spätere Besuche) und bei "Bewegung reduzieren" zu sehen. Beim ersten Start steht bis zum ersten Videobild die Randfarbe, weil das erste Intro-Bild leeres Papier ist.
- "Bewegung reduzieren": keine Videos, Standbild, Musik ab 34,2 s, Text sofort mit fester Deckkraft 0,65 (kein Einblenden, kein Atmen).
- Fällt das Video aus (kein Bild nach 4 s): Standbild und Musik, wie bei den Bildfolgen.
- Export: `.ogv` kommen mit (Probe `--export-pack` mit dem Filter aus dem Hauptordner: beide Videos vollständig im Pack). Der Filter braucht keine Ergänzung.
- Geänderte alte Tests: `flow_test` (Titel-Teil neu), `story_test`, `sound_test` (Titel spielt jetzt sein eigenes Stück statt der Menümusik der zuletzt gespielten Welt), `safe_area_test`, `menu_shot`. Die vier `title_*`-Töne (SoundBank) werden vom Titel nicht mehr gerufen; die Slots bleiben.

#### Abschlussraum w01_12 (Teil 5)
- Neues Feld `WorldTheme.room_background_boss` (in `world_1.tres` gesetzt). `LevelBackdrop.room_background_for(theme, level_id)` nimmt es im Abschluss-Level (Nummer `BOSS_NUMBER`), sonst `room_background`. Einpassung unverändert (cover, mittig, ohne Parallaxe). Alle fünf Räume von w01_12 teilen den Grund des Levels. Andere Welten haben das Feld leer.
- Bild `game/textures/worlds/w1_raum_abschluss.webp` unverändert aus dem Auftrag, Import verlustbehaftet 0,9 wie der normale Grund.
- Lesbarkeit gemessen am Bild: Pause, Rückgängig, Neustart und das Papier der Levelkarte liegen auf 9:16, 9:22 und 3:4 auf höchstens 0 % dunklem Grund.

#### Start-Rauchtest (Teil 3A)
- `tools/dev/start_rauchtest.gd`: Titel (Intro antippen, zweites Antippen) -> Bildfolge intro -> Titel zweiter Besuch -> Weltkarte -> Levelkarte Welt 1 -> Raum w01_01. Fehler zählt ein Logger (`OS.add_logger`); `-- selftest` löst absichtlich einen Fehler aus. Ausgabe "Start-Rauchtest: 0 Fehler". Läuft headless in rund 9 s.

## Lauf N2

### Strang K: Welt-Icons kleiner, neue Skizzen, Welt 5 tiefer

- **Bilder:** Die zugeschnittenen Folgen und Skizzen aus `weltkarte_icons/` ersetzen die N1-Bilder (alte Dateien
  gelöscht). Größe und Icon-Mitte je Folge/Skizze stehen jetzt in `world_icon_runs.gd` (`SIZE`, `ORIGIN`,
  `SKETCH_SIZE`, `SKETCH_ORIGIN`, aus `icons.json`; `WorldIcon.origin_of`). `tools/dev/n1_icon_runs.py` liest `icons.json`;
  gleiche Bilder liegen weiter nur einmal da (346 Dateien + 5 Skizzen, wie in N1).
- **Kompression:** Godot 4.6.1 bietet für ASTC nur 4x4 (`high_quality=true`) an. 5x5/6x6 stecken nur im Basis-Universal-
  Code, nicht in den Import-Optionen; `high_quality=false` heißt nicht ASTC 8x8, sondern DXT5/ETC2 (gleich groß wie 4x4).
  Gewählt: **Basis Universal** (`compress/mode=4`, `uastc_level=2`, `rdo_quality_loss=0`; die Zahl 3 im Auftrag wäre
  „VRAM unkomprimiert“, 92 MB). Die Datei ist halb so groß wie ASTC 4x4 (12,3 statt 23,3 MB), Godot wandelt sie beim
  Laden in ASTC (Handy) bzw. BPTC (PC) um, im Speicher also dasselbe wie 4x4. Stufe 0: 11,7 MB, 39,5 dB; Stufe 2: 12,3 MB,
  41 dB; Stufe 4: 12,4 MB, 41,2 dB, aber 4,6 min Import statt 32 s. Darum Stufe 2. Zum Vergleich ASTC 4x4/BPTC: 23,3 MB, 43,5 dB.
  Die Dateien werden mit `tools/dev/n2_icon_import.py basis` (Umgebung `BASIS_LEVEL=2`) geschrieben.
- **Vergleich:** `tools/dev/n2_icon_vergleich.gd` (Belege `docs/screenshots/n2/k/vergleich_weltN.png`).
- **Welt 5:** `OverviewCanvas.FRAC[5].y` 0,175 -> 0,195; Name, Zeile, Standplatz und Weg hängen an der Icon-Mitte und
  wandern mit.

### Strang R

- **Seite 13 mit der "3."** (`heftseite_13.webp` und `_klein`, 860 x 1100 wie die anderen): deckende Fläche an der engsten
  Stelle des Risses 271 Bildpunkte breit (`MapPages.BODY[12]` = Rect2(102, 102, 271, 876)). Kein Ausschnitt mehr
  (`heftseite_13_karte.webp` entfernt, `KARTE_PAGE` heißt jetzt `TORN_PAGE`, `tex_path(.., "karte")` ist die kleine
  Fassung). Zettel (`PageSlip.STRIP_BODY` 271 x 876) und Viewer (Mitte (237,5; 540)) haben die neuen Maße.
- **Lage Level 13** neu gerechnet (`n1_heftseiten_lage.py lage ... nur=w01_13`, ersetzt nur diese Zeile in
  `map_pages_lage.gd`): Versatz (-0,010; +0,025) der Seitenbreite, Drehung +8,0 Grad, Breite 37 %. Neue harte Bedingung nur
  für Seite 13: das Rechteck der "3." (`MapPages.NUMBER_13`, 14 Bildpunkte Luft) darf von keinem Klecks, keiner Zahl,
  keinem Stern und keinem Inky (eigene und alle Level in 1000 Punkten Reichweite, die Seite ist hoch) getroffen werden,
  in allen Zuständen und auf den Breiten 720 und 960. Der Test `w1_karte_view_test` prüft das an der echten Karte.
- **Schrift:** `game/fonts/ReenieBeanie-Regular.ttf` und `OFL_ReenieBeanie.txt` unverändert aus dem Auftrag. Titel 7 % der
  Breite mit Reenie Beanie, nur die Ersatzschrift (`playful.ttf`) 6 % (`TEXT_SIZE_FALLBACK`). Das "ü" ist in der Schrift
  vorhanden (Glyph `udieresis`).
- **Export-Filter:** `.ttf` kommt als Ressource mit. Die Lizenzdatei `.txt` nimmt der Filter in `export_presets.cfg`
  NICHT mit (nur `data/*.json,data/credits.txt,levels/*.txt,...`): es fehlt `fonts/OFL_ReenieBeanie.txt` im `include_filter`.
  Die Datei wurde nicht geändert.
- **Ton:** `game/audio/sfx/page.ogg` (0,75 s) ist der Slot `page`; Pegel in `SoundBank.SLOT_DB` -6 dB, kein Alias mehr.
  Spitze -6,7 dBFS (Wurf -6,4), Effektivpegel -24,3 dBFS (Wurf -19,6): mit -6 dB 6,3 dB (Spitze) und 10,7 dB (Effektiv) leiser.
- **Titel-Intro:** neues `titel_intro.ogv` (26,2 s, 30 fps, 774 Pakete). Das Video läuft bis Musikzeit 26,15 s, die Schleife
  übernimmt bei 26,20 s: Standbild am Ende 0,05 s statt 0,17 s (ein Bild lang, nicht ganz null möglich, weil das letzte
  Bild bei 26,167 s beginnt). Die Umschaltung hängt weiter an der Musikzeit.
- **Tintenfresser auf 3:4:** neue Einpassung `cover_top` (nur Layer des Abschluss-Grunds, `LevelBackdrop.Layer`): wie cover,
  aber oben bündig, ohne Parallaxe. 9:16 ist unverändert (kein Überstand), 9:22 auch (Überstand nur seitlich).
  Auf 9:22 liegt das rechte Auge zum Teil außerhalb des Bildes (cover beschneidet links und rechts je 135 Pixel); das war
  schon in N1 so und wurde nicht angefasst.
- Belege: `docs/screenshots/n2/r/`. Belegskript `tools/dev/n2_r_shot.gd` (karte, zettel, ende).

## Lauf N3

### Strang A

- **Feedback-Knopf raus:** entfernt sind der Knopf im Abschluss-Bildschirm, das Signal `feedback_pressed`, `_open_feedback`,
  `feedback_menu.tscn/.gd` (samt `.uid`), `InkarusFeedbackBild.png` und die Knopfform-Einträge „Absenden/Auslassen“.
  Das Label `LevelHud.feedback` bleibt: es ist die Text-Einblendung („Zu weit“, „Raumanfang“), Tests lesen es. Der
  Abschluss-Bildschirm ist ein Papier, das sich um den Inhalt legt; ohne den Knopf waren keine Abstände nachzuziehen.
  Test: `tools/dev/abschluss_view_test.gd`.
- **Titel auf 960×1760:** `title_screen.gd`: Maßstab = min(B/720, H/1280), ganzes Video mittig, sicherer Bereich 720×1280
  bei (120, 240) (`SAFE`, `safe_rect()`). Text mittig bei 93,5 % der Höhe des sicheren Bereichs, Größe 7 % seiner Breite,
  nach oben gerückt, wenn er in die Geräte-Safe-Area ragt. Zahnrad wie bisher oben rechts in der Safe Area des Schirms.
  `#7d849c` füllt weiter den Hintergrund, wird aber nie sichtbar (auch 9:22 und 3:4 füllt das Video ohne Streifen).
- **Standbild:** `titel_standbild.png` wurde als WebP (Qualität 90, 122 kB) abgelegt, wie die anderen Bilder seit T8.
- **Intro ist 26,07 s statt 26,2 s** (782 Bilder bei 30 fps; Ogg meldet 26,067 s). Der Code wartet bis Musikzeit 26,2 s und
  schaltet dann hart auf die Schleife; in den letzten 0,13 s steht das letzte Introbild. Schleife genau 8,000 s.
- **Ton am iPhone:** `audio/general/ios/session_category=0` (Ambient) und `mix_with_others=true` in `project.godot`
  (Schlüssel gegen Godot 4.6.1 geprüft: Ambient hat dort den Wert 0 und war auch Vorgabe; jetzt ausdrücklich gesetzt).
  Ambient folgt dem Lautlos-Schalter, das ist gewollt. Sonst gefunden: kein stummer Bus (`default_bus_layout.tres`),
  Vorgabelautstärken 0,8/0,6, Bus „Musik“ stumm nur bei Regler ≤ 0,001, kein Warten auf eine erste Berührung im Code,
  `.ogg` im Export (iOS-Preset in `export_presets.ci.cfg`, `all_resources`, kein Audiofilter). Kikis `export_presets.cfg`
  hat nur ein Android-Preset (nicht geändert).
- Belege: `docs/screenshots/n3/a/` (`tools/dev/n3_a_shot.gd`).

### Strang B

**Teil 3: Heftseiten im Raum**
- **Dateien:** 13 Zeichnungen (`heftseiten/zeichnung/NN_name_zeichnung.webp` aus dem Auftrag) liegen als
  `game/textures/map/heftseiten/zeichnung/zeichnung_NN.webp`, dazu `zeichnung_06_en.webp` und `zeichnung_12_en.webp`. Die
  englischen Heftseiten 6 und 12 (`heftseiten/englisch/*_en.png`) sind als `heftseiten/en/heftseite_06.webp`, `_klein`
  (602 x 770, wie die deutschen) und `heftseite_12*.webp` abgelegt (WebP Qualität 90, Import verlustfrei wie die anderen).
  `MapPages.tex_path(page, kind, lang := "de")` nimmt für `lang == "en"` und die Seiten 6 und 12 die englische Fassung
  (`MapPages.EN_PAGES`), `MapPages.drawing_path(page, lang)` und `MapPages.page_drawing_path(level, lang := "de")` geben den
  Pfad der Zeichnung. `SheetDrawing.lang` ("de"/"en") ist die Sprache der Ebene im Raum; Strang D bindet beide an seine
  Sprachwahl (Karte und Notizen rufen `tex_path` noch ohne Sprache).
- **Lage:** Die Seite im Bild (Mitte (430, 540), halbe Breite 330, halbe Höhe 440) wird gleichmäßig skaliert, bis ihre
  **Breite** die Breite des großen Blatts im Hintergrundbild füllt, und auf die Mitte des Blatts gelegt. Das Blatt ist im
  Bild 929 x 1662 (`SheetDrawing.SHEET` = Rect2(85, 108, 929, 1662), gemessen an `w1_raum_hintergrund.png`; links 75 bis
  95, rechts 1003 bis 1025, oben 108, unten 1770; `w1_raum_abschluss.webp` hat dasselbe Blatt). Seitenverhältnis Blatt 0,56,
  Seite 0,75: Nach der Höhe passend (Faktor 1,89 statt 1,41) würde die Zeichnung links und rechts über das Blatt
  hinausragen und Seite 8 (Inhalt bis 20 Bildpunkte an den Seitenrand) und 13 würden beschnitten. **Gewählt: Breite.** Folge: Oben
  und unten bleiben je gut 200 Bildpunkte des Blatts ohne Zeichnung. Die Ebene hängt fest am Bildschirm wie der Grund
  (cover, Faktor 0, ohne Parallaxe), im Abschlusslevel mit `cover_top` wie der Tintenfresser-Grund. Die Seite 13 hat den
  Auftragsmittelpunkt (430, 540) wie alle (ihr Inhalt liegt links davon, auf der linken Blatthälfte).
- **Ebene:** `LevelBackdrop.DrawingLayer` (Ebene `drawing`), gleich über dem Grund (`back`), unter der halben Zeichnung
  (`pencil`), im Hintergrund (CanvasLayer -1). Alles im Raum (Wände, Schraffur, Objekte, Echos, Inky) liegt in Ebene 0 und
  damit darüber; die leeren Felder von Welt 1 haben keinen eigenen Boden (`field_sheet` ist durchsichtig), die
  Zeichnung liegt also auf dem Blatt über dem Boden. Deckkraft: Ebene 80 % (`modulate.a`), im Feld des Raums 35 %
  (die Maske von `LevelBackdrop` mit `inside` = 0,35/0,8, Rand 6 Pixel, folgt dem Raum wie die anderen Masken). Das Feld
  ist das ganze Rechteck des Raums, also auch unter den Wandzellen; die decken die Zeichnung ganz zu.
- **Bonus (w01_13):** Das Feld ist dort ein deckendes gerissenes Blatt (`RoomView.TornSheet`), die Ebene im Hintergrund wäre
  darunter unsichtbar. Darum gibt es in den Räumen von Level 13 zusätzlich `SheetDrawing.Inline` (Knoten `SheetDrawing`
  im Raum, direkt nach dem Blatt und vor der Wand), 35 %, nur im Rechteck des Blatts, fest am Bildschirm
  (`global_transform` jedes Bild auf Identität), die Kamera des Raums verschiebt nur das Rechteck. Nur dort.
- **Zettel:** `PageSlip` (`page_slip.gd`), `LevelHud.add_page_slip/page_blocks/page_open` und die Sperre in `LevelInput` sind
  entfernt, ebenso der Test `n1_zettel_view_test` (ersetzt durch `n3_b_view_test`) und die Zettel-Modi in den Belegskripten.
  `PageViewer` bleibt (Notizen). Der Ton `page` bleibt (Notizen).
- **Messung:** `tools/dev/n3_b_shot.gd messung` rendert alle 41 Räume von Welt 1 auf 9:16 (1080 x 1920) und 9:19,5
  (1179 x 2556) in einem SubViewport (Breite 720 Basis, Höhe nach Seitenverhältnis wie im Spiel), je mit und ohne Ebene;
  `tools/dev/n3_b_messung.py` zählt die deckenden Strichpixel der Zeichnung (Alpha >= 128) und davon die, an denen sich das
  Bild unterscheidet (nicht von Wand, Objekt, Kopfzeile verdeckt). Erklärkarten sind für die Messung als gesehen markiert.
  Ergebnis: `docs/screenshots/n3/b/messung_sichtbarkeit.md`.

**Teil 4: Notizen**
- Die Bildfolgen im Reiter Geschichte haben keine Überschriften mehr (weder „Bildfolgen“ noch „Vor Welt 1“ / „Ende von Welt N“),
  nur die gesehenen Folgen in der Reihenfolge von `Story.SEQUENCES`. `Story.SEQUENCE_TITLES` bleibt als Konstante stehen
  (nichts liest sie mehr). Die Fetzen-Seiten oben („Welt 1 — Notizbuch“) sind unverändert.
- **Heftseite beim Betreten:** `PuzzleLevelScene._enter_room` ruft `GameState.mark_page(level)`, in Welt 1 (Level 1 bis 13) bei jedem
  Betreten eines Raums (nach dem ersten Mal ohne Wirkung und ohne Speichern). Feld `pages` und `mark_page` bleiben.
- **Alte Spielstände:** Der Spielstand kennt „Level betreten“ nicht (nur `progress` je Level: `room` = höchster erreichter Raum,
  `done`; ein Eintrag entsteht erst bei `save_run` nach einem geschafften Raum oder bei `complete_level`). **Gewählt:** Jedes Level
  von Welt 1 (Kennung `w01_NN`, 1 bis 13) mit einem Eintrag in `progress` zählt als betreten, seine Seite gilt als gefunden
  (`GameState._pages_from_progress`, bei jedem Laden, ergänzt nur `pages`, eine Stelle in `_load`). Ein Level, in dem nur der erste Raum
  offen war und nichts geschafft wurde, bekommt seine Seite beim nächsten Betreten. Kein neues Spielstandformat
  (`SAVE_VERSION` bleibt 9, `migrate_test` grün).
- `n1_heftseiten_view_test` angepasst (der alte Stand mit einem Level-Eintrag hat jetzt eine Seite).
- Belegskript `tools/dev/n3_b_shot.gd` (belege, messung), Test `tools/dev/n3_b_view_test.gd`.

### Strang D

- **Sprache:** `Lang` (`scripts/universally/lang.gd`, nur statische Funktionen). Gespeichert in `settings.language` ("de"/"en";
  "" = Systemsprache), **ohne** neue Spielstandversion (Version bleibt 9, ein alter Stand hat das Feld einfach nicht).
  `Lang.current()`: gespeicherte Wahl, sonst Systemsprache (`OS.get_locale_language()` beginnt mit "de" -> Deutsch, sonst
  Englisch). `Lang.apply()` setzt `TranslationServer.set_locale` und hängt sich an `GameState.changed`; `GameState._ready`
  ruft es einmal. Im Debug-Build zwingt die Umgebungsvariable `INKARUS_LANG` die Systemsprache (`run_all_tests.sh` setzt `de`).
- **Tabelle:** `game/i18n/texte.csv` (keys,de,en), in `project.godot` eingetragen; Godot erzeugt `texte.de/en.translation`
  (eingecheckt). Zugriff `Lang.t(KEY)` (auch ohne Knoten), `Lang.n(KEY, n)` (Einzahl über `KEY_1`), `Lang.t_or(KEY, Ersatz)`.
  Daten bleiben in ihren JSON/level-Dateien (Deutsch) und haben Schlüssel nach Kennung: `LEVEL_<ID>`, `NOTE_<id>_TITLE/TEXT/TIP`,
  `NOTE_<id>_TITLE_W<n>`, `SKIN_<ID>`; `i18n_check.py` prüft, dass das Deutsch der Tabelle gleich dem der Datei ist.
  `story.json` unverändert; englische Fetzen in `game/data/fetzen_en.json` (wörtlich, `Story.scrap_text` wählt nach Sprache).
- **Knopfform:** `UiKit.PILL_FORMS` gilt nach Schlüssel (`BTN_...`), die deutschen Beschriftungen bleiben als Alias.
- **Umschalten:** DE/EN-Pillen in den Einstellungen, `_retranslate()` setzt alle Texte der offenen Seite neu (kein Neubau).
  Die Einstellungsseite wurde dafür enger gesetzt (Kasten oben fest, Knöpfe 84 hoch), sonst schnitt die Sprachzeile "Zurück" ab.
- **Export:** `include_filter` nimmt `data/*.json` mit (fetzen_en.json), `.translation` kommt als Ressource. Der englische Abspann
  liegt deshalb als `data/credits_en.json` (eine `.txt` würde der Filter ausschließen). `export_presets.cfg` nicht angefasst.
- **Zweiter Durchgang** (nach dem Zusammenführen; Schlüssel stehen schon in der Tabelle): `title_screen.gd` (TITLE_HINT),
  `notes_panel.gd` (NOTES_*, TAB_*, WORLD_HEADER), Abschluss-Bildschirm in `level_hud.gd` (END_*, Knopf "Weiter" -> BTN_CONTINUE),
  `story.gd` SEQUENCE_TITLES (entfällt mit B). `i18n_check.py` führt sie als offen (`PASS2`, `PASS2_KEYS`); danach leeren.
- **Prüfung:** `tools/dev/i18n_check.py` (Tabelle, Schlüssel, Daten, sichtbare Literale), `font_check.py` (Glyphen),
  `i18n_view_test.gd` (Systemsprache, Umschalten, Überlauf englisch auf 9:16/3:4), `make_uebersetzung.py` (docs/uebersetzung.csv).
- **Übersetzung:** "Ritter" (alter Name der Figur) im Deutsch bleibt, Englisch sagt "Inky". Erklärkarten auf höchstens 12 Wörter gekürzt.

### Strang C: Echos im Stil des Skins, Verblassen bei jedem Skin

**Echo im Stil (Teil 5).** Jeder Skin-Shader hat einen Echo-Modus (`echo`, `echo_dry`, `echo_base`, `echo_alpha`,
`echo_edge` in `skin_base.gdshaderinc`). Die Echo-Streifen (`echo_spawn`, `echo_dry`, `echo_dissolve`, `ink_shot`,
`altes_echo`, `echo_nass_form`) laufen einmal je Skin durch diesen Shader und werden in SubViewport-Texturen gebacken
(`scripts/puzzle/echo_skin.gd`, beim Laden der Szene vorgewärmt). Echos sind danach gewöhnliche Sprites ohne Material,
gleiche Bildgröße wie die Vorlagen (Geometrie, Masken, Bahnen unverändert; `EchoSprite.frames()` liefert weiter die
Vorlagen, `drawn_frames()` die gebackenen). Grund fürs Backen: Die Skin-Shader sind teuer (Umriss, Muster, Randabstand);
live auf 40 Echos kostet das Dreifache (Messung unten). Der Standard-Inky bleibt wie er war. Objektstreifen heißen mit
Skin `<name>@<skin>` (`ObjectArt.tex` liest sie aus EchoSkin). Geschoss im Flug: ebenfalls gebacken (wie das Echo, das
daraus wird). Der Frosch nutzt seine Echo-Streifen mit Kopf (S2) als Quelle; `hals_an = 0`.
Ton im Echo-Modus: Körper = Ton „schwarz“ des Skins, trockene Bilder gedeckt (45 % entsättigt, 40 % zur Mitte), Risse
(dunkler als der Körper der Vorlage) dunkel, Auge und Lichter fallen weg, nur der helle Rand des trockenen Echos bleibt.
Ein Rand in der Farbe des Skins (`Skins.color`) hält jedes Echo auf dem Papier lesbar, auch bei hellen Skins. Je Skin
kleine Zusätze: Asche erkaltet beim Trocknen (Glut aus), Regen wolkig (Ballen, weicher Rand, teils durchscheinend), Tusche
ohne Spritzer, Erste Skizze und Bleistift ohne Pupille/Augenstriche.
**Woran man ein Echo erkennt (Inky bleibt unterscheidbar):** (1) Es hat kein Auge. (2) Trocken: gedeckter, heller Ton,
Risse, heller Rand; nass: Rand in der Skin-Farbe. (3) Es steht still (Standbild, keine Skin-Effekte wie Glut, Wolke,
Schein, Rauch, Träne). (4) Die Schildchen (Nass-Anzeige, Regenzähler) über nassen Echos. Gemessen: das trockene Echo
unterscheidet sich je Skin deutlich von Inky im selben Skin (mittlere Farbabweichung 0,11 bis 0,22).
Altes Echo und Regenform sind im Stil, aber blass: ihre Vorlagen sind durchscheinend (Deckkraft 0,3 bis 0,6); der Faktor
`echo_alpha` zählt sie als Körper und rechnet ihn am Ende heraus.

**Verblassen (Teil 6).** Ursache: `sk_out` ließ den Umriss mit `keep = 1` bei Blässe voll stehen (Bleistift, Radiert,
Origami, Brief, Morgenlicht, Erste Skizze). Jetzt wird die Deckkraft des ganzen Bildes (Füllung und Umriss) mit der
Modulation malgenommen, wie bei `ink_tint`; `keep` ist ohne Wirkung (Parameter bleibt, die Skin-Shader bleiben
unverändert). Gemessen (Test): Summe des Alphas bei Blässe p ist bei allen 11 Skins p mal die bei voller Tinte
(1,0 / 0,7 / 0,6 / 0,55 / 0,4, Abweichung unter 0,2 %). Mit der alten Funktion schlägt der Test bei 6 Skins an.

**Messung Leistung** (`tools/dev/n3_echo_perf.gd`, 40 Echos, RTX 4060 Laptop, GPU-Zeit des Fensters): alt (Tinten-Material)
0,12 bis 0,14 ms; gebacken 0,11 bis 0,14 ms; live im Skin-Shader 0,18 (Origami) bis 0,38 ms (Asche). Auf dem Handy nicht
gemessen. Speicher: etwa 1,4 MB je besuchtem Skin (Texturen), nichts wird freigegeben.

**Tests.** `n3_echo_stil_view_test.gd`: Aufbau für alle Skins (auch headless) und Bildpunkte (nur mit Fenster; in
`run_all_tests.sh` läuft nur dieser Test mit Fenster). Angepasst an das neue Verhalten: `echo_anim_test`,
`frosch_echo_view_test`, `rain_view_test` (gebackene Bilder statt Echo-Material). Belege: `docs/screenshots/n3/c/`.

### Strang D, zweiter Durchgang (N3 D2)
- **Texte umgezogen:** `title_screen.gd` (TITLE_HINT, Konstante `TEXT` entfällt), `notes_panel.gd` (Titel, Reiter über
  `TAB_*`-Schlüssel an `UiKit.button`, Zähler, Lücken, Kopfzeile, Zurück), Abschluss-Bildschirm in `level_hud.gd`
  (`STAR_LABELS` hält jetzt Schlüssel, Unterzeilen, Geheimweg, Weiter). `NOTES_SEQUENCES` und `Story.SEQUENCE_TITLES`
  waren seit B überflüssig und sind raus. `PASS2`, `PASS2_KEYS`, `PASS2_LITERALS` in `i18n_check.py` sind leer.
- **Heftseiten nach Sprache:** Alle Aufrufer geben `Lang.current()` an B's Pfadfunktionen (`MapPages.tex_path` in Karte,
  Notizen und Großansicht). `SheetDrawing.lang` steht jetzt auf "" und heißt dann "Sprache des Spiels"; Tests können
  "de"/"en" festsetzen. Beim Umschalten laden `PageSlot`, `MapPages` (zeichnet neu), `DrawingLayer` und `Inline`
  über `NOTIFICATION_TRANSLATION_CHANGED` neu. Die große Ansicht (`PageViewer`) lädt beim Blättern; man kann nicht
  umschalten, solange sie offen ist.
- **Export:** `export_presets.cfg` nur gelesen: `export_filter="all_resources"`, die `.webp` unter `heftseiten/en/` und
  `zeichnung/` werden als Ressourcen mitgenommen.
- **Prüfung:** `i18n_view_test` scannt jetzt den echten Abschluss-Bildschirm (drei Stände), die drei Notizen-Reiter
  und die Heftseiten nach Sprache (Umschalten bei offenem Notizen-Panel). Notizen-Bilder auf leerem Grund, damit
  das Level-HUD nicht hineinragt.

## Lauf N4

### Strang M (Größe der App)
- **Messung vor N4:** N3 als Release arm64 (Preset „Android Release“, nur `arm64-v8a`): 143,3 MB; Debug 145,1 MB. Ein
  Release spart nur wenig, weil die Last in den Daten liegt: `.godot/imported` 66 MB, Videos 49 MB (Story 41,5, Titel
  7,6), `libgodot_android.so` 23 MB gepackt. Listen: `docs/screenshots/n4/apk_listen.md`.
- **Release-Signatur:** In den Editor-Einstellungen gibt es nur den Debug-Keystore, keinen Release-Keystore. Der
  Release-Export wurde über die Umgebungsvariablen `GODOT_ANDROID_KEYSTORE_RELEASE_*` mit dem Debug-Keystore signiert
  (nichts in der Preset-Datei). Für Veröffentlichung braucht Kiki einen eigenen Release-Keystore.
- **Videos:** 20 Story-Videos (720x1248) und 2 Titelvideos ersetzt, Namen, Längen, 30 fps wie vorher; Bildaufteilung
  bleibt (`image_rect` rechnet aus `Story.IMAGE_SIZE`, gleiches Seitenverhältnis). Standbilder passen (siehe
  `docs/screenshots/n4/story_abgleich.md`). Das neue `titel_intro.ogv` hat nach dem letzten Paket bei 25,77 s keine
  Bilder mehr, obwohl der Container 26,1 s sagt: Standbild am Ende 0,40 bis 0,44 s (N3 0,13 bis 0,24 s).
- **Lossy (WebP 0,85)** nur, wo sich der Speicher am Handy nicht ändert (Lossless wird Lossy, beides RGBA8 im Speicher):
  `map/weltkarte`, `map/heftseiten` (mit `zeichnung`, `en`), `bild/stuecke`, `worlds` (alle auf 0,85), `geschichte/*`
  und `titel` (0,9 auf 0,85), `map/w1_karte_grund.png`. Bleiben: VRAM-Texturen (`bild/vorzeichnung`, `map/icons`,
  die Kartenbilder in `menu`), Sprites und Effekte (`objects`, `effects`, `walls`, `player`, `knitter`).
  Werkzeug: `tools/dev/n4_lossy.py` (ändert nur `.import`).
- **Ausgeschlossen:** `textures/title/*` (alte Titelbilder, 6 MB, nur Werkzeuge laden sie), `textures/story/*` (alte
  Bildfolge `sequences`, wird nicht mehr gespielt), `textures/_archive/*` (hat `.gdignore`, war nie im Export). Die
  Dateien bleiben im Projekt. `levels/_parked` war schon ausgeschlossen. Dazu in der Vorlage und der CI-Datei
  `levels/test_*,levels/rooms/test_*` angeglichen (standen nur in Kikis lokaler Datei).
- **Schriftlizenz:** `fonts/OFL_ReenieBeanie.txt` im `include_filter` (Vorlage, CI-Datei, Kikis Datei).
- **Test:** `tools/dev/export_vollstaendig_test.py <apk>` prüft gegen die gebaute APK: alles Nicht-Ausgeschlossene ist
  drin, genannte Pfade sind drin, Ausgeschlossenes wird nirgends genannt.

## Lauf N5

### Strang L: „Lösung zeigen“

- **Knopf:** im Pausenmenü zwischen „Weiter“ und „Notizen“ (Pille Form 2, damit keine Form neben sich selbst steht; auch
  neben dem Debug-Knopf „Notiz“ nicht). Er fehlt nur, wenn ein Raum keine Lösung hätte (gibt es keinen).
- **Lösungen im Spiel:** `game/data/loesungen.json`, erzeugt von `tools/dev/export_game_solutions.py` aus
  `tools/dev/solutions.json` (nur die Hauptlösung `actions`, Format wie in `replay_all.gd`; `solutions.json` bleibt
  unberührt). Das Werkzeug meldet Räume ohne Lösung (Exit 1). `data/*.json` steht schon im `include_filter`, also in der App.
  Geladen von `SolutionPlayer`. Die Tropfen- und Geheim-Lösungen sind nicht dabei: Gezeigt wird der normale Weg.
- **Vorspielen (`puzzle_level.gd`, `show_solution`):** Raum startet neu (`_reset_room`, kein Versuch gezählt, Neustart-Ton
  und Brandwisch entfallen), dann spielt Inky die Züge mit derselben Animation wie sonst (`anim.play`), Grundtempo 1,5
  (`LevelAnimator.base_speed`, `relax`/`cancel` setzen darauf zurück), 0,45 s Pause vor jedem Wurf und Saugen, aufeinander
  folgende Schritte und Steigen laufen flüssig als ein Weg. Es läuft nie `_room_won`, `_finish_action`, `_tip_events`
  und kein Raumwechsel: Es wird nichts gespeichert (kein Stern, kein Fortschritt, keine Merker, keine stumme Szene, keine
  Statistik), Tropfen und Fetzen sammelt Inky nur im Vorspielen ein (Zustand), danach ist alles zurückgesetzt.
- **Sperre:** eine unsichtbare Schicht (`DemoShield`) über dem HUD schluckt jede Eingabe; Undo, Neustart, Tippen und Tasten
  sind zusätzlich gesperrt. Oben klein „Lösung“ (`HUD_SOLUTION`), mittig, über der Kopfzeile.
- **Tipp = Ende:** Ein Tipp beendet das Vorspielen sofort (die Lösung wird nicht im Schnelldurchlauf zu Ende gespielt, das
  Bild des gelösten Raums braucht niemand); der Raum steht dann am Anfang, genau wie am normalen Ende. Der Undo-Stapel ist
  danach leer (der Raum steht am Anfang).
- **Test:** `tools/dev/loesung_view_test.gd` (nimmt `run_all_tests.sh` von selbst mit). Teil A: für alle 205 Räume (55
  normale, 5 Boss-, 5 Bonus-Level) führt die Lösung aus `loesungen.json` mit `PuzzleRules` zum Ausgang, ohne Bild. Teil B:
  an der echten Szene (headless) Knopf, Vorspielen, Schild, Sperre, Tipp-Abbruch, Raum am Anfang, Spielstand vor/nach
  gleich, letzter Raum eines Levels schließt das Level nicht ab. Bilder: `tools/dev/n5_l_shot.gd`.
- **Texte:** `BTN_SHOW_SOLUTION` (Lösung zeigen / Show solution), `HUD_SOLUTION` (Lösung / Solution), am Ende von
  `texte.csv`; Übersetzungen neu importiert (`texte.*.translation`).

### Strang A

- **1.1 Fetzen im falschen Level: im Code nicht reproduzierbar, Zuordnung geprüft.** Der Text am Level-Ende kommt aus
  `Story.scrap_text(manifest.id)` (Welt aus der Kennung, Platz des Levels in `fetzen.level` = 1, 3, 5, 7, 9, 12) und wird nur
  gezeigt, wenn der Tropfen dieses Levels jetzt oder früher verdient ist (`flags[2] or kept[2]`, beides pro Level in
  `GameState.progress`). Der neue Test `n5_fetzen_view_test.gd` lädt jedes der 64 Level als echte Szene, beendet es mit
  eingesammeltem Tropfen, mit früher gesammeltem und ohne, und vergleicht den Text mit dem Soll aus `story.json` /
  `fetzen_en.json` (unabhängig gerechnet): 192 Läufe, 0 Fehler, in DE und EN dieselbe Zuordnung. Es gibt keinen Weg, auf dem
  der Fetzen eines anderen Levels in den Siegbildschirm kommt. Wahrscheinlicher Anlass der Beobachtung: Jedes Level hat einen
  Tropfen (Fetzen im Raum), aber nur sechs je Welt tragen Text; in den sieben anderen kommt nach dem Einsammeln keiner, in
  Level 3 dann der zweite Text der Welt. Das Spiel ist hier nicht geändert; der Test hält die Zuordnung fest.
- **2 Geheimer Ausgang.** `GameState.complete_level(id, thrifty, drop, via_secret)`: Wird das letzte Raum-Ende über `X`
  erreicht und war das Level noch nicht geschafft, bleibt `done` aus, `secret_out` wird gemerkt, Tropfen und „sparsam“
  gelten, das nächste Level bleibt zu (`is_unlocked` rechnet weiter mit `done` des Vorgängers). Wer normal schafft, setzt
  `done` wie sonst. Schon geschaffte Level bleiben geschafft (nichts wird weggenommen); alte Spielstände brauchen keine
  Umstellung (neues Feld `secret_out` ist nur ein Merker, `SAVE_VERSION` unverändert). „Weiter“ geht dann direkt in das
  geheime Level der Welt (`PuzzleLevelScene._continue`), das Pausenzeichen „Zur Karte“ (neues Signal `map_pressed`) geht
  immer auf die Karte. Die Karte lässt den Pfad zum nächsten Level nur wachsen, wenn das Level geschafft ist.
  Der Siegbildschirm sagt es in einer Zeile (`END_SECRET_OPEN`, DE/EN).
- **Welt 5:** Der geheime Ausgang liegt dort im ersten Raum von `w05_10` (der Durchgang geht danach weiter). Er verlässt das
  Level nicht, also gilt dort der alte Weg (Durchgang endet normal, geheimes Level öffnet). Das Spiel ändert das nicht
  (Räume und Regeln bleiben); der Test prüft Welt 5 über den Zustand und über die Szene mit Ausgang im letzten Raum.

### Strang K

- **Kein Text beim Zielen (1.8):** Beim Ziehen steht nichts mehr unten (`_preview` zeichnet nur noch das Brett), und
  auch das ungültige Loslassen sagt nichts mehr (`reject_aim` ohne Meldung, graue Ablehnung und Ton bleiben).
  `gesture_reason` liefert nur noch Kennwörter (`too_far`, `no_sight` ...), keinen Text. Entfernt aus `texte.csv`
  (16 Schlüssel): `MSG_CANCELLED`, `MSG_RELEASE_CANCEL`, `MSG_RELEASE_THROW`, `MSG_RELEASE_SUCK`, `MSG_ECHO_LOST`,
  `MSG_TOO_FAR`, `MSG_NO_SIGHT`, `MSG_DRAG_AWAY`, `MSG_OCCUPIED`, `MSG_EXIT_FREE`, `MSG_MARKED_ONLY`, `MSG_NO_HOLD`,
  `MSG_DRAG_BACK`, `MSG_ECHO_STUCK`, `MSG_ECHO_FAR`, `MSG_CANT_RECALL`. Bleiben, weil sie nicht beim Zielen stehen:
  `MSG_DRAG_TO_THROW`, `MSG_NO_PATH`, `MSG_PUSH_SIDE`, `MSG_CANT_PUSH` (Tippen), `MSG_ECHO_STAYS` (Ereignis nach einem
  Zug), `MSG_NO_WAY_ON`, `MSG_ROUND`, `MSG_ROOM_START`. `docs/uebersetzung.csv` neu erzeugt.
- **Ungültiges Ziel nur im Bogen:** blass grau (`COLOR_REJECT`, nicht rot) und gestrichelt: Linie, Rahmen der Zielzelle;
  das Kreuz entfällt. Beim Loslassen bleibt der Bogen 0,32 s stehen, seine Spitze zittert um höchstens 2 px je Richtung.
  Mit „Bewegung reduzieren“ zittert nichts (der Bogen bleibt ohne Zittern kurz stehen). Das rote gestrichelte Quadrat
  „letztes Stück“ und der rote Ring „Echo geht verloren“ bleiben (Rot heißt tödlich, das sind sie auch).
- **Koi (1.9), Regeln:** Der Abgleich Solver gegen Spiel (350 Stände, 30 042 Ziele) ergibt keine Abweichung. Regeln,
  Räume, Solver und Lösungen wurden nicht berührt.
- **Koi, Darstellung:** Fangfeld = Zelle des Koi beim Wurf (nicht die Zelle des Echos darüber), weil dort der Wasserring
  ins Wasser passt und weil das Echo je nach Säule verschieden hoch liegt. Der Ring wird nur für gültige Würfe gezeigt
  und aus `PuzzleRules.throw_preview` gerechnet (ohne Wind wie der Bogen). Der Koi schwimmt erst, wenn das Geschoss über
  dem Fangfeld ist (`_catch_wait`, höchstens 2 s, bricht bei Undo/Neustart ab); alle Koi der Aktion warten gemeinsam.
  Das Geschoss endet auf dem Koi so tief wie das Echo dort steht (KOI_DROP). `LevelAnimator.catch_legacy` schaltet das
  nur für Belegzahlen „vorher“ ab. Vollständiger Abgleich: `docs/screenshots/n5/k/koi_abgleich.md`.
- **Tests:** neu `tools/dev/koi_view_test.gd` (liest `tools/dev/koi_solver.json`, erzeugt mit
  `python tools/dev/koi_solver_dump.py` aus dem Solver; ändert sich ein Koi-Raum oder der Solver, neu erzeugen).
  `gesture_test.gd` angepasst (kein Text mehr statt „Zu weit“).

### Strang R

- **1.2 Oberste Regenfelder (Ursache):** `RainLayer._blocked()` nahm neben der Kopfzeile auch das ganze Rechteck der
  Erklärkarte (`hud.card_box`) aus dem Regen. Liegt beim Laden eine Karte (Räume mit `# note:`), fehlten alle
  Regenzellen unter ihr samt dem Rand der Karte; erst nach dem ersten Zug, der die Karte ausblendet, kamen sie
  dazu. Die Zellen selbst (`rain_cells`) stimmten von Anfang an mit `PuzzleRules.in_rain` überein. Jetzt blockt nur
  noch die Kopfzeile; die Karte liegt ohnehin davor. `regen_start_view_test` prüft für alle Regenräume von Welt 4:
  Zellen beim Laden = Zustand, und gezeichnete Flächen vor dem ersten Zug = alle Regenzellen, auch mit liegender Karte.
- **1.3 Löschblatt:** Ein Echo auf `v` bleibt trocken und fest (Regel unverändert, `puzzle_rules.gd` unberührt).
  `RainLayer` führt dafür `_back`: Echos auf `v` mit `in_rain`-Spalte. Schleier und Streifen laufen in diesen Zellen
  auf einem Kind `RainBack` (`z_index -3`, also hinter den Echos) weiter. Die Teilfläche, die das Dach darüber in die
  Echo-Zelle zeichnete, entfällt dann (kein doppelter Schleier). Aufprall bleibt.
- **1.4 Wolke:** Die erste Regenzeile unter der Wolke blendet in neun Streifen (smoothstep, über 55 % der Zelle) von oben
  ein, Schleier und Streifen gleich. Das Ende auf Boden oder erstem Dach bleibt der Aufprall; die Streifen sind je
  Spalte nahtlos übereinander, ohne Zellkante.
- **1.5 Handtücher:** Sie steckten in der mittleren Hintergrundebene `textures/worlds/w4_2_mitte.png` (drei Wäscheleinen
  mit zwei Tüchern und Tropfen, neben dem Regen). Entfernt: die drei Stellen wurden mit Regenstreifen derselben Ebene
  aus einer freien Nachbarstelle gefüllt, der Rest der Ebene ist byte-gleich. Das Original liegt in
  `textures/_archive/w4_2_mitte_mit_handtuechern.png`.
- Belege: `docs/screenshots/n5/r/` (vorher/nachher, 720x1280).

### Strang M (Levelauswahl: Brand, Kraniche, Karte mit Frosch)

**5.1 Welt 2: die Schriftrolle brennt** (`MapBurn`, `tools/dev/n5_brand_view_test.gd`)
- **Anteil** = geschaffte Level von `ids_for_world(2)` (13, mit Bonuslevel) / 13. Ein Level, das das frische Ergebnis
  gerade zum ersten Mal geschafft hat, zählt beim Aufbau noch nicht (`WorldMap.burn_count`); `_play_result` schiebt
  den Anteil 0,3 s später weich nach (1,6 s Sinus, `MapBurn.show_level`). Bei „Bewegung reduzieren“ sofort und ohne
  Flackern.
- **Muster fest je Anteil:** Ein R8-Feld (Zelle 8 px, 90 x ~400 bei 720 px Breite) sagt je Ort, ab welcher Schwelle er
  brennt: Abstand zu Kartenrand und vorhandenen Brandlöchern (Maske `textures/map/w2_brandloecher.png`, gerechnet von
  `tools/dev/n5_loecher.py` aus `w2_1_hinten.jpg`, über `MapGround.back_v` in die gespiegelt gestapelte Karte
  gelegt) plus festes Simplex-Rauschen (Seed fest), dann nach Rang auf 0 bis 1 geordnet. Der Anteil ist nur die
  Schwelle `Anteil * 0,72`: Was bei 4 von 13 brennt, brennt auch bei 5 von 13. Bei 0 von 13 ist der Shader durchsichtig
  (nur die heutigen Löcher des Bildes). Bei 13 von 13 sind 27 % der Fläche neu verbrannt (von 9:16 gemessen; mit
  den vorhandenen Löchern 47 %; 3:4 etwas mehr), 0,72 war nötig, weil die 60-px-Streifen fast die Hälfte der
  Karte freihalten.
- **Schutz:** Zellen im Umkreis von 60 px plus anderthalb Zellen um jeden Linienzug des Wegs (genau die gezeichnete
  Kurve `_curve`) und um das Rechteck jedes Klecks (alle Bilder samt Zahl, ohne Sterne und Inkys Bildzelle) haben
  Feld 1 („nie“). Die Ecken sind rund, der Rand franst 0 bis 16 px nach außen aus. Der Test prüft 9 180 Punkte
  (Weg, 30 px, 60 px, Klecksrand) je Seitenverhältnis mit der Schwelle des vollen Anteils.
- **Zeichnen:** ein Shader auf einem Rechteck über der Karte (Kind der Karte, hinter dem Zeichnen, nach dem
  Untergrund): verkohlter brauner Rand (11 px, weich), dunkler Grund (zwei Brauntöne mit Korn), Glut an der Kante
  (3 px, flackert sanft mit `TIME`, bei reduziert still). Nichts pro Pixel in GDScript. Das Feld wird einmal gerechnet
  (~100 ms am Rechner, am Handy mehr) und im Speicher zwischengemerkt (Schlüssel Fläche, Klecks, Wege).
  `return` im Fragment-Teil ist in Godot-Shadern ein Fehler (der Shader fiel dann stumm auf die rohe Maske zurück):
  Der Test mit Fenster prüft, dass keine rohe Maske auf dem Bild steht.
- **Nicht angefasst:** Weltbild, Ebene 2 (Zeichen), Karten-Logik.

**5.2 Welt 3: Kraniche** (`CraneFlyers`, `tools/dev/n5_kranich_view_test.gd`)
- Alle 4 bis 8 s (zufällig), der erste nach 1,5 s; höchstens drei zugleich (bei voller Zahl wird 0,5 s später
  neu versucht); Größe 0,5 bis 1,0; Deckkraft 0,85; Überquerung 7,5 bis 10,5 s von außerhalb zu außerhalb; Bahn
  `y0 + A sin(...)` mit A = 14 bis 34 px und Wellenlänge 300 bis 480 px. Das Bild blickt nach links: bei Flug nach
  rechts wird gespiegelt.
- Er fliegt im Inhalt der Karte (scrollt mit) auf Höhe des beim Start sichtbaren Teils (150 px unter dessen
  Oberkante bis 330 px darüber unten), damit man ihn sieht. Kind der Karte, `show_behind_parent`, nach dem
  Untergrund und vor der Leine mit den hängenden Kranichen: über dem Weltbild, unter Weg, Klecksen, Zahlen, Sternen,
  Inky und den Bedienelementen (die liegen außerhalb der Karte).
- „Bewegung reduzieren“: Es fliegt keiner (reine Zierde).

**5.3 Welt 5: Karte mit Frosch** (`MapTusche`, `MapFrog`, `tools/dev/n5_frosch_view_test.gd`)
- **Ersetzt das alte Blatt ganz.** Die Vögel, die Wolke und die Sonne der alten Karte waren Stücke des Bildes „Neuer
  Morgen“ (R1/S2), das sich auf der Levelauswahl Raum für Raum füllte. Das fällt dort weg: Die Levelauswahl zeigt das
  Kartenbild (1080 x 3840, WebP lossy 0,85 wie die anderen großen unbewegten Bilder aus N4, Regel in
  `n4_lossy.py`), das Bild aus Stücken steht weiter im Ende (`EndScroll`, `PictureSheet`). `canvas.sheet` bleibt
  als Feld, ist aber immer `null`; `_paint_world5` und `_paint_pending` tun dadurch nichts mehr. Der Merker
  „eingemalt“ im Spielstand wird nicht mehr gesetzt (`unpainted_pieces` wächst nur, bleibt für den Fall, dass das
  Einmalen irgendwo zurückkommt). Angepasst: `picture_view_test` (Abschnitte Knoten, Stücke, Einmalen, Reduziert
  durch Kartenbild-Proben ersetzt, Siegesszene, Bonusknoten und Ende bleiben), `pinsel_view_test` (eine Zeile).
  `tools/dev/r1_bild_shot.gd` (Bilder des Einmalens) läuft für die Levelauswahl nicht mehr.
- **Einpassung:** Breite des Schirms (Faktor Breite / 1080), unten bündig über der Leiste (440 px + Rand wie bisher),
  oben Platz für die Kopfzeile. Ist die Karte höher als das Bild, geht oben der Himmel in seiner Farbe weiter (und
  unten das Wasser): ein winziges Randbild `textures/map/w5_karte_rand.png` (64 x 4, geglättetes Mittel der
  äußersten acht Zeilen, `tools/dev/n5_karte_rand.py`); die gestreckte Bildzeile selbst gab Streifen vom Korn.
- **Knoten:** fest in Bildkoordinaten (`MapTusche.NODES`, Zickzack von unten links nach oben, 12 = Abschluss unter der
  Sonne, 13 = Bonus abseits links), weil die alten Plätze zum Blatt gehörten und eine Seerosenblatt-Ecke mit
  dem Frosch kollidiert hätte. Gleiche kleine Knoten wie bisher (60/76 px, kein Pfad).
- **Frosch:** `MapFrog` zeichnet die 12 Bilder (10 fps) selbst, Fußpunkt (150, 264) liegt auf (260, 3520) in
  Bildkoordinaten und ist so skaliert wie die Karte. Schatten: vier weiche Ellipsen auf dem Blatt (das Bild hat
  einen eigenen kleinen Schatten, der beim Hüpfen mitgeht). Tippen (Körper plus 14 px) ruft `hop()`: ein Bogen von 95
  Bildpunkten in 0,6 s mit leichtem Strecken und Drücken, Schatten schrumpft; solange er hüpft, zählt kein weiteres
  Tippen. Ein Knoten, der näher liegt, geht vor. Reduziert: kein Hüpfer, steht im ersten Bild, nur Quaken.
- **Ton:** neuer Slot `frog_quak`. Es gibt keine eigene Datei; vorhanden ist nur `audio/sfx/frog.ogg` (der Wurf des
  Froschs). Als Platzhalter klingt der Slot über `SoundBank.ALIASES` wie `frog`, 9 dB leiser (`SLOT_DB`). Eine Datei
  `audio/sfx/frog_quak.ogg` (oder `w5/frog_quak.ogg`) ersetzt das ohne Codeänderung. Nichts erzeugt; Tondateien gehören
  Kiki. In `docs/SOUND_SLOTS.md` eingetragen.

### Strang S (Skins und Geschichte: 1.6, 1.7, Teil 4)
- **1.6 Ursache:** Der Papierrand um Inky auf Level- und Weltkarte (`WorldMap._outline`) war ein eigener Sprite mit
  einem Umriss-Shader auf den Inky-Strips. Der Frosch-Skin schneidet im Skin-Shader den Inky-Kopf an der Halslinie ab
  und setzt einen eigenen Froschkopf darauf; der Rand dagegen las das ungeschnittene Inky-Bild und wuchs um den
  abgeschnittenen Kopf (papierfarbener Umriss des alten Inky oben links hinter dem Frosch), den Froschkopf selbst
  umrandete er nicht. Fix: neues `InkyRim` (`scripts/ui/inky_rim.gd`, Knoten weiter `Rim`): Der Körper-Rand rechnet
  dieselbe Halslinie mit (Uniforms `hals_*`, jedes Bild aus `FroschFx.cut_params()`), der Froschkopf bekommt einen
  eigenen Rand (`HeadRim`, Breite in Pixeln des 96er-Bilds, zwei Ringe). Alle anderen Skins haben Inkys Form
  (kein Shader außer dem Frosch ändert das Alpha der Silhouette); ihr Rand ist unverändert. Alle 11 Skins beim
  Laufen auf beiden Karten gesehen.
- **1.7 Träne:** `InkyTraits._attach` setzt die Träne nur noch, wenn der getragene Skin der Standard-Inky ist
  (`schwarz`), sonst nie: Raum (Welt 4, 5), Menüs, Karten, Skin-Auswahl, Siegbildschirm; die Frosch-Sonderlage
  (`tear_point`) bleibt im Code, wird aber nicht mehr gebraucht.
- **4.1 Bild 15:** `02.ogv` (15 s, 720x1248) ersetzt, `02.png` und `02_ende.png` aus der gelieferten `15.webp` (das ist
  das letzte Bild des Videos, Abweichung zum letzten Videobild 1,7 im Mittel; als PNG-Quelle abgelegt, wie alle
  Standbilder, Import verlustbehaftet 0,85), `02_klein.png` (Lanczos 180x312) und `02_rand.png` (wie
  `StorySequence.blurred`) neu berechnet. Das Video beginnt schwarz und endet auf dem freien Inky, ist also kein
  nahtloser Loop: In `story.json` (`bildfolgen.welt4.folge[1]`, nur `art`/`dauer`, kein Text) steht jetzt `einmal` und 15
  statt `schleife` und 8. Ein Tipp springt wie bei allen Einmal-Videos ans Ende. Ein `ablauf.json` gibt es im Spiel
  nicht, die Dauern stehen in `story.json`; die Regie-Fassung liegt unter `build/t7/auftrag/geschichte/ablauf.json`
  (dort noch 8 s schleife, Bild 15 = Datei 02). `Story.music_offset("welt4", 3)` ist damit 23 s.
- **4.2 Musik:** `audio/geschichte/welt4.ogg` (61 s) ersetzt, `loop_offset` 45 s im `.import`. Der Start zum ersten Bild
  ist Code von T8 und blieb; `t8_musik_view_test` (Welt 4: 45/61 s, Dauern 8/15/10) grün bis auf den Titel-Punkt (siehe
  Bericht). Naht im Spiel mit `w1_musik_messung.gd`/`w1_naht_analyse.py` gemessen: 100 ms vor/nach der Naht
  -31,3 / -31,7 dB (-0,4), größter Sample-Sprung an der Naht 0,0074 (sonst im Stück 0,0232).
- **4.3 Erstes Licht:** `skins.json`: `morgenlicht` hängt jetzt an `"bildfolge": "welt4"` statt `"stars": 165`, also
  derselbe Weg wie der Frosch (Skin-Karte nach der Bildfolge auf der Weltkarte, `SkinReveal.show_pending`, wird
  gleich angelegt, der Siegbildschirm zeigt ihn nicht vorher). Bestehende Freischaltungen bleiben: `stars_alt: 165`
  in der Datei; `GameState.skin_free` lässt einen Skin mit Bildfolge auch frei, wenn er schon gezeigt wurde, in
  `skins_kept` steht oder 165 Sterne erreicht sind (nur Skins mit `stars_alt`, der Frosch ist nicht betroffen);
  `migrate_v8` und `_migrate_v7` zählen `stars_alt` mit. Das Spielstandformat ändert sich nicht (Version 9).
  Tests: `s1_view_test`, `worlds_test`, `story_test` (Skin-Karte jetzt nach welt3 und welt4) angepasst.
- **4.4 Eigene Tinte:** Neuer Shader `shaders/skins/tusche.gdshader` (Texturen `tusche_bahnen`/`tusche_borsten`
  bleiben als Dateien liegen, werden nicht mehr benutzt): Verlauf nach `c.fig.y` von Nachtblau über Violett und Rosé
  zu Bernstein, Falten zum Lila aufgehellt, Lichter der Vorlage helles Lila und nur das Auge (rund, auch 2 px weiter
  noch hell) weiß wie beim normalen Inky, goldener Lichtsaum (eine feste Linie von 1 px über `sk_outline` und ein
  Auslauf von 2,5 px nach innen, Kanten scharf), feine goldene Flecken fest in der Figur (Zellen von 5,5 px, keine
  Zeit im Shader, nichts flimmert), Bambusblatt an der Kapuzenspitze (Uniform `tip`, aus `data/inky_anker.json`).
  Die Spitze setzt `scripts/ui/skins/tusche_fx.gd` je Bild über ein eigenes Material; Echos: `EchoSkin` backt jedes
  Bild mit `Skins.echo_style_material(..., strip, frame)`, das `tip` je Bild setzt (Objektstreifen und Geschoss
  `ink_shot` ohne Blatt). Neu in `Skins`: `hood_tip`, `NO_TIP`. Die Skin-Farbe für „schwarz“ (Spritzer, Tropfen,
  Echo-Rand) ist `281e4a` statt `0e0c12` (dunkles Nachtviolett, bleibt auf Papier lesbar).
- **Abweichung vom Vorschlagsbild:** Das Auge dort ist lila; es ist hier hell wie beim normalen Inky (Auftrag).

## Lauf N6

### Strang E

- **Einmalen Welt 5 (Teil 2):** Das Kartenbild bleibt der Grund. Neue Klasse `MapPieces` (Kind von `MapTusche`, unter dem Frosch) legt das `PictureSheet` (41 Stücke, Vögel, Wolke, Sonne) darüber, ohne Papier, Vorzeichnung und Lichter (neue Schalter `show_paper`, `show_lights`, `offsets`). Das Blatt (1290 x 4400) wird auf Breite und Höhe des Kartenbilds (1080 x 3840) gestreckt (Höhe +4 % gegenüber der Breite), damit die Stücke eines Levels bei seinem Knoten liegen. `canvas.sheet` zeigt wieder auf das Blatt; `_paint_world5`, `_paint_pending`, `_play_result` laufen unverändert, der Merker „eingemalt“ (`GameState.mark_painted`) wird wieder vor dem Malen gesetzt. Reduziert: sofort da.
- **Frei bleiben:** Kleckse samt Sternen und Inky, Weg zwischen den Knoten (auch zum Bonuslevel) und Frosch samt Seerosenblatt. Kein Verschieben der Stücke (sie füllen das ganze Bild), sondern eine weiche Maske (`MapPieces.mask_image`, 1 Punkt je 6 Bildpunkte, einmal gerechnet): Über den Stücken liegt das Kartenbild noch einmal, nur dort sichtbar, wo die Maske 1 ist. Test an Punkten (`n6_einmalen_view_test`), mit Fenster zusätzlich Pixelvergleich Karte ohne und mit allen Stücken (Kleckse, Weg, Frosch gleich, weit weg anders). Beim Klecks mit Inky weicht der Pixelvergleich ab (Inky bewegt sich), er ist dort ausgenommen.
- **Sonne:** Das Gegenstück liegt im Himmelsstück `w05_12_05`. Dieses Stück wird um (-43,9 / -577,3) Blatteinheiten verschoben, sodass die Sonne des Bilds (Mitte 880 / 1219) genau auf der Kartensonne (700 / 560) liegt (Abstand 0 px, getestet in beiden Seitenverhältnissen). Weglassen ging nicht, weil die Sonne mit Himmel in einem Stück steckt; ohne Verschiebung hätte die Karte zwei Sonnen. Ihr Hof ist etwas größer als der der Kartensonne.
- **Lichter der Tränen:** auf der Karte nicht gezeigt (sie säßen an Lichtpunkten des Blatts, nicht an den Knoten); im Ende unverändert.
- **Quaken (4.1):** `frog_quak.ogg` (0,6 s, Effektivpegel -26,3 dB gegen -17,9 dB bei `frog`) in `audio/sfx`; `ALIASES` leer, `SLOT_DB` -3 dB (statt -9 dB des Ersatzes): etwa 11 dB leiser als der Froschwurf.
- **Kraniche (4.2):** volle Deckkraft, Größe 0,6 bis 1,1, Schatten in drei wachsenden Schichten (1,0 / 1,07 / 1,15 Größe) in dunklem Blaugrau (0,16 / 0,22 / 0,30), zusammen 25 %, um (12 / 18) * Größe nach rechts unten versetzt (bei gespiegeltem Kranich nach links).

### Strang G
- Story-Videos: Nummern 01–20 der Lieferung laufen fortlaufend über die Folgen (intro 01–04, welt1 05–07, welt2 08–10, welt3 11–13, welt4 14–16, finale 17–20); Länge und Bildrate gegen die alten geprüft (gleich). Titel-Intro ist 27,4 s statt 26,1 s lang (Layout/Länge: Strang T).
- Musik: sieben Stücke wie geliefert; `musik_w1/w2/w3/w5` mit `ffmpeg -c:a libvorbis -q:a 2` neu kodiert, Originale in `game/audio/_archive/musik/` (`.gdignore`, in den Presets ausgeschlossen). Welt-Schleifen haben `loop_offset=0`.
- Welt-Icons: Dateien in halber Auflösung, `WorldIconRuns` führt `SCALE`/`SKETCH_SCALE` (aus `icons.json`), `WorldIcon` zeichnet mit Maßstab 2; SIZE/ORIGIN/BODY stehen in Dateipunkten, `OverviewCanvas.body_rect` rechnet den Maßstab ein. Deduplizierung der Bilder unverändert.
- `vorzeichnung.png`: Lossy-WebP 0,85, keine Mipmaps. Wurde schon bisher nur geladen, wenn ein `PictureSheet` zeichnet (Levelkarte Welt 5, Abspann).
- Texturen über 300 KB: `karte_levelende`, `karte_dialog` (Filter LINEAR, Mipmaps ungenutzt), `rolle_koerper`, `stern_3_plopp_blau`, `inkarus_icon_1024` -> Lossy-WebP 0,85 ohne Mipmaps. `w05_*`-Stücke waren schon Lossy 0,85, bleiben. ASTC 6x6 gibt es in Godot 4.6.1 nicht (nur Vulkan-/Mesa-/basisu-Formate in der Binärdatei, kein Image-Format), daher bleibt 4x4.
- Ausschlüsse (`export_presets.example.cfg`, `.ci.cfg`, beide Presets): `audio/_archive/*`, `textures/player/skins/tusche/tusche_bahnen.png`, `textures/player/skins/tusche/tusche_borsten.png`.
- `tools/dev/n6_export.sh`: baut die Release-APK im Worktree mit Kikis Presets plus diesen Ausschlüssen.

### Strang T

- **Titel auf 720x1320:** `title_screen.gd` rechnet mit der Leinwand 720x1320 und dem sicheren Bereich 540x960 bei
  (90, 180); Maßstab = min(Breite/540, Höhe/960), mittig. Auf dem 720-breiten Bezugsschirm ist der sichere Bereich
  weiter 720 px breit, Schrift (7 % seiner Breite) und Text bei 93,5 % der Höhe landen also an derselben Stelle wie
  vorher. Das Zahnrad bleibt, wie in N3, an der Ecke des Bildschirms (mit Safe Area des Geräts), nicht am sicheren
  Bereich: Auf 3:4 und auf schmalen Geräten liegt es deshalb außerhalb der roten Linie auf dem Papierrand.
- **Intro:** neue Dateien aus `klein/titel/` (27,4 s, letztes Paket bei 27,333 s; gemessen in Godot: Bilder bis
  27,37 s). Der Wechsel in die Schleife hängt unverändert an Musikzeit 26,2 s; das Video läuft darüber hinaus weiter,
  es entsteht kein Standbild mehr. `titel_view_test` fordert Bilder bis mindestens 26,2 s (nach oben offen), prüft
  das Intro zusätzlich allein bis zum Ende und die Einpassung mit 540/960.
- **Titelmusik:** `titel.ogg` byte-gleich aus `klein/musik/` (42,2 s, `loop_offset` 34,2 s unverändert), damit die Tests
  den Endstand sehen; die Datei kopiert auch Strang G.
- **`t8_musik_view_test` „Titel: Menümusik“:** Ursache war kein Fehler im Intro. Der Titel ruft seit N1 `story_begin`
  und spielt `titel.ogg` auf dem Bildfolgen-Spieler; dabei wird `Music.world` auf 0 gesetzt und die Menümusik
  ausgeblendet. Der Prüfpunkt erwartete noch die Menümusik (`world > 0`). Er prüft jetzt: eigenes Stück `titel.ogg`,
  Menümusik aus.
- **Regensäule (4.3):** `rain_layer.gd` kennt einen „flachen Raum“: aller Regen (auch hinter Echos) liegt in der Zeile
  direkt unter der Wolke. Dann blendet die Säule über 25 % der Zelle ein (`FADE_LEN_FLAT`), sonst wie bisher über
  55 %. Die Entscheidung fällt je Zustand beim `refresh`; im Spiel ist `w04_10_01` der einzige Raum von Welt 4,
  der am Anfang so liegt. Test: `n6_t_regen_view_test.gd`.

### Strang K

- **Auftrag und Bestand:** Der Auftrag rechnete mit 512er Inky-Blättern. Im Spiel gibt es sie nicht (die Riesenblätter
  liegen nur im Archiv und im Export fehlen sie); Inky sind 96er Streifen (`game/textures/player/anim`, gebaut von
  `tools/dev/make_player_anim.py`). Die Katze folgt deshalb dem 96er Maß.
- **1.1 Katze „Neun Leben“:** Eigene Streifen, kein Shader: `game/textures/player/skins/katze/` (gebaut von
  `tools/dev/make_katze_anim.py`). Je Bild 120 x 120: das 96er Bild mit 12 px Rand ringsum für Ohren, Schwanz und
  Schnurrhaare (Zelle 320 x 288 deckt x -12..108, y -12..96 des 96er Maßes, Lanczos). Die Meta hat `frame_w/h/char_h`
  wie Inky (Fußlinie, Schrittlänge und `player_art_point` rechnen im 96er Maß) plus `cell_w/cell_h` und `pad`.
  Die Bilder je Animation wählt dieselbe `thin()`-Auswahl, zugeordnet über die Zellposition im Blatt (nicht den Index).
  Bewusst 1x (nicht 2x): halbe Auflösung der 512er Quellen ist dasselbe wie 96er Maß.
- **Geliehene Animationen:** `wave`, `throw`, `suck` gibt es nicht als Katzenblatt: IDLE-Bild 1 in Länge und Tempo des
  Originals (`InkySprite.BORROWED`). `ink_shot`, Titel-Inky (`title/inky`) und `large_dir` bleiben Original-Inky.
- **Echo:** Streifen `echo_spawn/echo_dry/echo_dissolve` der Katze aus IDLE-Bild 1 (Auswackeln und Zerfließen gestaucht und
  gestreckt vom Boden her), die Lachen-Bilder vom Original; das trockene Echo grau gebacken wie das Original
  (Helligkeit um 134, Lichter bleiben), die Färbung bleibt `Skins.echo_material`.
- **Freischaltung:** `skins.json` `tropfen_welt: 1`, `anlegen: false`. `GameState.skin_free` liest den ersten Tropfen-Stern
  in Welt 1 aus `progress`: keine Migration, kein Versionssprung (Spielstand bleibt 9). Bestehende Stände zeigen die
  Karte einmal (`_migrate_v8` lässt Skins mit `tropfen_welt` aus „schon gezeigt“ heraus); `SkinReveal.claim` legt die Katze
  nicht an, die Karte sagt „Wähle ihn in der Skin-Auswahl.“ Frei, aber nicht getragen, bis Kiki wählt.
- **Pfotenspur:** `scripts/ui/skins/katze_fx.gd`, nur im Raum und nur in `run`, Abdrücke auf `room.floor_stains` (unter
  Objekten), 40 % Deckkraft, 1,2 s Verblassen, aus bei „Bewegung reduzieren“ (die Zeit läuft dann nicht).
- **Geteilte Dateien:** `skin_fx.gd` und `inky_traits.gd` ziehen `2*pad` von der Texturgröße ab (andere Skins pad = 0);
  `inky_sprite.gd`, `puzzle_level.gd`, `echo_sprite.gd` laden die Katzenstreifen über `Skins.strips_dir`, nur wenn der
  Skin gebaut wird.
- **4.4 Rand mit Blatt:** `inky_rim.gd` bekommt die Uniform `tip` (aus dem Material des Sprites) und rechnet das
  Bambusblatt (Form wie `tusche.gdshader`) in die Dilatation ein. Test im Fenster: kein Blattpunkt ohne Rand ringsum.
- **5.4 Inky-Größe:** Gemessen (Figurhöhe bei 1440 px Breite): Raum bis 196, Levelkarte 156, Weltkarte 168, Szenenblende 208,
  Skin-Karte 256, Skin-Auswahl groß 310, Karte „Neuer Skin“ 380 px. Die 96er Streifen (81 px Figur) sind also schon
  2,4- bis 4,7fach hochgezogen: nichts zu halbieren, nicht verkleinert. `textures/title/inky` (384er) wird im Spielcode
  nirgends mehr gebaut (nur zwei Tests); Ersparnis dort durch Verkleinern 0 MB, sie fällt im Export ohnehin weg
  (`textures/title/*` im Filter). Vorschlag an Strang G: Ordner entfällt ganz (Import ~4,7 MB astc).

### Strang B

- **Eigenes Android-Template (arm64, Release):** gebaut aus Godot 4.6.1-stable mit `disable_3d=yes optimize=size
  lto=full debug_symbols=no production=yes`, Build-Profil `tools/template/build_profile.gdbuild` und 32 abgeschalteten
  Modulen (Schalter und Begründung: `docs/screenshots/n6/b/template.md`). `libgodot_android.so` 69,2 → 38,1 MB
  entpackt (23,3 → 13,0 MB gepackt), Release-APK 105,3 → 95,1 MB auf demselben Stand.
- **Profil per Skript statt Editor-Fenster:** „Detect from Project“ gibt es in 4.6.1 nur im Editor-UI.
  `docs/screenshots/n6/b/make_build_profile.py` bildet die Erkennung nach, schaltet aber nur unbenutzte Node-/Resource-
  Klassen ab und lässt GUI, Schrift, Ton, Video, Texturen, Shader immer drin (140 Wurzelklassen weg). Das Profil liegt
  nicht in `game/`, weil `export_vollstaendig_test.py` sonst jede Datei in `game/` in der APK erwartet.
- **Physik 2D aus:** kein Skript und keine Szene benutzt Physik-Knoten oder den Physik-Server.
- **Advanced-Textserver bleibt** (HarfBuzz/ICU für die Handschriften); der Fallback wäre kleiner, ist aber nicht
  geprüft. Vulkan und OpenGL bleiben beide (Rückfall auf Geräten ohne Vulkan).
- **Ohne Swappy:** Der Swappy-Download war nicht freigegeben, gebaut ist mit `swappy=no`. Vor einer Veröffentlichung
  mit Swappy neu bauen (Befehle in `template.md`).
- **Preset:** nur `export_presets.example.cfg`, „Android Release“, `custom_template/release=
  "C:/dev/Inkarus/build/n6/b/template/android_release.apk"`. `export_presets.ci.cfg` hat kein Android-Preset und
  bleibt. Kikis `export_presets.cfg` trägt die Zeile erst, wenn Kiki sie einträgt.
- **Geprüft:** Testexport, `export_vollstaendig_test.py` (gleiche 2 Altfehler wie mit Standard-Template), Durchlauf
  im Emulator (Titel → Bildfolge → Karte → Raum → Einstellungen → Neustart, keine Fehler im Log). Keine
  Windows-Gegenprobe: kein C++-Compiler installiert.
