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

### „Weiter“ führt bis Lauf G in die Level-Auswahl
Die Karte entsteht in Lauf G. Bis dahin führt das Level-Ende in die
bestehende Auswahl statt direkt ins nächste Level, wie es der Auftrag für die
Karte vorsieht.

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

### Welt 1 ohne Tintenfass, Riss, Fresser und Notiz
„Erste Extras“ in Welt 1 sind Radiergummi, Leiter, Schiebeblock und
Platzierungspunkte. Das Tintenfass erhöht das Budget über `ink` hinaus; damit
passt `par` nicht mehr zu „ink ist par oder par+1“, und es macht Räume
leichter statt interessanter. Die Notiz hatte in der Sichtung keinen Raum, in
dem ihr „genau einmal“ etwas bedeutet.

### Platzierungspunkte kommen erst in Level 9
Runde 3 brauchte `o` in 17 von 20 Leveln der Welt 1, damit die Lösung
eindeutig war. Jetzt sorgt die Geometrie dafür, und `o` ist eine eigene Idee
(„der Punkt ist ein Ziel, kein Standort“).

### Textlose Gesten-Hinweise in den Lehrräumen
Header `hint: throw|suck|tap x,y`. Ein gezeichneter Fingerring führt die
Geste in einer Schleife vor und verschwindet, sobald sie einmal gelungen ist.
**Grund:** „Welt 1 muss ohne jeden Text verständlich sein“ — Ziehen vom
Ritter ist keine Geste, auf die man von allein kommt. Reine Darstellung, der
Solver ignoriert den Header. Verwendet in w01_01_01 (tippen), w01_02_01
(werfen), w01_02_02 (zurückholen).

### Tap auf Block, Boulder oder nasses Echo schiebt
Ein Tap auf etwas Schiebbares läuft hin und einmal dagegen. Vorher wurde er
abgelehnt, weil die Zelle belegt ist. **Grund:** Es ist die naheliegende
Geste, und ohne sie wäre Schieben nur über die Nachbarzelle dahinter
auszulösen. Keine Regeländerung.

### Vorgemerkt für das Abschlusslevel von Welt 1: Reichweite 2
Besonderheit, die vom Solver prüfbar bleibt und keinen neuen Code braucht
(`radius: 2` im Raum-Header). Noch nicht gebaut; Begründung folgt mit G2.
