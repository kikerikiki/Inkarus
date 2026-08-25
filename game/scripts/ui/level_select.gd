class_name LevelSelect
extends Control

## Level-Auswahl: ein Raster pro Welt, 4 Spalten, daumenfreundliche Kacheln
## mit Sternen (Tintentropfen). Welt-Umschalter oben, Zurück unten.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)
const COLOR_ACCENT := Color(0.16, 0.30, 0.62)

const WORLD_NAMES := {1: "Notizbuch", 2: "Schreibtisch"}

static var current_world: int = 1

var grid: GridContainer
var world_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

	world_label = Label.new()
	world_label.add_theme_font_size_override("font_size", 36)
	world_label.add_theme_color_override("font_color", COLOR_INK)
	world_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	world_label.offset_top = 30
	add_child(world_label)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 20)
	tabs.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tabs.offset_top = 90
	tabs.offset_bottom = 170
	add_child(tabs)
	for w in LevelCatalog.worlds():
		var b := Button.new()
		b.text = "Welt %d" % w
		b.custom_minimum_size = Vector2(180, 72)
		b.add_theme_font_size_override("font_size", 24)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			current_world = w
			_rebuild())
		tabs.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 190
	scroll.offset_bottom = -140
	scroll.offset_left = 24
	scroll.offset_right = -24
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	var back := Button.new()
	back.text = "Zurück"
	back.add_theme_font_size_override("font_size", 24)
	back.custom_minimum_size = Vector2(220, 92)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -110
	back.offset_right = 110
	back.offset_top = -116
	back.offset_bottom = -24
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn"))
	add_child(back)

	_rebuild()

func _rebuild() -> void:
	world_label.text = "Welt %d — %s" % [current_world, WORLD_NAMES.get(current_world, "")]
	for c in grid.get_children():
		c.queue_free()
	for id in LevelCatalog.ids_for_world(current_world):
		grid.add_child(_tile(id))

func _tile(id: String) -> Control:
	var tile := LevelTile.new()
	tile.level_id = id
	tile.number = LevelCatalog.number_of(id)
	tile.stars = GameState.get_stars(id)
	tile.unlocked = LevelCatalog.is_unlocked(id)
	tile.custom_minimum_size = Vector2(150, 150)
	if tile.unlocked:
		tile.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch and ev.pressed:
				PuzzleLevelScene.next_level_path = LevelCatalog.path_for(id)
				get_tree().change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn"))
	return tile

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_PAPER)

## Eine Level-Kachel: Nummer + drei Tropfen, gezeichnet statt Font-Glyphen.
class LevelTile:
	extends Control
	var level_id := ""
	var number := 0
	var stars := 0
	var unlocked := false

	func _draw() -> void:
		var ink := LevelSelect.COLOR_INK if unlocked else Color(LevelSelect.COLOR_INK, 0.25)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), Color(1, 1, 1, 0.5))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), ink, false, 3.0)
		var font := get_theme_default_font()
		var fs := 44
		var txt := str(number)
		var tsize := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, Vector2((size.x - tsize.x) * 0.5, size.y * 0.5 + 8),
			txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		if unlocked:
			for i in 3:
				var pos := Vector2(size.x * 0.5 + float(i - 1) * 30.0, size.y - 28.0)
				if i < stars:
					draw_circle(pos, 9.0, LevelSelect.COLOR_ACCENT)
				else:
					draw_arc(pos, 9.0, 0.0, TAU, 20, Color(ink, 0.4), 2.0)
		else:
			# Schloss: einfacher Bügel
			var c := Vector2(size.x * 0.5, size.y - 30.0)
			draw_rect(Rect2(c + Vector2(-10, -4), Vector2(20, 14)), ink)
			draw_arc(c + Vector2(0, -6), 7.0, PI, TAU, 12, ink, 3.0)
