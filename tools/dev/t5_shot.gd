extends SceneTree

## Bilder zu Lauf T5, Teil 4: Welt 5 „Pinsel“ (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t5_shot.gd [-- doc] [echo|kopf|tod|neustart|traene|hell|bild|ende|blatt|karten|fertig]
## Ohne Auswahl alle Abschnitte. Räume: tools/dev/fixtures_t5/ und echte Räume.
## Ergebnis: build/t5_shot/<name>.png; mit `doc` nach docs/screenshots/t5/welt5/.
## Abschnitt `karten` schreibt textures/notes/altes_echo.png und offenes_blatt.png.
## Nachlauf (T5): `raeume` = je ein Raumbild im Level (richtige Helligkeit) nach
## docs/screenshots/t5/raeume, `durchspielen` = alle Räume von Welt 5 mit den Lösungen
## aus solutions.json über die echte Szene (act_*, echte Siegeslogik, save_picture),
## danach die Levelauswahl als Ganzes (bild_fertig.png) und das Ende (Bild + Abspann).
## Abschnitt `fertig` spielt die Lösungen aller Räume von Welt 5 (nur Regeln), malt
## daraus das Bild und speichert es als bild_fertig.png (1290 x 7098).

const OUT := "res://../build/t5_shot/"
const DOC := "res://../docs/screenshots/t5/welt5/"
const FIX := "res://../tools/dev/fixtures_t5/"
const LEVELS := "res://levels/"
const NOTES := "res://textures/notes/"
const SOLUTIONS := "res://../tools/dev/solutions.json"

var gs: Node
var cls: GDScript
var s: Node
var doc_too := false

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func grab(crop := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if crop.size != Vector2i.ZERO:
		img = img.get_region(crop)
	return img

func snap(name: String, crop := Rect2i()) -> void:
	var img: Image = await grab(crop)
	img.save_png(OUT + name + ".png")
	if doc_too:
		img.save_png(DOC + name + ".png")
	print("Bild: ", name)

func open_path(path: String, world := 5) -> void:
	gs.notes = {}
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.4)

func settle() -> void:
	for i in 600:
		await process_frame
		if not s._busy and not s.anim.visuals_busy():
			break
	await wait(0.5)

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func around(cell: Vector2i, w: float, h: float, shift := Vector2.ZERO) -> Rect2i:
	var tf := root.get_final_transform()
	var px: float = 72.0 * s.zoom * tf.get_scale().x
	var c: Vector2 = tf * s.cell_screen(cell) + shift * px
	return Rect2i(Rect2(c - Vector2(w, h) * px * 0.5, Vector2(w, h) * px)).intersection(Rect2i(Vector2i.ZERO, root.size))

func card(id: String, cell: Vector2i, w: float, shift := Vector2.ZERO) -> void:
	var img: Image = await grab(around(cell, w, w * 300.0 / 480.0, shift))
	img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
	img.save_png(NOTES + id + ".png")
	img.save_png(OUT + "karte_" + id + ".png")
	if doc_too:
		img.save_png(DOC + "karte_" + id + ".png")
	print("Karte: ", id)

## Spielt die Lösung eines Raums nur durch die Regeln. Rückgabe: {"state", "data"} oder {}.
func play_rules(room_id: String, solutions: Dictionary, key: String) -> Dictionary:
	var m: GDScript = load("res://scripts/puzzle/puzzle_level_data.gd")
	var R: GDScript = load("res://scripts/puzzle/puzzle_rules.gd")
	var data = m.load_from_file("res://levels/rooms/%s.txt" % room_id)
	if data.error != "" or not solutions.has(room_id) or not (solutions[room_id] as Dictionary).has(key):
		return {}
	var st = R.initial_state(data)
	var tr := PictureTrace.new()
	tr.begin(st)
	for a: Array in solutions[room_id][key]:
		var ev: Array = []
		var before = st.clone()
		match a[0]:
			"m": ev = R.apply_move(data, st, int(a[1]))
			"c": ev = R.apply_climb(data, st, int(a[1]))
			"t": ev = R.apply_throw(data, st, Vector2i(int(a[1][0]), int(a[1][1])))
			"s": ev = R.apply_suck(data, st, Vector2i(int(a[1][0]), int(a[1][1])))
		if ev.is_empty() or st.dead:
			return {}
		tr.record(before, ev, st)
	return {"state": st, "data": data, "rules": R, "trace": tr}

## Füllt `gs.picture` mit den Strichen der Lösungen. `upto`: höchstens so viele Räume.
func fill_picture(upto := 999, with_drops := true) -> int:
	var solutions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
	var ids: Array = []
	for id: String in solutions:
		if id.begins_with("w05_"):
			ids.append(id)
	ids.sort()
	var n := 0
	for id: String in ids:
		if n >= upto:
			break
		var key := "drop_actions" if with_drops and (solutions[id] as Dictionary).has("drop_actions") else "actions"
		var r := play_rules(id, solutions, key)
		if r.is_empty():
			continue
		gs.save_picture(id, r["trace"].result(r["data"], r["state"]))
		n += 1
	return n

## Öffnet einen Raum im echten Level (Helligkeit nach Level), über den Checkpoint.
func open_room(room_id: String) -> void:
	var lid := room_id.substr(0, 6)
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var m = load("res://scripts/puzzle/level_manifest.gd").load_from_file(catalog.path_for(lid))
	gs.save_run(lid, m.room_ids.find(room_id), true, false)
	cls.theme_override_world = 0
	cls.next_level_path = catalog.path_for(lid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.4)

func idle_scene() -> void:
	for i in 1800:
		await process_frame
		if not s._busy and not s._transitioning:
			break
	await wait(0.05)

## Eine Solver-Aktion über die echten act_*-Funktionen.
func do_action(a: Array) -> void:
	match a[0]:
		"m": s.act_step(int(a[1]))
		"c": s.act_walk([["c", int(a[1])]])
		"t": s.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": s.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await process_frame
	await idle_scene()

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	doc_too = args.has("doc")
	var all := true
	for a in args:
		if a != "doc":
			all = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t5-shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 960)
	cls = load("res://scripts/puzzle/puzzle_level.gd")

	if all or args.has("echo"):
		await open_path(FIX + "alt_echo.txt")
		await snap("altes_echo_1_steht", around(v(4, 4), 6, 5))
		s.act_step(1)
		await settle()
		s.act_step(1)
		await settle()
		await snap("altes_echo_2_inky_davor", around(v(4, 4), 6, 5))
		s.act_step(1)
		await settle()
		await snap("altes_echo_3_inky_darauf", around(v(4, 4), 6, 5))
		await open_path(FIX + "alt_echo_punkt.txt")
		await snap("altes_echo_auf_pinselpunkt_kein_strich", around(v(5, 4), 8, 5))
		await open_path(FIX + "alt_echo.txt")
		for i in 3:
			s.act_step(1)
			await settle()
		await snap("altes_echo_nah", around(v(4, 3), 3, 2.4))

	if all or args.has("kopf"):
		await open_path(FIX + "alt_echo.txt")
		for i in 3:
			s.act_step(1)
			await settle()
		s.old_echo_no(v(4, 4))
		for i in 4:
			await wait(0.07)
			await snap("kopfschuetteln_%d" % (i + 1), around(v(3, 4), 5, 4))
		await snap("kopfschuetteln_meldung")

	if all or args.has("tod"):
		await open_path(FIX + "tod.txt")
		await snap("tod_0_vor", around(v(3, 4), 6, 5))
		s.act_walk([["m", 1], ["m", 1]])
		for i in 9:
			await wait(0.1)
			await snap("tod_tusche_%d" % (i + 1), around(v(3, 4), 5, 4))

	if all or args.has("neustart"):
		await open_path(FIX + "tod.txt")
		s.act_walk([["m", 1]])
		await settle()
		s.restart_level()
		for i in 5:
			await snap("neustart_%d" % (i + 1), around(v(1, 4), 5, 4))
			await wait(0.08)

	if all or args.has("traene"):
		await open_path(FIX + "tod.txt")
		await snap("traene_im_raum", around(v(2, 2), 5, 4))
		await open_path(FIX + "tod.txt", 3)
		await snap("fetzen_zum_vergleich_welt3", around(v(2, 2), 5, 4))

	if all or args.has("hell"):
		for n in [1, 4, 8, 12]:
			await open_path(LEVELS + "w05_%02d.level" % n, 0)
			await snap("helligkeit_level_%02d" % n)
		await open_path(LEVELS + "w05_13.level", 0)
		await snap("helligkeit_bonus_13")
		await open_path(FIX + "offenes_blatt.txt")
		await snap("helligkeit_offenes_blatt")

	if all or args.has("bild"):
		gs.wipe()
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		gs.map_pos = {"world": 5, "level": "w05_01"}
		await wait(1.0)
		await snap("levelauswahl_leer_unten")
		fill_picture(14)
		for id: String in (load("res://scripts/puzzle/level_catalog.gd") as GDScript).path_ids(5):
			if id <= "w05_06":
				gs.complete_level(id, true, false)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.0)
		await snap("levelauswahl_halb_unten")
		var sc = current_scene.scroll
		sc.scroll_vertical = sc.limit() * 0.5
		await wait(0.4)
		await snap("levelauswahl_halb_mitte")
		sc.scroll_vertical = 0.0
		await wait(0.4)
		await snap("levelauswahl_halb_oben")
		gs.wipe()
		gs.map_pos = {"world": 5, "level": "w05_12"}
		fill_picture()
		for id: String in (load("res://scripts/puzzle/level_catalog.gd") as GDScript).path_ids(5):
			gs.complete_level(id, true, true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.0)
		sc = current_scene.scroll
		for k in [1.0, 0.66, 0.33, 0.0]:
			sc.scroll_vertical = sc.limit() * k
			await wait(0.3)
			await snap("levelauswahl_voll_%d" % int(round((1.0 - k) * 100)))

	if all or args.has("ende"):
		gs.wipe()
		fill_picture()
		var ES: GDScript = load("res://scripts/ui/end_scroll.gd")
		var holder := Node.new()
		root.add_child(holder)
		var e = ES.new()
		holder.add_child(e)
		e.start(root.get_visible_rect().size)
		await wait(1.3)
		await snap("ende_1_bild_unten")
		e.clock = 16.0
		await wait(0.3)
		await snap("ende_2_bild_mitte_abspann")
		e.clock = 31.0
		await wait(0.3)
		await snap("ende_3_bild_oben")
		e.advance()
		await wait(1.3)
		await snap("ende_4_leeres_blatt")
		await wait(0.3)
		await snap("ende_5_strich_beginnt")
		await wait(0.5)
		await snap("ende_6_strich_mitte")
		await wait(1.0)
		await snap("ende_7_strich_fertig")
		holder.queue_free()

	if all or args.has("blatt"):
		await open_path(FIX + "offenes_blatt.txt")
		await snap("offenes_blatt_leer")
		s.act_throw(v(3, 8))
		await settle()
		s.act_step(1)
		await settle()
		await snap("offenes_blatt_mit_strich")

	if all or args.has("karten"):
		await open_path(FIX + "alt_echo.txt")
		for i in 2:
			s.act_step(1)
			await settle()
		await card("altes_echo", v(4, 4), 5.4, Vector2(-0.2, -0.3))
		await open_path(FIX + "offenes_blatt.txt")
		s.act_throw(v(3, 8))
		await settle()
		s.act_step(1)
		await settle()
		await card("offenes_blatt", v(5, 7), 11.0, Vector2(0, -1.4))

	if args.has("raeume"):
		for id in ["w05_02_02", "w05_04_03", "w05_07_01", "w05_12_01", "w05_12_02", "w05_12_03", "w05_12_04", "w05_12_05", "w05_13_03"]:
			await open_room(id)
			var img: Image = await grab()
			img.save_png(ProjectSettings.globalize_path("res://../docs/screenshots/t5/raeume/" + id + ".png"))
			print("Bild: ", id)

	if args.has("karten_echt"):
		await open_room("w05_12_05")
		var sol: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
		var acts: Array = sol["w05_12_05"]["actions"]
		for a: Array in acts.slice(0, acts.size() - 1):
			await do_action(a)
		await wait(1.0)
		await snap("offenes_blatt_echt_voll")
		await card("offenes_blatt", Vector2i(7, 7), 6.0, Vector2(0.0, 0.0))

	if args.has("durchspielen"):
		gs.wipe()
		gs.settings["reduce_motion"] = false
		var sol2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
		var catalog2: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		var mscript: GDScript = load("res://scripts/puzzle/level_manifest.gd")
		var lvl_ids: PackedStringArray = catalog2.path_ids(5)
		# Der Bonus (w05_13) vor dem Abschluss: Der Abschluss löst das Ende aus.
		var order2 := PackedStringArray()
		for l in lvl_ids:
			if l != "w05_13" and l != "w05_12":
				order2.append(l)
		order2.append("w05_13")
		order2.append("w05_12")
		var played := 0
		for lid in order2:
			var m2 = mscript.load_from_file(catalog2.path_for(lid))
			cls.theme_override_world = 0
			cls.next_level_path = catalog2.path_for(lid)
			gs.clear_run(lid)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await wait(0.8)
			s = current_scene
			s.hud.hide_notes()
			for rid: String in m2.room_ids:
				var e: Dictionary = sol2[rid]
				var acts2: Array = e.get("drop_actions", e["actions"])
				for a: Array in acts2:
					await do_action(a)
				await wait(0.3)
				await idle_scene()
				played += 1
			print("Level gespielt: ", lid, " (Räume bisher ", played, ")")
			if lid == "w05_12":
				break
		print("Räume gespielt: ", played, " Bild-Räume: ", gs.picture_rooms().size())
		# Das Ende läuft jetzt in der Szene (EndScroll im letzten Raum)
		var es = s.end_scroll
		print("EndScroll gestartet: ", es != null)
		if es != null:
			await wait(1.5)
			await snap("ende_echt_1_bild_unten")
			es.clock = 16.0
			await wait(0.4)
			await snap("ende_echt_2_bild_abspann")
			es.clock = 31.0
			await wait(0.4)
			await snap("ende_echt_3_bild_oben")
			es.advance()
			await wait(8.0)
			await snap("ende_echt_4_leeres_blatt_strich")
		for lid2 in lvl_ids:
			gs.complete_level(lid2, true, true)
		gs.map_pos = {"world": 5, "level": "w05_12"}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.2)
		var canvas = current_scene.canvas
		var vp2 := SubViewport.new()
		vp2.size = Vector2i(canvas.size)
		vp2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp2)
		canvas.get_parent().remove_child(canvas)
		vp2.add_child(canvas)
		canvas.position = Vector2.ZERO
		await wait(0.6)
		await RenderingServer.frame_post_draw
		var whole := vp2.get_texture().get_image()
		print("Levelauswahl ganz: ", whole.get_size())
		whole.save_png(OUT + "levelauswahl_ganz.png")
		whole.save_png(ProjectSettings.globalize_path("res://../docs/screenshots/t5/bild_fertig.png"))
		whole.save_png(ProjectSettings.globalize_path("res://../docs/screenshots/t5/welt5/bild_fertig.png"))
		var sm := whole.duplicate()
		sm.resize(maxi(1, whole.get_width() / 3), maxi(1, whole.get_height() / 3), Image.INTERPOLATE_LANCZOS)
		sm.save_png(OUT + "levelauswahl_ganz_klein.png")

	if all or args.has("fertig"):
		gs.wipe()
		var n := fill_picture()
		print("Räume gemalt: ", n)
		var vp := SubViewport.new()
		vp.size = Vector2i(1290, 7098)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var PS: GDScript = load("res://scripts/ui/picture_sheet.gd")
		var sheet = PS.new()
		vp.add_child(sheet)
		sheet.base_alpha = 1.0
		sheet.setup(1290.0)
		await wait(0.5)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(OUT + "bild_fertig.png")
		if doc_too:
			img.save_png(DOC + "bild_fertig.png")
		var small := img.duplicate()
		small.resize(430, 1233, Image.INTERPOLATE_LANCZOS)
		small.save_png(OUT + "bild_fertig_klein.png")
		print("Bild: bild_fertig")
		vp.queue_free()

	cls.theme_override_world = 0
	quit(0)
