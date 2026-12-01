# Auftrag: Animierter Titelscreen und neues App-Icon

Dieses Paket enthält: diesen Auftrag, die Ebenen des Titelscreens (`title_layers/`), das
Vorlage-Video (`Inkarus_Titel_Animation_v3.mp4`) und das neue App-Icon (`icon/`).
Erst Teil 1 (Icon, klein), dann Teil 2 (Titelscreen). Am Ende ein Bericht und Halt.

# Teil 1: App-Icon

- `icon/Inkarus_Icon_1024.png` ist das neue App-Icon (1024 x 1024, ohne Transparenz,
  ohne abgerundete Ecken, die rundet das Betriebssystem selbst).
- Lege es unter `game/textures/icon/` ab und setze es als Projekt-Icon
  (`application/config/icon`).
- iOS: in `export_presets.cfg` **und** `export_presets.ci.cfg` als App-Store-Icon
  (1024) eintragen; die kleineren Größen daraus erzeugen, falls Godot sie nicht selbst
  ableitet. Prüfe im exportierten Xcode-Projekt, dass `AppIcon.appiconset` das neue Bild
  enthält und kein Godot-Standard-Icon mehr.
- Android: als Haupt-Icon (192) eintragen. Für das adaptive Icon das Bild auf 66 % in die
  Mitte einer 432er-Fläche setzen, Hintergrund in Papierfarbe (244, 238, 221), damit
  nichts abgeschnitten wird.
- Altes Icon ins Archiv. Abnahme: je ein Foto oder Screenshot des Icons am
  Homescreen bzw. aus dem Export-Ordner.

# Teil 2: Animierter Titelscreen

Der Titelscreen wird aus Ebenen neu aufgebaut und animiert. Die Ebenen liegen im Ordner
`title_layers/` dieses Pakets (Beschreibung in `LIESMICH.md`). Lege
sie unter `game/textures/title/` ab. Alle Maße beziehen sich auf 1290 x 2796 px; skaliere
die ganze Komposition auf die Bildschirmbreite und halte sie oben verankert, damit sie bei
16:9, 20:9 und 21:9 passt. Der untere Bereich ist für die Knöpfe frei.

Reihenfolge der Ebenen von hinten nach vorn: 01 Papier, 02 Lasur, 03 Tinte schwarz,
04 Welt im Klecks, 08 Lache, Inky, 06 und 07 Schrift, Knöpfe.

## Ablauf beim Start (rund 3,5 Sekunden)

| Zeit | Was passiert |
|---|---|
| 0,0 s | Nur das leere Heftpapier (01). Kurze Ruhe. |
| 0,4 s | Ein Tintentropfen (09) fällt von oben herein, wird dabei schneller und leicht in die Länge gezogen, und trifft bei 645, 1180 auf. |
| 0,9 s | **Der Klecks platzt auf.** Ebene 03 wird über die Wachstumskarte (05) sichtbar: Ein Shader zeigt jeden Pixel, dessen Wert in der Karte unter einem Schwellwert liegt, und der Schwellwert läuft in 0,45 s von 0 auf 1, mit leichtem Überschwingen. So wächst die Tinte vom Einschlagpunkt nach außen, und die Spritzer am Rand kommen zuletzt. Die graue Lasur (02) blendet gleichzeitig weich ein. Kurzer Stoß auf die Kamera (wenige Pixel). |
| 1,4 s | **Im Klecks formt sich die Welt.** Ebene 04 blendet über 0,6 s ein, ebenfalls über die Wachstumskarte von innen nach außen. |
| 1,7 s | **Der Schriftzug schreibt sich.** 06 wird von links nach rechts sichtbar (0,6 s), mit einer weichen, leicht unregelmäßigen Kante wie bei nasser Tinte. 07 folgt 0,15 s später. |
| 2,2 s | **Inky springt heraus.** Einfacher Sprung: Er startet klein in der Mitte des Kleckses (645, 1180), wächst im Flug auf volle Größe und landet in einem Bogen bei 655, 2190. Nutze die vorhandenen Sprung-, Fall- und Lande-Animationen. |
| 2,7 s | Bei der Landung erscheint die Lache (08): Sie wächst von Inkys Füßen aus in 0,25 s auf, die Rinnsale laufen danach in 0,5 s nach unten (Maske von oben nach unten aufziehen). Kleiner Spritzer-Effekt. |
| 3,0 s | Inky geht in seine Idle-Animation. Die Knöpfe blenden von unten ein. |

## Danach, solange der Titel offen ist

- Inky bleibt in der Idle-Animation, in der gewählten Skin-Farbe.
- Alle 4 bis 7 Sekunden löst sich am unteren Rand des großen Kleckses ein Tropfen und
  fällt in die Lache, die kurz Wellen schlägt. Zufälliger Abstand, nie zwei zugleich.
- Die Welt im Klecks (04) bewegt sich ganz leicht gegen den Rest (wenige Pixel, langsam),
  damit sie wie ein Fenster wirkt.
- Kein Dauerwackeln, kein Blinken. Der Bildschirm soll ruhig sein.

## Regeln

- **Überspringbar:** Ein Tap während der Animation springt sofort zum Endzustand.
- **Nur einmal pro App-Start:** Kommt man aus dem Spiel zurück zum Titel, steht sofort der
  Endzustand.
- **Einstellung "Bewegung reduzieren":** dann ohne Kamerastoß und ohne Parallaxe.
- Inky nutzt die Animationen aus dem Spiel, kein eigenes Bild. Achte auf die Blickrichtung.
- Der Sprung ist reine Darstellung, keine Spielregel.
- Ton-Einhängepunkte für Tropfen, Aufplatzen, Landung und fallende Tropfen in der
  `SoundBank` anlegen, Slots dürfen leer sein.
- Der alte Titelscreen entfällt. Das Querformat-Titelbild bleibt im Archiv.

## Abnahme

- `flow_test` erweitert: Animation läuft durch, Tap überspringt sie, zweiter Besuch des
  Titels zeigt sofort den Endzustand, Knöpfe funktionieren in beiden Fällen.
- Bildfolge mit 8 Standbildern der Animation unter `docs/screenshots/titel_animation/`.
- Vergleich des Endzustands mit `00_referenz_endbild_ohne_inky.jpg`.
- APK. Dann Halt.

---

# Ergänzung (Fassung 3): fließende Tinte, leuchtender Schriftzug, Knöpfe aus der Lache, mehr Schwung

Vorlage ist das Video `Inkarus_Titel_Animation_v3.mp4`. Es zeigt Ablauf und Stimmung;
Timing und Feinheiten darfst du im Spiel besser machen. Die Punkte hier ergänzen den
Ablauf oben und gehen ihm vor, wo sie sich widersprechen.

## 1. Die Tinte fließt weiter

- Nach dem Aufplatzen bleibt der Klecks nicht stehen. Seine Ränder kriechen langsam
  weiter nach außen und geben mehr von der Welt dahinter frei. Schnell in den ersten zwei
  Sekunden, dann immer langsamer, nach etwa zehn Sekunden praktisch Stillstand.
- Ungleichmäßig: An manchen Stellen läuft die Tinte weit, an anderen kaum. Nach unten
  läuft sie etwas weiter als nach oben.
- Grenzen: Der Schriftzug oben und der Bereich von Lache und Knöpfen unten bleiben frei.
- Umsetzung: ein Abstandsfeld um die Maske aus Ebene 03 (einmal vorberechnet), mal ein
  Rauschbild, gegen einen wachsenden Schwellwert. Die Welt (04) muss dafür größer
  vorliegen als bisher; nimm den rechten Teil des Querformat-Titelbilds aus dem Archiv
  und lege ihn vollflächig hinter die Maske.

## 2. Der Schriftzug leuchtet und atmet

- **Tinte und Welt wabern NICHT.** Kein Verzerren des Klecksrands, kein Pulsieren der
  Welt, kein Lichtschein um das Fenster. Die Tinte bewegt sich nur durch das Fließen aus
  Punkt 1.
- **Der Schriftzug bekommt ein Leuchten,** das langsam hinaus- und wieder hineingeht:
  ein warmer Schein direkt hinter den Buchstaben von "INKARUS" und "TALES OF INK".
- Er besteht aus zwei Teilen: einem engen, festen Saum um die Buchstaben, der immer da
  ist, und einem weichen, weiten Schein, dessen Reichweite und Stärke atmet. Ein Atemzug
  dauert etwa 2,6 Sekunden, weich ein und aus, nie ganz weg.
- Das Leuchten beginnt, sobald der Schriftzug steht, und läuft, solange der Titel offen
  ist. Die Buchstaben selbst bleiben tintenschwarz und unverändert scharf.
- Im Fenster dürfen vereinzelt kleine Lichtpunkte auffunkeln, sparsam.
- Mit "Bewegung reduzieren" steht das Leuchten still auf mittlerer Stärke.

## 3. Die Knöpfe tropfen aus der Lache

- Sobald Inky gelandet ist und die Lache steht, löst sich aus ihr ein dicker Tropfen,
  läuft nach unten und quillt dort zum Knopf **"Spielen"** auf (mit Überschwingen).
- Aus der Unterkante dieses Knopfs läuft ein zweiter Tropfen weiter und wird zum Knopf
  **"Einstellungen"**.
- Die Knöpfe sind schwarze Tintenpillen mit Schrift in Papierfarbe. Die Schrift blendet
  ein, wenn die Form steht. An der Unterkante hängen ein paar kurze Rinnsale.
- Im Ruhezustand atmen die Knöpfe ganz leicht. Beim Antippen quetschen sie sich kurz und
  spritzen ein paar Tropfen.
- Die Knöpfe sind erst antippbar, wenn ihre Schrift da ist. Ein Tap davor überspringt
  wie gehabt die ganze Animation.
- Weitere Einträge (Skins, Notizen) kommen als kleinere Tintentropfen neben oder unter
  die zwei Hauptknöpfe.

## 4. Mehr Schwung

- **Einschlag:** kurzer Kamerastoß, dazu fliegen 30 bis 40 Tröpfchen strahlenförmig weg
  und fallen in einem Bogen.
- **Schriftzug:** "INKARUS" stempelt sich mit Überschwingen ins Bild (kurz zu groß, dann
  auf Maß) mit einem kleinen Stoß, statt nur aufgezogen zu werden. Die Unterzeile
  schreibt sich weiter von links nach rechts.
- **Inky kommt mit einem einfachen Sprung.** Er schnellt klein aus der Mitte des
  Kleckses heraus, wächst im Flug auf volle Größe, als käme er auf den Betrachter zu, und
  landet in einem Bogen bei 655, 2190. Normale Sprung-Animation, dann Fall-Animation,
  Landung, Idle. **Kein Doppelsprung, kein Salto,** so wie im
  Video. Der Auftritt dauert rund 0,7 Sekunden. Inky darf
  dabei den Schriftzug nie verdecken: Sein Kopf bleibt unter der Unterzeile.
- **Inky:** bekommt einen schmalen Rand in Papierfarbe, damit er sich von der dunklen
  Welt abhebt. Bei der Landung staucht er kurz und federt nach.
- **Lache:** breitet sich mit Überschwingen aus.
- Alles Überschwingen ist kurz. Nach rund 4,5 Sekunden steht der Bildschirm ruhig.

## Abnahme (zusätzlich)

- Bildfolge mit 10 Standbildern, darunter eines 10 Sekunden nach Start, das die
  weitergeflossene Tinte zeigt.
- Schriftzug und Knöpfe sind in allen drei Seitenverhältnissen frei von Tinte.
- Bildrate am Handy messen: Der Titelscreen muss flüssig laufen. Wenn der Shader zu
  teuer ist, das Rauschen vereinfachen, nicht das Fließen streichen.
