extends SceneTree
## Bilder der Todes-Animationen und der ehrlichen Vorschau (Runde 6, Phase 1).
## Braucht ein Fenster. Schreibt nach build/shots/death_*.png.
## Aufruf: Godot --path game --script res://../tools/dev/death_shot.gd

const DIR := "res://../build/death_rooms/"
var scene: Node

func _init() -> void:
	_run()

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag_to(cell: Vector2i, release := true) -> void:
	var from: Vector2 = scene.cell_screen(scene.state.player)
	var to: Vector2 = scene.cell_screen(cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(to, false)

func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy:
			return

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../build/shots/death_%s.png" % label)

func load_room(name: String, text: String, ink: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: %d\n%s\n" % [name, ink, text])
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	await create_timer(0.4).timeout

## Löst die tödliche Aktion aus und hält die Animation in drei Bildern fest.
func film(label: String, action: Callable) -> void:
	await action.call()
	for i in 3:
		await create_timer(0.12).timeout
		await snap("%s_%d" % [label, i + 1])
	await idle()

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/death-progress.save"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	create_timer(120).timeout.connect(func() -> void: quit(1))

	var open := "########\n#......#\n#......#\n#S....E#\n########"
	await load_room("letztes", open, 2)
	await drag_to(Vector2i(4, 3))
	await idle()
	await drag_to(Vector2i(3, 3))
	await idle()
	await create_timer(0.3).timeout
	await snap("letztes_stueck")
	await drag_to(Vector2i(2, 3), false)
	await snap("letztes_vorschau")
	await film("aufloesen", func() -> void: await touch(scene.cell_screen(Vector2i(2, 3)), false))

	await load_room("verloren", "########\n#......#\n#S..x.E#\n########", 2)
	await drag_to(Vector2i(4, 2), false)
	await snap("verloren_vorschau")
	await touch(scene.cell_screen(Vector2i(4, 2)), false)
	await idle()
	await film("radiergummi", func() -> void: await tap(Vector2i(4, 2)))

	await load_room("pfuetze", "########\n#......#\n#S....E#\n###~####\n########", 1)
	await film("pfuetze", func() -> void: await tap(Vector2i(3, 3)))
	await load_room("dornen", "########\n#S....E#\n###.####\n###^####\n########", 1)
	await film("dornen", func() -> void: await tap(Vector2i(3, 3)))
	# Der Stempel ist nur bei geradem Takt oben: zwei Schritte hin, dann hinein.
	await load_room("presse", "########\n#......#\n#S..z.E#\n########", 1)
	await tap(Vector2i(3, 2))
	await idle()
	await film("presse", func() -> void: await tap(Vector2i(4, 2)))
	await load_room("abgrund", "########\n#S....E#\n###.####", 1)
	await film("abgrund", func() -> void: await tap(Vector2i(3, 2)))
	quit(0)
