extends SceneTree

## Lauf N5, K (1.8, 1.9): Koi fängt Echos, und kein Text beim Zielen.
##   A  Regeln: Für jeden Raum mit Koi (tools/dev/koi_solver.json, erzeugt von koi_solver_dump.py aus
##      dem Solver) stimmen Wurfergebnis, Fangfeld (KoiCatch.field = Wasserring) und Ort des neuen
##      Echos nach dem Wurf mit dem Solver überein, für jeden Stand und jedes Ziel. Abweichungen
##      stehen als „DIFF“ in der Ausgabe.
##   B  Darstellung je Koi-Raum: Der Wasserring beim Ziehen liegt auf dem Fangfeld des Solvers; der
##      Koi schwimmt erst, wenn das Geschoss über dem Fangfeld angekommen ist (nicht früher).
##   C  Kein Text beim Zielen: Beim Ziehen und beim ungültigen Loslassen steht kein Hinweis am
##      Bildschirm; der ungültige Bogen ist grau, nicht rot.
##   godot --headless --path game --script res://../tools/dev/koi_view_test.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")

var failures := 0
var diffs := 0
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

func cell_of(a: Variant) -> Vector2i:
	return Vector2i(-1, -1) if a == null else Vector2i(int(a[0]), int(a[1]))

func play(data: PuzzleLevelData, path: Array) -> PuzzleState:
	var s: PuzzleState = rules.initial_state(data)
	for a: Array in path:
		var ev: Array = []
		match a[0]:
			"m": ev = rules.apply_move(data, s, int(a[1]))
			"c": ev = rules.apply_climb(data, s, int(a[1]))
			"t": ev = rules.apply_throw(data, s, cell_of(a[1]))
			"s": ev = rules.apply_suck(data, s, cell_of(a[1]))
		if ev.is_empty():
			return null
	return s

## Alle Echos (trocken und nass) eines Zustands, sortiert wie im Solver (x, dann y).
func echoes_of(st: PuzzleState) -> Array:
	var out: Array = []
	for c: Vector2i in st.statues:
		out.append([c.x, c.y])
	for c: Vector2i in st.wet:
		out.append([c.x, c.y])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return out

func same_cells(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if int(a[i][0]) != int(b[i][0]) or int(a[i][1]) != int(b[i][1]):
			return false
	return true

# ---------------------------------------------------------------- A: Regeln

var _table: Array = []

func _regeln(dump: Dictionary) -> void:
	print("A: Wurfziele, Fangfeld und neues Echo gegen den Solver")
	var rooms_n := 0
	var states_n := 0
	var targets_n := 0
	var catches_n := 0
	var carried_n := 0
	for rid: String in dump:
		var data := LevelData.load_from_file("res://levels/rooms/%s.txt" % rid)
		if data.error != "":
			check(false, "%s: %s" % [rid, data.error])
			continue
		rooms_n += 1
		for smp: Dictionary in dump[rid]:
			var s := play(data, smp["path"])
			states_n += 1
			if s == null:
				check(false, "%s: Weg %s geht im Spiel nicht" % [rid, smp["path"]])
				continue
			# Koi-Lage und Inky wie im Solver
			var koi_ok: bool = s.koi.size() == (smp["koi"] as Array).size()
			for i in mini(s.koi.size(), (smp["koi"] as Array).size()):
				koi_ok = koi_ok and s.koi[i][0] == cell_of(smp["koi"][i][0]) and int(s.koi[i][1]) == int(smp["koi"][i][1])
			if not koi_ok or s.player != cell_of(smp["player"]):
				_diff(rid, smp, "-", "Stand", "Solver Koi %s Inky %s" % [smp["koi"], smp["player"]],
					"Spiel Koi %s Inky %s" % [s.koi, s.player])
			var solver_t: Dictionary = {}
			for row: Dictionary in smp["throws"]:
				solver_t[cell_of(row["t"])] = row
			for y in data.rows:
				for x in data.cols:
					var t := v(x, y)
					var out: Dictionary = rules.throw_outcome(data, s, t)
					var row: Dictionary = solver_t.get(t, {})
					targets_n += 1
					if row.is_empty() != out.is_empty():
						_diff(rid, smp, str(t), "Wurf gültig", "Solver %s" % (not row.is_empty()),
							"Spiel %s" % (not out.is_empty()))
						continue
					if row.is_empty():
						continue
					if str(row["kind"]) != str(out["kind"]) or cell_of(row["cell"]) != out["cell"]:
						_diff(rid, smp, str(t), "Wurfergebnis", "%s %s" % [row["kind"], cell_of(row["cell"])],
							"%s %s" % [out["kind"], out["cell"]])
					var field: Vector2i = KoiCatch.field(data, s, t)
					var want := cell_of(row["catch"])
					if want.x >= 0:
						catches_n += 1
					if field != want:
						_diff(rid, smp, str(t), "Fangfeld", str(want), str(field))
					if row["kind"] == "rest":
						var after: PuzzleState = s.clone()
						var ev: Array = rules.apply_throw(data, after, t)
						var echo_after := echoes_of(after)
						if want.x >= 0 and ev.size() > 0:
							carried_n += 1
						if row["after"] == null or not same_cells(echo_after, row["after"]):
							_diff(rid, smp, str(t), "Echos danach", str(row["after"]), str(echo_after))
	print("   %d Koi-Räume, %d Stände, %d Ziele, %d Würfe mit Fangfeld, %d davon mit gleichen Echos danach geprüft" % [
		rooms_n, states_n, targets_n, catches_n, carried_n])
	check(diffs == 0, "A: Spiel und Solver stimmen überein (%d Abweichungen)" % diffs)

func _diff(rid: String, smp: Dictionary, t: String, what: String, solver_says: String, game_says: String) -> void:
	diffs += 1
	if diffs <= 60:
		print("DIFF %s Weg %s Ziel %s: %s, %s, %s" % [rid, JSON.stringify(smp["path"]), t, what, solver_says, game_says])

# ---------------------------------------------------------------- Werkzeug (Szene)

func load_path(path: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.theme_override_world = 5
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func send(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func slide(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func still() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await create_timer(0.2).timeout

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(cell_of(a[1]))
		"s": scene.act_suck(cell_of(a[1]))
		"c": scene.act_walk([["c", int(a[1])]])
	await still()

## Wo Inky gezeichnet ist (Bildschirm).
func inky() -> Vector2:
	return scene.to_screen(scene.player_drawn() - scene.current_room().position)

# ---------------------------------------------------------------- B: Ring und Sprungzeitpunkt

func _darstellung(dump: Dictionary) -> void:
	print("B: Wasserring und Zeitpunkt des Koi-Sprungs")
	for rid: String in dump:
		# erster Stand mit einem Wurf, der ein Koi fängt, der nur aus Gehen und Werfen kommt
		var pick: Dictionary = {}
		var pick_t: Dictionary = {}
		for smp: Dictionary in dump[rid]:
			var ok := true
			for a: Array in smp["path"]:
				ok = ok and (a[0] == "m" or a[0] == "t" or a[0] == "s" or a[0] == "c")
			if not ok or (smp["path"] as Array).size() > 12:
				continue
			for row: Dictionary in smp["throws"]:
				if row["catch"] != null and row["kind"] == "rest" and row["after"] != null and not bool(row.get("dead", false)):
					pick = smp
					pick_t = row
					break
			if not pick.is_empty():
				break
		if pick.is_empty():
			print("   %s: kein Wurf im Fangbereich auf Wegen bis 12 Aktionen (übersprungen)" % rid)
			continue
		await load_path("res://levels/rooms/%s.txt" % rid)
		await still()
		for a: Array in pick["path"]:
			await act(a)
		var target := cell_of(pick_t["t"])
		var field := cell_of(pick_t["catch"])
		# Ziehen von Inky auf das Ziel: Ring auf dem Fangfeld des Solvers
		await send(inky(), true)
		await slide(scene.cell_screen(target))
		var shown: Dictionary = scene.current_room().board.preview()
		check(not shown.is_empty() and shown.get("koi", Vector2i(-1, -1)) == field,
			"%s: Wasserring auf %s (Solver-Fangfeld %s), Ziel %s" % [rid, shown.get("koi", "-"), field, target])
		check(scene.feedback.text == "",
			"%s: kein Text beim Ziehen" % rid)
		await send(scene.cell_screen(target), false)
		# Koi-Knoten beobachten: erst nach der Ankunft darf er sich bewegen
		var kn: Array = scene.current_room().koi_nodes()
		var before: Array = []
		for n in kn:
			before.append(n.position)
		var moved_at := -1.0
		var t0: float = scene.anim.clock
		for i in 400:
			await process_frame
			for k in kn.size():
				if moved_at < 0.0 and (kn[k].position as Vector2).distance_to(before[k]) > 20.0:   # die Fahrt, nicht das Ruhen
					moved_at = scene.anim.clock
			if moved_at >= 0.0 and scene.anim.catch_landed_at >= 0.0:
				break
		var landed: float = scene.anim.catch_landed_at
		print("   %s: Wurf bei %.3f, Geschoss über dem Fangfeld bei %.3f, Koi bewegt sich ab %.3f, Koi startet laut Animation %.3f" % [
			rid, t0, landed, moved_at, scene.anim.koi_started_at])
		check(landed >= 0.0 and moved_at >= 0.0, "%s: Geschoss kommt an, Koi schwimmt" % rid)
		check(moved_at >= landed - 0.001, "%s: Koi schwimmt erst nach der Ankunft (%.3f s danach)" % [rid, moved_at - landed])
		check(landed - t0 > 0.12, "%s: Ankunft liegt nach dem Abwurf (%.3f s Flug)" % [rid, landed - t0])
		await still()
		var s2: PuzzleState = scene.state
		var drawn := true
		for c: Array in pick_t["after"]:
			drawn = drawn and scene.current_room().echo_node(Vector2i(int(c[0]), int(c[1]))) != null
		check(drawn, "%s: das Echo ist dort gezeichnet, wo der Solver es hinstellt" % rid)
		check(same_cells(echoes_of(s2), pick_t["after"]),
			"%s: Echos stehen danach wie im Solver (%s)" % [rid, pick_t["after"]])

# ---------------------------------------------------------------- C: kein Text beim Zielen

func _kein_text() -> void:
	print("C: kein Text beim Zielen, ungültiger Bogen grau")
	var rid := "w05_06_01"
	await load_path("res://levels/rooms/%s.txt" % rid)
	await still()
	var board = scene.current_room().board
	# zu weit weg: ganz rechts oben
	var far := v(scene.data.cols - 2, 1)
	await send(inky(), true)
	await slide(scene.cell_screen(far))
	var shown: Dictionary = board.preview()
	check(not shown.is_empty() and not bool(shown["valid"]), "Ziel %s ist ungültig (zu weit oder keine Sicht)" % far)
	check(scene.feedback.text == "", "kein Text beim Ziehen auf ein ungültiges Ziel (steht: '%s')" % scene.feedback.text)
	await send(scene.cell_screen(far), false)
	await process_frame
	check(scene.feedback.text == "", "kein Text nach dem Loslassen auf ein ungültiges Ziel (steht: '%s')" % scene.feedback.text)
	check(board._inv_strength > 0.0, "der ungültige Bogen bleibt kurz stehen")
	var a: Vector2 = board.invalid_tip()
	await process_frame
	await process_frame
	var b: Vector2 = board.invalid_tip()
	check(a != b or board._inv_strength <= 0.0, "die Spitze zittert leicht (%s -> %s)" % [a, b])
	check(a.distance_to(board._inv_tip) <= 3.0, "das Zittern ist klein (%.1f px)" % a.distance_to(board._inv_tip))
	var gs: Node = root.get_node("GameState")
	var old_motion: Variant = gs.setting("reduce_motion")
	gs.set_setting("reduce_motion", true)
	check(board.invalid_tip() == board._inv_tip, "mit „Bewegung reduzieren“ zittert nichts")
	gs.set_setting("reduce_motion", old_motion)
	var reject: Color = (load("res://scripts/puzzle/puzzle_level.gd") as GDScript).COLOR_REJECT
	check(reject.r == reject.g and reject.g > 0.0 and reject.r < 0.6, "Farbe des ungültigen Bogens ist grau, nicht rot")
	await still()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n5/k/koi-view-test.save"
	rules = load("res://scripts/puzzle/puzzle_rules.gd")
	create_timer(500).timeout.connect(func() -> void:
		print("FAIL Zeit abgelaufen")
		quit(1))
	root.size = Vector2i(720, 1280)
	# KOI_LEGACY=1: Zeiten „vorher“ (ohne Warten der Koi) für koi_abgleich.md; die Prüfung B schlägt dann fehl.
	(load("res://scripts/puzzle/level_animator.gd") as GDScript).set("catch_legacy", OS.get_environment("KOI_LEGACY") == "1")
	var f := FileAccess.open("res://../tools/dev/koi_solver.json", FileAccess.READ)
	var dump: Dictionary = JSON.parse_string(f.get_as_text())
	_regeln(dump)
	await _darstellung(dump)
	await _kein_text()
	print("ERGEBNIS: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)
