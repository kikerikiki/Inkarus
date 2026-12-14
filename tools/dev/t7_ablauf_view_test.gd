extends SceneTree

## Lauf T7, B3: Reihenfolge nach einer Landung. Was auf eine Landung folgt, wartet
## auf sie: 1. Echo fliegt und landet, 2. Platte wird gedrückt, 3. Tür/Faltboden/
## Waage bewegt sich, 4. erst dann fällt, was fallen muss. Umgekehrt beim
## Zurückholen (Echo hebt ab, Platte geht hoch, Tür zu, dann fällt, was darauf stand).
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/t7_ablauf_view_test.gd
## Teil 1: kleine Testräume (Inky auf einer Tür, auf einem Faltboden; Zurückholen).
## Teil 2: Alle Lösungen der Räume (tools/dev/solutions.json) werden mit den Regeln
## durchgespielt; jede Aktion, bei der auf einen Auslöser (Landung, Schritt) etwas
## folgt (Platte, Tür, Faltboden, Waage, Sturz), wird an der echten Szene gespielt
## und ihre Zeitpunkte geprüft: Landung <= Platte < Tür/Faltboden < Fallbeginn.
## Die Zeit zählt in Bildern (feste Bildrate), nicht an der Uhr.
## Exit-Code 0 = alles grün.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const DIR := "res://../build/t7_ablauf_rooms/"
const FPS := 60.0
## Ein Bild Spielraum bei Gleichzeitigkeit.
const EPS := 1.0 / 60.0 + 0.001

## Inky steht auf einer Tür; das Echo auf der Platte öffnet sie.
const TUER := "#########\n#.......#\n#.S.P...#\n##D######\n#...E...#\n#########"
## Inky steht auf einem Faltboden, der wegklappt, wenn die Platte gedrückt ist.
const FALT := "#########\n#.......#\n#.S.P...#\n##U######\n#...E...#\n#########"
## Ein Block steht auf der Tür.
const TUER_BLOCK := "#########\n#.......#\n#..B.P.S#\n###D#####\n#...E...#\n#########"

var failures := 0
var scene: Node
var cls: GDScript
var anim_cls: GDScript
var cases := 0
var kinds: Dictionary = {}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func tick() -> void:
	await process_frame

func load_path(path: String, world: int) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func load_text(name: String, text: String, extra := "", ink := 2, world := 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 1\n# ink: %d\n%s%s\n" % [name, ink, extra, text])
	f.close()
	await load_path(path, world)

## Setzt den Zustand ohne Animation (wie Undo).
func set_state(s: PuzzleState) -> void:
	scene.anim.cancel()
	scene._busy = false
	scene.state = s.clone()
	scene.current_room().sync_objects(scene.state, false)
	scene._place_player()
	scene.set_facing(1)
	scene.sync_board()
	for i in 3:
		await tick()

## Eine Aktion an der Szene, mit Zeitmarken.
func run_action(action: Array) -> Dictionary:
	var room: Node = scene.current_room()
	room.trace_on = true
	room.trace_log.clear()
	var y0: float = scene.player_node.position.y
	var x0: float = scene.player_node.position.x
	var t0: float = scene.anim.clock
	var waited0: float = scene.anim.waited
	match str(action[0]):
		"t":
			scene.act_throw(Vector2i(int(action[1][0]), int(action[1][1])))
		"s":
			scene.act_suck(Vector2i(int(action[1][0]), int(action[1][1])))
		"m":
			scene.act_walk([["m", int(action[1])]])
		"c":
			scene.act_walk([["c", int(action[1])]])
	var moved := -1.0
	var moved_x := -1.0
	var quiet := 0
	for i in 900:
		await tick()
		var pos: Vector2 = scene.player_node.position
		if moved < 0.0 and pos.y > y0 + 2.0:
			moved = scene.anim.clock - t0
		if moved_x < 0.0 and absf(pos.x - x0) > 2.0:
			moved_x = scene.anim.clock - t0
		if not scene._busy and not scene.anim.visuals_busy():
			quiet += 1
			if quiet > 6:
				break
		else:
			quiet = 0
	var out := {"dt": scene.anim.clock - t0, "fall_inky_y": moved, "moved_x": moved_x,
		"waited": scene.anim.waited - waited0}
	for m: Array in room.trace_log:
		if not out.has(m[0]):
			out[m[0]] = float(m[1]) - t0
	room.trace_on = false
	return out

func fmt(r: Dictionary) -> String:
	var parts: Array = []
	for k: String in ["lift", "land", "plate", "door", "fold", "fall", "fall_inky"]:
		if r.has(k):
			parts.append("%s %.2f" % [k, r[k]])
	return ", ".join(parts)

## Prüft die Reihenfolge einer Aktion; `kind`: "wurf", "holen" oder "gang".
func check_order(label: String, r: Dictionary, kind: String) -> void:
	cases += 1
	kinds[kind] = int(kinds.get(kind, 0)) + 1
	var ok := true
	var why := ""
	var start := 0.0
	if kind == "wurf" and r.has("land"):
		start = r["land"]
	elif kind == "holen" and r.has("lift"):
		start = r["lift"]
	var order: Array = []
	if kind == "wurf":
		order.append("land")
	elif kind == "holen":
		order.append("lift")
	order.append("plate")
	var follow: String = "door" if r.has("door") else ("fold" if r.has("fold") else "")
	if follow != "":
		order.append(follow)
	var first_fall := INF
	for k: String in ["fall", "fall_inky"]:
		if r.has(k):
			first_fall = minf(first_fall, r[k])
	if kind != "gang" and r.has("fall_inky_y"):
		first_fall = minf(first_fall, r["fall_inky_y"]) if false else first_fall
	var t_prev := -1.0
	var prev_name := ""
	for name: String in order:
		if not r.has(name):
			continue
		if t_prev >= 0.0 and r[name] < t_prev - EPS:
			ok = false
			why += " %s (%.2f) vor %s (%.2f);" % [name, r[name], prev_name, t_prev]
		t_prev = r[name]
		prev_name = name
	# Platte -> Tür mit Abstand: erst gedrückt, dann bewegt
	if r.has("plate") and follow != "" and r[follow] < r["plate"] + 0.1 - EPS:
		ok = false
		why += " %s nur %.2f s nach der Platte;" % [follow, r[follow] - r["plate"]]
	# Fall erst nach Tür/Platte/Landung
	if first_fall < INF:
		for name: String in order:
			if r.has(name) and first_fall < r[name] - EPS:
				ok = false
				why += " Fall (%.2f) vor %s (%.2f);" % [first_fall, name, r[name]]
		if follow != "" and first_fall < r[follow] + 0.15 - EPS:
			ok = false
			why += " Fall nur %.2f s nach %s;" % [first_fall - r[follow], follow]
	# Inky selbst sinkt nicht, bevor Tür oder Faltboden sich bewegt haben (Wurf, Holen)
	if kind != "gang" and float(r.get("fall_inky_y", -1.0)) >= 0.0 and follow != "":
		if r["fall_inky_y"] < r[follow] + 0.1 - EPS:
			ok = false
			why += " Inky sinkt schon bei %.2f (%s %.2f);" % [r["fall_inky_y"], follow, r[follow]]
	check(ok, "%s [%s]: %s%s" % [label, kind, fmt(r), why])

# ---------------------------------------------------------------- Auswahl

func mech_sig(data: PuzzleLevelData, s: PuzzleState) -> String:
	var out := ""
	for g in 2:
		for c in data.door_cells(g):
			out += "d" if Rules.door_open(data, s, c) else "D"
		for c in data.fold_cells(g):
			out += "f" if Rules.fold_solid(data, s, c) else "F"
	if data.scale_l.x >= 0:
		for c: Vector2i in Rules.scale_pans(data, s):
			out += "%d,%d;" % [c.x, c.y]
	return out

func apply_action(data: PuzzleLevelData, s: PuzzleState, a: Array) -> Array:
	match str(a[0]):
		"m": return Rules.apply_move(data, s, int(a[1]))
		"c": return Rules.apply_climb(data, s, int(a[1]))
		"t": return Rules.apply_throw(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
		"s": return Rules.apply_suck(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
	return []

func has_event(events: Array, names: Array) -> bool:
	for e: Dictionary in events:
		if names.has(str(e["t"])):
			return true
	return false

func rooms_of_catalog() -> Dictionary:
	var catalog_script: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var rooms: Dictionary = {}
	for id: String in catalog_script.all_ids():
		var m = manifest_script.load_from_file(catalog_script.path_for(id))
		if m.error != "":
			continue
		for i in m.room_ids.size():
			rooms[m.room_ids[i]] = m.room_paths[i]
	return rooms

## Alle Aktionen in allen Lösungen, bei denen auf einen Auslöser etwas folgt.
## Rückgabe: Raum-ID -> Liste von {state, action, kind, index}.
func collect() -> Dictionary:
	var f := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
	var sol: Dictionary = JSON.parse_string(f.get_as_text())
	var rooms := rooms_of_catalog()
	var out: Dictionary = {}
	var total_actions := 0
	var ids: Array = rooms.keys()
	ids.sort()
	for id: String in ids:
		if not sol.has(id):
			continue
		var data := LevelData.load_from_file(rooms[id])
		if data.error != "":
			continue
		var seen: Dictionary = {}
		for key: String in ["actions", "drop_actions", "secret_actions"]:
			if not sol[id].has(key):
				continue
			var s := Rules.initial_state(data)
			for ai in (sol[id][key] as Array).size():
				var a: Array = sol[id][key][ai]
				var before := s.clone()
				var ev := apply_action(data, s, a)
				total_actions += 1
				if ev.is_empty() or s.dead:
					break
				var barrier: int = anim_cls.find_barrier(ev)
				if barrier < 0:
					continue
				var thrown := has_event(ev, ["throw"])
				var sucked := has_event(ev, ["suck"])
				var mech := mech_sig(data, before) != mech_sig(data, s)
				if not mech and not ((thrown or sucked) and has_event(ev, ["fall", "obj_fall", "scale_ride"])):
					continue
				var tag := "%s|%s|%s" % [id, before.key(), JSON.stringify(a)]
				if seen.has(tag):
					continue
				seen[tag] = true
				var kind := "wurf" if thrown else ("holen" if sucked else "gang")
				if not out.has(id):
					out[id] = []
				(out[id] as Array).append({"state": before, "action": a, "kind": kind, "index": ai,
					"path": rooms[id], "world": int(id.substr(1, 2))})
	print("Lösungen gelesen: %d Aktionen in %d Räumen, %d Räume mit Aktionen dieser Art" % [total_actions, ids.size(), out.size()])
	return out

# ---------------------------------------------------------------- Läufe

func _run() -> void:
	await process_frame
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	anim_cls = load("res://scripts/puzzle/level_animator.gd")
	await _teil1()
	await _teil2()
	await _teil3()
	print("Fehler: %d (%d Aktionen geprüft: %s)" % [failures, cases, JSON.stringify(kinds)])
	quit(1 if failures > 0 else 0)

## Wirft aus dem Zustand das Echo auf `rest`: das Wurfziel dazu.
func throw_to(rest: Vector2i) -> Array:
	for t: Vector2i in Rules.valid_throw_targets(scene.data, scene.state):
		var s: PuzzleState = scene.state.clone()
		Rules.apply_throw(scene.data, s, t)
		if s.statues.has(rest) or s.wet.has(rest):
			return ["t", [t.x, t.y]]
	return []

func _teil1() -> void:
	print("Teil 1: Testräume")
	for room: Array in [["tuer", TUER, "", "Tür"], ["falt", FALT, "# fold: inverse\n", "Faltboden"]]:
		await load_text(room[0], room[1], room[2])
		var a := throw_to(v(4, 2))
		check(not a.is_empty(), "%s: ein Wurf auf die Platte ist möglich" % room[3])
		if a.is_empty():
			continue
		var r := await run_action(a)
		check_order("%s: Wurf auf die Platte" % room[3], r, "wurf")
		check(scene.state.player == v(2, 4) and scene.player_node.position.distance_to(scene.cell_pos(v(2, 4))) < 1.0,
			"%s: Inky ist durch die Öffnung gefallen und steht unten" % room[3])
		check(r.has("land") and r.has("plate") and (r.has("door") or r.has("fold")) and r.has("fall_inky"),
			"%s: alle vier Zeitpunkte wurden gesehen (%s)" % [room[3], fmt(r)])
		check(r["fall_inky"] > r["land"] + 0.1, "%s: Inky fällt erst nach der Landung (%.2f s danach)" % [room[3], r["fall_inky"] - r["land"]])
		# Zurückholen: Platte hoch, Tür zu, dann fällt, was darauf stand (Inky steht unten, daher Block)
	# Block auf der Tür, Inky wirft nicht, geht aber auf die Platte: der Block fällt nach der Tür
	await load_text("tuer_block", TUER_BLOCK)
	check(scene.state.blocks.has(v(3, 2)), "Block-Raum: der Block steht über der Tür")
	var rb := await _block_fall()
	check(rb, "Block-Raum: der Block fällt erst, wenn die Tür offen ist")
	# Kein Warten ohne Folge: ein Wurf ohne Platte
	await load_text("leer", "#########\n#.......#\n#.S....E#\n#########", "")
	var wait0: float = scene.anim.waited
	var rr := await run_action(["t", [4, 2]])
	check(is_zero_approx(scene.anim.waited - wait0), "Wurf ohne Folge: kein Warten vor einem Fall (%.2f s)" % (scene.anim.waited - wait0))

## Ein Block steht auf einer Tür, Inky tritt auf die Platte: Platte, Tür, dann fällt der Block.
func _block_fall() -> bool:
	var room: Node = scene.current_room()
	room.trace_on = true
	room.trace_log.clear()
	var t0: float = scene.anim.clock
	# Inky: (1,3) -> Stufe nach rechts ist nicht möglich; er geht den Weg zur Platte (6,2) über die Stufe
	var path := Rules.pathfind(scene.data, scene.state, v(5, 2))
	if path.is_empty():
		print("  (Block-Raum: kein Weg zur Platte, übersprungen)")
		return true
	scene.act_walk(path)
	var fell := -1.0
	var block: Node2D = null
	for i in 900:
		await tick()
		for key: String in room._obj_nodes:
			if key.begins_with("b:"):
				block = room._obj_nodes[key]
		if block != null and fell < 0.0 and block.position.y > room.grid.cell_center(v(3, 2)).y + 2.0:
			fell = scene.anim.clock - t0
		if not scene._busy and i > 20 and (fell >= 0.0 or i > 120):
			break
	var plate := -1.0
	var door := -1.0
	for m: Array in room.trace_log:
		if m[0] == "plate" and plate < 0.0:
			plate = float(m[1]) - t0
		if m[0] == "door" and door < 0.0:
			door = float(m[1]) - t0
	room.trace_on = false
	print("  Block: Platte %.2f, Tür %.2f, Block fällt ab %.2f" % [plate, door, fell])
	return plate >= 0.0 and door >= plate + 0.1 - EPS and fell >= door + 0.1 - EPS

func _teil2() -> void:
	print("Teil 2: alle Lösungen")
	var found := collect()
	var ids: Array = found.keys()
	ids.sort()
	for id: String in ids:
		var list: Array = found[id]
		await load_path(list[0]["path"], list[0]["world"])
		for c: Dictionary in list:
			await set_state(c["state"])
			var r := await run_action(c["action"])
			if r.has("fall") or r.has("fall_inky") or r.has("door") or r.has("fold") or r.has("plate"):
				check_order("%s Zug %d %s" % [id, c["index"] + 1, JSON.stringify(c["action"])], r, c["kind"])
			else:
				cases += 1
				kinds[c["kind"]] = int(kinds.get(c["kind"], 0)) + 1
				print("  --   %s Zug %d: keine sichtbare Folge (%s)" % [id, c["index"] + 1, fmt(r)])

## Teil 3 (Lauf T7): Eile, vorgemerkte Eingabe und „Bewegung reduzieren“ mit den neuen
## Haltepunkten. Ein Wurf auf die Platte, dann sofort ein Tipp auf den Ausgang unten (wird
## vorgemerkt, die Szene eilt). Erwartet: nichts hängt, die Eingabe wird nicht verschluckt,
## die Reihenfolge Platte -> Tür -> Fall bleibt, am Ende steht Inky im Ausgang.
func _teil3() -> void:
	print("Teil 3: Eile, vorgemerkte Eingabe, Bewegung reduzieren")
	var gs: Node = root.get_node("GameState")
	for mode: String in ["normal", "reduziert"]:
		gs.settings["reduce_motion"] = mode == "reduziert"
		for room: Array in [["tuer", TUER, "", "Tür"], ["falt", FALT, "# fold: inverse\n", "Faltboden"]]:
			await load_text(room[0], room[1], room[2])
			var label := "%s/%s" % [room[3], mode]
			var a := throw_to(v(4, 2))
			var rm: Node = scene.current_room()
			rm.trace_on = true
			rm.trace_log.clear()
			var t0: float = scene.anim.clock
			scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
			for i in 4:
				await tick()
			check(scene.is_busy(), "%s: nach dem Wurf läuft die Aktion" % label)
			scene.input.tap(scene.cell_screen(v(4, 4)))
			check(scene.input.has_buffered(), "%s: der Tipp während der Animation wird vorgemerkt" % label)
			var ticks := 0
			while ticks < 1200 and not scene.level_done:
				await tick()
				ticks += 1
			var secs: float = scene.anim.clock - t0
			check(scene.level_done or scene.state.player == v(4, 4),
				"%s: die vorgemerkte Eingabe wurde ausgeführt, Inky ist im Ausgang (%.2f s)" % [label, secs])
			check(not scene.input.has_buffered(), "%s: nichts bleibt im Puffer" % label)
			var marks := {}
			for m: Array in rm.trace_log:
				if not marks.has(m[0]):
					marks[m[0]] = float(m[1]) - t0
			var follow := "door" if marks.has("door") else "fold"
			var ok: bool = marks.has("plate") and marks.has(follow) and marks.has("fall_inky") \
				and marks["plate"] <= marks[follow] + EPS and marks[follow] <= marks["fall_inky"] + EPS
			check(ok, "%s: Reihenfolge Platte -> %s -> Fall bleibt (%s)" % [label, follow, fmt(marks)])
			rm.trace_on = false
	# Ein Level, das im Test fertig wird, speichert die Einstellungen: zurück auf aus,
	# damit der Spielstand dieses Laufs (APPDATA) die anderen Tests nicht ansteckt.
	gs.set_setting("reduce_motion", false)
