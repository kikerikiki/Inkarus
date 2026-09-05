class_name PuzzleLevelScene
extends Node2D

## Das eine Level-Script für alle Level. Lädt eine Leveldatei, baut die Szene
## zur Laufzeit auf, übersetzt Taps in Regel-Aktionen und animiert die
## Ereignisliste, die PuzzleRules zurückgibt.
##
## Tap läuft. Ziehen vom Ritter wirft. Ziehen vom Echo zum Ritter saugt.
## Keine Absicht wird aus der Reichweite des Zieles erraten.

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
const TARGET_TEX := "res://textures/quirks/circle_01.png"  # Saug-Partikel

## Wird vom Level-Select gesetzt, bevor die Szene gewechselt wird.
static var next_level_path: String = ""
## Nur für Dev-Screenshots (tools/dev): erzwingt einen Weltstil (0 = aus).
static var theme_override_world: int = 0
@export_file("*.txt") var fallback_level_path: String = "res://levels/test_basic.txt"

var data: PuzzleLevelData
var state: PuzzleState
var grid: PuzzleGrid
var theme_res: WorldTheme

var board: Board
var wall_painter: WallPainter
# Zustandsbehaftete Element-Sprites: {"cell", "kind", "sprite"} — einmal
# gebaut, bei Zustandsänderung wird nur die Textur getauscht.
var _elements: Array[Dictionary] = []
# Gezeichnete Pfützenzellen (Lauf C2): Vector2i -> PuddleCell
var _puddles: Dictionary = {}
# Gezeichnete Türen (Lauf C3): Vector2i -> DoorCell
var _doors: Dictionary = {}
# Ausgang mit gezeichnetem Rahmen + Erreichbarkeits-Glühen (Lauf C4)
var _exit_cell_node: ExitCell
# Platzierungspunkte ('o') — zeichnet das Board als Tintenringe
var point_cells: Array[Vector2i] = []
var player_node: Node2D
var player_sprite: AnimatedSprite2D
# Objekt-Nodes (Statuen/nasse Echos/Blöcke/Boulder), von _sync_objects aus dem
# Zustand diff-synchronisiert: "kind:cell"-String -> Node2D
var _obj_nodes: Dictionary = {}
var _eater_nodes: Array = []
# Mechanik-Zellen (Runde 3): Vector2i -> MechCell (Sprite oder gezeichnet)
var _mechs: Dictionary = {}
var ui: CanvasLayer
var budget_label: Label
var win_overlay: Control
var _inkbar: MiniInkbar

var _busy := false
var _facing := 1
var _run_id := 0
var _action_tweens: Array[Tween] = []
var _effects: Node2D
var _player_scale := Vector2.ONE
var gesture := InkGesture.new()
var feedback: Label
var _feedback_tween: Tween

signal level_finished(peak: int, par: int)

func _ready() -> void:
	var path := next_level_path if next_level_path != "" else fallback_level_path
	data = PuzzleLevelData.load_from_file(path)
	if data.error != "":
		push_error("Levelfehler in %s: %s" % [path, data.error])
		return
	grid = PuzzleGrid.new(data.cols, data.rows, get_viewport_rect().size)
	_build_scene()
	_reset_state()

# ---------------------------------------------------------------- Aufbau

func _build_scene() -> void:
	if theme_override_world > 0:
		theme_res = load("res://themes/world_%d.tres" % theme_override_world) as WorldTheme
	else:
		theme_res = WorldTheme.for_level(data.id)
	_build_background()
	_build_walls()
	_build_elements()

	board = Board.new()
	board.scene = self
	add_child(board)

	player_node = Node2D.new()
	player_sprite = _build_player_sprite()
	_player_scale = player_sprite.scale
	player_node.add_child(player_sprite)
	_inkbar = MiniInkbar.new()
	_inkbar.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.62)
	player_node.add_child(_inkbar)
	add_child(player_node)
	_effects = Node2D.new()
	add_child(_effects)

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
	var char_h := 0.0
	var meta_file := FileAccess.open(ANIM_DIR + "/meta.json", FileAccess.READ)
	if meta_file != null:
		var meta: Variant = JSON.parse_string(meta_file.get_as_text())
		if typeof(meta) == TYPE_DICTIONARY:
			var fw := int(meta["frame_w"])
			var fh := int(meta["frame_h"])
			frame_h = float(fh)
			char_h = float(meta.get("char_h", fh))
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
	if char_h <= 0.0:
		char_h = frame_h
	# C5: Die FIGUR (nicht der Frame samt Splatter-Rand) nimmt rund eine
	# volle Zellhöhe ein — sie ist das einzige, was der Spieler verfolgt.
	var sc := PuzzleGrid.CELL_SIZE * 1.0 / char_h
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0, PuzzleGrid.CELL_SIZE * 0.5 - frame_h * sc * 0.5)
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
## Ohne Textur (z. B. Maschinen-Welt: kein Asset) trägt eine Farbfläche in
## background_modulate. mouse_filter IGNORE, sonst frisst das Control die
## Taps vor _unhandled_input.
func _build_background() -> void:
	if theme_res.background != null:
		var bg := TextureRect.new()
		bg.texture = theme_res.background
		bg.modulate = theme_res.background_modulate
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.size = get_viewport_rect().size
		add_child(bg)
	else:
		var solid := ColorRect.new()
		solid.color = theme_res.background_modulate
		solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		solid.size = get_viewport_rect().size
		add_child(solid)

	if theme_res.field_paper != null:
		var paper := TextureRect.new()
		paper.texture = theme_res.field_paper
		paper.modulate = theme_res.field_paper_modulate
		paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var margin := PuzzleGrid.CELL_SIZE * 0.35
		paper.position = grid.cell_top_left(Vector2i.ZERO) - Vector2(margin, margin)
		paper.size = Vector2(data.cols, data.rows) * PuzzleGrid.CELL_SIZE + Vector2(margin, margin) * 2.0
		paper.clip_contents = true
		add_child(paper)

## Wände zeichnet der WallPainter prozedural aus dem Weltstil — einmal beim
## Aufbau, danach cached der CanvasItem. Keine Atlanten, keine Arbeit pro Frame.
func _build_walls() -> void:
	wall_painter = WallPainter.new()
	add_child(wall_painter)
	wall_painter.setup(data, grid, theme_res)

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
					var puddle := PuddleCell.new()
					holder.add_child(puddle)
					puddle.setup(cell, grid.cell_top_left(cell), theme_res)
					_puddles[cell] = puddle
				"P", "Q":
					_add_element(holder, cell, "plate", theme_res.plate_idle)
				"D", "F":
					var door := DoorCell.new()
					holder.add_child(door)
					door.setup(cell, grid.cell_top_left(cell), theme_res, data)
					_doors[cell] = door
				"i", "V", "H", "L", "R", "N", "a", "^", "c", "l", "z", "p", \
				"f", "G", "j", "m", "h", "t", "[", "]", "<", ">":
					var mech := MechCell.new()
					holder.add_child(mech)
					mech.setup(ch, cell, grid.cell_top_left(cell), theme_res, data)
					_mechs[cell] = mech
				_:
					if cell == data.exit_cell:
						_exit_cell_node = ExitCell.new()
						holder.add_child(_exit_cell_node)
						_exit_cell_node.setup(cell, grid.cell_top_left(cell), theme_res)
					elif ch == "o" and data.has_placement_points:
						point_cells.append(cell)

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
		"plate":
			# flach am Zellboden
			var sc := cs * 0.95 / ts.x
			spr.scale = Vector2(sc, sc)
			spr.position = center + Vector2(0, cs * 0.5 - ts.y * sc * 0.5)
		"door":
			var sc := cs / maxf(ts.x, ts.y)
			spr.scale = Vector2(sc, sc)
			spr.position = center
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
			"plate":
				var group := 0 if data.at(cell) == "P" else 1
				var pressed := PuzzleRules.plate_pressed(data, state, group)
				var tex := theme_res.plate_pressed if pressed else theme_res.plate_idle
				if spr.texture != tex:
					_fit_element(spr, tex, "plate", cell)
			_:
				pass
	for cell: Vector2i in _puddles:
		(_puddles[cell] as PuddleCell).set_filled(state.filled.has(cell))
	for cell: Vector2i in _doors:
		(_doors[cell] as DoorCell).set_solid(PuzzleRules.is_solid(data, state, cell))
	for cell: Vector2i in _mechs:
		(_mechs[cell] as MechCell).refresh(state)
	if _exit_cell_node != null:
		var reachable := state.won or state.player == data.exit_cell \
			or not PuzzleRules.pathfind(data, state, data.exit_cell).is_empty()
		_exit_cell_node.set_reachable(reachable)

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
	title.offset_top = 58
	ui.add_child(title)

	budget_label = Label.new()
	budget_label.add_theme_font_size_override("font_size", 22)
	budget_label.add_theme_color_override("font_color", Color(COLOR_INK, 0.55))
	budget_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	budget_label.offset_top = 98
	ui.add_child(budget_label)

	var back := GlyphButton.new("menu")
	back.custom_minimum_size = Vector2(84, 84)
	back.position = Vector2(16, 48)
	back.pressed.connect(func() -> void:
		SceneFade.change_scene("res://scenes/ui/level_select.tscn"))
	ui.add_child(back)

	var restart := GlyphButton.new("restart")
	restart.custom_minimum_size = Vector2(104, 104)
	restart.anchor_left = 0.5
	restart.anchor_right = 0.5
	restart.anchor_top = 1.0
	restart.anchor_bottom = 1.0
	restart.offset_left = -52
	restart.offset_right = 52
	restart.offset_top = -152
	restart.offset_bottom = -48
	restart.pressed.connect(restart_level)
	ui.add_child(restart)
	feedback = Label.new()
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	feedback.offset_top = -202
	feedback.offset_bottom = -158
	feedback.add_theme_font_size_override("font_size", 26)
	feedback.add_theme_color_override("font_color", COLOR_INK)
	feedback.add_theme_color_override("font_outline_color", COLOR_PAPER)
	feedback.add_theme_constant_override("outline_size", 8)
	ui.add_child(feedback)

	Ink.changed.connect(_on_ink_changed)

## Gezeichnete Tusche-Glyphen (Menü ≡, Restart ↺) statt Font-Zeichen (C4).
class GlyphButton:
	extends Button
	var glyph := "menu"

	func _init(p_glyph: String) -> void:
		glyph = p_glyph
		focus_mode = Control.FOCUS_NONE
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, empty)

	func _draw() -> void:
		var ink := PuzzleLevelScene.COLOR_ACCENT if is_pressed() else PuzzleLevelScene.COLOR_INK
		var c := size * 0.5
		match glyph:
			"menu":
				for i in 3:
					var y := c.y + (float(i) - 1.0) * 11.0
					var wob := WallPainter._hs(i, 3, 5) * 1.5
					draw_line(Vector2(c.x - 15.0, y + wob), Vector2(c.x + 15.0, y - wob),
						ink, 4.0, true)
			"restart":
				var r := 16.0
				draw_arc(c, r, -PI * 0.35, PI * 1.25, 20, ink, 4.0, true)
				var tip := c + Vector2.from_angle(-PI * 0.35) * r
				var dir := Vector2.from_angle(-PI * 0.35 + PI * 0.5)
				draw_colored_polygon(PackedVector2Array([
					tip + dir * 7.0,
					tip - dir * 5.0 + dir.orthogonal() * 6.0,
					tip - dir * 5.0 - dir.orthogonal() * 6.0,
				]), ink)

func _exit_tree() -> void:
	if Ink.changed.is_connected(_on_ink_changed):
		Ink.changed.disconnect(_on_ink_changed)

func _update_budget_ui() -> void:
	# Tintenfässer können das Budget zur Laufzeit erhöhen
	Ink.budget = PuzzleRules.budget_of(data, state)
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
	var alpha := maxf(lerpf(1.0, 0.4, frac), 0.35)  # nie unter 0.35 (C5)
	var squeeze := lerpf(1.0, 0.88, frac)
	var tw := _action_tween()
	tw.set_parallel(true)
	tw.tween_property(player_sprite, "modulate:a", alpha, 0.15)
	tw.tween_property(player_sprite, "scale:x", absf(player_sprite.scale.y) * squeeze * -float(_facing), 0.15)

# ---------------------------------------------------------------- Reset

func restart_level() -> void:
	_reset_state()

## Deterministischer Reset ohne Szenenreload: Zustand neu aus den Leveldaten,
## alle dynamischen Nodes weg, fertig. Kein Ladebalken, keine Wartezeit.
func _reset_state() -> void:
	gesture.clear()
	if feedback != null:
		feedback.text = ""
	_run_id += 1
	for tween in _action_tweens:
		if tween.is_valid():
			tween.kill()
			# Wake suspended actions so their generation checks can release them.
			tween.finished.emit()
	_action_tweens.clear()
	for effect in _effects.get_children():
		effect.queue_free()
	_busy = false
	for n: Node in _obj_nodes.values():
		n.queue_free()
	_obj_nodes.clear()
	for n: Node in _eater_nodes:
		n.queue_free()
	_eater_nodes.clear()
	if win_overlay != null:
		win_overlay.queue_free()
		win_overlay = null
	state = PuzzleRules.initial_state(data)
	player_node.position = grid.cell_center(state.player)
	player_sprite.modulate = Color.WHITE
	player_sprite.scale = _player_scale
	_play_anim("idle")
	_facing = 1
	_apply_facing()
	Ink.set_budget(data.ink)
	_sync_board()

## Ein Aufruf für "Zustand hat sich geändert": Overlay neu zeichnen und
## Element-Texturen (Tür/Platte/Pfütze) nachziehen.
func _sync_board() -> void:
	if state != null and not state.dead and not state.won:
		board.update_targets(PuzzleRules.valid_throw_targets(data, state))
	else:
		var none: Array[Vector2i] = []
		board.update_targets(none)
	board.queue_redraw()
	_refresh_elements()
	_sync_objects()

## Die Quellgrafik schaut nach LINKS — Blick nach rechts (+1) heißt spiegeln.
func _apply_facing() -> void:
	player_sprite.scale.x = absf(player_sprite.scale.y) * -float(_facing)

# ---------------------------------------------------------------- Input

func _input(event: InputEvent) -> void:
	# An owned gesture must also end over HUD controls or outside the board.
	if gesture.finger == -1:
		return
	if event is InputEventScreenDrag and event.index == gesture.finger:
		gesture.move(event.index, event.position)
		_preview_gesture()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and not event.pressed and event.index == gesture.finger:
		var action := gesture.finish(event.index, event.position, event.canceled)
		board.queue_redraw()
		feedback.text = ""
		if not _busy and not action.is_empty():
			_finish_gesture(action)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		gesture.clear()
		if feedback != null:
			feedback.text = ""
		if board != null:
			board.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if not _busy and state != null and not state.won:
				gesture.begin(event.index, event.position, grid, state)
		else:
			var action := gesture.finish(event.index, event.position, event.canceled)
			board.queue_redraw()
			if not _busy and not action.is_empty():
				_finish_gesture(action)
	elif event is InputEventScreenDrag:
		gesture.move(event.index, event.position)
		_preview_gesture()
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
	if cell == state.player:
		_message("Ziehen: Tinte werfen")
		return
	# Tapping a solid statue means standing on it, never consuming it.
	if state.statues.has(cell):
		cell += Vector2i.UP
	var moves := PuzzleRules.pathfind(data, state, cell)
	if not moves.is_empty():
		_run_walk(moves)
		return
	# 4. Ablehnung
	_reject(cell, "Kein sicherer Weg")

func _finish_gesture(action: Dictionary) -> void:
	var cell := grid.world_to_cell(action.position)
	if not grid.in_bounds(cell):
		_message("Abgebrochen")
		return
	if action.kind == "walk":
		_on_tap(action.position)
		return
	var source: Vector2i = action.source
	var reason := _gesture_reason(action.kind, source, cell)
	if reason != "":
		_reject(cell, reason)
		return
	feedback.text = ""
	_face_towards(cell if action.kind == "throw" else source)
	if action.kind == "throw":
		_run_events(PuzzleRules.apply_throw(data, state, cell))
	else:
		_run_events(PuzzleRules.apply_suck(data, state, source))

func _gesture_reason(kind: String, source: Vector2i, target: Vector2i) -> String:
	if kind == "throw":
		if state.spent >= PuzzleRules.budget_of(data, state):
			return "Keine Tinte – ein Echo zurückziehen"
		if PuzzleRules.manhattan(state.player, target) > data.radius:
			return "Zu weit"
		if not PuzzleRules.line_of_sight(data, state, state.player, target):
			return "Keine freie Sichtlinie"
		if PuzzleRules.throw_outcome(data, state, target).is_empty():
			if target == state.player:
				return "Vom Ritter wegziehen"
			if PuzzleRules.is_solid(data, state, target) or PuzzleRules.obj_at(state, target) != "":
				return "Diese Stelle ist belegt"
			if data.at(target) == "E":
				return "Der Ausgang muss frei bleiben"
			if data.has_placement_points and data.at(target) != "o" and data.at(target) != "~":
				return "Hier trägt nur eine markierte Stelle Tinte"
			return "Hier findet die Tinte keinen Halt"
	else:
		if target != state.player:
			return "Zum Ritter zurückziehen"
		if data.at(source) == "t":
			return "Dieses Echo klebt fest"
		if PuzzleRules.manhattan(state.player, source) > data.radius:
			return "Echo zu weit entfernt"
		if not PuzzleRules.line_of_sight(data, state, state.player, source):
			return "Keine freie Sichtlinie"
		if not PuzzleRules.can_suck(data, state, source):
			return "Dieses Echo lässt sich nicht zurückholen"
	return ""

func _preview_gesture() -> void:
	if gesture.finger == -1 or not gesture.dragged:
		return
	if gesture.intent == "walk":
		return
	var target := grid.world_to_cell(gesture.position)
	var reason := "Abbrechen" if not grid.in_bounds(target) else _gesture_reason(gesture.intent, gesture.source, target)
	_message(reason if reason != "" else ("Loslassen: werfen" if gesture.intent == "throw" else "Loslassen: zurückholen"), false)
	board.queue_redraw()

func _message(text: String, fade: bool = true) -> void:
	if _feedback_tween != null:
		_feedback_tween.kill()
	feedback.text = text
	feedback.modulate.a = 1.0
	if fade:
		_feedback_tween = create_tween()
		_feedback_tween.tween_interval(1.8)
		_feedback_tween.tween_property(feedback, "modulate:a", 0.0, 0.25)

func _face_towards(cell: Vector2i) -> void:
	if cell.x != state.player.x:
		_facing = 1 if cell.x > state.player.x else -1
		_apply_facing()

func _reject(cell: Vector2i, reason: String = "Hier geht es nicht weiter") -> void:
	board.flash_reject(cell)
	_message(reason)

# ---------------------------------------------------------------- Animation

func _run_walk(moves: Array) -> void:
	_busy = true
	_run_walk_async(moves)

## Führt die Aktionsliste des Pathfindings aus: ["m", dx] oder ["c", dy].
func _run_walk_async(moves: Array) -> void:
	var run_id := _run_id
	for action: Array in moves:
		var ev: Array
		if action[0] == "m":
			ev = PuzzleRules.apply_move(data, state, action[1])
			if not ev.is_empty():
				_facing = action[1]
				_apply_facing()
		else:
			ev = PuzzleRules.apply_climb(data, state, action[1])
		if ev.is_empty():
			break
		await _animate_events(ev)
		if run_id != _run_id:
			return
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
	var run_id := _run_id
	await _animate_events(events)
	if run_id != _run_id:
		return
	_busy = false
	if state != null and not state.dead:
		_play_anim("idle")
	_sync_board()

func _animate_events(events: Array) -> void:
	var run_id := _run_id
	for e: Dictionary in events:
		if run_id != _run_id:
			return
		match e["t"]:
			"step":
				_play_anim("run")
				await _tween_player_to(e["to"], 0.09)
			"step_up":
				_play_anim("jump")
				await _tween_player_to(e["to"], 0.12)
			"climb":
				_play_anim("jump")
				await _tween_player_to(e["to"], 0.11)
			"teleport":
				player_node.position = grid.cell_center(e["to"])
				await get_tree().create_timer(0.06).timeout
			"fall":
				_play_anim("fall")
				var cells: int = e["to"].y - e["from"].y
				await _tween_player_to(e["to"], clampf(0.055 * maxi(cells, 1), 0.05, 0.3))
				if run_id != _run_id:
					return
				_play_anim("land")
			"throw":
				await _animate_throw(e["from"], e["to"])
			"echo_fall":
				await _animate_echo_fall(e["from"], e["to"])
			"statue":
				_sync_objects()
				await get_tree().create_timer(0.05).timeout
			"fill":
				var at: Vector2i = e["at"]
				if _puddles.has(at):
					# Aufschlagstelle: leicht zur Herkunftsseite versetzt
					var from_cell: Vector2i = e.get("from", at)
					var impact := 0.5 + clampf(float(from_cell.x - at.x), -1.0, 1.0) * 0.25
					(_puddles[at] as PuddleCell).fill_animated(impact)
				_sync_board()
				await get_tree().create_timer(0.25).timeout
			"suck":
				await _animate_suck(e["from"])
				if run_id != _run_id:
					return
				_update_budget_ui()
			"ink_pickup", "ink_drain":
				_update_budget_ui()
			"death":
				await _animate_death()
				return
			"win":
				_show_win()
			_:
				pass  # obj_fall/obj_gone/eaten/... deckt der Objekt-Resync ab
		if run_id != _run_id:
			return
		_sync_board()

## Restart cancels animation ownership as well as the logical action list.
func _action_tween() -> Tween:
	_action_tweens = _action_tweens.filter(func(t: Tween) -> bool: return t.is_valid())
	var tween := create_tween()
	_action_tweens.append(tween)
	return tween

func _tween_player_to(cell: Vector2i, dur: float) -> void:
	var tw := _action_tween()
	tw.tween_property(player_node, "position", grid.cell_center(cell), dur)
	await tw.finished

func _animate_throw(from: Vector2i, to: Vector2i) -> void:
	var run_id := _run_id
	# Pillar: das Echo entsteht sichtbar aus dem Player heraus. Squash am
	# Player, Tintenbogen zum Ziel (~0.2 s), dort formt es sich.
	_update_budget_ui()
	var squash := _action_tween()
	squash.tween_property(player_sprite, "scale:y", absf(player_sprite.scale.y) * 0.85, 0.06)
	squash.tween_property(player_sprite, "scale:y", absf(player_sprite.scale.y), 0.08)
	var blob := _make_blob()
	_effects.add_child(blob)
	var trail := _make_trail(Color(COLOR_INK, 0.55), 0.05, 0.1)
	blob.add_child(trail)
	var a := grid.cell_center(from)
	var b := grid.cell_center(to)
	var mid := (a + b) * 0.5 + Vector2(0, -PuzzleGrid.CELL_SIZE * 1.2)
	var fly := func(t: float) -> void:
		blob.position = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
	var tw := _action_tween()
	tw.tween_method(fly, 0.0, 1.0, 0.2)
	await tw.finished
	if run_id != _run_id:
		return
	_release_trail(trail)
	blob.queue_free()

func _animate_echo_fall(from: Vector2i, to: Vector2i) -> void:
	var run_id := _run_id
	var blob := _make_blob()
	blob.position = grid.cell_center(from)
	_effects.add_child(blob)
	var cells := to.y - from.y
	var tw := _action_tween()
	tw.tween_property(blob, "position", grid.cell_center(to), clampf(0.045 * cells, 0.04, 0.25))
	await tw.finished
	if run_id != _run_id:
		return
	blob.queue_free()

func _animate_suck(from: Vector2i) -> void:
	var run_id := _run_id
	# Pillar: sichtbarer Tintenstrom von der Statue zurück in den Player.
	# Der Objekt-Node selbst verschwindet über den Resync; hier fliegt ein
	# Geist-Klecks mit Trail zum Player.
	var ghost := _make_blob()
	ghost.position = grid.cell_center(from)
	_effects.add_child(ghost)
	var trail := _make_trail(Color(COLOR_ACCENT, 0.5), 0.03, 0.06, load(TARGET_TEX))
	ghost.add_child(trail)
	var tw := _action_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "position", player_node.position, 0.18)
	tw.tween_property(ghost, "modulate:a", 0.3, 0.18)
	await tw.finished
	if run_id != _run_id:
		return
	_release_trail(trail)
	ghost.queue_free()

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
	trail.reparent(_effects)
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

# ---------------------------------------------------------------- Objekt-Resync

## Diff-Synchronisation aller Objekt-Nodes (Statuen "s", nasse Echos "w",
## Schiebeblöcke "b", Boulder "o") mit dem Regelzustand. Neue Objekte poppen
## ein, verschwundene faden aus, gleiche Zellen bleiben unangetastet.
## Damit brauchen die 20+ Mechaniken keine eigenen Animationspfade.
func _sync_objects() -> void:
	if state == null:
		return
	var desired: Dictionary = {}
	for cell: Vector2i in state.statues:
		desired["s:%s" % cell] = [cell, "s"]
	for cell: Vector2i in state.wet:
		desired["w:%s" % cell] = [cell, "w"]
	for cell: Vector2i in state.blocks:
		desired["b:%s" % cell] = [cell, "b"]
	for cell: Vector2i in state.boulders:
		desired["o:%s" % cell] = [cell, "o"]
	for key: String in _obj_nodes.keys():
		if not desired.has(key):
			var n: Node2D = _obj_nodes[key]
			_obj_nodes.erase(key)
			var tw := create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 0.15)
			tw.finished.connect(n.queue_free)
	for key: String in desired:
		if _obj_nodes.has(key):
			continue
		var cell: Vector2i = desired[key][0]
		var kind: String = desired[key][1]
		var n := _make_object_node(kind)
		n.position = grid.cell_center(cell)
		add_child(n)
		_obj_nodes[key] = n
		n.scale = Vector2(0.6, 0.6)
		var tw := create_tween()
		tw.tween_property(n, "scale", Vector2.ONE, 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Ink Eater aus dem Zustand
	while _eater_nodes.size() < state.eaters.size():
		var en := _make_object_node("k")
		add_child(en)
		_eater_nodes.append(en)
	while _eater_nodes.size() > state.eaters.size():
		(_eater_nodes.pop_back() as Node).queue_free()
	for i in state.eaters.size():
		var e: Array = state.eaters[i]
		var node: Node2D = _eater_nodes[i]
		var target: Vector2 = grid.cell_center(e[0])
		if node.position.distance_to(target) > 1.0:
			var tw2 := create_tween()
			tw2.tween_property(node, "position", target, 0.12)
		node.scale.x = absf(node.scale.x) * float(e[1])

func _make_object_node(kind: String) -> Node2D:
	var n := Node2D.new()
	var spr := Sprite2D.new()
	match kind:
		"s":
			_fit_bottom(spr, load(STATUE_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.95)
		"w":
			# nasses Echo: heller HalfEcho, bläulich — trocknet sichtbar via
			# Resync (w-Node weg, s-Node da)
			_fit_bottom(spr, load(STATUE_WET_TEX) as Texture2D, PuzzleGrid.CELL_SIZE * 0.85)
			spr.modulate = Color(0.30, 0.65, 0.95)
		"b":
			_fit_bottom(spr, load("res://textures/quirks/MoveAbleScribblew.png") as Texture2D,
				PuzzleGrid.CELL_SIZE * 0.4)
		"o":
			var tex := load("res://textures/quirks/ink.png") as Texture2D
			spr.texture = tex
			if tex != null:
				var sc := PuzzleGrid.CELL_SIZE * 0.85 / float(tex.get_height())
				spr.scale = Vector2(sc, sc)
		"k":
			var ktex := load("res://textures/quirks/InkEater.png") as Texture2D
			spr.texture = ktex
			if ktex != null:
				var ksc := PuzzleGrid.CELL_SIZE * 0.9 / float(ktex.get_height())
				spr.scale = Vector2(ksc, ksc)
	n.add_child(spr)
	if kind == "s" or kind == "w":
		var mark := EchoMark.new()
		mark.wet = kind == "w"
		n.add_child(mark)
	return n

## Shape as well as colour: liquid pool and drops versus a flat stone base.
class EchoMark:
	extends Node2D
	var wet := false
	func _draw() -> void:
		if wet:
			var blue := Color(0.12, 0.46, 0.74)
			draw_arc(Vector2(0, 26), 23, 0, PI, 20, blue, 5, true)
			for x in [-16, 0, 16]:
				draw_line(Vector2(x, 23), Vector2(x, 34), blue, 4, true)
				draw_circle(Vector2(x, 35), 4, blue)
			draw_arc(Vector2(8, -9), 8, -PI, -PI * 0.4, 10, Color.WHITE, 3, true)
		else:
			draw_line(Vector2(-24, 32), Vector2(24, 32), COLOR_PAPER, 9, true)
			draw_line(Vector2(-24, 32), Vector2(24, 32), COLOR_INK, 4, true)

func _animate_death() -> void:
	var run_id := _run_id
	_play_anim("death")
	var tw := _action_tween()
	tw.tween_property(player_sprite, "modulate", Color(1, 0.3, 0.3, 0.6), 0.25)
	await tw.finished
	if run_id != _run_id:
		return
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
	var next_btn := UiKit.button("Welten" if nxt == "" else "Weiter", Vector2(180, 92), 26)
	next_btn.pressed.connect(func() -> void:
		if nxt == "":
			SceneFade.change_scene("res://scenes/ui/world_select.tscn")
			return
		PuzzleLevelScene.next_level_path = LevelCatalog.path_for(nxt)
		SceneFade.change_scene("res://scenes/puzzle/puzzle_level.tscn"))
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

## Nur noch dynamische Overlays, alles gezeichnet (Lauf C4):
## Wurfziel-Ringe (blühen beim Erscheinen kurz auf), statische
## Platzierungspunkt-Ringe ('o') und der rote Ablehnungs-Klecks, der
## wegtrocknet. Redraws nur bei Zustandswechseln und während der kurzen
## Bloom-/Trocken-Tweens.
class Board:
	extends Node2D
	var scene: PuzzleLevelScene
	var _targets: Array[Vector2i] = []
	var _bloom := 1.0
	var _reject_cell := Vector2i(-1, -1)
	var _reject_strength := 0.0
	var _tw_bloom: Tween
	var _tw_reject: Tween

	## Neue Wurfziel-Menge: bei Änderung blühen die Ringe einmal kurz auf.
	func update_targets(t: Array[Vector2i]) -> void:
		if t != _targets:
			_targets = t
			if _tw_bloom != null:
				_tw_bloom.kill()
			if not _targets.is_empty():
				_bloom = 0.0
				_tw_bloom = create_tween()
				_tw_bloom.tween_method(func(v: float) -> void:
					_bloom = v
					queue_redraw(), 0.0, 1.0, 0.2)
		queue_redraw()

	## Roter Tintenklecks, der in ~0.28 s wegtrocknet.
	func flash_reject(cell: Vector2i) -> void:
		_reject_cell = cell
		if _tw_reject != null:
			_tw_reject.kill()
		_tw_reject = create_tween()
		_tw_reject.tween_method(func(v: float) -> void:
			_reject_strength = v
			queue_redraw(), 1.0, 0.0, 0.28)

	func _draw() -> void:
		var g := scene.grid
		var s := scene.state
		if s == null:
			return
		var gesture := scene.gesture
		if gesture.finger != -1 and gesture.dragged and gesture.intent != "walk":
			var target := g.world_to_cell(gesture.position)
			var valid := g.in_bounds(target) and scene._gesture_reason(gesture.intent, gesture.source, target) == ""
			var color := PuzzleLevelScene.COLOR_ACCENT if valid else PuzzleLevelScene.COLOR_DANGER
			var start := g.cell_center(gesture.source)
			draw_line(start, gesture.position, Color(color, 0.75), 4, true)
			if g.in_bounds(target):
				draw_rect(g.cell_rect(target).grow(-5), color, false, 4)
				if not valid:
					var c := g.cell_center(target)
					draw_line(c - Vector2(10, 10), c + Vector2(10, 10), color, 4, true)
				if valid and gesture.intent == "throw":
					var outcome := PuzzleRules.throw_outcome(scene.data, s, target)
					draw_arc(g.cell_center(outcome.cell), 24, 0, TAU, 30, color, 3, true)
		# Platzierungspunkte: dünne, ruhige Tintenringe
		for p in scene.point_cells:
			draw_arc(g.cell_center(p), 8.5, 0.0, TAU, 22,
				Color(PuzzleLevelScene.COLOR_INK, 0.4), 1.8, true)
		# Wurfziele: Ring mit Aufblüh-Animation
		if not s.dead and not s.won and gesture.finger != -1 and gesture.intent == "throw":
			var radius := lerpf(4.5, 10.0, _bloom)
			var alpha := lerpf(0.95, 0.6, _bloom)
			for t in _targets:
				draw_arc(g.cell_center(t), radius, 0.0, TAU, 22,
					Color(PuzzleLevelScene.COLOR_ACCENT, alpha), 2.2, true)
		# Ablehnung: unregelmäßiger roter Klecks + zwei Spritzer
		if _reject_strength > 0.0 and _reject_cell.x >= 0:
			var c := g.cell_center(_reject_cell)
			var pts := PackedVector2Array()
			var n := 9
			for i in n:
				var ang := TAU * float(i) / float(n)
				var rad := 13.0 + WallPainter._h01(_reject_cell.x, _reject_cell.y, i) * 9.0
				pts.append(c + Vector2.from_angle(ang) * rad)
			draw_colored_polygon(pts, Color(PuzzleLevelScene.COLOR_DANGER, 0.55 * _reject_strength))
			for i in 2:
				var off := Vector2(WallPainter._hs(_reject_cell.x, _reject_cell.y, 20 + i),
					WallPainter._hs(_reject_cell.x, _reject_cell.y, 30 + i)) * 24.0
				draw_circle(c + off, 3.5 * _reject_strength,
					Color(PuzzleLevelScene.COLOR_DANGER, 0.45 * _reject_strength))

## Ausgang: ParchmentOpen-Sprite in einem gezeichneten Tintenrahmen, mit
## dezentem Glühen, sobald er für den Player erreichbar ist (Lauf C4).
class ExitCell:
	extends Node2D
	var cell: Vector2i
	var cs: float
	var ink := Color(0.10, 0.09, 0.08)
	var _reachable := false

	func setup(p_cell: Vector2i, top_left: Vector2, p_theme: WorldTheme) -> void:
		cell = p_cell
		cs = PuzzleGrid.CELL_SIZE
		position = top_left
		ink = p_theme.wall_ink
		var spr := Sprite2D.new()
		var tex := p_theme.exit_open
		if tex != null:
			spr.texture = tex
			var sc := cs * 0.82 / maxf(tex.get_size().x, tex.get_size().y)
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(cs, cs) * 0.5
		add_child(spr)
		queue_redraw()

	func set_reachable(value: bool) -> void:
		if _reachable != value:
			_reachable = value
			queue_redraw()

	func _draw() -> void:
		var center := Vector2(cs, cs) * 0.5
		if _reachable:
			# dezentes Glühen hinter dem Pergament
			for i in 3:
				draw_circle(center, cs * (0.32 + float(i) * 0.09),
					Color(PuzzleLevelScene.COLOR_ACCENT, 0.10 - float(i) * 0.025))
		# gezeichneter Rahmen: leicht wackelndes Rechteck, damit der Ausgang
		# als Ziel liest und nicht als herumliegendes Objekt
		var inset := 4.0
		var corners := [
			Vector2(inset, inset), Vector2(cs - inset, inset),
			Vector2(cs - inset, cs - inset), Vector2(inset, cs - inset),
		]
		for i in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var mid := a.lerp(b, 0.5) + (b - a).orthogonal().normalized() \
				* WallPainter._hs(cell.x + i, cell.y, 9) * 1.8
			var pts := PackedVector2Array([a, mid, b])
			draw_polyline(pts, Color(ink, 0.85), 2.4, true)
