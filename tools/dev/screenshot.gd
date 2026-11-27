extends SceneTree

## Startet die Level-Szene, wartet und speichert einen Screenshot (für
## visuelle Checks ohne Editor). Nur mit Fenster, nicht headless.
##   godot --path game --script res://../tools/dev/screenshot.gd -- <level|raum> [ziel.png] [welt]
## <level|raum>: res://levels/w01_02.level oder res://levels/rooms/w01_02_01.txt
## [welt]: optional Weltstil erzwingen (1..5)

func _init() -> void:
	_run()

func _run() -> void:
	# Erst nach dem ersten Frame sind die Autoloads registriert.
	await process_frame
	root.get_node("GameState").save_path = "res://../build/screenshot-progress.save"
	root.get_node("GameState").progress = {}
	var args := OS.get_cmdline_user_args()
	var out := "res://../tools/dev/screenshot.png"
	if args.size() > 0:
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		cls.set("next_level_path", args[0])
		if args.size() > 1:
			out = args[1]
		if args.size() > 2:
			cls.set("theme_override_world", int(args[2]))
	root.size = Vector2i(360, 800)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	# lang genug, damit ein Gesten-Hinweis mitten in seiner Schleife steht
	await create_timer(1.55).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out)
	print("screenshot saved: ", out)
	quit()
