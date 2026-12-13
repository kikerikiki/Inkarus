extends "res://scripts/ui/skins/papier_fx.gd"

## Skin Brief (Lauf S1, Strang 3): Briefmarke mit Stempel und Siegel (brief_marke) auf
## der Brust. Sie wird im Shader auf den Körper gezeichnet, nicht als Kind-Sprite:
## So kann sie den Umriss nicht überragen und läuft mit Blässe und Ausblenden mit.
## Dieser Effekt liefert nur je Bild den Anker (data/inky_brust.json, gemessen mit
## tools/dev/make_inky_brust.py): x, y im 96er-Bild und Drehung der Körperachse.
## Spiegelung: Die Marke spiegelt mit dem Körper (sie klebt an ihm; Shader rechnet in
## Texturkoordinaten, ein Aufkleber auf einer gespiegelten Figur ist selbst gespiegelt).
## Die Marke hat keine Schrift, die verkehrt herum läge.

const BRUST_FILE := "res://data/inky_brust.json"
static var _brust: Dictionary = {}

func _setup() -> void:
	super()
	if _brust.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BRUST_FILE))
		if parsed is Dictionary:
			_brust = parsed

func _apply(anim_name: String, frame: int) -> void:
	super(anim_name, frame)
	var arr: Array = _brust.get(anim_name, [])
	var v := Vector4(0.0, 0.0, 0.0, 0.0)
	if frame >= 0 and frame < arr.size() and arr[frame] != null:
		var a: Array = arr[frame]
		v = Vector4(float(a[0]), float(a[1]), float(a[2]), 1.0)
	_mat.set_shader_parameter("marke_pos", v)
