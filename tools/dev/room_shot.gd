extends SceneTree

## Bildschirmfotos der ersten Räume ausgewählter Level (nur mit Fenster):
##   godot --path game --script res://../tools/dev/room_shot.gd -- w02_03 w02_05
## Ergebnis: build/shots/room_<level>.png
## Level einer geparkten Welt mit Ordner: -- _parked/schreibtisch/w03_03

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/shot-progress.save"
	gs.progress = {}
	gs.notes = {}
	root.size = Vector2i(360, 800)
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for id: String in OS.get_cmdline_user_args():
		level_script.next_level_path = "res://levels/%s.level" % id
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../build/shots/room_%s.png" % id.get_file())
		print("Bild: room_", id)
	quit(0)
