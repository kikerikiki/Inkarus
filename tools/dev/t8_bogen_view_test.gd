extends SceneTree

## Lauf T8, B2/B3: Bögen weichen Tödlichem aus (nur die Zeichnung, Landung und Zeiten bleiben).
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/t8_bogen_view_test.gd
## Teil 1: ShotArc in kleinen Szenen (kein Ausweichen ohne Gefahr, Landestelle gleich,
##         Wand verbietet, Landezelle zählt nicht, Froschflug, schräge Beule, Rechenzeit).
## Teil 2: echte Räume an der echten Szene: die Position des echten ShotFx und Inkys jedes Bild
##         gegen die sichtbaren Pixel der Gefahr (arc_measure.gd, eigene Rechnung), Schere und
##         Presse nicht neu gestreift, Vorschau und Flug zeigen dieselbe Beule.
## Die ganze Abtastung aller Räume steht in t8_bogen_scan.gd.
## Exit-Code 0 = alles grün.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const FPS := 60.0

var SA: GDScript
var PA: GDScript
var AM: GDScript
var EA: GDScript
var MS: GDScript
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

## Gefahrenzellen, deren sichtbare Pixel die Bahn `pts` (Mittelpunkte, je Bild) mit der Gestalt `fig`
## berühren (Überlappung über 1 px), eigene Messung. kinds: 1 tödlich, 2 Falle.
func grazed(cx: RefCounted, fig: Callable, pts: Array, exempt: Array, ends_free: bool = true) -> Dictionary:
	var hz: Dictionary = {}
	var wall: Dictionary = {}
	var n := pts.size()
	for i in n:
		var u := float(i) / float(maxi(n - 1, 1))
		if ends_free and (u < 0.03 or u > 0.97):
			continue
		var d: Vector2 = (pts[mini(i + 1, n - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2)
		var m: Dictionary = fig.call(u, d)
		MS.at(cx, m, pts[i], exempt, hz, wall, false, AM.STEP)
	return hz

## Wandzellen, in die die Bahn ragt (Tiefe in px), eigene Messung.
func wall_depths(cx: RefCounted, fig: Callable, pts: Array) -> Dictionary:
	var hz: Dictionary = {}
	var wall: Dictionary = {}
	var n := pts.size()
	for i in n:
		var d: Vector2 = (pts[mini(i + 1, n - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2)
		MS.at(cx, fig.call(float(i) / float(maxi(n - 1, 1)), d), pts[i], [], hz, wall, true, AM.STEP)
	return wall

func curve_pts(curve: Callable, n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		out.append(curve.call(float(i) / float(n)))
	return out

func unit_tests() -> void:
	print("Teil 1: ShotArc")
	var cs := 72.0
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
	var dt := {"h": 40.0, "p": 2.0, "q": 2.0, "sx": 0.58}
	check(SA.throw_point(a, b, lift, dt, 0.0) == a and SA.throw_point(a, b, lift, dt, 1.0) == b,
		"schräge Beule: Start und Landestelle bleiben")
	check(absf(SA.throw_point(a, b, lift, dt, 0.5).x - SA.throw_point(a, b, lift, {}, 0.5).x - 0.58 * 40.0) < 0.01,
		"schräge Beule: seitlicher Anteil = sx * h an der Spitze")
	var d2 := {"h": 40.0, "p": 4.0, "q": 1.5}
	check(SA.lift_at(d2, 0.0) == 0.0 and SA.lift_at(d2, 1.0) == 0.0 and absf(SA.lift_at(d2, 4.0 / 5.5) - 40.0) < 0.01,
		"Beule: an den Enden null, Spitze bei p/(p+q) gleich h")
	var pts: Array = [Vector2(36, 36), Vector2(108, -36), Vector2(180, -36), Vector2(252, 36)]
	check(SA.frog_point(pts, 0.4, {}) == PA.flight_point(pts, 0.4), "Froschflug ohne Beule: gleich PA.flight_point")
	var fd := {"h": 20.0, "p": 1.0, "q": 1.0, "cut": 0.5}
	check(SA.frog_point(pts, 0.0, fd) == pts[0] and (SA.frog_point(pts, 0.5, fd) - PA.flight_point(pts, 0.5)).length() < 0.01,
		"verkürzter Froschflug: Beule endet genau in der Endzelle")

	# Szene: Radiergummi in der Luft zwischen Inky und Ziel, Platz darüber
	var open := data_of("##########\n#........#\n#........#\n#S.x...E.#\n##########")
	var s := state_of(open)
	var origin := Vector2.ZERO
	var cx = SA.context(open, s, origin)
	var ca = SA.center_of(origin, v(1, 3)) + Vector2(27, -6.7)
	var cb = SA.floor_of(origin, v(5, 3))
	var lift2: float = SA.throw_lift(ca, v(5, 3), v(1, 3))
	var res: Dictionary = SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	check(res["status"] == "ausgewichen", "Radiergummi unter dem Bogen: Bahn weicht aus (%s)" % res["status"])
	if res["status"] == "ausgewichen":
		var dd: Dictionary = res["dodge"]
		var old_pts := curve_pts(func(u: float) -> Vector2: return SA.throw_point(ca, cb, lift2, {}, u), 400)
		var new_pts := curve_pts(func(u: float) -> Vector2: return SA.throw_point(ca, cb, lift2, dd, u), 400)
		check(not grazed(cx, SA.shot_fig(), old_pts, [v(5, 3)]).is_empty(), "alte Bahn berührt den Radiergummi (Pixel)")
		check(grazed(cx, SA.shot_fig(), new_pts, [v(5, 3)]).is_empty(), "ausgewichene Bahn: kein sichtbares Pixel überlappt (400 Stellen)")
		check(float(dd["h"]) > 0.0, "es geht nach oben (h = %.0f)" % float(dd["h"]))
		check(SA.throw_point(ca, cb, lift2, dd, 1.0) == cb, "Landestelle unverändert")
	# Radiergummi im engen Gang (Decke ist Wand): geht nur, wenn die Wand höchstens WALL_TOL tiefer
	# berührt wird als die alte Bahn sie ohnehin berührte
	var tight := data_of("##########\n#########.\n#S.x...E.#\n##########")
	var cx2 = SA.context(tight, state_of(tight), origin)
	var ca2 = SA.center_of(origin, v(1, 2)) + Vector2(27, -6.7)
	var cb2 = SA.floor_of(origin, v(5, 2))
	var lift3: float = SA.throw_lift(ca2, v(5, 2), v(1, 2))
	var res2: Dictionary = SA.plan_shot(cx2, ca2, cb2, lift3, [v(5, 2)])
	if res2["status"] == "ausgewichen":
		var dd2: Dictionary = res2["dodge"]
		var w_old := wall_depths(cx2, SA.shot_fig(), curve_pts(func(u: float) -> Vector2: return SA.throw_point(ca2, cb2, lift3, {}, u), 200))
		var w_new := wall_depths(cx2, SA.shot_fig(), curve_pts(func(u: float) -> Vector2: return SA.throw_point(ca2, cb2, lift3, dd2, u), 200))
		var worst := 0.0
		var fresh_cell := false
		for c: Vector2i in w_new:
			if not w_old.has(c) and float(w_new[c]) > SA.WALL_NEW + 0.6:
				fresh_cell = true
			worst = maxf(worst, float(w_new[c]) - float(w_old.get(c, 0.0)))
		check(not fresh_cell and worst <= SA.WALL_TOL + 0.6, "Gang mit Decke: die Beule geht höchstens %.1f px tiefer in die Wand als die alte Bahn, keine neue Wandzelle" % worst)
	else:
		check(res2["status"] == "bleibt", "Gang mit Decke: Bahn bleibt (%s)" % str(res2["status"]))
	# ohne jeden Platz (Decke und Boden hautnah): bleibt
	var shut := data_of("##########\n#.#.####.#\n#S.x...E.#\n#.#.####.#\n##########")
	var cx2b = SA.context(shut, state_of(shut), origin)
	var res2b: Dictionary = SA.plan_shot(cx2b, ca2, cb2, lift3, [v(5, 2)])
	check(res2b["status"] != "ausgewichen" or not grazed(cx2b, SA.shot_fig(), curve_pts(func(u: float) -> Vector2: return SA.throw_point(ca2, cb2, lift3, res2b["dodge"], u), 200), [v(5, 2)]).has(v(3, 2)),
		"enger Gang: nie ein Ausweichen, das den Radiergummi trotzdem berührt (%s)" % str(res2b["status"]))
	# Landet das Echo in der tödlichen Zelle, zählt sie nicht
	var res3: Dictionary = SA.plan_shot(cx, ca, SA.center_of(origin, v(3, 3)), 40.0, [v(3, 3)])
	check(res3["status"] == "frei", "Landezelle ist tödlich: zählt nicht (%s)" % str(res3["status"]))
	SA.enabled = false
	var res4: Dictionary = SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	SA.enabled = true
	check(res4["status"] == "frei", "ShotArc.enabled = false: alte Bahn")
	# Froschflug (Kasten, so groß, dass er die Dornen sicher streift): erst messen, dann ausweichen
	var frog := data_of("##########\n#........#\n#........#\n#..S.x...#\n#..).....#\n##########")
	var cx3 = SA.context(frog, state_of(frog), origin)
	var fpts: Array = [SA.center_of(origin, v(3, 3))]
	for c: Vector2i in [v(4, 2), v(5, 2), v(6, 2), v(7, 3)]:
		fpts.append(SA.center_of(origin, c))
	var ex3: Array = [v(3, 3), v(7, 3)]
	var fig3: Callable = SA.box_fig(36.0, 40.0, 50.0)
	var old_f := curve_pts(func(u: float) -> Vector2: return SA.frog_point(fpts, u, {}), 400)
	var fr: Dictionary = SA.plan_frog(cx3, fig3, fpts, 1.0, ex3)
	check(not grazed(cx3, fig3, old_f, ex3).is_empty(), "Froschflug über Dornen: die alte Bahn streift die Dornen")
	check(fr["status"] == "ausgewichen", "Froschflug über Dornen: weicht aus (%s)" % str(fr["status"]))
	if fr["status"] == "ausgewichen":
		var fdd: Dictionary = fr["dodge"]
		var new_f := curve_pts(func(u: float) -> Vector2: return SA.frog_point(fpts, u, fdd), 400)
		check(grazed(cx3, fig3, new_f, ex3).is_empty(), "Froschflug: neue Bahn streift nichts")
		check(SA.frog_point(fpts, 1.0, fdd) == fpts[4] and SA.frog_point(fpts, 0.0, fdd) == fpts[0], "Froschflug: Start und Landung gleich")
	# Rechenzeit: gleicher Plan zweimal, der zweite mit warmen Masken
	SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	var t0 := Time.get_ticks_usec()
	for i in 20:
		SA.plan_shot(cx, ca, cb, lift2, [v(5, 3)])
	var per := float(Time.get_ticks_usec() - t0) / 20.0
	check(per < 6000.0, "Rechenzeit eines Plans (warm, Radiergummi): %.0f us je Plan (Fenster ohne Bildrate: Ziel 2 ms am PC)" % per)

# ---------------------------------------------------------------- Teil 2

func load_room(id: String) -> void:
	cls.next_level_path = "res://levels/rooms/%s.txt" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	await plans_ready()

## Lauf W1, D: Die Bögen werden im Voraus geplant (ArcPrefetch), nicht beim Wurf. Dieser Test prüft
## die fertigen Pläne: erst warten, bis alle da sind (w1_bogen_vorplan_test prüft den Wurf ohne Warten).
func plans_ready() -> void:
	for i in 1800:
		if not SA.enabled or scene.arcs.idle():
			return
		await process_frame

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			return

func walk(dirs: Array) -> void:
	for dr: int in dirs:
		scene.act_walk([["m", dr]])
		await settle()
		await plans_ready()

## Spielt eine Aktion und liefert alle Bilder lang die Orte der ShotFx (Phase 1), Inkys und die Beulen der Beine.
func play(action: Array) -> Dictionary:
	var before: PuzzleState = scene.state.clone()
	var shots: Dictionary = {}
	var inky: Array = []
	var legs: Array = []
	match str(action[0]):
		"t": scene.act_throw(Vector2i(int(action[1][0]), int(action[1][1])))
		"s": scene.act_suck(Vector2i(int(action[1][0]), int(action[1][1])))
		"m": scene.act_walk([["m", int(action[1])]])
	for i in 900:
		await process_frame
		for fx in scene.anim.shots():
			if not shots.has(fx):
				shots[fx] = {"pos": [], "a": Vector2.ZERO, "b": Vector2.ZERO, "lift": 0.0}
			for lg: Dictionary in fx._legs:
				if lg.has("dodge") and not legs.has(lg["dodge"]):
					legs.append(lg["dodge"])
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
	return {"before": before, "shots": shots.values(), "inky": inky, "legs": legs}

func ctx_of(r: Dictionary) -> RefCounted:
	return SA.context(scene.data, r["before"], SA.origin_of(scene.current_room()))

## Gefahrenzellen, die das sichtbare Geschoss berührt (Pixel), aus den Bildern des echten Flugs.
func shot_hits(r: Dictionary, shot: Dictionary) -> Dictionary:
	return grazed(ctx_of(r), SA.shot_fig(), shot["pos"], [shot["entry"]])

func legacy_same(shot: Dictionary) -> bool:
	var a: Vector2 = shot["a"]
	var b: Vector2 = shot["b"]
	var lift: float = shot["lift"]
	for p: Vector2 in shot["pos"]:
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

	await load_room("w01_01_01")
	var tgts: Array = Rules.valid_throw_targets(scene.data, scene.state)
	var r0: Dictionary = await play(["t", [tgts[0].x, tgts[0].y]])
	check(r0["shots"].size() >= 1 and (r0["shots"][0]["dodge"] as Dictionary).is_empty(), "Raum ohne Gefahr: keine Beule")
	check(legacy_same(r0["shots"][0]), "Raum ohne Gefahr: der Bogen liegt bildgenau auf der alten Bahn")

	# w03_09_02: Stacheln an der Decke, Schere links unten; die Lösung wirft als Erstes T4,3
	await load_room("w03_09_02")
	var r1: Dictionary = await play(["t", [4, 3]])
	var s1: Dictionary = r1["shots"][0]
	check(s1["status"] == "ausgewichen", "w03_09_02 T4,3: Bogen weicht aus (%s)" % s1["status"])
	var h1 := shot_hits(r1, s1)
	check(h1.is_empty(), "w03_09_02 T4,3: kein sichtbares Pixel des Geschosses überlappt Stacheln oder Schere (%s)" % str(h1.keys()))
	var sim: PuzzleState = r1["before"].clone()
	Rules.apply_throw(scene.data, sim, v(4, 3))
	check(sim.key() == scene.state.key(), "w03_09_02: Zustand nach dem Wurf wie die Regeln ihn rechnen")
	var last: Vector2 = (s1["pos"] as Array)[-1]
	check(last.distance_to(s1["b"]) < 22.0, "w03_09_02: der Bogen endet an der alten Landestelle (%.1f px, ein Bild)" % last.distance_to(s1["b"]))
	var old_pts := curve_pts(func(u: float) -> Vector2: return SA.throw_point(s1["a"], s1["b"], s1["lift"], {}, u), 400)
	var cx1 := ctx_of(r1)
	var old_h := grazed(cx1, SA.shot_fig(), old_pts, [s1["entry"]])
	var neu := false
	for c: Vector2i in h1:
		if cx1.kind[c] == 2 and not old_h.has(c):
			neu = true
	check(not neu, "w03_09_02: Schere und Presse werden von der neuen Bahn nicht neu gestreift")
	SA.enabled = false
	await load_room("w03_09_02")
	var r1b: Dictionary = await play(["t", [4, 3]])
	SA.enabled = true
	check(not shot_hits(r1b, r1b["shots"][0]).is_empty(), "w03_09_02 T4,3 vorher (alte Bahn): berührt die Stacheln")
	check(legacy_same(r1b["shots"][0]), "w03_09_02 vorher: alte Bahn")

	# w03_11_01: Wurf T3,2 von (2,1): jetzt unter der Beule durch
	await load_room("w03_11_01")
	await walk([1])
	var r2: Dictionary = await play(["t", [3, 2]])
	var s2: Dictionary = r2["shots"][0]
	check(s2["status"] == "ausgewichen", "w03_11_01 T3,2: Bogen weicht aus (%s)" % s2["status"])
	var h2 := shot_hits(r2, s2)
	check(h2.is_empty(), "w03_11_01 T3,2: kein sichtbares Pixel überlappt (%s)" % str(h2.keys()))

	# w03_13_03: Inkys Froschflug bleibt (Schere zwischen Decke und Flug), das Echo weicht aus
	await load_room("w03_13_03")
	var f0: int = SA.failed
	var r3: Dictionary = await play(["m", -1])
	check(SA.failed == f0 + 1, "w03_13_03: Inkys Froschflug kann nicht ausweichen und bleibt (bleibt %d -> %d)" % [f0, SA.failed])
	await load_room("w03_13_03")
	# Vorschau und Flug: dieselbe Beule für das Echo
	var data3: PuzzleLevelData = scene.data
	var prev: Dictionary = EA.throw_preview(data3, scene.state, v(1, 2))
	var flings: Array = prev.get("flings", [])
	check(not flings.is_empty(), "w03_13_03: der Wurf T1,2 läuft über einen Frosch")
	var board = scene.current_room().board
	board._leg_state_key = scene.state.key()
	var fl: Dictionary = flings[0]
	var pdodge: Dictionary = board._leg_dodge(fl, fl["path"], 1.0)
	for i in 600:
		if not pdodge.is_empty():
			break
		await process_frame
		pdodge = board._leg_dodge(fl, fl["path"], 1.0)
	var r4: Dictionary = await play(["t", [1, 2]])
	var fdodge: Dictionary = {}
	if not r4["legs"].is_empty():
		fdodge = r4["legs"][0]
	check(not pdodge.is_empty() and not fdodge.is_empty(), "w03_13_03: Vorschau und Flug weichen beide aus")
	check(pdodge.get("h", 0.0) == fdodge.get("h", 1.0) and pdodge.get("p", 0.0) == fdodge.get("p", 1.0)
		and pdodge.get("q", 0.0) == fdodge.get("q", 1.0) and pdodge.get("sx", 0.0) == fdodge.get("sx", 0.0),
		"w03_13_03: Vorschau und Flug haben dieselbe Beule (Richtung und Höhe: %s / %s)" % [pdodge, fdodge])

	# w03_05_03: Inkys Froschflug: das Sprite sitzt auf dem Frosch 23 px tiefer, die Stacheln neben der
	# Landung überlappen bis 24 px, an der Decke ist kein Platz: die Bahn bleibt, wie sie war
	await load_room("w03_05_03")
	var f1: int = SA.failed
	var r5: Dictionary = await play(["m", 1])
	check(SA.failed == f1 + 1, "w03_05_03: Inkys Froschflug kann nicht ausweichen und bleibt (bleibt %d -> %d)" % [f1, SA.failed])
	var way: Array = [scene.cell_pos(v(3, 2)), scene.cell_pos(v(4, 1)), scene.cell_pos(v(5, 1)), scene.cell_pos(v(6, 2))]
	var off := 0.0
	for p: Vector2 in r5["inky"]:
		if p.y < way[0].y - 2.0:
			var best := INF
			for i in 400:
				best = minf(best, (PA.flight_point(way, float(i) / 399.0) - p).length())
			off = maxf(off, best)
	check(off < 0.6, "w03_05_03: Inkys Bahn liegt bildgenau auf der alten (größte Abweichung %.2f px)" % off)
	check(scene.state.player.x >= 6, "w03_05_03: Landung wie die Regel (%s)" % scene.state.player)

func _run() -> void:
	await process_frame
	# Erst die Szene laden: Die Autoloads (GameState, SoundBank) müssen stehen, bevor ArcMask und
	# ShotArc (Skins, ObjectArt) übersetzt werden.
	SA = load("res://scripts/puzzle/shot_arc.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	AM = load("res://scripts/puzzle/arc_mask.gd")
	MS = load("res://../tools/dev/arc_measure.gd")
	EA = load("res://scripts/puzzle/ember_art.gd")
	unit_tests()
	await room_tests()
	print("== t8_bogen_view_test: %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
