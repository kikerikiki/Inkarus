class_name TitleScreen
extends Control

## Titelbildschirm: das Titel-Artwork (backgroundInky, enthält Logo und Figur)
## vollständig sichtbar als Fit-Width-Band auf tintendunklem Grund — der
## Portrait-Vollcrop würde Logo und Figur zerschneiden. Darunter zwei
## Tusche-Buttons. Mehr nicht.

const BG_TEX := "res://textures/other/backgroundInky.png"
const COLOR_INK_DEEP := Color(0.07, 0.065, 0.06)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = UiKit.COLOR_PAPER
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Das Titelbild füllt die obere Hälfte (auf die Höhe skaliert, mittig
	# beschnitten: Logo und Inky bleiben sichtbar) und läuft nach unten mit
	# einer gezeichneten Tintenkante ins Papier aus. Das Bild bleibt, wie es ist.
	var art := TextureRect.new()
	art.name = "Art"
	art.texture = load(BG_TEX) as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.clip_contents = true
	art.anchor_right = 1.0
	add_child(art)

	var edge := InkEdge.new()
	edge.name = "InkEdge"
	edge.anchor_right = 1.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge)
	# Obere Hälfte, aber nie so hoch, dass der Schriftzug seitlich abgeschnitten
	# wird (er nimmt die mittlere Hälfte der Bildbreite ein).
	var fit := func() -> void:
		var h := minf(size.y * 0.5, size.x * 0.92)
		art.offset_bottom = h
		edge.offset_top = h - 26.0
		edge.offset_bottom = h + 120.0
	fit.call()
	resized.connect(fit)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -180
	box.offset_right = 180
	box.offset_top = -420
	box.offset_bottom = -130
	add_child(box)

	var play := UiKit.button("Spielen", Vector2(360, 128), 40, true)
	play.pressed.connect(func() -> void:
		# Beim ersten Start erzählt die Bildfolge „intro“, wer Inky ist.
		if Story.seen("intro"):
			SceneFade.change_scene(WorldMap.SCENE)
		else:
			StorySequence.pending = "intro"
			StorySequence.next_scene = WorldMap.SCENE
			SceneFade.change_scene("res://scenes/ui/story_sequence.tscn"))
	box.add_child(play)

	var settings := UiKit.button("Einstellungen", Vector2(360, 104), 26)
	settings.pressed.connect(func() -> void:
		SettingsMenu.return_scene = "res://scenes/ui/title_screen.tscn"
		SceneFade.change_scene("res://scenes/ui/settings_menu.tscn"))
	box.add_child(settings)

## Die Unterkante des Titelbilds: Tusche, die ins Papier tropft.
class InkEdge:
	extends Control
	func _draw() -> void:
		var ink := Color(0.07, 0.065, 0.06)
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0)])
		var n := 26
		for i in range(n, -1, -1):
			var x := size.x * float(i) / float(n)
			var y := 30.0 + 14.0 * WallPainter._h01(i, 3, 1)
			pts.append(Vector2(x, y))
		draw_colored_polygon(pts, ink)
		for i in 9:
			var x := size.x * (0.06 + 0.11 * float(i)) + 12.0 * WallPainter._hs(i, 5, 2)
			var len := 26.0 + 60.0 * WallPainter._h01(i, 7, 3)
			var w := 7.0 + 6.0 * WallPainter._h01(i, 9, 4)
			draw_line(Vector2(x, 26), Vector2(x, 30.0 + len), ink, w, true)
			draw_circle(Vector2(x, 30.0 + len), w * 0.72, ink)
