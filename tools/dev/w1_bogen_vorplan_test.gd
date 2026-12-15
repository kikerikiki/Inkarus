extends SceneTree

## Lauf W1, Strang D: Die Ausweichbögen werden vorgeplant (ArcPrefetch, ArcPlans), nicht beim Wurf.
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/w1_bogen_vorplan_test.gd
## Teil 1: PlanJob in kleinen Zeitscheiben gibt dasselbe wie `plan` am Stück (bitgleich), auch die
##         Maskenbauten in Schritten (ArcMask.MaskJob) gleich dem Bau am Stück.
## Teil 2: echte Räume: nach dem Betreten sind Pläne in Arbeit, ein sofortiger Wurf fliegt den alten
##         Bogen (nie warten), danach liegen alle Pläne bereit und gleichen einer Nachrechnung am
##         Stück, jeder mögliche Wurf findet seinen Plan (Zahlen im Voraus richtig vorhergesagt),
##         das Budget je Bild hält, Vorschau und Flug zeigen dieselbe Bahn, Rückgängig, Neustart und
##         Raumwechsel leeren den Speicher.
## Exit-Code 0 = alles grün.

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
## Budget je Bild (ArcPlans.BUDGET_US = 2000) plus ein Schritt Überhang; im Fenster ohne Bildrate etwas Luft.
const TICK_LIMIT_US := 3500

var SA: GDScript
var AP: GDScript
var AM: GDScript
var EA: GDScript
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

func data_of(text: String) -> PuzzleLevelData:
	var path := "res://../build/t8_bogen_rooms/w1_unit.txt"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/t8_bogen_rooms/"))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: unit\n# par: 0\n# ink: 2\n%s\n" % text)
	f.close()
	return LevelData.load_from_file(path)

func same(a: Dictionary, b: Dictionary) -> bool:
	return var_to_str(a.get("status", "")) == var_to_str(b.get("status", "")) \
		and var_to_str(a.get("dodge", {})) == var_to_str(b.get("dodge", {})) \
		and str(a.get("cells", [])) == str(b.get("cells", [])) and a.get("wand", false) == b.get("wand", false)

# ---------------------------------------------------------------- Teil 1

func unit_tests() -> void:
	print("Teil 1: Zeitscheiben gleich am Stück")
	var origin := Vector2.ZERO
	var open := data_of("##########\n#........#\n#........#\n#S.x...E.#\n##########")
	var s := Rules.initial_state(open)
	var cx = SA.context(open, s, origin)
	var ca = SA.center_of(origin, v(1, 3)) + Vector2(27, -6.7)
	var cb = SA.floor_of(origin, v(5, 3))
	var lift: float = SA.throw_lift(ca, v(5, 3), v(1, 3))
	var direct: Dictionary = SA.plan_shot(cx, ca, cb, lift, [v(5, 3)])
	var job = AP.shot_make(ca, cb, lift, [v(5, 3)]).call(cx)
	var rounds := 0
	while not job.run(250, true):
		rounds += 1
	check(same(direct, job.result) and str(direct["status"]) == "ausgewichen",
		"Wurf mit Radiergummi: in 250-us-Scheiben (%d Runden, %d Schritte) dasselbe wie am Stück (%s)" % [rounds, job.steps, direct["status"]])
	check(job.worst_step_us < 2000, "längster Schritt %d us (unter 2 ms)" % job.worst_step_us)
	# Ohne jeden Platz: schräge Beulen (der teure Fall) in Schritten
	var shut := data_of("##########\n#.#.####.#\n#S.x...E.#\n#.#.####.#\n##########")
	var cxs = SA.context(shut, Rules.initial_state(shut), origin)
	var a2 = SA.center_of(origin, v(1, 2)) + Vector2(27, -6.7)
	var b2 = SA.floor_of(origin, v(5, 2))
	var l2: float = SA.throw_lift(a2, v(5, 2), v(1, 2))
	var d2: Dictionary = SA.plan_shot(cxs, a2, b2, l2, [v(5, 2)])
	var j2 = AP.shot_make(a2, b2, l2, [v(5, 2)]).call(cxs)
	while not j2.run(100, true):
		pass
	check(same(d2, j2.result), "enger Gang (alle Suchstufen): dieselbe Antwort in 100-us-Scheiben (%s, %d Schritte)" % [d2["status"], j2.steps])
	# Froschflug mit Kasten
	var frog := data_of("##########\n#........#\n#........#\n#..S.x...#\n#..).....#\n##########")
	var cxf = SA.context(frog, Rules.initial_state(frog), origin)
	var fpts: Array = [SA.center_of(origin, v(3, 3))]
	for c: Vector2i in [v(4, 2), v(5, 2), v(6, 2), v(7, 3)]:
		fpts.append(SA.center_of(origin, c))
	var ex3: Array = [v(3, 3), v(7, 3)]
	var df: Dictionary = SA.plan_frog(cxf, SA.box_fig(36.0, 40.0, 50.0), fpts, 1.0, ex3)
	var jf = AP.frog_make(func() -> Callable: return SA.box_fig(36.0, 40.0, 50.0), fpts, 1.0, ex3, false).call(cxf)
	while not jf.run(150, true):
		pass
	check(same(df, jf.result) and str(df["status"]) == "ausgewichen",
		"Froschflug: in Zeitscheiben dasselbe wie am Stück (%s, cut %s)" % [df["status"], str((jf.result.get("dodge", {}) as Dictionary).get("cut"))])
	# Szene in Zeilen und Masken in Schritten
	var cj = SA.CtxJob.new(frog, Rules.initial_state(frog), Vector2(5, 7))
	var n := 0
	while not cj.run(50, true):
		n += 1
	var cx2 = SA.context(frog, Rules.initial_state(frog), Vector2(5, 7))
	check(cj.cx == cx2 or (str(cj.cx.danger.keys()) == str(cx2.danger.keys()) and str(cj.cx.solid.keys()) == str(cx2.solid.keys())),
		"Szene in Schritten gleich der am Stück")
	var jm = AM.strip_job(["schere", "presse_ruhe"], 0.0)
	var steps := 0
	while jm != null and not jm.done:
		jm.step()
		steps += 1
	var blocking: Dictionary = AM.strip_in_cell(["schere", "presse_ruhe"], 0.0)
	check(steps > 4 and str(jm.m["top"]) == str(blocking["top"]) and str(jm.m["bot"]) == str(blocking["bot"]),
		"Maske der Presse: %d Schritte statt eines Blocks, gleiche Spalten" % steps)

# ---------------------------------------------------------------- Teil 2

func load_room(id: String) -> void:
	cls.next_level_path = "res://levels/rooms/%s.txt" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func plans_ready(limit: int = 3000) -> int:
	for i in limit:
		if scene.arcs.idle():
			return i
		await process_frame
	return limit

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			return

## Spielt einen Wurf und liefert den ersten Flug im Bogen (Phase 1) mit Status und Beule.
func throw(cell: Vector2i) -> Dictionary:
	scene.act_throw(cell)
	var res: Dictionary = {}
	for i in 600:
		await process_frame
		for fx in scene.anim.shots():
			if res.is_empty() and fx.phase >= 1:
				res = {"status": fx.plan_status, "dodge": fx.dodge, "a": fx._a, "b": fx._b, "lift": fx._lift,
					"legs": fx._legs.duplicate(true), "entry": fx.entry}
		if not res.is_empty() and not scene._busy and not scene.anim.visuals_busy():
			break
	return res

func room_tests() -> void:
	print("Teil 2: echte Räume")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://w1_bogen_vorplan_test.save"
	gs.progress = {}
	gs.notes = {}
	AP.keep_inputs = true

	# w03_09_02: Stacheln an der Decke, Schere links unten; der Wurf T4,3 weicht aus.
	AP.clear()
	AP.reset_stats()
	await load_room("w03_09_02")
	check(not scene.arcs.idle() and AP.pending() > 0 or scene.arcs.requested == 0,
		"nach dem Betreten sind Pläne in Arbeit (%d offen)" % AP.pending())
	# sofort werfen: nie warten, alter Bogen
	var plans0: int = SA.plans
	var r0: Dictionary = await throw(v(4, 3))
	check(str(r0["status"]) == "offen" and (r0["dodge"] as Dictionary).is_empty(),
		"sofort geworfen: Plan noch nicht fertig, der Flug nimmt den alten Bogen (Status %s)" % r0["status"])
	var b0: Dictionary = AP.stats.get("wurf", {})
	check(int(b0.get("late", 0)) + int(b0.get("unknown", 0)) >= 1, "gezählt als noch offen (%s)" % str(b0))
	scene.undo()
	await settle()
	var frames: int = await plans_ready()
	check(scene.arcs.idle(), "Pläne fertig nach %d Bildern (%.1f s bei 60 Bildern), %d Pläne im Speicher" % [frames, frames / 60.0, AP.entries()])
	check(AP.tick_worst_us <= TICK_LIMIT_US, "Rechenzeit je Bild höchstens %d us (Budget %d; längster Schritt %d us, Arbeit %s, größter Ladeteil eines Bildes %d us, je Teil %s)" % [AP.tick_worst_us, AP.BUDGET_US, AP.step_worst_us, str(AP.work_worst_us), AM.load_worst_us, str(AM.load_by_phase)])
	# jeder fertige Plan = Nachrechnung am Stück
	var bad := 0
	var total := 0
	for e in AP.all_entries():
		if not e.ready:
			bad += 1
			continue
		total += 1
		var cx = SA.context(e.data, e.state, e.origin)
		var job: RefCounted = e.make.call(cx)
		var direct: Dictionary = {"status": "frei"}
		if job != null:
			job.run(-1)
			direct = job.result
		if not same(direct, e.result):
			bad += 1
	check(bad == 0 and total > 0, "%d Pläne aus dem Speicher == Plan am Stück (%d abweichend)" % [total, bad])
	# nun der Wurf mit fertigem Plan
	AP.reset_stats()
	var r1: Dictionary = await throw(v(4, 3))
	check(str(r1["status"]) == "ausgewichen" and not (r1["dodge"] as Dictionary).is_empty(),
		"nach der Vorplanung: derselbe Wurf weicht aus (%s)" % r1["status"])
	check(true, "Wurf-Zahlen: a %s, b %s, Hub %.2f" % [r1["a"], r1["b"], r1["lift"]])
	var st1: Dictionary = AP.stats.get("wurf", {})
	check(int(st1.get("hit", 0)) >= 1 and int(st1.get("unknown", 0)) == 0 and int(st1.get("late", 0)) == 0,
		"Nachschlagen: Treffer, nichts unbekannt, nichts offen (%s)" % str(st1))

	# alle möglichen Würfe: jeder findet seinen Plan
	scene.undo()
	await settle()
	await plans_ready()
	AP.reset_stats()
	var targets: Array = Rules.valid_throw_targets(scene.data, scene.state)
	var offen := 0
	var checked := 0
	for t: Vector2i in targets:
		var rr: Dictionary = await throw(t)
		checked += 1
		if str(rr.get("status", "offen")) == "offen":
			offen += 1
		scene.undo()
		await settle()
		await plans_ready()
	var ws: Dictionary = AP.stats.get("wurf", {})
	check(offen == 0 and int(ws.get("unknown", 0)) == 0 and int(ws.get("late", 0)) == 0,
		"alle %d möglichen Würfe finden ihren Plan (offen %d, unbekannt %d, in Arbeit %d)" % [checked, offen, int(ws.get("unknown", 0)), int(ws.get("late", 0))])

	# Rückflug: werfen, warten, zurückholen (ein Ziel suchen, von dem das Echo sich zurückholen lässt)
	var tg := Vector2i(-1, -1)
	var echo_cell := Vector2i(-1, -1)
	for t: Vector2i in targets:
		var probe: PuzzleState = scene.state.clone()
		if Rules.apply_throw(scene.data, probe, t).is_empty():
			continue
		for c: Vector2i in probe.statues:
			if Rules.can_suck(scene.data, probe, c):
				tg = t
				echo_cell = c
				break
		if tg.x >= 0:
			break
	check(tg.x >= 0, "ein Wurf mit anschließendem Zurückholen ist möglich (%s -> %s)" % [tg, echo_cell])
	await throw(tg)
	await settle()
	await plans_ready()
	AP.reset_stats()
	scene.act_suck(echo_cell)
	await settle()
	var rs: Dictionary = AP.stats.get("rueck", {})
	check(int(rs.get("lookups", 0)) >= 1 and int(rs.get("unknown", 0)) == 0 and int(rs.get("late", 0)) == 0,
		"Rückflug findet seinen Plan (%s)" % str(rs))

	# Rückgängig: nur Pläne der letzten Zustände bleiben
	scene.undo()
	scene.undo()
	await settle()
	await plans_ready()
	var groups: Dictionary = {}
	for e in AP.all_entries():
		groups[e.group] = true
	check(groups.size() <= AP.KEEP_GROUPS, "nach Rückgängig höchstens %d Zustände im Speicher (%d)" % [AP.KEEP_GROUPS, groups.size()])
	var cur_group: String = AP.group_of(scene.data, scene.state)
	check(groups.has(cur_group) or AP.entries() == 0, "der jetzige Zustand hat seine Pläne")

	# Neustart des Raums: alles weg und neu
	scene.act_walk([["m", 1]])
	await settle()
	scene.restart_level()
	await process_frame
	var old_groups: Dictionary = {}
	for e in AP.all_entries():
		old_groups[e.group] = true
	await plans_ready()
	var cur2: String = AP.group_of(scene.data, scene.state)
	var stale := 0
	for e in AP.all_entries():
		if e.group != cur2:
			stale += 1
	check(stale == 0, "nach dem Neustart nur Pläne des Anfangszustands (veraltet: %d)" % stale)

	# Raumwechsel: neuer Raum, Speicher leer, neue Pläne
	await load_room("w03_11_01")
	var from_old := 0
	var cur3: String = AP.group_of(scene.data, scene.state)
	for e in AP.all_entries():
		if e.group != cur3:
			from_old += 1
	check(from_old == 0, "neuer Raum: keine Pläne aus dem alten (%d)" % from_old)
	await plans_ready()

	# Vorschau und Flug: w03_13_03, Wurf T1,2 über einen Frosch
	await load_room("w03_13_03")
	await plans_ready()
	var board = scene.current_room().board
	var prev: Dictionary = EA.throw_preview(scene.data, scene.state, v(1, 2))
	var flings: Array = prev.get("flings", [])
	check(not flings.is_empty(), "w03_13_03: der Wurf T1,2 läuft über einen Frosch")
	var fl: Dictionary = flings[0]
	board._leg_state_key = scene.state.key()
	# frischer Zustand: die Vorschau zeigt zuerst den alten Bogen (Plan noch nicht fertig) und merkt es sich
	AP.clear()
	scene.arcs.mark()
	var d_first: Dictionary = board._leg_dodge(fl, fl["path"], 1.0)
	var pin: String = AP.pin_key(scene.data, scene.state, [fl["from"], fl["path"][SA.frog_end_index(1.0, (fl["path"] as Array).size())]], 1.0)
	check(d_first.is_empty() and AP.shown_old(pin), "Vorschau ohne fertigen Plan: alter Bogen, gemerkt")
	# Der Plan wird fertig, während der Spieler noch zielt: die Vorschau wechselt.
	var switched := false
	for i in 900:
		await process_frame
		if not (board._leg_dodge(fl, fl["path"], 1.0) as Dictionary).is_empty():
			switched = true
			break
	check(switched, "Vorschau wechselt auf den geplanten Bogen, sobald er fertig ist")
	await plans_ready()
	var d_ready: Dictionary = board._leg_dodge(fl, fl["path"], 1.0)
	var fly: Dictionary = await throw(v(1, 2))
	var legs: Array = fly.get("legs", [])
	var fdodge: Dictionary = {}
	for lg: Dictionary in legs:
		if lg.has("dodge") and not (lg["dodge"] as Dictionary).is_empty():
			fdodge = lg["dodge"]
	check(not d_ready.is_empty() and not fdodge.is_empty()
		and d_ready.get("h", 0.0) == fdodge.get("h", 1.0) and d_ready.get("p", 0.0) == fdodge.get("p", 1.0)
		and d_ready.get("q", 0.0) == fdodge.get("q", 1.0) and d_ready.get("sx", 0.0) == fdodge.get("sx", 0.0),
		"Vorschau und Flug zeigen dieselbe Beule (%s / %s)" % [d_ready, fdodge])
	# Zeigte die Vorschau zuletzt den alten Bogen, bleibt der Flug dabei, auch wenn der Plan inzwischen fertig ist
	scene.undo()
	await settle()
	await plans_ready()
	AP.note_shown(pin, false)
	var fly2: Dictionary = await throw(v(1, 2))
	var f2dodge: Dictionary = {}
	for lg: Dictionary in fly2.get("legs", []):
		if lg.has("dodge"):
			f2dodge = lg["dodge"]
	check(f2dodge.is_empty() and int((AP.stats.get("bein", {}) as Dictionary).get("pinned", 0)) >= 1,
		"zeigte die Vorschau zuletzt den alten Bogen, fliegt auch der Wurf den alten (Flug-Beule %s)" % str(f2dodge))
	AP.keep_inputs = false

func _run() -> void:
	await process_frame
	SA = load("res://scripts/puzzle/shot_arc.gd")
	AP = load("res://scripts/puzzle/arc_plans.gd")
	AM = load("res://scripts/puzzle/arc_mask.gd")
	EA = load("res://scripts/puzzle/ember_art.gd")
	unit_tests()
	await room_tests()
	print("== w1_bogen_vorplan_test: %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
