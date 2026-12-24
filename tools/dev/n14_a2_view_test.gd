extends SceneTree

## Lauf N14, Strang a2: Bambus mit Blättern (A2), nasse Echos gleich groß (A3), neuer Koi (A4), gefüllter Sand (C).
## Eigenständig (kein Verweis auf res://../), läuft im Editor und aus dem Export-Paket; Räume werden über das ganze
## Level geöffnet, die Zustände (Echos, Sand, Bambus) werden gesetzt, nicht aus Lösungen gespielt.
##   export APPDATA="C:\dev\Inkarus\build\n14\a2\appdata" INKARUS_LANG=de
##   Editor: godot --resolution 1080x1920 --path game --script res://../tools/dev/n14_a2_view_test.gd [-- <Bilderordner>]
##   Export: godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n14_a2_view_test.gd [-- <Bilderordner>]
## Mit Bilderordner entstehen die Belegbilder (9:16, JPG). Exit-Code 0 = alles grün.

const SIZE := Vector2i(1080, 1920)
const CS := 72.0

var failures := 0
var checks := 0
var out := ""
var gs: Node
var scene: Node
var cls: GDScript
var PR: GDScript
var LC: GDScript
var FB: GDScript
var ES: GDScript
var SK: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

func room() -> Node:
	return scene.current_room()

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func save(img: Image, name: String) -> void:
	if out == "":
		return
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("  Bild ", name, " ", rgb.get_size())

func shot(name: String) -> Image:
	var img := await grab()
	save(img, name)
	return img

## Nebeneinander, je 540 x 960.
func sheet(imgs: Array, name: String) -> void:
	if out == "":
		return
	var sh := Image.create(540 * imgs.size(), 960, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		im.resize(540, 960, Image.INTERPOLATE_LANCZOS)
		sh.blit_rect(im, Rect2i(0, 0, 540, 960), Vector2i(i * 540, 0))
	sh.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("  Bild ", name, " ", sh.get_size())

## Raum `rid` (w05_06_01) über das ganze Level öffnen: Level starten, zum Raum gehen.
func open_in_level(rid: String) -> void:
	gs.notes = {}
	var lid := rid.substr(0, 6)
	var idx := int(rid.substr(7, 2)) - 1
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	if idx > 0:
		scene._enter_room(idx)
		scene.apply_camera(idx)
		scene.backdrop.jump()
		scene._place_player()
	await wait(1.2)
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

func find_all(ch: String) -> Array[Vector2i]:
	var d = room().data
	var res: Array[Vector2i] = []
	for y in d.rows:
		for x in d.cols:
			if d.at(Vector2i(x, y)) == ch:
				res.append(Vector2i(x, y))
	return res

## Ausschnitt um eine Raumzelle, `cells` Zellen breit und hoch, auf 540 x 540.
func crop_cell(img: Image, cell: Vector2i, cells: float) -> Image:
	var k := float(SIZE.x) / 720.0
	var c: Vector2 = room().get_global_transform() * room().grid.cell_center(cell) * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(SIZE.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(SIZE.y) - r.size.y)
	var cr := img.get_region(Rect2i(r))
	cr.convert(Image.FORMAT_RGB8)
	cr.resize(540, 540, Image.INTERPOLATE_LANCZOS)
	return cr

func strip_of(imgs: Array, name: String) -> void:
	if out == "":
		return
	var sh := Image.create(540 * imgs.size(), 540, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		sh.blit_rect(imgs[i], Rect2i(0, 0, 540, 540), Vector2i(i * 540, 0))
	sh.save_jpg("%s/%s.jpg" % [out, name], 0.9)
	print("  Bild ", name, " ", sh.get_size())

func _run() -> void:
	await process_frame
	create_timer(600).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "user://n14-a2-test.save"
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	FB = load("res://scripts/puzzle/figure_bounds.gd")
	ES = load("res://scripts/puzzle/echo_sprite.gd")
	SK = load("res://scripts/universally/skins.gd")
	root.size = SIZE
	await _bambus()
	await _echos()
	await _koi()
	await _sand()
	gs.wipe()
	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures, " (", checks, " Prüfungen)")
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- A2

func _bambus() -> void:
	print("== A2: Bambus mit Blättern ==")
	await open_in_level("w05_08_01")
	var y: Vector2i = find_all("Y")[0]
	var bam = room().paper_at(y)
	var s = PR.initial_state(room().data)
	bam._set_awake(true, true)   # steht gerade
	check(bam.leaves().is_empty(), "Höhe 0: keine Blätter")
	s.bamboo[y] = 3
	bam.refresh(s, false)
	# 0,4 s je Abschnitt, nacheinander: Blatt k wächst erst, wenn Blatt k-1 ganz gewachsen ist
	var t0 := Time.get_ticks_msec()
	var done_at := [-1.0, -1.0, -1.0]
	var started := [-1.0, -1.0, -1.0]
	var order_ok := true
	var half: Image = null
	var full: Image = null
	for i in 600:
		await process_frame
		var el := float(Time.get_ticks_msec() - t0) / 1000.0
		for k in 3:
			var lo: float = bam.leaf_open(k)
			if lo > 0.0 and started[k] < 0.0:
				started[k] = el
			if lo >= 1.0 and done_at[k] < 0.0:
				done_at[k] = el
			if k > 0 and lo > 0.0 and bam.leaf_open(k - 1) < 0.999:
				order_ok = false
		if half == null and bam.leaf_open(1) > 0.35 and bam.leaf_open(1) < 0.65:
			half = await grab()
		if done_at[2] >= 0.0:
			break
	check(order_ok, "die Blätter wachsen nacheinander von unten nach oben")
	check(done_at[0] > 0.3 and done_at[0] < 0.55, "unterstes Blatt ist nach %.2f s gewachsen (Soll 0,4 s)" % done_at[0])
	check(done_at[2] > 1.1 and done_at[2] < 1.45, "drittes Blatt ist nach %.2f s gewachsen (Soll 3 x 0,4 s = 1,2 s)" % done_at[2])
	check(done_at[1] - done_at[0] > 0.3 and done_at[1] - done_at[0] < 0.5, "zweites Blatt braucht %.2f s nach dem ersten (Soll 0,4 s)" % (done_at[1] - done_at[0]))
	check(bam.leaves() == PackedStringArray(["bambus_blatt_rechts", "bambus_blatt_links", "bambus_blatt_rechts"]),
		"ein Blatt je Feld, unten rechts, dann abwechselnd: %s" % str(bam.leaves()))
	await wait(0.5)
	full = await shot("bambus_ganz_gewachsen")
	if half != null:
		save(half, "bambus_halb_gewachsen")
		strip_of([crop_cell(half, y + Vector2i(0, -1), 5.0), crop_cell(full, y + Vector2i(0, -1), 5.0)], "bambus_halb_und_ganz_nah")
		sheet([half, full], "bambus_halb_und_ganz")
	check(half != null, "ein Bild mitten im Wachsen aufgenommen")
	# Sprung (Undo, Neustart): sofort alle Blätter da
	s.bamboo[y] = 0
	bam.refresh(s, true)
	s.bamboo[y] = 3
	bam.refresh(s, true)
	check(bam.leaf_open(0) >= 1.0 and bam.leaf_open(2) >= 1.0 and bam.leaves().size() == 3, "nach einem Sprung stehen alle Blätter")
	# Rückgang
	s.bamboo[y] = 1
	bam.refresh(s, false)
	check(bam.leaves().size() == 1 and bam.leaf_open(1) == 0.0, "Rückgang: ein Abschnitt, Blätter darüber weg")
	# Bewegung reduzieren: sofort
	gs.settings["reduce_motion"] = true
	s.bamboo[y] = 3
	bam.refresh(s, false)
	check(is_equal_approx(bam._shown, 3.0) and bam.leaf_open(2) >= 1.0, "Bewegung reduzieren: sofort ganz gewachsen, alle Blätter da")
	gs.settings["reduce_motion"] = false
	# neues Wachsen beendet das vorige
	s.bamboo[y] = 0
	bam.refresh(s, true)
	s.bamboo[y] = 2
	bam.refresh(s, false)
	await process_frame
	s.bamboo[y] = 3
	bam.refresh(s, false)
	check(bam._shown >= 2.0 - 0.001, "ein neues Wachsen beendet das vorige sofort (Höhe %.2f)" % bam._shown)
	await wait(0.6)
	check(is_equal_approx(bam._shown, 3.0), "am Ende steht die richtige Höhe")

# ---------------------------------------------------------------- A3

## Sichtbare Höhe und Breite eines Echos.
func echo_size(e: Node) -> Vector2:
	var r: Rect2 = FB.echo(e, Transform2D.IDENTITY)
	return r.size

func _echos() -> void:
	print("== A3: nasse Echos gleich groß ==")
	# Einzeln, in jedem Skin: trocken, nass, nass im Regenraum
	await open_in_level("w04_03_01")
	var worst := 0.0
	var worst_id := ""
	var n := 0
	SK.all_free = true
	var old_skin = gs.setting("skin")
	for id: String in SK.ids():
		SK.select(id)
		var sz := {}
		for mode in ["trocken", "nass", "regen"]:
			var e = ES.make(1)
			root.add_child(e)
			e.position = Vector2(360, 600)
			if mode == "regen":
				e.set_rain(3)
			e.settle(mode != "trocken")
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			sz[mode] = echo_size(e)
			e.queue_free()
		var d: float = absf(sz["regen"].y - sz["trocken"].y)
		var dw: float = absf(sz["regen"].x - sz["trocken"].x)
		n += 1
		if maxf(d, dw) > worst:
			worst = maxf(d, dw)
			worst_id = id
	check(worst <= 3.0, "nasses Echo im Regenraum: in %d Skins höchstens %.1f px Abweichung von Breite/Höhe des trockenen Echos (%s)" % [n, worst, worst_id])
	SK.select(str(old_skin) if old_skin != null else "schwarz")
	gs.set_setting("skin", old_skin if old_skin != null else "schwarz")
	# im Raum: ein trockenes und ein nasses Echo nebeneinander
	await open_in_level("w04_03_01")
	var rv = room()
	var s = PR.initial_state(rv.data)
	var floor_cells: Array[Vector2i] = []
	for yy in rv.data.rows:
		for xx in rv.data.cols:
			var c := Vector2i(xx, yy)
			if rv.data.at(c) == "." and rv.data.at(c + Vector2i.DOWN) == "#" and c != s.player:
				floor_cells.append(c)
	check(floor_cells.size() >= 2, "zwei freie Bodenzellen im Raum")
	if floor_cells.size() >= 2:
		s.statues[floor_cells[0]] = true
		s.wet[floor_cells[1]] = 3
		rv._snap = true
		rv.refresh_elements(s)
		rv.sync_objects(s, false)
		await wait(0.6)
		var dry = null
		var wetn = null
		for k: String in rv._obj_nodes:
			var en := rv._obj_nodes[k] as Node
			if en != null and en.get_class() != "" and en.has_method("rain_wet"):
				if en.get_meta("cell") == floor_cells[0]:
					dry = en
				if en.get_meta("cell") == floor_cells[1]:
					wetn = en
		check(dry != null and wetn != null, "trockenes und nasses Echo stehen im Raum")
		if dry != null and wetn != null:
			check(wetn.rain_wet(), "das nasse Echo zeigt die nasse Gestalt des Regenraums")
			var a: Vector2 = echo_size(dry)
			var b: Vector2 = echo_size(wetn)
			check(absf(a.y - b.y) <= 3.0 and absf(a.x - b.x) <= 3.0,
				"im Raum: trocken %.1f x %.1f, nass %.1f x %.1f px" % [a.x, a.y, b.x, b.y])
			var img := await shot("nasses_echo_neben_normalem_echo")
			var mid: Vector2i = floor_cells[0] if floor_cells[0].x < floor_cells[1].x else floor_cells[1]
			save(crop_cell(img, mid + Vector2i(0, 0), 4.0), "nasses_echo_neben_normalem_echo_nah")

# ---------------------------------------------------------------- A4

func PA_WATERLINE() -> float:
	return (load("res://scripts/puzzle/paper_art.gd") as GDScript).get_script_constant_map()["WATERLINE_N7"]

func _koi() -> void:
	print("== A4: neuer Koi ==")
	await open_in_level("w05_06_01")
	var kn: Array = room().koi_nodes()
	check(not kn.is_empty(), "der Raum hat einen Koi")
	if kn.is_empty():
		return
	var k = kn[0]
	var pic = k.pic
	check(pic != null, "Welt 5: der neue Koi (KoiPic) ist da")
	if pic == null:
		return
	check(pic._strip != null and pic._strip.get_size() == Vector2(1536, 192), "koi_schwimmen.png: 8 Bilder zu 192 x 192")
	check(pic._still != null and pic._still.get_size() == Vector2(192, 192), "koi.png: 192 x 192")
	check(not k.art.is_inside_tree(), "der alte Koi (StripSprite) wird nicht mehr gezeigt")
	# Lauf N15 A6: ganz im Wasser, dafür 0,9-mal das 128er Feld (vorher 1,5-mal)
	var r_k: float = CS / 128.0 * pic.SIZE_K
	check(is_equal_approx(pic.SIZE_K, 0.9), "0,9-mal so groß wie das 128er Feld (%.4f px je Bildpunkt)" % r_k)
	# Schleife: 10 Bilder/s, 8 Bilder
	var seen := {}
	var changes := 0
	var last := -1
	var t0 := Time.get_ticks_msec()
	var min_y := 99.0
	var max_y := -99.0
	var y_t: Array = []
	while Time.get_ticks_msec() - t0 < 2600:
		await process_frame
		var f: int = pic.frame_now()
		seen[f] = true
		if f != last:
			changes += 1
			last = f
		min_y = minf(min_y, pic.position.y)
		max_y = maxf(max_y, pic.position.y)
		y_t.append([float(Time.get_ticks_msec() - t0) / 1000.0, pic.position.y])
	var rate := float(changes) / 2.6
	check(seen.size() == 8, "alle 8 Bilder laufen in der Schleife (%d gesehen)" % seen.size())
	check(rate > 8.0 and rate < 12.0, "Schleife mit etwa 10 Bildern/s (%.1f)" % rate)
	check(max_y <= 3.05 and min_y >= -3.05 and max_y - min_y > 5.0, "hebt und senkt sich um +-3 px (von %.2f bis %.2f)" % [min_y, max_y])
	# Periode 2,4 s: gleicher Wert nach 2,4 s
	var y0: float = (y_t[10] as Array)[1]
	var t10: float = (y_t[10] as Array)[0]
	var best := 99.0
	for p: Array in y_t:
		if absf(float(p[0]) - (t10 + 2.4)) < 0.02:
			best = minf(best, absf(float(p[1]) - y0))
	check(best < 0.4, "Schwingung dauert 2,4 s (Abweichung nach 2,4 s: %.2f px)" % best)
	# Spiegelung: nach links gespiegelt
	k.face(-1, true)
	check(pic.scale.x < 0.0, "schwimmt er nach links, ist das Bild gespiegelt")
	k.face(1, true)
	check(pic.scale.x > 0.0, "schwimmt er nach rechts, ist das Bild unverändert")
	# Lauf N15 A6: der höchste Punkt liegt auch ganz oben im Auf und Ab 4 px unter der Wasserlinie
	var top_line: float = PA_WATERLINE() + pic.UNDER_LINE + pic.BOB
	check(is_equal_approx(top_line - pic.BOB - PA_WATERLINE(), 4.0), "höchster Punkt 4 px unter der Wasserlinie")
	# Zwei Schwimmphasen als Bilder
	var f0: int = pic.frame_now()
	var img_a := await grab()
	var guard := 0
	while pic.frame_now() != (f0 + 4) % 8 and guard < 200:
		await process_frame
		guard += 1
	var img_b := await grab()
	var cell: Vector2i = k.cell
	save(img_a, "koi_phase_a")
	save(img_b, "koi_phase_b")
	strip_of([crop_cell(img_a, cell, 3.0), crop_cell(img_b, cell, 3.0)], "koi_zwei_phasen_nah")
	sheet([img_a, img_b], "koi_zwei_phasen")
	# Bewegung reduzieren: still, Bild koi.png
	gs.settings["reduce_motion"] = true
	await process_frame
	await process_frame
	check(pic.frame_now() == 0 and is_equal_approx(pic.position.y, 0.0), "Bewegung reduzieren: Bild steht still, kein Heben und Senken")
	gs.settings["reduce_motion"] = false
	# Trefferfläche und Regel unberührt: Koi-Zustand kommt aus den Regeln
	check(room().koi_nodes().size() == room().data.start_koi.size(), "ein Koi je Koi-Zelle laut Regeln")

# ---------------------------------------------------------------- Sand

func _sand_check(rv: Node, label: String, expect_world_path: String) -> void:
	var cells := find_all_in(rv, "a")
	var s = PR.initial_state(rv.data)
	for c in cells:
		s.filled[c] = true
	var bad := 0
	var checked := 0
	# 1. frisch gefüllt (mit Animation), 2. Sprung (Undo/Redo, Neustart), 3. leer und wieder gefüllt
	for mode in ["frisch", "sprung", "wieder"]:
		if mode == "wieder":
			var empty = PR.initial_state(rv.data)
			for run in rv._runs:
				run.refresh(empty, true)
		for run in rv._runs:
			if run.kind != "a":
				continue
			run.refresh(s, mode != "frisch")
		await process_frame
		for run in rv._runs:
			if run.kind != "a":
				continue
			for c in run.cells:
				var sp = run._spr[c]
				checked += 1
				var p: String = sp.n7_tex().resource_path if sp.n7_tex() != null else ""
				if not (sp.n7_name_jetzt() == "sand_fest" and not sp.n7_unter and p.ends_with(expect_world_path)):
					bad += 1
					print("   schlecht: ", label, " ", mode, " ", c, " n7=", sp.n7, " name=", sp.n7_name_jetzt(), " unter=", sp.n7_unter, " pfad=", p)
	check(bad == 0 and checked > 0, "%s: %d Sandzellen, alle zeigen sand_fest (%s) in jedem Zustand" % [label, checked, expect_world_path])

func find_all_in(rv: Node, ch: String) -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for y in rv.data.rows:
		for x in rv.data.cols:
			if rv.data.at(Vector2i(x, y)) == ch:
				res.append(Vector2i(x, y))
	return res

func _sand() -> void:
	print("== Gefüllter Sand ==")
	var rooms := [["w02_11_01", "Welt 2 (erster Raum)"], ["w02_01_03", "Welt 2 (dritter Raum eines Levels, nach Raumwechsel)"], ["w03_03_02", "Welt 3 (Origami)"]]
	for r: Array in rooms:
		await open_in_level(r[0])
		var rv = room()
		await _sand_check(rv, str(r[1]), "welt2/sand_fest.png")
		# das Bild: alle Sandzellen als gefüllt zeigen
		var s = PR.initial_state(rv.data)
		for c in find_all_in(rv, "a"):
			s.filled[c] = true
		rv._snap = true
		rv.refresh_elements(s)
		await wait(0.5)
		var img := await shot("sand_fest_" + str(r[0]))
		var cells := find_all_in(rv, "a")
		if not cells.is_empty():
			save(crop_cell(img, cells[0], 4.0), "sand_fest_" + str(r[0]) + "_nah")
	# Welt 2 mit der Optik anderer Welten (Raumkopf `# skin:`): überall dasselbe Bild
	for look in [1, 3, 4, 5]:
		var cls_scene := cls
		var text := "# name: Sand skin%d\n# par: 0\n# ink: 2\n# skin: %d\n##########\n#S..a..aE#\n##########\n" % [look, look]
		var path := "user://n14_sand_skin%d.txt" % look
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			check(false, "Testraum schreiben")
			continue
		f.store_string(text)
		f.close()
		gs.notes = {}
		cls.set("theme_override_world", 2)
		cls.set("next_level_path", path)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		scene = current_scene
		scene.hud.hide_notes()
		await settle()
		await _sand_check(room(), "Welt 2 mit Optik %d" % look, "welt2/sand_fest.png")
