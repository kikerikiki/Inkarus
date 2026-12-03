extends SceneTree

## Lesbarkeit der Skin-Farben (Nachtrag Runde 4, Schritt 3): Für jede Farbe
## auf jedem der drei Welt-Hintergründe ein Bild mit blassem Inky (Tinte
## verbraucht), trockenem und nassem Echo. Dazu Kontrastwerte gegen das
## Papier. Seit dem Auftrag Wurf/Echo ist das nasse Echo voll in Skin-Farbe
## (Spalte "nass" = "voll") und das trockene immer dasselbe Grau (Spalte
## "grau"). Nur mit Fenster:
##   godot --path game --script res://../tools/dev/skin_check.gd
## Ergebnis: build/shots/skins_welt<n>.png und eine Tabelle auf stdout.

const ROOM := "res://levels/rooms/test_rooms_01.txt"
# Mindestkontrast (WCAG-Verhältnis) gegen das Papier
const MIN_FULL := 3.0     # trockenes Echo / voller Inky
const MIN_PALE := 1.45    # blasser Inky (Alpha 0.4)
const MIN_WET := 1.6      # nasses Echo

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

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/skin-check.save"
	gs.progress = {}
	# alle Skins für die Prüfung freischalten
	for i in 20:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	root.size = Vector2i(360, 640)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var skins: GDScript = load("res://scripts/universally/skins.gd")
	print("Skin        Welt  voll  blass  nass  grau  Urteil")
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
			var full := _contrast(ink, paper)
			var pale := _contrast(paper.lerp(ink, 0.4), paper)
			var wet := full
			# echo_dry: mittleres Grau der Grafik (89, 89, 93)
			var grey := _contrast(Color8(89, 89, 93), paper)
			var ok := full >= MIN_FULL and pale >= MIN_PALE and wet >= MIN_WET and grey >= MIN_FULL
			failures += 0 if ok else 1
			print("%-11s %d     %4.1f  %4.2f   %4.2f  %4.1f  %s" % [skin["id"], world, full, pale, wet, grey,
				"ok" if ok else "GEHT UNTER"])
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
		sheet.save_png("res://../build/shots/skins_welt%d.png" % world)
	cls.theme_override_world = 0
	print("== %d Kombinationen gehen unter ==" % failures)
	quit(1 if failures > 0 else 0)
