extends SkinFx

## Gemeinsame Grundlage der Papier-Skins (Origami, Brief; Lauf S1, Strang 3).
## Kein eigener Skin: Die Datei ist keine `<id>_fx.gd` und wird nur geerbt.
##
## Der Shader teilt Inkys Pixel in schwarz / dunkel / hell. Das Auge ist hell wie die
## Lichter (Braue, Schulterglanz); nur das Auge soll dunkel werden. Darum bekommt der
## Körper je Bild die Lage des Auges (data/inky_eye.json) als Uniform `eye`
## (x, y, Radius im 96er-Bild). Der Effekt braucht dafür ein eigenes Material
## (`own_material`); wird es von außen getauscht (Welt 5: weicher Rand), baut er es
## aus dem neuen wieder auf.

const EYE_FILE := "res://data/inky_eye.json"
static var _eyes: Dictionary = {}

var _mat: ShaderMaterial
var _dirty := true

func _setup() -> void:
	behind = true
	animates = false
	if _eyes.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EYE_FILE))
		if parsed is Dictionary:
			_eyes = parsed
	_take_material()

func _take_material() -> void:
	if spr.material == _mat and _mat != null:
		return
	if spr.material is ShaderMaterial:
		_mat = (spr.material as ShaderMaterial).duplicate() as ShaderMaterial
		_mat.set_shader_parameter("reduced", 1.0 if is_reduced() else 0.0)
		spr.material = _mat
		_dirty = true

func _on_frame(_anim_name: StringName, _src_frame: int) -> void:
	_dirty = true

func _on_reduced(r: bool) -> void:
	if _mat != null:
		_mat.set_shader_parameter("reduced", 1.0 if r else 0.0)

func _process(delta: float) -> void:
	super(delta)
	if spr == null:
		return
	_take_material()
	if _dirty and _mat != null:
		_dirty = false
		_apply(String(spr.animation), source_frame())

## Setzt die Uniforms des aktuellen Bildes (Unterklassen rufen super auf).
func _apply(anim_name: String, frame: int) -> void:
	_mat.set_shader_parameter("eye", eye_of(anim_name, frame))

## Auge im 96er-Bild (x, y, Radius); ohne Messung weit außerhalb des Bildes.
func eye_of(anim_name: String, frame: int) -> Vector3:
	var arr: Array = _eyes.get(anim_name, [])
	if frame < 0 or frame >= arr.size() or arr[frame] == null:
		return Vector3(-100.0, -100.0, 0.0)
	var e: Array = arr[frame]
	return Vector3(float(e[0]), float(e[1]), float(e[2]))
