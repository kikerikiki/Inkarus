extends SceneTree

## Spielt JEDES Level des Spiels in der echten Level-Szene durch — über echte
## ScreenTouch-/ScreenDrag-Ereignisse, Raum für Raum, mit Kamerafahrten und
## Checkpoints (Runde 4, zweite eiserne Regel und F6).
##
## Pro Level zwei Durchgänge:
##   A  Hauptlösung in jedem Raum            -> Sterne [geschafft, sparsam, -]
##   B  im Tropfen-Raum die Tropfen-Lösung   -> Stern Tropfen
## Level mit geheimem Ausgang zusätzlich:
##   C  im X-Raum die Lösung über 'X'        -> Fund gespeichert
## Nach JEDER Aktion wird der Szenenzustand mit dem beabsichtigten
## Regelzustand verglichen, nicht nur der Endsieg.
##
## Wo ein einzelner Schritt nicht als Tap ausdrückbar ist (der Tap würde
## einen anderen Weg wählen), fällt der Runner auf die Tastatur-Zweitbelegung
## zurück und zählt das mit.
##
##   godot --headless --path game --script res://../tools/dev/playthrough_all.gd [-- w01]

const SOLUTIONS := "res://../tools/dev/solutions.json"

var failures := 0
var key_fallbacks := 0
var actions_played := 0
var scene: Node
var rules: GDScript
var solutions: Dictionary

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL ", message)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var from: Vector2 = scene.cell_screen(from_cell)
	var to: Vector2 = scene.cell_screen(to_cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false)

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame

func idle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return
	check(false, "Aktion kommt nicht zur Ruhe")

func load_level(id: String) -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = catalog.path_for(id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene

## Eine Solver-Aktion als Eingabe-Ereignis; danach Vergleich mit dem
## beabsichtigten Regelzustand.
func play_action(room_id: String, action: Array) -> void:
	var expected = scene.state.clone()
	var from: Vector2i = scene.state.player
	match action[0]:
		"t":
			var target := Vector2i(int(action[1][0]), int(action[1][1]))
			rules.apply_throw(scene.data, expected, target)
			await drag(from, target)
		"s":
			var source := Vector2i(int(action[1][0]), int(action[1][1]))
			rules.apply_suck(scene.data, expected, source)
			await drag(source, from)
		"m":
			var dx := int(action[1])
			rules.apply_move(scene.data, expected, dx)
			var path: Array = TapPath.find(scene.data, scene.state, expected.player)
			var front := from + Vector2i(dx, 0)
			var front_kind: String = rules.obj_at(scene.state, front)
			if path.size() == 1 and path[0][0] == "m" and int(path[0][1]) == dx:
				await tap(expected.player)
			elif front_kind == "b" or front_kind == "o" or front_kind == "w":
				await tap(front)  # Tap auf das Schiebbare = dagegen laufen
			else:
				key_fallbacks += 1
				await key(KEY_A if dx < 0 else KEY_D)
		"c":
			var dy := int(action[1])
			rules.apply_climb(scene.data, expected, dy)
			var cpath: Array = TapPath.find(scene.data, scene.state, expected.player)
			if cpath.size() == 1 and cpath[0][0] == "c" and int(cpath[0][1]) == dy:
				await tap(expected.player)
			else:
				# Lauf T3: Kletterschritt über das Leiterende hinaus, nach dem Inky
				# zurückfällt (ein Zug Warten). Im Spiel: Tipp auf die Zelle darüber.
				var up := from + Vector2i(0, dy)
				var way: Dictionary = TapPath.search(scene.data, scene.state, up)
				var moves: Array = way.get("moves", [])
				check(moves.size() == 1 and moves[0][0] == "c" and int(moves[0][1]) == dy,
					"%s: Kletterschritt %s ist kein eindeutiger Tap" % [room_id, action])
				await tap(up)
	actions_played += 1
	# Während der Animation steht der Regelzustand schon fest.
	check(scene.state.key() == expected.key() or scene._transitioning or scene.level_done,
		"%s: Aktion %s ergibt nicht den beabsichtigten Zustand" % [room_id, action])
	await idle()

## Ein Durchgang durch ein Level. `variant`: "main" | "drop" | "secret".
func run_level(id: String, variant: String) -> void:
	var gs := root.get_node("GameState")
	gs.clear_run(id)
	await load_level(id)
	if scene == null or scene.manifest == null or scene.rooms.is_empty():
		check(false, "%s lädt nicht" % id)
		return
	check(scene.room_index == 0, "%s beginnt in Raum 1" % id)
	var expect_thrifty := true
	var expect_drop := false
	var expect_secret := false
	var count: int = scene.rooms.size()
	for i in count:
		var room_id: String = scene.manifest.room_ids[i]
		check(scene.room_index == i, "%s: Kamera steht nicht auf Raum %d" % [id, i + 1])
		check(scene.world.position.is_equal_approx(scene.camera_pos(i)),
			"%s: Kamera nicht eingerastet" % room_id)
		# Lauf T5: alte Echos (Zeichen `A`) sind vom Start an Statuen im Zustand.
		var own_statues := 0
		for cell in scene.state.statues:
			if not PuzzleRules.is_old_echo(scene.data, scene.state, cell):
				own_statues += 1
		check(scene.state.spent == 0 and own_statues == 0,
			"%s: Raum beginnt nicht frisch" % room_id)
		var entry: Dictionary = solutions.get(room_id, {})
		if entry.is_empty():
			check(false, "%s: keine Lösung exportiert" % room_id)
			return
		var actions: Array = entry["actions"]
		var peak := int(entry["par"])
		if variant == "drop" and entry.has("drop_actions"):
			actions = entry["drop_actions"]
			peak = int(entry["drop_par"])
			expect_drop = true
		elif variant == "secret" and entry.has("secret_actions"):
			actions = entry["secret_actions"]
			peak = int(entry["secret_par"])
			expect_secret = true
		expect_thrifty = expect_thrifty and peak <= scene.data.par
		for action: Array in actions:
			await play_action(room_id, action)
		if i + 1 < count:
			check(scene.room_index == i + 1, "%s: kein Übergang nach Raum %d" % [room_id, i + 2])
			check(gs.get_run(id)["room"] == i + 1, "%s: Checkpoint fehlt" % room_id)
	# Der letzte Raum von Welt 5 endet mit dem Ende des Spiels (EndScroll, Lauf T5)
	# statt mit dem Siegesschirm; beim ersten Mal kommt davor die Bildfolge
	# `finale` (Lauf T6, B6).
	var ended: bool = scene.win_overlay != null or (scene.is_final_room()
		and (scene.end_scroll != null or scene.hud.get_node_or_null("Finale") != null))
	check(scene.level_done and ended, "%s (%s): Level-Ende fehlt" % [id, variant])
	check(scene.run_thrifty == expect_thrifty, "%s (%s): Stern Sparsam ist %s, erwartet %s"
		% [id, variant, scene.run_thrifty, expect_thrifty])
	check(scene.run_drop == expect_drop, "%s (%s): Stern Tropfen ist %s, erwartet %s"
		% [id, variant, scene.run_drop, expect_drop])
	check(scene.run_secret == expect_secret, "%s (%s): geheimer Ausgang ist %s, erwartet %s"
		% [id, variant, scene.run_secret, expect_secret])

func _run() -> void:
	await process_frame
	create_timer(3000).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/playthrough-progress.save"
	gs.progress = {}
	gs.secrets = {}
	rules = load("res://scripts/puzzle/puzzle_rules.gd")
	solutions = JSON.parse_string(FileAccess.open(SOLUTIONS, FileAccess.READ).get_as_text())
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var only := OS.get_cmdline_user_args()
	root.size = Vector2i(360, 800)
	await process_frame
	var levels := 0
	var rooms := 0
	for id: String in catalog.all_ids():
		var wanted := only.is_empty()
		for prefix in only:
			wanted = wanted or id.begins_with(prefix)
		if not wanted:
			continue
		var m = manifest_script.load_from_file(catalog.path_for(id))
		var before := failures
		await run_level(id, "main")
		var has_drop := false
		var has_secret := false
		for room_id: String in m.room_ids:
			has_drop = has_drop or solutions.get(room_id, {}).has("drop_actions")
			has_secret = has_secret or solutions.get(room_id, {}).has("secret_actions")
		check(has_drop, "%s: kein Tropfen im Level" % id)
		if has_drop:
			await run_level(id, "drop")
			check(gs.star_flags(id)[2], "%s: Stern Tropfen nicht gespeichert" % id)
		if has_secret:
			await run_level(id, "secret")
			check(gs.has_secret(catalog.world_of(id)), "%s: Fund nicht gespeichert" % id)
		# Lauf S2, B2: Ohne Stern „sparsam“ (das offene Blatt) bleibt der Platz leer.
		check(gs.star_flags(id)[0] and gs.star_flags(id)[1] == catalog.has_thrifty(id),
			"%s: Sterne Geschafft/Sparsam nicht gespeichert (sparsam erwartet: %s)" % [id, catalog.has_thrifty(id)])
		levels += 1
		rooms += m.room_ids.size()
		print("%s %s  (%d Räume%s%s)" % ["OK  " if failures == before else "FAIL", id,
			m.room_ids.size(), ", Tropfen" if has_drop else "", ", geheim" if has_secret else ""])
	print("== %d Level, %d Räume, %d Aktionen über Eingabe-Ereignisse, %d davon per Taste, %d Fehler =="
		% [levels, rooms, actions_played, key_fallbacks, failures])
	quit(1 if failures > 0 or levels == 0 else 0)
