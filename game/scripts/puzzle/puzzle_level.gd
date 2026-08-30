class_name PuzzleLevelScene
extends Node2D

## Das eine Level-Script für alle Level. Lädt eine Leveldatei, baut die Szene
## zur Laufzeit auf, übersetzt Taps in Regel-Aktionen und animiert die
## Ereignisliste, die PuzzleRules zurückgibt.
##
## Tap-Kontext (in dieser Reihenfolge):
##   1. Statue in Reichweite+Sichtlinie  -> zurücksaugen
##   2. gültiges Wurfziel                -> Echo werfen
##   3. erreichbare Zelle                -> hinlaufen (Pathfinding)
##   4. sonst                            -> Ablehnungs-Feedback (rotes Aufblitzen)

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_PAPER_LINE := Color(0.72, 0.78, 0.86, 0.35)
const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)
const COLOR_DANGER := Color(0.72, 0.15, 0.12)
const COLOR_WATER := Color(0.45, 0.62, 0.78)

const PLAYER_TEX := "res://textures/player/inky_idle.png"
const STATUE_TEX := "res://textures/player/inky_dry.png"

## Wird vom Level-Select gesetzt, bevor die Szene gewechselt wird.
static var next_level_path: String = ""
@export_file("*.txt") var fallback_level_path: String = "res://levels/test_basic.txt"

var data: PuzzleLevelData
var state: PuzzleState
var grid: PuzzleGrid
var theme_res: WorldTheme

var board: Board
var wall_layer: TileMapLayer
var player_node: Node2D
var player_sprite: Sprite2D
var statue_nodes: Dictionary = {}  # Vector2i -> Node2D
var ui: CanvasLayer
var budget_label: Label
var win_overlay: Control

var _busy := false
var _facing := 1

signal level_finished(peak: int, par: int)

func _ready() -> void:
	var path := next_level_path if next_level_path != "" else fallback_level_path
	data = PuzzleLevelData.load_from_file(path)
	if data.error != "":
		push_error("Levelfehler in %s: %s" % [path, data.error])
		return
	grid = PuzzleGrid.new(data.cols, data.rows)
	_build_scene()
	_reset_state()

# ---------------------------------------------------------------- Aufbau

func _build_scene() -> void:
	theme_res = WorldTheme.for_level(data.id)
	_build_background()
	_build_walls()

	board = Board.new()
	board.scene = self
	add_child(board)

	player_node = Node2D.new()
	player_sprite = Sprite2D.new()
	var ptex := load(PLAYER_TEX) as Texture2D
	if ptex != null:
		player_sprite.texture = ptex
		var target_h := PuzzleGrid.CELL_SIZE * 0.92
		var sc := target_h / float(ptex.get_height())
		player_sprite.scale = Vector2(sc, sc)
		player_sprite.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - target_h * 0.5)
	player_node.add_child(player_sprite)
	add_child(player_node)

	_build_ui()

## Welt-Hintergrund: mittiger Crop ohne Verzerrung (KEEP_ASPECT_COVERED).
## mouse_filter IGNORE, sonst frisst das Control die Taps vor _unhandled_input.
func _build_background() -> void:
	var bg := TextureRect.new()
	bg.texture = theme_res.background
	bg.modulate = theme_res.background_modulate
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = Vector2(720, 1280)
	add_child(bg)

	if theme_res.field_paper != null:
		var paper := TextureRect.new()
		paper.texture = theme_res.field_paper
		paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var margin := PuzzleGrid.CELL_SIZE * 0.35
		paper.position = grid.cell_top_left(Vector2i.ZERO) - Vector2(margin, margin)
		paper.size = Vector2(data.cols, data.rows) * PuzzleGrid.CELL_SIZE + Vector2(margin, margin) * 2.0
		paper.clip_contents = true
		add_child(paper)

## Wände als TileMapLayer. Der Atlas kommt aus dem WorldTheme (4x4, 128 px,
## Index = Verbindungs-Bitmaske N1/O2/S4/W8) — die Bitmaske wird hier einmal
## beim Aufbau berechnet, danach ist die Layer statisch (keine Arbeit pro Frame).
## Grafik 128 px, Zelle 72 px: die Layer wird skaliert, nie das Grid.
func _build_walls() -> void:
	var atlas := TileSetAtlasSource.new()
	atlas.texture = theme_res.wall_atlas
	atlas.texture_region_size = Vector2i(128, 128)
	for i in 16:
		atlas.create_tile(Vector2i(i % 4, i / 4))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(128, 128)
	tile_set.add_source(atlas, 0)
	wall_layer = TileMapLayer.new()
	wall_layer.tile_set = tile_set
	var s := PuzzleGrid.CELL_SIZE / 128.0
	wall_layer.scale = Vector2(s, s)
	wall_layer.position = grid.cell_top_left(Vector2i.ZERO)
	add_child(wall_layer)
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			if data.at(cell) != "#":
				continue
			var mask := 0
			if _is_wall(cell + Vector2i.UP):
				mask |= 1
			if _is_wall(cell + Vector2i.RIGHT):
				mask |= 2
			if _is_wall(cell + Vector2i.DOWN):
				mask |= 4
			if _is_wall(cell + Vector2i.LEFT):
				mask |= 8
			wall_layer.set_cell(cell, 0, Vector2i(mask % 4, mask / 4))

## Nur echte Wandzellen im Grid verbinden — außerhalb zählt nicht, damit der
## Feldrand eine gezeichnete Außenkante bekommt.
func _is_wall(cell: Vector2i) -> bool:
	return data.in_bounds(cell) and data.at(cell) == "#"

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	var title := Label.new()
	title.text = data.display_name if data.display_name != "" else data.id
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_top = 26
	ui.add_child(title)

	budget_label = Label.new()
	budget_label.add_theme_font_size_override("font_size", 22)
	budget_label.add_theme_color_override("font_color", Color(COLOR_INK, 0.55))
	budget_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	budget_label.offset_top = 70
	ui.add_child(budget_label)

	var back := Button.new()
	back.text = "≡"
	back.add_theme_font_size_override("font_size", 40)
	back.custom_minimum_size = Vector2(84, 84)
	back.position = Vector2(16, 16)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn"))
	ui.add_child(back)

	var restart := Button.new()
	restart.text = "↺"
	restart.add_theme_font_size_override("font_size", 52)
	restart.custom_minimum_size = Vector2(104, 104)
	restart.anchor_left = 0.5
	restart.anchor_right = 0.5
	restart.anchor_top = 1.0
	restart.anchor_bottom = 1.0
	restart.offset_left = -52
	restart.offset_right = 52
	restart.offset_top = -124
	restart.offset_bottom = -20
	restart.focus_mode = Control.FOCUS_NONE
	restart.pressed.connect(restart_level)
	ui.add_child(restart)

	Ink.changed.connect(_on_ink_changed)

func _exit_tree() -> void:
	if Ink.changed.is_connected(_on_ink_changed):
		Ink.changed.disconnect(_on_ink_changed)

func _update_budget_ui() -> void:
	Ink.report(state.spent)

## Vom Ink-Signal getrieben (Pillar: Budget am Player selbst — er wird blasser
## und leicht schmaler, je mehr von ihm in der Welt steckt).
## Alpha 1.0..0.35, nie unter 0.3; Tween 0.15 s.
func _on_ink_changed(spent: int, budget: int) -> void:
	budget_label.text = "Tinte %d/%d — Ziel %d" % [budget - spent, budget, data.par]
	var frac := 0.0 if budget <= 0 else float(spent) / float(budget)
	var alpha := maxf(lerpf(1.0, 0.35, frac), 0.3)
	var squeeze := lerpf(1.0, 0.88, frac)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player_sprite, "modulate:a", alpha, 0.15)
	tw.tween_property(player_sprite, "scale:x", absf(player_sprite.scale.y) * squeeze * float(_facing), 0.15)

# ---------------------------------------------------------------- Reset

func restart_level() -> void:
	_reset_state()

## Deterministischer Reset ohne Szenenreload: Zustand neu aus den Leveldaten,
## alle dynamischen Nodes weg, fertig. Kein Ladebalken, keine Wartezeit.
func _reset_state() -> void:
	_busy = false
	for n: Node in statue_nodes.values():
		n.queue_free()
	statue_nodes.clear()
	if win_overlay != null:
		win_overlay.queue_free()
		win_overlay = null
	state = PuzzleRules.initial_state(data)
	player_node.position = grid.cell_center(data.spawn)
	player_sprite.modulate.a = 1.0
	_facing = 1
	_apply_facing()
	Ink.set_budget(data.ink)
	board.queue_redraw()

func _apply_facing() -> void:
	player_sprite.scale.x = absf(player_sprite.scale.y) * float(_facing)

# ---------------------------------------------------------------- Input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_on_tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		# Desktop-Zweitbelegung fürs Testen
		if event.is_action("move_left"):
			_try_keyboard_move(-1)
		elif event.is_action("move_right"):
			_try_keyboard_move(1)
		elif event.keycode == KEY_R:
			restart_level()

func _try_keyboard_move(dx: int) -> void:
	if _busy or state.dead or state.won:
		return
	var ev := PuzzleRules.apply_move(data, state, dx)
	if ev.is_empty():
		return
	if dx != 0:
		_facing = dx
	_run_events(ev)

func _on_tap(screen_pos: Vector2) -> void:
	if _busy or state == null or state.won:
		return
	var cell := grid.world_to_cell(screen_pos)
	if not grid.in_bounds(cell):
		return
	# 1. Statue zurücksaugen
	if state.statues.has(cell):
		if PuzzleRules.can_suck(data, state, cell):
			_face_towards(cell)
			_run_events(PuzzleRules.apply_suck(data, state, cell))
		else:
			_reject(cell)
		return
	# 2. Echo werfen
	if not PuzzleRules.throw_outcome(data, state, cell).is_empty():
		_face_towards(cell)
		_run_events(PuzzleRules.apply_throw(data, state, cell))
		return
	# 3. Hinlaufen
	var moves := PuzzleRules.pathfind(data, state, cell)
	if not moves.is_empty():
		_run_walk(moves)
		return
	# 4. Ablehnung
	_reject(cell)

func _face_towards(cell: Vector2i) -> void:
	if cell.x != state.player.x:
		_facing = 1 if cell.x > state.player.x else -1
		_apply_facing()

func _reject(cell: Vector2i) -> void:
	board.flash_reject(cell)

# ---------------------------------------------------------------- Animation

func _run_walk(moves: Array[int]) -> void:
	_busy = true
	_run_walk_async(moves)

func _run_walk_async(moves: Array[int]) -> void:
	for dx in moves:
		var ev := PuzzleRules.apply_move(data, state, dx)
		if ev.is_empty():
			break
		_facing = dx
		_apply_facing()
		await _animate_events(ev)
		if state.dead or state.won:
			break
	_busy = false
	board.queue_redraw()

func _run_events(events: Array) -> void:
	if events.is_empty():
		return
	_busy = true
	_run_events_async(events)

func _run_events_async(events: Array) -> void:
	await _animate_events(events)
	_busy = false
	board.queue_redraw()

func _animate_events(events: Array) -> void:
	for e: Dictionary in events:
		match e["t"]:
			"step":
				await _tween_player_to(e["to"], 0.09)
			"step_up":
				await _tween_player_to(e["to"], 0.12)
			"fall":
				var cells: int = e["to"].y - e["from"].y
				await _tween_player_to(e["to"], clampf(0.055 * cells, 0.05, 0.3))
			"throw":
				await _animate_throw(e["from"], e["to"])
			"echo_fall":
				await _animate_echo_fall(e["from"], e["to"])
			"statue":
				_spawn_statue_node(e["at"])
				await get_tree().create_timer(0.05).timeout
			"fill":
				if e.has("from") and statue_nodes.has(e["from"]):
					await _animate_statue_fall(e["from"], e["at"])
					_remove_statue_node(e["at"])
				board.queue_redraw()
				await get_tree().create_timer(0.12).timeout
			"statue_fall":
				await _animate_statue_fall(e["from"], e["to"])
			"statue_lost":
				if statue_nodes.has(e["from"]) and e.has("at") and e["at"] != e["from"]:
					await _animate_statue_fall(e["from"], e["at"])
					_remove_statue_node(e["at"])
				else:
					_remove_statue_node(e["from"])
				await get_tree().create_timer(0.1).timeout
			"suck":
				await _animate_suck(e["from"])
				_update_budget_ui()
			"death":
				await _animate_death()
				return
			"win":
				_show_win()
		board.queue_redraw()

func _tween_player_to(cell: Vector2i, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(player_node, "position", grid.cell_center(cell), dur)
	await tw.finished

func _animate_throw(from: Vector2i, to: Vector2i) -> void:
	# Pillar: das Echo entsteht sichtbar aus dem Player heraus. Squash am
	# Player, Tintenbogen zum Ziel (~0.2 s), dort formt es sich.
	_update_budget_ui()
	var squash := create_tween()
	squash.tween_property(player_sprite, "scale:y", absf(player_sprite.scale.y) * 0.85, 0.06)
	squash.tween_property(player_sprite, "scale:y", absf(player_sprite.scale.y), 0.08)
	var blob := Blob.new()
	blob.color = COLOR_INK
	blob.radius = 14.0
	add_child(blob)
	var a := grid.cell_center(from)
	var b := grid.cell_center(to)
	var mid := (a + b) * 0.5 + Vector2(0, -PuzzleGrid.CELL_SIZE * 1.2)
	var fly := func(t: float) -> void:
		blob.position = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	var tw := create_tween()
	tw.tween_method(fly, 0.0, 1.0, 0.2)
	await tw.finished
	blob.queue_free()

func _animate_echo_fall(from: Vector2i, to: Vector2i) -> void:
	var blob := Blob.new()
	blob.color = COLOR_INK
	blob.radius = 14.0
	blob.position = grid.cell_center(from)
	add_child(blob)
	var cells := to.y - from.y
	var tw := create_tween()
	tw.tween_property(blob, "position", grid.cell_center(to), clampf(0.045 * cells, 0.04, 0.25))
	await tw.finished
	blob.queue_free()

func _animate_statue_fall(from: Vector2i, to: Vector2i) -> void:
	var n: Node2D = statue_nodes.get(from)
	if n == null:
		return
	statue_nodes.erase(from)
	statue_nodes[to] = n
	var cells := to.y - from.y
	var tw := create_tween()
	tw.tween_property(n, "position", grid.cell_center(to), clampf(0.045 * cells, 0.04, 0.25))
	await tw.finished

func _animate_suck(from: Vector2i) -> void:
	# Pillar: sichtbarer Tintenstrom von der Statue zurück in den Player.
	var n: Node2D = statue_nodes.get(from)
	if n != null:
		statue_nodes.erase(from)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(n, "position", player_node.position, 0.18)
		tw.tween_property(n, "scale", Vector2(0.02, 0.02), 0.18)
		tw.tween_property(n, "modulate:a", 0.4, 0.18)
		await tw.finished
		n.queue_free()

func _spawn_statue_node(cell: Vector2i) -> void:
	var n := Node2D.new()
	var spr := Sprite2D.new()
	var tex := load(STATUE_TEX) as Texture2D
	if tex != null:
		spr.texture = tex
		var target_h := PuzzleGrid.CELL_SIZE * 0.95
		var sc := target_h / float(tex.get_height())
		spr.scale = Vector2(sc, sc)
		spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - target_h * 0.5)
	n.add_child(spr)
	n.position = grid.cell_center(cell)
	add_child(n)
	statue_nodes[cell] = n
	# "Nass"-Phase ist rein visuell: kurz aufpoppen und trocknen.
	n.scale = Vector2(0.6, 0.6)
	n.modulate = Color(0.35, 0.42, 0.75, 0.85)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate", Color.WHITE, 0.7)

func _remove_statue_node(cell: Vector2i) -> void:
	var n: Node2D = statue_nodes.get(cell)
	if n != null:
		statue_nodes.erase(cell)
		var tw := create_tween()
		tw.tween_property(n, "modulate:a", 0.0, 0.15)
		tw.finished.connect(n.queue_free)

func _animate_death() -> void:
	var tw := create_tween()
	tw.tween_property(player_sprite, "modulate", Color(1, 0.3, 0.3, 0.6), 0.1)
	await tw.finished
	# Sofortiger Reset — kein Game-Over-Screen, kein Szenenreload.
	_reset_state()

func _show_win() -> void:
	if win_overlay != null:
		return
	var stars := GameState.complete_level(data.id, state.peak, data.par)
	level_finished.emit(state.peak, data.par)
	win_overlay = _build_win_overlay(stars)
	ui.add_child(win_overlay)

## Level-End-UI: Sterne (als Tintentropfen) plus "nochmal / weiter". Mehr nicht.
func _build_win_overlay(stars: int) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.06, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = ["Gelöst.", "Stark!", "Perfekt gelöst!"][stars - 1]
	title.add_theme_font_size_override("font_size", 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var row := StarRow.new()
	row.stars = stars
	row.custom_minimum_size = Vector2(280, 90)
	vbox.add_child(row)

	var info := Label.new()
	var best := GameState.get_best_echoes(data.id)
	info.text = "Echos: %d — Ziel: %d — Best: %d" % [state.peak, data.par, best]
	info.add_theme_font_size_override("font_size", 22)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(info)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var again := Button.new()
	again.text = "Nochmal"
	again.custom_minimum_size = Vector2(170, 88)
	again.add_theme_font_size_override("font_size", 26)
	again.pressed.connect(restart_level)
	buttons.add_child(again)

	var next_btn := Button.new()
	next_btn.text = "Weiter"
	next_btn.custom_minimum_size = Vector2(170, 88)
	next_btn.add_theme_font_size_override("font_size", 26)
	var nxt := LevelCatalog.next_id(data.id)
	next_btn.disabled = nxt == ""
	next_btn.pressed.connect(func() -> void:
		PuzzleLevelScene.next_level_path = LevelCatalog.path_for(nxt)
		get_tree().reload_current_scene())
	buttons.add_child(next_btn)

	# Kikis Playtest-Werkzeug: Feedback direkt vom Erfolgserlebnis aus.
	var fb := Button.new()
	fb.text = "Feedback geben"
	fb.add_theme_font_size_override("font_size", 20)
	fb.custom_minimum_size = Vector2(0, 64)
	fb.pressed.connect(func() -> void:
		fb.disabled = true
		var menu: Control = load("res://scenes/ui/feedback_menu.tscn").instantiate()
		menu.set_context(data.id, state.peak, data.par)
		ui.add_child(menu))
	vbox.add_child(fb)

	return dim

## Sterne als Tintentropfen gezeichnet — kein Font-Glyphen-Risiko.
class StarRow:
	extends Control
	var stars := 0

	func _draw() -> void:
		var r := 24.0
		var gap := 84.0
		for i in 3:
			var pos := Vector2(size.x * 0.5 + float(i - 1) * gap, size.y * 0.6)
			if i < stars:
				draw_circle(pos, r, PuzzleLevelScene.COLOR_ACCENT)
				draw_colored_polygon(PackedVector2Array([
					pos + Vector2(-r * 0.55, -r * 0.72),
					pos + Vector2(0, -r * 1.75),
					pos + Vector2(r * 0.55, -r * 0.72),
				]), PuzzleLevelScene.COLOR_ACCENT)
			else:
				draw_arc(pos, r, 0.0, TAU, 32, Color(PuzzleLevelScene.COLOR_INK, 0.35), 3.0)

# ---------------------------------------------------------------- Zeichnung

## Statisches Terrain + abgeleitete Zustände (Türen, Platten, Pfützen) und die
## Vorschau-Punkte gültiger Wurfziele. Ein _draw-Aufruf, keine Allokationen
## pro Frame — neu gezeichnet wird nur nach Zustandsänderungen.
class Board:
	extends Node2D
	var scene: PuzzleLevelScene
	var _reject_cell := Vector2i(-1, -1)
	var _reject_until_ms := 0

	func flash_reject(cell: Vector2i) -> void:
		_reject_cell = cell
		_reject_until_ms = Time.get_ticks_msec() + 160
		queue_redraw()
		get_tree().create_timer(0.18).timeout.connect(queue_redraw)

	func _draw() -> void:
		var g := scene.grid
		var d := scene.data
		var s := scene.state
		# Papier + Linien kommen vom Welt-Hintergrund (TextureRect),
		# Wände von der TileMapLayer — hier nur noch dynamische Elemente.
		if s == null:
			return
		for r in d.rows:
			for c in d.cols:
				var cell := Vector2i(c, r)
				_draw_cell(g, d, s, cell)
		# Vorschau: gültige Wurfziele als dezente Punkte
		if not s.dead and not s.won:
			for t in PuzzleRules.valid_throw_targets(d, s):
				draw_circle(g.cell_center(t), 6.0, Color(PuzzleLevelScene.COLOR_ACCENT, 0.30))
		# Ablehnungs-Feedback
		if _reject_cell.x >= 0 and Time.get_ticks_msec() < _reject_until_ms:
			draw_rect(g.cell_rect(_reject_cell), Color(PuzzleLevelScene.COLOR_DANGER, 0.35))

	func _draw_cell(g: PuzzleGrid, d: PuzzleLevelData, s: PuzzleState, cell: Vector2i) -> void:
		var ch := d.at(cell)
		var rect := g.cell_rect(cell)
		match ch:
			"#":
				pass  # Wände rendert die TileMapLayer
			"x":
				var m := 14.0
				var a := rect.position + Vector2(m, m)
				var b := rect.end - Vector2(m, m)
				draw_line(a, b, PuzzleLevelScene.COLOR_DANGER, 5.0)
				draw_line(Vector2(a.x, b.y), Vector2(b.x, a.y), PuzzleLevelScene.COLOR_DANGER, 5.0)
			"~":
				if s.filled.has(cell):
					draw_rect(rect.grow(-2.0), Color(PuzzleLevelScene.COLOR_INK, 0.9))
					draw_line(rect.position + Vector2(4, 6), Vector2(rect.end.x - 4, rect.position.y + 6), PuzzleLevelScene.COLOR_WATER, 3.0)
				else:
					var mid := rect.position.y + rect.size.y * 0.45
					draw_rect(Rect2(rect.position.x + 2, mid, rect.size.x - 4, rect.end.y - mid - 2), Color(PuzzleLevelScene.COLOR_WATER, 0.55))
					draw_line(Vector2(rect.position.x + 4, mid), Vector2(rect.end.x - 4, mid), PuzzleLevelScene.COLOR_WATER, 3.0)
			"P", "Q":
				var pressed := PuzzleRules.plate_pressed(d, s, 0 if ch == "P" else 1)
				var base := Rect2(rect.position.x + 8, rect.end.y - 12, rect.size.x - 16, 8)
				draw_rect(base, PuzzleLevelScene.COLOR_ACCENT if pressed else Color(PuzzleLevelScene.COLOR_ACCENT, 0.45))
				if ch == "Q":
					draw_circle(Vector2(rect.get_center().x, rect.end.y - 20), 4.0, Color(PuzzleLevelScene.COLOR_ACCENT, 0.8))
			"D", "F":
				var group := 0 if ch == "D" else 1
				var solid := PuzzleRules.is_solid(d, s, cell)
				if solid:
					draw_rect(rect.grow(-3.0), Color(PuzzleLevelScene.COLOR_ACCENT, 0.85))
					var i := rect.position.x + 8.0
					while i < rect.end.x - 4.0:
						draw_line(Vector2(i, rect.position.y + 4), Vector2(i, rect.end.y - 4), PuzzleLevelScene.COLOR_PAPER, 2.0)
						i += 10.0
				else:
					draw_rect(rect.grow(-3.0), Color(PuzzleLevelScene.COLOR_ACCENT, 0.85), false, 2.0)
				if ch == "F":
					draw_circle(rect.get_center(), 4.0, Color(PuzzleLevelScene.COLOR_ACCENT, 0.8))
			"E":
				var cpos := rect.get_center()
				draw_rect(Rect2(rect.position.x + 14, rect.position.y + 10, rect.size.x - 28, rect.size.y - 12), Color(PuzzleLevelScene.COLOR_ACCENT, 0.15))
				draw_rect(Rect2(rect.position.x + 14, rect.position.y + 10, rect.size.x - 28, rect.size.y - 12), PuzzleLevelScene.COLOR_ACCENT, false, 3.0)
				draw_circle(Vector2(cpos.x + 10, cpos.y + 6), 3.0, PuzzleLevelScene.COLOR_ACCENT)
			"o":
				if d.has_placement_points:
					draw_arc(g.cell_center(cell), 8.0, 0.0, TAU, 20, Color(PuzzleLevelScene.COLOR_INK, 0.35), 2.0)
			_:
				pass

## Fliegender Tintenklecks (Wurf/Fall) — bewusst simpel: Kreis mit Rand.
class Blob:
	extends Node2D
	var color := Color.BLACK
	var radius := 12.0

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, color)
		draw_circle(Vector2(radius * 0.3, -radius * 0.3), radius * 0.3, Color(1, 1, 1, 0.25))
