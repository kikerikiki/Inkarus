class_name WorldTheme
extends Resource

## Optik einer Welt — Hintergrund, Wand-Atlas und Element-Sprites.
## Nur Darstellung: Nichts hier darf Zellgröße, Kollision oder Regeln
## beeinflussen. Das Grid bleibt die Wahrheit (PuzzleGrid/PuzzleRules).
##
## wall_atlas: 4x4-Atlas, Kachel 128x128. Kachelindex = Verbindungs-Bitmaske
## N=1, O=2, S=4, W=8 -> Atlas-Koordinate (index % 4, index / 4).
## Erzeugt von tools/dev/make_tiles.py aus vorhandener Grafik.

@export var background: Texture2D
@export var background_modulate: Color = Color.WHITE
## Optionales Papierblatt hinter dem Spielfeld (z. B. Welt 2: das Puzzle liegt
## als Blatt auf dem Schreibtisch). Null = Hintergrund ist selbst das Papier.
@export var field_paper: Texture2D
@export var wall_atlas: Texture2D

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
