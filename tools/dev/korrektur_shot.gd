extends SceneTree

## Schlussbilder der Korrektur (nur mit Fenster), iPhone-15-Verhältnis:
##   godot --path game --script res://../tools/dev/korrektur_shot.gd
## Ergebnis: build/korrektur/<name>.png. Der rote Rahmen ist der simulierte
## sichere Bereich (59 pt oben, 34 pt unten, 393 pt breit).

const OUT := "res://../build/korrektur/"
const DRY := "##########\n#........#\n#........#\n#S......E#\n##########"
const SPIKES := "##########\n#........#\n#S......E#\n###.##.###\n###^##^###\n##########"

var gs: Node
var cls: GDScript

func _init() -> void:
	_run()

func snap(name: String, frame := false) -> void:
	var layer: CanvasLayer
	if frame:
		layer = CanvasLayer.new()
		layer.layer = 90
		var box := ReferenceRect.new()
		var r: Rect2 = SafeArea.rect(root.get_visible_rect().size)
		box.editor_only = false
		box.border_color = Color(0.9, 0.1, 0.1, 0.9)
		box.border_width = 2.0
		box.position = r.position
		box.size = r.size
		layer.add_child(box)
		root.add_child(layer)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	if layer != null:
		layer.free()

func go(path: String, pause := 0.7) -> void:
	change_scene_to_file(path)
	await create_timer(pause).timeout

func level(path: String, index := 0, world := 0) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	if path.ends_with(".level"):
		var id := path.get_file().get_basename()
		gs.clear_run(id)
		if index > 0:
			gs.save_run(id, index, true, false)
	cls.next_level_path = path
	await go("res://scenes/puzzle/puzzle_level.tscn", 1.0)
	current_scene.hud.hide_notes()
	await create_timer(0.4).timeout

func file(name: String, text: String, ink := 3) -> String:
	var f := FileAccess.open(OUT + name + ".txt", FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: %d\n%s\n" % [name, ink, text])
	f.close()
	return OUT + name + ".txt"

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

func drag(cell: Vector2i, release := true) -> void:
	await touch(current_scene.cell_screen(current_scene.state.player), true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * current_scene.cell_screen(cell)
	Input.parse_input_event(e)
	await process_frame
	if release:
		await touch(current_scene.cell_screen(cell), false)

func tap(cell: Vector2i) -> void:
	await touch(current_scene.cell_screen(cell), true)
	await touch(current_scene.cell_screen(cell), false)

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/korrektur-shot.save"
	gs.progress = {}
	for i in 9:
		gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": i % 2 == 0, "drop": i % 3 == 0}
	gs.settings["skin"] = "schwarz"
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(590, 1279)
	SafeArea.simulate(59.0, 34.0, 393.0)
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	title.set("intro_played", true)
	await go("res://scenes/ui/title_screen.tscn", 1.2)
	await snap("titel_rand", true)
	await level("res://levels/w02_08.level", 1)
	await snap("hud_rand", true)
	await go("res://scenes/ui/world_map.tscn", 1.0)
	await snap("levelkarte_rand", true)
	var s: Node = current_scene.scroll
	s.scroll_vertical = 0
	await create_timer(0.3).timeout
	await snap("levelkarte_oben")
	s.scroll_vertical = 100000
	await create_timer(0.6).timeout
	await snap("levelkarte_unten")
	await go("res://scenes/ui/skin_select.tscn")
	await snap("skins")
	await go("res://scenes/ui/settings_menu.tscn")
	await snap("einstellungen")
	await level("res://levels/w02_04.level", 1)
	await drag(current_scene.state.player + Vector2i(2, 0), false)
	await create_timer(0.2).timeout
	await snap("wind_vorschau")
	await touch(Vector2(10, 10), false)
	await level("res://levels/w02_02.level", 1)
	await snap("wasser_rahmen")
	for w in [1, 2, 3]:
		await level(file("stacheln", SPIKES), 0, w)
		await snap("stacheln_w%d" % w)
	await level("res://levels/w02_10.level", 1)
	await snap("brocken")
	await level(file("brocken_zu", "##########\n#........E\n#........#\n#.S.O#...#\n##########"), 0, 2)
	await tap(Vector2i(4, 3))
	await create_timer(0.5).timeout
	await snap("brocken_abrutschen")
	var skins_cls: GDScript = load("res://scripts/universally/skins.gd")
	for k: Dictionary in skins_cls.all():
		k["stars"] = 0
	for id in ["schwarz", "regen", "tusche", "bleistift", "radiert", "erste_skizze", "asche"]:
		gs.settings["skin"] = id
		await level(file("echo", DRY), 0, 1)
		await drag(Vector2i(3, 3))
		await create_timer(1.8).timeout
		await snap("echo_%s" % id)
		if id == "schwarz":
			await tap(Vector2i(3, 2))
			await create_timer(1.0).timeout
			await snap("inky_auf_echo")
	SafeArea.stop_simulation()
	quit(0)
