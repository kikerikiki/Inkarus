extends SceneTree

## Startet die Puzzle-Szene, wartet ein paar Frames und speichert einen
## Screenshot nach tools/dev/screenshot.png (für visuelle Checks ohne Editor):
##   godot --path game --script res://../tools/dev/screenshot.gd

func _init() -> void:
	change_scene_to_file.call_deferred("res://scenes/puzzle/puzzle_level.tscn")
	_run()

func _run() -> void:
	for i in 40:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://../tools/dev/screenshot.png")
	print("screenshot saved")
	quit()
