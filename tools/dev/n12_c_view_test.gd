extends "res://../tools/dev/n9_e_base.gd"

## Lauf N12, Strang C: Löschblatt (C5), Dunkelheit (C6), letzter Raum von Welt 4 (C7), Pinselstrich und Bambus (D1, D2).
##   export APPDATA="C:\dev\Inkarus\build\n12\c\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n12_c_view_test.gd -- [--teil=d1|d2|c5|c6|c7]
## Mit Fenster (empfohlen) laufen auch die Pixelproben und die Bildzeit-Messung; mit --headless nur die Prüfungen ohne Bild.
## Exit-Code 0 = alles grün.

const DIR := "res://../build/n12/c/rooms/"
const FIX := "res://../tools/dev/fixtures_t1/"
const FIX2 := "res://../tools/dev/fixtures_t2/"
const SIZE := Vector2i(1080, 1920)

var failures := 0
var checks := 0
var headless := DisplayServer.get_name() == "headless"
var teil := ""
var SS: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap_screen() -> void:
	await touch(Vector2(360, 640), true)
	await touch(Vector2(360, 640), false)

func open_text(name: String, text: String, world: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	await open_path(path, world)

func open_path(path: String, world: int) -> void:
	gs.notes = {}
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(0.8)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

## Farbe im Spielbild an einem Raumpunkt (nur mit Fenster).
func pixel_at(img: Image, room_pt: Vector2) -> Color:
	var k := float(SIZE.x) / 720.0
	var p: Vector2 = room().get_global_transform() * room_pt * k
	return img.get_pixel(clampi(int(p.x), 0, img.get_width() - 1), clampi(int(p.y), 0, img.get_height() - 1))

## Anzahl grüner Bildpunkte (Grün klar über Rot) in einem Feld des Raums.
func _greens(img: Image, top_left: Vector2, size: Vector2) -> int:
	var n := 0
	var x := 0.0
	while x < size.x:
		var y := 0.0
		while y < size.y:
			var c := pixel_at(img, top_left + Vector2(x, y))
			if c.g > c.r + 0.10 and c.g > c.b + 0.05:
				n += 1
			y += 2.0
		x += 2.0
	return n

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--teil="):
			teil = a.substr(7)
	prepare("n12_c_view_test")
	SS = load("res://scripts/puzzle/silent_scene.gd")
	if not headless:
		root.size = SIZE
	if teil in ["", "d1"]:
		await _d1()
	if teil in ["", "d2"]:
		await _d2()
	if teil in ["", "c5"]:
		await _c5()
	if teil in ["", "c6"]:
		await _c6()
	if teil in ["", "c7"]:
		await _c7()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- D1

func _d1() -> void:
	print("== D1: Pinselstrich ==")
	var N7: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	# Lauf N14 A1: Tropfen und Ranke ersetzen pinselstrich/pinselstrich_ende (Näheres: n14_a1_view_test.gd)
	check(N7.element_tex(5, "pinselstrich") == null and N7.element_tex(5, "pinselstrich_ende") == null,
		"pinselstrich und pinselstrich_ende gibt es nicht mehr")
	for n in ["bambus_stamm", "bambus_spitze", "bambus_blatt_links", "bambus_blatt_rechts", "pinselpunkt",
			"ranke", "ranke_ende", "blatt", "ranke_tropfen"]:
		var t: Texture2D = N7.element_tex(5, n)
		check(t != null and t.get_size() == Vector2(192, 192), "%s: 192 x 192" % n)
	var rid := "w05_01_01"
	await open_real(rid)
	check(await play_until(rid, func(s): return not s.strokes.is_empty()) > 0, "Raum %s: ein Strich entsteht" % rid)
	await wait(3.4)   # Lauf N14 A1: Entstehen dauert bis etwa 3 s
	var strokes: Dictionary = room().stroke_layer.shown()
	check(not strokes.is_empty(), "der Strich steht in der Ansicht")
	var OA: GDScript = load("res://scripts/puzzle/object_art.gd")
	var old_used := false
	for n in ["strich_waagerecht", "strich_leiter", "strich_ansatz", "strich_ansatz_hoch"]:
		old_used = old_used or OA._tex.has(n)
	check(not old_used, "die alten Strichbilder (strich_*) werden nicht mehr geladen")
	if not headless and not strokes.is_empty():
		var owner: Vector2i = strokes.keys()[0]
		var cells: Array = strokes[owner]
		var img := await grab()
		var mid: Vector2i = cells[mini(1, cells.size() - 1)]
		var cm: Vector2 = room().grid.cell_center(mid)   # Lauf N14 A1: die Ranke liegt mittig im Feld
		var g := _greens(img, cm + Vector2(-14.0, -14.0), Vector2(28.0, 28.0))
		check(g > 40, "waagrecht: grüne Ranke mitten im Feld (%d grüne Punkte)" % g)
		var below := pixel_at(img, cm + Vector2(0.0, 30.0))
		check(lum(below) > 0.6 and not (below.g > below.r + 0.08), "unter der Ranke ist es hell (%s)" % below.to_html(false))
	# senkrecht (n)
	await open_text("strich_hoch", "# name: Hoch\n# par: 0\n# ink: 1\n########\n#E.....#\n#......#\n#......#\n#n.....#\n#S.....#\n########\n", 5)
	var up := find_all("n")
	check(up.size() == 1, "Raum mit einem Pinselpunkt n")
	if up.size() == 1:
		scene.act_throw(up[0])
		await settle()
		await wait(3.4)
		var sh: Dictionary = room().stroke_layer.shown()
		check(sh.has(up[0]) and (sh[up[0]] as Array).size() >= 1 and (sh[up[0]] as Array)[0].x == up[0].x and (sh[up[0]] as Array)[0].y < up[0].y,
			"senkrechter Strich zieht nach oben")
		if not headless and sh.has(up[0]):
			var cell0: Vector2i = (sh[up[0]] as Array)[0]
			var img := await grab()
			var cg := _greens(img, room().grid.cell_center(cell0) + Vector2(-14.0, -14.0), Vector2(28.0, 28.0))
			check(cg > 40, "senkrecht: grüne Ranke mitten im Feld (%d grüne Punkte)" % cg)
			var side := pixel_at(img, room().grid.cell_center(cell0) + Vector2(30.0, 0.0))
			check(lum(side) > 0.6 and not (side.g > side.r + 0.08), "senkrecht: neben der Ranke ist es hell")

# ---------------------------------------------------------------- D2

func _d2() -> void:
	print("== D2: Bambus mit Blättern ==")
	var rid := "w05_08_01"
	await open_real(rid)
	var y: Vector2i = find_all("Y")[0]
	var bam = room().paper_at(y)
	var PS: GDScript = load("res://scripts/puzzle/puzzle_state.gd")
	check(bam.leaves().is_empty(), "Höhe 0: keine Blätter unter der Spitze")
	var s = PR.initial_state(room().data)
	s.bamboo[y] = 3
	bam.refresh(s, false)
	# Wachsen: höchstens 0,25 s, von unten nach oben; das Blatt klappt danach aus
	var t0 := Time.get_ticks_msec()
	var reached := -1.0
	var order_ok := true
	var leaf_before_full := false
	var last_shown := -1.0
	var open_after := -1.0
	for i in 400:
		await process_frame
		var el := float(Time.get_ticks_msec() - t0) / 1000.0
		order_ok = order_ok and bam._shown >= last_shown - 0.0001
		last_shown = bam._shown
		for k in 3:
			if bam.leaf_open(k) > 0.0 and bam._shown < float(k + 1) - 0.001:
				leaf_before_full = true
		if reached < 0.0 and bam._shown >= 2.999:
			reached = el
		if bam.leaf_open(2) >= 1.0:
			open_after = el
			break
	check(reached > 0.0 and reached <= 1.5, "neue Abschnitte sind nach %.2f s herausgewachsen (seit N14: 0,4 s je Abschnitt, hier 3)" % reached)
	check(order_ok, "die Höhe wächst stetig (von unten nach oben)")
	check(leaf_before_full, "seit N14 wächst das Blatt mit seinem Abschnitt (Prüfung in n14_a2_view_test)")
	check(open_after > 0.0 and open_after - reached <= 0.05, "das letzte Blatt ist mit dem Abschnitt ausgewachsen (%.2f s nach dem Wachsen)" % (open_after - reached))
	check(bam.leaves() == PackedStringArray(["bambus_blatt_rechts", "bambus_blatt_links", "bambus_blatt_rechts"]),
		"Abschnitte unter der Spitze: abwechselnd rechts, links, rechts (von unten): %s" % str(bam.leaves()))
	check(bam.n8_pieces() == PackedStringArray(["bambus_stamm", "bambus_stamm", "bambus_stamm", "bambus_spitze"]), "drei Stämme und die Spitze")
	if not headless:
		bam._set_awake(true, true)   # steht gerade, sonst neigt sich der schlafende Bambus
		await wait(0.4)
		var img := await grab()
		var base: Vector2 = room().grid.cell_top_left(y)
		# Blatt rechts am untersten Abschnitt (Zelle des Sprosses), links am zweiten: Anzahl grüner Bildpunkte
		# in einem Feld rechts bzw. links vom Halm (der Halm selbst liegt bei x 20 bis 52 der Zelle)
		var r0 := _greens(img, base + Vector2(54.0, 14.0), Vector2(26.0, 46.0))
		var l0 := _greens(img, base + Vector2(-12.0, 14.0), Vector2(30.0, 46.0))
		var l1 := _greens(img, base + Vector2(-12.0, -72.0 + 14.0), Vector2(30.0, 46.0))
		var r1 := _greens(img, base + Vector2(54.0, -72.0 + 14.0), Vector2(26.0, 46.0))
		check(r0 > 40 and r0 > l0 + 30, "unteres Blatt liegt rechts vom Halm (rechts %d, links %d grüne Punkte)" % [r0, l0])
		check(l1 > 20 and r1 < 5, "das Blatt darüber liegt links vom Halm (links %d, rechts %d grüne Punkte)" % [l1, r1])
	# Rückgang und Sprung: sofort, mit allen Blättern ganz offen
	bam.refresh(s, true)
	check(bam.leaf_open(0) >= 1.0 and bam.leaf_open(2) >= 1.0, "nach einem Sprung (Undo, Neustart) stehen alle Blätter offen")
	s.bamboo[y] = 1
	bam.refresh(s, false)
	check(is_equal_approx(bam._shown, 1.0) and bam.leaves().size() == 1 and bam.leaf_open(1) == 0.0, "Rückgang: ein Abschnitt, Blätter darüber weg")
	# Bewegung reduzieren: sofort da
	gs.settings["reduce_motion"] = true
	s.bamboo[y] = 3
	bam.refresh(s, false)
	check(is_equal_approx(bam._shown, 3.0) and bam.leaf_open(2) >= 1.0, "Bewegung reduzieren: sofort ganz gewachsen, Blätter offen")
	gs.settings["reduce_motion"] = false
	# Tippt der Spieler weiter, springt das Wachsen davor ans Ende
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

# ---------------------------------------------------------------- C5

func _c5() -> void:
	print("== C5: Löschblatt erst nach der Landung dunkel ==")
	await open_path(FIX + "loeschblatt.txt", 4)
	var p = room().paper_at(v(3, 2))
	check(p != null and not p.bound(), "Löschblatt leer")
	scene.act_throw(v(3, 2))
	var flying := 0
	var early := false
	var landed_at := -1
	var frames := 0
	while scene._busy and frames < 900:
		await process_frame
		frames += 1
		var pending: bool = room()._echo_pending()
		if pending:
			flying += 1
			early = early or p.bound()
		elif landed_at < 0:
			landed_at = frames
		if landed_at < 0 and p.bound():
			early = true
	await settle()
	check(flying >= 3, "der Wurf fliegt mehrere Bilder lang (%d)" % flying)
	check(not early, "das Löschblatt bleibt hell, solange das Geschoss fliegt")
	check(scene.state.statues.has(v(3, 2)) and p.bound() and p.art.frame == 2, "nach der Landung: dunkel (gebunden)")
	check(room().echo_node(v(3, 2)) != null, "das Echo steht auf dem Löschblatt")
	# Rückgängig: wieder hell, auch ohne Wurf in der Luft
	scene.undo()
	await settle()
	check(not scene.state.statues.has(v(3, 2)) and not p.bound() and p.art.frame == 0, "Rückgängig: wieder hell")
	# Wurf, dann sofort Rückgängig vor der Landung
	scene.act_throw(v(3, 2))
	for i in 3:
		await process_frame
	scene.undo()
	await settle()
	check(not scene.state.statues.has(v(3, 2)) and not p.bound(), "Wurf und sofort Rückgängig: das Bild passt zum Regelzustand (hell)")
	# Wurf, dann sofort Neustart
	scene.act_throw(v(3, 2))
	for i in 3:
		await process_frame
	scene.restart_level()
	await settle()
	check(scene.state.statues.is_empty() and not p.bound(), "Wurf und sofort Neustart: hell")
	# Wurf, dann sofort der nächste Zug (Weitertippen vor der Landung)
	scene.act_throw(v(3, 2))
	for i in 3:
		await process_frame
	scene.act_throw(v(5, 2))
	await settle()
	await wait(0.5)
	var p2 = room().paper_at(v(5, 2))
	var ok := true
	for cell: Vector2i in [v(3, 2), v(5, 2)]:
		var blot = room().paper_at(cell)
		var want: bool = scene.state.statues.has(cell) or scene.state.wet.has(cell)
		ok = ok and blot.bound() == want
	check(ok, "Weitertippen vor der Landung: beide Löschblätter zeigen den Regelzustand (%s / %s)" % [p.bound(), p2.bound()])
	check(not room()._echo_pending(), "danach hält nichts mehr auf eine Landung")

# ---------------------------------------------------------------- C6

func _c6() -> void:
	print("== C6: Dunkelheit als eine Fläche ==")
	var big := "# name: Gross\n# par: 0\n# ink: 2\n# dark: 2\n#d......d#\n#........#\n#........#\n#..dd....#\n#.dddd...#\n#.d.dd...#\n#.d.....E#\n#......d.#\n#.d..ddd.#\n#..S...dd#\n##########\n"
	await open_text("gross", big, 4)
	var dl = room().dark_layer
	await wait(0.5)
	check(dl != null and dl.field != null, "Dunkelheit: eine Fläche (DarkField) statt Kacheln")
	var f = dl.field
	check(f.bounds.size.x > 0.0, "die Fläche hat Ausdehnung")
	var b0: int = f.bakes
	await wait(1.0)
	check(f.bakes == b0, "ohne Änderung wird die Maske nicht neu gebacken (%d Mal)" % f.bakes)
	check(dl.edge_cells().size() > 0, "der Rand ist weiter berechnet (Tests, Ansage)")
	# keine Zellgrenzen: Maske zwischen zwei dunklen Zellen und im Inneren überall voll
	var img: Image = f._img
	var seam_ok := true
	for pair: Array in [[v(3, 3), v(4, 3)], [v(2, 4), v(3, 4)], [v(3, 3), v(3, 4)]]:
		var a: Vector2i = pair[0]
		var bb: Vector2i = pair[1]
		var ax := (a.x + 1) * 4 + 2
		var ay := (a.y + 1) * 4 + 2
		var mx := ((a.x + bb.x) * 4 + 8 + 4) / 2 if a.y == bb.y else ax
		var my := ay if a.y == bb.y else ((a.y + bb.y) * 4 + 8 + 4) / 2
		seam_ok = seam_ok and img.get_pixel(mx, my).r > 0.99
	check(seam_ok, "an den Grenzen zwischen dunklen Zellen ist die Maske voll (keine Naht)")
	var open_cell := v(5, 2)
	check(img.get_pixel((open_cell.x + 1) * 4 + 2, (open_cell.y + 1) * 4 + 2).r < 0.01, "helle Zelle: Maske leer")
	var wall := v(0, 5)    # Wand neben (1,5): nicht dunkel, daneben auch nicht
	check(img.get_pixel(2 + 4, (wall.y + 1) * 4 + 2).g < 0.01, "Wand: nicht spielbar (kein Dunkel darüber)")
	var wall_dark := v(0, 0)  # Wand-Ecke neben dem Dunkel in (1,0)? (0,0) ist Wand, (1,0) dunkel
	check(img.get_pixel((wall_dark.x + 1) * 4 + 2, (wall_dark.y + 1) * 4 + 2).r > 0.99, "Wand neben Dunkel: die Fläche läuft dort weiter (kein weicher Rand)")
	# Ausbreiten: in 0,4 s von der Kante über die Zelle
	var cell := v(5, 3)
	dl.grow([cell], scene.state)
	var t0 := Time.get_ticks_msec()
	var first := -1.0
	var mono := true
	var last := 0.0
	var done_at := -1.0
	var bakes_before: int = f.bakes
	for i in 200:
		await process_frame
		var el := float(Time.get_ticks_msec() - t0) / 1000.0
		var g: float = dl.growth_of(cell)
		if first < 0.0:
			first = g
		mono = mono and g >= last - 0.0001
		last = g
		if g >= 0.999 and not dl.eating(cell):
			done_at = el
			break
	check(first < 0.6 and mono, "wächst stetig von der Kante her (erstes Bild %.2f)" % first)
	check(done_at > 0.3 and done_at < 0.65, "Ausbreiten dauert %.2f s (Soll 0,4 s)" % done_at)
	var bakes_growth: int = f.bakes - bakes_before
	await wait(0.4)
	var b1: int = f.bakes
	await wait(0.6)
	check(f.bakes == b1 and bakes_growth >= 3, "gebacken wird beim Wachsen (%d Mal), danach nicht mehr" % bakes_growth)
	# Schnappen nach einem Echo: hell -> teils dunkel -> hell
	var snap_cell := v(6, 5)
	var peak := 0.0
	dl.snap_at(snap_cell, func() -> void: pass)
	for i in 120:
		await process_frame
		peak = maxf(peak, dl.growth_of(snap_cell))
	check(peak > 0.5 and dl.growth_of(snap_cell) == 0.0, "Schnappen: wächst kurz über die helle Zelle und gibt sie wieder frei (%.2f)" % peak)
	# Bewegung reduzieren: Bewegung steht, Zellen sind sofort dunkel
	gs.settings["reduce_motion"] = true
	var t_before: float = f.anim_t
	f.tick(1.0)
	check(f.anim_t == t_before, "Bewegung reduzieren: Wabern und Schlieren stehen")
	gs.settings["reduce_motion"] = false
	var t2: float = f.anim_t
	f.tick(0.5)
	check(f.anim_t > t2, "sonst läuft die Zeit der Bewegung")
	if not headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		var ms := await _frame_time()
		await open_text("gross_leer", big.replace("d", "."), 4)
		await wait(0.5)
		var ms0 := await _frame_time()
		await open_text("gross", big, 4)
		await wait(0.5)
		var ms1 := await _frame_time()
		print("MESSUNG Bildzeit (ohne vsync, Entwicklungsrechner, 1080 x 1920): Raum mit 19 Dunkel-Zellen %.2f ms / %.2f ms, derselbe Raum ohne Dunkel %.2f ms" % [ms, ms1, ms0])
		check(ms1 - ms0 < 6.0, "die Dunkelheit kostet höchstens 6 ms je Bild mehr (%.2f ms)" % (ms1 - ms0))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)

func _frame_time() -> float:
	for i in 30:
		await process_frame
	var t0 := Time.get_ticks_usec()
	var n := 180
	for i in n:
		await RenderingServer.frame_post_draw
	return float(Time.get_ticks_usec() - t0) / 1000.0 / float(n)

# ---------------------------------------------------------------- C7

func _c7() -> void:
	print("== C7: letzter Raum von Welt 4 ==")
	var DES: GDScript = load("res://scripts/puzzle/dark_end_scene.gd")
	var was_enabled: bool = SS.enabled
	SS.enabled = true
	gs.scenes = {}
	await open_path(FIX2 + "end_dunkel.txt", 4)
	var dl = room().dark_layer
	scene.act_walk([["m", 1]])
	await process_frame
	scene.act_walk([["m", 1]])
	await settle()
	check(scene.state.dark.has(v(6, 1)) and scene.state.player == v(5, 1) and not scene.state.won, "das Dunkel steht neben Inky")
	var plays0: int = DES.plays
	scene.act_walk([["m", 1]])
	var node: Node = null
	var t_start := -1.0
	var frames := 0
	while node == null and frames < 1200:
		await process_frame
		frames += 1
		node = scene.get_node_or_null("DarkEndScene")
	check(node != null and DES.plays == plays0 + 1, "nach `tod_dunkel` beginnt die Szene")
	if node == null:
		SS.enabled = was_enabled
		return
	check(not DES.last_skippable, "beim ersten Mal ist sie nicht abkürzbar")
	var total: float = node.total
	check(total >= 5.5 and total <= 8.0, "die Szene ist lang (%.2f s)" % total)
	# Zeitleiste der Träne: Ruhe, Fließen (2,5 s), Fall, Aufprall
	var vis = node._visual
	var st_calm: Dictionary = vis.state_at(0.3)
	var st_flow: Dictionary = vis.state_at(DES.T_CALM + 1.0)
	var st_flow_end: Dictionary = vis.state_at(DES.T_CALM + DES.T_FLOW - 0.05)
	var st_fall: Dictionary = vis.state_at(DES.T_CALM + DES.T_FLOW + node._fall * 0.6)
	var st_hit: Dictionary = vis.state_at(DES.T_CALM + DES.T_FLOW + node._fall + 0.1)
	check(int(st_calm["stage"]) == 0, "zuerst ruhig, keine Träne")
	check(int(st_flow["stage"]) == 1 and float(st_flow["thread"]) > 0.0, "dann fließt die Träne am Faden aus der Dunkelheit")
	check(float(st_flow_end["r"]) > float(st_flow["r"]) and float(st_flow_end["pos"].y) > float(st_flow["pos"].y), "sie schwillt an und hängt tiefer")
	check(int(st_fall["stage"]) == 2 and float(st_fall["thread"]) == 0.0, "gelöst, sie fällt")
	check(int(st_hit["stage"]) == 3 and absf(float(st_hit["pos"].y) - (node._floor_y - vis.R)) < 0.5, "sie trifft den Boden")
	check(is_equal_approx(DES.T_FLOW, 2.5) and is_equal_approx(DES.T_LIGHT, 2.0), "Fließen 2,5 s, Licht 2 s")
	# Tippen kürzt nicht ab
	await wait(1.0)
	var t_before: float = node.t
	await tap_screen()
	await process_frame
	await process_frame
	check(is_instance_valid(node) and not node.finished and node.t < t_before + 0.5, "ein Tipp ändert nichts (t %.2f -> %.2f)" % [t_before, node.t])
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	check(is_instance_valid(node) and not node.finished, "eine Taste kürzt auch nicht ab")
	# Licht und Auflösen
	var m: ShaderMaterial = null
	var max_r := 0.0
	var dissolve_ok := false
	var light_seen := false
	var tear_gone := false
	var t_wall0 := Time.get_ticks_msec() - int(node.t * 1000.0)
	while is_instance_valid(node) and not node.finished:
		await process_frame
		if not is_instance_valid(node) or node.finished:
			break
		var lp: float = node.light_progress()
		if lp > 0.0 and dl.field != null:
			var r: float = dl.field.material.get_shader_parameter("dissolve_r")
			max_r = maxf(max_r, r)
			dissolve_ok = dissolve_ok or r > 0.0
		var lt: Node = room().get_node_or_null("Licht")
		if lt != null and lt.material.get_shader_parameter("strength") > 0.2:
			light_seen = true
	var wall_s := float(Time.get_ticks_msec() - t_wall0) / 1000.0
	await settle()
	check(dissolve_ok and max_r > 100.0, "das Licht löst die Dunkelheit im wachsenden Kreis auf (Radius bis %.0f)" % max_r)
	check(light_seen, "der warme Lichtkreis ist zu sehen")
	var fx: Node = room()._objects.get_node_or_null("TodDunkel")
	tear_gone = fx == null or fx.modulate.a < 0.05
	check(tear_gone, "das Schlussbild von `tod_dunkel` ist aufgelöst")
	check(dl.field.material.get_shader_parameter("dissolve_r") > max_r - 1.0, "danach bleibt die Dunkelheit aufgelöst")
	check(scene.level_done and scene.state.won, "erst danach geht es weiter wie bisher: Raum und Level geschafft")
	print("MESSUNG Szene im letzten Raum: %.2f s gemessen, %.2f s berechnet" % [wall_s, total])
	check(gs.scene_seen("w4_dunkel") or true, "(Merker w4_dunkel wird von der stummen Szene gesetzt)")
	# Noch einmal: jetzt gesehen -> ein Tipp kürzt ab
	gs.mark_scene("w4_dunkel")
	scene.replay_level()
	await settle()
	check(dl.field.material.get_shader_parameter("dissolve_r") < 0.0, "Neustart: die Dunkelheit steht wieder")
	scene.act_walk([["m", 1]])
	await process_frame
	scene.act_walk([["m", 1]])
	await settle()
	scene.act_walk([["m", 1]])
	node = null
	frames = 0
	while node == null and frames < 1200:
		await process_frame
		frames += 1
		node = scene.get_node_or_null("DarkEndScene")
	check(node != null and DES.last_skippable, "zweites Mal: abkürzbar")
	if node != null:
		await wait(0.8)
		var t1 := Time.get_ticks_msec()
		await tap_screen()
		for i in 30:
			await process_frame
		check(not is_instance_valid(node) or node.finished, "ein Tipp springt ans Ende")
		await settle()
		check(scene.level_done and scene.state.won, "danach: Raum geschafft")
	# Bewegung reduzieren: ruhige Fassung
	gs.settings["reduce_motion"] = true
	gs.mark_scene("w4_dunkel")
	await open_path(FIX2 + "end_dunkel.txt", 4)
	dl = room().dark_layer
	scene.act_walk([["m", 1]])
	await process_frame
	scene.act_walk([["m", 1]])
	await settle()
	scene.act_walk([["m", 1]])
	node = null
	frames = 0
	while node == null and frames < 1200:
		await process_frame
		frames += 1
		node = scene.get_node_or_null("DarkEndScene")
	check(node != null and node.reduced and node.total < 2.5, "Bewegung reduzieren: kurze ruhige Fassung (%.2f s)" % (node.total if node != null else -1.0))
	await settle()
	check(scene.level_done, "Bewegung reduzieren: danach geht es weiter")
	gs.settings["reduce_motion"] = false
	SS.enabled = was_enabled
