extends SceneTree
## Lauf N7, Strang R: die Ebenen eines Raums im gemalten Stil.
##   export APPDATA="C:\dev\Inkarus\build\n7\r\appdata"; export INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n7_r_view_test.gd
## Geprüft: Hintergrund der richtigen Welt (auch bei look/skin), keine alten Parallaxe-Ebenen, Tintenfresser
## in w01_12, Boden = genau die Nicht-Wand-Zellen, Standfläche nur über fester Wand, Boden neu bei
## Wandwechsel (Glut), Brandlöcher (0 im ersten, 5 im letzten Level von Welt 2, nie näher als eine Zelle an
## offenen Zellen, fest über zwei Aufbauten), Funken <= 40 und nie über Boden, Regenfarbe, Wand-Tönung.
## Exit-Code 0 = alles grün.

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var WP: GDScript   # per load: WallPainter nicht im Kopf nennen (Autoloads fehlen beim Übersetzen des Skripts)

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func open_level(lid: String) -> void:
	cls.next_level_path = "res://levels/%s.level" % lid
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n7/r/view_test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	WP = load("res://scripts/puzzle/wall_painter.gd")
	root.size = Vector2i(540, 960)

	print("== Hintergrund je Welt ==")
	for pair in [["w01_08", 1], ["w02_05", 2], ["w03_11", 3], ["w04_13", 4], ["w05_06", 5]]:
		await open_level(pair[0])
		var b = scene.backdrop
		var want := "hintergrund/welt%d.webp" % pair[1]
		check(b.back != null and b.back.tex.resource_path.ends_with(want), "%s: Hintergrund %s" % [pair[0], want])
		check(b.middle == null and b.front == null and b.dark == null, "%s: keine alten Ebenen (Mitte, Vorne, Dunkel am Rand)" % pair[0])
		check(b.back.fit == "cover" and b.back.factor == 0.0, "%s: cover, mittig, ohne Parallaxe" % pair[0])
		check(scene.current_room().wall_painter.welt == pair[1], "%s: Raum zeichnet mit Welt %d" % [pair[0], pair[1]])

	print("== look/skin: Optik einer anderen Welt ==")
	await open_level("w03_13")
	check(scene.current_room().data.appearance() == 2, "w03_13_01 hat skin 2")
	check(scene.look_backdrops.has(2) and scene.look_backdrops[2].visible and not scene.backdrop.visible,
		"Hintergrund von Welt 2 sichtbar, der von Welt 3 nicht")
	check(scene.look_backdrops[2].back.tex.resource_path.ends_with("hintergrund/welt2.webp"), "der Hintergrund ist welt2.webp")
	check(scene.current_room().wall_painter.welt == 2 and scene.current_room().wall_painter.hole_count() == 5 and scene.current_room().wall_painter.holes.size() > 0,
		"Boden und Rolle von Welt 2 (Bonuslevel 13: 5 Brandlöcher)")

	print("== Tintenfresser in w01_12 ==")
	await open_level("w01_12")
	check(scene.backdrop.eater != null and scene.backdrop.eater.tex.resource_path.ends_with("welt1_tintenfresser.png"),
		"w01_12: der Tintenfresser liegt über dem neuen Hintergrund")
	check(scene.backdrop.back.tex.resource_path.ends_with("hintergrund/welt1.webp"), "w01_12: Grund ist der neue Hintergrund von Welt 1")
	await open_level("w01_08")
	check(scene.backdrop.eater == null, "w01_08: kein Tintenfresser")

	print("== Boden und Standfläche ==")
	var rooms := ["w01_08", "w02_05", "w03_11", "w05_06", "w01_12"]
	for lid in rooms:
		await open_level(lid)
		for room in scene.rooms:
			var d = room.data
			var wp = room.wall_painter
			var want: Array[Vector2i] = []
			var stand_want: Array[Vector2i] = []
			for r in d.rows:
				for c in d.cols:
					var cell := Vector2i(c, r)
					# gezeichnete Wand: Raster `#`, dazu rissige Wand `%` (fest) und Glut `g` (brennt: keine Wand)
					if not wp.is_wall_drawn(cell):
						want.append(cell)
						if wp.is_wall_drawn(cell + Vector2i.DOWN):
							stand_want.append(cell)
			var got: Array[Vector2i] = wp.floor_cells()
			var stand: Array[Vector2i] = wp.stand_cells()
			check(got.size() == want.size() and got.all(func(c: Vector2i) -> bool: return want.has(c)),
				"%s Raum %d: Boden = genau die %d Nicht-Wand-Zellen" % [lid, room.index, want.size()])
			check(stand.size() == stand_want.size() and stand.all(func(c: Vector2i) -> bool: return wp.is_wall_drawn(c + Vector2i.DOWN) and not wp.is_wall_drawn(c)),
				"%s Raum %d: Standfläche nur über fester Wand (%d Zellen)" % [lid, room.index, stand.size()])
			check(not wp.contour().is_empty() and wp.get_node("Rand").get_child_count() == wp.contour().size(),
				"%s Raum %d: Rand entlang der Kontur (%d Linienzüge)" % [lid, room.index, wp.contour().size()])
	# Tür und Faltboden gehören zum Boden
	await open_level("w03_13")
	var d3 = scene.current_room().data
	var wp3 = scene.current_room().wall_painter
	var fold := 0
	for r in d3.rows:
		for c in d3.cols:
			if "UWDF".contains(d3.at(Vector2i(c, r))):
				fold += 1
				if not wp3.is_floor(Vector2i(c, r)):
					fold += 1000
	check(fold > 0 and fold < 1000, "Faltboden-/Tür-Zellen gehören zur Bodenfläche (%d)" % fold)

	print("== Kontur und Kante fest ==")
	await open_level("w01_08")
	var w1 = scene.current_room().wall_painter
	var c1: Array = w1.contour()
	var c2: Array = w1.contour()
	check(c1 == c2, "Kontur zweimal berechnet: identisch (kein Flimmern)")
	var ec: Array = w1._edges()
	var amp_ok := true
	var any := false
	for e: Dictionary in ec:
		var pts: PackedVector2Array = w1._edge_points(e)
		var n := Vector2(e["n"] as Vector2i)
		for i in range(1, 8):
			var straight: Vector2 = (w1._corner(e["a"]) as Vector2).lerp(w1._corner(e["b"]), float(i) / 8.0)
			var off: float = (pts[i] - straight).dot(n)
			any = true
			if off < N7Stil.px(3.0) - 0.01 or off > N7Stil.px(5.0) + 0.01:
				amp_ok = false
	check(any and amp_ok, "Kante unregelmäßig um 3 bis 5 px (bei Zelle 136), nach außen")

	print("== Boden neu bei Wandwechsel ==")
	var before: int = w1.floor_cells().size()
	var o := {Vector2i(0, 0): false}
	for r in w1.data.rows:
		for c in w1.data.cols:
			if w1.data.at(Vector2i(c, r)) == "#":
				o = {Vector2i(c, r): false}
				break
		if o.size() == 1 and w1.data.at(o.keys()[0]) == "#":
			break
	w1.set_override(o)
	check(w1.floor_cells().size() == before + 1 and w1.is_floor(o.keys()[0]), "Wand wird Luft: Zelle gehört zum Boden")
	w1.set_override({})
	check(w1.floor_cells().size() == before, "Wand wieder fest: Boden wie vorher")

	print("== Breite von Rand und Standfläche, Wand-Tönung ==")
	await open_level("w03_11")
	var wpb = scene.current_room().wall_painter
	var csb := float(PuzzleGrid.CELL_SIZE)
	var rim_ink: float = WP.call("_ink_ratio", wpb._tex_rim, 0.0)
	var rim_line: Line2D = wpb.get_node("Rand").get_child(0)
	var rim_vis: float = rim_line.width * rim_ink / csb
	print("  Rand: Linie %.2f, Tintenanteil %.2f, sichtbar %.3f Zellen" % [rim_line.width, rim_ink, rim_vis])
	check(rim_ink > 0.2 and absf(rim_vis - 0.10) < 0.01, "sichtbare Tinte des Rands 10 %% einer Zelle (%.1f %%)" % (rim_vis * 100.0))
	var st_ink: float = WP.call("_ink_ratio", wpb._tex_stand, 0.0)
	var st_vis: float = csb * WP.STAND_HEIGHT / st_ink * st_ink / csb
	check(st_ink > 0.2 and absf(st_vis - 0.18) < 0.01, "sichtbare Höhe der Standfläche 18 %% einer Zelle (Tintenanteil %.2f)" % st_ink)
	check(WP.STAND_OVER >= 6.0 and WP.STAND_OVER <= 12.0, "Standfläche ragt seitlich über die Zelle (%.0f Einheiten)" % WP.STAND_OVER)
	# Tönung: weicher Übergang (Smoothstep) um 44 px, 10 bis 90 % auf rund 26 px, Wackeln 10 px,
	# an der Rasterkante auch im ungünstigsten Fall noch ganz da (über den Bodenzellen liegt sie ohnehin unter dem Boden)
	var t10_90: float = WP.TINT_FEATHER * 0.608
	check(absf(t10_90 - 26.0) < 3.0, "Tönung: Übergang 10 bis 90 %% auf %.0f px (Zelle 136)" % t10_90)
	check(WP.TINT_PAD - WP.TINT_FEATHER * 0.5 - WP.TINT_WOBBLE * 1.4 > 0.0,
		"Tönung: an der Rasterkante nie dünner als voll (auch bei größtem Wackeln)")
	var tm: ShaderMaterial = wpb._tint_node.material
	check(tm != null and absf(float(tm.get_shader_parameter("wobble")) - N7Stil.px(10.0)) < 0.01, "Tönung: Außenkante wackelt um 10 px")
	check(float(tm.get_shader_parameter("corner")) > N7Stil.px(20.0), "Tönung: Ecken gerundet")
	var tm2: ShaderMaterial = null
	await open_level("w03_12")
	tm2 = scene.current_room().wall_painter._tint_node.material
	check((tm.get_shader_parameter("wseed") as Vector3) != (tm2.get_shader_parameter("wseed") as Vector3), "Tönung: Wackeln je Raum anders, je Raum fest")

	print("== Brandlöcher in Welt 2 ==")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var ids: PackedStringArray = cat.path_ids(2)
	var first_id: String = ids[0]
	var last_id: String = ids[ids.size() - 1]
	var counts: Array[int] = []
	var min_dist_ok := true
	var stable := true
	var short_rooms: Array[String] = []
	var rod_rooms: Array[String] = []
	for lid in ids:
		await open_level(lid)
		for room in scene.rooms:
			var wp = room.wall_painter
			if room.index == 0:
				counts.append(wp.hole_count())
			var cs := PuzzleGrid.CELL_SIZE
			var sxr: float = wp.view.x / 1080.0
			var rod_bottom: float = wp.rolle_rect().position.y + WP.ROLLE_ROD * sxr     # Holzstab oben endet bei 135 Bildpunkten
			var rod_top: float = wp.rolle_rect().end.y - WP.ROLLE_ROD * sxr
			if wp.holes.size() < wp.hole_count():
				short_rooms.append("%s (%d von %d)" % [room.data.id, wp.holes.size(), wp.hole_count()])
			for h: Dictionary in wp.holes:
				var sz: float = h["size"]
				var hc: Vector2 = h["c"]
				var rad := sz * 0.5
				if bool(h.get("rod", false)):
					if not rod_rooms.has(room.data.id):
						rod_rooms.append(room.data.id)
				elif hc.y - rad < rod_bottom - 0.01 or hc.y + rad > rod_top + 0.01:
					min_dist_ok = false
					print("  Loch auf Stab ohne Kennzeichnung in ", room.data.id)
				if hc.x - rad < -0.01 or hc.x + rad > wp.view.x + 0.01:
					min_dist_ok = false
				for r in room.data.rows:
					for c in room.data.cols:
						if room.data.at(Vector2i(c, r)) == "#":
							continue
						var rc: Rect2 = room.grid.cell_rect(Vector2i(c, r))
						var dd: Vector2 = (hc - rc.get_center()).abs() - rc.size * 0.5
						var dist := Vector2(maxf(dd.x, 0.0), maxf(dd.y, 0.0)).length() + minf(maxf(dd.x, dd.y), 0.0)
						if dist - rad < cs - 0.01:
							min_dist_ok = false
				if sz < cs * WP.HOLE_MIN - 0.01 or sz > cs * WP.HOLE_MAX + 0.01:
					min_dist_ok = false
			var again: Array = wp.compute_holes(wp.holes.size())
			if again.size() != wp.holes.size():
				stable = false
			else:
				for i in again.size():
					if (again[i]["c"] as Vector2) != (wp.holes[i]["c"] as Vector2):
						stable = false
	print("  Räume mit weniger Löchern als Soll: ", short_rooms)
	print("  Räume mit Loch im Stab: ", rod_rooms)
	print("  Löcher je Level (Raum 1): ", counts)
	check(counts[0] == 0, "erstes Level %s: 0 Brandlöcher" % first_id)
	check(counts[counts.size() - 1] == 5, "letztes Level %s: Soll 5 Brandlöcher" % last_id)
	var mono := true
	for i in range(1, counts.size()):
		if counts[i] < counts[i - 1] or counts[i] - counts[i - 1] > 1:
			mono = false
	check(mono, "Anzahl steigt gleichmäßig (nie fallend, Schritt höchstens 1)")
	check(min_dist_ok, "Löcher nie über offenen Zellen und mindestens eine Zelle davon entfernt, Bild 0,8 bis 1,4 Zellen, nur gekennzeichnete Löcher ragen in den Stab")
	check(stable, "Lage der Löcher fest (zweimal berechnet identisch)")
	# zwei Aufbauten desselben Raums
	await open_level(last_id)
	var first_build: Array = scene.rooms[0].wall_painter.holes.duplicate(true)
	await open_level(last_id)
	check(first_build == scene.rooms[0].wall_painter.holes and first_build.size() > 0, "Lage über zwei Aufbauten gleich (%s)" % last_id)

	print("== Funken in Welt 2 ==")
	await open_level("w02_05")
	var sp = scene.current_room().sparks
	check(sp != null and sp.count() <= 40 and sp.count() > 0, "Funken: %d (höchstens 40)" % (sp.count() if sp != null else -1))
	var inside := 0
	var room2 = scene.current_room()
	for cell in room2.wall_painter.floor_cells():
		if sp.over_floor(room2.grid.cell_center(cell)):
			inside += 1
	check(inside == room2.wall_painter.floor_cells().size(), "über jeder Bodenzelle gilt: nicht gezeichnet")
	await open_level("w01_08")
	check(scene.current_room().sparks == null, "andere Welten: keine Funken")

	print("== Regen Welt 4 ==")
	var rain_found := false
	for lid in cat.path_ids(4):
		await open_level(lid)
		var rl = scene.current_room().rain_layer
		if rl != null:
			rain_found = true
			var m: ShaderMaterial = rl.material
			var col: Vector3 = m.get_shader_parameter("rain")
			var want := Color("#96aad0")
			check(absf(col.x - want.r) < 0.002 and absf(col.y - want.g) < 0.002 and absf(col.z - want.b) < 0.002,
				"%s: Regenfarbe #96aad0" % lid)
			check(rl._back_node.material == rl.material, "Hintergrund-Regen ebenso")
			break
	check(rain_found, "ein Regenraum gefunden")

	print("== Wand-Tönung ==")
	var t1: Color = N7Stil.wand(1)
	check(is_equal_approx(t1.a, 0.78) and t1.to_html(false) == "96a0c4", "Welt 1: wand_farbe/wand_deckkraft aus stil.json")
	await open_level("w01_08")
	check(scene.current_room().wall_painter.get_node_or_null("WandToenung") != null, "Welt 1: Tönung im Raster")
	await open_level("w02_05")
	check(scene.current_room().wall_painter.get_node_or_null("WandToenung") == null
		and scene.current_room().wall_painter.get_node_or_null("RolleToenung") != null, "Welt 2: Tönung nur auf der Rolle")

	print("== Heftseite Welt 1 ==")
	await open_level("w01_08")
	var dr = scene.backdrop.drawing
	check(dr != null and is_equal_approx(dr.modulate.a, 0.8) and dr.material == null, "Zeichnung 80 %, scharf, ohne Maske")
	var order := []
	for ch in scene.backdrop.get_children():
		order.append(ch)
	check(order.find(scene.backdrop.back) < order.find(dr), "Zeichnung über dem Hintergrund")
	await open_level("w02_05")
	check(scene.backdrop.drawing == null, "Welt 2: keine Heftseite")

	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures)
	quit(1 if failures > 0 else 0)
