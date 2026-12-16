extends SceneTree

## Lauf N5, Strang L: Bilder für docs/screenshots/n5/l/ (mit Fenster, INKARUS_LANG=de oder en).
##   godot --path game --script res://../tools/dev/n5_l_shot.gd -- <Ordner> <Sprachkürzel>
var gs: Node

func _init() -> void:
	_run()

func shot(path: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var lang: String = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n5_l_shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.save_run("w01_02", 0, true, false)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("next_level_path", catalog.path_for("w01_02"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var sc := current_scene
	sc.hud.hide_notes()
	await create_timer(0.4).timeout
	sc.hud.open_pause()
	await create_timer(0.4).timeout
	await shot("%s/pause_menue_%s.png" % [out, lang])
	var btn := sc.hud.pause_overlay.find_child("SolutionButton", true, false) as Button
	btn.pressed.emit()
	await create_timer(0.9).timeout
	await shot("%s/vorspielen_lauf_%s.png" % [out, lang])
	await until_spent(sc)
	await create_timer(0.35).timeout
	await shot("%s/vorspielen_wurf_%s.png" % [out, lang])
	while sc.demo_active:
		await process_frame
	await create_timer(0.3).timeout
	await shot("%s/nach_vorspielen_%s.png" % [out, lang])
	quit(0)

func until_spent(sc: Node) -> void:
	for i in 600:
		await process_frame
		if sc.state.spent > 0:
			return
