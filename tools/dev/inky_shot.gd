extends SceneTree
## Inky mitten im Lauf, nach rechts und nach links (Runde 6, Phase 5a).
## Braucht ein Fenster. Drei Momente desselben Laufs untereinander: Er kommt
## in der Richtung voran, in die er schaut.
##   build/shots/5a/inky_rechts.png, inky_links.png
##   godot --path game --script res://../tools/dev/inky_shot.gd

const OUT := "res://../build/shots/5a/"

func _init() -> void:
	_run()

func _band(scene: Node) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var a: Vector2 = scene.cell_screen(Vector2i(0, 2)) * k
	var b: Vector2 = scene.cell_screen(Vector2i(9, 2)) * k
	var h: float = 36.0 * float(scene.zoom) * k
	return img.get_region(Rect2i(int(a.x - h), int(a.y - h * 1.6), int(b.x - a.x + 2.0 * h), int(h * 3.4)))

func _walk(scene: Node, target: Vector2i, name: String) -> void:
	scene.input.tap(scene.cell_screen(target))
	var bands: Array = []
	for i in 3:
		await create_timer(0.11).timeout
		bands.append(await _band(scene))
	var w: int = bands[0].get_width()
	var h: int = bands[0].get_height()
	var sheet := Image.create(w, h * 3, false, Image.FORMAT_RGBA8)
	for i in 3:
		sheet.blit_rect(bands[i], Rect2i(0, 0, w, h), Vector2i(0, h * i))
	sheet.resize(w * 2, h * 6, Image.INTERPOLATE_CUBIC)
	sheet.save_png(OUT + name + ".png")
	await create_timer(0.8).timeout

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/shot5a-progress.save"
	root.size = Vector2i(540, 960)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var dir := "res://../build/death_rooms/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f := FileAccess.open(dir + "inky_bild.txt", FileAccess.WRITE)
	f.store_string("# name: Laufen\n# par: 0\n# ink: 1\n#####E####\n#........#\n#S.......#\n##########\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = dir + "inky_bild.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	await create_timer(0.6).timeout
	var scene: Node = current_scene
	await _walk(scene, Vector2i(8, 2), "inky_rechts")
	await _walk(scene, Vector2i(1, 2), "inky_links")
	quit(0)
