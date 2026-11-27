extends SceneTree

## Bilder für docs/ELEMENT_SHEET.md (Runde 5, F1), nur mit Fenster:
##   godot --path game --script res://../tools/dev/element_sheet.gd
## Zeigt die zwei Element-Räume (test_elements) im Stil jeder der drei Welten:
##   docs/screenshots/elements/welt<n>_<1|2>.png

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/sheet-progress.save"
	gs.progress = {}
	root.size = Vector2i(360, 800)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../docs/screenshots/elements"))
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for w in range(1, 4):
		for i in 2:
			level_script.theme_override_world = w
			gs.notes = {}
			gs.save_run("test_elements", i, true, false)
			level_script.next_level_path = "res://levels/test_elements.level"
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://../docs/screenshots/elements/welt%d_%d.png" % [w, i + 1])
			print("Bild: welt", w, "_", i + 1)
	level_script.theme_override_world = 0
	gs.clear_run("test_elements")
	quit(0)
