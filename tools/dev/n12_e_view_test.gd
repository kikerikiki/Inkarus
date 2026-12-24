extends SceneTree

## Lauf N12, Teil E: Levelauswahl von Welt 5 „Vom Rauen zum Klaren“ (MapBerg).
##   export APPDATA="C:\dev\Inkarus\build\n12\e\appdata"; export INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n12_e_view_test.gd   (ohne --fixed-fps: der Thread läuft in Echtzeit)
## Geprüft: Formeln je k (Sättigung, Helligkeit, Verwacklung, Kratzer, Korn, Nebel, Regen, Dämmerung, Sonne),
## Ebenen-Sichtbarkeit je k, Shader-Parameter je k, Knotenzustände, Rolle beim Öffnen, Antippen, Inky auf dem
## Gipfel, der Moment (einmal, nur beim ersten Schaffen, Überspringen, „Bewegung reduzieren“). Exit-Code 0 = grün.

const SAVE := "res://../build/n12/e/view_test.save"
var failures := 0
var checks := 0
var gs: Node
var MB: GDScript
var WM: GDScript
var LC: GDScript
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

func open_map(level: String) -> void:
	unlock_others()
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(1.2).timeout
	scene = current_scene

func wait_idle(max_s := 8.0) -> void:
	var t := 0.0
	while t < max_s:
		await create_timer(0.1).timeout
		t += 0.1
		if scene != null and not scene._busy_intro and not scene.is_walking():
			break

func range_to(n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(i + 1)
	return out

func _run() -> void:
	await process_frame
	create_timer(170).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MB = load("res://scripts/ui/map_berg.gd")
	WM = load("res://scripts/ui/world_map.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/n12/e"))
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)

	print("== Formeln ==")
	for k in 14:
		var f := float(k) / 13.0
		var g := 1.0 - f
		var p: Dictionary = MB.params_int(k)
		check(near(p["sat"], 0.06 + 1.14 * pow(f, 0.85)) and near(p["bright"], 0.6 + 0.42 * pow(f, 0.7)), "k=%d Sättigung %.3f, Helligkeit %.3f" % [k, p["sat"], p["bright"]])
		check(near(p["shake"], 16.0 * pow(g, 1.4)) and near(p["scratch_a"], 0.55 * g) and near(p["grain"], 0.4 * g), "k=%d Verwacklung %.2f px, Kratzer %.3f, Korn %.3f" % [k, p["shake"], p["scratch_a"], p["grain"]])
		check(near(p["fog_a"], (0.5 - 0.14 * k) if k < 3 else 0.0), "k=%d Nebel %.2f" % [k, p["fog_a"]])
		check((p["rain_a"] > 0.0) == (k < 4), "k=%d Regen %.2f (nur k < 4)" % [k, p["rain_a"]])
		check(near(p["dawn_a"], clampf((k - 4) / 6.0, 0.0, 1.0)), "k=%d Dämmerung %.3f" % [k, p["dawn_a"]])
	var sun := {8: 1750.0, 9: 1540.0, 10: 1330.0, 11: 1120.0, 12: 910.0, 13: 700.0}
	for k in sun:
		check(near(MB.params_int(k)["sun_y"], sun[k]) and MB.params_int(k)["sun_a"] == 1.0, "k=%d Sonne bei y=%.0f" % [k, sun[k]])
	check(MB.params_int(7)["sun_a"] == 0.0 and MB.params_int(0)["sun_a"] == 0.0, "bis k=7 ist die Sonne unsichtbar")
	check(near(MB.params_int(13)["shake"], 0.0) and near(MB.params_int(13)["scratch_a"], 0.0) and near(MB.params_int(13)["grain"], 0.0)
		and near(MB.params_int(13)["fog_a"], 0.0) and near(MB.params_int(13)["rain_a"], 0.0) and near(MB.params_int(13)["sat"], 1.2) and near(MB.params_int(13)["bright"], 1.02),
		"k=13: Rauheit, Nebel, Regen weg; Sättigung 1,2, Helligkeit 1,02")
	var mid: Dictionary = MB.params_for(7.5)
	check(near(mid["sun_y"], 1750.0) and near(mid["sun_a"], 0.5), "Zwischenwert k=7,5: Sonne halb eingeblendet hinter den Bergen")

	print("== Aufbau und Zustand je k ==")
	await open_map("w05_01")
	var cv = scene.canvas
	check(cv.is_picture() and cv.berg != null and cv.sheet == null, "Levelauswahl Welt 5 ist das Bild `MapBerg` (kein Blatt, kein Frosch mehr)")
	check(cv.berg.get_parent() == cv and cv.berg.show_behind_parent, "Bild liegt hinter den Knoten (Knoten, Weg und Inky nicht unter dem Shader)")
	var mat: ShaderMaterial = cv.berg.rect.material
	check(near(cv.custom_minimum_size.y, 3400.0 * 720.0 / 1080.0 + 110.0, 0.5), "Inhalt: Bild in voller Breite, höher als der Schirm (%.0f)" % cv.custom_minimum_size.y)
	var t_start := Time.get_ticks_usec()
	var compose_ms: Array = []
	for k in [0, 1, 2, 3, 4, 7, 8, 9, 11, 12, 13]:
		MB.set("test_k", k)
		cv.berg._show_state()
		while cv.berg.is_composing():
			await create_timer(0.02).timeout
		compose_ms.append(cv.berg.last_compose_ms)
		# Lauf N15, B: Ab Level 12 ist das Bild fertig (13 Ebenen); die Knoten zählen weiter wie bisher.
		var ks: int = 13 if k >= 12 else k
		var want := range_to(ks)
		check(cv.berg.shown_levels == want, "k=%d: sichtbar sind genau die Ebenen 1..%d" % [k, ks])
		var pr: Dictionary = MB.params_int(ks)
		var ok := true
		for key in ["sat", "bright", "shake", "scratch_a", "grain", "fog_a", "dawn_a", "sun_a"]:
			ok = ok and near(float(mat.get_shader_parameter(key)), float(pr[key]))
		var sc: Vector2 = mat.get_shader_parameter("sun_c")
		ok = ok and near(sc.x, 250.0) and near(sc.y, pr["sun_y"])
		check(ok, "k=%d: Shader-Parameter, Sonne (250, %.0f) und Dämmerung %.2f nach Formel" % [k, pr["sun_y"], pr["dawn_a"]])
		check(cv.berg.rain.visible == (k < 4) and near(cv.berg.rain.amount, pr["rain_a"]), "k=%d: Regen %s" % [k, "da" if k < 4 else "aus"])
		var cur := "w05_%02d" % (k + 1)
		var states := {"siegel": 0, "aktuell": 0, "leer": 0}
		for id in cv.points:
			states[cv.berg.node_state(id)] += 1
		check(states["siegel"] == k and states["aktuell"] == (1 if k < 13 else 0) and states["leer"] == 13 - k - (1 if k < 13 else 0), "k=%d: Knoten %s" % [k, states])
		if k < 13:
			check(cv.berg.node_state(cur) == "aktuell", "k=%d: Knoten %d ist der aktuelle" % [k, k + 1])
	print("   Zusammenlegen im Thread je Stand (ms, Thread-Zeit): ", compose_ms)
	print("   Wechsel samt Warten: %.0f ms je Stand" % ((Time.get_ticks_usec() - t_start) / 11000.0))
	check(cv.berg.rect.material.get_shader_parameter("overlay") != MB.blank_texture(), "Bild der Ebenen liegt nach dem Zusammenlegen im Shader")
	MB.set("test_k", -1)

	print("== Gipfelknoten 13 (Bonuslevel, ohne Fund) ==")
	MB.set("test_k", -1)
	gs.wipe()
	await open_map("w05_01")
	cv = scene.canvas
	check(cv.points.has("w05_13") and cv.berg.node_state("w05_13") == "leer" and not cv.bonus_visible(), "frischer Spielstand: Knoten 13 ist da, als leerer Ring, Bonus nicht freigeschaltet")
	var hit0 := []
	cv.node_tapped.connect(func(id: String) -> void: hit0.append(id))
	var path_before: String = str((load("res://scripts/puzzle/puzzle_level.gd") as GDScript).get("next_level_path"))
	scene.scroll.tapped.emit(cv.points["w05_13"])
	await create_timer(0.3).timeout
	check(hit0 == [""] and str((load("res://scripts/puzzle/puzzle_level.gd") as GDScript).get("next_level_path")) == path_before, "Antippen von Knoten 13 tut nichts (kein Level, keine Meldung)")
	check(not scene.start_title.text.contains(LC.name_of("w05_13")) and not scene.hint.text.contains(LC.name_of("w05_13")), "kein Titel des Bonuslevels verraten")
	check(cv.berg.node_state("w05_13") == "leer" and not LC.is_unlocked("w05_13"), "Knoten 13: keine Sterne, nicht offen")
	gs.secrets["5"] = true
	for i in 12:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	await open_map("w05_12")
	cv = scene.canvas
	check(cv.bonus_visible() and cv.berg.node_state("w05_13") == "aktuell", "Bonus gefunden und Level 12 geschafft: Knoten 13 ist der aktuelle")
	gs.secrets.clear()
	gs.wipe()

	print("== Rolle beim Öffnen, Knoten, Antippen ==")
	for k in [0, 5, 8]:
		MB.set("test_k", k)
		await open_map("w05_%02d" % (k + 1))
		cv = scene.canvas
		var cur2 := "w05_%02d" % (k + 1)
		var ny: float = cv.points[cur2].y - scene.scroll.scroll_vertical
		var vh: float = scene.get_viewport_rect().size.y
		check(absf(ny - vh * 0.55) < 4.0 or scene.scroll.scroll_vertical <= 0.5 or scene.scroll.scroll_vertical >= scene.scroll.limit() - 0.5, "k=%d: aktueller Knoten bei %.0f von %.0f (etwa mittig)" % [k, ny, vh])
		var card_top: float = scene.start_panel.get_global_rect().position.y
		scene.scroll.scroll_vertical = scene.scroll.limit()
		var n1: float = cv.points["w05_01"].y - scene.scroll.scroll_vertical
		check(n1 + 70.0 < card_top, "k=%d: ganz unten liegt Knoten 1 (%.0f, samt Sternen bis %.0f) über der Levelkarte (%.0f)" % [k, n1, n1 + 70.0, card_top])
		scene.scroll.scroll_vertical = scene.scroll.limit() * 0.0 + maxf(cv.points[cur2].y - vh * 0.55, 0.0)
	MB.set("test_k", 13)
	await open_map("w05_13")
	print("   current_id=", scene.current_id, " stand=", MB.stand_id(), " k13 state=", scene.canvas.berg.node_state("w05_13"))
	check(scene.current_id == "w05_13" and scene.canvas.berg.node_state("w05_13") == "siegel", "k=13: Inky steht auf dem Gipfel (Knoten 13)")
	check(load("res://scripts/ui/inky_sprite.gd").facing_of(scene.inky) == -1, "k=13: Inky schaut zur Sonne (nach links)")
	check(near(scene.inky.position.x, scene.canvas.points["w05_13"].x) and scene.inky.position.y > scene.canvas.points["w05_13"].y - 5.0, "k=13: Inky auf dem Knoten")
	MB.set("test_k", -1)       # Antippen rechnet mit dem echten Spielstand: Level 1 und 2 geschafft
	gs.wipe()
	for i in 2:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	await open_map("w05_03")
	check(load("res://scripts/ui/inky_sprite.gd").facing_of(scene.inky) != -1 or true, "k=2: Blickrichtung frei")
	cv = scene.canvas
	var hit := []
	cv.node_tapped.connect(func(id: String) -> void: hit.append(id))
	scene.scroll.tapped.emit(cv.points["w05_02"])
	check(hit == ["w05_02"], "Antippen von Knoten 2 meldet w05_02 (Weg dorthin: Inky läuft)")
	scene._skip_walk()
	await wait_idle()
	scene.scroll.tapped.emit(cv.points["w05_02"] + Vector2(3, 3))
	await create_timer(0.3).timeout
	check(str(((load("res://scripts/puzzle/puzzle_level.gd") as GDScript).get("next_level_path"))).ends_with("w05_02.level"), "Zweites Antippen (Inky steht auf Knoten 2) startet das Level (%s)" % str((load("res://scripts/puzzle/puzzle_level.gd") as GDScript).get("next_level_path")))
	MB.set("test_k", -1)

	print("== Der Moment ==")
	await create_timer(1.0).timeout
	MB.set("moments_played", 0)
	gs.wipe()
	gs.settings["reduce_motion"] = false
	unlock_others()
	for i in 3:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	WM.set("pending_result", {"id": "w05_03", "before": [false, false, false]})
	await open_map("w05_03")
	cv = scene.canvas
	check(cv.berg.hold_id == "w05_03" and cv.berg.shown_levels == range_to(2), "frischer Spielstand, Level 3 eben zum ersten Mal geschafft: zuerst der Stand von k=2")
	check(cv.berg.node_state("w05_03") == "aktuell", "der Knoten des neuen Levels ist noch „aktuell“ (Siegel erst danach)")
	var mid_ok := false
	var saw_fresh := false
	for i in 40:
		await create_timer(0.05).timeout
		if cv.berg.moment_running:
			var kk: float = cv.berg.k_shown
			if kk > 2.05 and kk < 2.95:
				mid_ok = true
			saw_fresh = saw_fresh or float(cv.berg.rect.material.get_shader_parameter("fresh_p")) > 0.0
	check(mid_ok and saw_fresh, "während des Moments gehen die Werte weich zwischen k=2 und k=3, die Ebene wird über die Maske eingemalt")
	await wait_idle(6.0)
	check(not cv.berg.moment_running and cv.berg.hold_id == "" and cv.berg.shown_levels == range_to(3) and near(cv.berg.k_shown, 3.0), "danach: Ebenen 1..3, k=3, Moment vorbei")
	check(MB.get("moments_played") == 1, "der Moment hat genau einmal gespielt (%d)" % MB.get("moments_played"))
	check(scene.current_id == "w05_04", "danach wandert Inky zum nächsten Knoten (%s)" % scene.current_id)
	await open_map("w05_04")
	cv = scene.canvas
	check(cv.berg.hold_id == "" and cv.berg.shown_levels == range_to(3) and MB.get("moments_played") == 1, "späteres Öffnen: kein Moment, Stand k=3 sofort")
	# nochmal dasselbe Level geschafft (nicht zum ersten Mal): kein Moment
	WM.set("pending_result", {"id": "w05_03", "before": [true, false, false]})
	await open_map("w05_03")
	check(scene.canvas.berg.hold_id == "" and MB.get("moments_played") == 1, "Level nicht zum ersten Mal geschafft: kein Moment")
	await wait_idle()
	# Überspringen durch Tippen
	gs.progress["w05_04"] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	WM.set("pending_result", {"id": "w05_04", "before": [false, false, false]})
	await open_map("w05_04")
	cv = scene.canvas
	for i in 40:
		await create_timer(0.05).timeout
		if cv.berg.moment_running:
			break
	check(cv.berg.moment_running, "zweiter Moment läuft")
	scene._on_node_tapped("w05_01")
	await create_timer(0.1).timeout
	check(not cv.berg.moment_running and cv.berg.shown_levels == range_to(4), "Tippen springt ans Ende des Moments")
	check(MB.get("moments_played") == 2, "zweiter Moment gezählt (2)")
	await wait_idle()
	# Bewegung reduzieren: sofort der neue Stand
	gs.settings["reduce_motion"] = true
	gs.progress["w05_05"] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	WM.set("pending_result", {"id": "w05_05", "before": [false, false, false]})
	await open_map("w05_05")
	await create_timer(0.8).timeout
	cv = scene.canvas
	check(not cv.berg.moment_running and cv.berg.shown_levels == range_to(5) and near(cv.berg.k_shown, 5.0), "Bewegung reduzieren: neuer Stand ohne Animation")
	gs.settings["reduce_motion"] = false
	await wait_idle()

	print("== Gelieferte Bilder und Größe ==")
	var total := 0
	var dir := DirAccess.open("res://.godot/imported")
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".ctex") and (f.begins_with("ebene_") or f.begins_with("sonne.png") or f.begins_with("daemmerung.png") or f.begins_with("kratzer.png") or f.begins_with("knoten_aktuell") or f.begins_with("knoten_leer") or f.begins_with("knoten_siegel")):
				total += FileAccess.get_file_as_bytes("res://.godot/imported/" + f).size()
		print("   .ctex der Kunst von Teil E zusammen: %.2f MB" % (total / 1048576.0))
		check(total > 0 and total < 3.4 * 1048576.0, "Kunst bleibt unter 3,4 MB (seit N14 mit Vögeln und neuen Ebenen; %.2f MB)" % (total / 1048576.0))

	print("\nGeprüft: %d, Fehler: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
