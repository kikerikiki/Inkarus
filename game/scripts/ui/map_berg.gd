class_name MapBerg
extends Node2D

## Lauf N12, Teil E: Die Levelauswahl von Welt 5 als Bild, das mit jedem geschafften Level
## weitergemalt wird („Vom Rauen zum Klaren“): am Anfang düster, rau und leer, am Ende hell,
## farbig und klar; Inky steigt den Berg hinauf, oben geht die Sonne auf.
##
## Bild 1080 x 3400 (`textures/map/w5_berg/`): `ebene_00` Himmel, `daemmerung` und `sonne`
## dazwischen, `ebene_01..13` je Level. Ein Durchgang auf einer Fläche (Shader `SHADER`): Himmel,
## Dämmerung, Sonne, die Ebenen der geschafften Level (vorab zu EINEM Bild zusammengelegt, nicht
## 13 Texturen im Speicher) und die gerade einzumalende Ebene, danach Verwacklung, Sättigung,
## Helligkeit, Kratzer, Papierkorn und Nebel. Knoten, Weg und Inky zeichnet `MapCanvas` darüber
## (nicht unter dem Shader). Regen (k < 4) mit dem Streifen `regen` aus Welt 4 (`BergRain`).
## k = Zahl der geschafften Level der Welt (0 bis 13). Reine Darstellung, keine Regel.

const WORLD := 5
const DIR := "res://textures/map/w5_berg/"
const IMG := Vector2(1080.0, 3400.0)
const LAYERS := 13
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
var _fresh_level := 0
## Hintergrund-Aufgabe, die die Ebenen zusammenlegt (reine Image-Arbeit; Texturen entstehen im Hauptthread).
var _job := -1
var _job_steps: Array = []
var _box: _Box
var _todo: Array = []
var _plan: Array = []
var _base: Image
var _fresh_n := -1
var _loaded: Dictionary = {}
var _loading := false
var _redo := false
## Dauer der letzten Zusammenlegung im Thread (ms; Tests und Bericht).
var last_compose_ms := 0
var _fresh_tex: ImageTexture

signal composed

signal moment_done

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
	var ms := 0
	var done := false

## Läuft im Hintergrund-Thread: legt nach `plan` (je Schritt: neu anfangen? welche Ebenen dazu?) die Ebenen
## übereinander und hängt jedes Bild an `box.out`. Reine Image-Arbeit, kein Aufruf an den RenderingServer: Die Bilder
## hat der Hauptthread geladen (`imgs`). Der Thread wartet nie auf ihn, darum darf der Szenenwechsel ihn abwarten
## (ein `get_image()` im Thread würde auf den Hauptthread warten und beim Abwarten festhängen).
static func _run_job(plan: Array, base: Image, fresh_n: int, box: _Box, imgs: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var img := base
	for item: Dictionary in plan:
		if item["reset"] or img == null:
			img = Image.create(int(IMG.x), int(IMG.y), false, Image.FORMAT_RGBA8)
		for n: int in item["add"]:
			var im: Image = imgs.get(n)
			if im == null:
				continue
			if n == fresh_n:
				box.fresh_img = im.duplicate()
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
	var fresh_n := LevelCatalog.number_of(hold_id) if hold_id != "" else -1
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
	_fresh_n = fresh_n
	_loaded = {}
	_loading = true      # `_process` lädt die Ebenen eine je Bild, dann legt der Thread sie zusammen

func is_composing() -> bool:
	return _job >= 0 or _loading or _redo

func _process(_delta: float) -> void:
	if _loading:
		if _todo.is_empty():
			_loading = false
			_job = WorkerThreadPool.add_task(_run_job.bind(_plan, _base, _fresh_n, _box, _loaded))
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
	if _box.fresh_img != null:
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
	rect.position = Vector2.ZERO
	rect.size = Vector2(width, quad_height)
	(rect.material as ShaderMaterial).set_shader_parameter("ratio", quad_height / (IMG.y * sk))
	rain.setup(width, IMG.y * sk, sk)
	if not moment_running:
		_show_state()

## Was ohne laufenden Moment zu sehen ist: alle geschafften Ebenen, bis auf die des wartenden Levels.
func _show_state() -> void:
	var levels := solved_levels()
	var kf := float(levels.size())
	if hold_id != "":
		var hn := LevelCatalog.number_of(hold_id)
		levels.erase(hn)
		kf = float(levels.size())
	shown_levels = levels
	var steps: Array = [levels]
	if hold_id != "":
		# Das Bild MIT der neuen Ebene wird mit vorbereitet, damit der Moment nicht ruckelt.
		steps.append(solved_levels())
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
	moments_played += 1
	var n := LevelCatalog.number_of(hold_id)
	var mat := rect.material as ShaderMaterial
	# Erst starten, wenn der alte und der neue Stand als Bild bereitliegen.
	while is_composing():
		await composed
	if ObjectArt.reduced():
		_finish()
		return
	_fresh_level = n
	var fresh: Texture2D = _fresh_tex
	if fresh == null:
		fresh = load(layer_path(n)) as Texture2D
	mat.set_shader_parameter("fresh", fresh)
	moment_running = true
	var from := k_shown
	var to := float(solved_levels().size())
	_tween = create_tween()
	_tween.tween_method(func(p: float) -> void:
		mat.set_shader_parameter("fresh_p", p)
		_apply(lerpf(from, to, p)), 0.0, 1.0, MOMENT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.finished.connect(_finish)
	await moment_done

## Springt ans Ende (der Spieler tippt weiter).
func finish_moment() -> void:
	if not moment_running:
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	_finish()

func _finish() -> void:
	moment_running = false
	hold_id = ""
	if rect != null:
		_show_state()
	moment_done.emit()


# ---------------------------------------------------------------- Zeichnen (Knoten, Weg) für MapCanvas

static func tex(name: String) -> Texture2D:
	return WorldMap.tex(DIR + name + ".png")

func _shown_done(id: String) -> bool:
	return is_done(id) and id != hold_id

## "siegel" (geschafft), "aktuell" (das nächste Level; auch das, dessen Ebene noch eingemalt wird) oder "leer".
func node_state(id: String, cur := "") -> String:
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
		if _shown_done(a_id) and _shown_done(b_id):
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
			var font := load(UiKit.BUTTON_FONT) as Font
			var fs := maxi(16, int(round(34.0 * sk)))
			var label := str(LevelCatalog.number_of(id))
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			ci.draw_string(font, p + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.COLOR_PAPER)
		if LevelCatalog.is_unlocked(id) or test_k >= 0 and (done or id == cur):
			var flags: Array = ci.star_override.get(id, GameState.star_flags(id))
			for s in ci.star_slots(id):
				WorldMap.draw_star(ci, ci.star_point(id, s), 36.0 * sk, s, bool(flags[s]))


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
