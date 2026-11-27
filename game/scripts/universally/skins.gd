class_name Skins
extends RefCounted

## Inkys Skins. Vorerst Farbvarianten: Die schwarze Tinte wird per Shader
## (shaders/ink_tint.gdshader) eingefärbt — Player, Echos, Wurfbogen und
## Saugstrom tragen die gewählte Farbe mit. Daten: res://data/skins.json.
## Ein Skin kann später ein eigenes `anim_dir` (andere Form) mitbringen;
## alle Stellen im Spiel fragen nur diese Klasse.

const PATH := "res://data/skins.json"
const SHADER := "res://shaders/ink_tint.gdshader"
const DEFAULT_ANIM_DIR := "res://textures/player/anim"
## So stark hellt ein nasses Echo auf (zusätzlich zu Tropfen-Form und Blau).
const WET_WASH := 0.45

static var _list: Array = []
static var _materials: Dictionary = {}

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

static func is_unlocked(id: String) -> bool:
	return GameState.total_stars() >= int(get_skin(id)["stars"])

## Wie viele Sterne noch fehlen (0 = frei).
static func stars_missing(id: String) -> int:
	return maxi(0, int(get_skin(id)["stars"]) - GameState.total_stars())

static func select(id: String) -> bool:
	if not is_unlocked(id):
		return false
	GameState.set_setting("skin", id)
	return true

## Material, das eine schwarze Tintengrafik in der Farbe `id` zeichnet.
## `wet` = aufgehellte Variante für nasse Echos.
static func material_for(id: String, wet: bool = false) -> ShaderMaterial:
	var key := "%s|%s" % [id, wet]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("ink", color_of(id))
	m.set_shader_parameter("wash", WET_WASH if wet else 0.0)
	_materials[key] = m
	return m

static func material(wet: bool = false) -> ShaderMaterial:
	return material_for(str(current()["id"]), wet)
