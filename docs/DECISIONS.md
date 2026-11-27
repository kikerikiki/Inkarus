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
Solver ignoriert den Header. Verwendet in w01_01_01 (tippen), w01_02_01
(werfen), w01_02_03 (zurückholen).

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
