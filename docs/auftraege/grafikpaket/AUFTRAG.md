# Auftrag: Grafikpaket einbauen

Dieses Paket enthält alle neuen Grafiken für Inkarus in fünf Ordnern. Jeder Ordner hat
eine eigene `LIESMICH.md` mit Dateiliste, Einbau und Abnahme. Die gelten. Dieser Auftrag
legt nur Reihenfolge und gemeinsame Regeln fest.

Die `Vorschau_*.jpg` in den Ordnern zeigen, wie es gemeint ist. Sie werden nicht ins
Spiel übernommen.

## Gemeinsame Regeln

- **Nur Darstellung.** `puzzle_rules.gd`, der Solver und alle Raumdateien bleiben
  unberührt. Parity-Check und `flow_test` müssen nach jeder Phase grün sein.
- **Kein Zug wird langsamer.** Animationen und Effekte laufen parallel zum Spielzug,
  Eingaben werden gepuffert.
- **Farben haben eine Bedeutung:** Rot heißt überall und nur "tödlich". Blau heißt
  "gut für dich". Kein anderes Element bekommt Rot.
- **Lesbarkeit geht vor Schönheit.** Wenn ein Hintergrund oder eine Füllung das Lesen
  eines Raums erschwert, wird sie abgeschwächt oder im Bereich des Spielfelds
  ausgeblendet, nicht der Raum geändert.
- **"Bewegung reduzieren"** in den Einstellungen: Schleifen stehen auf Bild 1, Parallaxe,
  Kamerastöße, Spritzer und Wisch entfallen.
- Alte Grafiken, die ersetzt werden, wandern ins Archiv, nicht in den Papierkorb.
  Am Ende darf im Spiel kein alter Knopf, kein altes HUD-Symbol und keine alte
  Objekt-Grafik mehr sichtbar sein.
- Große Bilder als komprimierte Texturen importieren. Die Projektgröße im Bericht nennen.
- Wurf, Einsaugen und Echo-Darstellung sind NICHT Teil dieses Pakets und bleiben, wie
  sie sind.

## Tempo: was geprüft wird und was nicht

Dieser Abschnitt geht den "Abnahme"-Teilen der LIESMICH-Dateien vor.

- **Pflicht nach jeder Phase:** `flow_test` und Parity-Check. Wird einer rot und lässt
  sich in der Phase nicht beheben: anhalten und berichten, nicht weiterbauen.
- **Screenshots erst ganz am Ende** in einem einzigen Durchgang, nicht pro Phase. Je
  Bildschirm und je Objektart ein Bild, nicht mehr.
- **Keine Bildraten-Messung.** Das prüft Kiki selbst am Gerät.
- **Lesbarkeit:** ein voller Raum pro Welt, nicht drei.
- **Stil-Skins:** ein Screenshot pro Skin, nicht pro Welt.
- **Nicht festbeißen:** Kostet ein einzelner Punkt mehr als etwa 45 Minuten (am ehesten
  der Titel-Shader oder die Parallaxe), nimm die einfachere Lösung, die dasselbe Bild
  ergibt, vermerke es im Bericht und mach weiter.

## Reihenfolge

Nach jeder Phase committen, Tests fahren, weiter. Kein Halt zwischen den Phasen, außer
ein Test wird rot und lässt sich nicht in der Phase beheben.

### Phase 1: `4_effekte_menue/` zuerst die Menü-Teile

Knöpfe, Icons, Karten, Tintenanzeige, Skins. Die Knöpfe zuerst, weil der Titelscreen in
Phase 2 sie braucht.

### Phase 2: `1_titel_icon/`

App-Icon und animierter Titelscreen. Die Knöpfe "Spielen" und "Einstellungen" im Titel
sind die Tintenpillen aus Phase 1 (`knopf_gross`), nicht eigens gezeichnete Formen.
Falls dieser Ordner schon in einem früheren Lauf eingebaut wurde: nur prüfen, dass der
Titel die neuen Knöpfe verwendet, und weiter.

### Phase 3: `3_objekte/`

Alle Fallen und Objekte. Achtung Presse: sie hängt am Takt, siehe LIESMICH.

### Phase 4: `2_welt_optik/`

Hintergründe mit Parallaxe, Wandfüllungen, Weltkarte mit Knoten, Boss-Ebenen. Nach den
Objekten, damit die Lesbarkeit gegen die echten Objekt-Grafiken geprüft wird.

### Phase 5: `4_effekte_menue/` der Rest

Effekte (Spritzer, Staub, Funkeln, Tropfspur, Stern-Plopp, Wisch) und die Zeichnungen
der Erklärkarten.

### Phase 6: `5_stil_skins/`

Sieben Stil-Skins für Inky (Bleistift, Kugelschreiber, Aquarell, Pixel, Tipp-Ex,
Stempel, Leuchtstift). Sie nutzen das Feld `anim_dir` in `skins.json`. Die sechs
Farb-Skins bleiben. In der Skin-Auswahl aus Phase 1 stehen erst die Farben, dann die
Stile. Wurf, Einsaugen, Echo und Effekte bleiben bei allen Skins in Tintenschwarz.

### Phase 7: Texte nachziehen

- Erklärkarte "Dornen": Der Text sagt, man könne hindurchlaufen. Seit Runde 6 sind
  Stacheln auch seitlich tödlich. Text an die Regel anpassen (höchstens 10 Wörter).
- Alle anderen Erklärtexte gegen `LEGEND.md` prüfen und Abweichungen im Bericht listen,
  nicht stillschweigend ändern.

## Abschlussbericht, dann Halt

Kurz halten.

- Je Phase drei Zeilen: was eingebaut, was ersetzt, was archiviert.
- Die Screenshots aus dem Schlussdurchgang unter `docs/screenshots/grafikpaket/`.
- Wo du Hintergrund oder Füllung für die Lesbarkeit abschwächen musstest.
- Wo du die einfachere Lösung genommen hast und warum.
- Projektgröße vorher und nachher.
- Offene Punkte und alles, wo eine Grafik im Spiel nicht funktioniert hat, mit Bild.
- APK und iOS-Export-Stand. Dann Halt.
