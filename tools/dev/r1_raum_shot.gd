extends SceneTree

## Raumbilder zu Lauf R1 (nur mit Fenster, eigenes APPDATA):
##   godot --path game --script res://../tools/dev/r1_raum_shot.gd -- w01_01_02 w02_05_01 ...
## Je Raum ein Bild im Level (echte Szene) nach docs/screenshots/r1/raeume/<Raum>.png.

const DOC := "res://../docs/screenshots/r1/raeume/"

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/r1-raum-shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = true
	root.size = Vector2i(540, 960)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	for id: String in OS.get_cmdline_user_args():
		var lid := id.substr(0, 6)
		var m = manifest.load_from_file(catalog.path_for(lid))
		gs.save_run(lid, m.room_ids.find(id), true, false)
		cls.next_level_path = catalog.path_for(lid)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		# Stumme Szenen beim Betreten erst zu Ende laufen lassen
		await create_timer(4.5).timeout
		var s: Node = current_scene
		s.hud.hide_notes()
		s.hud.set_tip("")
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(DOC + id + ".png"))
		print("Bild: ", id)
	quit(0)
