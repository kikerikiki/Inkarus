extends SceneTree
## Bild der Presse, offen und zu (Runde 6). Braucht ein Fenster.
## Schreibt build/shots/press_open.png und press_closed.png.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/death-progress.save"
	var dir := "res://../build/death_rooms/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f := FileAccess.open(dir + "presse_bild.txt", FileAccess.WRITE)
	f.store_string("# name: Presse\n# par: 0\n# ink: 1\n#######\n#.....#\n#S.z.E#\n#######\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = dir + "presse_bild.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../build/shots/press_open.png")
	current_scene.act_step(1)
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../build/shots/press_closed.png")
	quit(0)
