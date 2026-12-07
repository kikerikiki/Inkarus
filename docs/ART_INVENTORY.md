# Art-Inventur — alle 108 PNGs unter `game/textures/`

## Nachtrag Runde 4 (Karte, Erklärkarten, Farben)

**Fehlt als Artwork, im Spiel durch Gezeichnetes ersetzt:**

| Was | Behelf im Spiel | Wo |
|---|---|---|
| Landschaft der Levelkarte je Welt (Notizbuch, Wüste, Schreibtisch) | Hintergrund der Welt plus Tuschestriche am Wegrand: Büroklammer, Stern, Spirale / Düne, Kaktus / Kaffeering, Bleistift | `world_map.gd::_draw_decor` |
| Level-Knoten, besonderer Knoten fürs Abschlusslevel, Bonus-Knoten | gezeichnete Kreise mit Nummer, Doppelring mit Zacken, Tropfen | `world_map.gd::_draw_node` |
| Weltkarte: drei Welten als zusammenhängende Karte | drei Papierblätter mit Eselsohr und einem Strich-Emblem, verbunden durch einen Tuschepfad | `world_map.gd::OverviewCanvas` |
| Symbole der 19 Erklärkarten | je ein paar Tuschestriche | `notes.gd::draw_symbol` |
| Zettel der Erklärkarte | gezeichnetes Papier mit Klebestreifen | `note_card.gd` |
| Fragezeichen-, Undo-, Menü-, Restart-Knopf | gezeichnete Glyphen | `level_hud.gd::GlyphButton` |
| Sterne (Karte, fliegender Stern) | gezeichneter fünfzackiger Stern in Gold | `world_map.gd` |

Im Level-Ende steht weiterhin `textures/ui/pokal fin.png` für die drei
Sterne; auf der Karte sind es gezeichnete Sterne. Das ist uneinheitlich und
wartet auf eine Entscheidung (Pokal oder Stern).

**Nicht mehr benutzt seit Runde 4:** `other/NotebookTrials.png`,
`other/AncientScrolls.png` und `other_elements/levelbutton.png` (alte Welt-
und Levelauswahl). Bleiben als Reserve im Repo.

**Farben:** keine neuen Grafiken. Die schwarzen Inky-Grafiken werden per
`shaders/ink_tint.gdshader` eingefärbt.

## Nachtrag Runde 3, Lauf C (Branch `art/ink-painter`)

**Die Wände werden jetzt in der Engine gezeichnet, nicht mehr komponiert.**
`WallPainter` (`game/scripts/puzzle/wall_painter.gd`) zeichnet Umriss und
Füllmuster prozedural aus dem Stil-Parametersatz des WorldTheme; die fünf
Weltstile stehen in `game/themes/world_1..5.tres`. `tools/dev/make_tiles.py`
und `textures/generated/` sind entfernt. Dadurch geänderte Einträge unten:

- `tileSets/TileSetLineKuraz3.png`, `TileSetLinie.png`, `Untitled_Artwork.png`,
  `Ink_half-0005.png`: **nicht mehr benutzt** (waren Quellen der komponierten
  Atlanten) → Reserve/verworfen.
- `tileSets/wasser-0005.png`, `wasser_half-0005.png`: **verworfen** — Pfützen
  und eingefüllte Tinte sind gezeichnet (`puddle_cell.gd`).
- `quirks/Door.png`, `DoorOpen.png`: **verworfen für Türen** — Tür, Falltür und
  Schranke sind gezeichnet (`door_cell.gd`, Bauform aus Nachbarzellen).
  Bleiben Reserve (z. B. Deko).
- `quirks/circle_05.png`: **verworfen** — Platzierungspunkte sind gezeichnete
  Tintenringe. `circle_01.png` wird nur noch als Saug-Partikel genutzt.
- Restart-/Menü-Icons: gezeichnete Tusche-Glyphen, kein Font-Zeichen mehr
  (der "Fehlt"-Eintrag dazu ist erledigt).
- **Fehlt neu:** Hintergrund-Artwork für Welt 4 (Maschine) — aktuell eine
  Farbfläche plus Papierblatt. Ebenso weiterhin: Weltkarten-Bilder für die
  Welten 2 bis 5 (Weltauswahl nutzt den levelbutton-Behelf).
- **Erledigt aus der alten Fehlt-Liste:** Autotile-Atlanten (Wände gezeichnet),
  Pfütze in Tusche-Optik (gezeichnet), Platzierungspunkt (gezeichnet),
  Restart-/Menü-Icons (gezeichnet).

Stand: Lauf A (Branch `art/asset-pass`). Jede Datei wurde geöffnet und beurteilt.
Maße programmatisch erfasst; Frameraster der Spritesheets per `tools/dev/probe_sheets.py`
verifiziert (nicht geraten).

**Verwendung**-Spalte: `benutzt: <wo>` (Lauf A), `Reserve B: <Mechanik>` (für Lauf B
eingeplant), `verworfen (<Grund>)`. Fehlende Grafik steht unten unter **Fehlt**.

Zellgröße im Spiel: 72 px, Portrait 720x1280, Tusche-auf-Papier-Ästhetik.

## tileSets/ (15)

Wichtigster Befund der Inventur: **Keine einzige Datei hier ist ein echter
Autotile-Atlas** (Kanten-/Ecken-Varianten). Die Kuraz-Reihe sind Einzelkacheln mit
Tuschelinien-Rand, die Wüsten-Dateien sind Collagen aus lose platzierten Blöcken.
Autotile-Atlanten werden deshalb per Skript (`tools/dev/make_tiles.py`) aus den
vorhandenen Rändern/Füllungen kompositiert — keine neue Grafik, nur Neuzusammensetzung.

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| tileSets/TileSetLineKuraz3.png | 128x128 | Einzelkachel | Quadrat mit welligem Tuschelinien-Rand, Mitte leer | benutzt: Randquelle W1-Wand-Autotile | gut |
| tileSets/TileSetLineKuraz2.png | 128x128 | Einzelkachel | wie Kuraz3, unruhigerer Rand | verworfen (schwächere Variante von Kuraz3) | brauchbar |
| tileSets/TileSetLinie.png | 128x128 | Einzelkachel | Quadrat mit geradem, kräftigem Tuschrand | benutzt: Randquelle W2-Wand-Autotile | gut |
| tileSets/LineKurazTestTest.png | 128x128 | Einzelkachel | gerader Rand, Duplikat-Charakter zu TileSetLinie | verworfen (Duplikat) | Test |
| tileSets/TileSetKurazTest2.png | 128x128 | Einzelkachel | fast leeres weißes Quadrat | verworfen (leerer Test) | Test |
| tileSets/LineKuraztest.png | 16x16 | Einzelkachel | Minimal-Linientest | verworfen (16px-Test) | Test |
| tileSets/Untitled_Artwork.png | 512x512 | Strich-Sammlung | 4 Tuschstriche: Welle, Doppellinie, Diagonal-Schraffur, dichtes Gekritzel | benutzt: Schraffur-Füllung der Wand-Autotiles (W1 diagonal, W2 dicht) | gut |
| tileSets/Ink_half-0005.png | 80x80 | Einzelkachel | kleiner schwarzer Tintenblob oben links | Reserve B: Tintenboden-Deko | brauchbar |
| tileSets/Ink_halfka-0005.png | 80x80 | Einzelkachel | Variante von Ink_half | verworfen (Duplikat) | brauchbar |
| tileSets/wasser-0005.png | 80x80 | Mini-Kachelmuster | blaues Wasser-Pixelmuster, ~20px-Kacheln mit Wellenkante | benutzt: Pfützen-Textur (skaliert) | brauchbar |
| tileSets/wasser_half-0005.png | 80x80 | Mini-Kachelmuster | wie wasser, halbhohe Kacheln | benutzt: Pfützen-Oberkante | brauchbar |
| tileSets/Wuste_tileset.png | 516x516 | Collage | Sandstein-Blöcke, Plattform mit Erdkante, schwarze Ziegel, glatte Sandkacheln, Hieroglyphen-Steine, Horusauge — lose platziert, KEIN Raster | Reserve B: Wüsten-Welt (Regionen manuell schneiden) | gut |
| tileSets/Wuste_Tileset_new.png | 258x258 | Collage | identischer Inhalt wie Wuste_tileset in halber Größe | verworfen (kleineres Duplikat) | brauchbar |
| tileSets/hieroglyph_sprites_by_asalga.png | 131x131 | Kachelsatz | 4x4 Hieroglyphen-Symbole à ~32px | Reserve B: Wüsten-Deko | gut |
| tileSets/Brick_Feuer_test.png | 512x512 | Ausschnitt | dunkle Ziegelwand mit Feuersaum unten, weißes Loch links, kein Raster | Reserve B: Druckerei/Maschinen-Welt (Regionen schneiden) | brauchbar |

## bg/ (8)

Alle Hintergründe sind Landscape; das Spiel ist Portrait. Verwendung immer als
`TextureRect` mit `KEEP_ASPECT_COVERED` (mittiger Crop, keine Verzerrung).

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| bg/liniert.png | 400x280 | Hintergrund | weißes liniertes Papier, rote Randlinie links | benutzt: W1-Level-Hintergrund (Papierlinien ersetzen draw_line) | gut |
| bg/Bg.png | 1080x720 | Hintergrund | grau-blaues liniertes Papier, rote Randlinie, Sketch-Wasserzeichen rechts unten (fällt beim Portrait-Crop weg) | Kandidat W1-Hintergrund (schärfer als liniert, aber kühler Farbton) — Reserve | gut |
| bg/NotebookBackground.png | 1080x720 | Hintergrund | Notizbuch-Doppelseite, Spiralbindung oben, Kugelschreiber-Vignette | benutzt: Menü-Hintergrund (Level-/Weltauswahl, Einstellungen) | gut |
| bg/tableBackground.png | 1536x1024 | Hintergrund | braune Holzmaserung ("coldrock rockZ!"-Schriftzug rechts oben, fällt beim Crop teils weg) | benutzt: W2-Level-Hintergrund (Schreibtisch) | gut |
| bg/EgyptBackground.png | 1280x720 | Hintergrund | Sepia: Pyramide mittig, Palmen, Karawane | Reserve B: Wüsten-Welt | gut |
| bg/BackgroundBridge.png | 1280x720 | Hintergrund | Bleistift-Skizze Brücke über Bach auf Karopapier | Reserve B | gut |
| bg/BackgroundIsland.png | 1280x720 | Hintergrund | Skizze schwebende Inseln/Säulen | Reserve B: Wasser-Welt | gut |
| bg/BackgroundLeuchtturm.png | 1280x720 | Hintergrund | Skizze Leuchtturm mit Klippe | Reserve B: Wasser-/Leuchtturm-Welt | gut |

## quirks/ (42)

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| quirks/Door.png | 256x256 | Einzelsprite | gotische Holztür mit Bogen, geschlossen, Tuscheschattierung | benutzt: Tür zu (D/F) | gut |
| quirks/DoorOpen.png | 256x256 | Einzelsprite | dieselbe Tür offen (schwarzer Durchgang) | benutzt: Tür offen | gut |
| quirks/flacheInkPlat.png | 512x512 | 2-Zustands-Sheet | flache Tintenkreatur mit Augen, 2 Varianten übereinander (Augen offen / zu) | benutzt: Druckplatte (unbelegt/gedrückt) | gut |
| quirks/PressedPlat.png | 450x200 | Einzelsprite | Kapuzenwesen in dunkle Plattform zerlaufen | verworfen für Platte (liest sich als Kreatur, flacheInkPlat ist klarer); Reserve B | gut |
| quirks/Spikes.png | 200x100 | Einzelsprite | Zickzack-Tuschelinie (4 Zacken) | benutzt: tödliche Zelle W1 | gut |
| quirks/eraser.png | 512x512 | Einzelsprite | blauer Radiergummi, isometrisch | benutzt: tödliche Zelle W2 (Schreibtisch-Welt) | gut |
| quirks/EraserTTest.png | 250x250 | Einzelsprite | Radierer blau/rosa, Testversion | verworfen (Duplikat von eraser) | Test |
| quirks/ParchmentOpen.png | 200x200 | Einzelsprite | offenes Pergament, Pixel-Stil | benutzt: Ausgang (E) | gut |
| quirks/ParchmentCLose.png | 200x200 | Einzelsprite | eingerolltes Pergament (obere Bildhälfte) | Reserve: Ausgang-gesperrt-Variante (aktuell gibt es keinen gesperrten Ausgang) | gut |
| quirks/circle_01.png | 512x512 | Einzelsprite | weicher heller Kreis-Gradient | benutzt: Wurfziel-Vorschau + Saug-Partikel | gut |
| quirks/circle_05.png | 512x512 | Einzelsprite | weicher grauer Kreis-Gradient | benutzt: Platzierungspunkt 'o' | gut |
| quirks/ink.png | 500x500 | Einzelsprite | schwarzer Tintenklecks, Pixel-Stil | benutzt: Wurf-Blob + Trail-Partikel + gefüllte Pfütze | gut |
| quirks/InkBehälter.png | 200x250 | Einzelsprite | volles Tintenfass, Glas | Reserve B: Budget-Nachschub | gut |
| quirks/InkBehälterEmpty.png | 200x250 | Einzelsprite | leeres Tintenfass | Reserve B: Budget-Nachschub (verbraucht) | gut |
| quirks/ladder.png | 512x512 | Einzelsprite | Holzleiter, Tusche | Reserve B: Leiter | gut |
| quirks/Rift.png | 512x512 | Einzelsprite | schwarzer Tuschewirbel/Riss | Reserve B: Rift-Paar | gut |
| quirks/rift-test.png | 250x250 | Einzelsprite | Riss, Testversion | verworfen (Duplikat von Rift) | Test |
| quirks/StickyNote.png | 500x273 | Einzelsprite | gelbe Haftnotiz mit Klebeband | Reserve B: Einmal-Plattform | gut |
| quirks/ThinPaper.png | 500x293 | Einzelsprite | dünnes Papier mit Rissen/"CRASH" | Reserve B: brechendes Papier | gut |
| quirks/CoffeeStain.png | 400x218 | Einzelsprite | brauner Kaffeefleck, organisch | Reserve B: Klebe-Wand | gut |
| quirks/DeskLamp.png | 734x400 | Einzelsprite | graue Schreibtischlampe | Reserve B: Lampe | gut |
| quirks/lamp_cone.png | 512x512 | Einzelsprite | Lichtkegel-Dreieck, grau | Reserve B: Lampenkegel | gut |
| quirks/REDACTED_Platform.png | 400x400 | Einzelsprite | schwarzer Zensur-Balken | Reserve B: unsichtbare Plattform | gut |
| quirks/REDACTED_SecretText.png | 400x400 | Einzelsprite | "CONFIDENTIAL"-Notiz auf Pergament | Reserve B: Story-Deko | gut |
| quirks/lever_up.png | 512x512 | Einzelsprite | Hebel oben | Reserve B: Hebel | gut |
| quirks/lever_down.png | 512x512 | Einzelsprite | Hebel unten | Reserve B: Hebel | gut |
| quirks/Press_frame.png | 600x327 | Einzelsprite | Pressen-Rahmen, Metall | Reserve B: Presse | gut |
| quirks/Press_Piston.png | 600x327 | Einzelsprite | Pressen-Kolben | Reserve B: Presse | gut |
| quirks/MoveAbleScribblew.png | 335x42 | Einzelsprite | gezackte Kritzel-Linie, flach breit | Reserve B: Schiebeblock | brauchbar |
| quirks/InkEater.png | 512x512 | Einzelsprite | zotteliges schwarzes Monster, weiße Augen | Reserve B: Ink Eater | gut |
| quirks/EyeOfRah.png | 400x400 | Einzelsprite | Auge des Ra, Medaillon | Reserve B: Sichtkegel-Wächter | gut |
| quirks/sandspawner.png | 1024x559 | Einzelsprite | Löwenkopf-Relief mit Papyrus | Reserve B: Sand-Spawner-Deko | gut |
| quirks/SandGrain.png | 2x2 | Farbpixel | 2x2 gelbe Pixel | verworfen (kein Sprite; Sand braucht echte Grafik → Fehlt-Liste) | unbrauchbar |
| quirks/NewspaperFloor.png | 400x218 | Einzelsprite | Zeitungsseiten in Perspektive ("DAILY NEWS") | Reserve B: Zeitungsboden | gut |
| quirks/HeadlineBelt.png | 400x150 | 5er-Streifen | Zeitungs-Schlagzeilen, 5 Segmente à ~80x150 | Reserve B: Laufband | gut |
| quirks/Platform.png | 1024x102 | Einzelsprite | lange dunkle Holzplattform | Reserve B | gut |
| quirks/Bridge.png | 200x20 | Einzelsprite | dünner schwarzer Balken | Reserve B: Brücke | brauchbar |
| quirks/redlamp.png | 512x512 | Einzelsprite | rote Hängelampe | Reserve B: Lichtfalle | gut |
| quirks/RedLighttTest.png | 500x500 | Einzelsprite | rote Leuchte, Testversion | verworfen (Duplikat von redlamp) | Test |
| quirks/TorchTest.png | 200x150 | Einzelsprite | Fackel, Pixel-Test | verworfen (Testgrafik, passt stilistisch nicht) | Test |
| quirks/Idle.png | 28x28 | Einzelsprite | rotes Mini-Rechteck | verworfen (Platzhalter) | Test |
| quirks/Jump (28x28).png | 224x28 | 8er-Streifen | rote Mini-Rechtecke | verworfen (Platzhalter) | Test |

## sprites/ (9) — die Riesensheets

Frameraster per Skript verifiziert. FALL/JUMP/RUN/IDLE liegen sauber auf einem
512x512-Raster; bei FLIP/JUMP2/LAND/DEATH ragt Inhalt über die 512er-Zeilengrenzen
(Frames werden in A3 per Leerspalten-Segmentierung geschnitten, nicht per starrem Raster).

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| sprites/IDLE.png | 9728x9728 | Spritesheet 19x19, Frame 512x512, 345 belegt | Inky-Idle (Atmen), absurd viele Frames | benutzt: A3-Quelle "idle" (Frames ausgedünnt) | gut, aber 90 MB importiert → bleibt vom Export ausgeschlossen |
| sprites/RUN.png | 2560x2560 | Spritesheet 5x5, Frame 512x512, 22 belegt | Inky-Laufzyklus | benutzt: A3-Quelle "run" | gut |
| sprites/FALL.png | 3072x2560 | Spritesheet 6x5, Frame 512x512, 30 belegt | Inky fallend | benutzt: A3-Quelle "fall" | gut |
| sprites/JUMP.png | 3072x2560 | Spritesheet 6x5, Frame 512x512, 30 belegt | Inky Absprung | benutzt: A3-Quelle "jump" | gut |
| sprites/JUMP2.png | 3072x2560 | Spritesheet 6 Spalten, Inhalt überragt Zeilenraster | Inky Sprung-Scheitel | Reserve (JUMP reicht für die kurzen Hüpfer) | gut |
| sprites/LAND.png | 4096x4096 | Spritesheet 8 Spalten, Inhalt überragt Zeilenraster | Inky Landung | benutzt: A3-Quelle "land" | gut |
| sprites/DEATH.png | 4096x3584 | Spritesheet, Inhalt überragt 512er-Raster | Inky zerfließt | benutzt: A3-Quelle "death" | gut |
| sprites/FLIP.png | 3072x3072 | Spritesheet 6 Spalten | Inky Drehung | verworfen für A (keine Flip-Aktion im Spiel); Reserve | gut |
| sprites/wave.png | 7200x646 | Spritesheet 18x1, Frame 400x646 | Tintenwellen-Effekt | Reserve B: Wasser-Welt / Titel-Deko | gut |

## player/ (7)

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| player/inky_idle.png | 512x512 | Einzelsprite | Inky, Kapuzenwesen, ein Frame aus IDLE | benutzt: Player-Fallback + Statue-Basis | gut |
| player/inky_dry.png | 512x512 | Einzelsprite | Inky dunkler/matter (getrocknet) | benutzt: Statue | gut |
| player/HalfEcho.png | 63x101 | Einzelsprite | kleiner heller Inky | benutzt: nasse Echo-Phase (visuell) | gut |
| player/idle.png | 146x234 | Einzelsprite | Inky stehend, ältere Version | verworfen (ersetzt durch inky_idle) | brauchbar |
| player/fall-test.png | 250x250 | Einzelsprite | Inky fallend, Testpose | verworfen (A3 liefert echte Fall-Frames) | Test |
| player/jump-test.png | 250x250 | Einzelsprite | Inky springend, Testpose | verworfen (A3 liefert echte Jump-Frames) | Test |
| player/test-run-v1.png | 1280x1280 | Spritesheet 5x5, Frame 256x256 | älterer Laufzyklus | verworfen (RUN.png ist die bessere Quelle) | brauchbar |

## ui/ (14)

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| ui/Button.png | 450x250 | Nine-Patch-Kandidat | grauer Tusche-Button mit Tropfen unten | benutzt: Standard-Button-StyleBox (Theme) | gut |
| ui/EndOfLvlBtn1.png | 600x250 | Nine-Patch-Kandidat | schwarzer Tusche-Button mit Tropfen | benutzt: Sieg-Overlay-Buttons | gut |
| ui/EndOfLvlBtn2.png | 600x250 | Nine-Patch-Kandidat | identisch zu Btn1 | verworfen (Duplikat) | Duplikat |
| ui/EndOfLvlUI.png | 694x446 | Panel | großes dunkles Tinten-Panel mit Kleckstextur und Tropfrand | benutzt: Sieg-Overlay-Rahmen | gut |
| ui/pokal Level.png | 50x50 | Einzelsprite | kleine Goldtrophäe mit Tintendrip | benutzt: Sterne in der Levelauswahl | gut |
| ui/pokal fin.png | 192x192 | Einzelsprite | große Goldtrophäe mit Tintendrip | benutzt: Sterne im Sieg-Overlay | gut |
| ui/ProgressFrame.png | 466x96 | Nine-Patch-Kandidat | Tuschespritzer-Rahmen, Mitte leer | benutzt: Weltfortschritt-Rahmen | gut |
| ui/ProgressFill.png | 433x85 | UI-Füllung | schwarze Tuschespur | benutzt: Weltfortschritt-Füllung | gut |
| ui/inkbar.png | 200x45 | UI-Rahmen | grauer länglicher Rahmen mit Spitzen | benutzt: Mini-Inkbar unter dem Player (A5-Entscheidung) | gut |
| ui/inkbar_inside.png | 186x38 | UI-Füllung | schwarze Kritzel-Füllung, passt in inkbar | benutzt: Mini-Inkbar-Füllung | gut |
| ui/CheckboxChecked.png | 92x50 | Einzelsprite | Kästchen mit X | Reserve (Einstellungen haben aktuell keine Checkbox) | gut |
| ui/CheckboxUnchecked.png | 92x50 | Einzelsprite | leeres Kästchen | Reserve | gut |
| ui/EchoSpawnButton.png | 175x175 | Einzelsprite | Tintenspirale mit Echo-Icon | verworfen (Spawn-Button existiert seit Tap-Steuerung nicht mehr) | gut |
| ui/InkarusFeedbackBild.png | 700x720 | Illustration | Inky mit Sprechblase "Bewerfe mich!" | benutzt: Feedback-Menü | gut |

## other/ + other_elements/ (4)

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| _archive/backgroundInky.png | 2560x1440 | Titel-Artwork (Querformat) | Inky mit Schwert zwischen Tuschewelten, Logo "INKARUS — TALES OF INK" oben | Archiv (nicht im Export): war bis zum animierten Titel das Titelbild; sein rechter Teil ist die Welt im Klecks (`title/quelle/04b`) | gut |
| title/ | 1290x2796 Design-Raum | Ebenen des animierten Titels | `01_papier`, `06`/`07` Schrift, `09_tropfen` direkt; `titel_masken`, `titel_fluss`, `titel_welt`, `titel_schein`, `titel_lache` gebacken von `tools/dev/bake_title.py` aus `title/quelle/` (dort `.gdignore`); `title/inky/` = Inkys Spiel-Animationen in 384 px (`tools/dev/make_title_inky.py`) | benutzt: Titelbildschirm | gut |
| other/NotebookTrials.png | 500x500 | Weltkarte | Notizbuch-Cover "NOTEBOOK TRIALS" mit Level-Kritzeleien | benutzt: Weltkarte Welt 1 | gut |
| other/AncientScrolls.png | 500x500 | Weltkarte | Pergament-Cover "ANCIENT SCROLLS" | Reserve B: Weltkarte Wüsten-Welt (passt nicht zu W2 "Schreibtisch") | gut |
| other_elements/levelbutton.png | 500x500 | UI-Kachel | Pergament-Notiz mit Klammer und Häkchen | benutzt: Levelauswahl-Kachel | gut |

## achievements/ (9)

Achievements sind seit Phase 6 komplett deaktiviert (siehe REBUILD_LOG). Alles Reserve.

| Pfad | Maße | Typ | Inhalt | Verwendung | Zustand |
|---|---|---|---|---|---|
| achievements/AchievementBackground.png | 1280x720 | Hintergrund | Achievement-Screen-Hintergrund | verworfen (Feature deaktiviert) | gut |
| achievements/AchievementBackButton.png | 450x120 | UI-Element | Zurück-Button | verworfen (Feature deaktiviert) | gut |
| achievements/AchievementsBanner.png | 450x120 | UI-Element | Banner | verworfen (Feature deaktiviert) | gut |
| achievements/AchievementCase.png | 650x400 | UI-Element | Vitrine | verworfen (Feature deaktiviert) | gut |
| achievements/inkknightAchievementTest.png | 388x303 | Einzelsprite | Inky-Ritter-Icon | verworfen (Feature deaktiviert) | Test |
| achievements/inkknightAchievementTTest2.png | 406x337 | Einzelsprite | Variante | verworfen (Feature deaktiviert) | Test |
| achievements/inkknightAchievementTest3.png | 800x600 | Einzelsprite | Variante HQ | verworfen (Feature deaktiviert) | Test |
| achievements/inkknightAchievementTest4.png | 800x600 | Einzelsprite | Variante | verworfen (Feature deaktiviert) | Test |
| achievements/inkknightAchievementTest5.png | 800x600 | Einzelsprite | Variante | verworfen (Feature deaktiviert) | Test |

## Fehlt

Was Kiki noch zeichnen müsste (Elemente ohne brauchbares Asset — bleiben vorerst
gezeichnete Formen im Tusche-Stil bzw. Skript-Kompositionen):

- **Echter Autotile-Atlas (Kanten/Ecken) für Wände** — Behelf: per Skript aus
  TileSetLineKuraz3/TileSetLinie-Rändern + Untitled_Artwork-Schraffur kompositiert.
  Handgezeichnete Atlanten (pro Welt 16 Kacheln, 4-bit-Terrain) wären besser.
- **Weltkarte "Schreibtisch" (Welt 2)** — Behelf: levelbutton.png + Titeltext.
  NotebookTrials/AncientScrolls zeigen, wie es aussehen soll.
- **Pfütze in Tusche-Optik** — wasser-0005 ist 20px-Pixelart und beißt sich mit dem
  Tusche-Stil; Behelf: skaliert + getönt.
- **Sand-Kachel** — SandGrain.png ist 2x2 px, unbrauchbar (relevant erst für Lauf B).
- **Wind-Anzeige** — im B2-Katalog gelistet ("Asset prüfen"): es existiert keins.
- **Platzierungspunkt 'o'** — Behelf: circle_05 dezent getönt; ein gezeichneter
  Kreidekreis/Tintenring wäre schöner.
- **Bild 0 der Lande-Animation** (`land`, aus sprites/LAND.png) — in der Vorlage beschädigt: nur ein
  Fragment am oberen Rand des Bildes. Wird seit Runde 6, Phase 5a übersprungen
  (`InkySprite.SKIP_FRAMES`); die Landung beginnt mit Bild 1. Ein sauberes erstes Bild fehlt.
- **Restart-/Menü-Icons** — aktuell Font-Glyphen (↺, ≡); gezeichnete Tusche-Icons fehlen.

## Schritt 6 (Welt 2 und 3): was am Bild auffällt

Gesehen auf den Bildschirmfotos `docs/screenshots/room_w03_*.png`, nicht am
Gerät.

- **Kaffeefleck** ist ein kleiner brauner Klecks in einer sonst leeren Zelle
  und leicht zu übersehen. Er ist in Welt 3 das, worauf man zielt.
- **Presse** ist in der Bodenreihe nur ein kleines Zeichen. Dass sie stampft
  und im Takt offen ist, sollte man ohne Karte sehen können.
- **Offener Boden** (zwei Räume) ist einfach eine Lücke im Rand; es gibt kein
  Zeichen für „hier fällst du hinaus“.
- **Lichtkegel der Lampe** ist ein sehr blasses Gelb auf weißem Papier.
- **Abschlussmoment**: ein schlichtes Blatt mit Text. Eine Zeichnung pro Welt
  wäre der bessere Moment.
- **Kartensymbole** für die zwölf neuen Erklärkarten sind wie die alten mit
  ein paar Strichen gezeichnet.

## Runde 5: die Bilder der Geschichte (liefert Kiki; seit Lauf B 17)

**Stand Lauf C:** `welt3/01.png` bis `03.png` sind da (900 x 1560, aus dem Paket
`docs/auftraege/origami_tusche/lauf_c/Inkarus_Lauf_C/grafik/story_welt3/`,
Import verlustbehaftet 0,85 wie die Welt-Hintergründe). `intro`, `welt1`,
`welt2` und `finale` bleiben Platzhalter.

Format hochkant, Richtwert 1080 x 1500 px (das Bild steht über einer
Textzeile; die Szene skaliert es eingepasst). Solange eine Datei fehlt, zeigt
`StorySequence` ein leeres Blatt mit der Beschreibung als Notiz. Kein Bild
ist erfunden.

| Datei | Folge | Bild | Textzeile |
|---|---|---|---|
| `game/textures/story/intro/01.png` | intro | Leere Heftseite, ein Tintenklecks fällt | Am Anfang war ein Klecks. |
| `game/textures/story/intro/02.png` | intro | Der Klecks wird zu einem kleinen Ritter | Jemand machte einen Ritter daraus. |
| `game/textures/story/intro/03.png` | intro | Der Ritter vor der Risskante der fehlenden Seite | Seine Geschichte hatte kein Ende. |
| `game/textures/story/intro/04.png` | intro | Er schaut hinauf zu einem goldenen Leuchten | Aber weit oben war es hell. |
| `game/textures/story/welt1/01.png` | welt1 | Inky am Rand des Hefts, Blick hinunter auf den Tisch | Das Heft war zu Ende. Der Weg nicht. |
| `game/textures/story/welt1/02.png` | welt1 | Er klettert am Lesebändchen hinab | (keine) |
| `game/textures/story/welt1/03.png` | welt1 | Er landet auf einer Postkarte mit Wüste | Unten wartete Sand. |
| `game/textures/story/welt2/01.png` | welt2 | Ein dunkler Fleck in Helmform im Sand, Inky davor | Jemand war vor ihm hier. |
| `game/textures/story/welt2/02.png` | welt2 | Inky blickt auf, das Leuchten ist größer | Das Licht war näher gekommen. |
| `game/textures/story/welt2/03.png` | welt2 | Inky vor einem Wald aus gefalteten Kranichen (Lauf B) | Dahinter war alles gefaltet. |
| `game/textures/story/welt3/01.png` | welt3 | Ein Kranich hebt ab, Inky hält sich an ihm fest | Ein Kranich trug ihn hinauf. |
| `game/textures/story/welt3/02.png` | welt3 | Unter ihnen werden die Faltfiguren klein | (keine) |
| `game/textures/story/welt3/03.png` | welt3 | Inky landet am unteren Rand eines großen Tuschebilds, oben das goldene Leuchten | Vor ihm lag ein Bild, das niemand fertig gemalt hatte. |
| `game/textures/story/finale/01.png` | finale | Inky unter der Lampe, die über dem großen Tuschebild hängt, am Schirm ein goldener Fleck in Ritterform | Der Erste war ganz hineingegangen. |
| `game/textures/story/finale/02.png` | finale | Inky wirft ein Echo ins Licht | Inky gab nur ein Stück. |
| `game/textures/story/finale/03.png` | finale | Das Echo trocknet zu einer beschriebenen Seite | Es trocknete. Und blieb. |
| `game/textures/story/finale/04.png` | finale | Inky, blass, legt die Seite ins Heft | Ende. Diesmal von ihm selbst. |

## Runde 5: was gezeichnet ist und was noch Sprite ist

In der Engine gezeichnet (Tusche, pro Lauf ein Objekt): Leiter, Sand, Dornen,
Papier. In der Engine gezeichnet (pro Zelle): Presse, Kaffeefleck, Lampe mit
Lichtkegel, Zahnlücke, Waage, Pfütze, Tür und Falltür, Abgrund, Fetzen,
Echo-Sockel, Helm-Fleck des Ersten. Weiter als Sprite aus früheren Runden:
Radiergummi, Druckplatte, Ausgang, Block, Brocken, Riss, Zettel, Tintenfass,
Inky und seine Echos. Bilder aller Elemente in allen drei Welt-Stilen:
`docs/ELEMENT_SHEET.md`.

## Origami und Tuschebild, Lauf A, A1: Platzhalter für Welt 3 und 4

**Stand Lauf B, Teil 1: ersetzt.** Das Grafikpaket
(`docs/auftraege/origami_tusche/lauf_b/Inkarus_Welt3_Welt4_Grafik/`) ist eingebaut;
die Tabelle beschreibt den Stand von Lauf A. Maße und Entscheidungen:
`docs/DECISIONS.md`, „Lauf B, Teil 1“. `knoten_boss_4.png` und
`knoten_bonus_4.png` kamen mit Lauf C (siehe unten).

Alles hier ist im Code gezeichnet oder aus vorhandenen Bildern eingefärbt.
Keine neue Bilddatei. Kiki liefert die Grafiken später als Paket; die Spalte
„Ersetzt durch“ nennt, was das Paket dann bringen muss.

| Platzhalter | Zustände | Bilder im Paket | Wo im Code | Ersetzt durch |
|---|---|---|---|---|
| Weltkartenbild Welt 3 „Origami“: gefalteter Kranich (Mint, Flieder, Petrol) auf einem cremefarbenen Faltblatt mit Knicklinien | offen (farbig), gesperrt oder nicht gebaut (grau) | 1 | `world_map.gd`, `WorldPlaceholder._draw_crane` | `textures/map/welt_3.png` (900x900 wie Welt 1 und 2). Sobald die Datei da ist, nimmt die Karte sie von selbst; ihre gemessene Bildmitte gehört in `OverviewCanvas.PICTURE_CENTER`. |
| Weltkartenbild Welt 4 „Tuschebild“: Pinselkreis auf einer Hängerolle aus Reispapier, rotes Siegel | offen, gesperrt oder nicht gebaut (grau) | 1 | `world_map.gd`, `WorldPlaceholder._draw_brush_circle` | `textures/map/welt_4.png` |
| Hintergrund Welt 3 (Level und Levelkarte): Fläche in Mint, das Spielfeld als cremefarbenes Blatt | einer | 3 Ebenen (hinten, Mitte, vorn) | `themes/world_3.tres` (`background_modulate`, `field_sheet`) | `textures/worlds/w3_1_hinten.jpg`, `w3_2_mitte.png`, `w3_3_vorne.png` (gefaltete Berge, hängende Kraniche) |
| Wände Welt 3: fliederfarbene Papierblöcke mit harter, gerader Kante in Petrol | einer | 1 Kachel | `themes/world_3.tres` (Kachel `walls/w1_schraffur_voll.png`, eingefärbt über `wall_fill_modulate`) | `textures/walls/w3_faltpapier_voll.png` |
| Hintergrund Welt 4: Fläche in Reispapier-Weiß, das Spielfeld als helleres Blatt | einer | 3 Ebenen | `themes/world_4.tres` | `textures/worlds/w4_1_hinten.jpg`, `w4_2_mitte.png`, `w4_3_vorne.png` (Berge im Nebel, Bambus, Teich) |
| Wände Welt 4: fast schwarze Flächen mit breitem, unruhigem Tuscherand | einer | 1 Kachel | `themes/world_4.tres` (dieselbe Kachel, dunkel eingefärbt, `wall_line_width` 7, `wall_wobble` 2.6) | `textures/walls/w4_pinsel_voll.png` |
| Boss-Ebene Welt 3 und Welt 4 | keine (kein Platzhalter: `boss_layer` ist leer) | je 1 | `themes/world_3.tres`, `world_4.tres` | `textures/worlds/boss_w3_*.png`, `boss_w4_lampe.png` (die Lampe der geparkten Welt liegt in `levels/_parked/schreibtisch/theme/`) |
| Abschluss- und Bonusknoten der Levelkarte von Welt 4 | wie Welt 1 | je 1 | `world_map.gd`, `special_form` (nimmt das Bild von Welt 1) | `textures/map/knoten_boss_4.png`, `knoten_bonus_4.png` |

Raumwechsel: Welt 3 und 4 nutzen vorerst den Tintenwisch von Welt 1 (kein
eigenes Bild). Geparkt und nicht mehr im Spiel: die Bilder der Welt
„Schreibtisch“ (`levels/_parked/schreibtisch/theme/`).

## Origami und Tuschebild, Lauf A, A3: Platzhalter der neuen Mechaniken

**Stand Lauf B, Teil 1: ersetzt.** Das Grafikpaket
(`docs/auftraege/origami_tusche/lauf_b/Inkarus_Welt3_Welt4_Grafik/`) ist eingebaut;
die Tabelle beschreibt den Stand von Lauf A. Maße und Entscheidungen:
`docs/DECISIONS.md`, „Lauf B, Teil 1“. Bilder:
`docs/screenshots/lauf_b/`.

Alles hier zeichnet der Code (`game/scripts/puzzle/paper_art.gd`, Klasse
`PaperArt`), keine neue Bilddatei. **Eine Stelle je Mechanik:** Jede hat genau
eine Zeichenfunktion. Kommt Kikis Streifen (144 px je Bild wie alle Objekte,
Eintrag in `data/object_strips.json`), ersetzt er den Rumpf dieser einen
Funktion durch `ObjectArt.draw`; Zustand, Animation und Lage rechnen die
Zell-Klassen darunter und bleiben. Die Fläche, auf der man steht, muss im
Streifen dort liegen, wo sie der Platzhalter hat (Spalte „Standfläche“,
Pixel unter der Zelloberkante im 72er-Raster; Konstanten `SHIP_DROP`,
`KOI_DROP`, `FROG_DROP`), sonst schwebt oder versinkt Inky.

| Platzhalter (Zeichen) | Zustände | Streifen im Paket: Name, Bilder | Standfläche | Wo im Code |
|---|---|---|---|---|
| Faltboden (`U`, `W`) | weggefaltet: gestrichelter Umriss mit Gruppenzeichen; fest: volle Fläche in Gruppenfarbe mit heller Knicklinie und Plakette; dazwischen klappt die Fläche in 0,16 s aus dem Knick auf. Gruppe 1 blau mit Raute, Gruppe 2 gelb mit Ring (`GroupStyle`, wie Platte und Tür). `fold: inverse` zeigt dieselben zwei Bilder, nur ist „fest“ der Ruhezustand | `faltboden`, 6 Bilder (0 = weg, 5 = fest), neutral gezeichnet und über `GroupStyle.material` eingefärbt wie `tuer_auf` | 0 (bündig) | `PaperArt.fold`, `PaperArt.FoldCell` |
| Papierschiff (`b`) | eines; in der Fahrt hebt sich der Bug leicht | `schiff`, 4 Bilder (Schaukeln, Schleife) | 4 (der First der Mittelspitze) | `PaperArt.ship`, `PaperArt.ShipNode`; Fahrt: `LevelAnimator._ship_step` |
| Faltfrosch (`(`, `)`) | Ruhe; ducken und nachfedern, wenn er schleudert. Schaut in Wurfrichtung (Kopf mit Auge, zwei Winkel auf der Flanke) | `frosch`, 5 Bilder (Ruhe, geduckt, gestreckt, nachfedern, Ruhe), nach rechts gezeichnet, für `(` gespiegelt | 6 (flacher Rücken) | `PaperArt.frog`, `PaperArt.FrogCell.spring` |
| Schere (`L` in Welt 3) | offen: Klingen als Giebel, rote Schraffur mit Pfeilen nach innen und Zittern (der nächste Schnitt steht bevor, `takt_strikes_next`); zu: die Klingen stecken als Keil bis zum Boden in der Zelle | `schere`, 5 Bilder (offen, offen zitternd, halb, zu, zu) | 0 (auf der geschlossenen Schere steht man auf den Griffen) | `PaperArt.scissors`, `PaperArt.ScissorCell` |
| Tod in der Schere (Todesart `light`) | Inky knickt ein, ein heller Schnitt geht quer durch, Tinte spritzt nach beiden Seiten | keiner nötig (Tween und `spritzer_tod`); optional `tod_schere`, 6 Bilder | | `LevelAnimator._death` („light“), `_slash` |
| Fächer (Wind in Welt 3) | einer, wedelt leicht; steht am Raumrand auf der Seite, von der der Wind kommt | `faecher`, 4 Bilder (Schleife), nach rechts geöffnet, für Wind nach links gespiegelt | | `PaperArt.fan`, `PaperArt.Fan`, `RoomView._build_fan` |
| Pinselpunkt (`e`, `w`, `n`) | frei: offener Tuschering mit Punkt und Pfeil in Strichrichtung; besetzt (Echo steht darauf): blass. | `pinselpunkt`, 1 Bild (nach rechts, für `w`/`n` gedreht) | | `PaperArt.brush_point`, `PaperArt.BrushCell` |
| Strich, waagerecht | zieht sich von der Quelle her auf (0,045 s je Zelle), steht, verblasst in 0,15 s. Breiter schwarzer Pinselstrich, Oberkante bündig, das ferne Ende läuft trocken aus | `strich`, 3 Bilder (Ansatz, Mitte kachelbar, trockenes Ende); `strich_ziehen`, 6 Bilder (eine Zelle zieht sich auf) | 0 | `PaperArt.stroke_h`, `PaperArt.StrokeLayer` |
| Strich, senkrecht (Leiter) | wie oben; zwei Holme mit Sprossen | `strich_leiter`, 2 Bilder (Mitte kachelbar, Ende) | | `PaperArt.stroke_v`, `PaperArt.StrokeLayer` |
| Koi (`C`) | schwimmt nach rechts oder links (gespiegelt), dreht in 0,12 s um; ein Bogen aus dem Wasser, zwei Winkel auf dem Rücken zeigen die Schwimmrichtung, Tuscheflecken und ein blauer Fleck | `koi`, 6 Bilder (Schwimmen, Schleife), `koi_wende`, 4 Bilder; nach rechts gezeichnet | 5 (Scheitel des Rückens) | `PaperArt.koi`, `PaperArt.KoiNode`; `RoomView.koi_event` |
| Bambus (`Y`) | Spross; je gewachsenes Glied eine Zelle (wächst in 0,16 s nach), oberstes mit Schnittkante, Blätter an den Knoten; Ankündigung über der Spitze: gestrichelter Umriss des nächsten Glieds mit zwei pulsierenden Winkeln (`bamboo_grows_next`) | `bambus`, 4 Bilder (Spross, Glied, Spitze, Glied im Wachsen); `bambus_bald`, 2 Bilder (Ankündigung) | 0 | `PaperArt.bamboo`, `PaperArt.bamboo_next`, `PaperArt.BambooCell` |
| Siegel (`z` in Welt 4) | hängt oben und zittert, darunter die rote Schraffur der Presse; aufgesetzt | `siegel_ruhe`, 4 Bilder, und `siegel_schlag`, 7 Bilder (wie `presse_ruhe`/`presse_schlag`: Bild 4 ist der Aufschlag) | 0 | `PaperArt.seal`, `PaperArt.SealCell` |
| Papierlaterne (`l` in Welt 4) | eine; der Lichtkegel bleibt der Streifen `lichtkegel` | `laterne`, 4 Bilder (Schleife wie `lampe`), Boden der Laterne in Zeile 100 von 144 (`MechCell.BULB`) | | `PaperArt.lantern`, `MechCell` (`look == 4`) |
| Wurfvorschau über Frösche | Rahmen und Ring auf der Endzelle, die Wurflinie endet auf dem Frosch, der Bogen ist blass angedeutet | gezeichnet, bleibt | | `RoomView.Board.preview`, `fling_path` |
| Wurfvorschau am Pinselpunkt | die Zellen des Strichs als Fläche in der Vorschaufarbe; im nassen Raum blasser und gestrichelt | gezeichnet, bleibt | | `PaperArt.stroke_preview` |
| Symbole der zwölf neuen Erklärkarten | je eines | `textures/notes/<id>.png` (300x480 wie die anderen): `faltboden`, `schiff`, `schiff_stopp`, `frosch`, `frosch_wurf`, `schere`, `pinsel`, `pinsel_hoch`, `pinsel_weg`, `pinsel_nass`, `koi`, `bambus` | | `Notes.draw_symbol` |

Welche Einkleidung gilt, sagt das Welt-Thema (`WorldTheme.look`: 3 = Origami,
4 = Tuschebild, 0 = wie bisher). In Welt 1 und 2 bleiben Lichtfalle, Presse
und Lampe, wie sie waren. Seidenpapier (`p`) und frische Tusche (`wet: on`)
haben kein eigenes Bild: Sie zeigen den Streifen `duennes_papier` und das
nasse Echo; das Paket darf `seidenpapier` (3 Bilder wie `duennes_papier`)
bringen. Die Karten `papier`, `wind`, `nass`, `lampe`, `presse` behalten id,
Text und Zeichnung und tragen in Welt 3 und 4 nur einen anderen Titel
(`Notes.WORLD_TITLES`); eigene Zeichnungen je Welt (`papier_w3.png`,
`wind_w3.png`, `nass_w4.png`, `lampe_w4.png`, `presse_w4.png`) wären fünf
weitere Bilder.

Bilder aller Platzhalter in jedem Zustand: `tools/dev/a3_shot.gd` (nach
`build/a3/`), Auswahl in `docs/screenshots/lauf_a/`. Die zwei Elementräume
dazu: `test_elements_04` (Welt 3) und `test_elements_05` (Welt 4).

## Lauf C, Teil 3: Grafik aus dem Paket `lauf_c/Inkarus_Lauf_C/grafik/`

| Datei im Paket | Im Spiel | Maße | Hinweis |
|---|---|---|---|
| `knoten/knoten_boss_4.png` | `game/textures/map/knoten_boss_4.png` | 200 x 200 | Abschlussknoten Welt 4; `WorldMap.special_form` kennt jetzt vier Formen (`SPECIAL_FORMS`), Welt N nimmt `_N` |
| `knoten/knoten_bonus_4.png` | `game/textures/map/knoten_bonus_4.png` | 200 x 200 | Bonusknoten Welt 4 |
| `story_welt3/01.png` bis `03.png` | `game/textures/story/welt3/01.png` bis `03.png` | 900 x 1560 | Bildfolge `welt3`; `story.json` nannte die Pfade schon, kein Code |
| `welt4_objekte/bambus.png` | `game/textures/objects/bambus.png` | 432 x 144, 3 Bilder | Halm rund 30 von 72 px; `object_strips.json` unverändert |
| `welt4_objekte/bambus_waechst_gleich.png` | `game/textures/objects/bambus_waechst_gleich.png` | 288 x 144, 2 Bilder | wie oben |
| `welt4_erklaerkarten/bambus.png` | `game/textures/notes/bambus.png` | 480 x 300 | Karte „Bambus“: wächst, ein Deckel hält ihn klein |
| `welt4_erklaerkarten/bambus_schlaf.png` | `game/textures/notes/bambus_schlaf.png` | 480 x 300 | neue Karte „Schlafender Bambus“ (`notes.json`, id `bambus_schlaf`) |

Die `.import`-Dateien sind mit `godot --headless --path game --import` erzeugt und
haben die Einstellungen ihrer Nachbarn (Knoten: Mipmaps; Karten: verlustbehaftet
0,9 mit Mipmaps; Bildfolge: verlustbehaftet 0,85).

## Masterplan „Trauer“, T1.0: fünf Welten

Der Regen ist Welt 4, das Tuschebild Welt 5. Alles, was oben „Welt 4“
(Tuschebild) heißt, liegt seit T1.0 unter der 5 (die Abschnitte oben bleiben,
wie sie geschrieben wurden):

| Vorher | Jetzt |
|---|---|
| `themes/world_4.tres` | `themes/world_5.tres` (`look = 4` bleibt: Kennung der Einkleidung, keine Weltnummer) |
| `textures/worlds/w4_1_hinten.jpg`, `w4_2_mitte.png`, `w4_3_vorne.png` | `w5_1_hinten.jpg`, `w5_2_mitte.png`, `w5_3_vorne.png` |
| `textures/worlds/boss_w4_lampe.png` | `boss_w5_lampe.png` |
| `textures/walls/w4_tusche_voll.png` | `w5_tusche_voll.png` |
| `textures/map/welt_4.png`, `knoten_boss_4.png`, `knoten_bonus_4.png` | `welt_5.png`, `knoten_boss_5.png`, `knoten_bonus_5.png` |
| `textures/objects/spur_w4.png` (Streifen `spur_w4`) | `spur_w5.png` (Streifen `spur_w5`) |
| `audio/sfx/w4/`, `audio/musik/musik_w4.ogg` | `audio/sfx/w5/`, `audio/musik/musik_w5.ogg` |

Neu für Welt 4 „Regen“, aus dem Entwurf der Regie
(`docs/auftraege/trauer/grafik_welt4_entwurf/`, dort versehentlich `w5`/`welt_5`
benannt):

| Entwurf | Im Spiel | Maß | Einbau |
|---|---|---|---|
| `hintergrund/w5_1_hinten.jpg` | `game/textures/worlds/w4_1_hinten.jpg` | 1290 x 2796 | `themes/world_4.tres`, Ebene 1 |
| `hintergrund/w5_2_mitte.png` | `game/textures/worlds/w4_2_mitte.png` | 1290 x 2796 | Ebene 2 |
| `hintergrund/w5_3_vorne.png` | `game/textures/worlds/w4_3_vorne.png` | 1290 x 2796 | Ebene 3 |
| `karte/welt_5.png` | `game/textures/map/welt_4.png` | 900 x 900 | Weltkarte; gemessene Bildmitte (430, 449) in `OverviewCanvas.PICTURE_CENTER` |
| `wand/w5_regen_voll.png` | `game/textures/walls/w4_regen_voll.png` | 256 x 256 | Wandfüllung in `world_4.tres` |
| `wand/w5_regen_linien.png` | `game/textures/walls/w4_regen_linien.png` | 256 x 256 | liegt bereit, noch nirgends benutzt (das Bild ist leer und durchsichtig) |

Die `.import`-Dateien haben die Einstellungen der Nachbarn aus Welt 3. Nicht
eingebaut: die Objekt-Streifen in `objekte/` (Wolke, Regen, Weichpapier,
Löschblatt), sie kommen mit der Darstellung der Regeln. Welt 4 hat noch keine
Bilder für Abschluss- und Bonusknoten (`WorldMap.special_form` nimmt die von
Welt 1), keine Boss-Ebene, keine Musik und keine eigenen Welt-Klänge.
