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

### Altbestand zählt bis Lauf F als Level mit einem Raum
Die 100 alten `w<Welt>_<Nr>.txt` bleiben bis zum Content-Lauf im Katalog und
laufen als Ein-Raum-Level durch dieselbe Szene. **Grund:** Die bestehenden
Tests bleiben so während des Umbaus aussagekräftig. Lauf F parkt Welt 4 und 5
und ersetzt den Rest.
