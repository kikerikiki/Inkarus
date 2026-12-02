extends SceneTree

## Zeitmessung Wurf und Zurückholen (Auftrag Wurf/Echo):
##   godot --headless --path game --script res://../tools/dev/echo_timing.gd
## Misst über echte Touch-Ereignisse, in Millisekunden ab dem Loslassen der
## Geste:
##   frei     bis die Szene die nächste Eingabe annimmt (ohne vorgemerkte)
##   gedrängt bis ein direkt danach getippter Schritt ausgeführt ist
##   Bild     bis nichts mehr läuft (Effekte, Echo-Animation, Inkys Animation)
## Je kurze (1 Zelle) und lange (3 Zellen) Strecke, mehrere Läufe.

const ROOM_DIR := "res://../build/death_rooms/"
const RUNS := 5

var scene: Node

func _init() -> void:
	_run()

func send_touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)

func drag_release(from: Vector2i, to: Vector2i) -> int:
	var a: Vector2 = scene.cell_screen(from)
	var b: Vector2 = scene.cell_screen(to)
	send_touch(a, true)
	await process_frame
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * b
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	send_touch(b, false)
	return Engine.get_process_frames()

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	send_touch(at, true)
	await process_frame
	send_touch(at, false)
	await process_frame

func load_room() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOM_DIR))
	var path := ROOM_DIR + "zeit.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: Zeit\n# par: 1\n# ink: 2\n##########\n#........E\n#........#\n#...S....#\n##########\n")
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func visual_done() -> bool:
	if scene._busy:
		return false
	if scene.effects.get_child_count() > 0:
		return false
	if scene.anim.has_method("visuals_busy") and scene.anim.visuals_busy():
		return false
	if scene.player_sprite.animation != &"idle":
		return false
	var room: Node = scene.current_room()
	for n: Node2D in room._objects.get_children():
		if n.is_queued_for_deletion():
			return false
		if n.has_method("is_settled"):
			if not n.is_settled():
				return false
		elif not n.scale.is_equal_approx(Vector2.ONE) or n.modulate.a < 1.0:
			return false
	return true

func wait_idle() -> void:
	for i in 100000:
		if visual_done():
			return
		await process_frame

func ms(t0: int) -> float:
	return float(Engine.get_process_frames() - t0)

## Rückgabe [frei, Bild]
func relaxed(from: Vector2i, to: Vector2i) -> Array:
	var t0: int = await drag_release(from, to)
	var free := -1.0
	for i in 100000:
		await process_frame
		if free < 0.0 and not scene._busy and scene.state.spent != _spent_before:
			free = ms(t0)
		if free >= 0.0 and visual_done():
			break
	return [free, ms(t0)]

var _spent_before := 0

## Rückgabe: ms bis der vorgemerkte Schritt ausgeführt ist
func hurried(from: Vector2i, to: Vector2i, walk_to: Vector2i) -> float:
	var t0: int = await drag_release(from, to)
	await process_frame
	var start: Vector2i = scene.state.player
	await tap(walk_to)
	for i in 100000:
		if scene.state.player != start:
			break
		await process_frame
	return ms(t0)

func stats(values: Array) -> String:
	values.sort()
	return "Median %6.1f  (min %6.1f, max %6.1f)" % [values[values.size() / 2], values[0], values[-1]]

func _run() -> void:
	await process_frame
	root.get_node("GameState").save_path = "res://../build/timing-progress.save"
	root.size = Vector2i(360, 800)
	print("== Zeitmessung Wurf / Zurückholen (ms ab Loslassen) ==")
	var me := Vector2i(4, 3)
	for dist: int in [1, 3]:
		var target := me + Vector2i(dist, 0)
		var free_t: Array = []
		var vis_t: Array = []
		var hur_t: Array = []
		var free_s: Array = []
		var vis_s: Array = []
		var hur_s: Array = []
		for i in RUNS:
			await load_room()
			_spent_before = scene.state.spent
			var r: Array = await relaxed(me, target)
			free_t.append(r[0])
			vis_t.append(r[1])
			await wait_idle()
			_spent_before = scene.state.spent
			r = await relaxed(target, me)
			free_s.append(r[0])
			vis_s.append(r[1])
			await load_room()
			hur_t.append(await hurried(me, target, me + Vector2i(-1, 0)))
			await load_room()
			await drag_release(me, target)
			await wait_idle()
			hur_s.append(await hurried(target, me, me + Vector2i(-1, 0)))
			await wait_idle()
		print("Wurf   %d Zelle(n)  frei:     %s" % [dist, stats(free_t)])
		print("Wurf   %d Zelle(n)  gedrängt: %s" % [dist, stats(hur_t)])
		print("Wurf   %d Zelle(n)  Bild:     %s" % [dist, stats(vis_t)])
		print("Saugen %d Zelle(n)  frei:     %s" % [dist, stats(free_s)])
		print("Saugen %d Zelle(n)  gedrängt: %s" % [dist, stats(hur_s)])
		print("Saugen %d Zelle(n)  Bild:     %s" % [dist, stats(vis_s)])
	quit(0)
