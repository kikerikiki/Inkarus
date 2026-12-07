class_name Skins
extends RefCounted

## Inkys Skins. Daten: res://data/skins.json.
## Farb-Skins: Die schwarze Tinte wird per Shader (shaders/ink_tint.gdshader)
## eingefärbt — Inky und alle NASSE Tinte (Geschoss, wachsendes und
## zerfließendes Echo) tragen die gewählte Farbe. Das trockene Echo trägt
## einen hellen, gedeckten Ton davon (shaders/echo_tint.gdshader); bei Tusche
## bleibt es grau und ohne Material.
## Stil-Skins (eigenes `anim_dir`): fertig eingefärbte Strips für alles, auch
## Wurf, Einsaugen, Geschoss und Echo, OHNE Material. Nur die Effekte
## (Spritzer, Tropfspur) bleiben bei ihnen in Tintenschwarz.

const PATH := "res://data/skins.json"
const SHADER := "res://shaders/ink_tint.gdshader"
const ECHO_SHADER := "res://shaders/echo_tint.gdshader"
const DEFAULT_ANIM_DIR := "res://textures/player/anim"

static var _list: Array = []
static var _materials: Dictionary = {}
static var _echo_materials: Dictionary = {}

static func all() -> Array:
	if not _list.is_empty():
		return _list
	var f := FileAccess.open(PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if typeof(parsed) == TYPE_DICTIONARY:
		for entry: Variant in (parsed as Dictionary).get("skins", []):
			if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
				_list.append(entry)
	if _list.is_empty():
		_list.append({"id": "schwarz", "name": "Tusche", "color": "1a1714", "stars": 0})
	return _list

static func get_skin(id: String) -> Dictionary:
	for s: Dictionary in all():
		if s["id"] == id:
			return s
	return all()[0]

static func current() -> Dictionary:
	var s := get_skin(str(GameState.setting("skin")))
	return s if is_unlocked(s["id"]) else all()[0]

static func color_of(id: String) -> Color:
	return Color.html(str(get_skin(id)["color"]))

static func color() -> Color:
	return Color.html(str(current()["color"]))

static func anim_dir() -> String:
	return str(current().get("anim_dir", DEFAULT_ANIM_DIR))

## Frei über die Gesamtsterne, oder aus einem älteren Spielstand mitgebracht
## (GameState.owns_skin, T1.0: Die Schwellen sind mit der fünften Welt
## gestiegen, niemand verliert dabei einen Skin).
static func is_unlocked(id: String) -> bool:
	return GameState.total_stars() >= int(get_skin(id)["stars"]) or GameState.owns_skin(id)

## Wie viele Sterne noch fehlen (0 = frei).
static func stars_missing(id: String) -> int:
	if GameState.owns_skin(id):
		return 0
	return maxi(0, int(get_skin(id)["stars"]) - GameState.total_stars())

static func select(id: String) -> bool:
	if not is_unlocked(id):
		return false
	GameState.set_setting("skin", id)
	return true

## Stil-Skin mit eigenen, schon eingefärbten Strips?
static func is_style(id: String) -> bool:
	return get_skin(id).has("anim_dir")

## Blässe beim Tintenverbrauch: Helle Stile verschwinden sonst im Papier.
## Das volle Spiel (1.0 bis fast durchsichtig) rückt in den Bereich ab
## `fade_floor`; blasser bleibt blasser.
static func fade(alpha: float) -> float:
	return lerpf(float(current().get("fade_floor", 0.0)), 1.0, alpha)

## Wie die Strips des Skins gezeichnet werden: grobe Pixel ungefiltert.
static func body_filter(id: String) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST \
		if str(get_skin(id).get("filter", "")) == "nearest" \
		else CanvasItem.TEXTURE_FILTER_PARENT_NODE

## Material von Inky selbst auf den eigenen Strips des Skins (Stil: keines).
static func body_material(id: String) -> ShaderMaterial:
	return null if is_style(id) else material_for(id)

## Material, das eine schwarze Tintengrafik in der Farbe `id` zeichnet; bei
## Stil-Skins immer Tintenschwarz.
static func material_for(id: String) -> ShaderMaterial:
	if is_style(id):
		id = str(all()[0]["id"])
	if _materials.has(id):
		return _materials[id]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("ink", color_of(id))
	_materials[id] = m
	return m

## Ton des trockenen Echos: die Skin-Farbe, aufgehellt und halb mit Weiß
## gemischt. Tusche: Weiß, also das Grau der Bilder.
static func dry_color(id: String) -> Color:
	if id == str(all()[0]["id"]) or is_style(id):
		return Color.WHITE
	return color_of(id).lightened(0.15).lerp(Color.WHITE, 0.5)

## Material eines Echo-Bilds, das zu `wetness` (0..1) nass ist. Eines je Skin
## und Stufe, fest; Stil-Skins und das trockene Echo in Tusche haben keines.
static func echo_material(id: String, wetness: float) -> ShaderMaterial:
	if is_style(id):
		return null
	if wetness >= 1.0:
		return material_for(id)
	var tone := dry_color(id)
	if wetness <= 0.0 and tone == Color.WHITE:
		return null
	var key := "%s:%.2f" % [id, wetness]
	if not _echo_materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(ECHO_SHADER)
		m.set_shader_parameter("ink", color_of(id))
		m.set_shader_parameter("dry", tone)
		m.set_shader_parameter("wetness", wetness)
		_echo_materials[key] = m
	return _echo_materials[key]

## Material der Effekt-Streifen: Inkys Tinte.
static func ink_material() -> ShaderMaterial:
	return material()

static func material() -> ShaderMaterial:
	return material_for(str(current()["id"]))
