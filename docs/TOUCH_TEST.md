# Touch und Seitenverhältnisse — 05.09.2026

## Befund

Keine Verschiebung der getesteten Control-Trefferflächen durch `expand`.
Die bisherige Einstellung `pointing/emulate_mouse_from_touch=false` verhindert
die Übersetzung von Fingertipps für normale Button-Controls. Mausbedienung am
Desktop verdeckte den Fehler. Die explizite Deaktivierung wurde entfernt;
Godots Standard `true` gilt jetzt. `canvas_items` und `expand` bleiben erhalten.

Reproduktion mit Godot 4.6.1, gerendertem Vulkan-Fenster und identischen
Fensterpixel-Koordinaten für Maus und Touch:

| Format (Portrait) | Fenster | Logischer Viewport | Spielen-Mitte (Fensterpixel) | Vorher Maus / Touch | Nachher |
|---|---|---|---|---|---|
| 16:9 | 360×640 | 720×1280 | 180,472 | funktioniert / scheitert | beide funktionieren |
| 20:9 | 360×800 | 720×1600 | 180,632 | funktioniert / scheitert | beide funktionieren |
| 21:9 | 360×840 | 720×1680 | 180,672 | funktioniert / scheitert | beide funktionieren |

## Regressionstest

`godot --path game --script res://../tools/dev/touch_aspect_test.gd`

Mit `-- --baseline` wird die alte Einstellung zur Laufzeit wiederhergestellt;
der Test muss dann fehlschlagen (Touch in allen drei Formaten).

Der Test verändert die tatsächliche Fenstergröße, kontrolliert die resultierende
Viewportgröße und speist ScreenTouch-Press/Release über `Input.parse_input_event`
in Fensterpixeln ein. Die Position stammt aus der vollständigen Rendertransformation
des Controls. Es gibt keine direkten Handleraufrufe und keine künstlich ausgelösten
Button-Signale. Geprüft werden Signalanzahl (genau einmal) und tatsächlicher
Szenenwechsel bzw. Spielzustand. Zusätzlich gibt es Mausereignisse als Kontrolle.

Abgedeckt: Spielen, gescrollte letzte Weltkarte, erste Weltkarte, Levelkachel,
Spielfeldziel, Sieg/Nochmal, Neustart am unteren Rand, Menü am oberen Rand,
Zurück-Navigation und Einstellungen. Screenshots: `build/touch_640.png`,
`build/touch_800.png`, `build/touch_840.png`.

Der bisherige `flow_test.gd` bleibt für Animationsabbruch zuständig; bei
Eingabe-/Layoutänderungen sind **beide** Runner auszuführen. Headless allein
ist keine visuelle oder gerätespezifische Abnahme.

## Samsung-Stichprobe

ADB meldet SM-G998B, physisch 1440×3200 (20:9), Dichte 450 mit Override 600.
Die Geräteauflösung und Dichte wurden nicht verändert.
`build/inkarus-touch-fix.apk` wurde installiert und gestartet. Ein per ADB
eingespeister Fingertipp auf den sichtbaren Spielen-Button öffnet die Weltauswahl;
Screenshots liegen in `build/samsung-title.png` und `build/samsung-worlds.png`.

Bereits installiert war `com.kiki.inkarus`; der Projekt-Preset erzeugt
`dev.kiki.inkarus`. Der neue Build liegt deshalb parallel zur alten App,
deren Daten nicht überschrieben wurden. Die weitere Gerätebedienung war
nicht exklusiv; die systematische Navigation wurde im Testfenster geprüft.

Separater Layoutbefund: Der Spielfeld-Hintergrund ist noch auf 720×1280 fest
dimensioniert und füllt bei längeren Displays die untere Zusatzfläche nicht.
Das betrifft die Darstellung, nicht den nachgewiesenen Touch-Ausfall.
