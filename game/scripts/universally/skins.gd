class_name Skins
extends RefCounted

## Inkys Skins (Lauf S1). Daten: res://data/skins.json.
##
## Der Standard-Inky `schwarz` wird wie bisher über shaders/ink_tint.gdshader
## in der Skin-Farbe gezeichnet. Jeder andere Skin ist ein Shader auf Inkys
## Sprite (shaders/skins/<id>.gdshader, Gemeinsames in skin_base.gdshaderinc),
## der die drei Töne des Sprites (schwarz, dunkel, hell) neu setzt, dazu
## optional eine Effektklasse (scripts/ui/skins/<id>_fx.gd, Basis SkinFx).
## Alle Skins benutzen dieselben Strips (textures/player/anim); es gibt keine
## fertigen Bilder je Skin mehr. Ausnahme (Lauf N6): Neun Leben (`katze`) hat eigene Bilder
## (textures/player/skins/katze, `strips_dir`) statt eines Shaders.
##
## `color` (Skins.color) ist die Farbe für „schwarz“: Echos (nass wie trocken),
## Spritzer, Tropfen und alle Tinten-Effekte tragen sie. Das Rätsel muss in
## jeder Welt lesbar bleiben; helle Skins tragen deshalb ihre dunkelste
## passende Farbe darin (siehe data/skins.json).
##
## Freischaltung (`GameState.skin_free`): Gesamtsterne (`stars`) oder eine
## Bildfolge (`bildfolge`, der Frosch mit „welt3“ wie InkyTraits.has_tear).

const PATH := "res://data/skins.json"
const INK_SHADER := "res://shaders/ink_tint.gdshader"
const ECHO_SHADER := "res://shaders/echo_tint.gdshader"
const SKIN_SHADER := "res://shaders/skins/%s.gdshader"
const DEFAULT_ANIM_DIR := "res://textures/player/anim"
## Der Standard-Inky.
const DEFAULT_ID := "schwarz"

## Nur für Werkzeuge und Tests: Alle Skins gelten als frei (Bilder je Skin,
## ohne einen Spielstand zu bauen). Im Spiel nie gesetzt.
static var all_free := false

static var _list: Array = []
static var _materials: Dictionary = {}
static var _echo_materials: Dictionary = {}
static var _body: Dictionary = {}
static var _wired := false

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
		_list.append({"id": DEFAULT_ID, "name": "Inky", "color": "1a1714", "stars": 0})
	return _list

static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for s: Dictionary in all():
		out.append(str(s["id"]))
	return out

## Der Name eines Skins in der gewählten Sprache (Schlüssel SKIN_<ID>); `get_skin(id)["name"]`
## bleibt der deutsche Name aus der Datei.
static func display_name(id: String) -> String:
	return Lang.t_or("SKIN_" + id.to_upper(), str(get_skin(id).get("name", id)))

static func get_skin(id: String) -> Dictionary:
	for s: Dictionary in all():
		if s["id"] == id:
			return s
	return all()[0]

static func current() -> Dictionary:
	var s := get_skin(str(GameState.setting("skin")))
	return s if is_unlocked(s["id"]) else all()[0]

static func current_id() -> String:
	return str(current()["id"])

static func color_of(id: String) -> Color:
	return Color.html(str(get_skin(id)["color"]))

## Die Farbe für „schwarz“ des gewählten Skins.
static func color() -> Color:
	return Color.html(str(current()["color"]))

# ---------------------------------------------------------------- Freischaltung

static func is_unlocked(id: String) -> bool:
	return all_free or GameState.skin_free(id)

## Sterne, die der Skin verlangt; -1 = keine Sternschwelle (Bildfolge).
static func stars_needed(id: String) -> int:
	var s := get_skin(id)
	return -1 if s.has("bildfolge") or s.has("tropfen_welt") else int(s.get("stars", 0))

## Wie viele Sterne noch fehlen (0 = frei oder keine Sternschwelle).
static func stars_missing(id: String) -> int:
	if is_unlocked(id) or stars_needed(id) < 0:
		return 0
	return maxi(0, stars_needed(id) - GameState.total_stars())

## Was zum Freischalten fehlt, für die Anzeige: „Noch 15 Sterne“,
## „Ende von Welt 3“; leer, wenn der Skin frei ist.
static func missing_text(id: String) -> String:
	if is_unlocked(id):
		return ""
	var s := get_skin(id)
	if s.has("tropfen_welt"):
		return Lang.t("SKIN_AT_DROP") % int(s["tropfen_welt"])
	if s.has("bildfolge"):
		return Lang.t("SKIN_AT_WORLD_END") % GameState.sequence_world(str(s["bildfolge"]))
	return Lang.n("SKIN_MORE_STARS", stars_missing(id))

## Die Bedingung als Text auf der Karte: „110 Sterne“, „Ende von Welt 3“.
static func condition_text(id: String) -> String:
	var s := get_skin(id)
	if s.has("tropfen_welt"):
		return Lang.t("SKIN_AT_DROP") % int(s["tropfen_welt"])
	if s.has("bildfolge"):
		return Lang.t("SKIN_AT_WORLD_END") % GameState.sequence_world(str(s["bildfolge"]))
	return Lang.n("STARS_COUNT", int(s.get("stars", 0)))

## Lauf N6: Wird der Skin beim Freischalten von selbst angelegt? (Neun Leben nicht: Man wählt ihn selbst.)
static func wear_on_unlock(id: String) -> bool:
	return bool(get_skin(id).get("anlegen", true))

static func select(id: String) -> bool:
	if not is_unlocked(id):
		return false
	GameState.set_setting("skin", id)
	return true

## Skins, die frei sind, deren Freischaltung aber noch nicht gezeigt wurde
## (Siegbildschirm danach). Gezeigt = `GameState.mark_skin_shown`.
static func newly_unlocked() -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in all():
		var id := str(s["id"])
		if id != DEFAULT_ID and is_unlocked(id) and not GameState.skin_shown(id):
			out.append(id)
	return out

# ---------------------------------------------------------------- Aussehen

## Lauf N6: Ordner mit eigenen Streifen des Skins (Neun Leben, make_katze_anim.py), "" = die Streifen
## von Inky (DEFAULT_ANIM_DIR) mit dem Shader des Skins. Gelesen wird er nur, wenn der Skin gebaut wird.
static func strips_dir(id: String) -> String:
	return str(get_skin(id).get("streifen", ""))

## Lauf N12 (A5): Maßstab des Skins gegen Inky (`hoehe` in skins.json, Standard 1). Der Alte Gefährte hat keine
## Kapuze und ist darum kleiner geraten; mit dem Faktor passen Höhe und Standlinie (die Füße bleiben auf dem
## Ursprung des Sprites) zu den anderen Skins. Gilt im Level und in den Menüs.
static func height_k(id: String) -> float:
	return float(get_skin(id).get("hoehe", 1.0))

static func has_own_strips(id: String) -> bool:
	return strips_dir(id) != ""

## Lauf N14 (B2): Ein „farbiger“ Skin (Gefaltete Hoffnung) hat fertig gefärbte Bilder: Inky und seine Echos
## tragen kein Material (kein Farbtausch, kein weicher Rand), nur die Tinten-Effekte nehmen `color`.
static func is_plain(id: String) -> bool:
	return bool(get_skin(id).get("farbig", false))

## Lauf N14 (B2): Faltet der Skin beim Gehen und Werfen (Falt-Knick, Zusammenklappen, Echo entfaltet sich)?
static func folds(id: String) -> bool:
	return bool(get_skin(id).get("falten", false))

static func uses_shader(id: String) -> bool:
	return id != DEFAULT_ID and ResourceLoader.exists(SKIN_SHADER % id)

## Material von Inky selbst auf den Strips (alle Animationen, auch Wurf,
## Saugen, Geschoss). `soft`: weicher Rand (Welt 5). Je Skin und Ausführung ein festes Material,
## von allen Sprites geteilt: Was pro Sprite abweicht, setzt SkinFx
## (`own_material`).
static func body_material(id: String, soft := false) -> ShaderMaterial:
	if is_plain(id):
		return null
	if not uses_shader(id):
		return soft_ink_material(id) if soft else material_for(id)
	var key := "%s|%d" % [id, int(soft)]
	if not _body.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SKIN_SHADER % id)
		if soft:
			m.set_shader_parameter("soft", 1.5)
		_bind_textures(m, id)
		_wire(m)
		_body[key] = m
	return _body[key]

## Skin-Material mit Papierrand (Titelbild, großer Inky): eine eigene Kopie.
static func rim_material(id: String, rim_color: Color, rim_width_px: float) -> ShaderMaterial:
	if body_material(id) == null:
		return null
	var m := body_material(id).duplicate() as ShaderMaterial
	m.set_shader_parameter("rim", rim_color)
	m.set_shader_parameter("rim_px", rim_width_px)
	return m

## Weicher Rand des Standard-Inky (Welt 5): shaders/inky_soft.gdshader.
static func soft_ink_material(id: String) -> ShaderMaterial:
	var key := "soft_ink|" + id
	if not _body.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/inky_soft.gdshader")
		m.set_shader_parameter("ink", color_of(id))
		m.set_shader_parameter("tint", 1.0)
		m.set_shader_parameter("soft", 1.5)
		_body[key] = m
	return _body[key]

## Jede `sampler2D`-Uniform des Skin-Shaders wird mit der Datei gleichen Namens
## belegt: textures/player/skins/<id>/<name>.png, sonst .../gemeinsam/<name>.png.
## So füllt ein Strang nur seinen Shader und seine Texturen.
static func _bind_textures(m: ShaderMaterial, id: String) -> void:
	for u: Dictionary in m.shader.get_shader_uniform_list():
		if int(u["type"]) != TYPE_OBJECT:
			continue
		var uname := str(u["name"])
		for dir: String in [id, "gemeinsam"]:
			var path := "res://textures/player/skins/%s/%s.png" % [dir, uname]
			if ResourceLoader.exists(path):
				m.set_shader_parameter(uname, load(path))
				break

## „Bewegung reduzieren“ als Uniform `reduced` in jedem Skin-Material, und es
## folgt den Einstellungen.
static func _wire(m: ShaderMaterial) -> void:
	m.set_shader_parameter("reduced", 1.0 if ObjectArt.reduced() else 0.0)
	if not _wired:
		_wired = true
		GameState.changed.connect(_on_settings)

static func _on_settings() -> void:
	var r := 1.0 if ObjectArt.reduced() else 0.0
	for key: String in _body:
		(_body[key] as ShaderMaterial).set_shader_parameter("reduced", r)

## Material, das eine schwarze Tintengrafik in der Farbe `id` zeichnet
## (Effekt-Streifen, Spritzer, Tropfen, Geschoss-Rest).
static func material_for(id: String) -> ShaderMaterial:
	if _materials.has(id):
		return _materials[id]
	var m := ShaderMaterial.new()
	m.shader = load(INK_SHADER)
	m.set_shader_parameter("ink", color_of(id))
	_materials[id] = m
	return m

## Ton des trockenen Echos: die Skin-Farbe, aufgehellt und halb mit Weiß
## gemischt. Der Standard-Inky: Weiß, also das Grau der Bilder.
static func dry_color(id: String) -> Color:
	if id == DEFAULT_ID:
		return Color.WHITE
	return color_of(id).lightened(0.15).lerp(Color.WHITE, 0.5)

## Material eines Echo-Bilds, das zu `wetness` (0..1) nass ist. Eines je Skin
## und Stufe, fest; das trockene Echo des Standard-Inky hat keines.
static func echo_material(id: String, wetness: float) -> ShaderMaterial:
	if is_plain(id):
		return null   # Lauf N14: die Echo-Bilder des Skins sind fertig (nass in Farbe, trocken entsättigt)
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

## Lauf N3, Teil 5: Material, mit dem der Skin ein Echo-Bild zeichnet (nur zum Backen, scripts/puzzle/echo_skin.gd).
## `dry`: 0 nass .. 1 trocken; `base`: Körperhelligkeit der Vorlage (-1: aus `dry`); `alpha`: Faktor auf die
## Deckkraft der Vorlage. Nichts läuft darin (`reduced` = 1): Das Bild ist ein Standbild.
static func echo_style_material(id: String, dry: float, base := -1.0, alpha := 1.0, strip := "", frame := -1) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SKIN_SHADER % id)
	_bind_textures(m, id)
	m.set_shader_parameter("reduced", 1.0)
	m.set_shader_parameter("echo", 1.0)
	m.set_shader_parameter("echo_dry", dry)
	m.set_shader_parameter("echo_base", base)
	m.set_shader_parameter("echo_alpha", alpha)
	m.set_shader_parameter("echo_edge", color_of(id))
	# Der Frosch schneidet bei Inky den Kopf an der Halslinie ab; die Echo-Streifen haben ihren Kopf schon.
	for u: Dictionary in m.shader.get_shader_uniform_list():
		if str(u["name"]) == "hals_an":
			m.set_shader_parameter("hals_an", 0.0)
		elif str(u["name"]) == "tip" and strip != "" and frame >= 0:
			# Lauf N5, Teil 4.4: Eigene Tinte trägt ihr Blatt an der Kapuzenspitze dieses Bildes (auch im Echo).
			m.set_shader_parameter("tip", hood_tip(strip, frame))
	return m

# ---------------------------------------------------------------- Kapuzenspitze (Lauf N5)

const ANKER_FILE := "res://data/inky_anker.json"
## Kein Anker: Der Shader zeichnet dann kein Blatt.
const NO_TIP := Vector2(-100.0, -100.0)
static var _anker: Dictionary = {}

## Kapuzenspitze im Bild `frame` (Quellstreifen) der Animation `anim` im 96er-Bild, `NO_TIP` ohne Anker
## (und im Geschoss `ink_shot`, das keine Kapuze hat). Aus data/inky_anker.json.
static func hood_tip(anim: String, frame: int) -> Vector2:
	if anim == "ink_shot":
		return NO_TIP
	if _anker.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ANKER_FILE))
		if parsed is Dictionary:
			_anker = parsed
	var arr: Array = _anker.get(anim, [])
	if frame < 0 or frame >= arr.size() or arr[frame] == null:
		return NO_TIP
	return Vector2(float(arr[frame][0]), float(arr[frame][1]))

## Material der Effekt-Streifen: Inkys Tinte.
static func ink_material() -> ShaderMaterial:
	return material()

## Der Farbspritzer beim Wurf: die Tinte des Skins. Gefaltete Hoffnung wirft einen Tropfen aus Papier, also spritzt
## Papier (Lauf N19).
static func throw_splash_material() -> ShaderMaterial:
	if current_id() != "origami":
		return ink_material()
	if not _materials.has("origami|spritzer"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/origami_spritzer.gdshader")
		_materials["origami|spritzer"] = m
	return _materials["origami|spritzer"]

static func material() -> ShaderMaterial:
	return material_for(current_id())
