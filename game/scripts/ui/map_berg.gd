class_name MapBerg
extends Node2D

## Lauf N12, Teil E: Die Levelauswahl von Welt 5 als Bild, das mit jedem geschafften Level
## weitergemalt wird („Vom Rauen zum Klaren“): am Anfang düster, rau und leer, am Ende hell,
## farbig und klar; Inky steigt den Berg hinauf, oben geht die Sonne auf.
##
## Bild 1080 x 3400 (`textures/map/w5_berg/`): `ebene_00` Himmel, `daemmerung` und `sonne`
## dazwischen, `ebene_01..13` je Level (12 und 13 gehören seit Lauf N15 beide zu Level 12). Ein Durchgang auf einer Fläche (Shader `SHADER`): Himmel,
## Dämmerung, Sonne, die Ebenen der geschafften Level (vorab zu EINEM Bild zusammengelegt, nicht
## 13 Texturen im Speicher) und die gerade einzumalende Ebene, danach Verwacklung, Sättigung,
## Helligkeit, Kratzer, Papierkorn und Nebel. Knoten, Weg und Inky zeichnet `MapCanvas` darüber
## (nicht unter dem Shader). Regen (k < 4) mit dem Streifen `regen` aus Welt 4 (`BergRain`).
## k = Zahl der sichtbaren Ebenen (0 bis 13, nach Level 12 immer 13). Reine Darstellung, keine Regel.

const WORLD := 5
const DIR := "res://textures/map/w5_berg/"
const IMG := Vector2(1080.0, 3400.0)
const LAYERS := 13
## Lauf N15, B: Das letzte Level der Geschichte. Ist es geschafft, ist das Bild fertig (alle 13 Ebenen, f = 1); seine
## Ebene und die 13. werden in EINEM Übergang gemalt. Das Bonuslevel (13) ändert am Bild nichts.
const STORY_LAST := 12
## Lauf N15, B: Merker im Spielstand (`GameState.notes`). Nach dem Finale führt der Weg über Bildfolge und Abspann,
## nicht über `pending_result`: `NOTE_OPEN` setzt das Level, wenn `w05_12` zum ersten Mal geschafft ist; die
## Levelauswahl holt den Übergang dann einmal nach und setzt `NOTE_DONE`. Ältere Spielstände haben keinen von beiden.
const NOTE_OPEN := "berg:offen"
const NOTE_DONE := "berg:gemalt"
## Knoten der Level 1 bis 13 in Bildpunkten (`layout.json` der Regie).
const NODES: Array[Vector2] = [
	Vector2(880, 2880), Vector2(700, 2790), Vector2(500, 2700), Vector2(330, 2520),
	Vector2(520, 2340), Vector2(760, 2180), Vector2(850, 1960), Vector2(660, 1780),
	Vector2(470, 1600), Vector2(450, 1330), Vector2(540, 1100), Vector2(690, 860),
	Vector2(610, 580),
]
## Laternen von Ebene 12 (Bildpunkte); die Ebene ist fertig gemalt, das Pulsieren entfällt.
const LANTERNS: Array[Vector2] = [
	Vector2(800, 2760), Vector2(410, 2640), Vector2(430, 2410), Vector2(660, 2230),
	Vector2(900, 2060), Vector2(770, 1850), Vector2(560, 1670), Vector2(370, 1450), Vector2(640, 1010),
]
const SUN_X := 250.0
const SUN_SIZE := 660.0
const DAWN_Y := 1500.0
const DAWN_SIZE := 1700.0
## Mitte der Sonne je k (bis 7 unsichtbar, dann hinter den fernen Bergen aufsteigend).
const SUN_Y := {8: 1750.0, 9: 1540.0, 10: 1330.0, 11: 1120.0, 12: 910.0, 13: 700.0}
const MOMENT_SECONDS := 1.6

## Lauf N16, D5: Solange Inky auf einem Knoten steht, rückt dessen Nummer nach oben rechts (Bildpunkte ab der
## Knotenmitte), neben das Siegel und neben die Figur; verlässt Inky den Knoten, rückt sie zurück.
const NUMBER_SHIFT := Vector2(76.0, -66.0)
## Knoten, bei denen der Weg dort hindurchläuft: etwas weiter rechts oder höher.
const NUMBER_SHIFT_AT := {4: Vector2(96.0, -44.0), 5: Vector2(64.0, -86.0), 11: Vector2(78.0, -44.0)}
const NUMBER_SECONDS := 0.15

## Lauf N14 A5: Weg zieht sich in 0,8 s, danach Siegel-Stempel in 0,25 s (140 % -> 100 %), Ruck 3 px.
const WEG_SECONDS := 0.8
const STAMP_SECONDS := 0.25
const STAMP_FROM := 1.4
const JOLT_PX := 3.0
const JOLT_SECONDS := 0.12
## Vögel (`voegel.json` der Regie): ab Stufe 11, Zyklus 13 s, Flug 9,5 s, 12 Bilder zu 240 x 160, 12 Bilder/s.
const BIRDS_FROM := 11
const BIRD_CYCLE := 13.0
const BIRD_FLIGHT := 9.5
const BIRD_FPS := 12.0
const BIRD_FRAMES := 12
const BIRD_CELL := Vector2(240.0, 160.0)
const BIRD_FLAP := 2.2
## dx, dy, Größe, Phase je Vogel (vogel_1 bis vogel_5).
const BIRDS: Array = [
	[0.0, 0.0, 1.0, 0.0], [105.0, -51.0, 0.85, 1.3], [96.0, 66.0, 0.8, 2.4],
	[225.0, -90.0, 0.7, 3.6], [210.0, 126.0, 0.65, 4.9],
]
## Lauf N15, A4: Die Vögel liegen über dem Titelfeld der Karte (z 5), unter Startfeld und Leiste (z 6, später im Baum).
const BIRD_Z := 6
## Bei „Bewegung reduzieren“ stehen die Vögel still auf diesem Stand des Zyklus (Gleitbild).
const BIRD_STILL_T := 3.0

## NUR für Werkzeuge und Tests: k setzen, ohne einen Spielstand zu fälschen (-1 = aus).
static var test_k := -1
## Wie oft „der Moment“ gespielt wurde (Tests).
static var moments_played := 0

const SHADER := "
shader_type canvas_item;
uniform sampler2D sky : filter_linear, repeat_disable;
uniform sampler2D overlay : filter_linear, repeat_disable;
uniform sampler2D fresh : filter_linear, repeat_disable;
uniform sampler2D sun_tex : filter_linear, repeat_disable;
uniform sampler2D dawn_tex : filter_linear, repeat_disable;
uniform sampler2D scratch_tex : filter_linear, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 img = vec2(1080.0, 3400.0);
uniform float ratio = 1.0;
uniform float sat = 1.0;
uniform float bright = 1.0;
uniform float shake = 0.0;
uniform float scratch_a = 0.0;
uniform float grain = 0.0;
uniform float fog_a = 0.0;
uniform float dawn_a = 0.0;
uniform float sun_a = 0.0;
uniform vec2 sun_c = vec2(250.0, 1750.0);
uniform float fresh_p = -1.0;
float inside(vec2 t) { return step(0.0, t.x) * step(t.x, 1.0) * step(0.0, t.y) * step(t.y, 1.0); }
void fragment() {
	float vy = UV.y * ratio;
	if (vy > 1.0) vy = max(2.0 - vy, 0.0);      // unter dem Bild spiegelt sich der Boden
	vec2 p = vec2(UV.x, vy) * img;
	vec3 nz = texture(noise_tex, p / 520.0).rgb;
	vec2 q = p + (nz.rg - 0.5) * 2.0 * shake;
	vec2 quv = q / img;
	vec3 c = texture(sky, quv).rgb;
	vec2 dt = (q - vec2(250.0, 1500.0)) / 1700.0 + 0.5;
	vec4 d = texture(dawn_tex, dt);
	c = mix(c, d.rgb, d.a * dawn_a * inside(dt));
	vec2 st = (q - sun_c) / 660.0 + 0.5;
	vec4 s = texture(sun_tex, st);
	c = mix(c, s.rgb, s.a * sun_a * inside(st));
	vec4 o = texture(overlay, quv);
	c = mix(c, o.rgb, o.a);
	if (fresh_p >= 0.0) {
		vec4 f = texture(fresh, quv);
		float edge = 1.0 - clamp(quv.y, 0.0, 1.0);
		float n2 = texture(noise_tex, p / 130.0).b;
		float m = clamp((fresh_p * 1.7 - edge - 0.2 + (n2 - 0.5) * 0.35) * 4.0, 0.0, 1.0);
		c = mix(c, f.rgb, f.a * m);
	}
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(lum), c, sat) * bright;
	vec4 k = texture(scratch_tex, p / 512.0);
	c = mix(c, k.rgb, k.a * scratch_a);
	float h = fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
	c *= 1.0 + (h - 0.5) * grain;
	float fn = 0.85 + 0.3 * texture(noise_tex, p / 900.0 + vec2(0.3, 0.7)).g;
	c = mix(c, vec3(0.52, 0.52, 0.55), clamp(fog_a * fn, 0.0, 1.0));
	COLOR = vec4(c, 1.0);
}
"

static var _shader: Shader
static var _noise: ImageTexture
static var _blank: ImageTexture
## Zusammengelegtes Bild der Ebenen (Schlüssel: die Liste der Ebenen), damit ein Neuaufbau nichts neu rechnet.
## Fertige zusammengelegte Bilder (Schlüssel: Liste der Ebenen -> ImageTexture); nur die der letzten Anfrage bleiben.
static var _cache: Dictionary = {}
## Das zuletzt fertige Bild (Image) und seine Ebenen: Ausgangspunkt, wenn nur Ebenen dazukommen.
static var _overlay_img: Image
static var _overlay_levels: Array[int] = []

var width := 720.0
var quad_height := 1280.0
var sk := 1.0                       # Schirmpunkte je Bildpunkt
var rect: ColorRect
var rain: BergRain
## Ebenen (1..13), die im zusammengelegten Bild stehen.
var shown_levels: Array[int] = []
## Der k-Wert, den der Shader gerade zeigt (während „des Moments“ ein Zwischenwert).
var k_shown := 0.0
var params: Dictionary = {}
## Level (Kennung), dessen Ebene noch nicht eingemalt ist: Der Moment steht aus.
var hold_id := ""
var moment_running := false
var _tween: Tween
## Hintergrund-Aufgabe, die die Ebenen zusammenlegt (reine Image-Arbeit; Texturen entstehen im Hauptthread).
var _job := -1
var _job_steps: Array = []
var _box: _Box
var _todo: Array = []
var _plan: Array = []
var _base: Image
var _fresh_list: Array = []
var _loaded: Dictionary = {}
var _loading := false
var _redo := false
## Dauer der letzten Zusammenlegung im Thread (ms; Tests und Bericht).
var last_compose_ms := 0
var _fresh_tex: ImageTexture
var birds: BergBirds
## Lauf N14 A5: Weg und Siegel des eben geschafften Levels erscheinen mit Animation.
var reveal_id := ""
var weg_p := 1.0
var stamp_p := 1.0
var _reveal_tween: Tween
var _jolt_tween: Tween
## Wie oft Weg und Siegel gespielt wurden (Tests).
static var reveals_played := 0

## Lauf N16, D5: je Knoten 0 (Nummer in der Mitte) bis 1 (Nummer oben rechts).
var number_shift: Dictionary = {}

signal composed

signal moment_done

## Wahr, solange Weg und Siegel noch erscheinen.
func reveal_running() -> bool:
	return reveal_id != ""

# ---------------------------------------------------------------- Rechnung (Formeln des Auftrags)

## Geschaffte Level der Welt: Nummern 1 bis 13.
static func solved_levels() -> Array[int]:
	var out: Array[int] = []
	for id in LevelCatalog.ids_for_world(WORLD):
		var n := LevelCatalog.number_of(id)
		var done: bool = n <= test_k if test_k >= 0 else GameState.is_solved(id)
		if done:
			out.append(n)
	return out

static func solved_count() -> int:
	return solved_levels().size()

## Die Ebenen, die zum Spielstand gehören: je geschafftem Level der Geschichte eine; nach `STORY_LAST` alle 13.
static func picture_levels() -> Array[int]:
	var levels := solved_levels()
	if levels.has(STORY_LAST):
		levels.assign(range(1, LAYERS + 1))
	else:
		levels.erase(LAYERS)
	return levels

## Die Ebenen, die der Übergang nach dem Level `n` einmalt (leer beim Bonuslevel).
static func fresh_layers(n: int) -> Array[int]:
	var out: Array[int] = []
	if n == STORY_LAST:
		out.assign([STORY_LAST, LAYERS])
	elif n < STORY_LAST and n > 0:
		out.assign([n])
	return out

static func is_done(id: String) -> bool:
	if test_k >= 0:
		return LevelCatalog.number_of(id) <= test_k
	return GameState.is_solved(id)

## Das erste offene, noch nicht geschaffte Level (der „aktuelle“ Knoten), sonst "".
static func current_id() -> String:
	for id in LevelCatalog.ids_for_world(WORLD):
		if is_done(id):
			continue
		if test_k >= 0 or LevelCatalog.is_unlocked(id):
			return id
		return ""
	return ""

## Wo Inky steht, wenn nichts gemerkt ist: der aktuelle Knoten, sonst der letzte geschaffte.
static func stand_id() -> String:
	var cur := current_id()
	if cur != "":
		return cur
	var ids := LevelCatalog.ids_for_world(WORLD)
	for i in range(ids.size() - 1, -1, -1):
		if is_done(ids[i]):
			return ids[i]
	return ids[0] if not ids.is_empty() else ""

static func all_done() -> bool:
	var ids := LevelCatalog.ids_for_world(WORLD)
	for id in ids:
		if not is_done(id):
			return false
	return not ids.is_empty()

## Vogel `i` (0..4) zur Zeit `t` (Sekunden im Zyklus, 0..13) in Bildpunkten: x, y (Mitte), scale (auf das
## 240 x 160-Bild bezogen), alpha, frame. Genau die Formeln aus `voegel.json`.
static func bird_state(i: int, t: float) -> Dictionary:
	var b: Array = BIRDS[i]
	var bx: float = b[0]
	var by: float = b[1]
	var bz: float = b[2]
	var bw: float = b[3]
	var u := t / BIRD_FLIGHT
	var v := clampf(u - bx / 3300.0, 0.0, 1.0)
	var x := 1200.0 - 1350.0 * v + bx * (1.0 - 0.7 * v)
	var y := 30.0 + 285.0 * v + 45.0 * sin(3.1 * v) + by * (1.0 - 0.7 * v) + 7.5 * sin(2.0 * t + bw)
	var sc := bz * (1.38 - 1.17 * pow(v, 0.9))
	var a := minf(1.0, 8.0 * v) * minf(1.0, 4.0 * (1.0 - v)) * (1.0 - 0.35 * v) * 0.92
	var frame := 2
	if not (0.5 + 0.5 * sin(1.1 * t + bw) <= 0.25):
		frame = posmod(int(floor((BIRD_FLAP * t + bw) * BIRD_FPS)), BIRD_FRAMES)
	return {"x": x, "y": y, "scale": sc, "alpha": maxf(a, 0.0), "frame": frame, "v": v}

static func sun_y(k: int) -> float:
	return float(SUN_Y.get(clampi(k, 8, 13), 1750.0))

## Alle Werte für ganzes k (die Formeln des Auftrags).
static func params_int(k: int) -> Dictionary:
	var f := float(k) / 13.0
	var g := 1.0 - f
	return {
		"sat": 0.06 + 1.14 * pow(f, 0.85),
		"bright": 0.6 + 0.42 * pow(f, 0.7),
		"shake": 16.0 * pow(g, 1.4),
		"scratch_a": 0.55 * g,
		"grain": 0.4 * g,
		"fog_a": (0.5 - 0.14 * float(k)) if k < 3 else 0.0,
		"rain_a": (4.0 - float(k)) / 4.0 if k < 4 else 0.0,
		"dawn_a": clampf((float(k) - 4.0) / 6.0, 0.0, 1.0),
		"sun_a": 1.0 if k >= 8 else 0.0,
		"sun_y": sun_y(k),
	}

## Zwischenwerte (während des Moments): linear zwischen den ganzen k.
static func params_for(kf: float) -> Dictionary:
	kf = clampf(kf, 0.0, float(LAYERS))
	var lo := int(floor(kf))
	var hi := mini(lo + 1, LAYERS)
	var t := kf - float(lo)
	var a := params_int(lo)
	var b := params_int(hi)
	var out := {}
	for key: String in a:
		out[key] = lerpf(float(a[key]), float(b[key]), t)
	return out

static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	return _shader

static func noise_texture() -> ImageTexture:
	if _noise == null:
		var chans: Array[Image] = []
		for seed_i in 3:
			var n := FastNoiseLite.new()
			n.seed = 11 + seed_i * 17
			n.frequency = 0.035
			n.fractal_octaves = 3
			chans.append(n.get_seamless_image(128, 128, false, false, 0.1, true))
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				img.set_pixel(x, y, Color(chans[0].get_pixel(x, y).r, chans[1].get_pixel(x, y).r, chans[2].get_pixel(x, y).r))
		_noise = ImageTexture.create_from_image(img)
	return _noise

static func blank_texture() -> ImageTexture:
	if _blank == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		_blank = ImageTexture.create_from_image(img)
	return _blank

static func layer_path(n: int) -> String:
	return DIR + "ebene_%02d.webp" % n

static func _key(levels: Array) -> String:
	return ",".join(levels.map(func(n: int) -> String: return str(n)))

## Ergebnis einer Hintergrund-Aufgabe. Die Aufgabe hält nur diese Kiste (nie den Knoten): Verlässt man die Karte
## mittendrin, kann der Knoten frei werden, ohne dass der Thread auf freigegebene Objekte zugreift.
class _Box:
	extends RefCounted
	var out: Array = []
	var fresh_img: Image
	var fresh_has: Array = []
	var ms := 0
	var done := false

## Läuft im Hintergrund-Thread: legt nach `plan` (je Schritt: neu anfangen? welche Ebenen dazu?) die Ebenen
## übereinander und hängt jedes Bild an `box.out`. Reine Image-Arbeit, kein Aufruf an den RenderingServer: Die Bilder
## hat der Hauptthread geladen (`imgs`). Der Thread wartet nie auf ihn, darum darf der Szenenwechsel ihn abwarten
## (ein `get_image()` im Thread würde auf den Hauptthread warten und beim Abwarten festhängen).
static func _run_job(plan: Array, base: Image, fresh: Array, box: _Box, imgs: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var img := base
	for item: Dictionary in plan:
		if item["reset"] or img == null:
			img = Image.create(int(IMG.x), int(IMG.y), false, Image.FORMAT_RGBA8)
		for n: int in item["add"]:
			var im: Image = imgs.get(n)
			if im == null:
				continue
			if fresh.has(n) and not box.fresh_has.has(n):
				if box.fresh_img == null:
					box.fresh_img = im.duplicate()
				else:
					box.fresh_img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i.ZERO)
				box.fresh_has.append(n)
			img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i.ZERO)
		box.out.append(img.duplicate())
	box.ms = Time.get_ticks_msec() - t0
	box.done = true

## Bestellt die Bilder für `steps` (kleinste zuerst); was schon fertig ist, kommt aus dem Zwischenspeicher.
func _request(steps: Array) -> void:
	var keys := steps.map(func(st: Array) -> String: return _key(st))
	for k: String in _cache.keys():
		if not keys.has(k):
			_cache.erase(k)
	var need := false
	for k: String in keys:
		if not _cache.has(k):
			need = true
	if not need:
		return
	if _job >= 0 or _loading:
		_redo = true
		return
	_job_steps = steps
	_box = _Box.new()
	_fresh_tex = null
	_todo = []
	var base: Image = _overlay_img.duplicate() if _overlay_img != null else null
	var have: Array = _overlay_levels.duplicate() if base != null else []
	var plan: Array = []
	var fresh: Array = fresh_layers(LevelCatalog.number_of(hold_id)) if hold_id != "" else []
	for st: Array in steps:
		var reset := base == null and plan.is_empty() or st.size() < have.size() or st.slice(0, have.size()) != have
		if reset:
			have = []
		var add := st.slice(have.size())
		plan.append({"reset": reset, "add": add})
		for n: int in add:
			if not _todo.has(n):
				_todo.append(n)
		have = st.duplicate()
	_plan = plan
	_base = base
	_fresh_list = fresh
	_loaded = {}
	_loading = true      # `_process` lädt die Ebenen eine je Bild, dann legt der Thread sie zusammen

func is_composing() -> bool:
	return _job >= 0 or _loading or _redo

func _process(delta: float) -> void:
	_move_numbers(delta)
	if _loading:
		if _todo.is_empty():
			_loading = false
			_job = WorkerThreadPool.add_task(_run_job.bind(_plan, _base, _fresh_list, _box, _loaded))
			_base = null
		else:
			var n: int = _todo.pop_front()
			var t := load(layer_path(n)) as Texture2D
			if t != null:
				var im := t.get_image()
				if im.get_format() != Image.FORMAT_RGBA8:
					im.convert(Image.FORMAT_RGBA8)
				_loaded[n] = im
	if _job >= 0 and _box != null and _box.done:
		_collect()

func _collect() -> void:
	WorkerThreadPool.wait_for_task_completion(_job)     # fertig: kehrt sofort zurück
	_job = -1
	last_compose_ms = _box.ms
	var out: Array = _box.out
	for i in _job_steps.size():
		_cache[_key(_job_steps[i])] = ImageTexture.create_from_image(out[i])
	_overlay_img = out[out.size() - 1]
	if _box.fresh_img != null and _box.fresh_has.size() == _fresh_list.size():
		_fresh_tex = ImageTexture.create_from_image(_box.fresh_img)
	_overlay_levels.assign(_job_steps[_job_steps.size() - 1])
	_box = null
	if _redo:
		_redo = false
		if not moment_running:
			_show_state()
	else:
		_display_overlay()
	composed.emit()

## Zeigt das Bild der geschafften Ebenen, sobald es fertig ist; bis dahin der Himmel allein (nie ein alter Stand).
func _display_overlay() -> void:
	if rect == null:
		return
	var tex: Texture2D = _cache.get(_key(shown_levels), null)
	(rect.material as ShaderMaterial).set_shader_parameter("overlay", tex if tex != null else blank_texture())

func _exit_tree() -> void:
	# Die Aufgabe ist reine Image-Arbeit ohne Bezug zum Hauptthread: abwarten ist gefahrlos (Lauf W1: sonst Absturz).
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

# ---------------------------------------------------------------- Aufbau

## `p_width`: Breite der Karte; `p_height`: Höhe des Inhalts (das Bild steht oben, darunter spiegelt sich
## der Boden). `p_hold`: Level, dessen Ebene erst eingemalt wird.
func setup(p_width: float, p_height: float, p_hold := "") -> void:
	name = "Berg"
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	width = p_width
	quad_height = p_height
	sk = width / IMG.x
	if p_hold != "" and not moment_running:
		hold_id = p_hold
	if rect == null:
		rect = ColorRect.new()
		rect.name = "Bild"
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = shader()
		mat.set_shader_parameter("sky", load(layer_path(0)))
		mat.set_shader_parameter("sun_tex", load(DIR + "sonne.png"))
		mat.set_shader_parameter("dawn_tex", load(DIR + "daemmerung.png"))
		mat.set_shader_parameter("scratch_tex", load(DIR + "kratzer.png"))
		mat.set_shader_parameter("noise_tex", noise_texture())
		mat.set_shader_parameter("fresh", blank_texture())
		rect.material = mat
		add_child(rect)
		rain = BergRain.new()
		add_child(rain)
		birds = BergBirds.new()
		add_child(birds)
	rect.position = Vector2.ZERO
	rect.size = Vector2(width, quad_height)
	(rect.material as ShaderMaterial).set_shader_parameter("ratio", quad_height / (IMG.y * sk))
	rain.setup(width, IMG.y * sk, sk)
	birds.setup(sk)
	if not moment_running:
		_show_state()

## Was ohne laufenden Moment zu sehen ist: alle geschafften Ebenen, bis auf die des wartenden Levels.
func _show_state() -> void:
	var levels := picture_levels()
	if hold_id != "":
		for n in fresh_layers(LevelCatalog.number_of(hold_id)):
			levels.erase(n)
	var kf := float(levels.size())
	shown_levels = levels
	var steps: Array = [levels]
	if hold_id != "":
		# Das Bild MIT der neuen Ebene wird mit vorbereitet, damit der Moment nicht ruckelt.
		steps.append(picture_levels())
	_request(steps)
	_display_overlay()
	var mat := rect.material as ShaderMaterial
	mat.set_shader_parameter("fresh", blank_texture())
	mat.set_shader_parameter("fresh_p", -1.0)
	_apply(kf)

## Werte für `kf` an den Shader und den Regen.
func _apply(kf: float) -> void:
	k_shown = kf
	params = params_for(kf)
	var mat := rect.material as ShaderMaterial
	for key in ["sat", "bright", "shake", "scratch_a", "grain", "fog_a", "dawn_a", "sun_a"]:
		mat.set_shader_parameter(key, float(params[key]))
	mat.set_shader_parameter("sun_c", Vector2(SUN_X, float(params["sun_y"])))
	rain.set_amount(float(params["rain_a"]))
	birds.set_look(kf >= float(BIRDS_FROM) - 0.0001, float(params["sat"]), float(params["bright"]))

## Knoten der Level `n` (1..13) im Inhalt der Karte.
func node_point(n: int) -> Vector2:
	return NODES[clampi(n - 1, 0, NODES.size() - 1)] * sk

# ---------------------------------------------------------------- Der Moment

## Die Ebene des wartenden Levels wird eingemalt (1,6 s): von unten nach oben über eine Rauschmaske,
## dabei gehen Sättigung, Helligkeit, Sonne und Rauheit weich auf den neuen Wert. Spielt einmal;
## bei „Bewegung reduzieren“ steht der neue Stand sofort da.
func play_moment() -> void:
	if hold_id == "" or moment_running:
		return
	var layers := fresh_layers(LevelCatalog.number_of(hold_id))
	if layers.is_empty():
		# Lauf N15, B: Das Bonuslevel malt nichts; nur Weg und Siegel erscheinen.
		_finish()
		if reveal_running():
			await moment_done
		return
	moments_played += 1
	var mat := rect.material as ShaderMaterial
	# Erst starten, wenn der alte und der neue Stand als Bild bereitliegen.
	while is_composing():
		await composed
	if ObjectArt.reduced():
		_finish()
		return
	var fresh: Texture2D = _fresh_tex
	if fresh == null:
		fresh = _stacked(layers)
	mat.set_shader_parameter("fresh", fresh)
	moment_running = true
	var from := k_shown
	var to := float(picture_levels().size())
	_tween = create_tween()
	_tween.tween_method(func(p: float) -> void:
		mat.set_shader_parameter("fresh_p", p)
		_apply(lerpf(from, to, p)), 0.0, 1.0, MOMENT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.finished.connect(_finish)
	await moment_done

## Die Ebenen `layers` übereinander als ein Bild (nur, wenn der Thread keins mitgebracht hat).
func _stacked(layers: Array[int]) -> Texture2D:
	if layers.size() == 1:
		return load(layer_path(layers[0])) as Texture2D
	var img := Image.create(int(IMG.x), int(IMG.y), false, Image.FORMAT_RGBA8)
	for n in layers:
		var im := (load(layer_path(n)) as Texture2D).get_image()
		if im.get_format() != Image.FORMAT_RGBA8:
			im.convert(Image.FORMAT_RGBA8)
		img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i.ZERO)
	return ImageTexture.create_from_image(img)

## Springt ans Ende (der Spieler tippt weiter): Moment, Weg und Siegel stehen sofort da.
func finish_moment() -> void:
	if reveal_id != "":
		if _reveal_tween != null:
			_reveal_tween.kill()
			_reveal_tween = null
		_end_reveal()
		return
	if not moment_running:
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	_finish(false)

func _finish(with_reveal := true) -> void:
	moment_running = false
	var done_id := hold_id
	hold_id = ""
	if rect != null:
		_show_state()
	if with_reveal and done_id != "" and rect != null and not ObjectArt.reduced():
		_start_reveal(done_id)
		return
	moment_done.emit()

## Weg (0,8 s, vom alten zum neuen Knoten), danach Siegel-Stempel (0,25 s) und Ruck (3 px).
func _start_reveal(id: String) -> void:
	reveals_played += 1
	reveal_id = id
	weg_p = 0.0
	stamp_p = 0.0
	_redraw_canvas()
	_reveal_tween = create_tween()
	_reveal_tween.tween_method(func(p: float) -> void:
		weg_p = p
		_redraw_canvas(), 0.0, 1.0, WEG_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_reveal_tween.tween_method(func(p: float) -> void:
		stamp_p = p
		_redraw_canvas(), 0.0, 1.0, STAMP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_reveal_tween.tween_callback(_jolt)
	_reveal_tween.tween_callback(_end_reveal)

func _end_reveal() -> void:
	reveal_id = ""
	weg_p = 1.0
	stamp_p = 1.0
	_redraw_canvas()
	moment_done.emit()

## Der Ruck beim Aufsetzen des Siegels: das Bild springt 3 px nach unten und zurück.
func _jolt() -> void:
	if _jolt_tween != null:
		_jolt_tween.kill()
	position = Vector2(0.0, JOLT_PX)
	_jolt_tween = create_tween()
	_jolt_tween.tween_property(self, "position", Vector2.ZERO, JOLT_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _redraw_canvas() -> void:
	var c := get_parent() as CanvasItem
	if c != null:
		c.queue_redraw()


# ---------------------------------------------------------------- Nummern (Lauf N16, D5)

## Der Knoten, auf dem Inky gerade steht (während Inky läuft: keiner).
func standing_id() -> String:
	var c = get_parent()
	if c == null or c.map == null or c.map.inky == null or not is_instance_valid(c.map.inky) or c.map.is_walking():
		return ""
	var id: String = c.map.current_id
	if not c.points.has(id) or c.map.inky.position.distance_to(c.stand_point(id)) > 1.0:
		return ""
	return id

## Beim ersten Mal steht die Nummer sofort am Platz, ebenso bei „Bewegung reduzieren“.
func _move_numbers(delta: float) -> void:
	var c = get_parent()
	if c == null or c.map == null or c.map.inky == null:
		return
	var on := standing_id()
	var moved := false
	for id: String in c.points:
		var to := 1.0 if id == on else 0.0
		var at: float = number_shift.get(id, -1.0)
		var next := to if at < 0.0 or ObjectArt.reduced() else move_toward(at, to, delta / NUMBER_SECONDS)
		if next != at:
			number_shift[id] = next
			moved = true
	if moved:
		_redraw_canvas()

## Wo die Nummer von `id` steht (Mitte, im Inhalt der Karte).
func number_point(id: String, p: Vector2) -> Vector2:
	var to: Vector2 = NUMBER_SHIFT_AT.get(LevelCatalog.number_of(id), NUMBER_SHIFT)
	return p + to * sk * float(number_shift.get(id, 0.0))

## Die Nummer: in der Mitte hell auf dem Siegel, daneben als Tinte mit Papierrand (über jedem Grund lesbar).
func _paint_number(ci: Control, id: String, p: Vector2, fs: int, alpha := 1.0) -> void:
	var t: float = number_shift.get(id, 0.0)
	var font := load(UiKit.BUTTON_FONT) as Font
	var label := str(LevelCatalog.number_of(id))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := number_point(id, p) + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	if t > 0.0:
		ci.draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(UiKit.COLOR_PAPER, t * alpha))
	var col := UiKit.COLOR_PAPER.lerp(UiKit.COLOR_INK, t)
	col.a *= alpha
	ci.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

# ---------------------------------------------------------------- Zeichnen (Knoten, Weg) für MapCanvas

static func tex(name: String) -> Texture2D:
	return WorldMap.tex(DIR + name + ".png")

func _shown_done(id: String) -> bool:
	return is_done(id) and id != hold_id

## "siegel" (geschafft), "aktuell" (das nächste Level; auch das, dessen Ebene noch eingemalt wird) oder "leer".
func node_state(id: String, cur := "") -> String:
	if reveal_id != "":
		# Weg und Siegel erscheinen noch: der neue Knoten ist bis zum Stempel ein leerer Ring, der nächste wartet.
		if id == reveal_id:
			return "leer" if stamp_p < 1.0 else "siegel"
		if id == (cur if cur != "" else current_id()):
			return "leer"
	if _shown_done(id):
		return "siegel"
	if hold_id != "":
		return "aktuell" if id == hold_id else "leer"
	if id == (cur if cur != "" else current_id()):
		return "aktuell"
	return "leer"

## Weg und Knoten auf `ci` (das MapCanvas). Bildpunkte -> Schirm: `sk`.
func paint(ci: Control) -> void:
	var ids := LevelCatalog.ids_for_world(WORLD)
	var pts: Dictionary = ci.points
	var dark := N7Stil.dunkel(WORLD)
	var brush := load("res://textures/n7/striche/rand.png") as Texture2D
	for i in range(1, ids.size()):
		var a_id := ids[i - 1]
		var b_id := ids[i]
		var a: Vector2 = pts[a_id]
		var b: Vector2 = pts[b_id]
		if b_id == reveal_id and weg_p < 1.0:
			_paint_growing(ci, a, b, weg_p, dark, brush)
		elif _shown_done(a_id) and _shown_done(b_id):
			var d := b - a
			ci.draw_set_transform(a, d.angle())
			ci.draw_texture_rect(brush, Rect2(0.0, -7.0 * sk, d.length(), 14.0 * sk), false, dark)
			ci.draw_set_transform(Vector2.ZERO)
		else:
			ci.draw_line(a, b, Color(1, 1, 1, 0.42), maxf(2.0, 4.0 * sk), true)
	var cur := current_id()
	for id: String in pts:
		var p: Vector2 = pts[id]
		var state := node_state(id, cur)
		var done := state == "siegel"
		var file := "knoten_" + state
		var px := (128.0 if state == "aktuell" else 96.0) * sk
		ci.draw_texture_rect(tex(file), Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false)
		if done:
			_paint_number(ci, id, p, maxi(16, int(round(34.0 * sk))))
		if id == reveal_id and weg_p >= 1.0 and stamp_p > 0.0 and stamp_p < 1.0:
			_paint_stamp(ci, id, p, stamp_p)
		if LevelCatalog.is_unlocked(id) or test_k >= 0 and (done or id == cur):
			var flags: Array = ci.star_override.get(id, GameState.star_flags(id))
			for s in ci.star_slots(id):
				WorldMap.draw_star(ci, ci.star_point(id, s), 36.0 * sk, s, bool(flags[s]))

## Der Wegabschnitt von `a` nach `b` wie ein Pinselstrich, der sich bis `p` (0..1) zieht: weiche Kante (das Pinselbild),
## vorn etwas dicker, am Ende wieder so breit wie der fertige Weg. Der Rest bleibt die dünne helle Linie.
func _paint_growing(ci: Control, a: Vector2, b: Vector2, p: float, dark: Color, brush: Texture2D) -> void:
	var d := b - a
	var head := a + d * p
	if p < 1.0:
		ci.draw_line(head, b, Color(1, 1, 1, 0.42), maxf(2.0, 4.0 * sk), true)
	if p <= 0.001:
		return
	var n := maxi(2, int(ceil(p * 14.0)))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var dir := d.normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var bulge := 0.45 * (1.0 - p * p)
	for i in n + 1:
		var f := float(i) / float(n)          # Anteil des gezogenen Stücks
		var c := a + d * (p * f)
		var hw := 7.0 * sk * (1.0 + bulge * smoothstep(0.55, 1.0, f))
		var col := dark
		if i == n and p < 1.0:
			col.a *= 0.55                     # vorn ein weicher Auslauf
		top.append(c - nrm * hw)
		bot.append(c + nrm * hw)
		var u := p * f
		pts.append(top[i]); uvs.append(Vector2(u, 0.0)); cols.append(col)
	for i in range(n, -1, -1):
		var f2 := float(i) / float(n)
		var col2 := dark
		if i == n and p < 1.0:
			col2.a *= 0.55
		pts.append(bot[i]); uvs.append(Vector2(p * f2, 1.0)); cols.append(col2)
	ci.draw_polygon(pts, cols, uvs, brush)

## Siegel-Stempel: 140 % -> 100 %, durchsichtig -> deckend.
func _paint_stamp(ci: Control, id: String, p: Vector2, q: float) -> void:
	var scale_f := lerpf(STAMP_FROM, 1.0, q)
	var px := 96.0 * sk * scale_f
	var a := clampf(q * 1.25, 0.0, 1.0)
	ci.draw_texture_rect(tex("knoten_siegel"), Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(1, 1, 1, a))
	_paint_number(ci, id, p, maxi(16, int(round(34.0 * sk * scale_f))), a)


## Vögel (Lauf N14 A5): ab Stufe 11 fliegen fünf Vögel von rechts oben nach links unten durchs Bild, werden kleiner
## und verschwinden. Sie hängen am Bild (scrollen mit) und bekommen Sättigung und Helligkeit der Stufe.
class BergBirds:
	extends Node2D

	const SHADER := "
shader_type canvas_item;
uniform float sat = 1.0;
uniform float bright = 1.0;
void fragment() {
	float lum = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(vec3(lum), COLOR.rgb, sat) * bright;
}
"
	static var _mat_shader: Shader
	var sk := 1.0
	var clock := 0.0
	var on := false
	var strips: Array[Texture2D] = []

	func setup(p_sk: float) -> void:
		name = "Voegel"
		sk = p_sk
		z_index = MapBerg.BIRD_Z
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if strips.is_empty():
			for i in 5:
				strips.append(load(MapBerg.DIR + "vogel_%d.png" % (i + 1)) as Texture2D)
			if _mat_shader == null:
				_mat_shader = Shader.new()
				_mat_shader.code = SHADER
			var m := ShaderMaterial.new()
			m.shader = _mat_shader
			material = m
		queue_redraw()

	func set_look(p_on: bool, sat: float, bright: float) -> void:
		on = p_on
		visible = p_on
		set_process(p_on)
		var m := material as ShaderMaterial
		if m != null:
			m.set_shader_parameter("sat", sat)
			m.set_shader_parameter("bright", bright)
		queue_redraw()

	## Zeit im Zyklus (Sekunden); bei „Bewegung reduzieren“ steht sie fest.
	func cycle_t() -> float:
		if ObjectArt.reduced():
			return MapBerg.BIRD_STILL_T
		return fposmod(clock, MapBerg.BIRD_CYCLE)

	func _process(delta: float) -> void:
		if ObjectArt.reduced():
			return
		clock += delta
		queue_redraw()

	func _draw() -> void:
		if not on or strips.is_empty():
			return
		var t := cycle_t()
		for i in 5:
			var st := MapBerg.bird_state(i, t)
			var a: float = st["alpha"]
			if a <= 0.003:
				continue
			var sz: Vector2 = MapBerg.BIRD_CELL * float(st["scale"]) * sk
			var c := Vector2(float(st["x"]), float(st["y"])) * sk
			var frame: int = st["frame"]
			draw_texture_rect_region(strips[i], Rect2(c - sz * 0.5, sz),
				Rect2(float(frame) * MapBerg.BIRD_CELL.x, 0.0, MapBerg.BIRD_CELL.x, MapBerg.BIRD_CELL.y), Color(1, 1, 1, a))


## Regen wie in Welt 4 (Streifen `regen`, Farbe und Deckkraft von `RainLayer`), nur bei k < 4 und mit k
## abnehmend. Bei „Bewegung reduzieren“ steht er still.
class BergRain:
	extends Node2D

	var size := Vector2(720, 2300)
	var amount := 0.0
	var _clock := 0.0
	var _frame := 0

	func setup(w: float, h: float, p_sk: float) -> void:
		name = "Regen"
		size = Vector2(w, h)
		if material == null:
			material = RainLayer.tint_material()
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		queue_redraw()

	func set_amount(a: float) -> void:
		amount = a
		visible = a > 0.001
		set_process(visible)
		queue_redraw()

	func _process(delta: float) -> void:
		if ObjectArt.reduced():
			return
		_clock += delta
		var f := int(_clock * ObjectArt.fps("regen")) % ObjectArt.frames("regen")
		if f != _frame:
			_frame = f
			queue_redraw()

	func _draw() -> void:
		if amount <= 0.001:
			return
		var cell := 144.0 * size.x / 1080.0
		var n := ObjectArt.frames("regen")
		var cols := int(ceil(size.x / cell))
		var rows := int(ceil(size.y / cell))
		var mod := Color(1, 1, 1, amount * 0.7)
		for r in rows:
			for c in cols:
				ObjectArt.draw(self, "regen", posmod(_frame + c * 3 + r * 7, n),
					Rect2(c * cell, r * cell, cell, cell), ObjectArt.FULL, mod)
