class_name TitleScreen
extends Control

## Animierter Titelscreen (Auftrag docs/auftraege/titel_und_icon.md, Teil 2
## samt Ergänzung Fassung 3).
##
## Alles liegt in einem Design-Raum von 1290 x 2796 Pixeln im Knoten `stage`,
## der auf die Bildschirmbreite skaliert und oben verankert ist. Der Ablauf ist
## eine reine Funktion der Zeit `t` (Sekunden seit Start): `_apply(t)` setzt
## jeden Zustand. Überspringen heißt deshalb nur: t auf das Ende stellen.
## Einmalige Dinge (Töne, Tröpfchen, Kamerastoß) hängen an Zeitmarken.
##
## Papier, Lasur, Tinte und Welt zeichnet EIN Shader (shaders/title_ink.gdshader)
## aus vorberechneten Karten (tools/dev/bake_title.py).

const SCENE := "res://scenes/ui/title_screen.tscn"
const TEX := "res://textures/title/"
const DESIGN := Vector2(1290, 2796)
const INK := Color(14.0 / 255.0, 14.0 / 255.0, 18.0 / 255.0)
const PAPER := Color(244.0 / 255.0, 238.0 / 255.0, 221.0 / 255.0)

const IMPACT := Vector2(645, 1180)       # Einschlagpunkt, Mitte des Kleckses
const FEET := Vector2(655, 2190)         # hier steht Inky am Ende
const INKY_HEIGHT := 820.0
const RIM_WIDTH := 9.0                   # Inkys Papierrand in Design-Pixeln
const BUTTON_FONT := "res://addons/coldrock-theme/assets/fonts/clean-bold.ttf"

# --- Zeitplan (Sekunden)
const T_DROP := 0.4
const T_BURST := 0.9
const BURST_LEN := 0.45
const T_WORLD := 1.4
const T_FLOW := 1.3            # ab hier kriecht die Tinte weiter
const T_STAMP := 1.7           # "INKARUS" stempelt sich
const STAMP_LEN := 0.32
const T_SUB := 1.85            # Unterzeile schreibt sich
const T_GLOW := 2.0
const T_JUMP := 2.2
const JUMP_LEN := 0.7
const T_LAND := T_JUMP + JUMP_LEN
const T_IDLE := T_LAND + 0.25
const T_DRIP1 := 3.2           # Tropfen aus der Lache -> "Spielen"
const T_SWELL1 := 3.5
const T_LABEL1 := 3.8
const T_DRIP2 := 3.75          # Tropfen aus "Spielen" -> "Einstellungen"
const T_SWELL2 := 4.0
const T_LABEL2 := 4.3
const LABEL_LEN := 0.15
const T_END := 4.5             # ab hier steht der Bildschirm ruhig

# --- Weiterfließen: schnell in den ersten zwei Sekunden, nach zehn fast Stillstand
const FLOW_MAX := 120.0
const FLOW_TAU := 2.6
const FLOW_DONE := 16.0        # Sekunden nach T_FLOW: danach wird nichts mehr gerechnet

const BREATH := 2.6            # ein Atemzug des Leuchtens
## Die Welt verschiebt sich hinter der Tinte um wenige Pixel (Fenster-Wirkung).
## 0 schaltet das ab; mit "Bewegung reduzieren" ist es immer aus.
const PARALLAX_PX := 5.0

# --- Platz der Knöpfe relativ zu Inkys Füßen (Design-Pixel)
const BTN1_Y := 230.0
const BTN1_SIZE := Vector2(580, 150)
const BTN2_Y := 420.0
const BTN2_SIZE := Vector2(560, 124)
const LOWER_END := 482.0       # Unterkante "Einstellungen" unter den Füßen
const BOTTOM_MARGIN := 96.0    # Abstand zum unteren Displayrand
const TOP_SLACK := 110.0       # so weit darf die Vorlage auf kurzen Displays nach oben

## Nur einmal pro App-Start: Der zweite Besuch zeigt sofort den Endzustand.
static var intro_played := false

var t := 0.0
var finished := false           # Endzustand erreicht (durchgelaufen oder übersprungen)
var skipped := false
var reduce_motion := false

var stage: Node2D
var sheet: ColorRect
var sheet_mat: ShaderMaterial
var glow_mat: ShaderMaterial
var sub_mat: ShaderMaterial
var puddle_mat: ShaderMaterial
var drop: Sprite2D
var logo: Sprite2D
var subline: Sprite2D
var puddle: Sprite2D
var inky: AnimatedSprite2D
var lower: Node2D               # Knöpfe und ihre Rinnsale, Ursprung = Inkys Füße
var trails: Trails
var droplets: Droplets
var sparkles: Sparkles
var play_btn: Button
var settings_btn: Button

var _marks: Dictionary = {}     # Zeitmarke -> schon ausgelöst
var _shake := 0.0
var _feet := FEET               # nach dem Layout
var _k := 1.0                   # Maßstab der unteren Gruppe auf kurzen Displays
var _inky_base := 1.0
var _idle_started := false
var _tap_guard := 0.0
var _next_drip := 0.0
var _next_sparkle := 0.0
var _pressing: Button
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	reduce_motion = bool(GameState.setting("reduce_motion"))
	_rng.randomize()
	_build()
	_layout()
	resized.connect(_layout)
	if intro_played:
		_finish(false)
		t = T_FLOW + FLOW_DONE + 1.0
	intro_played = true
	_next_drip = maxf(t, T_END) + _rng.randf_range(2.5, 4.5)
	_next_sparkle = maxf(t, T_END) + _rng.randf_range(1.0, 2.5)
	_apply()

# ------------------------------------------------------------------ Aufbau

func _tex(file: String) -> Texture2D:
	return load(TEX + file) as Texture2D

func _shader_mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/" + file)
	return m

func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = PAPER
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	stage = Node2D.new()
	stage.name = "Stage"
	add_child(stage)

	# 01 Papier, 02 Lasur, 03 Tinte, 04 Welt: ein Rechteck, ein Shader
	sheet = ColorRect.new()
	sheet.name = "Sheet"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = DESIGN
	sheet_mat = _shader_mat("title_ink.gdshader")
	sheet_mat.set_shader_parameter("paper", _tex("01_papier.png"))
	sheet_mat.set_shader_parameter("masks", _tex("titel_masken.png"))
	sheet_mat.set_shader_parameter("flow", _tex("titel_fluss.png"))
	sheet_mat.set_shader_parameter("world", _tex("titel_welt.png"))
	sheet.material = sheet_mat
	stage.add_child(sheet)

	sparkles = Sparkles.new()
	sparkles.name = "Sparkles"
	stage.add_child(sparkles)

	# 08 Lache: wächst von Inkys Füßen aus, die Rinnsale laufen danach
	puddle = Sprite2D.new()
	puddle.name = "Puddle"
	puddle.texture = _tex("titel_lache.png")
	puddle.centered = false
	puddle.offset = Vector2(316, 1968) - FEET
	puddle_mat = _shader_mat("title_wipe.gdshader")
	puddle_mat.set_shader_parameter("vertical", true)
	puddle_mat.set_shader_parameter("softness", 0.04)
	puddle.material = puddle_mat
	stage.add_child(puddle)

	# Inky aus den Animationen des Spiels, in der gewählten Farbe, mit Papierrand
	# (dieselben Bilder wie im Spiel, für die Größe hier feiner gerechnet:
	# tools/dev/make_title_inky.py)
	inky = InkySprite.build(INKY_HEIGHT, "", TEX + "inky")
	inky.name = "Inky"
	_inky_base = absf(inky.scale.y)
	var inky_mat := _shader_mat("title_inky.gdshader")
	inky_mat.set_shader_parameter("ink", Skins.color())
	inky_mat.set_shader_parameter("rim", PAPER)
	inky_mat.set_shader_parameter("rim_px", RIM_WIDTH / _inky_base)
	inky.material = inky_mat
	inky.stop()
	stage.add_child(inky)

	# Schein hinter dem Schriftzug, dann 06 und 07
	var glow := Sprite2D.new()
	glow.name = "Glow"
	glow.texture = _tex("titel_schein.png")
	glow.centered = false
	glow.position = Vector2(0, 100)
	glow.scale = Vector2(2, 2)
	glow_mat = _shader_mat("title_glow.gdshader")
	glow.material = glow_mat
	stage.add_child(glow)

	logo = Sprite2D.new()
	logo.name = "Logo"
	logo.texture = _tex("06_schrift_inkarus.png")
	logo.position = Vector2(85, 230) + logo.texture.get_size() * 0.5
	stage.add_child(logo)

	subline = Sprite2D.new()
	subline.name = "Subline"
	subline.texture = _tex("07_schrift_tales_of_ink.png")
	subline.centered = false
	subline.position = Vector2(345, 497)
	sub_mat = _shader_mat("title_wipe.gdshader")
	subline.material = sub_mat
	stage.add_child(subline)

	# Knöpfe: Tintenpillen, die aus der Lache tropfen
	lower = Node2D.new()
	lower.name = "Lower"
	stage.add_child(lower)
	trails = Trails.new()
	trails.name = "Trails"
	lower.add_child(trails)
	play_btn = _pill("Spielen", BTN1_Y, BTN1_SIZE, 66)
	play_btn.pressed.connect(_on_play)
	settings_btn = _pill("Einstellungen", BTN2_Y, BTN2_SIZE, 50)
	settings_btn.pressed.connect(_on_settings)

	# 09 Tropfen und alles, was spritzt, liegt obenauf
	drop = Sprite2D.new()
	drop.name = "Drop"
	drop.texture = _tex("09_tropfen.png")
	stage.add_child(drop)
	droplets = Droplets.new()
	droplets.name = "Droplets"
	stage.add_child(droplets)

func _pill(text: String, center_y: float, pill_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size = pill_size
	b.position = Vector2(-pill_size.x * 0.5, center_y - pill_size.y * 0.5)
	b.pivot_offset = pill_size * 0.5
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", font_size)
	var font := load(BUTTON_FONT) as Font
	if font != null:
		b.add_theme_font_override("font", font)
	var sb := StyleBoxFlat.new()
	sb.bg_color = INK
	sb.set_corner_radius_all(int(pill_size.y * 0.5))
	sb.corner_detail = 12
	sb.anti_aliasing_size = 2.0
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, sb)
	var rills := PillRills.new()
	rills.pill_size = pill_size
	rills.seed_value = int(center_y)
	rills.show_behind_parent = true
	b.add_child(rills)
	lower.add_child(b)
	_set_label_alpha(b, 0.0)
	return b

func _set_label_alpha(b: Button, a: float) -> void:
	var c := Color(PAPER, a)
	for state in ["font_color", "font_hover_color", "font_pressed_color",
			"font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(state, c)

## Auf die Bildschirmbreite skaliert, oben verankert. Reicht die Höhe nicht für
## Inky, Lache und Knöpfe (16:9), rückt die Vorlage bis TOP_SLACK nach oben und
## die untere Gruppe (Inky, Lache, Knöpfe) rückt verkleinert nach.
func _layout() -> void:
	var s := size.x / DESIGN.x
	if s <= 0.0:
		return
	var avail := size.y / s
	var need := FEET.y + LOWER_END + BOTTOM_MARGIN
	var top_shift := clampf(need - avail, 0.0, TOP_SLACK)
	avail += top_shift
	_k = clampf(remap(avail, need - 345.0, need, 0.8, 1.0), 0.8, 1.0)
	_feet = Vector2(FEET.x, minf(FEET.y, avail - BOTTOM_MARGIN - LOWER_END * _k))
	stage.scale = Vector2(s, s)
	stage.position = Vector2(0, -top_shift * s)
	stage.set_meta("home", stage.position)
	var sheet_h := maxf(DESIGN.y, avail + 8.0)
	sheet.size = Vector2(DESIGN.x, sheet_h)
	sheet_mat.set_shader_parameter("sheet_h", sheet_h)
	var short := _feet.y < FEET.y - 1.0
	sheet_mat.set_shader_parameter("flow_floor", _feet.y - 250.0 * _k)
	sheet_mat.set_shader_parameter("ink_floor", _feet.y - 150.0 * _k if short else 9000.0)
	puddle.position = _feet
	lower.position = _feet
	lower.scale = Vector2(_k, _k)
	_apply()

# ------------------------------------------------------------------ Ablauf

static func _u(time: float, start: float, length: float) -> float:
	return clampf((time - start) / length, 0.0, 1.0)

static func _back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)

func _process(delta: float) -> void:
	t += minf(delta, 0.05)
	_fire_marks()
	if not finished and t >= T_END:
		_finish(true)
	_apply()
	if finished:
		_idle()
	if _shake > 0.0:
		_shake = 0.0 if _shake < 0.3 else _shake * pow(0.00005, delta)
		var home: Vector2 = stage.get_meta("home", Vector2.ZERO)
		stage.position = home + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) \
				* _shake * stage.scale.x

func _mark(at: float) -> bool:
	if t < at or _marks.has(at):
		return false
	_marks[at] = true
	return true

func _fire_marks() -> void:
	if finished:
		return
	if _mark(T_DROP):
		SoundBank.play("title_drop")
	if _mark(T_BURST):
		SoundBank.play("title_burst")
		_kick(12.0)
		droplets.burst(IMPACT, 36, 1100.0, 2700.0, 6.0, 17.0, -PI, PI, 0.6, 1.1)
	if _mark(T_STAMP + STAMP_LEN * 0.55):
		_kick(6.0)
	if _mark(T_LAND):
		SoundBank.play("title_land")
		droplets.burst(_feet, 12, 260.0, 620.0, 4.0 * _k, 10.0 * _k, -PI * 0.95, -PI * 0.05, 0.35, 0.6)

func _kick(amount: float) -> void:
	if not reduce_motion:
		_shake = amount

## Stellt den Endzustand her. `natural`: die Animation ist durchgelaufen.
func _finish(natural: bool) -> void:
	finished = true
	skipped = not natural
	if t < T_END:
		t = T_END
	_shake = 0.0
	stage.position = stage.get_meta("home", Vector2.ZERO)

## Ein Tap vor dem Endzustand überspringt alles. Die Knöpfe nehmen erst
## danach Taps an, und nicht denselben, der übersprungen hat.
func _input(event: InputEvent) -> void:
	if finished:
		return
	var down := false
	if event is InputEventScreenTouch:
		down = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton:
		down = (event as InputEventMouseButton).pressed
	if down:
		_finish(false)
		droplets.clear()
		_tap_guard = t + 0.15
		_apply()
		get_viewport().set_input_as_handled()

func _apply() -> void:
	if sheet_mat == null:
		return
	# --- Tropfen fällt, wird schneller und länger
	var du := _u(t, T_DROP, T_BURST - T_DROP)
	drop.visible = t >= T_DROP and t < T_BURST
	if drop.visible:
		drop.position = Vector2(IMPACT.x, lerpf(-160.0, IMPACT.y - 70.0, du * du))
		drop.scale = Vector2(0.95 - 0.18 * du, 0.9 + 0.6 * du)

	# --- Klecks platzt auf, Lasur blendet ein, Welt formt sich, Tinte fließt weiter
	var bu := _u(t, T_BURST, BURST_LEN)
	sheet_mat.set_shader_parameter("burst", 1.12 * (1.0 - pow(1.0 - bu, 2.2)))
	sheet_mat.set_shader_parameter("lasur_a", smoothstep(T_BURST, T_BURST + 0.6, t))
	sheet_mat.set_shader_parameter("world_t", 1.3 * _u(t, T_WORLD, 0.6))
	var ft := clampf(t - T_FLOW, 0.0, FLOW_DONE)
	sheet_mat.set_shader_parameter("flow_r", FLOW_MAX * (1.0 - exp(-ft / FLOW_TAU)))
	var shift := Vector2.ZERO
	if not reduce_motion and PARALLAX_PX > 0.0:
		shift = Vector2(sin(t * 0.23), cos(t * 0.17) * 0.6) * PARALLAX_PX / Vector2(DESIGN.x, 1500.0)
	sheet_mat.set_shader_parameter("world_shift", shift)

	# --- Schriftzug: Stempel mit Überschwingen, Unterzeile schreibt sich, Schein atmet
	var su := _u(t, T_STAMP, STAMP_LEN)
	logo.visible = t >= T_STAMP
	var stamp := lerpf(1.55, 1.0, _back(su))
	logo.scale = Vector2(stamp, stamp)
	logo.modulate.a = clampf(su * 5.0, 0.0, 1.0)
	sub_mat.set_shader_parameter("wipe", _u(t, T_SUB, 0.6))
	glow_mat.set_shader_parameter("strength", smoothstep(T_GLOW, T_GLOW + 0.9, t))
	var breath := 0.5
	if not reduce_motion:
		breath = 0.5 - 0.5 * cos(TAU * (t - T_GLOW) / BREATH)
	glow_mat.set_shader_parameter("breath", breath)

	# --- Inky springt heraus: klein aus der Mitte, wächst im Flug, landet im Bogen
	inky.visible = t >= T_JUMP
	if inky.visible:
		var ju := _u(t, T_JUMP, JUMP_LEN)
		var start := IMPACT + Vector2(0, 40)
		var pos := start.lerp(_feet, ju)
		pos.y -= 420.0 * 4.0 * ju * (1.0 - ju) * (_feet.y - start.y) / (FEET.y - start.y)
		var grow := lerpf(0.12, 1.0, pow(ju, 0.8)) * _k * _inky_base
		var squash := 1.0
		if t >= T_LAND:
			var lt := t - T_LAND
			squash = 1.0 - 0.22 * exp(-9.0 * lt) * cos(22.0 * lt)
		inky.position = pos
		inky.scale = Vector2(grow * (1.0 + (1.0 - squash) * 0.6), grow * squash)
		InkySprite.face(inky, 1)
		if t < T_IDLE:
			_idle_started = false
			if ju < 0.34:
				_pose("jump", ju / 0.34)
			elif t < T_LAND:
				_pose("fall", fmod((t - T_JUMP) * 14.0 / 8.0, 1.0))
			else:
				_pose("land", (t - T_LAND) / (T_IDLE - T_LAND))
		elif not _idle_started:
			_idle_started = true
			inky.play("idle")

	# --- Lache: breitet sich mit Überschwingen aus, dann laufen die Rinnsale
	puddle.visible = t >= T_LAND
	var pu := _u(t, T_LAND, 0.25)
	var spread := maxf(0.02, _back(pu)) * _k
	puddle.scale = Vector2(spread, spread * (0.6 + 0.4 * pu))
	puddle_mat.set_shader_parameter("wipe", 0.5 + 0.5 * _u(t, T_LAND + 0.25, 0.5))

	# --- Knöpfe tropfen aus der Lache
	trails.set_state(
		_u(t, T_DRIP1, T_SWELL1 - T_DRIP1), _u(t, T_DRIP2, T_SWELL2 - T_DRIP2),
		t >= T_DRIP1, t >= T_DRIP2)
	_pill_state(play_btn, T_SWELL1, T_LABEL1, 0.0)
	_pill_state(settings_btn, T_SWELL2, T_LABEL2, 1.7)

func _pose(anim: String, progress: float) -> void:
	if not inky.sprite_frames.has_animation(anim):
		return
	if inky.animation != anim or inky.is_playing():
		inky.animation = anim
		inky.pause()
	var n := inky.sprite_frames.get_frame_count(anim)
	inky.frame = clampi(int(progress * n), 0, n - 1)

func _pill_state(b: Button, swell_at: float, label_at: float, phase: float) -> void:
	var u := _u(t, swell_at, label_at - swell_at)
	var sc := maxf(0.001, _back(u)) if t >= swell_at else 0.001
	if finished and not reduce_motion and b != _pressing:
		sc *= 1.0 + 0.011 * sin(t * 1.9 + phase)       # atmet ganz leicht
	if b != _pressing:
		b.scale = Vector2(sc, sc)
	_set_label_alpha(b, _u(t, label_at, LABEL_LEN))
	var open := t >= label_at + LABEL_LEN and t >= _tap_guard
	b.mouse_filter = Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE

## Ob ein Knopf Taps annimmt (seine Schrift steht).
func tappable(b: Button) -> bool:
	return b.mouse_filter == Control.MOUSE_FILTER_STOP

# ------------------------------------------------------------------ Ruhezustand

func _idle() -> void:
	# Alle 4 bis 7 Sekunden fällt ein Tropfen vom Klecks in die Lache.
	if t >= _next_drip:
		_next_drip = t + _rng.randf_range(4.0, 7.0)
		# (940, 1776) ist die Unterkante der ausgeflossenen Tinte rechts neben Inky
		var from := Vector2(940.0, minf(1776.0, _feet.y - 215.0 * _k))
		var to := _feet + Vector2(285.0, -22.0) * _k
		droplets.drip(from, to, 13.0 * _k, func() -> void: SoundBank.play("title_drip"))
	# Im Fenster funkelt vereinzelt ein Lichtpunkt.
	if not reduce_motion and t >= _next_sparkle:
		_next_sparkle = t + _rng.randf_range(2.6, 5.5)
		sparkles.flash(_rng, minf(1500.0, _feet.y - 700.0 * _k))

# ------------------------------------------------------------------ Knöpfe

func _squeeze(b: Button) -> void:
	_pressing = b
	SoundBank.play("ui_tap")
	var center := lower.position + (b.position + b.size * 0.5) * _k
	var half := b.size.x * 0.5 * _k
	droplets.burst(center + Vector2(-half, 0), 5, 200.0, 520.0, 4.0, 9.0, -PI * 0.95, -PI * 0.55, 0.3, 0.5)
	droplets.burst(center + Vector2(half, 0), 5, 200.0, 520.0, 4.0, 9.0, -PI * 0.45, -PI * 0.05, 0.3, 0.5)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(1.07, 0.84), 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _pressing = null)

func _on_play() -> void:
	_squeeze(play_btn)
	# Beim ersten Start erzählt die Bildfolge „intro“, wer Inky ist.
	if Story.seen("intro"):
		SceneFade.change_scene(WorldMap.SCENE)
	else:
		StorySequence.pending = "intro"
		StorySequence.next_scene = WorldMap.SCENE
		SceneFade.change_scene("res://scenes/ui/story_sequence.tscn")

func _on_settings() -> void:
	_squeeze(settings_btn)
	SettingsMenu.return_scene = SCENE
	SceneFade.change_scene("res://scenes/ui/settings_menu.tscn")

# ------------------------------------------------------------------ Bausteine

## Kurze Rinnsale an der Unterkante einer Tintenpille.
class PillRills:
	extends Node2D
	var pill_size := Vector2(600, 150)
	var seed_value := 1

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var x := pill_size.y * 0.5 + rng.randf_range(10.0, 50.0)
		while x < pill_size.x - pill_size.y * 0.5:
			var w := rng.randf_range(9.0, 15.0)
			var length := rng.randf_range(14.0, 46.0)
			var top := Vector2(x, pill_size.y - 8.0)
			var tip := Vector2(x, pill_size.y + length)
			draw_line(top, tip, TitleScreen.INK, w, true)
			draw_circle(tip, w * 0.62, TitleScreen.INK, true, -1.0, true)
			x += rng.randf_range(70.0, 190.0)

## Die zwei dicken Tropfen, die aus der Lache zu den Knöpfen laufen, und der
## Faden, den sie hinterlassen. Koordinaten relativ zu Inkys Füßen.
class Trails:
	extends Node2D
	var _a := 0.0
	var _b := 0.0
	var _show_a := false
	var _show_b := false

	func set_state(a: float, b: float, show_a: bool, show_b: bool) -> void:
		if a == _a and b == _b and show_a == _show_a and show_b == _show_b:
			return
		_a = a
		_b = b
		_show_a = show_a
		_show_b = show_b
		queue_redraw()

	func _run(from_y: float, to_y: float, u: float, x: float) -> void:
		var eased := u * u * (3.0 - 2.0 * u)
		var head := Vector2(x, lerpf(from_y, to_y, eased))
		draw_line(Vector2(x, from_y), head, TitleScreen.INK, 14.0, true)
		if u < 1.0:
			draw_circle(head, 30.0 - 6.0 * u, TitleScreen.INK, true, -1.0, true)

	func _draw() -> void:
		if _show_a:
			_run(40.0, TitleScreen.BTN1_Y, _a, -6.0)
		if _show_b:
			_run(TitleScreen.BTN1_Y + 60.0, TitleScreen.BTN2_Y, _b, 30.0)

## Tröpfchen: fliegen strahlenförmig weg und fallen im Bogen (Einschlag,
## Landung, Knopfdruck). Dazu der einzelne Tropfen, der im Ruhezustand vom
## Klecks in die Lache fällt, samt der Welle dort. Rechnet nur, solange
## etwas fliegt.
class Droplets:
	extends Node2D
	const GRAVITY := 2600.0
	var _parts: Array = []       # [pos, vel, radius, life, max_life]
	var _drip := {}              # {from, to, r, age, cb}
	var _ripple_at := Vector2.ZERO
	var _ripple := -1.0          # Alter der Welle, <0 = keine
	var _ripple_r := 1.0
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		set_process(false)

	func clear() -> void:
		_parts.clear()
		_drip = {}
		_ripple = -1.0
		queue_redraw()

	func burst(at: Vector2, count: int, v_min: float, v_max: float, r_min: float, r_max: float,
			a_min: float, a_max: float, life_min: float, life_max: float) -> void:
		for i in count:
			var ang := lerpf(a_min, a_max, (float(i) + _rng.randf()) / float(count))
			var vel := Vector2.from_angle(ang) * _rng.randf_range(v_min, v_max)
			var life := _rng.randf_range(life_min, life_max)
			_parts.append([at + vel * 0.02, vel, _rng.randf_range(r_min, r_max), life, life])
		set_process(true)

	## Ein Tropfen löst sich bei `from`, fällt nach `to` und schlägt dort Wellen.
	func drip(from: Vector2, to: Vector2, radius: float, on_land: Callable) -> void:
		if not _drip.is_empty():
			return                # nie zwei zugleich
		_drip = {"from": from, "to": to, "r": radius, "age": 0.0, "cb": on_land}
		set_process(true)

	func _process(delta: float) -> void:
		for p: Array in _parts:
			p[1].y += GRAVITY * delta
			p[0] += p[1] * delta
			p[3] -= delta
		_parts = _parts.filter(func(p: Array) -> bool: return p[3] > 0.0)
		if not _drip.is_empty():
			_drip["age"] += delta
			if _drip_pos().y >= _drip["to"].y:
				_ripple_at = _drip["to"]
				_ripple = 0.0
				_ripple_r = _drip["r"]
				var cb: Callable = _drip["cb"]
				_drip = {}
				burst(_ripple_at, 4, 120.0, 300.0, 3.0, 6.0, -PI * 0.8, -PI * 0.2, 0.25, 0.4)
				if cb.is_valid():
					cb.call()
		if _ripple >= 0.0:
			_ripple += delta
			if _ripple > 0.9:
				_ripple = -1.0
		if _parts.is_empty() and _drip.is_empty() and _ripple < 0.0:
			set_process(false)
		queue_redraw()

	const HANG := 0.7             # so lange schwillt der Tropfen, bevor er fällt

	func _drip_pos() -> Vector2:
		var fall := maxf(0.0, float(_drip["age"]) - HANG)
		var from: Vector2 = _drip["from"]
		return Vector2(lerpf(from.x, _drip["to"].x, minf(1.0, fall * 2.2)),
			from.y + 0.5 * GRAVITY * fall * fall)

	func _draw() -> void:
		for p: Array in _parts:
			var k := clampf(p[3] / p[4] * 2.5, 0.0, 1.0)
			draw_circle(p[0], p[2] * k, TitleScreen.INK, true, -1.0, true)
		if not _drip.is_empty():
			var age: float = _drip["age"]
			var r: float = _drip["r"] * minf(1.0, age / HANG)
			var pos := _drip_pos()
			var stretch := 1.0 + minf(0.8, maxf(0.0, age - HANG) * 2.4)
			draw_set_transform(pos, 0.0, Vector2(1.0, stretch))
			draw_circle(Vector2.ZERO, r, TitleScreen.INK, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		if _ripple >= 0.0:
			var u := _ripple / 0.9
			draw_set_transform(_ripple_at, 0.0, Vector2(1.0, 0.28))
			for ring in 2:
				var ru := clampf(u * 1.3 - 0.3 * float(ring), 0.0, 1.0)
				if ru > 0.0:
					draw_arc(Vector2.ZERO, _ripple_r * (1.5 + 5.0 * ru), 0.0, TAU, 28,
						Color(TitleScreen.PAPER, 0.75 * (1.0 - ru)), 5.0, true)
			draw_set_transform(Vector2.ZERO)

## Vereinzelte kleine Lichtpunkte im Fenster. Feste Stellen innerhalb des
## großen Kleckses; höchstens einer zugleich.
class Sparkles:
	extends Node2D
	const SPOTS: Array[Vector2] = [
		Vector2(600, 905), Vector2(720, 1010), Vector2(850, 1130), Vector2(505, 1215),
		Vector2(655, 1085), Vector2(790, 1290), Vector2(560, 1345), Vector2(700, 1190),
	]
	const LIFE := 0.9
	var _at := Vector2.ZERO
	var _age := -1.0

	func _ready() -> void:
		set_process(false)

	func flash(rng: RandomNumberGenerator, max_y: float) -> void:
		var pick: Array = SPOTS.filter(func(p: Vector2) -> bool: return p.y < max_y)
		if pick.is_empty() or _age >= 0.0:
			return
		_at = pick[rng.randi() % pick.size()]
		_age = 0.0
		set_process(true)

	func _process(delta: float) -> void:
		_age += delta
		if _age > LIFE:
			_age = -1.0
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		if _age < 0.0:
			return
		var k := sin(PI * _age / LIFE)
		var col := Color(1.0, 0.93, 0.72, 0.9 * k)
		var arm := 26.0 * k
		draw_line(_at - Vector2(arm, 0), _at + Vector2(arm, 0), col, 3.0, true)
		draw_line(_at - Vector2(0, arm * 1.3), _at + Vector2(0, arm * 1.3), col, 3.0, true)
		draw_circle(_at, 5.0 * k, Color(1, 1, 1, k), true, -1.0, true)
