extends SceneTree

## Bilder für docs/ELEMENT_SHEET.md (Runde 5, F1), nur mit Fenster:
##   godot --path game --script res://../tools/dev/element_sheet.gd
## Zeigt die zwei Element-Räume (test_elements) im Stil jeder der vier Welten:
##   build/shots/elements/welt<n>_<1|2>.png
## und die Räume der neuen Mechaniken (Lauf A, A3) im Stil ihrer Welt:
##   build/shots/elements/welt3_neu.png, welt4_neu.png

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/sheet-progress.save"
	gs.progress = {}
	root.size = Vector2i(360, 800)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots/elements"))
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for w in [1, 2, 3, 5]:
		for i in [0, 1, mini(w, 4)] if w >= 3 else [0, 1]:
			level_script.theme_override_world = w
			gs.notes = {}
			gs.save_run("test_elements", i, true, false)
			level_script.next_level_path = "res://levels/test_elements.level"
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			var tag := "neu" if i >= 2 else str(i + 1)
			root.get_texture().get_image().save_png("res://../build/shots/elements/welt%d_%s.png" % [w, tag])
			print("Bild: welt", w, "_", tag)
	level_script.theme_override_world = 0
	gs.clear_run("test_elements")
	quit(0)
