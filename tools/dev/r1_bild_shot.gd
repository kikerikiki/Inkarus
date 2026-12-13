extends SceneTree

## Bilder zu Lauf R1, Teil C: das Bild von Welt 5 „Neuer Morgen“ (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\r1b\appdata"   (immer davor, nie Kikis Spielstand)
##   godot --path game --script res://../tools/dev/r1_bild_shot.gd -- [durchspielen] [ende] [vergleich]
## Ergebnis: docs/screenshots/r1/bild5/
##   durchspielen = alle 41 Räume über die echte Szene (Siegeslogik) mit den gespeicherten
##                  Lösungen (mit Tropfen/Träne, wo es eine zweite Lösung gibt); nach jedem Level die
##                  echte Levelauswahl und das ganze Blatt (14 Stände von leer bis fertig mit Licht),
##                  das Einmalen nach Level 4 in Einzelbildern
##   ende         = das Ende (Bild, Abspann, leeres Blatt, erster Strich)
##   vergleich    = das fertige Bild aus den 41 Stücken (ohne Lichter) als 1290 x 4400, zum Vergleich
##                  mit neuer_morgen_fertig.png (tools/dev/bild_vergleich.py misst die Abweichung)
## Ohne Auswahl alle Abschnitte.

const DOC := "res://../docs/screenshots/r1/bild5/"
const SOLUTIONS := "res://../tools/dev/solutions.json"
const SAVE := "res://../build/r1b/shot.save"

var gs: Node
var cls: GDScript
var WM: GDScript
var PS: GDScript
var s: Node

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func save(img: Image, name: String) -> void:
	img.save_png(ProjectSettings.globalize_path(DOC + name + ".png"))
	print("Bild: ", name, " ", img.get_size())

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func snap(name: String) -> void:
	var img := await grab()
	save(img, name)

func idle_scene() -> void:
	for i in 1800:
		await process_frame
		if not s._busy and not s._transitioning:
			break
	await wait(0.05)

func do_action(a: Array) -> void:
	match a[0]:
		"m": s.act_step(int(a[1]))
		"c": s.act_walk([["c", int(a[1])]])
		"t": s.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": s.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await process_frame
	await idle_scene()

func unlock5() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

## Das ganze Blatt der Levelauswahl (Papier, Stücke, Knoten, Sterne) als ein Bild.
func whole_sheet(name: String) -> void:
	var canvas = s.canvas
	var vp := SubViewport.new()
	vp.size = Vector2i(canvas.size)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var old_parent: Node = canvas.get_parent()
	var sc = s.scroll
	sc.content = null     # MapScroll setzt sonst die Lage des Blatts nach (Scrollstand)
	old_parent.remove_child(canvas)
	vp.add_child(canvas)
	canvas.position = Vector2.ZERO
	await wait(0.4)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	save(img, name)
	vp.remove_child(canvas)
	old_parent.add_child(canvas)
	sc.content = canvas
	sc.scroll_vertical = sc.scroll_vertical
	vp.queue_free()

func open_map() -> void:
	gs.map_pos = {"world": 5, "level": "w05_01"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.2)
	s = current_scene

func play_level(lid: String, solutions: Dictionary) -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var path: String = catalog.path_for(lid)
	var m = load("res://scripts/puzzle/level_manifest.gd").load_from_file(path)
	gs.save_run(lid, 0, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	s = current_scene
	s.hud.hide_notes()
	for rid: String in m.room_ids:
		var e: Dictionary = solutions[rid]
		var acts: Array = e.get("drop_actions", e["actions"])
		s.hud.hide_notes()
		for a: Array in acts:
			await do_action(a)
		await wait(0.3)
		await idle_scene()
		if lid == "w05_12" and rid == m.room_ids[m.room_ids.size() - 1]:
			break
	for i in 120:
		if s.level_done:
			break
		await wait(0.1)

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/r1b"))
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	WM = load("res://scripts/ui/world_map.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	var all := true
	for a in OS.get_cmdline_user_args():
		if a in ["durchspielen", "ende", "vergleich"]:
			all = false
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(720, 1280)
	var solutions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))

	if all or args.has("durchspielen"):
		gs.wipe()
		gs.settings["reduce_motion"] = false
		unlock5()
		await open_map()
		await snap("00_leer_levelauswahl")
		await whole_sheet("00_leer_blatt")
		var n := 0
		for lid in ["w05_01", "w05_02", "w05_03", "w05_04", "w05_05", "w05_06", "w05_07", "w05_08",
				"w05_09", "w05_10", "w05_11", "w05_12", "w05_13"]:
			n += 1
			var before: Array = gs.star_flags(lid)
			await play_level(lid, solutions)
			print("Level gespielt: ", lid, " Tropfen: ", gs.star_flags(lid)[2], " Stücke: ", gs.piece_ids().size())
			WM.pending_result = {"id": lid, "before": before, "secret_new": false}
			gs.map_pos = {"world": 5, "level": lid}
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(0.15)
			s = current_scene
			if lid == "w05_04":
				# das Einmalen in Einzelbildern
				for i in range(1, 8):
					await wait(0.25)
					await snap("einmalen_lv04_%02d" % i)
			await wait(3.0)
			for i in 300:
				if not s.canvas.sheet.painting:
					break
				await wait(0.1)
			await wait(0.6)
			await snap("%02d_levelauswahl_nach_%s" % [n, lid])
			await whole_sheet("%02d_blatt_nach_%s" % [n, lid])
			cls.theme_override_world = 0

	if all or args.has("ende"):
		gs.wipe()
		gs.settings["reduce_motion"] = false
		for lid in ["w05_01", "w05_02", "w05_03", "w05_04", "w05_05", "w05_06", "w05_07", "w05_08", "w05_09",
				"w05_10", "w05_11", "w05_12"]:
			gs.complete_level(lid, true, lid != "w05_12" and lid != "w05_11")
		var ES: GDScript = load("res://scripts/ui/end_scroll.gd")
		var holder := Node.new()
		root.add_child(holder)
		var es = ES.new()
		holder.add_child(es)
		es.start(root.get_visible_rect().size)
		await wait(1.5)
		await snap("ende_1_bild_unten")
		es.clock = 10.6
		await wait(0.3)
		await snap("ende_2_bild_mitte_abspann")
		es.clock = 31.4
		await wait(0.3)
		await snap("ende_3_bild_oben")
		es.advance()
		await wait(1.5)
		await snap("ende_4_leeres_blatt")
		es.advance()
		await wait(8.0)
		await snap("ende_5_erster_strich")
		holder.queue_free()

	if all or args.has("vergleich"):
		gs.wipe()
		var vp := SubViewport.new()
		vp.size = Vector2i(1290, 4400)
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sheet: Node2D = PS.new()
		vp.add_child(sheet)
		sheet.use_override = true
		sheet.override_pieces = PS.piece_order()
		sheet.setup(1290.0)
		sheet.load_all_now()
		await wait(0.8)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		save(img, "vergleich_fertig_aus_stuecken")
		# dasselbe ohne Vorzeichnung: nur die Stücke auf Papier
		sheet.show_base = false
		sheet.queue_redraw()
		await wait(0.4)
		await RenderingServer.frame_post_draw
		save(vp.get_texture().get_image(), "vergleich_fertig_ohne_vorzeichnung")
		vp.queue_free()

	cls.theme_override_world = 0
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit(0)
