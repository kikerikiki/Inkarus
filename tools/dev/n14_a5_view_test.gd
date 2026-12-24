extends SceneTree

## Lauf N14, A5: Levelauswahl Welt 5 - Weg und Siegel erscheinen, Vögel fliegen.
##   export APPDATA="C:\dev\Inkarus\build\n14\a5\appdata"; export INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n14_a5_view_test.gd   (Echtzeit, ohne --fixed-fps)
## Geprüft: Bahnwerte der Vögel gegen `n14_a5_voegel.json` an vielen Zeitpunkten, Vögel erst ab Stufe 11 und mit
## Sättigung/Helligkeit der Stufe, am Bild hängend, Weg 0,8 s, Siegel 0,25 s (140 % -> 100 %), Ruck 3 px,
## nur beim ersten Mal, Tippen springt ans Ende, „Bewegung reduzieren“.

const SAVE := "res://../build/n14/a5/view_test.save"
var failures := 0
var checks := 0
var gs: Node
var MB: GDScript
var WM: GDScript
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func near(a: float, b: float, eps := 0.0005) -> bool:
	return absf(a - b) <= eps

func unlock_others() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

func open_map(level: String, settle := 1.2) -> void:
	unlock_others()
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(settle).timeout
	scene = current_scene

func solve_to(n: int) -> void:
	for i in n:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}

## Rechnet einen Vogel aus der json unabhängig vom Spielcode.
func ref_bird(j: Dictionary, i: int, t: float) -> Dictionary:
	var b: Dictionary = j["voegel"][i]
	var dx := float(b["dx"])
	var dy := float(b["dy"])
	var ph := float(b["phase"])
	var u := t / float(j["flug_s"])
	var v := clampf(u - dx / 3300.0, 0.0, 1.0)
	var out := {}
	out["x"] = 1200.0 - 1350.0 * v + dx * (1.0 - 0.7 * v)
	out["y"] = 30.0 + 285.0 * v + 45.0 * sin(3.1 * v) + dy * (1.0 - 0.7 * v) + 7.5 * sin(2.0 * t + ph)
	out["scale"] = float(b["groesse"]) * (1.38 - 1.17 * pow(v, 0.9))
	out["alpha"] = minf(1.0, 8.0 * v) * minf(1.0, 4.0 * (1.0 - v)) * (1.0 - 0.35 * v) * 0.92
	if 0.5 + 0.5 * sin(1.1 * t + ph) <= 0.25:
		out["frame"] = 2
	else:
		out["frame"] = int(floor((float(j["fluegelschlag_tempo"]) * t + ph) * float(j["bilder_pro_s"]))) % 12
	return out

func _run() -> void:
	await process_frame
	create_timer(150).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MB = load("res://scripts/ui/map_berg.gd")
	WM = load("res://scripts/ui/world_map.gd")
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/n14/a5"))
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)

	print("== Bahn der Vögel gegen voegel.json ==")
	var jt := FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/n14_a5_voegel.json")
	var j: Dictionary = JSON.parse_string(jt)
	check(j != null and j["voegel"].size() == 5 and near(j["zyklus_s"], MB.BIRD_CYCLE) and near(j["flug_s"], MB.BIRD_FLIGHT) and int(j["ab_stufe"]) == MB.BIRDS_FROM,
		"json gelesen: 5 Vögel, Zyklus %.1f s, Flug %.1f s, ab Stufe %d" % [j["zyklus_s"], j["flug_s"], j["ab_stufe"]])
	var worst := 0.0
	var bad := 0
	var n_pts := 0
	for i in 5:
		for tt in range(0, 130):
			var t := float(tt) * 0.1
			var r := ref_bird(j, i, t)
			var s: Dictionary = MB.bird_state(i, t)
			var dev := maxf(maxf(absf(s["x"] - r["x"]), absf(s["y"] - r["y"])), maxf(absf(s["scale"] - r["scale"]) * 100.0, absf(s["alpha"] - r["alpha"]) * 100.0))
			worst = maxf(worst, dev)
			n_pts += 1
			if dev > 0.001 or int(s["frame"]) != int(r["frame"]):
				bad += 1
	check(bad == 0, "%d Zeitpunkte (5 Vögel, 0 bis 12,9 s): Ort, Größe, Deckkraft, Bild gleich (größte Abweichung %.6f)" % [n_pts, worst])
	for t in [2.0, 5.0, 8.0]:
		var s: Dictionary = MB.bird_state(0, t)
		var r := ref_bird(j, 0, t)
		print("   Vogel 1 bei %.0f s: x %.1f y %.1f Größe %.3f Deckkraft %.3f Bild %d" % [t, s["x"], s["y"], s["scale"], s["alpha"], s["frame"]])
		check(near(s["x"], r["x"], 0.001) and near(s["alpha"], r["alpha"], 0.0001), "Vogel 1 bei %.0f s stimmt" % t)
	check(MB.bird_state(0, 0.0)["alpha"] == 0.0 and MB.bird_state(0, 9.5)["alpha"] == 0.0 and MB.bird_state(4, 12.9)["alpha"] == 0.0,
		"vor dem Flug und nach dem Flug unsichtbar (Pause bis 13 s)")
	var s0: Dictionary = MB.bird_state(0, 0.001)
	check(s0["x"] > 1190.0 and s0["y"] < 40.0 and near(s0["scale"], 1.38, 0.01), "Start: oben rechts, groß (x %.0f, y %.0f, Größe %.2f)" % [s0["x"], s0["y"], s0["scale"]])
	var s9: Dictionary = MB.bird_state(0, 9.4)
	check(s9["x"] < -100.0 or s9["x"] < 0.0 + 160.0, "Ende: links, klein (x %.0f, Größe %.2f)" % [s9["x"], s9["scale"]])

	print("== Vögel erst ab Stufe 11, mit Sättigung und Helligkeit der Stufe ==")
	for k in [0, 5, 10, 11, 12, 13]:
		MB.set("test_k", k)
		await open_map("w05_%02d" % clampi(k + 1, 1, 13), 0.8)
		var cv = scene.canvas
		var bd = cv.berg.birds
		var mat: ShaderMaterial = bd.material
		var pr: Dictionary = MB.params_int(13 if k >= 12 else k)   # Lauf N15, B
		check(bd.visible == (k >= 11), "k=%d: Vögel %s" % [k, "da" if k >= 11 else "nicht da"])
		check(near(float(mat.get_shader_parameter("sat")), pr["sat"]) and near(float(mat.get_shader_parameter("bright")), pr["bright"]),
			"k=%d: Vögel haben Sättigung %.3f und Helligkeit %.3f der Stufe" % [k, pr["sat"], pr["bright"]])
		if k == 11:
			check(bd.get_parent() == cv.berg and cv.berg.get_parent() == cv, "Vögel hängen am Bild (scrollen mit dem Inhalt)")
			check(bd.process_mode != Node.PROCESS_MODE_DISABLED and bd.is_processing(), "Vögel laufen (Uhr läuft)")
			var c0: float = bd.clock
			await create_timer(0.5).timeout
			check(bd.clock > c0 + 0.3, "Uhr der Vögel läuft weiter (%.2f -> %.2f)" % [c0, bd.clock])
	gs.settings["reduce_motion"] = true
	MB.set("test_k", 12)
	await open_map("w05_12", 0.8)
	var bd2 = scene.canvas.berg.birds
	var cc: float = bd2.clock
	await create_timer(0.4).timeout
	check(bd2.visible and near(bd2.clock, cc) and near(bd2.cycle_t(), MB.BIRD_STILL_T), "Bewegung reduzieren: Vögel stehen still (Stand %.1f s)" % bd2.cycle_t())
	gs.settings["reduce_motion"] = false
	MB.set("test_k", -1)

	print("== Weg und Siegel beim ersten Mal ==")
	gs.wipe()
	gs.settings["reduce_motion"] = false
	MB.set("moments_played", 0)
	MB.set("reveals_played", 0)
	unlock_others()
	solve_to(3)
	WM.set("pending_result", {"id": "w05_03", "before": [false, false, false]})
	gs.map_pos = {"world": 5, "level": "w05_03"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	var t_rev := -1
	var t_weg_end := -1
	var t_end := -1
	var seen_stamp_mid := false
	var jolt_max := 0.0
	var half_ok := false
	var states_mid := ""
	var scale_ok := false
	var t0 := Time.get_ticks_msec()
	var cvx = null
	var prev_p := 0.0
	var mono := true
	while Time.get_ticks_msec() - t0 < 12000:
		await process_frame
		var sc := current_scene
		if sc == null or not ("canvas" in sc) or sc.canvas == null or sc.canvas.berg == null:
			continue
		var bg = sc.canvas.berg
		cvx = sc.canvas
		var now := Time.get_ticks_msec()
		if bg.reveal_id != "" and t_rev < 0:
			t_rev = now
		if t_rev >= 0 and t_weg_end < 0 and bg.weg_p >= 1.0:
			t_weg_end = now
		if bg.reveal_id != "":
			if bg.weg_p < prev_p - 0.0001 and bg.weg_p < 1.0:
				mono = false
			prev_p = bg.weg_p
			if bg.weg_p > 0.4 and bg.weg_p < 0.6 and not half_ok:
				half_ok = bg.node_state("w05_03") == "leer" and bg.node_state("w05_04") == "leer"
			if bg.stamp_p > 0.3 and bg.stamp_p < 0.9:
				seen_stamp_mid = true
				scale_ok = bg.weg_p >= 1.0
		jolt_max = maxf(jolt_max, bg.position.y)
		if t_rev >= 0 and bg.reveal_id == "" and t_end < 0:
			t_end = now
		if t_end >= 0 and now - t_end > 400:
			break
	var weg_s := float(t_weg_end - t_rev) / 1000.0
	var stamp_s := float(t_end - t_weg_end) / 1000.0
	print("   Weg %.3f s, Siegel %.3f s, Ruck bis %.2f px" % [weg_s, stamp_s, jolt_max])
	check(t_rev > 0 and t_weg_end > 0 and t_end > 0, "Weg und Siegel erscheinen nach dem Moment (Animation lief)")
	check(absf(weg_s - 0.8) < 0.08, "Weg zieht sich in 0,8 s (%.3f s)" % weg_s)
	check(absf(stamp_s - 0.25) < 0.06, "Siegel-Stempel dauert 0,25 s (%.3f s)" % stamp_s)
	check(mono and half_ok, "Weg wächst gleichmäßig; währenddessen sind der neue und der nächste Knoten noch leere Ringe")
	check(seen_stamp_mid and scale_ok, "Siegel wird erst gestempelt, wenn der Weg am Knoten ist")
	check(near(jolt_max, 3.0, 0.6), "Ruck im Bild: 3 px (%.2f)" % jolt_max)
	check(near(MB.STAMP_FROM, 1.4) and near(MB.WEG_SECONDS, 0.8) and near(MB.STAMP_SECONDS, 0.25), "Konstanten: 140 %%, 0,8 s, 0,25 s")
	check(MB.get("reveals_played") == 1 and MB.get("moments_played") == 1, "genau einmal gespielt (Moment %d, Weg %d)" % [MB.get("moments_played"), MB.get("reveals_played")])
	var bgf = cvx.berg
	check(bgf.node_state("w05_03") == "siegel" and not bgf.reveal_running() and bgf.weg_p == 1.0 and bgf.stamp_p == 1.0 and near(bgf.position.y, 0.0, 0.01),
		"danach: Siegel steht, Bild wieder ruhig")
	# Stempel-Werte direkt
	check(near(lerpf(MB.STAMP_FROM, 1.0, 0.0), 1.4) and near(lerpf(MB.STAMP_FROM, 1.0, 1.0), 1.0), "Stempel: 140 % am Anfang, 100 % am Ende")

	print("== Nur beim ersten Mal ==")
	await open_map("w05_04", 1.0)
	check(scene.canvas.berg.hold_id == "" and not scene.canvas.berg.reveal_running() and MB.get("reveals_played") == 1, "späteres Öffnen: alles steht da, nichts spielt")
	check(scene.canvas.berg.node_state("w05_03") == "siegel" and scene.canvas.berg.node_state("w05_04") == "aktuell", "Knoten 3 Siegel, Knoten 4 aktuell")
	WM.set("pending_result", {"id": "w05_03", "before": [true, false, false]})
	await open_map("w05_03", 1.0)
	check(MB.get("reveals_played") == 1 and not scene.canvas.berg.reveal_running(), "Level nicht zum ersten Mal geschafft: keine Animation")

	print("== Tippen springt ans Ende ==")
	solve_to(4)
	WM.set("pending_result", {"id": "w05_04", "before": [false, false, false]})
	gs.map_pos = {"world": 5, "level": "w05_04"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	t0 = Time.get_ticks_msec()
	var got := false
	while Time.get_ticks_msec() - t0 < 8000:
		await process_frame
		var sc2 := current_scene
		if sc2 != null and "canvas" in sc2 and sc2.canvas != null and sc2.canvas.berg != null and sc2.canvas.berg.reveal_running():
			got = true
			break
	check(got, "Animation läuft")
	await create_timer(0.3).timeout
	var bg2 = current_scene.canvas.berg
	current_scene._on_node_tapped("w05_01")
	await create_timer(0.1).timeout
	check(not bg2.reveal_running() and bg2.weg_p == 1.0 and bg2.stamp_p == 1.0 and bg2.node_state("w05_04") == "siegel", "Tippen: Weg und Siegel stehen sofort")
	await create_timer(1.0).timeout

	print("== Bewegung reduzieren ==")
	gs.settings["reduce_motion"] = true
	solve_to(5)
	var before_n: int = MB.get("reveals_played")
	WM.set("pending_result", {"id": "w05_05", "before": [false, false, false]})
	await open_map("w05_05", 1.6)
	var bg3 = scene.canvas.berg
	check(not bg3.reveal_running() and MB.get("reveals_played") == before_n and bg3.node_state("w05_05") == "siegel" and bg3.weg_p == 1.0, "Weg und Siegel stehen sofort da, keine Animation")
	gs.settings["reduce_motion"] = false

	print("\nGeprüft: %d, Fehler: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
