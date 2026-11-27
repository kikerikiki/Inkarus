extends SceneTree

## Abnahme Lauf E: Das Testlevel mit 3 Räumen (Tropfen, geheimer Ausgang) wird
## ausschließlich über echte ScreenTouch-/ScreenDrag-Ereignisse gespielt.
## Geprüft: Raumübergänge, Kamera, Checkpoint und Wiedereinstieg, Input-Puffer,
## Undo, Reset, Tod in Raum 3, Tropfen, geheimer Ausgang, die drei Sterne.
##
##   godot --headless --path game --script res://../tools/dev/room_flow_test.gd
## Mit Fenster (ohne --headless) entstehen zusätzlich die Screenshots unter
## docs/screenshots/room_flow_*.png.

const LEVEL := "res://levels/test_rooms.level"
const SHOTS := "res://../docs/screenshots/room_flow_%s.png"

var failures := 0
var scene: Node
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

# ---------------------------------------------------------------- Eingabe

func touch(at: Vector2, down: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = index
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.grid.cell_center(cell)
	await touch(at, true)
	await touch(at, false)

func drag(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var from: Vector2 = scene.grid.cell_center(from_cell)
	var to: Vector2 = scene.grid.cell_center(to_cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false)

func throw_to(cell: Vector2i) -> void:
	await drag(scene.state.player, cell)

func suck_from(cell: Vector2i) -> void:
	await drag(cell, scene.state.player)

func press(button: Control) -> void:
	var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	await touch(at, true)
	await touch(at, false)
	await process_frame

## Wartet, bis Animation UND Raumwechsel fertig sind.
func idle() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return
	check(false, "Aktion kommt zur Ruhe")

func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(SHOTS % label)

func load_level() -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = LEVEL
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

func camera_on(index: int) -> bool:
	return scene.world.position.is_equal_approx(-scene.rooms[index].position)

# ---------------------------------------------------------------- Räume lösen

func solve_room_1() -> void:
	await tap(Vector2i(3, 4))
	await idle()
	await throw_to(Vector2i(4, 4))
	await idle()
	await tap(scene.data.exit_cell)
	await idle()

func solve_room_3() -> void:
	await tap(Vector2i(4, 2))
	await idle()
	await throw_to(Vector2i(3, 1))
	await idle()
	await tap(scene.data.exit_cell)
	await idle()

# ---------------------------------------------------------------- Ablauf

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/room-flow-progress.save"
	gs.progress = {}
	gs.secrets = {}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../docs/screenshots"))
	root.size = Vector2i(360, 800)
	await process_frame

	print("== Durchgang A: Tropfen, sparsam, Tod, Undo, Reset ==")
	await load_level()
	check(scene.rooms.size() == 3, "Level hat 3 Räume")
	check(scene.room_index == 0 and camera_on(0), "Start in Raum 1, Kamera steht")
	check(scene.hud.dots.visible and scene.hud.dots.room_count == 3 and scene.hud.dots.has_drop,
		"Fortschrittsanzeige zeigt 3 Räume und den Tropfen")
	await snap("room1")

	# --- Raum 1: Input-Puffer. Der Wurf wird WÄHREND des Laufens gezogen.
	await tap(Vector2i(3, 4))
	check(scene._busy, "Laufweg läuft")
	await drag(Vector2i(3, 4), Vector2i(4, 4))
	check(scene.state.statues.is_empty(), "Wurf während der Animation ist nur vorgemerkt")
	await idle()
	check(scene.state.statues.has(Vector2i(4, 4)), "vorgemerkter Wurf wird direkt danach ausgeführt")
	# Undo nimmt genau den Wurf zurück, dann den ganzen Laufweg in einem Schritt
	await press(scene.hud.undo_button)
	check(scene.state.statues.is_empty() and scene.state.spent == 0 \
		and scene.state.player == Vector2i(3, 4), "Undo nimmt den Wurf zurück")
	await press(scene.hud.undo_button)
	check(scene.state.player == scene.data.spawn, "Undo nimmt den ganzen Laufweg zurück")
	await press(scene.hud.undo_button)
	check(scene.state.player == scene.data.spawn and scene.feedback.text == "Raumanfang",
		"Undo am Raumanfang ändert nichts und sagt es")
	await solve_room_1()
	check(scene.room_index == 1 and camera_on(1), "Raum 1 geschafft: Kamera steht auf Raum 2")
	check(scene.state.spent == 0 and scene.state.statues.is_empty() \
		and scene.state.player == scene.data.spawn, "Raum 2 beginnt frisch am Spawn, Tinte aufgefüllt")
	check(scene.player_node.position.is_equal_approx(scene.cell_pos(scene.data.spawn)),
		"Inky steht am Spawn von Raum 2")
	check(scene.rooms[0]._obj_nodes.is_empty(), "Echos aus Raum 1 sind zurückgeflossen")
	check(gs.get_run("test_rooms")["room"] == 1, "Raumübergang ist ein Checkpoint")
	check(scene.win_overlay == null, "Raum geschafft zeigt kein Overlay")
	await snap("room2")

	# --- Raum 2: Reset per Button, Undo des Resets, Tropfen, sparsam
	await tap(Vector2i(2, 5))
	await idle()
	await throw_to(Vector2i(3, 5))
	await idle()
	check(scene.state.statues.has(Vector2i(3, 5)), "Echo steht in Raum 2")
	await press(scene.hud.restart_button)
	check(scene.room_index == 1 and scene.state.statues.is_empty() \
		and scene.state.player == scene.data.spawn, "Reset betrifft nur Raum 2")
	await press(scene.hud.undo_button)
	check(scene.state.statues.has(Vector2i(3, 5)) and scene.state.player == Vector2i(2, 5),
		"Undo holt auch einen versehentlichen Reset zurück")
	await tap(Vector2i(3, 5))  # Tap auf die Statue: hinaufsteigen
	await idle()
	check(scene.state.drop and scene.state.player == Vector2i(3, 4), "Tropfen eingesammelt")
	check(scene.hud.dots.drop_found, "Fortschrittsanzeige zeigt den gefundenen Tropfen")
	await press(scene.hud.undo_button)
	check(not scene.state.drop and not scene.hud.dots.drop_found, "Undo legt den Tropfen zurück")
	await tap(Vector2i(3, 5))
	await idle()
	await tap(Vector2i(2, 5))
	await idle()
	await suck_from(Vector2i(3, 5))
	await idle()
	check(scene.state.spent == 0 and scene.state.drop, "Echo zurückgesaugt, Tropfen bleibt")
	await throw_to(Vector2i(4, 5))
	await idle()
	check(scene.state.filled.has(Vector2i(4, 5)), "Pfütze gefüllt")
	await tap(scene.data.exit_cell)
	# Tap WÄHREND des Raumwechsels: wird vorgemerkt und im neuen Raum ausgeführt
	for i in 400:
		await process_frame
		if scene._transitioning:
			break
	check(scene._transitioning, "Raumwechsel läuft")
	var ahead: Vector2 = scene.rooms[2].grid.cell_center(Vector2i(2, 2))
	await touch(ahead, true)
	await touch(ahead, false)
	await idle()
	check(scene.room_index == 2 and camera_on(2), "Raum 2 geschafft: Kamera steht auf Raum 3")
	check(scene.state.player == Vector2i(2, 2), "Tap während des Raumwechsels wird im neuen Raum ausgeführt")
	check(scene.run_drop and scene.run_thrifty, "Tropfen und Sparsamkeit zählen für den Durchgang")
	await snap("room3")

	# --- Raum 3: Tod. Vom Spawn aus die Platte beschweren öffnet das Fallgitter.
	scene.restart_level()
	var room3_start: String = scene.state.key()
	await throw_to(Vector2i(3, 1))
	check(scene.state.dead, "Falscher Wurf in Raum 3 ist tödlich")
	await idle()
	for i in 60:
		await process_frame
	check(scene.room_index == 2 and scene.state.key() == room3_start and not scene.state.dead,
		"Tod setzt nur Raum 3 zurück")
	check(scene.run_drop and gs.get_run("test_rooms")["room"] == 2, "Tod kostet weder Tropfen noch Checkpoint")
	check(scene.player_node.position.is_equal_approx(scene.cell_pos(scene.data.spawn)),
		"Inky steht nach dem Tod wieder am Spawn")
	await solve_room_3()
	check(scene.level_done and scene.win_overlay != null, "Level geschafft: Level-Ende sichtbar")
	check(gs.star_flags("test_rooms") == [true, true, true], "Drei Sterne einzeln gespeichert")
	check(gs.get_run("test_rooms")["room"] == 0, "Checkpoint nach Levelabschluss zurückgesetzt")
	for i in 60:
		await process_frame
	await snap("level_end")

	print("== Durchgang B: Wiedereinstieg, geheimer Ausgang, nicht sparsam ==")
	var again: Button = null
	for b: Button in scene.find_children("*", "Button", true, false):
		if b.text == "Nochmal":
			again = b
	await press(again)
	check(not scene.level_done and scene.room_index == 0 and camera_on(0) \
		and scene.win_overlay == null, "Nochmal beginnt das Level in Raum 1")
	# Raum 1 mit zwei Echos (Ziel ist 1): nicht sparsam
	await tap(Vector2i(2, 4))
	await idle()
	await throw_to(Vector2i(1, 4))
	await idle()
	await solve_room_1()
	check(scene.room_index == 1 and not scene.run_thrifty, "Zwei Echos bei Ziel 1: Durchgang nicht mehr sparsam")
	# App verlassen und zurückkommen: Level öffnet im höchsten erreichten Raum
	await load_level()
	check(scene.room_index == 1 and camera_on(1), "Wiedereinstieg öffnet Raum 2")
	check(not scene.run_thrifty, "Zwischenstand der Sterne übersteht den Wiedereinstieg")
	check(scene.player_node.position.is_equal_approx(scene.cell_pos(scene.data.spawn)),
		"Inky steht nach dem Wiedereinstieg am Spawn von Raum 2")
	# Geheimer Ausgang: hinter der Stufe links oben
	await tap(Vector2i(3, 5))
	await idle()
	await throw_to(Vector2i(2, 5))
	await idle()
	await tap(scene.data.secret_cell)
	await idle()
	check(scene.room_index == 2 and scene.run_secret, "Geheimer Ausgang beendet den Raum und zählt als Fund")
	await solve_room_3()
	check(scene.level_done, "Durchgang B geschafft")
	var flags: Array = [true, scene.run_thrifty, scene.run_drop]
	check(flags == [true, false, false], "Durchgang B: nur der erste Stern")
	check(gs.star_flags("test_rooms") == [true, true, true], "Früher verdiente Sterne bleiben")
	for i in 60:
		await process_frame
	await snap("level_end_secret")

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
