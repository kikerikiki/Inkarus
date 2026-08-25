extends SceneTree

## Spielt das Testlevel end-to-end über die Szene (simulierte Taps) und
## speichert einen Screenshot der Level-End-UI:
##   godot --path game --script res://../tools/dev/playthrough.gd

func _init() -> void:
	change_scene_to_file.call_deferred("res://scenes/puzzle/puzzle_level.tscn")
	_run()

func _tap(scene: Node, cell: Vector2i) -> void:
	scene._on_tap(scene.grid.cell_center(cell))
	for i in 600:
		await process_frame
		if not scene._busy:
			break
	for i in 5:
		await process_frame

func _run() -> void:
	for i in 20:
		await process_frame
	var scene: Node = current_scene
	assert(scene != null and "grid" in scene, "Puzzle-Szene nicht geladen")

	await _tap(scene, Vector2i(3, 11))  # Echo auf die Platte werfen
	await _tap(scene, Vector2i(6, 12))  # durch die offene Tür laufen
	await _tap(scene, Vector2i(7, 12))  # Statue neben den Sockel
	await _tap(scene, Vector2i(8, 10))  # hochsteigen zum Ausgang

	for i in 30:
		await process_frame

	var ok: bool = scene.state.won
	print("WON: ", ok, "  peak=", scene.state.peak, " par=", scene.data.par)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://../tools/dev/screenshot_win.png")
	print("screenshot saved")
	quit(0 if ok else 1)
