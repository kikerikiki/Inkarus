extends SceneTree

## Lauf R1, A16: Holen und Werfen in Säulen von Koi und Schiff, an der echten
## Szene mit echten Berührungen (wie gesture_test.gd). Inky und seine Echos sind
## über einem Koi 44 px tiefer gezeichnet als ihre Zelle (PaperArt.KOI_DROP):
## Getippt wird hier dorthin, wo sie zu SEHEN sind, nicht auf die Zellmitte.
##   godot --headless --path game --script res://../tools/dev/koi_tap_view_test.gd

const DIR := "res://../build/r1/raeume/"

var failures := 0
var scene: Node
var rules: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

# ---------------------------------------------------------------- Werkzeug

func load_path(path: String, world := 0) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func load_text(grid: String, head := "", world := 5) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(DIR + "koi.txt", FileAccess.WRITE)
	f.store_string("# name: Koi-Test\n# par: 1\n# ink: 4\n%s%s\n" % [head, grid])
	f.close()
	await load_path(DIR + "koi.txt", world)

func send(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()   # sofort, nicht erst ein Bild später
	await process_frame

func slide(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)
	Input.flush_buffered_events()   # sofort, nicht erst ein Bild später
	await process_frame

func drag(from: Vector2, to: Vector2) -> void:
	await send(from, true)
	await slide(to)
	await send(to, false)

func tap_at(at: Vector2) -> void:
	await send(at, true)
	await send(at, false)

## Bis die Aktion fertig ist und nichts mehr schwimmt.
func still() -> void:
	for i in 400:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await create_timer(0.2).timeout

## Wo Inky und das Echo auf `cell` gerade zu sehen sind (Bildschirm).
func inky() -> Vector2:
	return scene.to_screen(scene.player_drawn() - scene.current_room().position)

func echo(cell: Vector2i) -> Vector2:
	var n: Node2D = scene.current_room().echo_node(cell)
	if n == null:
		check(false, "Echo-Bild auf %s fehlt" % cell)
		return Vector2.ZERO
	return scene.to_screen(n.position + Vector2(0, float(n.get_meta("sink", 0.0))))

func echoes() -> Array:
	var out: Array = scene.state.statues.keys()
	out.append_array(scene.state.wet.keys())
	return out

## Zug über die Regeln der Szene (Vorbereitung, keine Geste).
func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(a[1])
		"t": scene.act_throw(a[1])
		"s": scene.act_suck(a[1])
	await still()

## Zieht vom gezeichneten Echo auf `cell` zum gezeichneten Inky. Erwartet genau
## den Zustand, den die Regel „zurückholen“ ergibt (`ok` false: nichts passiert).
func recall(cell: Vector2i, what: String, ok := true) -> void:
	var want: RefCounted = scene.state.clone()
	check(rules.can_suck(scene.data, want, cell) == ok, "%s: Regel sagt %s" % [what, "holbar" if ok else "nicht holbar"])
	if ok:
		rules.apply_suck(scene.data, want, cell)
	print("   Inky %s (gezeichnet über Zelle %s), Echo %s (gezeichnet über Zelle %s)" % [scene.state.player,
		scene.grid.world_to_cell(scene.to_field(inky())), cell, scene.grid.world_to_cell(scene.to_field(echo(cell)))])
	scene.hud.clear_message()
	await drag(echo(cell), inky())
	var said: String = scene.feedback.text
	await still()
	check(scene.state.key() == want.key(), "%s: Zug vom Echo auf Inky%s" % [what, "" if said == "" else " (Meldung: %s)" % said])

# ---------------------------------------------------------------- Fälle

## Kikis Raum: Echo auf der Platte, Inky auf dem Koi in der Tür.
func _kiki() -> void:
	print("w05_06_02, Zugfolge der Lösung bis zum Holen")
	await load_path("res://levels/rooms/w05_06_02.txt")
	await still()
	for a: Array in [["m", -1], ["m", 1], ["t", v(1, 3)], ["m", 1], ["m", 1]]:
		await act(a)
	check(scene.state.player == v(4, 4) and rules.koi_at(scene.state, v(4, 5)), "Inky steht in der Tür auf dem Koi")
	await recall(v(1, 4), "w05_06_02")

const KOI := "##########\n#.......E#\n#........#\n#S.......#\n###~C~####\n##########"
const SHIP := "##########\n#.......E#\n#........#\n#S.......#\n###~b~####\n##########"
const OLD := "##########\n#.......E#\n#...A....#\n#S.......#\n###~C~####\n##########"
const HOOK := "##########\n#.......E#\n#..JJJ...#\n#S.......#\n###~C~####\n##########"

## Jede Lage: Name, Raum, Kopf, Zugfolge. Danach wird jedes Echo im Raum einmal
## vom Bild aus zum Bild von Inky gezogen. Holbar oder nicht sagt die Regel.
func _columns() -> void:
	var t := "t"
	var m := "m"
	var ship_old := OLD.replace("C", "b")
	var ship_hook := HOOK.replace("C", "b")
	var all := [
		["Koi: Inky darauf, Echo am linken Ufer", KOI, "", [[t, v(2, 1)], [m, 1], [m, 1]]],
		["Koi: Inky darauf, Echo am rechten Ufer", KOI, "", [[m, 1], [t, v(6, 3)], [m, 1]]],
		["Koi: Echo darauf, Inky am linken Ufer", KOI, "", [[m, 1], [t, v(1, 1)], [t, v(4, 1)]]],
		["Koi: Echo darauf, Inky am rechten Ufer", KOI, "", [[m, 1], [m, -1], [m, 1], [m, 1], [t, v(3, 1)], [m, 1], [t, v(4, 1)]]],
		["Koi: Inky auf dem Echo", KOI, "", [[m, 1], [t, v(1, 1)], [t, v(4, 1)], [m, 1]]],
		["Koi: Inky auf zwei Echos", KOI, "", [[t, v(2, 1)], [m, 1], [t, v(4, 1)], [t, v(3, 1)], [t, v(5, 1)], [m, 1]]],
		["Koi: zwei Echos darauf, Inky daneben", KOI, "", [[m, 1], [t, v(5, 2)], [t, v(4, 1)]]],
		["Koi: nasses Echo darauf", KOI, "# wet: on\n", [[m, 1], [t, v(5, 2)]]],
		["Koi: Inky darauf, nasses Echo am Ufer", KOI, "# wet: on\n", [[m, 1], [t, v(6, 3)], [m, 1]]],
		["Koi: Inky auf dem alten Echo", OLD, "", [[t, v(2, 1)], [m, 1], [m, 1]]],
		["Koi: Inky auf eigenem auf altem Echo", OLD, "", [[t, v(2, 1)], [m, 1], [t, v(4, 1)], [m, 1]]],
		["Koi: altes Echo darauf, Inky am Ufer", OLD, "", [[m, 1], [m, -1], [m, 1]]],
		["Koi: Echo am Haken über Inky", HOOK, "", [[m, 1], [t, v(3, 1)], [m, 1]]],
		["Schiff: Inky darauf, Echo am linken Ufer", SHIP, "", [[m, 1], [t, v(3, 1)], [m, 1], [m, 1], [t, v(2, 2)]]],
		["Schiff: Inky darauf, Echo am rechten Ufer", SHIP, "", [[m, 1], [t, v(3, 1)], [m, 1], [m, 1], [t, v(6, 1)]]],
		["Schiff: Echo darauf, Inky am rechten Ufer", SHIP, "", [[m, 1], [t, v(3, 1)], [m, 1], [m, 1], [m, 1], [t, v(5, 1)]]],
		["Schiff: Inky auf dem Echo", SHIP, "", [[m, 1], [t, v(3, 1)], [m, 1], [t, v(4, 1)], [m, 1]]],
		["Schiff: Inky auf zwei Echos", SHIP, "", [[m, 1], [t, v(3, 1)], [t, v(3, 1)], [m, 1], [t, v(4, 1)], [t, v(4, 1)], [m, 1]]],
		["Schiff: zwei Echos darauf, Inky daneben", SHIP, "", [[m, 1], [t, v(3, 1)], [m, 1], [t, v(4, 1)], [t, v(4, 1)]]],
		["Schiff: nasses Echo darauf, Inky am Ufer", SHIP, "# wet: on\n", [[m, 1], [t, v(4, 1)]]],
		["Schiff: Inky auf dem alten Echo", ship_old, "", [[m, 1], [t, v(3, 1)], [m, 1], [m, 1]]],
		["Schiff: Echo am Haken über Inky", ship_hook, "", [[m, 1], [t, v(4, 1)], [t, v(3, 3)], [m, 1], [m, 1]]],
	]
	for c: Array in all:
		print(c[0])
		await load_text(c[1], "# radius: 4\n" + c[2])
		await still()
		for a: Array in c[3]:
			var key: String = scene.state.key()
			await act(a)
			if scene.state.key() == key:
				check(false, "%s: Zug %s geht" % [c[0], a])
		var done := false
		for cell: Vector2i in echoes():
			var old: bool = rules.is_old_echo(scene.data, scene.state, cell)
			var ok: bool = rules.can_suck(scene.data, scene.state, cell)
			done = done or ok or old
			var key: String = scene.state.key()
			await recall(cell, "%s, Echo %s" % [c[0], cell], ok)
			if scene.state.key() != key:
				scene.undo()
				await still()
		check(done, "%s: mindestens ein Echo geprüft" % c[0])

## Mitten in der Fahrt: Der Finger trifft, was zu sehen ist.
func _swimming() -> void:
	print("Tippen, während der Koi schwimmt")
	for wait in [0, 2, 5, 8]:
		# Echo auf dem Koi, Inky daneben; der letzte Wurf läuft noch.
		await load_text(KOI, "# radius: 4\n")
		await still()
		for a: Array in [["m", 1], ["t", v(5, 2)]]:
			await act(a)
		var cell: Vector2i = echoes()[0]
		var want: RefCounted = scene.state.clone()
		rules.apply_throw(scene.data, want, v(2, 1))
		var after := Vector2i(-1, -1)
		for c: Vector2i in want.statues:
			if rules.koi_at(want, c + Vector2i.DOWN):
				after = c
		rules.apply_suck(scene.data, want, after)
		scene.act_throw(v(2, 1))      # ein zweiter Wurf, der Koi trägt das Echo weiter
		for i in wait:
			await process_frame
		await drag(echo(after) if scene.current_room().echo_node(after) != null else echo(cell), inky())
		await still()
		await still()
		check(scene.state.key() == want.key(), "Finger nach %d Bildern: das schwimmende Echo kommt zurück" % wait)
	# Inky fährt, das Echo steht am Ufer.
	for wait in [0, 3, 6, 10]:
		await load_text(KOI, "# radius: 4\n")
		await still()
		for a: Array in [["m", 1], ["t", v(6, 3)]]:
			await act(a)
		var want: RefCounted = scene.state.clone()
		rules.apply_move(scene.data, want, 1)
		rules.apply_suck(scene.data, want, v(6, 3))
		scene.act_step(1)
		for i in wait:
			await process_frame
		await send(echo(v(6, 3)), true)
		await slide(inky())
		await send(inky(), false)
		await still()
		await still()
		check(scene.state.key() == want.key(), "Finger nach %d Bildern: Loslassen auf dem fahrenden Inky holt" % wait)

## Auch Werfen und Gehen treffen das Bild.
func _others() -> void:
	print("Werfen und Gehen auf dem Koi")
	await load_text(KOI, "# radius: 4\n")
	await still()
	for a: Array in [["m", 1], ["t", v(6, 3)], ["m", 1]]:
		await act(a)
	var want: RefCounted = scene.state.clone()
	rules.apply_throw(scene.data, want, v(6, 1))
	await drag(inky(), scene.cell_screen(v(6, 1)))
	await still()
	check(scene.state.key() == want.key(), "Wurf vom gezeichneten Inky aus")
	var key: String = scene.state.key()
	await tap_at(inky())
	await still()
	check(scene.state.key() == key, "Tipp auf den gezeichneten Inky ist kein Zug")
	await drag(scene.cell_screen(scene.state.player) + Vector2(0, -20), scene.cell_screen(v(6, 1)))
	await still()
	check(scene.state.key() == key or not scene.state.statues.is_empty(), "Auch die Zelle über dem Bild gilt weiter als Inky")
	# Tipp auf das Echo auf dem Koi heißt hinaufsteigen, wie an Land.
	await load_text(KOI, "# radius: 4\n")
	await still()
	for a: Array in [["m", 1], ["t", v(1, 1)], ["t", v(4, 1)]]:
		await act(a)
	want = scene.state.clone()
	rules.apply_move(scene.data, want, 1)
	for cell: Vector2i in echoes():
		if rules.koi_at(scene.state, cell + Vector2i.DOWN):
			await tap_at(echo(cell))
			break
	await still()
	check(scene.state.key() == want.key(), "Tipp auf das Echo auf dem Koi: Inky steigt hinauf")

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/r1/koi-test.save"
	rules = load("res://scripts/puzzle/puzzle_rules.gd")
	create_timer(400).timeout.connect(func() -> void:
		print("FAIL Zeit abgelaufen")
		quit(1))
	root.size = Vector2i(720, 1280)
	await _kiki()
	await _columns()
	await _swimming()
	await _others()
	print("ERGEBNIS: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)
