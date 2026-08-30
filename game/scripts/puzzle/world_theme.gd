class_name WorldTheme
extends Resource

## Optik einer Welt — Hintergrund, Wandstil und Element-Sprites.
## Nur Darstellung: Nichts hier darf Zellgröße, Kollision oder Regeln
## beeinflussen. Das Grid bleibt die Wahrheit (PuzzleGrid/PuzzleRules).
##
## Die Wände zeichnet WallPainter prozedural aus dem Wandstil-Parametersatz —
## eine neue Welt ist eine neue .tres, kein neuer Code (Runde 3, Lauf C).

@export var background: Texture2D
@export var background_modulate: Color = Color.WHITE
## Optionales Papierblatt hinter dem Spielfeld (z. B. Schreibtisch: das Puzzle
## liegt als Blatt auf dem Tisch). Null = Hintergrund ist selbst das Papier.
@export var field_paper: Texture2D
@export var field_paper_modulate: Color = Color.WHITE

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

@export_group("Elemente")
@export var deadly: Texture2D          ## tödliche Zelle (x)
@export var deadly_modulate: Color = Color.WHITE
@export var door_closed: Texture2D     ## Tür zu (D/F)
@export var door_open: Texture2D       ## Tür offen
@export var plate_idle: Texture2D      ## Druckplatte unbelegt (P/Q)
@export var plate_pressed: Texture2D   ## Druckplatte gedrückt
@export var exit_open: Texture2D       ## Ausgang (E)
@export var puddle: Texture2D          ## Pfütze (~), ungefüllt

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
