extends SceneTree

## Real input dispatch in window pixels, never pressed.emit() or _on_tap().
## Run with a rendered window; --baseline reproduces the old touch setting.
var failures := 0
var hits := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func tap(button: Control, touch: bool) -> void:
	var pixel: Vector2 = root.get_final_transform() * (button.get_global_transform_with_canvas() * (button.size * 0.5))
	check(Rect2(Vector2.ZERO, Vector2(root.size)).has_point(pixel), "Tap target inside rendered window")
	var logical_rect := button.get_global_rect()
	check(logical_rect.position.y >= 48 and logical_rect.end.y <= root.get_visible_rect().size.y - 48, "Control outside top/bottom gesture margins")
	print("  visible center px=", pixel, " logical rect=", button.get_global_rect())
	for down in [true, false]:
		if touch:
			var event := InputEventScreenTouch.new()
			event.position = pixel
			event.index = 0
			event.pressed = down
			Input.parse_input_event(event)
		else:
			var event := InputEventMouseButton.new()
			event.position = pixel
			event.global_position = pixel
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			Input.parse_input_event(event)
		await process_frame
	await create_timer(0.35).timeout

func press(button: Button, label: String) -> void:
	var before := hits
	button.pressed.connect(func() -> void: hits += 1, CONNECT_ONE_SHOT)
	await tap(button, true)
	check(hits == before + 1, label + " touch fires exactly once")

func named_button(label: String) -> Button:
	for button: Button in current_scene.find_children("*", "Button", true, false):
		if button.text == label:
			return button
	return null

func touch_navigation() -> void:
	# Jeder Durchlauf beginnt ohne Checkpoint, sonst öffnet das Level im
	# zuletzt erreichten Raum.
	root.get_node("GameState").progress = {}
	var scroll: ScrollContainer = current_scene.get_node("WorldScroll")
	var cards: VBoxContainer = scroll.get_node("WorldCards")
	var last_card: Control = cards.get_child(cards.get_child_count() - 1)
	scroll.ensure_control_visible(last_card)
	await process_frame
	await press(last_card, "Letzte Welt")
	check(current_scene.get_script().resource_path.ends_with("level_select.gd"), "World card opens level selection")
	await press(named_button("Zurück"), "Levelauswahl zurück")
	scroll = current_scene.get_node("WorldScroll")
	cards = scroll.get_node("WorldCards")
	await press(cards.get_child(0), "Welt 1")
	await tap(current_scene.grid.get_child(0), true)
	check(current_scene.manifest.id == "w01_01", "Level tile opens requested puzzle")
	var scene: Node = current_scene
	var point: Vector2 = root.get_final_transform() * scene.grid.cell_center(scene.data.exit_cell)
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await create_timer(1.6).timeout
	check(scene.room_index == 1, "Board touch at rendered exit solves the room")
	var glyphs := scene.find_children("*", "Button", true, false)
	for button: Button in glyphs:
		if button.get("glyph") == "restart":
			await press(button, "Neustart unten")
	for button: Button in glyphs:
		if button.get("glyph") == "menu":
			await press(button, "Menü oben")
			break
	check(current_scene.get_script().resource_path.ends_with("level_select.gd"), "Menu returns to selection")
	await press(named_button("Zurück"), "Levelauswahl zurück")
	await press(named_button("Zurück"), "Weltauswahl zurück")
	await press(named_button("Einstellungen"), "Einstellungen")
	check(current_scene.get_script().resource_path.ends_with("settings_menu.gd"), "Settings opens")
	await press(named_button("Zurück"), "Einstellungen zurück")

func _run() -> void:
	await process_frame
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("Touch test timed out")
		quit(1))
	root.get_node("GameState").save_path = "res://../build/touch-progress.save"
	root.get_node("GameState").progress = {}
	if OS.get_cmdline_user_args().has("--baseline"):
		Input.emulate_mouse_from_touch = false
	print("mouse from touch=", Input.emulate_mouse_from_touch)
	for height in [640, 800, 840]:
		root.size = Vector2i(360, height)
		await create_timer(0.2).timeout
		check(root.size == Vector2i(360, height), "Requested window aspect applied")
		check(root.get_visible_rect().size.is_equal_approx(Vector2(720, height * 2)), "Expand viewport matches rendered aspect")
		print("SIZE ", root.size, " viewport ", root.get_visible_rect(), " transform ", root.get_final_transform())
		for touch in [false, true]:
			change_scene_to_file("res://scenes/ui/title_screen.tscn")
			await create_timer(0.2).timeout
			var play: Button = current_scene.find_children("*", "Button", true, false)[0]
			var before := hits
			play.pressed.connect(func() -> void: hits += 1)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://../build/touch_%d.png" % height)
			await tap(play, touch)
			check(hits == before + 1, "%d %s visible button fires exactly once" % [height, "touch" if touch else "mouse"])
			check(current_scene.get_script().resource_path.ends_with("world_select.gd"), "Spielen opens worlds")
			if touch and hits == before + 1:
				await touch_navigation()
	print("RESULT failures=", failures)
	quit(1 if failures else 0)
