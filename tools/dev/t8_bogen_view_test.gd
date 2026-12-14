extends SceneTree

## Lauf T8, B2/B3: Bögen weichen Tödlichem aus (nur die Zeichnung, Landung und Zeiten bleiben).
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/t8_bogen_view_test.gd
## Teil 1: ShotArc in kleinen Szenen (kein Ausweichen ohne Gefahr, Landestelle gleich,
##         Wand verbietet, Landezelle zählt nicht, Froschflug).
## Teil 2: echte Räume an der echten Szene: die Position des echten ShotFx und
##         Inkys jedes Bild gegen die tödlichen Zellen des Raums. Tote Winkel:
##         w03_11_01 (Wand über den Stacheln) bleibt, wie sie war, bildgenau.
## Die ganze Abtastung aller Räume steht in t8_bogen_scan.gd.
## Exit-Code 0 = alles grün.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const FPS := 60.0

var SA: GDScript
var PA: GDScript
var failures := 0
var scene: Node
var cls: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

# ---------------------------------------------------------------- Teil 1

func state_of(data: PuzzleLevelData) -> PuzzleState:
	return Rules.initial_state(data)

func data_of(text: String) -> PuzzleLevelData:
	var path := "res://../build/t8_bogen_rooms/unit.txt"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/t8_bogen_rooms/"))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: unit\n# par: 0\n# ink: 2\n%s\n" % text)
	f.close()
	return LevelData.load_from_file(path)

func unit_tests() -> void:
	print("Teil 1: ShotArc")
	var cs := 72.0
	# 1. Ohne Beule ist es genau die alte Rechnung
	var a := Vector2(100, 200)
	var b := Vector2(380, 230)
	var lift := cs * 0.6
	var same := true
	for i in 21:
		var t := float(i) / 20.0
		var mid := (a + b) * 0.5 + Vector2(0, -lift)
		var old: Vector2 = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		var oldd: Vector2 = 2.0 * (1.0 - t) * (mid - a) + 2.0 * t * (b - mid)
		if SA.throw_point(a, b, lift, {}, t) != old or SA.throw_tangent(a, b, lift, {}, t) != oldd:
			same = false
	check(same, "ohne Beule: Bogen und Tangente bitgleich wie vor T8")
	var d := {"h": 40.0, "p": 1.0, "q": 1.0}
	check(SA.throw_point(a, b, lift, d, 0.0) == a and SA.throw_point(a, b, lift, d, 1.0) == b,
		"mit Beule: Start und Landestelle bleiben")
	var d2 := {"h": 40.0, "p": 4.0, "q": 1.5}
	check(SA.lift_at(d2, 0.0) == 0.0 and SA.lift_at(d2, 1.0) == 0.0 and absf(SA.lift_at(d2, 4.0 / 5.5) - 40.0) < 0.01,
		"Beule: an den Enden null, Spitze bei p/(p+q) gleich h")
	var pts: Array = [Vector2(36, 36), Vector2(108, -36), Vector2(180, -36), Vector2(252, 36)]
	check(SA.frog_point(pts, 0.4, {}) == PA.flight_point(pts, 0.4), "Froschflug ohne Beule: gleich PA.flight_point")
	var fd := {"h": 20.0, "p": 1.0, "q": 1.0, "cut": 0.5}
	check(SA.frog_point(pts, 0.0, fd) == pts[0] and (SA.frog_point(pts, 0.5, fd) - PA.flight_point(pts, 0.5)).length() < 0.01,
		"verkürzter Froschflug: Beule endet genau in der Endzelle")

	# 2. Szene: Radiergummi in der Luft zwischen Inky und Ziel, Platz darüber
	var open := data_of("##########\n#........#\n#........#\n#S.x...E.#\n##########")
	var s := state_of(open)
	var origin := Vector2.ZERO
	var cx = SA.context(open, s, origin, false)
	var ca = SA.center_of(origin, v(1, 3)) + Vector2(27, -6.7)
	var cb = SA.floor_of(origin, v(5, 3))
	var lift2: float = SA.throw_lift(ca, v(5, 3), v(1, 3))
	var res: Dictionary = SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	check(res["status"] == "ausgewichen", "Radiergummi unter dem Bogen: Bahn weicht aus (%s)" % res["status"])
	if res["status"] == "ausgewichen":
		var dd: Dictionary = res["dodge"]
		var fine = SA.scan(cx, SA.shot_shape(), func(u: float) -> Vector2: return SA.throw_point(ca, cb, lift2, dd, u), 400, 0.0, [v(5, 3)])
		check((fine["danger"] as Dictionary).is_empty(), "ausgewichene Bahn berührt fein (400 Stellen) nichts Tödliches")
		check(float(dd["h"]) > 0.0, "es geht nach oben (h = %.0f)" % float(dd["h"]))
		check(SA.throw_point(ca, cb, lift2, dd, 1.0) == cb, "Landestelle unverändert")
	# 3. Dasselbe mit Wand über dem Radiergummi: oben geht nicht, unten (Boden darunter?) auch nicht -> bleibt
	var tight := data_of("##########\n#########.\n#S.x...E.#\n##########")
	var cx2 = SA.context(tight, state_of(tight), origin, false)
	var ca2 = SA.center_of(origin, v(1, 2)) + Vector2(27, -6.7)
	var cb2 = SA.floor_of(origin, v(5, 2))
	var res2: Dictionary = SA.plan_shot(cx2, ca2, cb2, SA.throw_lift(ca2, v(5, 2), v(1, 2)), [v(5, 2)])
	check(res2["status"] == "bleibt" and bool(res2.get("wand", false)),
		"Radiergummi im Gang ohne Platz: Bahn bleibt (Wand, nie durch die Wand: %s)" % str(res2["status"]))
	# 4. Landet das Echo IN der tödlichen Zelle, zählt sie nicht
	var res3: Dictionary = SA.plan_shot(cx, ca, SA.center_of(origin, v(3, 3)), 40.0, [v(3, 3)])
	check(res3["status"] == "frei", "Landezelle ist tödlich: zählt nicht (%s)" % str(res3["status"]))
	# 5. Aus: alte Bahn
	SA.enabled = false
	var res4: Dictionary = SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	SA.enabled = true
	check(res4["status"] == "frei", "ShotArc.enabled = false: alte Bahn")
	# 6. Froschflug in einem offenen Raum: Dornen neben der Startzelle
	var frog := data_of("##########\n#........#\n#........#\n#..S.^...#\n#..).....#\n##########")
	var fs := state_of(frog)
	var cx3 = SA.context(frog, fs, origin, true)
	var fpts: Array = [SA.center_of(origin, v(3, 3))]
	var fpath: Array = [v(4, 2), v(5, 2), v(6, 3)]
	for c: Vector2i in fpath:
		fpts.append(SA.center_of(origin, c))
	var fig: Dictionary = SA.shape(21.0, 28.0, 28.0, 2.0)
	var old3 = SA.scan(cx3, fig, func(u: float) -> Vector2: return SA.frog_point(fpts, u, {}), 400, 0.0, [v(3, 3), v(6, 3)])
	var fr: Dictionary = SA.plan_frog(cx3, fig, fpts, 1.0, [v(3, 3), v(6, 3)])
	check(not (old3["danger"] as Dictionary).is_empty(), "Froschflug über Dornen: die alte Bahn streift die Dornen")
	check(fr["status"] == "ausgewichen", "Froschflug über Dornen: weicht aus (%s)" % str(fr["status"]))
	if fr["status"] == "ausgewichen":
		var fdd: Dictionary = fr["dodge"]
		var nw = SA.scan(cx3, fig, func(u: float) -> Vector2: return SA.frog_point(fpts, u, fdd), 400, 0.0, [v(3, 3), v(6, 3)])
		check((nw["danger"] as Dictionary).is_empty(), "Froschflug: neue Bahn streift nichts")
		check(SA.frog_point(fpts, 1.0, fdd) == fpts[3] and SA.frog_point(fpts, 0.0, fdd) == fpts[0], "Froschflug: Start und Landung gleich")
		var fine := true
		for i in 21:
			var t := float(i) / 20.0
			var p: Vector2 = SA.frog_point(fpts, t, fdd)
			# nie in eine feste Zelle: Wände sind Rand und Außenwand
			var cell := Vector2i(floori(p.x / cs), floori(p.y / cs))
			if frog.at(cell) == "#":
				fine = false
				print("     Mittelpunkt in Wand bei t=%.2f: %s Zelle %s" % [t, p, cell])
		check(fine, "Froschflug: Mittelpunkt nie in einer Wand")

# ---------------------------------------------------------------- Teil 2

func load_room(id: String) -> void:
	cls.next_level_path = "res://levels/rooms/%s.txt" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			return

func walk(dirs: Array) -> void:
	for d: int in dirs:
		scene.act_walk([["m", d]])
		await settle()

## Spielt eine Aktion und liefert alle Bilder lang die Orte der ShotFx (Phase 1) und Inkys.
func play(action: Array) -> Dictionary:
	var before: PuzzleState = scene.state.clone()
	var shots: Dictionary = {}
	var inky: Array = []
	match str(action[0]):
		"t": scene.act_throw(Vector2i(int(action[1][0]), int(action[1][1])))
		"s": scene.act_suck(Vector2i(int(action[1][0]), int(action[1][1])))
		"m": scene.act_walk([["m", int(action[1])]])
	for i in 900:
		await process_frame
		for fx in scene.anim.shots():
			if not shots.has(fx):
				shots[fx] = {"pos": [], "a": Vector2.ZERO, "b": Vector2.ZERO, "lift": 0.0}
			if fx.phase == 1:
				shots[fx]["pos"].append(fx.position)
				shots[fx]["a"] = fx._a
				shots[fx]["b"] = fx._b
				shots[fx]["lift"] = fx._lift
				shots[fx]["status"] = fx.plan_status
				shots[fx]["dodge"] = fx.dodge
				shots[fx]["entry"] = fx.entry
		inky.append(scene.player_node.position)
		if not scene._busy and not scene.anim.visuals_busy():
			break
	return {"before": before, "shots": shots.values(), "inky": inky}

## Kleinster Abstand zwischen dem sichtbaren Geschoss (Kreis) und der Gefahr (Kunstfläche),
## entlang der Bilderfolge (feiner unterteilt). Ohne Berührung > 0.
func min_gap(r: Dictionary, shot: Dictionary, exempt: Array) -> float:
	var room: Node = scene.current_room()
	var origin: Vector2 = SA.origin_of(room)
	var data: PuzzleLevelData = scene.data
	var cs := PuzzleGrid.CELL_SIZE
	var rho: float = SA.shot_shape()["rho"]
	var best := INF
	var pos: Array = shot["pos"]
	for c_y in data.rows:
		for c_x in data.cols:
			var c := v(c_x, c_y)
			if exempt.has(c) or not SA.is_danger(data, r["before"], c, false):
				continue
			var art: Rect2 = SA.art_rect(data, r["before"], c)
			var rect := Rect2(origin + Vector2(c) * cs + art.position, art.size)
			for i in pos.size() - 1:
				for k in 9:
					var p: Vector2 = (pos[i] as Vector2).lerp(pos[i + 1], float(k) / 9.0)
					best = minf(best, SA.rect_gap(Rect2(p, Vector2.ZERO), rect) - rho)
	return best

func legacy_same(shot: Dictionary) -> bool:
	var a: Vector2 = shot["a"]
	var b: Vector2 = shot["b"]
	var lift: float = shot["lift"]
	var pos: Array = shot["pos"]
	# die Bilder liegen bei t = (Bild+1)*delta/dur; wir prüfen: jede Position liegt auf dem alten Bogen
	for p: Vector2 in pos:
		var best := INF
		for i in 400:
			var t := float(i) / 399.0
			var mid := (a + b) * 0.5 + Vector2(0, -lift)
			var q: Vector2 = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			best = minf(best, q.distance_to(p))
		if best > 0.6:
			return false
	return true

func room_tests() -> void:
	print("Teil 2: echte Räume")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/t8/w/test-progress.save"
	gs.progress = {}
	gs.notes = {}

	# Kontrolle: Raum ohne Gefahr am Bogen: bildgenau der alte Bogen
	await load_room("w01_01_01")
	var tgts: Array = Rules.valid_throw_targets(scene.data, scene.state)
	var r0: Dictionary = await play(["t", [tgts[0].x, tgts[0].y]])
	check(r0["shots"].size() >= 1 and (r0["shots"][0]["dodge"] as Dictionary).is_empty(), "Raum ohne Gefahr: keine Beule")
	check(legacy_same(r0["shots"][0]), "Raum ohne Gefahr: der Bogen liegt bildgenau auf der alten Bahn")

	# w03_09_02: Stacheln an der Decke, die Lösung wirft als Erstes T4,3
	await load_room("w03_09_02")
	var r1: Dictionary = await play(["t", [4, 3]])
	var s1: Dictionary = r1["shots"][0]
	check(s1["status"] == "ausgewichen", "w03_09_02 T4,3: Bogen weicht aus (%s)" % s1["status"])
	var g1 := min_gap(r1, s1, [s1["entry"]])
	check(g1 > 0.0, "w03_09_02 T4,3: das sichtbare Geschoss bleibt %.1f px von den Stacheln weg" % g1)
	var sim: PuzzleState = r1["before"].clone()
	Rules.apply_throw(scene.data, sim, v(4, 3))
	check(sim.key() == scene.state.key(), "w03_09_02: Zustand nach dem Wurf wie die Regeln ihn rechnen")
	var last: Vector2 = (s1["pos"] as Array)[-1]
	check(last.distance_to(s1["b"]) < 22.0, "w03_09_02: der Bogen endet an der alten Landestelle (%.1f px, ein Bild)" % last.distance_to(s1["b"]))
	# vorher: derselbe Wurf mit abgeschalteter Beule berührt
	SA.enabled = false
	await load_room("w03_09_02")
	var r1b: Dictionary = await play(["t", [4, 3]])
	SA.enabled = true
	var g1b := min_gap(r1b, r1b["shots"][0], [r1b["shots"][0]["entry"]])
	check(g1b < 0.0, "w03_09_02 T4,3 vorher (alte Bahn): berührt die Stacheln (%.1f px)" % g1b)
	check(legacy_same(r1b["shots"][0]), "w03_09_02 vorher: alte Bahn")

	# w03_11_01: Wand über den Stacheln, die Bahn bleibt, wie sie war
	await load_room("w03_11_01")
	await walk([1])
	var r2: Dictionary = await play(["t", [3, 2]])
	var s2: Dictionary = r2["shots"][0]
	check(s2["status"] == "bleibt" and (s2["dodge"] as Dictionary).is_empty(), "w03_11_01 T3,2: kein Platz, Bahn bleibt (%s)" % s2["status"])
	check(legacy_same(s2), "w03_11_01: die Bahn ist bildgenau die alte")

	# w01_06_02: Radiergummi, T3,2 von (4,3) (Lösung)
	await load_room("w01_06_02")
	await walk([1, 1, 1])
	var r3: Dictionary = await play(["t", [3, 2]])
	var s3: Dictionary = r3["shots"][0]
	check(s3["status"] == "ausgewichen", "w01_06_02 T3,2: Bogen weicht aus (%s)" % s3["status"])
	var g3 := min_gap(r3, s3, [s3["entry"]])
	check(g3 > 0.0, "w01_06_02 T3,2: %.1f px Abstand zum Radiergummi" % g3)

	# Inkys Froschflug: w03_05_03, die Lösung geht als Erstes nach rechts auf den Frosch. Die Dornen
	# stehen neben der Landezelle, über dem Flug ist die Decke, rechts Wand: kein sauberer Bogen
	# möglich. Die Bahn bleibt, wie sie war (alte Bahn: PaperArt.flight_point), und wird gezählt.
	await load_room("w03_05_03")
	var failed_n: int = SA.failed
	var dodged_n: int = SA.dodged
	var r4: Dictionary = await play(["m", 1])
	check(SA.failed == failed_n + 1 and SA.dodged == dodged_n,
		"w03_05_03: Inkys Froschflug kann nicht ausweichen und bleibt (bleibt %d -> %d)" % [failed_n, SA.failed])
	var way: Array = [scene.cell_pos(v(3, 2)), scene.cell_pos(v(4, 1)), scene.cell_pos(v(5, 1)), scene.cell_pos(v(6, 2))]
	var ip: Array = r4["inky"]
	var off := 0.0
	for p: Vector2 in ip:
		if p.y < way[0].y - 2.0:   # nur im Flug
			var best := INF
			for i in 400:
				best = minf(best, (PA.flight_point(way, float(i) / 399.0) - p).length())
			off = maxf(off, best)
	check(off < 0.6, "w03_05_03: Inkys Bahn liegt bildgenau auf der alten (größte Abweichung %.2f px)" % off)
	check(scene.state.player.x >= 6, "w03_05_03: Landung wie die Regel (%s)" % scene.state.player)

func _run() -> void:
	await process_frame
	SA = load("res://scripts/puzzle/shot_arc.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	unit_tests()
	await room_tests()
	print("== t8_bogen_view_test: %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
