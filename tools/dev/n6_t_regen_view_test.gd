extends SceneTree
## Lauf N6, Strang T, Teil 4.3: Regensäule unter der Wolke. In flachen Räumen (aller Regen liegt in der
## Zeile direkt unter der Wolke) blendet sie über 25 % der Zelle ein, sonst wie bisher über 55 %.
##   godot --headless --path game --script res://../tools/dev/n6_t_regen_view_test.gd
## Mit Fenster und Umgebungsvariable N6_SHOT=<Ordner>: dazu Bilder vorher/nachher.

var failures := 0
var scene: Node
var cls: GDScript

const DIR := "res://../build/n6_t_rooms/"
## flacher Raum: Wolke oben, genau eine Zeile Regen, darunter der Boden
const FLAT := "##########\n#.K......#\n#S.....E.#\n##########"
const FLAT2 := "#..K.....#\n#S.....E.#\n##########"
## nicht flach: der Regen fällt zwei Zeilen
const DEEP := "#..K.....#\n#........#\n#S.....E.#\n##########"

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func open_path(path: String) -> void:
	cls.theme_override_world = 4
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await create_timer(0.8).timeout

func load_room(name: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(DIR + name + ".txt", FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: 1\n# rain: 3\n%s\n" % [name, text])
	f.close()
	await open_path(DIR + name + ".txt")

func shot(name: String) -> void:
	var dir := OS.get_environment("N6_SHOT")
	if dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(dir + "/" + name + ".png")

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n6-t-regen.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var Layer: GDScript = load("res://scripts/puzzle/rain_layer.gd")
	check(is_equal_approx(Layer.FADE_LEN, 0.55) and is_equal_approx(Layer.FADE_LEN_FLAT, 0.25), "Einblenden: 55 % tief, 25 % flach")
	for a: Array in [["flach1", FLAT, true], ["flach2", FLAT2, true], ["tief", DEEP, false]]:
		await load_room(a[0], a[1])
		var rl: Node = scene.current_room().rain_layer
		check(rl.cloud != null and not rl.rain_cells().is_empty(), "%s: Wolke und Regen da (%d Zellen)" % [a[0], rl.rain_cells().size()])
		check(rl._flat == a[2], "%s: flach = %s" % [a[0], a[2]])
		check(is_equal_approx(rl.fade_len(), 0.25 if a[2] else 0.55), "%s: Einblenden über %.2f" % [a[0], rl.fade_len()])
		await shot("regen_" + a[0])
	# alle echten Räume mit Wolke: welche sind flach (nur zur Auskunft)
	var flat_rooms: Array = []
	var dir := DirAccess.open("res://../game/levels/rooms")
	var names: Array = []
	for f in dir.get_files():
		if f.ends_with(".txt") and f.begins_with("w04_"):
			names.append(f)
	names.sort()
	for f: String in names:
		var txt := FileAccess.get_file_as_string("res://../game/levels/rooms/" + f)
		if not "# rain:" in txt or not "K" in txt.split("\n")[txt.split("\n").size() - 2] and false:
			pass
		await open_path("res://../game/levels/rooms/" + f)
		var rl2: Node = scene.current_room().rain_layer
		if rl2 != null and rl2.cloud != null and rl2._flat:
			flat_rooms.append(f)
	print("  MESS flache Wolkenräume: ", flat_rooms)
	check(flat_rooms.has("w04_10_01.txt"), "w04_10_01 ist ein flacher Raum")
	# Belege: derselbe echte Raum vorher (55 %) und nachher (25 %)
	await open_path("res://../game/levels/rooms/w04_10_01.txt")
	var rl3: Node = scene.current_room().rain_layer
	rl3._flat = false
	rl3.queue_redraw()
	rl3._back_node.queue_redraw()
	await create_timer(0.3).timeout
	await shot("regen_w04_10_01_vorher")
	rl3._flat = true
	rl3.queue_redraw()
	rl3._back_node.queue_redraw()
	await create_timer(0.3).timeout
	await shot("regen_w04_10_01_nachher")
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
