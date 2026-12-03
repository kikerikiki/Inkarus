extends SceneTree

## Korrektur C5 bis C8: Brocken (Abrutschen), Wind-Vorschau, Stacheln, Rahmen.
##   godot --headless --path game --script res://../tools/dev/boulder_test.gd
## Mit Fenster und `-- shots` entstehen Bilder unter build/c5/.

const DIR := "res://../build/death_rooms/"
const OUT := "res://../build/c5/"
const BLOCKED := "##########\n#........E\n#........#\n#.S.O#...#\n##########"
const FREE := "##########\n#........E\n#........#\n#.S.O....#\n##########"

var failures := 0
var scene: Node
var shots := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func file(text: String, head := "") -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(DIR + "brocken.txt", FileAccess.WRITE)
	f.store_string("# name: Brocken\n# par: 1\n# ink: 3\n%s%s\n" % [head, text])
	f.close()
	return DIR + "brocken.txt"

func load_path(path: String, world := 0) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func idle() -> void:
	for i in 400:
		await process_frame
		if not scene._busy:
			return
	check(false, "Aktion endet")

func tap(cell: Vector2i) -> void:
	scene._on_tap(scene.cell_screen(cell))
	await idle()

func touch(cell: Vector2i, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * scene.cell_screen(cell)
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame

func drag_to(cell: Vector2i) -> void:
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * scene.cell_screen(cell)
	Input.parse_input_event(e)
	await process_frame

func snap(name: String, region := Rect2i()) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	(img if region.size.x == 0 else img.get_region(region)).save_png(OUT + name + ".png")

## Erwartet: Tipp tut regeltechnisch nichts, Inky rutscht ab.
func expect_slip(act: Callable, what: String) -> void:
	var key: String = scene.state.key()
	var undo: int = scene._undo.size()
	var tick: int = scene.state.tick
	await act.call()
	check(scene.anim.is_slipping(), what + ": rutscht ab")
	check(not scene._busy, what + ": hält keine Eingabe auf")
	check(scene.state.key() == key and scene._undo.size() == undo and scene.state.tick == tick,
		what + ": kein Zug, kein Undo, kein Takt")

func _run() -> void:
	await process_frame
	shots = "shots" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/boulder-test.save"
	gs.settings["reduce_motion"] = false
	create_timer(120).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(720, 1280)
	var rules: GDScript = load("res://scripts/puzzle/puzzle_rules.gd")
	var boulder := Vector2i(4, 3)

	# ---- fest: aus der Ferne hinlaufen und abrutschen
	await load_path(file(BLOCKED))
	await tap(boulder)
	check(scene.state.player == Vector2i(3, 3) and scene._undo.size() == 1, "Ferner fester Brocken: läuft hin")
	check(scene.anim.is_slipping(), "Ferner fester Brocken: rutscht danach ab")
	for i in 8:
		await snap("slip_%d" % i, Rect2i(0, 520, 720, 260))
		await create_timer(0.05).timeout
	for i in 60:
		await process_frame
	check(not scene.anim.is_slipping() and scene.player_sprite.rotation == 0.0
		and is_equal_approx(scene.player_sprite.position.x, scene._sprite_rest.x), "Danach steht Inky wie vorher")
	await expect_slip(func() -> void: await tap(boulder), "Tipp auf festen Brocken daneben")
	await expect_slip(func() -> void: await tap(boulder + Vector2i.UP), "Tipp auf die Zelle darüber")
	await expect_slip(func() -> void: scene.act_step(1); await process_frame, "Taste gegen festen Brocken")
	# Die nächste Eingabe läuft sofort.
	scene.act_step(-1)
	check(scene._busy and not scene.anim.is_slipping() and scene._slip == Vector2.ZERO,
		"Schritt beendet das Abrutschen sofort")
	await idle()
	check(scene.state.player == Vector2i(2, 3), "Schritt ausgeführt")
	# Undo mitten im Abrutschen
	await tap(boulder)
	scene.undo()
	check(not scene.anim.is_slipping() and scene._slip == Vector2.ZERO and scene.state.player == Vector2i(2, 3),
		"Undo nimmt nur den Weg zurück")
	# Bewegung reduzieren
	gs.settings["reduce_motion"] = true
	scene.act_step(1)
	await idle()
	var far := 0.0
	await tap(boulder)
	for i in 40:
		await process_frame
		far = maxf(far, scene._slip.length())
	check(far > 0.0 and far <= 4.01 and scene.player_sprite.rotation == 0.0, "Bewegung reduzieren: nur ein winziger Ruck")
	gs.settings["reduce_motion"] = false

	# ---- nass: kein Takt
	await load_path(file(BLOCKED.replace(".S.O", "..SO"), "# wet: on\n"))
	scene.act_throw(Vector2i(1, 3))
	await idle()
	var wet: String = str(scene.state.wet)
	await expect_slip(func() -> void: await tap(boulder), "Nasses Echo im Raum")
	check(str(scene.state.wet) == wet and not scene.state.wet.is_empty(), "Nasses Echo trocknet dabei nicht")

	# ---- schiebbar: wie bisher
	await load_path(file(FREE))
	var want: Variant = scene.state.clone()
	rules.apply_move(scene.data, want, 1)
	rules.apply_move(scene.data, want, 1)
	await tap(boulder)
	check(scene.state.key() == want.key() and scene.state.boulders.has(Vector2i(8, 3)) and not scene.anim.is_slipping(),
		"Ferner freier Brocken: hinlaufen und schieben in einem Zug")
	check(scene._undo.size() == 1, "Ein Undo-Schritt")
	await load_path(file(FREE.replace(".S.O", "..SO")))
	await tap(boulder)
	check(scene.state.boulders.has(Vector2i(8, 3)) and scene.state.player == boulder, "Freier Brocken daneben: schieben")
	await load_path(file(FREE.replace(".S.O", "..SO")))
	scene.act_step(1)
	await idle()
	check(scene.state.boulders.has(Vector2i(8, 3)), "Taste gegen freien Brocken: schieben")
	await load_path(file(FREE.replace(".S.O", "..SO")))
	await expect_slip(func() -> void: await tap(boulder + Vector2i.UP), "Freier Brocken, Tipp auf die Zelle darüber")
	check(scene.state.boulders.has(boulder), "Der Brocken bleibt liegen")

	# ---- über ein Echo davor geht es weiter hinauf
	await load_path(file(BLOCKED))
	scene.act_throw(Vector2i(3, 3))
	await idle()
	await tap(boulder + Vector2i.UP)
	check(scene.state.player == boulder + Vector2i.UP, "Über das Echo davor auf den Brocken")
	await create_timer(0.6).timeout
	await snap("stand_on_boulder", Rect2i(0, 420, 720, 360))

	# ---- C5: Wind-Vorschau
	for wind in [1, -1, 0]:
		await load_path(file("##########\n#........E\n#........#\n#..S.....#\n####.....#\n##########", "# wind: %d\n" % wind if wind != 0 else ""))
		var target := Vector2i(5, 2)
		await touch(scene.state.player, true)
		await drag_to(target)
		var out: Dictionary = rules.throw_outcome(scene.data, scene.state, target)
		var p: Dictionary = scene.current_room().board.preview()
		check(not out.is_empty() and p["valid"], "Wind %d: gültiger Wurf" % wind)
		var land: Vector2i = out["cell"]
		if wind != 0:
			check(land.x == target.x + wind, "Wind %d: verschoben" % wind)
			check(p["mark"] == land and p["outcome"]["cell"] == land
				and p["line_to"] == scene.grid.cell_center(land), "Wind %d: nur die Landezelle markiert" % wind)
		else:
			check(p["mark"] == target and p["line_to"] == scene.gesture.position, "Ohne Wind: unverändert")
		await create_timer(0.3).timeout
		await snap("wind_%d" % wind, Rect2i(0, 420, 720, 440))
		await touch(target, false)
		await idle()
		check(scene.state.statues.has(land), "Wind %d: Echo steht auf der gezeigten Zelle" % wind)

	# ---- C8: Rahmen
	var puddle: GDScript = load("res://scripts/puzzle/puddle_cell.gd")
	await load_path(file("##########\n#........E\n#.S......#\n###~~.~###\n##########"))
	for c: Array in [[Vector2i(3, 3), []], [Vector2i(4, 3), [1]], [Vector2i(6, 3), [-1]]]:
		check(Array(puddle.frame_sides(scene.data, c[0])) == c[1], "Rahmen %s: %s" % c)
	check(Array(puddle.frame_sides(scene.data, Vector2i(6, 3))) == [-1], "Rahmen nur an der offenen Seite")
	await create_timer(0.4).timeout
	await snap("rahmen_test", Rect2i(0, 420, 720, 440))
	scene.act_throw(Vector2i(4, 3))
	await create_timer(1.0).timeout
	await snap("rahmen_gefuellt", Rect2i(0, 420, 720, 440))

	# ---- C7: überall derselbe Streifen, ungefärbt
	for world in range(1, load("res://scripts/puzzle/level_catalog.gd").WORLD_COUNT + 1):
		if not ResourceLoader.exists("res://themes/world_%d.tres" % world):
			continue  # Welt im Bau, noch ohne eigenes Thema
		await load_path(file("########\n#S....E#\n##^^#.##\n#####.##"), world)
		var n := 0
		for s: Node in scene.current_room().find_children("*", "Node2D", true, false):
			if "strip" in s and s.strip == "stacheln":
				n += 1
				var mod := Color.WHITE
				var up := s
				while up is CanvasItem:
					mod *= up.modulate * up.self_modulate
					if up.material != null:
						check(false, "Welt %d: kein Shader" % world)
					up = up.get_parent()
				check(mod == Color.WHITE, "Welt %d: Stacheln ungefärbt" % world)
		check(n == 3, "Welt %d: Stacheln und Abgrund mit demselben Bild" % world)
		gs.settings["reduce_motion"] = true
		await create_timer(0.4).timeout
		await snap("spikes_w%d" % world)
		gs.settings["reduce_motion"] = false

	print("ERGEBNIS: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)
