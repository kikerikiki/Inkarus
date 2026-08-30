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
const STATUE_WET_TEX := "res://textures/player/HalfEcho.png"
const BLOB_TEX := "res://textures/quirks/ink.png"
const TARGET_TEX := "res://textures/quirks/circle_01.png"
const POINT_TEX := "res://textures/quirks/circle_05.png"

## Wird vom Level-Select gesetzt, bevor die Szene gewechselt wird.
static var next_level_path: String = ""
@export_file("*.txt") var fallback_level_path: String = "res://levels/test_basic.txt"

var data: PuzzleLevelData
var state: PuzzleState
var grid: PuzzleGrid
var theme_res: WorldTheme

var board: Board
var wall_layer: TileMapLayer
# Zustandsbehaftete Element-Sprites: {"cell", "kind", "sprite"} — einmal
# gebaut, bei Zustandsänderung wird nur die Textur getauscht.
var _elements: Array[Dictionary] = []
var player_node: Node2D
var player_sprite: AnimatedSprite2D
var statue_nodes: Dictionary = {}  # Vector2i -> Node2D
var ui: CanvasLayer
var budget_label: Label
var win_overlay: Control
var _inkbar: MiniInkbar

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
	_build_elements()

	board = Board.new()
	board.scene = self
	add_child(board)

	player_node = Node2D.new()
	player_sprite = _build_player_sprite()
	player_node.add_child(player_sprite)
	_inkbar = MiniInkbar.new()
	_inkbar.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.62)
	player_node.add_child(_inkbar)
	add_child(player_node)

	_build_ui()

# ---------------------------------------------------------------- Player-Anim

const ANIM_DIR := "res://textures/player/anim"

## Player als AnimatedSprite2D aus den A3-Strips (tools/dev/make_player_anim.py).
## Die Animationen sind rein kosmetisch: Aktionen tweemen die Node-Position mit
## fester Dauer, eine laengere Animation wird schlicht abgeschnitten — niemals
## verzoegert eine Animation die Aktion. Ohne Strips: ein Frame inky_idle.
func _build_player_sprite() -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	var frame_h := 0.0
	var meta_file := FileAccess.open(ANIM_DIR + "/meta.json", FileAccess.READ)
	if meta_file != null:
		var meta: Variant = JSON.parse_string(meta_file.get_as_text())
		if typeof(meta) == TYPE_DICTIONARY:
			var fw := int(meta["frame_w"])
			var fh := int(meta["frame_h"])
			frame_h = float(fh)
			var sf := SpriteFrames.new()
			for anim_name: String in (meta["anims"] as Dictionary):
				var info: Dictionary = meta["anims"][anim_name]
				var tex := load("%s/%s.png" % [ANIM_DIR, anim_name]) as Texture2D
				if tex == null:
					continue
				sf.add_animation(anim_name)
				sf.set_animation_speed(anim_name, float(info["fps"]))
				sf.set_animation_loop(anim_name, bool(info["loop"]))
				for i in int(info["frames"]):
					var at := AtlasTexture.new()
					at.atlas = tex
					at.region = Rect2(i * fw, 0, fw, fh)
					sf.add_frame(anim_name, at)
			spr.sprite_frames = sf
	if frame_h == 0.0 or not spr.sprite_frames.has_animation("idle"):
		# Fallback ohne Anim-Strips: ein Frame inky_idle
		var sf2 := SpriteFrames.new()
		sf2.add_animation("idle")
		var ptex := load(PLAYER_TEX) as Texture2D
		sf2.add_frame("idle", ptex)
		spr.sprite_frames = sf2
		frame_h = float(ptex.get_height()) if ptex != null else PuzzleGrid.CELL_SIZE
	var target_h := PuzzleGrid.CELL_SIZE * 0.92
	var sc := target_h / frame_h
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - target_h * 0.5)
	# Einmal-Animationen (jump/land) laufen in den Idle zurueck; der Tod wird
	# vom Sofort-Reset beendet, Loops (idle/run/fall) feuern das Signal nicht.
	spr.animation_finished.connect(func() -> void:
		if spr.animation != "death":
			_play_anim("idle"))
	spr.play("idle")
	return spr

## Kosmetik-Umschalter — existiert die Animation nicht, bleibt die aktuelle.
func _play_anim(anim_name: String) -> void:
	if player_sprite.sprite_frames.has_animation(anim_name) \
			and player_sprite.animation != anim_name:
		player_sprite.play(anim_name)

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

# ---------------------------------------------------------------- Elemente

## Jedes Spielelement bekommt sein Sprite aus dem WorldTheme. Sprites werden
## in die Zelle eingepasst (skaliert und zentriert bzw. bodenbündig) — die
## Zellgröße richtet sich niemals nach der Grafik.
func _build_elements() -> void:
	var holder := Node2D.new()
	holder.name = "Elements"
	add_child(holder)
	for r in data.rows:
		for c in data.cols:
			var cell := Vector2i(c, r)
			var ch := data.at(cell)
			match ch:
				"x":
					_add_element(holder, cell, "deadly", theme_res.deadly)
				"~":
					_add_element(holder, cell, "puddle", theme_res.puddle)
				"P", "Q":
					_add_element(holder, cell, "plate", theme_res.plate_idle)
				"D", "F":
					_add_element(holder, cell, "door", theme_res.door_closed)
				_:
					if cell == data.exit_cell:
						_add_element(holder, cell, "exit", theme_res.exit_open)
					elif ch == "o" and data.has_placement_points:
						_add_element(holder, cell, "point", load(POINT_TEX))

func _add_element(holder: Node2D, cell: Vector2i, kind: String, tex: Texture2D) -> void:
	var spr := Sprite2D.new()
	_fit_element(spr, tex, kind, cell)
	holder.add_child(spr)
	_elements.append({"cell": cell, "kind": kind, "sprite": spr})

## Einpassung pro Element-Art. Fallback, wenn das Theme keine Textur liefert:
## das Element bleibt als gezeichnete Form im Board (steht in ART_INVENTORY
## unter "Fehlt").
func _fit_element(spr: Sprite2D, tex: Texture2D, kind: String, cell: Vector2i) -> void:
	spr.texture = tex
	if tex == null:
		return
	var cs := PuzzleGrid.CELL_SIZE
	var ts := tex.get_size()
	var center := grid.cell_center(cell)
	match kind:
		"deadly":
			# bodenbündig, volle Zellbreite (Spikes-Zickzack / Radierer)
			var sc := minf(cs * 0.94 / ts.x, cs * 0.94 / ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center + Vector2(0, cs * 0.5 - ts.y * sc * 0.5 - 2.0)
			spr.modulate = theme_res.deadly_modulate
		"puddle":
			# untere Zellhälfte, Muster darf sich strecken
			spr.scale = Vector2(cs / ts.x, cs * 0.5 / ts.y)
			spr.position = center + Vector2(0, cs * 0.25)
		"plate":
			# flach am Zellboden
			var sc := cs * 0.95 / ts.x
			spr.scale = Vector2(sc, sc)
			spr.position = center + Vector2(0, cs * 0.5 - ts.y * sc * 0.5)
		"door":
			var sc := cs / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center
		"exit":
			var sc := cs * 0.95 / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center
		"point":
			var sc := 26.0 / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center
			spr.modulate = Color(COLOR_INK, 0.45)
		_:
			var sc := cs / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center

## Zustandsabhängige Texturen nachziehen (Tür offen/zu, Platte gedrückt,
## Pfütze gefüllt). Wird zusammen mit board.queue_redraw() aufgerufen.
func _refresh_elements() -> void:
	if state == null:
		return
	for e in _elements:
		var cell: Vector2i = e["cell"]
		var spr: Sprite2D = e["sprite"]
		match e["kind"]:
			"door":
				var solid := PuzzleRules.is_solid(data, state, cell)
				spr.texture = theme_res.door_closed if solid else theme_res.door_open
			"plate":
				var group := 0 if data.at(cell) == "P" else 1
				var pressed := PuzzleRules.plate_pressed(data, state, group)
				var tex := theme_res.plate_pressed if pressed else theme_res.plate_idle
				if spr.texture != tex:
					_fit_element(spr, tex, "plate", cell)
			"puddle":
				if state.filled.has(cell):
					if spr.texture != _blob_tex():
						_fit_element(spr, _blob_tex(), "fill", cell)
						spr.scale *= 0.8
						spr.position = grid.cell_center(cell) + Vector2(0, PuzzleGrid.CELL_SIZE * 0.1)
				elif spr.texture != theme_res.puddle:
					_fit_element(spr, theme_res.puddle, "puddle", cell)

static var _blob_cache: Texture2D
static func _blob_tex() -> Texture2D:
	if _blob_cache == null:
		_blob_cache = load(BLOB_TEX)
	return _blob_cache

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
	_flat_glyph(back)
	back.pressed.connect(func() -> void:
		SceneFade.change_scene("res://scenes/ui/level_select.tscn"))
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
	_flat_glyph(restart)
	restart.pressed.connect(restart_level)
	ui.add_child(restart)

	Ink.changed.connect(_on_ink_changed)

## Glyph-Buttons (≡, ↺) als Tuschezeichen direkt auf dem Papier — der
## Nine-Patch-Button aus dem Theme wird bei 84 px zum unleserlichen Klecks.
func _flat_glyph(b: Button) -> void:
	var empty := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_color_override("font_color", COLOR_INK)
	b.add_theme_color_override("font_hover_color", COLOR_INK)
	b.add_theme_color_override("font_pressed_color", COLOR_ACCENT)
	b.add_theme_color_override("font_outline_color", Color(COLOR_PAPER, 0.9))
	b.add_theme_constant_override("outline_size", 8)

func _exit_tree() -> void:
	if Ink.changed.is_connected(_on_ink_changed):
		Ink.changed.disconnect(_on_ink_changed)

func _update_budget_ui() -> void:
	Ink.report(state.spent)

## Vom Ink-Signal getrieben (Pillar: Budget am Player selbst — er wird blasser
## und leicht schmaler, je mehr von ihm in der Welt steckt). Die Mini-Inkbar
## unter dem Player liefert die exakte Restmenge; die Kopfzeile nennt nur das
## Ziel (A5-Entscheidung: keine doppelte Budget-Anzeige im HUD).
## Alpha 1.0..0.35, nie unter 0.3; Tween 0.15 s.
func _on_ink_changed(spent: int, budget: int) -> void:
	budget_label.text = "Ziel: %d" % data.par
	_inkbar.update_value(spent, budget)
	var frac := 0.0 if budget <= 0 else float(spent) / float(budget)
	var alpha := maxf(lerpf(1.0, 0.35, frac), 0.3)
	var squeeze := lerpf(1.0, 0.88, frac)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player_sprite, "modulate:a", alpha, 0.15)
	tw.tween_property(player_sprite, "scale:x", absf(player_sprite.scale.y) * squeeze * -float(_facing), 0.15)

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
	player_sprite.modulate = Color.WHITE
	_play_anim("idle")
	_facing = 1
	_apply_facing()
	Ink.set_budget(data.ink)
	_sync_board()

## Ein Aufruf für "Zustand hat sich geändert": Overlay neu zeichnen und
## Element-Texturen (Tür/Platte/Pfütze) nachziehen.
func _sync_board() -> void:
	board.queue_redraw()
	_refresh_elements()

## Die Quellgrafik schaut nach LINKS — Blick nach rechts (+1) heißt spiegeln.
func _apply_facing() -> void:
	player_sprite.scale.x = absf(player_sprite.scale.y) * -float(_facing)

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
	if not state.dead:
		_play_anim("idle")
	_sync_board()

func _run_events(events: Array) -> void:
	if events.is_empty():
		return
	_busy = true
	_run_events_async(events)

func _run_events_async(events: Array) -> void:
	await _animate_events(events)
	_busy = false
	if state != null and not state.dead:
		_play_anim("idle")
	_sync_board()

func _animate_events(events: Array) -> void:
	for e: Dictionary in events:
		match e["t"]:
			"step":
				_play_anim("run")
				await _tween_player_to(e["to"], 0.09)
			"step_up":
				_play_anim("jump")
				await _tween_player_to(e["to"], 0.12)
			"fall":
				_play_anim("fall")
				var cells: int = e["to"].y - e["from"].y
				await _tween_player_to(e["to"], clampf(0.055 * cells, 0.05, 0.3))
				_play_anim("land")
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
				_sync_board()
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
		_sync_board()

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
	var blob := _make_blob()
	add_child(blob)
	var trail := _make_trail(Color(COLOR_INK, 0.55), 0.05, 0.1)
	blob.add_child(trail)
	var a := grid.cell_center(from)
	var b := grid.cell_center(to)
	var mid := (a + b) * 0.5 + Vector2(0, -PuzzleGrid.CELL_SIZE * 1.2)
	var fly := func(t: float) -> void:
		blob.position = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	var tw := create_tween()
	tw.tween_method(fly, 0.0, 1.0, 0.2)
	await tw.finished
	_release_trail(trail)
	blob.queue_free()

func _animate_echo_fall(from: Vector2i, to: Vector2i) -> void:
	var blob := _make_blob()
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
		var trail := _make_trail(Color(COLOR_ACCENT, 0.5), 0.03, 0.06, load(TARGET_TEX))
		n.add_child(trail)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(n, "position", player_node.position, 0.18)
		tw.tween_property(n, "scale", Vector2(0.02, 0.02), 0.18)
		tw.tween_property(n, "modulate:a", 0.4, 0.18)
		await tw.finished
		trail.top_level = true  # Skalierung/Alpha der Statue nicht erben
		_release_trail(trail)
		n.queue_free()

## Tinten-Trail hinter bewegten Objekten (Wurfbogen, Rücksaug-Strom).
## Partikel entstehen pro Ereignis, nie pro Frame.
func _make_trail(color: Color, scale_min: float, scale_max: float,
		tex: Texture2D = null) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex if tex != null else _blob_tex()
	p.amount = 14
	p.lifetime = 0.3
	p.local_coords = false
	p.direction = Vector2.ZERO
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 12.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.emitting = true
	return p

## Trail vom Träger lösen, ausklingen lassen, dann aufräumen.
func _release_trail(trail: CPUParticles2D) -> void:
	trail.reparent(self)
	trail.emitting = false
	get_tree().create_timer(0.4).timeout.connect(trail.queue_free)

## Fliegender Tintenklecks (Wurf/Fall) — ink.png auf ~30 px.
func _make_blob() -> Sprite2D:
	var blob := Sprite2D.new()
	var tex := _blob_tex()
	blob.texture = tex
	if tex != null:
		var sc := 30.0 / float(tex.get_height())
		blob.scale = Vector2(sc, sc)
	return blob

## Anker unten in der Zelle, damit Statue-Sprites bodenbündig stehen.
func _fit_bottom(spr: Sprite2D, tex: Texture2D, target_h: float) -> void:
	spr.texture = tex
	if tex == null:
		return
	var sc := target_h / float(tex.get_height())
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - target_h * 0.5)

func _spawn_statue_node(cell: Vector2i) -> void:
	var n := Node2D.new()
	var spr := Sprite2D.new()
	# "Nass"-Phase ist rein visuell: frisch geworfen ist das Echo der helle
	# HalfEcho, nach dem Trocknungs-Tween wird es die inky_dry-Statue.
	_fit_bottom(spr, load(STATUE_WET_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.9)
	n.add_child(spr)
	n.position = grid.cell_center(cell)
	add_child(n)
	statue_nodes[cell] = n
	n.scale = Vector2(0.6, 0.6)
	n.modulate = Color(0.35, 0.42, 0.75, 0.85)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(n, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "modulate", Color.WHITE, 0.7)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(spr):
			_fit_bottom(spr, load(STATUE_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.95))

func _remove_statue_node(cell: Vector2i) -> void:
	var n: Node2D = statue_nodes.get(cell)
	if n != null:
		statue_nodes.erase(cell)
		var tw := create_tween()
		tw.tween_property(n, "modulate:a", 0.0, 0.15)
		tw.finished.connect(n.queue_free)

func _animate_death() -> void:
	_play_anim("death")
	var tw := create_tween()
	tw.tween_property(player_sprite, "modulate", Color(1, 0.3, 0.3, 0.6), 0.25)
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

## Level-End-UI: EndOfLvlUI-Tintenpanel, Pokale statt Tropfen,
## "Nochmal / Weiter" als helle Tusche-Buttons. Mehr nicht.
func _build_win_overlay(stars: int) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.06, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var panel := PanelContainer.new()
	var panel_tex := load("res://textures/ui/EndOfLvlUI.png") as Texture2D
	if panel_tex != null:
		panel.add_theme_stylebox_override("panel",
			UiKit.stylebox(panel_tex, Rect2(1, 4, 686, 441), 46.0, 40.0, 52.0))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = ["Gelöst.", "Stark!", "Perfekt gelöst!"][stars - 1]
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", COLOR_PAPER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# Pokale: verdiente in Gold, fehlende als dunkle Silhouette
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	var pokal := load("res://textures/ui/pokal fin.png") as Texture2D
	for i in 3:
		var cup := TextureRect.new()
		cup.texture = pokal
		cup.custom_minimum_size = Vector2(84, 84)
		cup.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cup.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if i >= stars:
			cup.modulate = Color(0.28, 0.28, 0.30, 0.8)
		row.add_child(cup)
	vbox.add_child(row)

	var info := Label.new()
	var best := GameState.get_best_echoes(data.id)
	info.text = "Echos: %d — Ziel: %d — Best: %d" % [state.peak, data.par, best]
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_color_override("font_color", Color(COLOR_PAPER, 0.85))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(info)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 24)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(buttons)

	var again := UiKit.button("Nochmal", Vector2(180, 92), 26)
	again.pressed.connect(restart_level)
	buttons.add_child(again)

	var nxt := LevelCatalog.next_id(data.id)
	var next_btn := UiKit.button("Weiter", Vector2(180, 92), 26)
	next_btn.disabled = nxt == ""
	next_btn.pressed.connect(func() -> void:
		PuzzleLevelScene.next_level_path = LevelCatalog.path_for(nxt)
		get_tree().reload_current_scene())
	buttons.add_child(next_btn)

	# Kikis Playtest-Werkzeug: Feedback direkt vom Erfolgserlebnis aus.
	var fb := Button.new()
	fb.text = "Feedback geben"
	fb.flat = true
	fb.add_theme_font_size_override("font_size", 20)
	fb.add_theme_color_override("font_color", Color(COLOR_PAPER, 0.7))
	fb.custom_minimum_size = Vector2(0, 56)
	fb.focus_mode = Control.FOCUS_NONE
	fb.pressed.connect(func() -> void:
		fb.disabled = true
		var menu: Control = load("res://scenes/ui/feedback_menu.tscn").instantiate()
		menu.set_context(data.id, state.peak, data.par)
		ui.add_child(menu))
	vbox.add_child(fb)

	return dim

# ---------------------------------------------------------------- Mini-Inkbar

## A5-Entscheidung: Die Player-Transparenz bleibt die primäre Budget-Anzeige,
## diese kleine Leiste (inkbar.png + inkbar_inside.png) läuft dezent unter dem
## Player mit und macht die Restmenge exakt ablesbar. Kein HUD-Balken oben.
class MiniInkbar:
	extends Node2D
	const W := 54.0
	const H := 13.0
	var _frac := 1.0
	var _frame: Texture2D
	var _fill: Texture2D

	func _ready() -> void:
		_frame = load("res://textures/ui/inkbar.png")
		_fill = load("res://textures/ui/inkbar_inside.png")
		modulate = Color(1, 1, 1, 0.85)
		queue_redraw()

	func update_value(spent: int, budget: int) -> void:
		_frac = 1.0 if budget <= 0 else clampf(1.0 - float(spent) / float(budget), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var origin := Vector2(-W * 0.5, -H * 0.5)
		if _frame == null or _fill == null:
			draw_rect(Rect2(origin, Vector2(W * _frac, H)), Color(0.1, 0.09, 0.08, 0.8))
			return
		if _frac > 0.03:
			var pad := Vector2(3.0, 2.5)
			var inner_w := (W - pad.x * 2.0) * _frac
			draw_texture_rect_region(_fill,
				Rect2(origin + pad, Vector2(inner_w, H - pad.y * 2.0)),
				Rect2(Vector2.ZERO, Vector2(_fill.get_width() * _frac, _fill.get_height())))
		draw_texture_rect(_frame, Rect2(origin, Vector2(W, H)), false)

# ---------------------------------------------------------------- Zeichnung

## Nur noch dynamische Overlays: Wurfziel-Vorschau (circle_01, dezent getönt)
## und das Ablehnungs-Aufblitzen. Alles andere sind Sprites/Tiles.
## Ein _draw-Aufruf, keine Allokationen pro Frame — neu gezeichnet wird nur
## nach Zustandsänderungen.
class Board:
	extends Node2D
	var scene: PuzzleLevelScene
	var _reject_cell := Vector2i(-1, -1)
	var _reject_until_ms := 0
	var _target_tex: Texture2D

	func _ready() -> void:
		_target_tex = load(PuzzleLevelScene.TARGET_TEX)

	func flash_reject(cell: Vector2i) -> void:
		_reject_cell = cell
		_reject_until_ms = Time.get_ticks_msec() + 160
		queue_redraw()
		get_tree().create_timer(0.18).timeout.connect(queue_redraw)

	func _draw() -> void:
		var g := scene.grid
		var d := scene.data
		var s := scene.state
		if s == null:
			return
		# Vorschau: gültige Wurfziele als dezente Tintenpunkte
		if not s.dead and not s.won:
			for t in PuzzleRules.valid_throw_targets(d, s):
				var r := 11.0
				if _target_tex != null:
					draw_texture_rect(_target_tex,
						Rect2(g.cell_center(t) - Vector2(r, r), Vector2(r, r) * 2.0),
						false, Color(PuzzleLevelScene.COLOR_ACCENT, 0.55))
				else:
					draw_circle(g.cell_center(t), 6.0, Color(PuzzleLevelScene.COLOR_ACCENT, 0.30))
		# Ablehnungs-Feedback
		if _reject_cell.x >= 0 and Time.get_ticks_msec() < _reject_until_ms:
			draw_rect(g.cell_rect(_reject_cell), Color(PuzzleLevelScene.COLOR_DANGER, 0.35))
