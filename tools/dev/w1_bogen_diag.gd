extends SceneTree

## Lauf W1, D: Diagnose. Lädt einen Raum, wartet auf die Vorplanung, spielt eine Aktion und
## zeigt, welche Zahlen der Flug bildet und welche Pläne im Speicher liegen.
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/w1_bogen_diag.gd -- <raum> <t|s|m> <x> <y>

var scene: Node
var cls: GDScript
var AP: GDScript

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	AP = load("res://scripts/puzzle/arc_plans.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://w1_diag.save"
	gs.progress = {}
	gs.notes = {}
	cls.next_level_path = "res://levels/rooms/%s.txt" % args[0]
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	var t0 := Time.get_ticks_usec()
	var n := 0
	while not scene.arcs.idle() and n < 3000:
		await process_frame
		n += 1
	print("Vorplanung fertig nach %d Bildern, %.0f ms; Aufträge %d, Einträge %d" % [n, (Time.get_ticks_usec() - t0) / 1000.0, scene.arcs.requested, AP.entries()])
	print("tick: schlechtester %d us, Schritt %d us, Aufrufe %d, Arbeit %s, Stufen %s" % [AP.tick_worst_us, AP.step_worst_us, AP.tick_calls, AP.work_worst_us, load("res://scripts/puzzle/shot_arc.gd").stage_worst_us])
	AP.reset_stats()
	AP.log_on = true
	match args[1]:
		"t": scene.act_throw(Vector2i(int(args[2]), int(args[3])))
		"s": scene.act_suck(Vector2i(int(args[2]), int(args[3])))
		"m": scene.act_walk([["m", int(args[2])]])
	for i in 300:
		await process_frame
		for fx in scene.anim.shots():
			if fx.phase == 1 and fx.plan_status != "":
				print("Flug %s a=%s b=%s lift=%s status=%s" % [fx.kind, fx._a, fx._b, fx._lift, fx.plan_status])
				for k: String in AP._by_prefix:
					if k.begins_with("S|"):
						for e in AP._by_prefix[k]:
							if e.inputs.size() == 5 and absf(e.inputs[0] - fx._a.x) < 30.0 and absf(e.inputs[1] - fx._a.y) < 30.0:
								print("   Eintrag %s: %s (%s)" % [e.tag, e.inputs, e.ready])
				i = 999
				break
	print("stats ", AP.stats, " log ", AP.log)
	if args.size() > 4 and args[4] == "suck":
		for i in 600:
			await process_frame
			if not scene._busy and not scene.anim.visuals_busy():
				break
		var n2 := 0
		while not scene.arcs.idle() and n2 < 3000:
			await process_frame
			n2 += 1
		print("statues ", scene.state.statues, " wet ", scene.state.wet, " player ", scene.state.player, " wartete ", n2)
		AP.reset_stats()
		for c in scene.state.statues:
			scene.act_suck(c)
			break
		for i in 300:
			await process_frame
		print("suck stats ", AP.stats, " log ", AP.log, " busy ", scene._busy)
		for k: String in AP._by_prefix:
			for e in AP._by_prefix[k]:
				print("  ", k.substr(0, 20), e.tag, e.inputs, e.ready)
	quit(0)
