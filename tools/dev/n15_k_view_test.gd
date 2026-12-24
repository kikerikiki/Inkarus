extends SceneTree

## Lauf N15, Strang k: A4 (Vögel über dem Titelfeld der Levelauswahl Welt 5) und B (Bild nach Level 12 fertig).
##   export APPDATA="C:\dev\Inkarus\build\n15\k\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n15_k_view_test.gd   (Echtzeit)
## Geprüft: Zeichenreihenfolge Vögel/Titelfeld/Startfeld, Knopf „Welten“ unter den Vögeln antippbar, Bahn
## unverändert; Ebenen je Spielstand; Übergang nach w05_12 (ein Durchgang, 12 und 13 zusammen) nach dem echten
## Levelende mit Finale und auf dem Weg über `pending_result` (danach Bildfolge, Zeit gemessen); w05_13 malt nichts;
## alte Spielstände ohne Neumalen; „Bewegung reduzieren“; Verlassen mittendrin.

const SAVE := "user://n15_k_view_test.save"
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

func solve(id: String) -> void:
	gs.progress[id] = {"done": true, "thrifty": true, "drop": false, "room": 0}

func solve_to(n: int) -> void:
	for i in n:
		solve("w05_%02d" % (i + 1))

func fresh_save(n: int) -> void:
	gs.wipe()
	gs.settings["reduce_motion"] = false
	unlock_others()
	solve_to(n)
	MB.set("moments_played", 0)
	MB.set("reveals_played", 0)

func open_map(level: String, settle := 0.0) -> void:
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	while current_scene == null or not ("canvas" in current_scene) or current_scene.canvas == null or current_scene.canvas.berg == null:
		await process_frame
	scene = current_scene
	if settle > 0.0:
		await create_timer(settle).timeout

func wait_idle(max_s := 10.0) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await create_timer(0.05).timeout
		var b = scene.canvas.berg
		if not scene._busy_intro and not b.is_composing() and not b.moment_running and not b.reveal_running():
			return

func range_to(n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(i + 1)
	return out

## Beobachtet den Übergang: Werte je Bild, bis alles steht.
func watch() -> Dictionary:
	var out := {"k": [], "fresh_max": -1.0, "ms": 0, "starts": 0}
	var t0 := Time.get_ticks_msec()
	var t_on := -1
	var t_off := -1
	var was := false
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		var b = scene.canvas.berg
		var p = (b.rect.material as ShaderMaterial).get_shader_parameter("fresh_p")
		out["fresh_max"] = maxf(out["fresh_max"], float(p))
		out["k"].append(b.k_shown)
		if b.moment_running and not was:
			out["starts"] += 1
			t_on = Time.get_ticks_msec()
		if was and not b.moment_running:
			t_off = Time.get_ticks_msec()
		was = b.moment_running
	out["ms"] = t_off - t_on if t_on >= 0 and t_off >= 0 else -1
	return out

func z_of(n: Node) -> int:
	var z := 0
	while n != null and n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z

func click(at: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		root.push_input(e, true)
		await process_frame

func _run() -> void:
	await process_frame
	create_timer(200).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MB = load("res://scripts/ui/map_berg.gd")
	WM = load("res://scripts/ui/world_map.gd")
	gs = root.get_node("GameState")
	gs.save_path = SAVE

	print("== A4: Vögel über dem Titelfeld ==")
	fresh_save(12)
	await open_map("w05_12", 1.0)
	var b = scene.canvas.berg
	var head: Control = scene.head
	check(b.birds.visible and z_of(b.birds) > z_of(scene.head_paper) and z_of(b.birds) > z_of(scene.header),
		"Vögel werden über Titelfeld und Titel gezeichnet (z %d > %d)" % [z_of(b.birds), z_of(head)])
	check(z_of(b.birds) <= z_of(scene.start_panel) and scene.start_panel.get_index() > scene.scroll.get_index()
		and scene.bar.get_index() > scene.scroll.get_index() and z_of(b.birds) <= z_of(scene.bar),
		"Startfeld und Leiste bleiben darüber")
	var s1: Dictionary = MB.bird_state(0, 3.0)
	check(near(s1["x"], 1200.0 - 1350.0 * (3.0 / 9.5), 0.01), "Bahn unverändert (Vogel 1 bei 3 s: x %.1f, y %.1f)" % [s1["x"], s1["y"]])
	var btn: Button = scene.worlds_button
	await click(btn.get_global_rect().get_center())
	await create_timer(0.4).timeout
	check(scene.overview, "Knopf „Welten“ bleibt antippbar, während die Vögel fliegen")

	print("== B: Ebenen je Spielstand ==")
	fresh_save(11)
	check(MB.picture_levels() == range_to(11) and MB.fresh_layers(12) == [12, 13] and MB.fresh_layers(13) == [] and MB.fresh_layers(5) == [5],
		"bis Level 11: Ebenen 1..11; nach 12 kommen 12 und 13, nach 13 nichts")
	solve("w05_13")
	check(MB.picture_levels() == range_to(11), "Bonus ohne Level 12: am Bild ändert sich nichts")
	solve("w05_12")
	check(MB.picture_levels() == range_to(13), "Level 12 geschafft: alle 13 Ebenen")

	print("== B: echtes Levelende mit Finale ==")
	fresh_save(11)
	var PL: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	PL.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for("w05_12"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.5).timeout
	var lv := current_scene
	lv.room_index = lv.rooms.size() - 1
	lv._finish_level()
	await create_timer(0.5).timeout
	check(gs.note_seen("berg:offen") and not gs.note_seen("berg:gemalt"), "nach w05_12 (erstes Mal): Übergang steht aus")
	check(lv.hud.has_node("Finale") and WM.get("pending_result").is_empty(), "wie bisher folgt die Schluss-Bildfolge im Level (kein `pending_result`)")
	await open_map("w05_12")
	b = scene.canvas.berg
	check(b.hold_id == "w05_12" and b.shown_levels == range_to(11), "erstes Öffnen: Stand von k=11 steht da")
	check(b.node_state("w05_12") == "aktuell" and b.node_state("w05_13") == "leer", "Knoten 12 noch ohne Siegel, Knoten 13 leerer Ring")
	var w: Dictionary = await watch()
	var ks: Array = w["k"]
	var mono := true
	for i in range(1, ks.size()):
		mono = mono and ks[i] >= ks[i - 1] - 0.001
	print("   Übergang %d ms, k %.2f -> %.2f" % [w["ms"], ks[0], ks[-1]])
	check(w["starts"] == 1 and MB.get("moments_played") == 1 and w["fresh_max"] > 0.9 and mono, "EIN Übergang, k läuft ohne Rückschritt von 11 auf 13")
	check(absf(w["ms"] - 1600) < 200, "Übergang dauert 1,6 s (%d ms)" % w["ms"])
	await wait_idle()
	var pr: Dictionary = MB.params_int(13)
	var mat: ShaderMaterial = b.rect.material
	var same := true
	for key in ["sat", "bright", "shake", "scratch_a", "grain", "fog_a", "dawn_a", "sun_a"]:
		same = same and near(float(mat.get_shader_parameter(key)), float(pr[key]))
	check(same and b.shown_levels == range_to(13) and near(b.k_shown, 13.0), "danach: Shader mit den Werten des fertigen Bildes (f = 1), Ebenen 1..13")
	check(b.node_state("w05_12") == "siegel" and MB.get("reveals_played") == 1 and not scene._busy_intro, "Weg und Siegel von Level 12 einmal, Karte bedienbar")
	await open_map("w05_12", 1.0)
	await wait_idle()
	check(scene.canvas.berg.hold_id == "" and scene.canvas.berg.shown_levels == range_to(13) and MB.get("moments_played") == 1,
		"zweites Öffnen: fertiges Bild sofort, nichts wird neu gemalt")

	print("== B: w05_13 ==")
	gs.secrets["5"] = true
	await open_map("w05_12", 1.0)
	check(scene.canvas.berg.node_state("w05_13") == "aktuell", "vor dem Schaffen, geheimer Ausgang gefunden: Knoten 13 ist „aktuell“")
	solve("w05_13")
	WM.set("pending_result", {"id": "w05_13", "before": [false, false, false]})
	await open_map("w05_13")
	b = scene.canvas.berg
	check(b.shown_levels == range_to(13) and near(b.k_shown, 13.0), "nach w05_13: schon beim Ankommen das fertige Bild")
	w = await watch()
	ks = w["k"]
	check(w["starts"] == 0 and MB.get("moments_played") == 1 and w["fresh_max"] < 0.0 and ks.min() == 13.0 and ks.max() == 13.0, "nichts wird gemalt")
	check(MB.get("reveals_played") == 2 and b.node_state("w05_13") == "siegel", "Weg und Siegel von Knoten 13 erscheinen")
	await wait_idle()

	print("== B: alte Spielstände ==")
	fresh_save(12)       # N14: Stufe 12 gesehen, 13 nicht; kein Merker
	await open_map("w05_12")
	b = scene.canvas.berg
	check(b.hold_id == "" and b.shown_levels == range_to(13) and near(b.k_shown, 13.0), "w05_12 schon geschafft: sofort das fertige Bild")
	w = await watch()
	check(w["starts"] == 0 and MB.get("moments_played") == 0 and w["fresh_max"] < 0.0, "ohne Neumalen")
	check(b.node_state("w05_13") == "leer", "ohne geheimen Ausgang: Knoten 13 bleibt ein leerer Ring")
	var PL2 := load("res://scripts/puzzle/level_catalog.gd")
	PL.set("next_level_path", PL2.path_for("w05_12"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.5).timeout
	lv = current_scene
	lv.room_index = lv.rooms.size() - 1
	lv._finish_level()
	await create_timer(0.3).timeout
	check(not gs.note_seen("berg:offen"), "w05_12 nochmal gespielt: kein Übergang vorgemerkt")

	print("== B: über pending_result, danach die Bildfolge ==")
	fresh_save(12)
	WM.set("pending_result", {"id": "w05_12", "before": [false, false, false]})
	await open_map("w05_12")
	var t0 := Time.get_ticks_msec()
	var t_move := -1
	var t_moved := -1
	var t_seq := -1
	while Time.get_ticks_msec() - t0 < 12000 and t_seq < 0:
		await process_frame
		b = scene.canvas.berg
		if b.moment_running and t_move < 0:
			t_move = Time.get_ticks_msec()
		if t_move >= 0 and not b.moment_running and t_moved < 0:
			t_moved = Time.get_ticks_msec()
		if scene.has_node("WorldDone"):
			t_seq = Time.get_ticks_msec()
	print("   ab Ankommen: Übergang Start %.2f s, Ende %.2f s, Bildfolge %.2f s" % [(t_move - t0) / 1000.0, (t_moved - t0) / 1000.0, (t_seq - t0) / 1000.0])
	check(t_move >= 0 and t_moved > t_move and t_seq > t_moved, "Reihenfolge: Übergang, dann Bildfolge")
	check(MB.get("moments_played") == 1 and scene.canvas.berg.shown_levels == range_to(13), "Übergang ging nicht verloren")

	print("== B: Verlassen mittendrin, Bewegung reduzieren ==")
	fresh_save(12)
	gs.mark_note("berg:offen")
	await open_map("w05_12")
	for i in 100:
		await create_timer(0.02).timeout
		if scene.canvas.berg.moment_running:
			break
	scene._show_overview(true)
	await create_timer(0.4).timeout
	check(not scene._busy_intro, "während des Übergangs auf „Welten“: Karte bleibt bedienbar")
	scene._show_world(5)
	await create_timer(1.0).timeout
	await wait_idle()
	check(scene.canvas.berg.hold_id == "" and scene.canvas.berg.shown_levels == range_to(13) and MB.get("moments_played") == 1, "zurück: fertiges Bild, kein zweiter Übergang")
	fresh_save(12)
	gs.mark_note("berg:offen")
	gs.settings["reduce_motion"] = true
	await open_map("w05_12", 1.2)
	await wait_idle()
	b = scene.canvas.berg
	check(not b.moment_running and b.hold_id == "" and b.shown_levels == range_to(13) and b.node_state("w05_12") == "siegel" and MB.get("reveals_played") == 0,
		"Bewegung reduzieren: fertiges Bild und Siegel ohne Animation")
	gs.settings["reduce_motion"] = false

	print("\nGeprüft: %d, Fehler: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
