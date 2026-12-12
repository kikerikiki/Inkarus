extends SceneTree

## Bilder zu Lauf T6, Teil C: das Bild von Welt 5 (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/t6_bild_shot.gd -- [beispiel] [levelauswahl] [durchspielen] [ende]
## Ergebnis: docs/screenshots/t6/bild5/
##   beispiel      = striche_w05.json (Testdaten der Regie) im Spiel gemalt, neben dem Beispiel
##   levelauswahl  = die echte Levelauswahl mit den Testdaten (Knoten, Blatt)
##   durchspielen  = alle 41 Räume über die echte Szene (Siegeslogik) mit den gespeicherten
##                   Lösungen, danach das fertige Bild, die Levelauswahl und das Ende

const DOC := "res://../docs/screenshots/t6/bild5/"
const SAMPLE := "res://../tools/dev/fixtures_t6/striche_w05.json"
const EXAMPLE := "res://../tools/dev/fixtures_t6/bild_v2_beispiel.jpg"
const SOLUTIONS := "res://../tools/dev/solutions.json"

var gs: Node
var cls: GDScript
var s: Node
var PS: GDScript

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

func load_sample() -> void:
	var sample: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAMPLE))
	for id: String in sample:
		var e: Dictionary = sample[id]
		gs.picture[id] = {"weg": e["weg"], "echos": e["echos"], "striche": e["striche"], "tropfen": e["tropfen"]}

## Das ganze Blatt als Bild (1290 breit), über einen SubViewport.
func sheet_image() -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(1290, 7098)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet = PS.new()
	vp.add_child(sheet)
	sheet.base_alpha = 0.25
	sheet.setup(1290.0)
	for i in 600:
		await process_frame
		if sheet.baker != null and sheet.baker.done:
			break
	await wait(0.5)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img

func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var all := args.is_empty()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOC))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t6-bild-shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 960)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")

	if all or args.has("beispiel"):
		gs.wipe()
		load_sample()
		var img := await sheet_image()
		save(img, "bild_aus_testdaten")
		var ex := Image.load_from_file(ProjectSettings.globalize_path(EXAMPLE))
		var h := 2576
		var a := ex.duplicate()
		a.resize(int(float(a.get_width()) * h / a.get_height()), h, Image.INTERPOLATE_LANCZOS)
		var b := img.duplicate()
		b.resize(int(float(b.get_width()) * h / b.get_height()), h, Image.INTERPOLATE_LANCZOS)
		var both := Image.create(a.get_width() + b.get_width() + 20, h, false, Image.FORMAT_RGB8)
		both.fill(Color(0.5, 0.5, 0.5))
		both.blend_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
		both.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 20, 0))
		save(both, "beispiel_vergleich")
		# Ausschnitte in voller Auflösung: Beispiel und Spiel nebeneinander
		for part in [["unten", 6000], ["mitte", 3300], ["oben", 300]]:
			var y: int = part[1]
			var r := Rect2i(0, y, 1290, 900)
			var ca := ex.get_region(r)
			var cb := img.get_region(r)
			var pair := Image.create(1290 * 2 + 20, 900, false, Image.FORMAT_RGB8)
			pair.fill(Color(0.5, 0.5, 0.5))
			pair.blend_rect(ca, Rect2i(Vector2i.ZERO, ca.get_size()), Vector2i.ZERO)
			pair.blend_rect(cb, Rect2i(Vector2i.ZERO, cb.get_size()), Vector2i(1310, 0))
			save(pair, "beispiel_detail_" + part[0])

	if all or args.has("levelauswahl"):
		gs.wipe()
		load_sample()
		var lids: PackedStringArray = (load("res://scripts/puzzle/level_catalog.gd") as GDScript).path_ids(5)
		for id in lids:
			gs.complete_level(id, true, true)
		gs.map_pos = {"world": 5, "level": "w05_12"}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(2.5)
		var sc = current_scene.scroll
		for part in [["oben", 0.0], ["mitte", 0.5], ["unten", 1.0]]:
			sc.scroll_vertical = sc.limit() * float(part[1])
			await wait(0.6)
			save(await grab(), "levelauswahl_" + part[0])

	if args.has("durchspielen"):
		gs.wipe()
		gs.settings["reduce_motion"] = false
		var sol: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
		var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		var mscript: GDScript = load("res://scripts/puzzle/level_manifest.gd")
		var lvl_ids: PackedStringArray = catalog.path_ids(5)
		# der Bonus (w05_13) vor dem Abschluss: Der Abschluss löst das Ende aus
		var order := PackedStringArray()
		for l in lvl_ids:
			if l != "w05_13" and l != "w05_12":
				order.append(l)
		order.append("w05_13")
		order.append("w05_12")
		var played := 0
		for lid in order:
			var m = mscript.load_from_file(catalog.path_for(lid))
			cls.theme_override_world = 0
			cls.next_level_path = catalog.path_for(lid)
			gs.clear_run(lid)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await wait(0.8)
			s = current_scene
			s.hud.hide_notes()
			for rid: String in m.room_ids:
				var e: Dictionary = sol[rid]
				for a: Array in e.get("drop_actions", e["actions"]):
					await do_action(a)
				await wait(0.3)
				await idle_scene()
				played += 1
			print("Level gespielt: ", lid, " (Räume bisher ", played, ")")
			if lid == "w05_12":
				break
		print("Räume gespielt: ", played, " Bild-Räume: ", gs.picture_rooms().size())
		var es = s.end_scroll
		print("EndScroll gestartet: ", es != null)
		if es != null:
			await wait(3.0)
			save(await grab(), "ende_1_bild_unten")
			es.clock = 10.0
			es._set_pan(0.33)
			await wait(0.8)
			save(await grab(), "ende_2_bild_unten_mitte")
			es.clock = 16.0
			es._set_pan(0.55)
			await wait(0.8)
			save(await grab(), "ende_3_bild_mitte_abspann")
			es._set_pan(0.8)
			await wait(0.8)
			save(await grab(), "ende_4_bild_oben_mitte")
			es.clock = 31.0
			es._set_pan(1.0)
			await wait(0.8)
			save(await grab(), "ende_5_bild_oben")
			es.advance()
			await wait(8.0)
			save(await grab(), "ende_6_leeres_blatt_strich")
		# das fertige Bild als Ganzes
		var picture_copy: Dictionary = gs.picture.duplicate(true)
		var full := await sheet_image()
		save(full, "bild_fertig")
		for id2 in lvl_ids:
			gs.complete_level(id2, true, true)
		gs.map_pos = {"world": 5, "level": "w05_12"}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(2.5)
		var sc2 = current_scene.scroll
		for part in [["oben", 0.0], ["mitte", 0.5], ["unten", 1.0]]:
			sc2.scroll_vertical = sc2.limit() * float(part[1])
			await wait(0.6)
			save(await grab(), "bild_fertig_levelauswahl_" + part[0])
		# die gespielten Daten zum Nachprüfen
		var f := FileAccess.open(ProjectSettings.globalize_path("res://../build/t6/bild_gespielt.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(picture_copy))
		f.close()

	cls.theme_override_world = 0
	quit(0)
