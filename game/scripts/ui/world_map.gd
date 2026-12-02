class_name WorldMap
extends Control

## Die Karte: ein Ort, kein Menü. Zwei Ansichten in einer Szene:
##   Levelkarte — ein gewundener Tuschepfad durch die Landschaft der Welt,
##     ein Knoten pro Level mit drei Sternen, Inky läuft den Pfad entlang.
##   Weltkarte  — alle Welten als zusammenhängende Karte; gesperrte blass mit
##     ihrer Bedingung.
## Alles gezeichnet (kein Karten-Artwork vorhanden, siehe ART_INVENTORY.md).
## Von hier erreichbar: Farben (Skins), Notizen, Einstellungen.

const SCENE := "res://scenes/ui/world_map.tscn"
const NODE_GAP := 176.0
const MARGIN_TOP := 250.0
const MARGIN_BOTTOM := 440.0
const WALK_MAX := 1.2
const WALK_PER_NODE := 0.24

## Von außen gesetzt, bevor die Szene geöffnet wird.
static var open_overview := false
## Ergebnis des gerade beendeten Levels: {"id", "before": [3 bool]} — die
## Karte lässt dann die neuen Sterne anfliegen und Inky weitergehen.
static var pending_result: Dictionary = {}

var world := 1
var overview := false
var scroll: ScrollContainer
var canvas: MapCanvas
var world_canvas: OverviewCanvas
var inky: AnimatedSprite2D
var current_id := ""
var start_panel: Control
var start_title: Label
var start_button: Button
var header: Label
var star_label: Label
var hint: Label
var worlds_button: Button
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
	if overview:
		_show_overview(false)
	else:
		_show_world(world)
		if not pending_result.is_empty():
			_play_result.call_deferred()

# ---------------------------------------------------------------- Rahmen

func _build_chrome() -> void:
	header = Label.new()
	header.add_theme_font_size_override("font_size", 38)
	header.add_theme_color_override("font_color", UiKit.COLOR_INK)
	header.add_theme_color_override("font_outline_color", UiKit.COLOR_PAPER)
	header.add_theme_constant_override("outline_size", 10)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = 64
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.z_index = 5
	add_child(header)

	star_label = Label.new()
	star_label.add_theme_font_size_override("font_size", 22)
	star_label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.75))
	star_label.add_theme_color_override("font_outline_color", UiKit.COLOR_PAPER)
	star_label.add_theme_constant_override("outline_size", 8)
	star_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	star_label.offset_top = 114
	star_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_label.z_index = 5
	add_child(star_label)

	worlds_button = UiKit.button("Welten", Vector2(170, 76), 26)
	worlds_button.name = "Worlds"
	worlds_button.position = Vector2(14, 52)
	worlds_button.z_index = 6
	worlds_button.pressed.connect(func() -> void: _show_overview(true))
	add_child(worlds_button)

	# Unten: Start-Feld (erscheint, wenn Inky auf einem Level steht), darunter
	# die drei Wege aus der Karte hinaus.
	start_panel = PanelContainer.new()
	start_panel.name = "StartPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.975, 0.93, 0.96)
	sb.border_color = UiKit.COLOR_INK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	start_panel.add_theme_stylebox_override("panel", sb)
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

	var bar := HBoxContainer.new()
	bar.name = "Bar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -150
	bar.offset_bottom = -54
	bar.z_index = 6
	add_child(bar)
	for entry: Array in [["Farben", _open_skins], ["Notizen", _open_notes],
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

func _set_background(w: int) -> void:
	var old := get_node_or_null("Background")
	if old != null:
		remove_child(old)
		old.queue_free()
	var theme_res := load("res://themes/world_%d.tres" % w) as WorldTheme
	var bg: Control
	if theme_res != null and theme_res.background != null:
		bg = UiKit.cover_background(theme_res.background, theme_res.background_modulate)
	else:
		var solid := ColorRect.new()
		solid.color = theme_res.background_modulate if theme_res != null else UiKit.COLOR_PAPER
		solid.set_anchors_preset(Control.PRESET_FULL_RECT)
		solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg = solid
	bg.name = "Background"
	add_child(bg)
	move_child(bg, 0)

# ---------------------------------------------------------------- Levelkarte

func _show_world(w: int) -> void:
	_clear_views()
	overview = false
	world = w
	_set_background(w)
	worlds_button.visible = true
	for l: Label in [header, star_label]:
		l.offset_left = 180.0      # neben dem Knopf „Welten“
	header.text = "Welt %d — %s" % [w, WorldInfo.name_of(w)]
	var stars := WorldInfo.stars_of(w)
	star_label.text = "%d von %d Sternen" % [stars.x, stars.y]
	hint.text = ""

	scroll = ScrollContainer.new()
	scroll.name = "MapScroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	move_child(scroll, 1)
	canvas = MapCanvas.new()
	canvas.name = "Canvas"
	canvas.map = self
	canvas.setup(w, get_viewport_rect().size)
	scroll.add_child(canvas)
	canvas.node_tapped.connect(_on_node_tapped)

	# Inky steht auf dem gemerkten Level, sonst auf dem ersten offenen.
	var pos: Dictionary = GameState.map_pos
	current_id = str(pos.get("level", ""))
	if not pending_result.is_empty():
		current_id = str(pending_result["id"])
	if not canvas.points.has(current_id) or not LevelCatalog.is_unlocked(current_id):
		current_id = LevelCatalog.frontier(w)
	inky = InkySprite.build(78.0)
	inky.z_index = 3
	canvas.add_child(inky)
	inky.position = canvas.stand_point(current_id)
	_arrive(current_id, false)
	_center_on.call_deferred(current_id, false)

func _center_on(id: String, animate: bool) -> void:
	if scroll == null or canvas == null or not canvas.points.has(id):
		return
	var view_h := get_viewport_rect().size.y
	var target := clampf(canvas.points[id].y - view_h * 0.55, 0.0,
		maxf(0.0, canvas.custom_minimum_size.y - view_h))
	if animate:
		var tw := create_tween()
		tw.tween_property(scroll, "scroll_vertical", int(target), 0.35) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		scroll.scroll_vertical = int(target)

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
## (`welt1`, `welt2`, `finale`); nach dem Finale folgt der Abspann.
func _show_world_done(w: int) -> void:
	if has_node("WorldDone"):
		return
	var id := LevelCatalog.boss_of(w)
	var name := Story.sequence_after(id)
	var last := w >= LevelCatalog.WORLD_COUNT 		or LevelCatalog.ids_for_world(w + 1).is_empty()
	if name == "":
		return
	SoundBank.play("world_done")
	var seq := StorySequence.play(self, name)
	seq.name = "WorldDone"
	seq.finished.connect(func() -> void:
		if last:
			_show_credits()
		else:
			_show_overview(true))

## Abspann nach dem Finale: ruhig, ohne Jubel. Sterne, gefundene Fetzen und
## was noch fehlt.
func _show_credits() -> void:
	if has_node("Credits"):
		return
	var shade := ColorRect.new()
	shade.name = "Credits"
	shade.color = Color(0.10, 0.09, 0.08, 0.96)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.z_index = 40
	add_child(shade)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 26)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 60
	col.offset_right = -60
	col.offset_top = 120
	col.offset_bottom = -120
	shade.add_child(col)
	var total := 0
	var bonus_open := 0
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		total += LevelCatalog.ids_for_world(w).size() * 3
		if GameState.has_secret(w):
			bonus_open += 1
	var scraps := Story.found_count()
	var all_scraps := Story.total_count()
	var missing := PackedStringArray()
	if scraps < all_scraps:
		missing.append("%d Fetzen der Seite fehlen noch." % (all_scraps - scraps))
	if bonus_open < LevelCatalog.WORLD_COUNT:
		missing.append("%d geheime Ausgänge sind unentdeckt." % (LevelCatalog.WORLD_COUNT - bonus_open))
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
		label.add_theme_color_override("font_color", Color(UiKit.COLOR_PAPER, float(line[2])))
		col.add_child(label)
	var ok := UiKit.button("Zur Karte", Vector2(380, 100), 32)   # Umriss: Tinte auf Schwarz sähe man nicht
	ok.name = "CreditsOk"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)
	ok.pressed.connect(shade.queue_free)
	shade.modulate.a = 0.0
	create_tween().tween_property(shade, "modulate:a", 1.0, 0.6)

func _fly_star(id: String, slot: int) -> void:
	var star := MapCanvas.Star.new()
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
	_set_background(1)
	worlds_button.visible = false
	for l: Label in [header, star_label]:
		l.offset_left = 0.0
	start_panel.visible = false
	header.text = "Weltkarte"
	star_label.text = "%d Sterne" % GameState.total_stars()
	hint.text = ""
	world_canvas = OverviewCanvas.new()
	world_canvas.name = "Overview"
	world_canvas.map = self
	world_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(world_canvas)
	move_child(world_canvas, 1)
	world_canvas.world_tapped.connect(_on_world_tapped)
	inky = InkySprite.build(84.0)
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
		hint.text = "Schaffe erst das Abschlusslevel von Welt %d." % (w - 1)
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

	const GOLD := Color(0.86, 0.66, 0.16)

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
	var _press := Vector2.ZERO
	var _pressed := false

	func setup(p_world: int, view: Vector2) -> void:
		world = p_world
		ids = LevelCatalog.path_ids(world)
		var height := maxf(view.y, MARGIN_TOP + MARGIN_BOTTOM + NODE_GAP * float(ids.size() - 1))
		custom_minimum_size = Vector2(view.x, height)
		for i in ids.size():
			var y := height - MARGIN_BOTTOM - NODE_GAP * float(i)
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

	func _secret_level() -> String:
		for id in ids:
			var m := LevelManifest.load_from_file(LevelCatalog.path_for(id))
			for path in m.room_paths:
				var d := PuzzleLevelData.load_from_file(path)
				if d.secret_cell.x >= 0:
					return id
		return ""

	func bonus_visible() -> bool:
		return bonus_id != "" and points.has(bonus_id) and GameState.has_secret(world)

	func stand_point(id: String) -> Vector2:
		return points[id] + Vector2(0, 30)

	func star_point(id: String, slot: int) -> Vector2:
		return points[id] + Vector2((float(slot) - 1.0) * 30.0, _radius(id) + 24.0)

	func _radius(id: String) -> float:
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

	func _gui_input(event: InputEvent) -> void:
		# Tap = Drücken und Loslassen fast am selben Ort; alles andere ist Scrollen.
		if event is InputEventScreenTouch:
			if event.pressed:
				_press = event.position
				_pressed = true
			elif _pressed:
				_pressed = false
				if _press.distance_to(event.position) < 24.0:
					node_tapped.emit(node_at(event.position))

	func node_at(pos: Vector2) -> String:
		for id: String in points:
			if id == bonus_id and not bonus_visible():
				continue
			if pos.distance_to(points[id]) <= _radius(id) + 26.0:
				return id
		return ""

	func _draw() -> void:
		var ink := UiKit.COLOR_INK
		_draw_decor()
		_draw_light()
		# Pfad: geschaffte Strecke in Tusche, der Rest blass gestrichelt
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
		var ink := UiKit.COLOR_INK
		var pts := _curve(a, b, seed_i)
		for k in range(1, pts.size()):
			if k % 2 == 0:
				draw_line(pts[k - 1], pts[k], Color(ink, 0.22), 4.0, true)
		if not open:
			return
		var upto := int(round(float(pts.size() - 1) * clampf(amount, 0.0, 1.0)))
		if upto >= 1:
			draw_polyline(pts.slice(0, upto + 1), Color(ink, 0.9), 7.0, true)

	func _draw_node(id: String) -> void:
		var ink := UiKit.COLOR_INK
		var p: Vector2 = points[id]
		var r := _radius(id)
		var open := LevelCatalog.is_unlocked(id)
		var kind := LevelCatalog.type_of(id)
		var here := map.current_id == id
		draw_circle(p + Vector2(3, 4), r, Color(0, 0, 0, 0.12))
		draw_circle(p, r, Color(0.99, 0.975, 0.93, 1.0 if open else 0.7))
		draw_arc(p, r, 0.0, TAU, 40, Color(ink, 0.9 if open else 0.3), 4.0, true)
		if kind == "boss":
			# besonderer Knoten: Doppelring und Zacken
			draw_arc(p, r - 9.0, 0.0, TAU, 40, Color(ink, 0.7 if open else 0.25), 2.0, true)
			for k in 8:
				var ang := TAU * float(k) / 8.0
				draw_line(p + Vector2.from_angle(ang) * (r + 4.0),
					p + Vector2.from_angle(ang) * (r + 14.0), Color(ink, 0.8 if open else 0.25), 3.0, true)
		elif kind == "bonus":
			PuzzleLevelScene.draw_drop(self, p + Vector2(0, -r - 16.0), 10.0, UiKit.COLOR_ACCENT, true)
		if here:
			draw_arc(p, r + 9.0, 0.0, TAU, 40, UiKit.COLOR_ACCENT, 3.0, true)
		var font := get_theme_default_font()
		var fs := 34 if kind != "boss" else 40
		var label := str(LevelCatalog.number_of(id)) if kind == "normal" else ("★" if kind == "boss" else "+")
		if kind == "boss":
			_draw_star(p, 20.0, Color(ink, 0.9 if open else 0.3), true)
		else:
			var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(font, p + Vector2(-ts.x * 0.5, ts.y * 0.32), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ink, 1.0 if open else 0.35))
		# drei Sterne darunter
		var flags: Array = star_override.get(id, GameState.star_flags(id))
		for s in 3:
			_draw_star(star_point(id, s), 11.0, GOLD if flags[s] else Color(ink, 0.3 if open else 0.15),
				bool(flags[s]))

	func _draw_star(c: Vector2, r: float, color: Color, filled: bool) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * rr)
		if filled:
			draw_colored_polygon(pts, color)
		else:
			pts.append(pts[0])
			draw_polyline(pts, color, 2.0, true)

	## Ein paar Details am Wegrand, je Welt. Nur Striche — kein Artwork.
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

	func _draw_decor() -> void:
		var ink := Color(UiKit.COLOR_INK, 0.28)
		var w := size.x
		var count := int(size.y / 260.0)
		for i in count:
			var left := i % 2 == 0
			var x := (70.0 if left else w - 70.0) + WallPainter._hs(i, world, 11) * 26.0
			var y := 200.0 + float(i) * 260.0 + WallPainter._hs(world, i, 13) * 60.0
			var c := Vector2(x, y)
			match world:
				1:
					if i % 3 == 0:  # Büroklammer
						draw_arc(c, 18.0, PI * 0.5, PI * 1.5, 12, ink, 3.0, true)
						draw_line(c + Vector2(0, -18), c + Vector2(34, -18), ink, 3.0, true)
						draw_line(c + Vector2(0, 18), c + Vector2(40, 18), ink, 3.0, true)
						draw_arc(c + Vector2(34, -6), 12.0, -PI * 0.5, PI * 0.5, 10, ink, 3.0, true)
					elif i % 3 == 1:  # gekritzelter Stern
						_draw_star(c, 22.0, ink, false)
					else:  # Spirale
						var pts := PackedVector2Array()
						for k in 40:
							var a := float(k) * 0.35
							pts.append(c + Vector2.from_angle(a) * (2.0 + float(k) * 0.6))
						draw_polyline(pts, ink, 2.5, true)
				2:
					if i % 2 == 0:  # Düne
						draw_arc(c + Vector2(0, 30), 60.0, PI * 1.15, PI * 1.85, 16, ink, 3.0, true)
						draw_arc(c + Vector2(50, 36), 44.0, PI * 1.2, PI * 1.8, 14, ink, 2.5, true)
					else:  # Kaktus
						draw_line(c + Vector2(0, 34), c + Vector2(0, -30), ink, 5.0, true)
						draw_polyline(PackedVector2Array([c + Vector2(0, 6), c + Vector2(-18, 6),
							c + Vector2(-18, -12)]), ink, 4.0, true)
						draw_polyline(PackedVector2Array([c + Vector2(0, -4), c + Vector2(16, -4),
							c + Vector2(16, -22)]), ink, 4.0, true)
				_:
					if i % 2 == 0:  # Kaffeering
						draw_arc(c, 34.0, 0.3, TAU - 0.4, 30, Color(0.45, 0.30, 0.18, 0.35), 5.0, true)
					else:  # Bleistift
						draw_line(c + Vector2(-30, 24), c + Vector2(26, -22), ink, 7.0, true)
						draw_line(c + Vector2(26, -22), c + Vector2(36, -30), Color(UiKit.COLOR_INK, 0.6), 3.0, true)

	class Star:
		extends Node2D
		func _draw() -> void:
			var pts := PackedVector2Array()
			for i in 10:
				var rr := 11.0 if i % 2 == 0 else 5.0
				pts.append(Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 10.0) * rr)
			draw_colored_polygon(pts, Color(0.86, 0.66, 0.16))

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

	func center_of(w: int) -> Vector2:
		var n := LevelCatalog.WORLD_COUNT
		var top := 300.0
		var bottom := size.y - 380.0
		var t := float(w - 1) / float(maxi(n - 1, 1))
		var x := size.x * 0.5 + (-150.0 if w % 2 == 1 else 150.0)
		return Vector2(x, lerpf(bottom, top, t))

	func stand_point(w: int) -> Vector2:
		return center_of(w) + Vector2(0, 182)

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
						if event.position.distance_to(center_of(w)) < 150.0:
							world_tapped.emit(w)
							return

	func _draw() -> void:
		var solved := 0
		var all := 0
		for w0 in range(1, LevelCatalog.WORLD_COUNT + 1):
			for id0 in LevelCatalog.path_ids(w0):
				all += 1
				if GameState.is_solved(id0):
					solved += 1
		var t0 := float(solved) / maxf(1.0, float(all))
		WorldMap.draw_glow(self, center_of(LevelCatalog.WORLD_COUNT) + Vector2(0, -150.0),
			110.0 + 200.0 * t0, 0.18 + 0.36 * t0)
		var ink := UiKit.COLOR_INK
		var font := get_theme_default_font()
		# Weg zwischen den Welten
		for w in range(2, LevelCatalog.WORLD_COUNT + 1):
			var a := center_of(w - 1)
			var b := center_of(w)
			var open := LevelCatalog.world_unlocked(w)
			var n := 18
			var prev := a
			for k in range(1, n + 1):
				var t := float(k) / float(n)
				var p := a.lerp(b, t) + Vector2(sin(t * PI) * 60.0 * (1.0 if w % 2 == 0 else -1.0), 0)
				if open or k % 2 == 0:
					draw_line(prev, p, Color(ink, 0.85 if open else 0.25), 7.0 if open else 4.0, true)
				prev = p
		for w in range(1, LevelCatalog.WORLD_COUNT + 1):
			var c := center_of(w)
			var built := not LevelCatalog.ids_for_world(w).is_empty()
			var open := built and LevelCatalog.world_unlocked(w)
			var alpha := 1.0 if open else 0.38
			# Welt als Blatt Papier mit Eselsohr
			var rect := Rect2(c - Vector2(120, 100), Vector2(240, 200))
			draw_rect(Rect2(rect.position + Vector2(5, 6), rect.size), Color(0, 0, 0, 0.12 * alpha))
			draw_rect(rect, Color(0.99, 0.975, 0.93, 0.95 if open else 0.55))
			draw_rect(rect, Color(ink, alpha), false, 4.0)
			draw_line(rect.position + Vector2(rect.size.x - 34, 0), rect.position + Vector2(rect.size.x, 34),
				Color(ink, alpha), 3.0, true)
			_emblem(w, c + Vector2(0, -34), Color(ink, alpha))
			var name := WorldInfo.name_of(w)
			var ts := font.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30)
			draw_string(font, c + Vector2(-ts.x * 0.5, 44), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
				Color(ink, alpha))
			var sub := ""
			if not built:
				sub = "noch nicht gebaut"
			elif not open:
				sub = "nach Abschluss von Welt %d" % (w - 1)
			else:
				var stars := WorldInfo.stars_of(w)
				sub = "%d von %d Sternen" % [stars.x, stars.y]
			var ss := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
			draw_string(font, c + Vector2(-ss.x * 0.5, 78), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
				Color(ink, 0.75 * alpha + 0.2))
			if open and map.world == w:
				draw_rect(rect.grow(8), UiKit.COLOR_ACCENT, false, 3.0)

	func _emblem(w: int, c: Vector2, ink: Color) -> void:
		match w:
			1:  # Zeilen eines Notizbuchs
				for k in 3:
					draw_line(c + Vector2(-50, -20 + k * 18), c + Vector2(50, -20 + k * 18), ink, 3.0, true)
			2:  # Sonne über Düne
				draw_arc(c + Vector2(30, -14), 14.0, 0.0, TAU, 16, ink, 3.0, true)
				draw_arc(c + Vector2(-10, 44), 60.0, PI * 1.2, PI * 1.8, 16, ink, 3.0, true)
			_:  # Lampe
				draw_line(c + Vector2(-30, 26), c + Vector2(0, -18), ink, 4.0, true)
				draw_arc(c + Vector2(14, -14), 18.0, PI * 0.9, PI * 1.9, 12, ink, 4.0, true)
				draw_line(c + Vector2(-48, 26), c + Vector2(-12, 26), ink, 4.0, true)
