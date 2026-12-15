extends SceneTree

## Lauf W1, Strang D: Zeit je Bild beim Werfen, vorher (c938fa1) und nachher. Läuft auf beiden Ständen.
##   godot [--headless --fixed-fps 60] --path game --script res://../tools/dev/w1_bogen_messung.gd -- <ausgabe.json> <raum,raum,...> [sofort]
## Je Raum: jeder mögliche Wurf aus dem Anfangszustand, bei bereiten Plänen (Spiel wartet auf Ruhe) geworfen;
## je Wurf längstes Bild (Wanduhr, und Rechenzeit des Bildes laut Engine), Zeit der Planung darin.
## Mit `sofort`: jeder Wurf im Bild nach dem Betreten des Raums (zählt, wie oft der alte Bogen käme).

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
var SA: GDScript
var AP: GDScript
var scene: Node
var cls: GDScript
var out := {}

func _init() -> void:
	_run()

func load_room(id: String) -> void:
	cls.next_level_path = "res://levels/rooms/%s.txt" % id
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

func has_arcs() -> bool:
	return AP != null and "arcs" in scene

func wait_ready(limit: int = 3000) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var n := 0
	if has_arcs():
		while not scene.arcs.idle() and n < limit:
			await process_frame
			n += 1
	else:
		for i in 120:
			await process_frame
			n += 1
	return {"frames": n, "ms": float(Time.get_ticks_usec() - t0) / 1000.0}

func busy() -> bool:
	return scene._busy or scene.anim.visuals_busy()

## Wirft und misst bis zur Ruhe. Liefert längstes Bild, Planzeit, Status des ersten Bogens.
func throw(cell: Vector2i) -> Dictionary:
	SA.plan_us_worst = 0
	if AP != null:
		AP.reset_stats()
	var worst_wall := 0
	var slow: Array = []
	var head: Array = []
	var status := ""
	var t_prev := Time.get_ticks_usec()
	scene.act_throw(cell)
	for i in 600:
		await process_frame
		var t := Time.get_ticks_usec()
		worst_wall = maxi(worst_wall, t - t_prev)
		if i < 10:
			head.append(t - t_prev)
		if t - t_prev > 20000:
			slow.append([i, t - t_prev])
		t_prev = t
		for fx in scene.anim.shots():
			if status == "" and fx.phase >= 1:
				status = str(fx.plan_status)
		if i > 3 and not busy():
			break
	var plan_us: int = SA.plan_us_worst
	var tick_us := 0
	if AP != null:
		tick_us = AP.tick_worst_us
	return {"cell": [cell.x, cell.y], "wall_us": worst_wall, "slow": slow, "kopf": head, "plan_us": plan_us,
		"tick_us": tick_us, "status": status}

func _run() -> void:
	await process_frame
	SA = load("res://scripts/puzzle/shot_arc.gd")
	AP = load("res://scripts/puzzle/arc_plans.gd") if ResourceLoader.exists("res://scripts/puzzle/arc_plans.gd") else null
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var args := OS.get_cmdline_user_args()
	var rooms: PackedStringArray = args[1].split(",")
	var immediate := args.size() > 2 and args[2] == "sofort"
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://w1_messung.save"
	gs.progress = {}
	gs.notes = {}
	for rid in rooms:
		await load_room(rid)
		var ready: Dictionary = await wait_ready()
		var entry := {"bereit": ready, "wuerfe": []}
		var targets: Array = Rules.valid_throw_targets(scene.data, scene.state)
		for t: Vector2i in targets:
			if immediate:
				await load_room(rid)   # Wurf gleich nach dem Betreten
			else:
				for i in 5:
					await process_frame
			var r: Dictionary = await throw(t)
			(entry["wuerfe"] as Array).append(r)
			if not immediate:
				scene.undo()
				for i in 600:
					await process_frame
					if not busy():
						break
				await wait_ready()
		# Zeit bis alles bereit ist nach einem Zug (erster möglicher Schritt)
		if has_arcs() and not immediate:
			await load_room(rid)
			await wait_ready()
			for dr in [1, -1]:
				var st_before: String = scene.state.key()
				scene.act_walk([["m", dr]])
				for i in 600:
					await process_frame
					if not busy():
						break
				if scene.state.key() != st_before:
					var t0 := Time.get_ticks_usec()
					var rd: Dictionary = await wait_ready()
					entry["nach_zug"] = rd
					break
		out[rid] = entry
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	quit(0)
