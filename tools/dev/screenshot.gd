extends SceneTree

## Startet die Puzzle-Szene, wartet ein paar Frames und speichert einen
## Screenshot nach tools/dev/screenshot.png (für visuelle Checks ohne Editor):
##   godot --path game --script res://../tools/dev/screenshot.gd

func _init() -> void:
	_run()

func _run() -> void:
	# Erst nach dem ersten Frame sind die Autoloads registriert — vorher
	# kompiliert kein Script, das "Ink"/"GameState" referenziert.
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		cls.set("next_level_path", args[0])
		if args.size() > 1:  # optional: Weltstil erzwingen (C6-Screenshots)
			cls.set("theme_override_world", int(args[1]))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	for i in 40:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://../tools/dev/screenshot.png")
	print("screenshot saved")
	quit()
