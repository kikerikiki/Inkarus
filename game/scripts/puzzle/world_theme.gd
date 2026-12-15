class_name WorldTheme
extends Resource

## Optik einer Welt — Hintergrund und Wandstil (die Objekte
## sind in allen Welten dieselben, siehe ObjectArt).
## Nur Darstellung: Nichts hier darf Zellgröße, Kollision oder Regeln
## beeinflussen. Das Grid bleibt die Wahrheit (PuzzleGrid/PuzzleRules).
##
## Die Wände zeichnet WallPainter prozedural aus dem Wandstil-Parametersatz —
## eine neue Welt ist eine neue .tres, kein neuer Code (Runde 3, Lauf C).

@export var background: Texture2D
@export var background_modulate: Color = Color.WHITE
## Ebene 1 hängt an der Oberkante, statt mittig zu sitzen: Was dort gemalt ist
## (das Leuchten der Lampe in Welt 5), bleibt auf jedem Schirm im Bild.
@export var background_top: bool = false
## Lauf W1 (Welt 1): Hintergrund hinter jedem Raum, ein einziges Bild. Wenn gesetzt,
## deckt es den Schirm (cover, mittig, nie verzerrt) ohne Parallaxe, und die
## Ebenen 1 bis 3 und die Boss-Ebene des Themas gibt es im Raum nicht.
@export var room_background: Texture2D
## Lauf N1 (Teil 5): eigener Grund für alle Räume des Abschluss-Levels (BOSS_NUMBER) dieser
## Welt, gleiche Einpassung wie `room_background`. Leer = kein eigener Grund.
@export var room_background_boss: Texture2D
## Lauf W1: Untergrund der Levelkarte, senkrecht nahtlos kachelbar, auf Schirmbreite
## skaliert und mit der Karte gescrollt (statt Weltbild und Mittelebene).
@export var map_ground: Texture2D
## Lauf W1: Heftseiten unter den Level-Klecksen der Levelkarte (MapPages).
@export var map_pages: bool = false
## Ebenen 2 und 3 über dem Hintergrund (Parallaxe, siehe LevelBackdrop).
@export var layer_middle: Texture2D
@export var layer_front: Texture2D
## Ebene 3 ist ein fester Rahmen (Schriftrolle) und bewegt sich nie.
@export var front_still: bool = false
## Raumwechsel als Schriftrolle (ScrollWipe) statt Tintenwisch.
@export var scroll_wipe: bool = false
## Raumwechsel als Entfalten (FoldWipe, Welt 3): das Blatt klappt zerknittert
## auf und wieder zusammen.
@export var fold_wipe: bool = false
## Raumwechsel als Regenvorhang von oben (RainWipe, Welt 4) statt Tintenwisch.
@export var rain_wipe: bool = false
## Welt 4 (Lauf T2, 5.3): das Dunkel am Bildrand, als Ebene über allen
## Hintergrund-Ebenen und hinter dem Spielfeld. Deckkraft nach der Nummer des
## Levels (LevelBackdrop.dark_alpha).
@export var dark_frame: Texture2D
## Zusatzebene des Abschlusslevels. Pfad statt Textur: Geladen wird sie nur dort.
@export_file("*.png") var boss_layer: String = ""
## So weit hängt sie tiefer (das Auge schaut unter der Kopfzeile hervor).
@export var boss_drop: float = 0.0
@export var boss_breathes: bool = false
## Papierblatt hinter dem Spielfeld (Deckung 0 = keins, der Hintergrund ist
## selbst das Papier).
@export var field_sheet: Color = Color(1, 1, 1, 0)
## Die Levelkarte liegt als Blatt auf dem (dunklen) Hintergrund.
@export var map_sheet: bool = false
## Einkleidung der Mechaniken (Lauf A, A3): 3 = Origami (die Lichtfalle ist
## die Schere, am Raumrand steht bei Wind der Fächer), 4 = Tuschebild (die
## Presse ist das Siegel, die Lampe die Papierlaterne), 0 = wie bisher.
## Eine Kennung der Einkleidung, keine Weltnummer: Das Tuschebild ist seit
## T1.0 Welt 5 und behält `look = 4`.
@export var look: int = 0
## Welt 2 als Wut (Lauf T3, B3): härterer Wurf, Wackeln, Zerplatzen, Neustart
## als Brand. Reine Darstellung. Ein Raum mit `look: 1` zeichnet mit dem Thema
## von Welt 1 und hat das deshalb nicht.
@export var wut: bool = false
## Welt 5 „Pinsel“ (Lauf T5, Teil 4): Wandfüllung wird mit der Levelnummer heller,
## der Wurf ist etwas langsamer, die Landung weich, Tod und Neustart sind
## `tod_tusche`, der Tropfen ist die Träne. Reine Darstellung. Ein Raum mit
## `skin: n` zeichnet mit dem Thema von Welt n und hat das nur, wenn dieses es hat.
@export var pinsel: bool = false

@export_group("Wandstil")
@export var wall_ink: Color = Color(0.10, 0.09, 0.08)
@export var wall_line_width: float = 3.5
## Amplitude der Wackellinie in px; 0 = harte gerade Kante.
@export var wall_wobble: float = 1.5
## Doppellinie mit Lücken (zweite, dünnere Linie leicht nach innen versetzt).
@export var wall_line_double: bool = false
## Nieten-Punkte an Richtungswechseln des Umrisses.
@export var wall_corner_rivets: bool = false
## 0=Schraffur 45°, 1=Wellenlinien, 2=Punktraster, 3=Diagonalstreifen,
## 4=Korn, 5=keine. Deckung bleibt unter ~25 %, die Kante trägt.
@export_enum("hatch", "waves", "dots", "stripes", "grain", "none")
var wall_fill_pattern: int = 0
@export var wall_fill_color: Color = Color(0.10, 0.09, 0.08, 0.45)
@export var wall_fill_spacing: float = 14.0
## Gekachelte Füllung, ersetzt das gezeichnete Muster.
@export var wall_fill_texture: Texture2D
@export var wall_fill_modulate: Color = Color.WHITE
## Muster ohne nahtlosen Rand (w5_tusche_voll): an jeder Kante gespiegelt legen.
@export var wall_fill_mirror: bool = false

const _THEME_DIR := "res://themes"

## Theme für eine Level-ID ("w2_07" -> Welt 2). Unbekannte IDs (Testlevel)
## fallen auf Welt 1 zurück, fehlende Themes ebenso.
static func for_level(level_id: String) -> WorldTheme:
	var world := 1
	if level_id.begins_with("w") and level_id.contains("_"):
		world = maxi(1, int(level_id.substr(1, level_id.find("_") - 1)))
	var path := "%s/world_%d.tres" % [_THEME_DIR, world]
	if not ResourceLoader.exists(path):
		path = _THEME_DIR + "/world_1.tres"
	return load(path) as WorldTheme
