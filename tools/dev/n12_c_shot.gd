extends "res://../tools/dev/n9_e_base.gd"

## Lauf N12, Strang C: Belegbilder und Messungen. 9:16 (1080 x 1920), JPG q88.
##   export APPDATA="C:\dev\Inkarus\build\n12\c\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n12_c_shot.gd -- --out=<ABSOLUTER Ordner> [--teil=dunkel|szene|bambus|strich|loesch]

const SIZE := Vector2i(1080, 1920)
const DIR := "res://../build/n12/c/rooms/"
var out := ""
var teil := "alle"

func _init() -> void:
	_run()

func save_jpg(img: Image, name: String) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	save_jpg(img, name)
	print("Bild ", name, " ", img.get_size())
	return img

## Ausschnitt um eine Raumzelle in 2-facher Größe (Zellen: Breite x Höhe des Ausschnitts).
func crop2(img: Image, center_room: Vector2, cells: Vector2, name: String) -> void:
	var k := float(SIZE.x) / 720.0
	var c: Vector2 = room().get_global_transform() * center_room * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - half, half * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(SIZE.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(SIZE.y) - r.size.y)
	var cr := img.get_region(Rect2i(r))
	cr.resize(cr.get_width() * 2, cr.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	cr.convert(Image.FORMAT_RGB8)
	cr.save_jpg("%s/%s.jpg" % [out, name], 0.88)

## Drei (oder mehr) Bilder nebeneinander, auf zusammen 1620 x 960 verkleinert (je Bild 9:16 auf 540 x 960).
func sheet(imgs: Array, name: String) -> void:
	var w := 540 if imgs.size() <= 3 else int(1620.0 / float(imgs.size()))
	var h := int(round(float(w) * 16.0 / 9.0))
	var sh := Image.create(w * imgs.size(), h, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		sh.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	sh.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name, " ", sh.get_size())

func open_text(name: String, text: String, world: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	gs.notes = {}
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

const BIG := "# name: Gross\n# par: 0\n# ink: 2\n# dark: 2\n#d......d#\n#........#\n#........#\n#..dd....#\n#.dddd...#\n#.d.dd...#\n#.d.....E#\n#......d.#\n#.d..ddd.#\n#..S...dd#\n##########\n"

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--teil="):
			teil = a.substr(7)
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	prepare("n12_c_shot")
	root.size = SIZE
	if teil in ["alle", "dunkel"]:
		await _dunkel()
	if teil in ["alle", "bambus"]:
		await _bambus()
	if teil in ["alle", "strich"]:
		await _strich()
	if teil in ["alle", "loesch"]:
		await _loesch()
	if teil in ["alle", "szene"]:
		await _szene()
	quit()

func _dunkel() -> void:
	await open_text("gross", BIG, 4)
	await wait(1.0)
	var img := await shot("dunkel_ganz")
	var dl = room().dark_layer
	print("DARK cells=", dl.dark_cells().size(), " bakes=", dl.field.bakes if dl.field != null else -1)
	crop2(img, room().grid.cell_center(Vector2i(3, 4)), Vector2(5.0, 3.0), "dunkel_rand_2x")

func _bambus() -> void:
	var rid := "w05_08_01"
	await open_real(rid)
	var y: Vector2i = find_all("Y")[0]
	var bam = room().paper_at(y)
	var s = PR.initial_state(room().data)
	s.bamboo[y] = 3
	bam.refresh(s, true)
	bam._set_awake(true, true)
	await wait(0.5)
	var img := await shot("bambus_drei_abschnitte")
	crop2(img, room().grid.cell_center(y) + Vector2(0, -72.0), Vector2(3.0, 5.0), "bambus_drei_abschnitte_2x")
	# Wachsen: Anfang, Mitte, Ende (neuer Abschnitt, dann Blatt)
	s.bamboo[y] = 0
	bam.refresh(s, true)
	await wait(0.3)
	var a := await shot("bambus_wachsen_0")
	s.bamboo[y] = 3
	bam.refresh(s, false)
	var frames := []
	for i in 40:
		await process_frame
		if bam._shown > 1.4 and bam._shown < 2.0 and frames.size() == 0:
			frames.append(await shot("bambus_wachsen_1"))
		if bam.leaf_open(0) > 0.3 and bam.leaf_open(0) < 0.8 and frames.size() == 1:
			frames.append(await shot("bambus_wachsen_2"))
	await wait(0.6)
	var c := await shot("bambus_wachsen_3")
	var all: Array = [a]
	all.append_array(frames)
	all.append(c)
	sheet(all, "bambus_wachsen_vier_phasen")

func _strich() -> void:
	var rid := "w05_01_01"
	await open_real(rid)
	await play_until(rid, func(s): return not s.strokes.is_empty())
	await wait(0.8)
	var img := await shot("pinselstrich_waagrecht")
	var sh: Dictionary = room().stroke_layer.shown()
	if not sh.is_empty():
		var owner: Vector2i = sh.keys()[0]
		var cells: Array = sh[owner]
		crop2(img, room().grid.cell_center(cells[cells.size() / 2]), Vector2(6.0, 3.0), "pinselstrich_waagrecht_2x")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	await open_text("strich_hoch", "# name: Hoch\n# par: 0\n# ink: 1\n########\n#E.....#\n#......#\n#......#\n#n.....#\n#S.....#\n########\n", 5)
	var up := find_all("n")
	scene.act_throw(up[0])
	await settle()
	await wait(0.8)
	img = await shot("pinselstrich_senkrecht")
	crop2(img, room().grid.cell_center(up[0] + Vector2i(0, -2)), Vector2(3.0, 5.0), "pinselstrich_senkrecht_2x")

func _loesch() -> void:
	await open_text_file("res://../tools/dev/fixtures_t1/loeschblatt.txt", 4)
	var p = room().paper_at(Vector2i(3, 2))
	var a := await shot("loeschblatt_0_vor_dem_wurf")
	scene.act_throw(Vector2i(3, 2))
	var mid: Image = null
	var frames := 0
	while (scene._busy or room()._echo_pending()) and frames < 600:
		await process_frame
		frames += 1
		if mid == null and room()._echo_pending() and frames > 8:
			mid = await shot("loeschblatt_1_im_flug_noch_hell")
			print("FLUG bound=", p.bound())
	await wait(0.4)
	var b := await shot("loeschblatt_2_nach_der_landung_dunkel")
	print("LANDUNG bound=", p.bound())
	sheet([a, mid if mid != null else a, b], "loeschblatt_vor_flug_nach_landung")

func open_text_file(path: String, world: int) -> void:
	gs.notes = {}
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.8)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

func _szene() -> void:
	var SS: GDScript = load("res://scripts/puzzle/silent_scene.gd")
	SS.enabled = true
	gs.scenes = {}
	var rid := "w04_12_05"
	await open_real(rid)
	var actions: Array = solutions[rid]["actions"]
	for i in actions.size() - 1:
		await act(actions[i])
	var before := await shot("szene_0_vor_dem_dunkel")
	scene.act_step(int(actions[actions.size() - 1][1]))
	var node: Node = null
	while node == null:
		await process_frame
		node = scene.get_node_or_null("DarkEndScene")
	var p0: Vector2 = node._p0
	var imgs: Array = []
	var names := ["ruhig", "tropfen_haengt", "aufprall", "licht_waechst"]
	var DES: GDScript = load("res://scripts/puzzle/dark_end_scene.gd")
	var targets := [0.3, DES.T_CALM + 1.9, DES.T_CALM + DES.T_FLOW + node._fall + 0.12, DES.T_CALM + DES.T_FLOW + node._fall + 0.35 + 1.0]
	for i in targets.size():
		while is_instance_valid(node) and node.t < float(targets[i]):
			await process_frame
		imgs.append(await shot("szene_%d_%s" % [i + 1, names[i]]))
	while is_instance_valid(node) and not node.finished:
		await process_frame
	await wait(0.2)
	var ende := await shot("szene_5_ende_licht_vorbei")
	crop2(imgs[1], p0 + Vector2(0, 14), Vector2(3.0, 2.0), "szene_tropfen_haengt_2x")
	crop2(imgs[2], p0 + Vector2(0, 20), Vector2(3.0, 2.0), "szene_aufprall_2x")
	# fünf Bilder: ruhig, Tropfen hängt, Aufprall, Licht wächst, Ende
	sheet([imgs[0], imgs[1], imgs[2], imgs[3], ende], "szene_letzter_raum_welt4_fuenf_bilder")
	# Nahaufnahme des hängenden Tropfens
