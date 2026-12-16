class_name PictureSheet
extends Node2D

## Das Bild von Welt 5 „Neuer Morgen“ (Lauf R1, Teil C): ein festes Bild, 1290 x 4400
## Einheiten, das sich Raum für Raum aufbaut, egal wie gespielt wird (Vorgabe der
## Regie, `data/neuer_morgen.json`). Unten Level 1, oben die Sonne.
##
## Aufbau von unten nach oben:
##   1. Papier,
##   2. die Vorzeichnung (`textures/bild/vorzeichnung.png`, blasse Bleistiftlinien
##      des ganzen Bildes, liegt von Anfang an da),
##   3. die 41 Stücke (`textures/bild/stuecke/w05_LL_RR.png`, mit Alpha, je Raum
##      eins) in der Ebenen-Reihenfolge der JSON,
##   4. je eingesammelter Träne eines Levels ein Licht (`bild_licht`) an dessen
##      Lichtpunkt.
##
## Welche Stücke da sind, sagt allein der Spielstand (`GameState.pieces`, Lauf R1):
## ein Stück erscheint, sobald sein Raum zum ersten Mal geschafft ist, und bleibt.
## Das gilt überall, wo das Bild gezeigt wird (Levelauswahl und Ende, Lauf S2, B1):
## Stücke von Räumen, die nicht geschafft sind, fehlen; dort steht nur die
## Vorzeichnung, ohne Farbe und ohne Licht. Auch ein Licht (`light_set`) leuchtet nur
## über Farbe: siehe `lights_for`.
## Nichts davon wird gerechnet; es sind fertige Bilder. Geladen wird nur, was im
## Bild steht (im Hintergrund, die Levelauswahl öffnet sofort); die Stücke von
## Räumen, die noch nicht geschafft sind, liegen nie im Speicher.
##
## Der Knoten dieser Klasse liegt an der oberen linken Ecke des Blatts und ist so
## skaliert, dass es die Breite `width` hat; alle Maße in Blatteinheiten. Dieselbe
## Klasse zeichnet die Levelauswahl von Welt 5 und das Ende des Spiels.

const WORLD := 5
const DATA := "res://data/neuer_morgen.json"
const KNOTEN := "res://data/bild_knoten.json"
const DIR := "res://textures/bild/"
const PAPER_TEX := DIR + "vorzeichnung.png"
const LIGHT_TEX := "res://textures/objects/bild_licht.png"
## Lauf S2, B1: Stücke unter dem Kern jedes Lichts (tools/dev/bild_licht_deckung.py).
const COVER := "res://data/bild_licht_deckung.json"
const PAPER := Color(0.965, 0.945, 0.905)
## Papier des Blatts (Mittel des gekörnten Papiers im fertigen Bild der Regie).
const SHEET_PAPER := Color8(242, 238, 228)
## Das Licht einer Träne: Durchmesser in Blatteinheiten.
const LIGHT_SIZE := 300.0
## Pinselwisch eines neuen Stücks (Sekunden): Ein Stück braucht WIPE_SECONDS, alle
## neuen zusammen höchstens PAINT_SECONDS (Begründung: DECISIONS, Lauf R1, Teil C).
const WIPE_SECONDS := 0.7
const PAINT_SECONDS := 1.2
const LIGHT_FADE := 0.5
const WIPE_SHADER := "
shader_type canvas_item;
uniform float t : hint_range(0.0, 1.0) = 1.0;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float soft = 0.22;
uniform float bristles = 26.0;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void fragment() {
	vec2 c = UV - vec2(0.5);
	float along = dot(c, dir) + 0.5;
	float across = dot(c, vec2(-dir.y, dir.x)) + 0.5;
	// Borsten: jede Bahn quer zur Wischrichtung hinkt ein wenig hinterher
	float lag = hash(floor(across * bristles)) * 0.16 + hash(floor(across * bristles * 3.0) + 7.0) * 0.05;
	float reveal = clamp((t * (1.0 + soft + 0.21) - along - lag) / soft, 0.0, 1.0);
	vec4 col = texture(TEXTURE, UV);
	col.a *= reveal;
	COLOR = col;
}
"

## Welches Stück den Rand des Blatts trägt: Das Wasser (unten) und der Himmel (oben)
## laufen in der Levelauswahl über den Blattrand hinaus, in der Farbe ihrer letzten
## Zeilen (`rand` in bild_knoten.json), damit unter Level 1 keine harte Kante steht.
const EDGE_PIECES := {"w05_01_01": "unten", "w05_12_05": "oben"}

static var _meta: Dictionary = {}
static var _edge: Dictionary = {}
static var _knoten: Dictionary = {}
static var _cover: Dictionary = {}
static var _shader: Shader

static func meta() -> Dictionary:
	if _meta.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if typeof(parsed) == TYPE_DICTIONARY:
			_meta = parsed
	return _meta

## Blattgröße in Einheiten (1290 x 4400).
static func sheet_size() -> Vector2:
	var b: Array = meta().get("blatt", [1290, 4400])
	return Vector2(float(b[0]), float(b[1]))

## Alle Stücke in Ebenen-Reihenfolge (unterste zuerst).
static func piece_order() -> PackedStringArray:
	var out := PackedStringArray()
	for id: Variant in meta().get("reihenfolge", []):
		out.append(str(id))
	return out

## Räume (Stücke) eines Levels ("w05_03"), in Raumreihenfolge.
static func room_ids_of(level_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in piece_order():
		if id.begins_with(level_id + "_"):
			out.append(id)
	out.sort()
	return out

## Lage des Stücks im Blatt (Einheiten).
static func piece_rect(id: String) -> Rect2:
	var a: Array = (meta().get("stuecke", {}) as Dictionary).get(id, [])
	if a.size() < 4:
		return Rect2()
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))

static func piece_path(id: String) -> String:
	return DIR + "stuecke/%s.png" % id

## Lichtpunkt eines Levels (Einheiten), (-1, -1) wenn es keinen gibt.
static func light_point(level_id: String) -> Vector2:
	var a: Array = (meta().get("licht_je_level", {}) as Dictionary).get(level_id, [])
	return Vector2(float(a[0]), float(a[1])) if a.size() >= 2 else Vector2(-1, -1)

static func level_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for id: Variant in (meta().get("licht_je_level", {}) as Dictionary).keys():
		out.append(str(id))
	out.sort()
	return out

static func level_of(room_id: String) -> String:
	return room_id.substr(0, 6)

## Stücke, die unter dem Kern des Lichts eines Levels liegen (ohne die eigenen
## Räume des Levels), aus `data/bild_licht_deckung.json`.
static func light_cover(level_id: String) -> PackedStringArray:
	if _cover.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COVER))
		if typeof(parsed) == TYPE_DICTIONARY:
			_cover = (parsed as Dictionary).get("deckung", {})
	var out := PackedStringArray()
	for id: Variant in _cover.get(level_id, []):
		out.append(str(id))
	return out

## Was für das Licht eines Levels im Bild stehen muss: alle seine Räume (die Träne
## gibt es erst mit dem geschafften Level) und die Stücke unter dem Kern des
## Lichts. Sonst glimmte es auf der blanken Vorzeichnung.
static func light_needs(level_id: String) -> PackedStringArray:
	var out := room_ids_of(level_id)
	out.append_array(light_cover(level_id))
	return out

## Level, deren Licht leuchten darf, wenn die Stücke `have` im Bild stehen: Die Träne
## des Levels ist eingesammelt (`GameState`) UND jedes Stück aus `light_needs` ist da.
## Die eine Regel für Levelauswahl und Ende.
static func lights_for(have: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for lv in level_ids():
		if not bool(GameState.star_flags(lv)[2]):
			continue
		var ok := true
		for id in light_needs(lv):
			if not have.has(id):
				ok = false
				break
		if ok:
			out.append(lv)
	return out

## Wo die Knoten der Levelauswahl sitzen (Blatteinheiten): Level-ID -> Vector2.
## Berechnet von `tools/dev/bild_knoten.py` aus dem fertigen Bild (nichts Wichtiges
## verdeckt) und fest in `data/bild_knoten.json`; sie bleiben, wo sie sind, wenn
## das Bild wächst.
static func node_points() -> Dictionary:
	if _knoten.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(KNOTEN))
		if typeof(parsed) == TYPE_DICTIONARY:
			for id: Variant in ((parsed as Dictionary).get("knoten", {}) as Dictionary).keys():
				var a: Array = (parsed["knoten"] as Dictionary)[id]
				_knoten[str(id)] = Vector2(float(a[0]), float(a[1]))
	return _knoten

## Randfarbe "unten" oder "oben" (aus bild_knoten.json).
static func edge_color(which: String) -> Color:
	if _edge.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(KNOTEN))
		if typeof(parsed) == TYPE_DICTIONARY:
			for k: Variant in ((parsed as Dictionary).get("rand", {}) as Dictionary).keys():
				var a: Array = (parsed["rand"] as Dictionary)[k]
				_edge[str(k)] = Color8(int(a[0]), int(a[1]), int(a[2]))
	return _edge.get(which, SHEET_PAPER)

static func wipe_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = WIPE_SHADER
	return _shader

## Richtung des Wischens für ein Stück: hohe Stücke (Bambus, Weg) wachsen von unten
## nach oben, breite von links nach rechts. In UV-Richtung (y nach unten).
static func wipe_dir(rect: Rect2) -> Vector2:
	return Vector2(0.0, -1.0) if rect.size.y > rect.size.x * 1.3 else Vector2(1.0, 0.0)

# ---------------------------------------------------------------- Instanz

## Das Bild zeigen, ohne den Spielstand zu fragen (Tests, Ende): Raum-IDs der
## Stücke und Level-IDs der Lichter. `use_override` schaltet es ein.
var use_override := false
var override_pieces := PackedStringArray()
var override_lights := PackedStringArray()
## Papier über und unter dem Blatt (Blatteinheiten); die Vorzeichnung läuft dorthin
## in ihrer obersten und untersten Zeile weiter.
var margin_top := 0.0
var margin_bottom := 0.0
var width := 720.0
## Levelauswahl: Stücke, die noch nicht eingemalt sind (`GameState.pieces` = false),
## und neue Lichter (`hold_lights`) bleiben weg, bis `paint_in` sie malt.
var hold_unpainted := false
var hold_lights := PackedStringArray()
## Die Vorzeichnung zeigen (ein Test auch ohne).
var show_base := true
## Papier unter dem Blatt zeichnen (die Levelkarte von Welt 5 zeigt die Stücke über dem Kartenbild
## ohne Papier, Lauf N6, E).
var show_paper := true
## Lichter der Tränen zeigen (auf der Kartenansicht aus, Lauf N6, E).
var show_lights := true
## Einzelne Stücke an einen anderen Ort schieben (Raum-ID -> Versatz in Blatteinheiten).
var offsets: Dictionary = {}
## Deckkraft der Vorzeichnung.
var base_alpha := 1.0

var _tex: Dictionary = {}        # Raum-ID -> Texture2D (geladen)
var _pending: Dictionary = {}    # Raum-ID -> Pfad (Ladeauftrag läuft)
var _sprites: Dictionary = {}    # Raum-ID -> Sprite2D
var _lights: Dictionary = {}     # Level-ID -> Sprite2D
var _layer: Node2D
var _light_layer: Node2D
var _base_tex: Texture2D
## Wie viele Stücke im Bild stehen (Tests) und wie viele schon geladen sind.
var shown := 0
## Ein Einmal-Durchlauf läuft (Stücke werden gemalt).
var painting := false
var _paint_tween: Tween
## Stücke, die gerade eingemalt werden (Raum-ID -> true); sie sind noch nicht ganz da.
var _painting_ids: Dictionary = {}

func _ready() -> void:
	_ensure_layers()
	_update_processing()

func _ensure_layers() -> void:
	if _layer != null:
		return
	_layer = Node2D.new()
	_layer.name = "Stuecke"
	add_child(_layer)
	_light_layer = Node2D.new()
	_light_layer.name = "Lichter"
	add_child(_light_layer)

func setup(p_width: float, p_height := -1.0) -> void:
	_ensure_layers()
	width = p_width
	scale = Vector2.ONE * width / sheet_size().x
	# Lauf N6, E: Wer eine Höhe vorgibt, streckt das Blatt dorthin (Kartenbild).
	if p_height > 0.0:
		scale.y = p_height / sheet_size().y
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refresh()
	for sp: Sprite2D in _sprites.values():
		var fill := sp.get_node_or_null("EdgeFill")
		if fill != null:
			(fill as Node2D).queue_redraw()

## Höhe des Blatts auf dem Schirm.
func height() -> float:
	return sheet_size().y * width / sheet_size().x

## Die Stücke, die im Bild stehen (Spielstand oder Vorgabe), in Ebenen-Reihenfolge.
func piece_set() -> PackedStringArray:
	var out := PackedStringArray()
	for id in piece_order():
		if use_override:
			if override_pieces.has(id):
				out.append(id)
		elif GameState.has_piece(id):
			if hold_unpainted and not bool(GameState.pieces[id]):
				continue
			out.append(id)
	return out

## Level mit leuchtender Träne: nach `lights_for` über den Stücken, die gerade im
## Bild stehen (`piece_set`), ohne die, die noch auf das Einmalen warten.
func light_set() -> PackedStringArray:
	var out := PackedStringArray()
	if not show_lights:
		return out
	if use_override:
		for lv in level_ids():
			if override_lights.has(lv):
				out.append(lv)
		return out
	for lv in lights_for(piece_set()):
		if not hold_lights.has(lv):
			out.append(lv)
	return out

## Lichter, die der Spielstand schon verlangt, die aber auf Stücke warten, welche
## noch nicht eingemalt sind (Levelauswahl: sie kommen mit dem Einmalen).
func pending_lights() -> PackedStringArray:
	var now := lights_for(piece_set())
	var out := PackedStringArray()
	for lv in lights_for(GameState.piece_ids()):
		if not now.has(lv):
			out.append(lv)
	return out

## Gleicht das Bild mit dem Spielstand ab: fehlende Stücke werden geladen und
## angelegt, nichts wird gemalt. Stücke, die gerade eingemalt werden, bleiben
## ausgespart (sie kommen mit `paint_in`).
func refresh() -> void:
	_ensure_layers()
	var want := piece_set()
	shown = want.size()
	# Was nicht (mehr) im Bild steht, raus (nur bei Vorgaben und Tests).
	for id: String in _sprites.keys():
		if not want.has(id):
			(_sprites[id] as Node).queue_free()
			_sprites.erase(id)
			_tex.erase(id)
	for id in want:
		if _painting_ids.has(id) or _sprites.has(id):
			continue
		_request(id)
	var lit := light_set()
	for lv: String in _lights.keys():
		if not lit.has(lv):
			(_lights[lv] as Node).queue_free()
			_lights.erase(lv)
	for lv in lit:
		if not _lights.has(lv):
			_make_light(lv, 1.0)
	queue_redraw()
	_update_processing()

func _request(id: String) -> void:
	if _tex.has(id) or _pending.has(id):
		return
	var path := piece_path(id)
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.has_cached(path):
		_tex[id] = load(path) as Texture2D
		_make_sprite(id)
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_pending[id] = path
	else:
		_tex[id] = load(path) as Texture2D
		_make_sprite(id)

func _update_processing() -> void:
	set_process(not _pending.is_empty())

## Höchstens so viele Stücke werden je Bild angelegt (jedes ist ein Hochladen auf die
## Grafikkarte); der Rest folgt in den nächsten Bildern, damit nichts ruckelt.
const PER_FRAME := 3

func _process(_delta: float) -> void:
	var made := 0
	for id: String in _pending.keys():
		var path: String = _pending[id]
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			if made >= PER_FRAME:
				continue
			made += 1
			_pending.erase(id)
			_tex[id] = ResourceLoader.load_threaded_get(path) as Texture2D
			_make_sprite(id)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending.erase(id)
	_update_processing()

## Sind alle Stücke des Bildes geladen und angelegt (Tests, Bilder)?
func ready_for_shot() -> bool:
	return _pending.is_empty() and _sprites.size() >= (shown - _painting_ids.size()) \
		and not painting

## Lädt alles, was fehlt, sofort (Tests, Bilder, das Ende).
func load_all_now() -> void:
	for id: String in _pending.keys():
		var path: String = _pending[id]
		_tex[id] = ResourceLoader.load_threaded_get(path) as Texture2D
		_pending.erase(id)
		_make_sprite(id)
	for id in piece_set():
		if not _sprites.has(id) and not _painting_ids.has(id):
			_tex[id] = load(piece_path(id)) as Texture2D
			_make_sprite(id)
	_update_processing()

func _make_sprite(id: String, material: ShaderMaterial = null) -> Sprite2D:
	if _sprites.has(id):
		return _sprites[id]
	var tex: Texture2D = _tex.get(id)
	if tex == null:
		return null
	var sp := Sprite2D.new()
	sp.name = id
	sp.texture = tex
	sp.centered = false
	sp.position = piece_rect(id).position + Vector2(offsets.get(id, Vector2.ZERO))
	sp.material = material
	_layer.add_child(sp)
	if EDGE_PIECES.has(id):
		var fill := EdgeFill.new()
		fill.name = "EdgeFill"
		fill.which = EDGE_PIECES[id]
		fill.piece_size = piece_rect(id).size
		sp.add_child(fill)
	# Ebenen-Reihenfolge: nach der Lage in `reihenfolge` einsortiert
	var order := piece_order()
	var mine := order.find(id)
	var at := 0
	for i in _layer.get_child_count() - 1:
		var other := order.find(String(_layer.get_child(i).name))
		if other < mine:
			at = i + 1
	_layer.move_child(sp, at)
	_sprites[id] = sp
	return sp

func _make_light(lv: String, alpha: float) -> Sprite2D:
	var p := light_point(lv)
	if p.x < 0.0:
		return null
	var sp := Sprite2D.new()
	sp.name = "Licht_" + lv
	sp.texture = load(LIGHT_TEX) as Texture2D
	sp.position = p
	sp.scale = Vector2.ONE * LIGHT_SIZE / 144.0
	sp.modulate.a = alpha
	_light_layer.add_child(sp)
	_lights[lv] = sp
	return sp

## Malt die Stücke `ids` (und das Licht der Level `light_levels`) ein: je Stück ein
## Wisch wie von einem Pinsel, alle zusammen in höchstens PAINT_SECONDS; danach
## das Licht (LIGHT_FADE). Bei „Bewegung reduzieren“ stehen sie sofort da. Die
## Stücke werden vorher als eingemalt gemerkt (GameState.mark_painted). Fertig,
## wenn `finished` kommt.
signal paint_finished

func paint_in(ids: PackedStringArray, light_levels: PackedStringArray, reduced: bool) -> void:
	_ensure_layers()
	var todo := PackedStringArray()
	for id in piece_order():           # Ebenen-Reihenfolge: das Untere malt zuerst
		if ids.has(id):
			todo.append(id)
	GameState.mark_painted(ids)
	for lv in light_levels:
		var at := hold_lights.find(lv)
		if at >= 0:
			hold_lights.remove_at(at)
	if todo.is_empty() and light_levels.is_empty():
		paint_finished.emit()
		return
	if reduced:
		for id in todo:
			_painting_ids.erase(id)
			_request_now(id)
		for lv in light_levels:
			if not _lights.has(lv):
				_make_light(lv, 1.0)
		painting = false
		paint_finished.emit()
		return
	painting = true
	for id in todo:
		_painting_ids[id] = true
		_request_now(id, true)
	var n := todo.size()
	var gap := 0.0 if n <= 1 else (PAINT_SECONDS - WIPE_SECONDS) / float(n - 1)
	var mats: Array = []
	for i in n:
		var id := todo[i]
		var sp: Sprite2D = _sprites.get(id)
		if sp == null:
			continue
		var m := ShaderMaterial.new()
		m.shader = wipe_shader()
		m.set_shader_parameter("t", 0.0)
		m.set_shader_parameter("dir", wipe_dir(piece_rect(id)))
		sp.material = m
		mats.append([m, float(i) * gap, sp])
	_paint_tween = create_tween()
	var total := WIPE_SECONDS + gap * float(maxi(n - 1, 0))
	_paint_tween.tween_method(func(clock: float) -> void:
		for pair: Array in mats:
			var t := clampf((clock - float(pair[1])) / WIPE_SECONDS, 0.0, 1.0)
			# ein wenig weich anfangen und ausklingen
			var tt := t * t * (3.0 - 2.0 * t)
			(pair[0] as ShaderMaterial).set_shader_parameter("t", tt)
			var fill: Node = (pair[2] as Sprite2D).get_node_or_null("EdgeFill")
			if fill != null:
				(fill as Node2D).modulate.a = tt,
		0.0, total, total)
	await _paint_tween.finished
	for id in todo:
		var sp: Sprite2D = _sprites.get(id)
		if sp != null:
			sp.material = null
		_painting_ids.erase(id)
	if not is_inside_tree():
		return
	var new_lights: Array = []
	for lv in light_levels:
		if not _lights.has(lv):
			var ls := _make_light(lv, 0.0)
			if ls != null:
				new_lights.append(ls)
	if not new_lights.is_empty():
		var tw := create_tween().set_parallel(true)
		for ls: Sprite2D in new_lights:
			tw.tween_property(ls, "modulate:a", 1.0, LIGHT_FADE)
		await tw.finished
	painting = false
	paint_finished.emit()

## Sofort laden und anlegen (kein Einmalen).
func _request_now(id: String, hidden := false) -> void:
	if _sprites.has(id):
		return
	_pending.erase(id)
	_tex[id] = load(piece_path(id)) as Texture2D
	_make_sprite(id)
	if hidden:
		var sp: Sprite2D = _sprites.get(id)
		if sp != null:
			var m := ShaderMaterial.new()
			m.shader = wipe_shader()
			m.set_shader_parameter("t", 0.0)
			m.set_shader_parameter("dir", wipe_dir(piece_rect(id)))
			sp.material = m

## Bricht ein laufendes Einmalen ab: alles steht sofort da.
func finish_paint() -> void:
	if _paint_tween != null and _paint_tween.is_valid():
		_paint_tween.kill()
	for id: String in _painting_ids.keys():
		var sp: Sprite2D = _sprites.get(id)
		if sp != null:
			sp.material = null
	_painting_ids.clear()
	for lv in light_set():
		if not _lights.has(lv):
			_make_light(lv, 1.0)
	for sp: Sprite2D in _lights.values():
		sp.modulate.a = 1.0
	if painting:
		painting = false
		paint_finished.emit()

func base_texture() -> Texture2D:
	if _base_tex == null:
		_base_tex = load(PAPER_TEX) as Texture2D
	return _base_tex

func _draw() -> void:
	var sz := sheet_size()
	if show_paper:
		draw_rect(Rect2(Vector2(0, -margin_top), Vector2(sz.x, sz.y + margin_top + margin_bottom)), SHEET_PAPER)
	if show_base and base_texture() != null:
		var tex := base_texture()
		var tint := Color(1, 1, 1, base_alpha)
		draw_texture_rect(tex, Rect2(Vector2.ZERO, sz), false, tint)

## Das Stück über den Rand des Blatts hinaus (siehe EDGE_PIECES).
class EdgeFill:
	extends Node2D
	var which := "unten"
	var piece_size := Vector2.ZERO

	func _draw() -> void:
		var sheet := _sheet()
		if sheet == null:
			return
		var c := PictureSheet.edge_color(which)
		if which == "unten":
			if sheet.margin_bottom > 0.0:
				draw_rect(Rect2(0.0, piece_size.y - 1.0, piece_size.x, sheet.margin_bottom + 1.0), c)
		elif sheet.margin_top > 0.0:
			draw_rect(Rect2(0.0, -sheet.margin_top, piece_size.x, sheet.margin_top + 1.0), c)

	func _sheet() -> PictureSheet:
		var n := get_parent()
		while n != null and not (n is PictureSheet):
			n = n.get_parent()
		return n as PictureSheet
