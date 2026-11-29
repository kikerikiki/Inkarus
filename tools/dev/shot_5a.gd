extends SceneTree

## Bilder einzelner Räume im Startzustand (Runde 6, Phase 5a), nur mit Fenster:
##   godot --path game --script res://../tools/dev/shot_5a.gd -- <vorsilbe> <raum> [<raum> ...]
## Ergebnis: build/shots/5a/<vorsilbe>_<raum>.png (ganzer Bildschirm, 450x1000).

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("Aufruf: -- <vorsilbe> <raum> ...")
		quit(1)
		return
	var prefix := args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots/5a"))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/shot5a-progress.save"
	gs.progress = {}
	root.size = Vector2i(450, 1000)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for k in range(1, args.size()):
		var room: String = args[k]
		var id := room.substr(0, 6)
		var index := int(room.substr(7)) - 1
		gs.notes = {}
		for note_id in load("res://scripts/universally/notes.gd").ids():
			gs.notes[note_id] = true
		gs.save_run(id, index, true, false)
		level_script.next_level_path = catalog.path_for(id)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../build/shots/5a/%s_%s.png" % [prefix, room])
		print("Bild: ", prefix, "_", room)
		gs.clear_run(id)
	quit(0)
