class_name WorldMap
extends Control

## Die Karte: ein Ort, kein Menü. Zwei Ansichten in einer Szene:
##   Levelkarte — ein gewundener Tuschepfad durch die Landschaft der Welt,
##     ein Knoten pro Level mit seinen Sternen (drei, Lauf S2: zwei im Level mit dem offenen Blatt), Inky läuft den Pfad entlang.
##   Weltkarte  — alle fünf Welten als zusammenhängende Karte; gesperrte blass
##     mit ihrer Bedingung, noch nicht gebaute mit „noch nicht gebaut“.
## Bilder aus textures/map/ (Welten, Knoten, Pfadpunkte), Sterne aus
## textures/effects/.
## Von hier erreichbar: Skins, Notizen, Einstellungen.

const SCENE := "res://scenes/ui/world_map.tscn"
const NODE_GAP := 176.0
const MARGIN_TOP := 270.0
const MARGIN_BOTTOM := 440.0
const MIDDLE_ALPHA := 0.45
## Die Kleckse füllen ihr Bild unterschiedlich weit; so wirken alle Körper
## so groß wie vor dem Nachtrag.
const NODE_PX := 204.0
const NODE_PX_BOSS := 262.0
const NODE_PX_BONUS := 212.0
const DOT_PX := 36.0
const DOT_STEP := 27.0
const WORLD_PX := 340.0
const MAP_TEX := "res://textures/map/"
const WALK_MAX := 1.2
const WALK_PER_NODE := 0.24

## Von außen gesetzt, bevor die Szene geöffnet wird.
static var open_overview := false
## Ergebnis des gerade beendeten Levels: {"id", "before": [3 bool]} — die
## Karte lässt dann die neuen Sterne anfliegen und Inky weitergehen.
static var pending_result: Dictionary = {}

## Lauf Playtest: Beim Umschalten des Spielstands (Test-Modus) darf nichts vom
## einen in den anderen geraten.
static func reset_after_switch() -> void:
	pending_result = {}
	open_overview = false

var world := 1
var overview := false
var scroll: MapScroll
var canvas: MapCanvas
var world_canvas: OverviewCanvas
var inky: AnimatedSprite2D
var current_id := ""
var start_panel: Control
var start_title: Label
var start_button: Button
var header: Label
var head_paper: Panel
var star_label: Label
var hint: Label
var worlds_button: Button
var head: Control                # Kopfzeile, rückt in den sicheren Bereich
var bar: HBoxContainer
var _walk: Tween
var _walk_target := ""
var _busy_intro := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var pos: Dictionary = GameState.map_pos
	world = clampi(int(pos.get("world", 1)), 1, LevelCatalog.WORLD_COUNT)
	if LevelCatalog.ids_for_world(world).is_empty() or not LevelCatalog.world_unlocked(world):
		world = 1
	if not pending_result.is_empty():
		world = LevelCatalog.world_of(str(pending_result["id"]))
	overview = open_overview
	open_overview = false
	_build_chrome()
	SafeArea.watch(self, _apply_safe_area)
	if overview:
		_show_overview(false)
	else:
		_show_world(world)
		if not pending_result.is_empty():
			_play_result.call_deferred()
		elif world == PictureSheet.WORLD:
			_paint_pending.call_deferred()

# ---------------------------------------------------------------- Sicherer Bereich

const FLOORS := Vector4(52, 54, 14, 14)

## So weit rückt alles Antippbare und jede Schrift nach innen.
func safe_push() -> Vector4:
	return SafeArea.push(get_viewport_rect().size, FLOORS)

func _apply_safe_area() -> void:
	var by := safe_push()
	SafeArea.fit([head, start_panel, hint, bar], by)
	if world_canvas != null:
		SafeArea.fit([world_canvas], by)
		if not is_walking():
			world_canvas.place.call_deferred(inky, world)
	if canvas != null:
		_relayout()

## Baut die Levelkarte auf neue Maße um (Fenster oder Ränder haben sich geändert).
func _relayout() -> void:
	var view := get_viewport_rect().size
	if canvas.matches(view, safe_push()):
		return
	canvas.setup(world, view, safe_push())
	canvas.queue_redraw()
	if _walk != null and is_walking():
		_skip_walk()
	inky.position = canvas.stand_point(current_id)
	_center_on.call_deferred(current_id, false)

# ---------------------------------------------------------------- Bilder

static var _tex_cache: Dictionary = {}

## Hält Bilder fest, die in `_draw` gezeichnet werden (dort hält niemand eine
## Referenz, und ein frei gewordenes Bild erscheint als weiße Fläche).
static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D
	return _tex_cache[path]

static func node_tex(file: String) -> Texture2D:
	return tex(MAP_TEX + file + ".png")

## Stern 0 bis 2; der dritte (Tropfen) ist blau, wie am Level-Ende.
static func draw_star(ci: CanvasItem, c: Vector2, px: float, slot: int, full: bool) -> void:
	for i in 1 if full else 2:   # zweimal: klein ist der leere Stern sehr blass
		ci.draw_texture_rect(star_tex(slot, full), Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false)

static func star_tex(slot: int, full: bool) -> Texture2D:
	return tex(UiKit.EFFECT_TEX + UiKit.star_file(slot, full) + ".png")

## Die vier Formen der Pfadpunkte, der Reihe nach.
static func dot_tex(i: int) -> Texture2D:
	return node_tex("pfad_punkt_%d" % (posmod(i, 4) + 1))

## Lauf W1: Sichtbarer Teil (Alpha > 16 von 255) jedes Klecksbilds in seinem 200-px-Bild,
## für MapPages. tools/dev/w1_karte_view_test.gd prüft die Zahlen gegen die Bilder.
const NODE_BBOX := {
	"knoten_bonus_1": Rect2(53, 22, 128, 147),
	"knoten_bonus_2": Rect2(39, 23, 161, 148),
	"knoten_bonus_3": Rect2(25, 28, 148, 152),
	"knoten_bonus_5": Rect2(35, 28, 156, 122),
	"knoten_boss_1": Rect2(46, 45, 128, 127),
	"knoten_boss_2": Rect2(30, 48, 161, 144),
	"knoten_boss_3": Rect2(42, 29, 124, 140),
	"knoten_boss_5": Rect2(28, 40, 136, 121),
	"knoten_geschafft_1": Rect2(43, 20, 114, 174),
	"knoten_geschafft_2": Rect2(16, 59, 165, 130),
	"knoten_geschafft_3": Rect2(10, 49, 174, 124),
	"knoten_geschafft_4": Rect2(29, 16, 167, 134),
	"knoten_geschafft_5": Rect2(46, 6, 137, 161),
	"knoten_geschafft_6": Rect2(24, 16, 131, 166),
	"knoten_gesperrt_1": Rect2(43, 20, 114, 174),
	"knoten_gesperrt_2": Rect2(16, 59, 165, 130),
	"knoten_gesperrt_3": Rect2(10, 49, 174, 124),
	"knoten_gesperrt_4": Rect2(29, 16, 167, 131),
	"knoten_gesperrt_5": Rect2(46, 6, 137, 161),
	"knoten_gesperrt_6": Rect2(24, 16, 122, 166),
	"knoten_offen_1": Rect2(43, 20, 114, 174),
	"knoten_offen_2": Rect2(16, 59, 165, 130),
	"knoten_offen_3": Rect2(10, 49, 174, 124),
	"knoten_offen_4": Rect2(29, 16, 167, 131),
	"knoten_offen_5": Rect2(46, 6, 137, 161),
	"knoten_offen_6": Rect2(24, 16, 122, 166),
}

## Klecksform eines Levels: fest, in allen Zuständen dieselbe.
static func node_form(world: int, level: int) -> int:
	return (world * 5 + level * 7) % 6 + 1

## Bild des Abschluss- und des Bonusknotens: eines je Welt (knoten_boss_N,
## knoten_bonus_N; das Tuschebild, Welt 5, seit Lauf C mit eigenem Bild).
## Eine Welt ohne eigenes Bild (T1.0: Welt 4 „Regen“, die auch noch kein
## Abschluss- und kein Bonuslevel hat) nimmt das von Welt 1.
static func special_form(world: int) -> int:
	return world if ResourceLoader.exists(MAP_TEX + "knoten_boss_%d.png" % world) else 1

## Feste leichte Drehung in Grad, -12 bis 12.
static func node_turn(world: int, level: int) -> float:
	return float((world * 7 + level * 11) % 25 - 12)

## Schrift mit Papierrand, über jedem Grund lesbar.
static func draw_text(ci: CanvasItem, font: Font, at: Vector2, text: String, fs: int, color: Color) -> void:
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(UiKit.COLOR_PAPER, color.a))
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

# ---------------------------------------------------------------- Rahmen

func _build_chrome() -> void:
	head = Control.new()
	head.name = "Head"
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.z_index = 5
	add_child(head)
	head_paper = Panel.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.972, 0.952, 0.905, 0.88)
	paper.set_corner_radius_all(22)
	paper.shadow_color = Color(0, 0, 0, 0.16)
	paper.shadow_size = 5
	head_paper.add_theme_stylebox_override("panel", paper)
	head_paper.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head_paper.offset_top = 54
	head_paper.offset_bottom = 150
	head_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_paper)

	header = Label.new()
	header.add_theme_font_size_override("font_size", 38)
	header.add_theme_color_override("font_color", UiKit.COLOR_INK)
	header.add_theme_color_override("font_outline_color", UiKit.COLOR_PAPER)
	header.add_theme_constant_override("outline_size", 10)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = 64
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(header)

	star_label = Label.new()
	star_label.add_theme_font_size_override("font_size", 22)
	star_label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.75))
	star_label.add_theme_color_override("font_outline_color", UiKit.COLOR_PAPER)
	star_label.add_theme_constant_override("outline_size", 8)
	star_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	star_label.offset_top = 114
	star_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.star_before(star_label)
	head.add_child(star_label)

	worlds_button = UiKit.button("Welten", Vector2(170, 76), 26)
	worlds_button.name = "Worlds"
	worlds_button.position = Vector2(14, 52)
	worlds_button.pressed.connect(func() -> void: _show_overview(true))
	head.add_child(worlds_button)

	# Unten: Start-Feld (erscheint, wenn Inky auf einem Level steht), darunter
	# die drei Wege aus der Karte hinaus.
	start_panel = PanelContainer.new()
	start_panel.name = "StartPanel"
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(16)
	sb.content_margin_left = 26
	start_panel.add_theme_stylebox_override("panel", sb)
	start_panel.draw.connect(func() -> void:
		UiKit.paper_slip(start_panel, Rect2(Vector2.ZERO, start_panel.size), 0.5))
	start_panel.anchor_left = 0.5
	start_panel.anchor_right = 0.5
	start_panel.anchor_top = 1.0
	start_panel.anchor_bottom = 1.0
	start_panel.offset_left = -300
	start_panel.offset_right = 300
	start_panel.offset_top = -306
	start_panel.offset_bottom = -170
	start_panel.z_index = 6
	start_panel.visible = false
	add_child(start_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	start_panel.add_child(row)
	start_title = Label.new()
	start_title.add_theme_font_size_override("font_size", 26)
	start_title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	start_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	start_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(start_title)
	start_button = UiKit.button("Start", Vector2(230, 100), 36, true)
	start_button.name = "Start"
	start_button.pressed.connect(_start_level)
	row.add_child(start_button)

	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", UiKit.COLOR_INK)
	hint.add_theme_color_override("font_outline_color", UiKit.COLOR_PAPER)
	hint.add_theme_constant_override("outline_size", 8)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -214
	hint.offset_bottom = -176
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.z_index = 6
	add_child(hint)

	bar = HBoxContainer.new()
	bar.name = "Bar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -150
	bar.offset_bottom = -54
	bar.z_index = 6
	add_child(bar)
	for entry: Array in [["Skins", _open_skins], ["Notizen", _open_notes],
			["Einstellungen", _open_settings]]:
		var b := UiKit.button(entry[0], Vector2(224, 96), 28)
		b.name = entry[0]
		b.pressed.connect(entry[1])
		bar.add_child(b)

func _clear_views() -> void:
	if _walk != null:
		_walk.kill()
	for n in [scroll, world_canvas]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	scroll = null
	canvas = null
	world_canvas = null
	inky = null

static func _cover(tex_res: Texture2D, tint: Color) -> TextureRect:
	var r := UiKit.cover_background(tex_res, tint)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # das Bild ist größer als der Schirm
	return r

func _set_background(w: int) -> void:
	var old := get_node_or_null("Background")
	if old != null:
		remove_child(old)
		old.queue_free()
	var theme_res := load("res://themes/world_%d.tres" % w) as WorldTheme
	var bg: Control
	# Auf der Levelkarte liegt das Weltbild im Inhalt und scrollt mit (MapGround).
	if overview and theme_res != null and theme_res.background != null:
		bg = _cover(theme_res.background, theme_res.background_modulate)
	else:
		var solid := ColorRect.new()
		solid.color = theme_res.background_modulate if theme_res != null else UiKit.COLOR_PAPER
		solid.set_anchors_preset(Control.PRESET_FULL_RECT)
		solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg = solid
	bg.name = "Background"
	add_child(bg)
	move_child(bg, 0)

const OUTLINE_SHADER := "
shader_type canvas_item;
uniform vec4 paper : source_color;
void fragment() {
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float w = 6.2831853 * float(i) / 16.0;
		a = max(a, texture(TEXTURE, UV + vec2(cos(w), sin(w)) * 4.0 * TEXTURE_PIXEL_SIZE).a);
	}
	COLOR = vec4(paper.rgb, a);
}
"

## Papierrand um Inky: Die Knoten sind schwarz wie er.
static func _outline(spr: AnimatedSprite2D) -> void:
	var rim := AnimatedSprite2D.new()
	rim.name = "Rim"
	rim.sprite_frames = spr.sprite_frames
	rim.show_behind_parent = true
	rim.offset = spr.offset
	rim.centered = spr.centered
	var sh := Shader.new()
	sh.code = OUTLINE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("paper", UiKit.COLOR_PAPER)
	rim.material = mat
	spr.add_child(rim)
	var sync := func() -> void:
		rim.animation = spr.animation
		rim.frame = spr.frame
		rim.flip_h = spr.flip_h
	spr.frame_changed.connect(sync)
	spr.animation_changed.connect(sync)
	sync.call()

# ---------------------------------------------------------------- Levelkarte

func _show_world(w: int) -> void:
	_clear_views()
	overview = false
	world = w
	Music.play_world(w)
	SoundBank.set_world(w)
	_set_background(w)
	worlds_button.visible = true
	for l: Label in [header, star_label]:
		l.offset_left = 180.0      # neben dem Knopf „Welten“
	head_paper.offset_left = 206.0
	head_paper.offset_right = -26.0
	header.text = "Welt %d — %s" % [w, WorldInfo.name_of(w)]
	var stars := WorldInfo.stars_of(w)
	star_label.text = "%d von %d Sternen" % [stars.x, stars.y]
	hint.text = ""

	scroll = MapScroll.new()
	scroll.name = "MapScroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	move_child(scroll, 1)
	canvas = MapCanvas.new()
	canvas.name = "Canvas"
	canvas.map = self
	canvas.setup(w, get_viewport_rect().size, safe_push())
	scroll.set_content(canvas)
	scroll.tapped.connect(func(at: Vector2) -> void: canvas.tap(at))
	canvas.node_tapped.connect(_on_node_tapped)

	# Inky steht auf dem gemerkten Level, sonst auf dem ersten offenen.
	var pos: Dictionary = GameState.map_pos
	current_id = str(pos.get("level", ""))
	if not pending_result.is_empty():
		current_id = str(pending_result["id"])
	if not canvas.points.has(current_id) or not LevelCatalog.is_unlocked(current_id):
		current_id = LevelCatalog.frontier(w)
	inky = InkySprite.build(78.0)
	_outline(inky)
	inky.z_index = 3
	canvas.add_child(inky)
	inky.position = canvas.stand_point(current_id)
	_arrive(current_id, false)
	_center_on.call_deferred(current_id, false)

func _center_on(id: String, animate: bool) -> void:
	if scroll == null or canvas == null or not canvas.points.has(id):
		return
	var target: float = canvas.points[id].y - get_viewport_rect().size.y * 0.55
	scroll.glide_to(target, 0.35 if animate else 0.0)

func is_walking() -> bool:
	return _walk != null and _walk.is_valid() and _walk.is_running()

func _on_node_tapped(id: String) -> void:
	if _busy_intro:
		return
	# Ein zweiter Tap überspringt die Bewegung.
	if is_walking():
		_skip_walk()
		return
	if id == "":
		return
	if not LevelCatalog.is_unlocked(id):
		hint.text = "Erst das Level davor schaffen."
		SoundBank.play("reject")
		return
	hint.text = ""
	if id == current_id:
		_start_level()  # zweiter Tap auf denselben Knoten startet
		return
	walk_to(id)

## Inky läuft sichtbar den Pfad entlang, über alle Knoten dazwischen.
func walk_to(id: String) -> void:
	var route := canvas.route(current_id, id)
	if route.size() < 2:
		_arrive(id, true)
		return
	start_panel.visible = false
	_walk_target = id
	var step := minf(WALK_PER_NODE, WALK_MAX / float(route.size() - 1))
	InkySprite.play(inky, "run")
	_walk = create_tween()
	for i in range(1, route.size()):
		var from: Vector2 = route[i - 1]
		var to: Vector2 = route[i]
		_walk.tween_callback(func() -> void:
			InkySprite.face(inky, signi(int(to.x - from.x))))
		_walk.tween_property(inky, "position", to, step)
	_walk.tween_callback(func() -> void: _arrive(id, true))
	_center_on(id, true)

func _skip_walk() -> void:
	if _walk != null:
		_walk.kill()
	if _walk_target != "":
		inky.position = canvas.stand_point(_walk_target)
		_arrive(_walk_target, true)

func _arrive(id: String, remember: bool) -> void:
	_walk_target = ""
	current_id = id
	InkySprite.play(inky, "idle")
	if remember:
		GameState.set_map_pos(world, id)
	start_title.text = "%d  %s" % [LevelCatalog.number_of(id), LevelCatalog.name_of(id)]
	if LevelCatalog.type_of(id) == "boss":
		start_title.text = "Abschluss: " + LevelCatalog.name_of(id)
	elif LevelCatalog.type_of(id) == "bonus":
		start_title.text = "Bonus: " + LevelCatalog.name_of(id)
	start_panel.visible = true
	canvas.queue_redraw()

func _start_level() -> void:
	if current_id == "" or is_walking() or _busy_intro:
		return
	GameState.set_map_pos(world, current_id)
	PuzzleLevelScene.next_level_path = LevelCatalog.path_for(current_id)
	SceneFade.change_scene("res://scenes/puzzle/puzzle_level.tscn")

# ---------------------------------------------------------------- Rückkehr

## Lauf R1, Teil C: Malt alle noch nicht eingemalten Stücke des Bildes von Welt 5
## ein (`PictureSheet.paint_in`) und danach die Lichter `lights`. Der Merker
## „eingemalt“ steht im Spielstand und wird vor dem Malen gesetzt.
func _paint_world5(lights: PackedStringArray) -> void:
	if canvas == null or canvas.sheet == null:
		return
	await canvas.sheet.paint_in(GameState.unpainted_pieces(), lights, ObjectArt.reduced())

## Wer die Levelauswahl von Welt 5 ohne frisches Ergebnis öffnet (ein Level
## mittendrin verlassen, App neu gestartet), bekommt die Stücke, die noch fehlen,
## trotzdem eingemalt.
func _paint_pending() -> void:
	if canvas == null or canvas.sheet == null or GameState.unpainted_pieces().is_empty():
		return
	_busy_intro = true
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	await _paint_world5(canvas.sheet.hold_lights.duplicate())
	_busy_intro = false

## Nach einem geschafften Level: Die neuen Sterne fliegen an ihren Knoten,
## der Pfad zum nächsten Level zeichnet sich nach, Inky geht einen Schritt
## weiter.
func _play_result() -> void:
	var result := pending_result
	pending_result = {}
	var id := str(result["id"])
	if canvas == null or not canvas.points.has(id):
		return
	_busy_intro = true
	var before: Array = result.get("before", [false, false, false])
	var now := GameState.star_flags(id)
	canvas.star_override[id] = before
	canvas.queue_redraw()
	var nxt := LevelCatalog.next_id(id)
	var newly_open := nxt != "" and not bool(before[0])
	if newly_open:
		canvas.ink_hold = nxt
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	# Lauf R1, Teil C: Die neuen Stücke des Bildes werden eingemalt; ist die Träne
	# dieses Levels neu, leuchtet danach ihr Licht.
	if canvas != null and canvas.sheet != null:
		# Alle Lichter, die auf das Einmalen warten (neue Träne dieses Levels, oder
		# eine ältere, deren Stücke jetzt erst da sind).
		await _paint_world5(canvas.sheet.hold_lights.duplicate())
		if not is_inside_tree() or canvas == null:
			return
	for i in 3:
		if now[i] and not bool(before[i]):
			await _fly_star(id, i)
			if canvas == null:
				return
			var shown: Array = canvas.star_override[id].duplicate()
			shown[i] = true
			canvas.star_override[id] = shown
			canvas.queue_redraw()
	canvas.star_override.erase(id)
	var stars := WorldInfo.stars_of(world)
	star_label.text = "%d von %d Sternen" % [stars.x, stars.y]
	if newly_open:
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			canvas.ink_progress = v
			canvas.queue_redraw(), 0.0, 1.0, 0.5)
		await tw.finished
		canvas.ink_hold = ""
		canvas.ink_progress = 1.0
		canvas.queue_redraw()
	if bool(result.get("secret_new", false)) and canvas.bonus_visible():
		canvas.bonus_progress = 0.0
		canvas.queue_redraw()
		_center_on(canvas.bonus_from, true)
		var tb := create_tween()
		tb.tween_method(func(v: float) -> void:
			canvas.bonus_progress = v
			canvas.queue_redraw(), 0.0, 1.0, 0.9)
		await tb.finished
		SoundBank.play("secret")
		canvas.bonus_progress = 1.0
		canvas.queue_redraw()
	_busy_intro = false
	if nxt != "" and LevelCatalog.is_unlocked(nxt):
		walk_to(nxt)
	elif LevelCatalog.type_of(id) == "boss":
		hint.text = "Welt geschafft!"
		if not bool(before[0]):
			_show_world_done(world)

## Weiches goldenes Leuchten aus Ringen (kein Shader, deterministisch).
static func draw_glow(ci: CanvasItem, c: Vector2, radius: float, strength: float) -> void:
	var gold := Color(0.95, 0.78, 0.22)
	var rings := 14
	for i in rings:
		var f := 1.0 - float(i) / float(rings)
		ci.draw_circle(c, radius * f, Color(gold, strength * 0.16))
	ci.draw_circle(c, radius * 0.14, Color(1.0, 0.93, 0.6, minf(1.0, strength * 1.6)))

# ---------------------------------------------------------------- Abschluss

## Abschlussmoment einer Welt: einmal, direkt nachdem das Abschlusslevel zum
## ersten Mal geschafft ist. Seit Runde 5 erzählt das eine Bildfolge
## (`welt1`, `welt2`, ..., `finale`); nach dem Finale, dem Abschlusslevel der
## letzten Welt, folgt der Abspann. Eine Welt, deren Folge es noch nicht gibt,
## endet still.
func _show_world_done(w: int) -> void:
	if has_node("WorldDone"):
		return
	var id := LevelCatalog.boss_of(w)
	var name := Story.sequence_after(id)
	var last := LevelCatalog.is_finale(id)
	if name == "":
		if last:
			_show_credits()
		return
	SoundBank.play("world_done")
	var seq := StorySequence.play(self, name)
	seq.name = "WorldDone"
	seq.finished.connect(func() -> void:
		# Lauf S1, Strang 4: Mit der Bildfolge am Ende von Welt 3 wird der Frosch
		# frei; sein Wechsel läuft hier, nach der Bildfolge (und zeigt, was sonst
		# noch ungezeigt ist).
		await SkinReveal.show_pending(self, name)
		if last:
			_show_credits()
		else:
			_show_overview(true))

## Abspann nach dem Finale: ruhig, ohne Jubel. Sterne, gefundene Fetzen und
## was noch fehlt.
func _show_credits() -> void:
	if has_node("Credits"):
		return
	var shade := UiKit.menu_background()
	shade.name = "Credits"
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 40
	add_child(shade)
	Music.hold_quiet(shade)   # Abspann: Musik der Welt, 6 dB leiser
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 26)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 60
	col.offset_right = -60
	col.offset_top = 120
	col.offset_bottom = -120
	shade.add_child(col)
	SafeArea.watch(shade, func() -> void:
		SafeArea.fit([col], SafeArea.push(SafeArea.view_of(col), Vector4(120, 120, 60, 60))))
	var total := LevelCatalog.max_stars_total()
	var bonus_open := 0
	var bonus_all := 0      # gezählt wird, was es gibt
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		if LevelCatalog.bonus_of(w) != "":
			bonus_all += 1
			if GameState.has_secret(w):
				bonus_open += 1
	var scraps := Story.found_count()
	var all_scraps := Story.total_count()
	var missing := PackedStringArray()
	if scraps < all_scraps:
		missing.append("%d Fetzen der Seite fehlen noch." % (all_scraps - scraps))
	if bonus_open < bonus_all:
		missing.append("%d geheime Ausgänge sind unentdeckt." % (bonus_all - bonus_open))
	if GameState.total_stars() < total:
		missing.append("%d Sterne sind noch offen." % (total - GameState.total_stars()))
	if missing.is_empty():
		missing.append("Die Seite ist vollständig.")
	var lines: Array = [
		["Inkarus", 46, 1.0],
		["Ende. Diesmal von ihm selbst.", 26, 0.8],
		["%d von %d Sternen" % [GameState.total_stars(), total], 26, 0.9],
		["%d von %d Fetzen" % [scraps, all_scraps], 26, 0.9],
		["
".join(missing), 22, 0.65],
	]
	for line: Array in lines:
		var label := Label.new()
		label.text = str(line[0])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", int(line[1]))
		label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, float(line[2])))
		col.add_child(label)
	var ok := UiKit.button("Zur Karte", Vector2(380, 100), 32, true)
	ok.name = "CreditsOk"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)
	ok.pressed.connect(shade.queue_free)
	shade.modulate.a = 0.0
	create_tween().tween_property(shade, "modulate:a", 1.0, 0.6)

func _fly_star(id: String, slot: int) -> void:
	var star := MapCanvas.Star.new()
	star.slot = slot
	star.px = MapCanvas.PIC_STAR if canvas.is_picture() else 42.0
	star.z_index = 8
	canvas.add_child(star)
	var target := canvas.star_point(id, slot)
	star.position = Vector2(360.0, scroll.scroll_vertical + get_viewport_rect().size.y * 0.42)
	star.scale = Vector2(3.2, 3.2)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(star, "position", target, 0.42) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(star, "scale", Vector2.ONE, 0.42)
	await tw.finished
	SoundBank.play("star")
	star.queue_free()

# ---------------------------------------------------------------- Weltkarte

func _show_overview(from_world: bool) -> void:
	_clear_views()
	overview = true
	Music.play_menu()
	_set_background(1)
	worlds_button.visible = false
	for l: Label in [header, star_label]:
		l.offset_left = 0.0
	head_paper.offset_left = 190.0
	head_paper.offset_right = -190.0
	start_panel.visible = false
	header.text = "Weltkarte"
	star_label.text = "%d Sterne" % GameState.total_stars()
	hint.text = ""
	world_canvas = OverviewCanvas.new()
	world_canvas.name = "Overview"
	world_canvas.map = self
	world_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	SafeArea.fit([world_canvas], safe_push())
	add_child(world_canvas)
	move_child(world_canvas, 1)
	world_canvas.world_tapped.connect(_on_world_tapped)
	inky = InkySprite.build(84.0)
	_outline(inky)
	inky.z_index = 3
	world_canvas.add_child(inky)
	world_canvas.place.call_deferred(inky, world)
	if from_world:
		SoundBank.play("ui_tap")

func _on_world_tapped(w: int) -> void:
	if is_walking():
		return
	if LevelCatalog.ids_for_world(w).is_empty():
		hint.text = "Welt %d ist noch nicht gebaut." % w
		SoundBank.play("reject")
		return
	if not LevelCatalog.world_unlocked(w):
		var block := LevelCatalog.blocking_world(w)
		hint.text = "Schaffe erst das Abschlusslevel von Welt %d." % block
		SoundBank.play("reject")
		return
	if w == world:
		_enter_world(w)
		return
	# Inky läuft zur Welt, dann fährt die Ansicht in deren Levelkarte.
	var from := inky.position
	var to := world_canvas.stand_point(w)
	InkySprite.play(inky, "run")
	InkySprite.face(inky, signi(int(to.x - from.x)))
	_walk = create_tween()
	_walk.tween_property(inky, "position", to, minf(WALK_MAX, 0.5 * absf(float(w - world))))
	_walk.tween_callback(func() -> void: _enter_world(w))

func _enter_world(w: int) -> void:
	world = w
	GameState.set_map_pos(w, LevelCatalog.frontier(w))
	var tw := create_tween()
	tw.tween_property(world_canvas, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void: _show_world(w))

# ---------------------------------------------------------------- Wege hinaus

func _open_skins() -> void:
	SceneFade.change_scene("res://scenes/ui/skin_select.tscn")

func _open_notes() -> void:
	var panel := NotesPanel.new()
	panel.z_index = 20
	add_child(panel)

func _open_settings() -> void:
	SettingsMenu.return_scene = SCENE
	SceneFade.change_scene("res://scenes/ui/settings_menu.tscn")

# ================================================================ Levelkarte

## Die gezeichnete Levelkarte einer Welt. Höher als der Bildschirm, scrollt
## vertikal; Level 1 liegt unten, der Weg führt nach oben.
class MapCanvas:
	extends Control

	signal node_tapped(id: String)

	var map: WorldMap
	var world := 1
	var ids: PackedStringArray = PackedStringArray()
	var points: Dictionary = {}       # id -> Vector2
	var bonus_id := ""
	var bonus_from := ""
	var star_override: Dictionary = {}  # id -> [3 bool], während Sterne anfliegen
	var ink_hold := ""                  # Segment zu diesem Level zeichnet sich gerade nach
	var ink_progress := 1.0
	var bonus_progress := 1.0           # Abzweig zum Bonuslevel zeichnet sich nach
	var ground: MapGround
	## Lauf W1: die Heftseiten unter den Klecksen (nur Welten mit `map_pages`).
	var pages: MapPages
	## Welt 3 (Lauf T4 B3): die Leine mit einem Kranich je geschafftem Raum.
	var crane_line: CraneLine
	## Welt 5 (Lauf T5, 4.1): das Blatt mit dem Bild aus den Strichen statt des
	## Pfads. Die Knoten sind klein und sitzen am Rand der Felder.
	var sheet: PictureSheet
	var _made_for := []

	## Welt 5: Das Blatt ist die Karte (kein Pfad, kein Weltbild dahinter).
	func is_picture() -> bool:
		return world == PictureSheet.WORLD

	## Maße der kleinen Knoten in Welt 5 (Schirmpixel).
	const PIC_NODE := 60.0
	const PIC_NODE_BOSS := 76.0
	const PIC_NODE_BONUS := 62.0
	const PIC_STAR := 24.0
	const PIC_STAR_GAP := 22.0

	func matches(view: Vector2, by: Vector4) -> bool:
		return _made_for == [view, by]

	## `by`: so weit rücken Kopfzeile und Leiste nach innen; Anfang und Ende des
	## Pfads lassen sich damit immer frei scrollen.
	func setup(p_world: int, view: Vector2, by: Vector4) -> void:
		world = p_world
		_made_for = [view, by]
		points.clear()
		ids = LevelCatalog.path_ids(world)
		if is_picture():
			_setup_picture(view, by)
			return
		if sheet != null:
			sheet.queue_free()
			sheet = null
		var below := MARGIN_BOTTOM + by.y
		var height := maxf(view.y, MARGIN_TOP + by.x + below + NODE_GAP * float(ids.size() - 1))
		custom_minimum_size = Vector2(view.x, height)
		size = custom_minimum_size
		var theme_res := load("res://themes/world_%d.tres" % world) as WorldTheme
		if theme_res != null:
			if ground == null:
				ground = MapGround.new()
				ground.name = "Ground"
				ground.show_behind_parent = true
				add_child(ground)
			ground.setup(world, theme_res, custom_minimum_size, MIDDLE_ALPHA)
			# Lauf W1: Heftseiten unter den Klecksen (über dem Untergrund, unter allem Gezeichneten).
			if theme_res.map_pages and pages == null:
				pages = MapPages.new()
				pages.name = "Pages"
				pages.show_behind_parent = true
				add_child(pages)
		for i in ids.size():
			var y := height - below - NODE_GAP * float(i)
			var x := view.x * 0.5 + sin(float(i) * 1.05 + float(world)) * view.x * 0.27
			points[ids[i]] = Vector2(x, y)
		# Der Abzweig zum Bonuslevel hängt an dem Level mit dem geheimen Ausgang.
		bonus_id = LevelCatalog.bonus_of(world)
		if bonus_id != "":
			bonus_from = _secret_level()
			if bonus_from != "" and points.has(bonus_from):
				var base: Vector2 = points[bonus_from]
				var side := -1.0 if base.x > view.x * 0.5 else 1.0
				points[bonus_id] = Vector2(clampf(base.x + side * 230.0, 90.0, view.x - 90.0),
					base.y - 70.0)
		if pages != null:
			var contents := {}
			for id: String in points:
				contents[id] = content_points(id)
			pages.setup(ids, bonus_id, bonus_from, points, contents, view.x)
		if world == CraneLine.WORLD:
			if crane_line == null:
				crane_line = CraneLine.new()
				add_child(crane_line)
			crane_line.setup(LevelCatalog.ids_for_world(world), points, view.x)

	## Welt 5: Das Blatt (1290 x 4400) in voller Breite des Schirms, Start unten;
	## Platz darüber für die Kopfzeile und darunter für Startleiste und Knöpfe. Die
	## Knoten sitzen fest neben den Stücken ihres Levels (`PictureSheet.node_points`,
	## berechnet von tools/dev/bild_knoten.py): Sie bleiben, wo sie sind, wenn das
	## Bild wächst, und verdecken nichts Wichtiges.
	func _setup_picture(view: Vector2, by: Vector4) -> void:
		var top := MARGIN_TOP + by.x
		var below := MARGIN_BOTTOM + by.y
		var k := view.x / PictureSheet.sheet_size().x
		if sheet == null:
			sheet = PictureSheet.new()
			sheet.name = "Sheet"
			sheet.show_behind_parent = true
			# Beim Zurückkehren malt `WorldMap` neue Stücke ein: bis dahin bleiben sie weg.
			sheet.hold_unpainted = true
			# Lichter warten genauso, bis ihre Stücke da sind (Lauf S2, B1).
			sheet.hold_lights = sheet.pending_lights()
			var res := WorldMap.pending_result
			if not res.is_empty() and str(res["id"]).begins_with("w05_"):
				var before: Array = res.get("before", [false, false, false])
				var lv := str(res["id"])
				if not bool(before[2]) and bool(GameState.star_flags(lv)[2]) and not sheet.hold_lights.has(lv) \
						and PictureSheet.lights_for(GameState.piece_ids()).has(lv):
					sheet.hold_lights.append(lv)
			add_child(sheet)
		sheet.margin_top = top / k
		sheet.margin_bottom = below / k
		sheet.setup(view.x)
		sheet.position = Vector2(0.0, top)
		var height := top + sheet.height() + below
		custom_minimum_size = Vector2(view.x, height)
		size = custom_minimum_size
		if ground != null:
			ground.queue_free()
			ground = null
		bonus_id = LevelCatalog.bonus_of(world)
		var at := PictureSheet.node_points()
		for id in LevelCatalog.ids_for_world(world):
			if at.has(id):
				points[id] = Vector2(at[id].x * k, top + at[id].y * k)
		if bonus_id != "":
			bonus_from = _secret_level()

	func _secret_level() -> String:
		for id in ids:
			var m := LevelManifest.load_from_file(LevelCatalog.path_for(id))
			for path in m.room_paths:
				var d := PuzzleLevelData.load_from_file(path)
				if d.secret_cell.x >= 0:
					return id
		return ""

	func bonus_visible() -> bool:
		return bonus_id != "" and points.has(bonus_id) and LevelCatalog.bonus_shown(world)

	func stand_point(id: String) -> Vector2:
		return points[id] + Vector2(0, 30)

	## Plätze der Sterne unter einem Knoten: drei, oder zwei ohne Stern „sparsam“
	## (Lauf S2, B2). Die Sterne stehen mittig, der Platz 1 fällt weg.
	func star_slots(id: String) -> Array[int]:
		var out: Array[int] = [0, 2]
		if LevelCatalog.has_thrifty(id):
			out.insert(1, 1)
		return out

	func star_point(id: String, slot: int) -> Vector2:
		var slots := star_slots(id)
		var dx := (float(maxi(slots.find(slot), 0)) - float(slots.size() - 1) * 0.5)
		if is_picture():
			var r := PIC_NODE_BOSS * 0.5 if LevelCatalog.type_of(id) == "boss" else PIC_NODE * 0.5
			return points[id] + Vector2(dx * PIC_STAR_GAP, r + 8.0 + PIC_STAR * 0.5)
		var drop: float = {"boss": 112.0, "bonus": 88.0}.get(LevelCatalog.type_of(id), 70.0)   # unter den Tropfen
		return points[id] + Vector2(dx * 32.0, drop)

	## Lauf W1: Eckpunkte alles Sichtbaren eines Levels (relativ zur Mitte des Klecks), im
	## größten möglichen Zustand: der Klecks in allen drei Bildern (offen, geschafft,
	## gesperrt) mit der vollen Drehung, die Zahl, alle drei Sterne und Inky. Der
	## Haken und das Schloss sind im Bild des Klecks.
	func content_points(id: String) -> PackedVector2Array:
		var out := PackedVector2Array()
		var number := LevelCatalog.number_of(id)
		var kind := LevelCatalog.type_of(id)
		var form := WorldMap.node_form(world, number)
		var px := NODE_PX
		var files: Array[String] = ["knoten_gesperrt", "knoten_offen", "knoten_geschafft"]
		match kind:
			"boss":
				files = ["knoten_boss"]
				form = WorldMap.special_form(world)
				px = NODE_PX_BOSS
			"bonus":
				files = ["knoten_bonus"]
				form = WorldMap.special_form(world)
				px = NODE_PX_BONUS
		var turn := deg_to_rad(WorldMap.node_turn(world, number))
		for file in files:
			var bb: Rect2 = WorldMap.NODE_BBOX.get("%s_%d" % [file, form], Rect2(0, 0, 200, 200))
			var k := px / 200.0
			_add_rect(out, Rect2((bb.position - Vector2(100, 100)) * k, bb.size * k), turn)
		if kind == "normal":
			_add_rect(out, Rect2(-24, -20, 48, 40), 0.0)      # die Zahl
		var p: Vector2 = points[id]
		for s in [0, 1, 2]:
			_add_rect(out, Rect2(star_point(id, s) - p - Vector2(21, 21), Vector2(42, 42)), 0.0)
		# Inky samt Papierrand (4 px): Bild 96 px, Figur 78 px hoch, Füße auf dem Standpunkt.
		var meta := InkySprite.read_meta(Skins.DEFAULT_ANIM_DIR)
		var sc := 78.0 / float(meta.get("char_h", 96))
		var fw := float(meta.get("frame_w", 96)) * sc
		var fh := float(meta.get("frame_h", 96)) * sc
		var feet := stand_point(id) - p
		_add_rect(out, Rect2(feet.x - fw * 0.5 - 4.0, feet.y - fh - 4.0, fw + 8.0, fh + 8.0), 0.0)
		return out

	static func _add_rect(into: PackedVector2Array, r: Rect2, rot: float) -> void:
		for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			into.append((c as Vector2).rotated(rot))

	func _radius(id: String) -> float:
		if is_picture():
			return (PIC_NODE_BOSS if LevelCatalog.type_of(id) == "boss" else PIC_NODE) * 0.5
		return 50.0 if LevelCatalog.type_of(id) == "boss" else 36.0

	## Standpunkte entlang des Pfads von `from_id` nach `to_id`.
	func route(from_id: String, to_id: String) -> Array:
		var out: Array = []
		var a := ids.find(from_id)
		var b := ids.find(to_id)
		if from_id == bonus_id:
			out.append(stand_point(bonus_id))
			a = ids.find(bonus_from)
		if a < 0 or (b < 0 and to_id != bonus_id):
			return [stand_point(to_id)]
		var end := b if to_id != bonus_id else ids.find(bonus_from)
		var step := 1 if end >= a else -1
		var i := a
		while true:
			out.append(stand_point(ids[i]))
			if i == end:
				break
			i += step
		if to_id == bonus_id:
			out.append(stand_point(bonus_id))
		return out

	func tap(at: Vector2) -> void:
		node_tapped.emit(node_at(at))

	func node_at(pos: Vector2) -> String:
		var best := ""
		var best_d := INF
		for id: String in points:
			if id == bonus_id and not bonus_visible():
				continue
			var d := pos.distance_to(points[id])
			if d <= _radius(id) + (14.0 if is_picture() else 26.0) and d < best_d:
				best = id
				best_d = d
		return best

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if pages != null:
			pages.set_bonus_shown(bonus_visible())
			pages.refresh_locks()
		if is_picture():
			for id: String in points:
				if id == bonus_id and not bonus_visible():
					continue
				_draw_node(id)
			return
		_draw_light()
		# Pfad: offene Strecke in Tintenpunkten, der Rest blass
		for i in range(1, ids.size()):
			var a: Vector2 = points[ids[i - 1]]
			var b: Vector2 = points[ids[i]]
			var open := LevelCatalog.is_unlocked(ids[i])
			var amount := 1.0
			if ids[i] == ink_hold:
				amount = ink_progress
			_draw_segment(a, b, i, open, amount)
		if bonus_visible():
			_draw_segment(points[bonus_from], points[bonus_id], 99, true, bonus_progress)
		for id: String in points:
			if id == bonus_id and (not bonus_visible() or bonus_progress < 1.0):
				continue
			_draw_node(id)
		if secret_hint_visible():
			_draw_tear(points[bonus_from], _radius(bonus_from))

	## Leiser Hinweis (Runde 5, Teil C): Ist das Abschlusslevel geschafft und
	## der geheime Ausgang noch nicht gefunden, hat der Knoten des Levels mit
	## dem Ausgang eine kleine Risskante. Kein Text, kein Pfeil.
	func secret_hint_visible() -> bool:
		if bonus_from == "" or not points.has(bonus_from) or GameState.has_secret(world):
			return false
		var boss := LevelCatalog.boss_of(world)
		return boss != "" and GameState.is_solved(boss)

	func _draw_tear(p: Vector2, r: float) -> void:
		var ink := UiKit.COLOR_INK
		var side := 1.0 if p.x < 360.0 else -1.0
		var a0 := (-0.5 if side > 0.0 else PI - 0.5)
		var pts := PackedVector2Array()
		for k in 7:
			var ang := a0 + 1.0 * float(k) / 6.0
			var rr := r + (2.0 if k % 2 == 0 else 11.0)
			pts.append(p + Vector2.from_angle(ang) * rr)
		for k in 7:
			var ang2 := a0 + 1.0 * float(6 - k) / 6.0
			pts.append(p + Vector2.from_angle(ang2) * (r - 3.0))
		draw_colored_polygon(pts, Color(0.93, 0.91, 0.86))
		draw_polyline(pts.slice(0, 7), Color(ink, 0.75), 2.5, true)

	func _curve(a: Vector2, b: Vector2, seed_i: int) -> PackedVector2Array:
		var mid := a.lerp(b, 0.5) + Vector2(WallPainter._hs(seed_i, world, 3) * 46.0, 0)
		var pts := PackedVector2Array()
		var n := 14
		for k in n + 1:
			var t := float(k) / float(n)
			var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			p += Vector2(WallPainter._hs(seed_i, k, 7), WallPainter._hs(k, seed_i, 9)) * 2.2
			pts.append(p)
		return pts

	func _draw_segment(a: Vector2, b: Vector2, seed_i: int, open: bool, amount: float) -> void:
		var pts := _curve(a, b, seed_i)
		var total := 0.0
		for k in range(1, pts.size()):
			total += pts[k - 1].distance_to(pts[k])
		var n := maxi(2, int(round(total / DOT_STEP)))
		var px := Vector2(DOT_PX, DOT_PX)
		for i in range(1, n):
			var t := float(i) / float(n)
			var p := _along(pts, total * t)
			if p.distance_to(a) < 44.0 or p.distance_to(b) < 44.0:
				continue  # unter den Knoten
			if _on_stars(p, a) or _on_stars(p, b):
				continue
			var inked := open and t <= amount + 0.001
			# leicht aus der Linie versetzt, immer gleich
			p += Vector2(WallPainter._hs(seed_i, i, 21), WallPainter._hs(i, seed_i, 23)) * 4.0
			draw_texture_rect(WorldMap.dot_tex(seed_i + i), Rect2(p - px * 0.5, px), false,
				Color(1, 1, 1, 0.95 if inked else 0.25))

	## Bei den Sternen unter einem Knoten setzt der Pfad aus.
	func _on_stars(p: Vector2, node: Vector2) -> bool:
		return absf(p.x - node.x) < 60.0 and p.y > node.y + 38.0 and p.y < node.y + 94.0

	func _along(pts: PackedVector2Array, dist: float) -> Vector2:
		for k in range(1, pts.size()):
			var d := pts[k - 1].distance_to(pts[k])
			if dist <= d:
				return pts[k - 1].lerp(pts[k], dist / maxf(d, 0.001))
			dist -= d
		return pts[pts.size() - 1]

	func _draw_node(id: String) -> void:
		var p: Vector2 = points[id]
		var open := LevelCatalog.is_unlocked(id)
		var kind := LevelCatalog.type_of(id)
		var done := GameState.is_solved(id)
		var number := LevelCatalog.number_of(id)
		var form := WorldMap.node_form(world, number)
		# Schloss, Haken und Gesicht sind im Bild: dort nur halb so weit drehen.
		var turn := WorldMap.node_turn(world, number) * 0.5
		var file := "knoten_gesperrt"
		var px := NODE_PX if not is_picture() else PIC_NODE
		var tint := Color.WHITE
		match kind:
			"boss":
				file = "knoten_boss"
				form = WorldMap.special_form(world)
				px = NODE_PX_BOSS if not is_picture() else PIC_NODE_BOSS
				tint.a = 1.0 if open else 0.4
			"bonus":
				file = "knoten_bonus"
				form = WorldMap.special_form(world)
				px = NODE_PX_BONUS if not is_picture() else PIC_NODE_BONUS
			_:
				if open:
					file = "knoten_geschafft" if done else "knoten_offen"
					if not done:
						turn *= 2.0
		draw_set_transform(p, deg_to_rad(turn))
		draw_texture_rect(WorldMap.node_tex("%s_%d" % [file, form]),
			Rect2(-Vector2(px, px) * 0.5, Vector2(px, px)), false, tint)
		draw_set_transform(Vector2.ZERO)
		if kind == "normal" and open:
			var font := load(UiKit.BUTTON_FONT) as Font
			var fs := 34 if not is_picture() else 22
			var label := str(number)
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, p + Vector2(-w * 0.5, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.COLOR_PAPER if done else UiKit.COLOR_INK)
		# die Sterne darunter (drei; zwei im Level mit dem offenen Blatt)
		var flags: Array = star_override.get(id, GameState.star_flags(id))
		if not open:
			return
		for s in star_slots(id):
			WorldMap.draw_star(self, star_point(id, s), 42.0 if not is_picture() else PIC_STAR, s, bool(flags[s]))

	## Das goldene Leuchten am Ende des Weges (Runde 5, E2): von Anfang an
	## da, mit jedem geschafften Level der Welt größer und kräftiger.
	func _draw_light() -> void:
		var boss := LevelCatalog.boss_of(world)
		if boss == "" or not points.has(boss):
			return
		var done := 0
		for id in ids:
			if GameState.is_solved(id):
				done += 1
		var t := float(done) / maxf(1.0, float(ids.size()))
		WorldMap.draw_glow(self, (points[boss] as Vector2) + Vector2(0, -120.0), 90.0 + 170.0 * t, 0.16 + 0.34 * t)

	class Star:
		extends Node2D
		var slot := 0
		var px := 42.0
		func _ready() -> void:
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		func _draw() -> void:
			WorldMap.draw_star(self, Vector2.ZERO, px, slot, true)

# ================================================================ Weltkarte

## Übersicht über alle Welten als eine zusammenhängende Karte: Welt 1 unten,
## der Weg führt nach oben. Gesperrte Welten sind blass und nennen ihre
## Bedingung.
class OverviewCanvas:
	extends Control

	signal world_tapped(world: int)

	var map: WorldMap
	var _press := Vector2.ZERO
	var _pressed := false

	## Oberste Welt so weit unter der Kopfzeile, unterste so weit über der Leiste.
	const TOP := 322.0
	const BOTTOM := 426.0
	## Abstand zweier Welten, ab dem alles in voller Größe steht. Auf kurzen
	## Schirmen (16:9) liegen fünf Welten enger: Dann werden Bilder, Abstände und
	## Trefferflächen gemeinsam kleiner (`zoom`), die Schrift bleibt gleich groß.
	const ROW_GAP := 266.0
	const MIN_ZOOM := 0.55
	## Fünf Welten in zwei Spalten: Größer darf ein Bild nicht werden, sonst
	## reicht es unter den Namen der Welt in der anderen Spalte.
	const MAX_ZOOM := 0.92
	const COLUMN := 150.0         # so weit stehen die Welten links und rechts der Mitte

	func zoom() -> float:
		var n := maxi(LevelCatalog.WORLD_COUNT - 1, 1)
		return clampf((size.y - BOTTOM - TOP) / float(n) / ROW_GAP, MIN_ZOOM, MAX_ZOOM)

	func center_of(w: int) -> Vector2:
		var n := LevelCatalog.WORLD_COUNT
		var top := TOP
		var bottom := size.y - BOTTOM
		var t := float(w - 1) / float(maxi(n - 1, 1))
		var x := size.x * 0.5 + (-COLUMN if w % 2 == 1 else COLUMN)
		return Vector2(x, lerpf(bottom, top, t))

	func stand_point(w: int) -> Vector2:
		# neben dem Bild, zur Schirmmitte hin: unter dem Bild steht der Name
		return center_of(w) + Vector2(138.0 if w % 2 == 1 else -138.0, 78.0) * zoom()

	## Wo das Gemalte einer Welt liegt (Bild samt Klecksen).
	func picture_rect(w: int) -> Rect2:
		var z := zoom()
		return Rect2(center_of(w) - Vector2(170.0, 170.0) * z, Vector2(340.0, 306.0) * z)

	## Grundlinie des Weltnamens unter der Mitte: unter dem tiefsten Klecks.
	func label_y() -> float:
		var z := zoom()
		return LABEL_Y * z + (1.0 - z) * 22.0

	func name_of(w: int) -> String:
		return WorldInfo.name_of(w)

	## Zeile unter dem Namen: Sterne, Bedingung oder „noch nicht gebaut“.
	func sub_of(w: int) -> String:
		if LevelCatalog.ids_for_world(w).is_empty():
			return "noch nicht gebaut"
		if not LevelCatalog.world_unlocked(w):
			return "nach Abschluss von Welt %d" % LevelCatalog.blocking_world(w)
		var stars := WorldInfo.stars_of(w)
		return "%d von %d Sternen" % [stars.x, stars.y]

	## Fläche von Name und Zeile darunter (samt Stern davor).
	func label_rect(w: int) -> Rect2:
		var c := center_of(w)
		var bold := load(UiKit.BUTTON_FONT) as Font
		var ts := bold.get_string_size(name_of(w), HORIZONTAL_ALIGNMENT_CENTER, -1, 30)
		var ss := get_theme_default_font().get_string_size(sub_of(w), HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
		var open := not LevelCatalog.ids_for_world(w).is_empty() and LevelCatalog.world_unlocked(w)
		var half := maxf(ts.x * 0.5, ss.x * 0.5 + (36.0 if open else 0.0))
		return Rect2(c.x - half, c.y + label_y() - 26.0, half * 2.0, 62.0)

	func place(inky: AnimatedSprite2D, w: int) -> void:
		inky.position = stand_point(w)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed:
				_press = event.position
				_pressed = true
			elif _pressed:
				_pressed = false
				if _press.distance_to(event.position) < 24.0:
					for w in range(1, LevelCatalog.WORLD_COUNT + 1):
						if event.position.distance_to(center_of(w)) < 150.0 * zoom():
							world_tapped.emit(w)
							return

	func _draw() -> void:
		var z := zoom()
		var solved := 0
		var all := 0
		for w0 in range(1, LevelCatalog.WORLD_COUNT + 1):
			for id0 in LevelCatalog.path_ids(w0):
				all += 1
				if GameState.is_solved(id0):
					solved += 1
		var t0 := float(solved) / maxf(1.0, float(all))
		if _glow == null:
			_glow = Glow.new()
			_glow.show_behind_parent = true
			add_child(_glow)
			move_child(_glow, 0)
		# Das Licht liegt über der letzten Welt: Dort endet das Spiel.
		_glow.at = center_of(LevelCatalog.WORLD_COUNT) + Vector2(0, -150.0 * z)
		_glow.t = t0
		_glow.k = z
		_glow.queue_redraw()
		var ink := UiKit.COLOR_INK
		var font := get_theme_default_font()
		var px := Vector2(DOT_PX, DOT_PX) * 1.2 * lerpf(0.8, 1.0, z)
		# Weg zwischen den Welten, vom Rand eines Bildes zum nächsten
		for w in range(2, LevelCatalog.WORLD_COUNT + 1):
			var a := center_of(w - 1)
			var b := center_of(w)
			var open := LevelCatalog.world_unlocked(w)
			var bend := 60.0 * z * (1.0 if w % 2 == 0 else -1.0)
			var n := maxi(4, int(a.distance_to(b) / 30.0))
			for k in range(1, n):
				var t := float(k) / float(n)
				var p := a.lerp(b, t) + Vector2(sin(t * PI) * bend, 0)
				if p.distance_to(a) < 124.0 * z or p.distance_to(b) < 124.0 * z or _on_label(p, a) or _on_label(p, b):
					continue
				p += Vector2(WallPainter._hs(w, k, 21), WallPainter._hs(k, w, 23)) * 5.0
				draw_texture_rect(WorldMap.dot_tex(w + k), Rect2(p - px * 0.5, px), false,
					Color(1, 1, 1, 0.95 if open else 0.3))
		for w in range(1, LevelCatalog.WORLD_COUNT + 1):
			var c := center_of(w)
			var built := not LevelCatalog.ids_for_world(w).is_empty()
			var open := built and LevelCatalog.world_unlocked(w)
			_picture(w, open)
			var name := name_of(w)
			var bold := load(UiKit.BUTTON_FONT) as Font
			var ts := bold.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30)
			var ly := label_y()
			WorldMap.draw_text(self, bold, c + Vector2(-ts.x * 0.5, ly), name, 30, Color(ink, 1.0 if open else 0.7))
			var sub := sub_of(w)
			var ss := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
			WorldMap.draw_text(self, font, c + Vector2(-ss.x * 0.5, ly + 28.0), sub, 20, Color(ink, 0.9))
			if open:
				draw_texture_rect(WorldMap.star_tex(1, true),
					Rect2(c + Vector2(-ss.x * 0.5 - 36.0, ly + 4.0), Vector2(34, 34)), false)

	func _on_label(p: Vector2, c: Vector2) -> bool:
		var ly := label_y()
		return absf(p.x - c.x) < 135.0 and p.y > c.y + ly - 60.0 and p.y < c.y + ly + 44.0

	const LABEL_Y := 168.0        # unter dem tiefsten Klecks
	## Mitte des Gemalten (samt Klecksen) in jedem Weltbild, gemessen.
	const PICTURE_CENTER := {1: Vector2(465, 439), 2: Vector2(453, 430),
		3: Vector2(430, 455), 4: Vector2(430, 449), 5: Vector2(390, 420)}
	const LOCKED_SHADER := "
shader_type canvas_item;
void fragment() {
	float g = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = vec3(g) * 0.62;
}
"
	var _pictures: Dictionary = {}
	var _glow: Glow

	class Glow:
		extends Node2D
		var at := Vector2.ZERO
		var t := 0.0
		var k := 1.0
		func _draw() -> void:
			WorldMap.draw_glow(self, at, (110.0 + 200.0 * t) * k, 0.18 + 0.36 * t)

	## Weltbild als eigener Knoten (hält seine Textur, kann grau sein), unter
	## Weg und Schrift. Nur die Weltkarte lädt die Bilder.
	func _picture(w: int, open: bool) -> void:
		var z := zoom()
		var r: Control = _pictures.get(w)
		if r == null:
			r = UiKit.picture(load(MAP_TEX + "welt_%d.png" % w) as Texture2D, WORLD_PX)
			r.name = "Picture%d" % w
			r.show_behind_parent = true
			_pictures[w] = r
			add_child(r)
		r.custom_minimum_size = Vector2(WORLD_PX, WORLD_PX) * z
		r.size = r.custom_minimum_size
		var middle: Vector2 = PICTURE_CENTER.get(w, Vector2(450, 450))
		r.position = center_of(w) - middle * WORLD_PX * z / 900.0
		if open:
			r.material = null
		elif r.material == null:
			var sh := Shader.new()
			sh.code = LOCKED_SHADER
			var mat := ShaderMaterial.new()
			mat.shader = sh
			r.material = mat
