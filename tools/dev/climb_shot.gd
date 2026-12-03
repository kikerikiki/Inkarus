extends SceneTree

## Bildfolge der Kletter-Animation (Runde 5, F3), nur mit Fenster:
##   godot --path game --script res://../tools/dev/climb_shot.gd
## Spielt in w03_01 Raum 1 der geparkten Welt „Schreibtisch“ (nasse Echos): eine Stufe an der WAND hinauf, dann ein Echo
## werfen, warten, und am ECHO hinauf. Jede Bewegung wird in Einzelbildern
## festgehalten und zu einem Streifen zusammengesetzt:
##   build/shots/climb_wall.png, build/shots/climb_echo.png

func _init() -> void:
	_run()

func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _strip(frames: Array, region: Rect2i, path: String) -> void:
	var sheet := Image.create(region.size.x * frames.size(), region.size.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var img: Image = frames[i]
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, region, Vector2i(region.size.x * i, 0))
	sheet.save_png(path)
	print("Streifen: ", path, " (", frames.size(), " Bilder)")

func _record(scene: Node, action: Callable, count: int) -> Array:
	var frames: Array = []
	frames.append(await _grab())
	action.call()
	for i in count:
		await create_timer(0.035).timeout
		frames.append(await _grab())
	for i in 200:
		if not scene.is_busy():
			break
		await process_frame
	return frames

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/shots"))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/shot-progress.save"
	gs.progress = {}
	gs.notes = {}
	root.size = Vector2i(360, 800)
	var level_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	level_script.next_level_path = "res://levels/_parked/schreibtisch/w03_01.level"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	var scene: Node = current_scene
	var view := root.get_visible_rect().size
	var px := float(root.size.x) / view.x
	var at: Vector2 = scene.cell_screen(scene.state.player) * px
	var region := Rect2i(int(at.x - 90), int(at.y - 150), 230, 230)
	var wall := await _record(scene, func() -> void: scene.act_step(1), 8)
	_strip(wall, region, "res://../build/shots/climb_wall.png")
	# Echo an die Wand, zwei Schritte warten (nass), dann hinauf
	var solution: Array = [["m", 1], ["m", 1]]
	for a: Array in solution:
		scene.act_step(int(a[1]))
		for i in 200:
			await process_frame
			if not scene.is_busy():
				break
	var target: Vector2i = scene.state.player + Vector2i(1, 0)
	scene.act_throw(target)
	for i in 200:
		await process_frame
		if not scene.is_busy():
			break
	for d in [-1, 1]:
		scene.act_step(d)
		for i in 200:
			await process_frame
			if not scene.is_busy():
				break
	at = scene.cell_screen(scene.state.player) * px
	region = Rect2i(int(at.x - 90), int(at.y - 150), 230, 230)
	var echo := await _record(scene, func() -> void: scene.act_step(1), 8)
	_strip(echo, region, "res://../build/shots/climb_echo.png")
	quit(0)
