class_name LevelSelect
extends Control

## Level-Auswahl einer Welt: 4-Spalten-Raster aus levelbutton-Kacheln mit
## Nummer und Pokal-Sternen, Weltfortschritt oben (unterhalb der 15 %-Zone),
## Zurück unten. Kacheln 150 px — deutlich über 48 dp Trefferfläche.

const BG_TEX := "res://textures/bg/NotebookBackground.png"
const TILE_TEX := "res://textures/other_elements/levelbutton.png"
const STAR_TEX := "res://textures/ui/pokal Level.png"

static var current_world: int = 1

var grid: GridContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.cover_background(load(BG_TEX) as Texture2D, Color(1.04, 1.03, 1.0)))

	var title := Label.new()
	title.text = "Welt %d — %s" % [current_world, WorldInfo.name_of(current_world)]
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UiKit.COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 196
	add_child(title)

	var stars := WorldInfo.stars_of(current_world)
	var bar := UiKit.ProgressInk.new()
	bar.value = float(stars.x) / maxf(1.0, float(stars.y))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 150
	bar.offset_right = -150
	bar.offset_top = 252
	bar.offset_bottom = 296
	add_child(bar)

	var bar_label := Label.new()
	bar_label.text = "%d / %d" % [stars.x, stars.y]
	bar_label.add_theme_font_size_override("font_size", 18)
	bar_label.add_theme_color_override("font_color", Color(UiKit.COLOR_INK, 0.6))
	bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_label.offset_top = 300
	add_child(bar_label)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 348
	scroll.offset_bottom = -140
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for id in LevelCatalog.ids_for_world(current_world):
		grid.add_child(_tile(id))

	var back := UiKit.button("Zurück", Vector2(240, 96), 24)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -120
	back.offset_right = 120
	back.offset_top = -120
	back.offset_bottom = -24
	back.pressed.connect(func() -> void:
		SceneFade.change_scene("res://scenes/ui/world_select.tscn"))
	add_child(back)

func _tile(id: String) -> Control:
	var tile := LevelTile.new()
	tile.number = LevelCatalog.number_of(id)
	tile.stars = GameState.get_stars(id)
	tile.unlocked = LevelCatalog.is_unlocked(id)
	tile.custom_minimum_size = Vector2(150, 150)
	if tile.unlocked:
		tile.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventScreenTouch and ev.pressed:
				PuzzleLevelScene.next_level_path = LevelCatalog.path_for(id)
				SceneFade.change_scene("res://scenes/puzzle/puzzle_level.tscn"))
	return tile

## Kachel: levelbutton.png + Nummer + bis zu 3 Pokale. Gezeichnet statt
## Node-Baum — 20 Kacheln, null Allokationen nach dem Aufbau.
class LevelTile:
	extends Control
	static var tile_tex: Texture2D
	static var star_tex: Texture2D
	var number := 0
	var stars := 0
	var unlocked := false

	func _ready() -> void:
		if tile_tex == null:
			tile_tex = load(LevelSelect.TILE_TEX)
			star_tex = load(LevelSelect.STAR_TEX)

	func _draw() -> void:
		var ink := UiKit.COLOR_INK if unlocked else Color(UiKit.COLOR_INK, 0.35)
		if tile_tex != null:
			draw_texture_rect(tile_tex, Rect2(Vector2.ZERO, size), false,
				Color.WHITE if unlocked else Color(0.55, 0.55, 0.55, 0.85))
		else:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), Color(1, 1, 1, 0.5))
			draw_rect(Rect2(Vector2.ZERO, size).grow(-2.0), ink, false, 3.0)
		var font := get_theme_default_font()
		var fs := 42
		var txt := str(number)
		var tsize := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, Vector2((size.x - tsize.x) * 0.5, size.y * 0.46),
			txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		if unlocked:
			for i in stars:
				var s := 26.0
				var pos := Vector2(size.x * 0.5 + (float(i) - 1.0) * 32.0 - s * 0.5, size.y - 44.0)
				if star_tex != null:
					draw_texture_rect(star_tex, Rect2(pos, Vector2(s, s)), false)
		else:
			# Schloss: einfacher Bügel
			var c := Vector2(size.x * 0.5, size.y - 34.0)
			draw_rect(Rect2(c + Vector2(-10, -4), Vector2(20, 14)), ink)
			draw_arc(c + Vector2(0, -6), 7.0, PI, TAU, 12, ink, 3.0)
