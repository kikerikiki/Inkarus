extends SceneTree

var failures := 0
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func touch(at: Vector2, down: bool, canceled := false, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.canceled = canceled
	e.index = index
	Input.parse_input_event(e)
	await process_frame

func drag(from: Vector2, to: Vector2, canceled := false) -> void:
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false, canceled)

func idle() -> void:
	for i in 240:
		await process_frame
		if not scene._busy:
			return
	check(false, "Action completes")

func snap(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../build/gesture_%s.png" % label)

func load_level(id: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = "res://levels/rooms/%s.txt" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/gesture-progress.save"
	create_timer(180).timeout.connect(func() -> void: quit(1))
	var file := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(file.get_as_text())
	var rules: GDScript = load("res://scripts/puzzle/puzzle_rules.gd")
	for height in [640, 800, 840]:
		root.size = Vector2i(360, height)
		await process_frame
		# Every action has a separate expected state, not just a final win.
		# The first ten rooms of world 1, each loaded as a single-room level.
		var room_ids: Array = solutions.keys().filter(
			func(k: String) -> bool: return k.begins_with("w01_"))
		room_ids.sort()
		for id: String in room_ids.slice(0, 10):
			await load_level(id)
			for action: Array in solutions[id].actions:
				var expected = scene.state.clone()
				var from: Vector2 = scene.cell_screen(scene.state.player)
				var target: Vector2i
				match action[0]:
					"t":
						target = Vector2i(action[1][0], action[1][1])
						rules.apply_throw(scene.data, expected, target)
						await drag(from, scene.cell_screen(target))
					"s":
						target = Vector2i(action[1][0], action[1][1])
						rules.apply_suck(scene.data, expected, target)
						await drag(scene.cell_screen(target), from)
					"m", "c":
						if action[0] == "m":
							rules.apply_move(scene.data, expected, int(action[1]))
						else:
							rules.apply_climb(scene.data, expected, int(action[1]))
						var at: Vector2 = scene.cell_screen(expected.player)
						await touch(at, true)
						await touch(at, false)
				await idle()
				check(scene.state.key() == expected.key(), "%d %s intended %s, no extra action" % [height, id, action])
			check(scene.state.won, "%d %s solved through gestures" % [height, id])
		await load_level("w01_02_03")
		var initial: String = scene.state.key()
		var from: Vector2 = scene.cell_screen(scene.state.player)
		var target: Vector2 = scene.cell_screen(Vector2i(2, 4))
		await touch(target, true)
		await touch(target + Vector2(3, 3), false)
		await idle()
		check(scene.state.spent == 0, "Tap jitter never throws")
		scene.restart_level()
		await drag(from, Vector2(-30, -30))
		check(scene.state.key() == initial, "Outside release cancels")
		await drag(from, target, true)
		check(scene.state.key() == initial, "OS cancellation changes nothing")
		await touch(from, true)
		scene.restart_level()
		await touch(target, false)
		check(scene.state.key() == initial, "Restart cancels owned finger")
		await touch(from, true)
		await touch(target, true, false, 1)
		await touch(target, false, false, 1)
		check(scene.state.key() == initial, "Second finger cannot steal gesture")
		await touch(from, false)
		check(scene.state.key() == initial, "Stationary first finger never throws")
		await drag(from, target)
		await idle()
		var spent: int = scene.state.spent
		await touch(target, true)
		await touch(target, false)
		await idle()
		check(scene.state.spent == spent, "Tap on statue never recalls it")
		# Recall has a source distinct from throw, including wet echoes.
		scene.restart_level()
		await drag(from, target)
		await idle()
		await drag(target, from)
		await idle()
		check(scene.state.spent == 0 and scene.state.statues.is_empty(), "Echo-to-player drag recalls exactly one echo")
		# Budget, distance and occlusion: since Lauf N5, K no text any more, only the arc shows it.
		scene.state.spent = rules.budget_of(scene.data, scene.state)
		scene.anim.last_death = ""
		await drag(from, target)
		await idle()
		check(scene.anim.last_death == "dissolve", "Throwing the last piece is allowed and dissolves Inky")
		scene.restart_level()
		await drag(from, scene.cell_screen(Vector2i(7, 1)))
		check(scene.feedback.text == "" and scene.state.statues.is_empty(), "Distance rejection: no text (Lauf N5, K), nothing thrown")
		scene.data.radius = 20
		await drag(from, scene.cell_screen(Vector2i(4, 6)))
		check(scene.feedback.text == "" and scene.state.statues.is_empty(), "Occlusion rejection: no text (Lauf N5, K), nothing thrown")
		scene.data.radius = 3
		scene.data.wet_on = true
		scene.restart_level()
		await drag(from, target)
		await idle()
		check(not scene.state.wet.is_empty(), "Wet echo has real wet state")
		if height == 800:
			await snap("wet")
		await drag(target, from)
		await idle()
		check(scene.state.wet.is_empty() and scene.state.spent == 0, "Wet echo can be recalled with the same gesture")
		scene.data.wet_on = false
		scene.restart_level()
		await drag(from, target)
		await idle()
		if height == 800:
			await snap("dry")
	print("GESTURES failures=", failures)
	quit(1 if failures else 0)
