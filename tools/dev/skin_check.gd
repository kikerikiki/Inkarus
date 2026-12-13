extends SceneTree

## Lesbarkeit der Echo-Farben der Skins (Lauf S1; Nachtrag Runde 4, Schritt 3):
## Für jeden Skin auf jedem der fünf Welt-Papiere ein Bild mit Inky, nassem und
## trockenem Echo, dazu Kontrastwerte (WCAG-Verhältnis) der Hauptfarbe
## (Skins.color, die Farbe für „schwarz“) gegen das Papier: nass = die Farbe selbst,
## trocken = das getönte Grau des trockenen Echos (echo_tint.gdshader, Weiß = Grau
## der Bilder). Helle Skins tragen ihre dunkelste passende Farbe darin; was zu
## schwach ist, steht als GEHT UNTER in der Tabelle. Nur mit Fenster:
##   godot --path game --script res://../tools/dev/skin_check.gd
## Ergebnis: docs/screenshots/s1/echos/skins_welt<n>.png und eine Tabelle auf stdout.

const ROOM := "res://levels/rooms/test_rooms_01.txt"
# Mindestkontrast (WCAG-Verhältnis) gegen das Papier
const MIN_WET := 3.0      # nasses Echo: die Farbe selbst
const MIN_DRY := 2.4      # trockenes Echo: das getönte Grau
const OUT := "res://../docs/screenshots/s1/echos/"

var failures := 0

func _init() -> void:
	_run()

func _lum(c: Color) -> float:
	var f := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)

func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

## Farbe des stehenden trockenen Echos (echo_tint.gdshader: Grau 89/89/93 mal Farbton).
func _dry_color(skins: GDScript, id: String) -> Color:
	var tone: Color = skins.dry_color(id)
	var hue := Vector3(tone.r, tone.g, tone.b) / maxf(_luma(tone), 0.01)
	var base := Vector3(89.0, 89.0, 93.0) / 255.0
	var c := Vector3(base.x * hue.x, base.y * hue.y, base.z * hue.z) * 1.25
	return Color(clampf(c.x, 0.0, 1.0), clampf(c.y, 0.0, 1.0), clampf(c.z, 0.0, 1.0))

func _luma(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/skin-check.save"
	gs.progress = {}
	root.size = Vector2i(360, 640)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	skins.set("all_free", true)    # alle Skins für die Prüfung frei
	print("Skin          Welt  nass  trocken  Urteil   (Papier)")
	for world in range(1, load("res://scripts/puzzle/level_catalog.gd").WORLD_COUNT + 1):
		var sheet: Image = null
		var col := 0
		for skin: Dictionary in skins.all():
			gs.settings["skin"] = skin["id"]
			cls.next_level_path = ROOM
			cls.theme_override_world = world
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await process_frame
			await process_frame
			var scene: Node = current_scene
			scene.act_throw(Vector2i(3, 4))
			await create_timer(1.5).timeout
			scene.data.wet_on = true
			scene.act_throw(Vector2i(2, 4))
			await create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var px := float(img.get_width()) / 720.0
			# Papierfarbe: freie Zelle oben in der Raummitte
			var free: Vector2 = scene.grid.cell_center(Vector2i(3, 1)) * px
			var paper := img.get_pixelv(Vector2i(free))
			var ink: Color = skins.color_of(skin["id"])
			var wet := _contrast(ink, paper)
			var dry := _contrast(_dry_color(skins, str(skin["id"])), paper)
			var ok := wet >= MIN_WET and dry >= MIN_DRY
			failures += 0 if ok else 1
			print("%-12s  %d     %4.1f  %5.1f    %s   (%s)" % [skin["id"], world, wet, dry,
				"ok" if ok else "GEHT UNTER", paper.to_html(false)])
			# Ausschnitt: Player und beide Echos
			var a: Vector2 = scene.grid.cell_top_left(Vector2i(0, 2)) * px
			var b: Vector2 = scene.grid.cell_top_left(Vector2i(6, 6)) * px
			var crop := img.get_region(Rect2i(Vector2i(a), Vector2i(b - a)))
			if sheet == null:
				sheet = Image.create(crop.get_width() * skins.all().size(), crop.get_height(),
					false, crop.get_format())
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()),
				Vector2i(col * crop.get_width(), 0))
			col += 1
		sheet.save_png(OUT + "skins_welt%d.png" % world)
	cls.theme_override_world = 0
	print("== %d Kombinationen gehen unter ==" % failures)
	quit(1 if failures > 0 else 0)
