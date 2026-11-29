extends SceneTree
## Bilder der drei Tür-Bauformen, zu, halb und offen (Runde 6, Phase 5a).
## Braucht ein Fenster. Schreibt build/shots/5a/tuer_<bauform>_<zu|halb|offen>.png
## (Ausschnitt 3x3 Zellen, vergrößert) und tuer_alle_<zu|offen>.png.
##   godot --path game --script res://../tools/dev/door_shot.gd

const OUT := "res://../build/shots/5a/"
const DOORS := {"rahmen": Vector2i(4, 3), "stufe": Vector2i(6, 3), "falltuer": Vector2i(8, 4)}

func _init() -> void:
	_run()

func _crop(img: Image, scene: Node, cell: Vector2i, name: String) -> void:
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var c: Vector2 = scene.cell_screen(cell) * k
	var half: float = 72.0 * float(scene.zoom) * k * 1.5
	var r := Rect2i(int(c.x - half), int(c.y - half), int(half * 2.0), int(half * 2.0))
	var part := img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	part.resize(part.get_width() * 2, part.get_height() * 2, Image.INTERPOLATE_CUBIC)
	part.save_png(OUT + name + ".png")

func _all(scene: Node, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	for name: String in DOORS:
		_crop(img, scene, DOORS[name], "tuer_%s_%s" % [name, tag])
	if tag != "halb":
		var k := float(img.get_width()) / root.get_visible_rect().size.x
		var a: Vector2 = scene.cell_screen(Vector2i(0, 0)) * k
		var b: Vector2 = scene.cell_screen(Vector2i(9, 6)) * k
		var h: float = 36.0 * float(scene.zoom) * k
		img.get_region(Rect2i(int(a.x - h), int(a.y - h), int(b.x - a.x + 2 * h), int(b.y - a.y + 2 * h))) \
			.save_png(OUT + "tuer_alle_%s.png" % tag)

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/shot5a-progress.save"
	root.size = Vector2i(540, 960)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var dir := "res://../build/death_rooms/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f := FileAccess.open(dir + "tueren_bild.txt", FileAccess.WRITE)
	f.store_string("# name: Türen\n# par: 0\n# ink: 1\n" \
		+ "##########\n#........#\n#...#....#\n#SP.D.D..E\n########D#\n########.#\n##########\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = dir + "tueren_bild.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	await create_timer(0.6).timeout
	var scene: Node = current_scene
	scene.hud.hide_notes()
	await _all(scene, "zu")
	scene.act_step(1)
	await create_timer(0.8).timeout
	await _all(scene, "offen")
	for name: String in DOORS:
		scene.current_room().door_at(DOORS[name])._set_open(0.5)
	await process_frame
	await _all(scene, "halb")
	quit(0)
