extends SceneTree

## Lauf N5, Strang L (Teil 3, „Lösung zeigen“).
## A) Für JEDEN Raum aller ausgelieferten Welten (Katalog: normale, geheime, Bonus-Räume): Die Lösung
##    aus game/data/loesungen.json (SolutionPlayer, die Kopie fürs Spiel) führt mit den Spielregeln
##    (PuzzleRules, nicht dem Solver) zum Ausgang. Ohne Bild, ohne Szene. Das ist der einzige Test,
##    der so über alle Räume läuft.
## B) An der echten Szene (headless): Knopf im Pausenmenü, Vorspielen, „Lösung“-Schild,
##    gesperrte Eingaben, Tipp bricht ab, danach steht der Raum am Anfang, und der Spielstand
##    ist unverändert (nichts gespeichert).
##   export APPDATA="C:\dev\Inkarus\build\n5\l\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/loesung_view_test.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

var failures := 0
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()

func snapshot() -> String:
	return JSON.stringify([gs.progress, gs.secrets, gs.notes, gs.scenes, gs.pages, gs.pieces,
		gs.skins_shown, gs.skins_kept, gs.unlocks_seen])

func _run() -> void:
	await process_frame
	var t0 := Time.get_ticks_msec()
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/loesung_test.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false
	await _part_a()
	var ta := float(Time.get_ticks_msec() - t0) / 1000.0
	print("Teil A: %.1f s" % ta)
	await _part_b()
	print("Lösungstest: %d Fehler, %.1f s gesamt" % [failures, float(Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- A: alle Räume

func _part_a() -> void:
	print("== A: Lösung jedes Raums führt im Spiel zum Ausgang ==")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var rooms := 0
	var missing: Array[String] = []
	var bad: Array[String] = []
	var kinds := {}
	for id: String in catalog.all_ids():
		var m = manifest_script.load_from_file(catalog.path_for(id))
		if m.error != "":
			bad.append("%s: %s" % [id, m.error])
			continue
		kinds[m.type] = int(kinds.get(m.type, 0)) + 1
		for i in m.room_ids.size():
			var rid: String = m.room_ids[i]
			rooms += 1
			var acts := SolutionPlayer.actions(rid)
			if acts.is_empty():
				missing.append(rid)
				continue
			var data := LevelData.load_from_file(m.room_paths[i])
			if data.error != "":
				bad.append("%s: %s" % [rid, data.error])
				continue
			var why := _play(data, acts)
			if why != "":
				bad.append("%s: %s" % [rid, why])
	print("  Räume: %d, mit Lösung: %d, ohne: %d (Level nach Art: %s)" % [rooms, rooms - missing.size(), missing.size(), kinds])
	for r in missing:
		print("  FEHLT ", r)
	for b in bad:
		print("  FAIL ", b)
	check(rooms > 0, "Räume gefunden")
	check(missing.is_empty(), "jeder Raum hat eine Lösung (%d fehlen)" % missing.size())
	check(bad.is_empty(), "jede Lösung führt zum Ausgang (%d Fehler)" % bad.size())
	failures += 0

func _play(data: PuzzleLevelData, actions: Array) -> String:
	var s := Rules.initial_state(data)
	for action: Array in actions:
		var ev: Array = []
		match str(action[0]):
			"m": ev = Rules.apply_move(data, s, int(action[1]))
			"c": ev = Rules.apply_climb(data, s, int(action[1]))
			"t": ev = Rules.apply_throw(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
			"s": ev = Rules.apply_suck(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
		if ev.is_empty():
			return "Zug %s abgelehnt" % [action]
		if s.dead:
			return "tödlich bei %s" % [action]
	if not s.won:
		return "nicht gewonnen"
	if s.player != data.exit_cell and not data.end_dark:
		return "endet nicht am Ausgang"
	return ""

# ---------------------------------------------------------------- B: Szene

func _open_level(id: String, room: int) -> Node:
	gs.progress = {}
	gs.save_run(id, room, true, false)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", catalog.path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var sc := current_scene
	sc.hud.hide_notes()
	await create_timer(0.3).timeout
	return sc

func _part_b() -> void:
	print("== B: Szene ==")
	var sc := await _open_level("w01_02", 0)
	check(sc.data.id == "w01_02_01", "Raum w01_02_01 offen")
	sc.hud.open_pause()
	var btn := sc.hud.pause_overlay.find_child("SolutionButton", true, false) as Button
	check(btn != null, "Pausenmenü hat den Knopf")
	check(btn != null and btn.text == "Lösung zeigen", "Knopf heißt „Lösung zeigen“ (DE)")
	var before := snapshot()
	var start_key: String = sc.state.key()
	btn.pressed.emit()
	await process_frame
	check(sc.demo_active, "Vorspielen läuft")
	check(not sc.hud.pause_open(), "Pausenmenü ist zu")
	check(sc.hud.demo_badge.visible and sc.hud.demo_badge.text == "Lösung", "Schild „Lösung“ steht oben")
	check(sc.hud.demo_on(), "Schutzschicht liegt über allem")
	sc.undo()
	sc.restart_level()
	sc.input.tap(Vector2(300, 600))
	check(sc.demo_active, "Eingaben gesperrt (Undo, Neustart, Tippen ändern nichts)")
	var seen := {"threw": false}   # Lambdas fangen einfache Werte als Kopie
	var done := await until(func() -> bool:
		if sc.state.peak > 0 or sc.state.spent > 0:
			seen["threw"] = true
		return not sc.demo_active, 90.0)
	check(done, "Vorspielen endet von selbst")
	check(seen["threw"], "der Wurf wurde vorgespielt (Tinte ausgegeben)")
	await process_frame
	check(sc.state.key() == start_key, "Raum steht wieder am Anfang")
	check(not sc.hud.demo_badge.visible and not sc.hud.demo_on(), "Schild und Schutzschicht sind weg")
	check(not sc.is_busy() and sc.anim.base_speed == 1.0, "Spiel nimmt wieder Eingaben an, Tempo normal")
	check(snapshot() == before, "Spielstand unverändert (nichts gespeichert)")
	check(sc.room_index == 0 and not sc.level_done, "kein Raum weitergeschaltet")
	# Tipp bricht ab
	sc.show_solution()
	await create_timer(1.0).timeout
	check(sc.demo_active, "zweites Vorspielen läuft")
	sc.hud.demo_tapped.emit()
	await process_frame
	check(not sc.demo_active and sc.state.key() == start_key, "Tipp beendet das Vorspielen, Raum am Anfang")
	check(snapshot() == before, "Spielstand nach Abbruch unverändert")
	# Danach selbst spielen: Eingaben gehen wieder
	sc.act_step(1)
	await until(func() -> bool: return not sc.is_busy(), 10.0)
	check(sc.state.key() != start_key, "danach spielt man selbst (Zug geht)")
	# Letzter Raum eines Levels: Sieg im Vorspielen schließt das Level nicht ab
	var sc2 := await _open_level("w01_01", 2)
	check(sc2.data.id == "w01_01_03", "letzter Raum w01_01_03 offen")
	var b2 := snapshot()
	sc2.show_solution()
	var done2 := await until(func() -> bool: return not sc2.demo_active, 90.0)
	check(done2, "Vorspielen im letzten Raum endet")
	check(not sc2.level_done and not gs.is_solved("w01_01"), "Level nicht als geschafft gespeichert")
	check(snapshot() == b2, "Spielstand unverändert (Level-Ende nicht ausgelöst)")
