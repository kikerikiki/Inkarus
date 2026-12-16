extends SceneTree

## Lauf N6, Strang E, Teil 2: Einmalen von „Neuer Morgen“ über dem Kartenbild von Welt 5.
##   export APPDATA="C:\dev\Inkarus\build\n6\e\appdata"
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/n6_einmalen_view_test.gd
## (mit Fenster zusätzlich: Bildpunkt-Vergleich Karte ohne und mit allen Stücken.)
## Geprüft: Aufbau (Stücke über dem Kartenbild, unter dem Frosch; ohne Papier, Vorzeichnung, Lichter;
## Blatt auf die Höhe des Kartenbilds gestreckt), alle 41 Stücke samt Vögeln, Wolke, Sonne, die Sonne des
## Bilds genau auf der Sonne der Karte, Maske des Freien an Punkten (Kleckse, Sterne, Weg, Bonusweg,
## Frosch frei; weit weg davon Stücke), Einmalen (Merker, normal und reduziert, Raum für Raum),
## Stücke nur geschaffter Räume. Exit-Code 0 = alles grün.

const BY := Vector4(52, 54, 14, 14)
const SAVE := "res://../build/n6/e/einmalen_test.save"
const ASPECTS := [["9:16", Vector2i(720, 1280)], ["3:4", Vector2i(960, 1280)]]

var failures := 0
var checks := 0
var gs: Node
var WM: GDScript
var MP: GDScript
var MT: GDScript
var MF: GDScript
var PS: GDScript
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func unlock5() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

func open_map(level: String) -> void:
	unlock5()
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.9).timeout
	scene = current_scene

func wait_idle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy_intro and not scene.canvas.sheet.painting:
			break

func _run() -> void:
	await process_frame
	create_timer(170).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var t0 := Time.get_ticks_msec()
	WM = load("res://scripts/ui/world_map.gd")
	MP = load("res://scripts/ui/map_pieces.gd")
	MT = load("res://scripts/ui/map_tusche.gd")
	MF = load("res://scripts/ui/map_frog.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/n6/e"))
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(540, 960)
	var lc: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var all_ids: PackedStringArray = PS.piece_order()

	print("== Aufbau ==")
	for asp in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		var cv = WM.MapCanvas.new()
		root.add_child(cv)
		cv.setup(5, view, BY)
		var tu = cv.tusche
		var pcs = tu.pieces
		check(pcs != null and cv.sheet == pcs.sheet and pcs.get_parent() == tu, "%s: Stücke im Kartenbild, `canvas.sheet` zeigt auf das Blatt" % asp[0])
		check(pcs.get_index() < tu.frog.get_index(), "%s: Stücke unter dem Frosch (Reihenfolge der Kinder)" % asp[0])
		check(not pcs.sheet.show_paper and not pcs.sheet.show_base and not pcs.sheet.show_lights, "%s: ohne Papier, Vorzeichnung und Lichter" % asp[0])
		var img_h: float = MT.image_height(view.x)
		check(pcs.position.is_equal_approx(Vector2(0.0, tu.image_top)), "%s: Blatt beginnt an der Oberkante des Bilds" % asp[0])
		check(absf(pcs.sheet.scale.x * 1290.0 - view.x) < 0.01 and absf(pcs.sheet.scale.y * 4400.0 - img_h) < 0.01,
			"%s: Blatt auf Breite %.0f und Höhe %.0f des Kartenbilds gestreckt" % [asp[0], view.x, img_h])
		# die Sonne des Bilds auf der Sonne der Karte
		var k: float = view.x / 1080.0
		var sun_at: Vector2 = (MP.SUN_SHEET + pcs.sheet.offsets[MP.SUN_PIECE]) * pcs.sheet.scale
		check(sun_at.distance_to(MP.SUN_MAP * k) < 0.5, "%s: Sonne des Bilds liegt auf der Kartensonne (Abstand %.2f px)" % [asp[0], sun_at.distance_to(MP.SUN_MAP * k)])
		cv.queue_free()
		await process_frame

	print("== Alle 41 Stücke (Vögel, Wolke, Sonne) ==")
	gs.wipe()
	for id in all_ids:
		gs.mark_piece(id)
	gs.mark_painted(all_ids)
	await open_map("w05_01")
	var sh = scene.canvas.sheet
	for i in 300:
		await process_frame
		if sh.ready_for_shot():
			break
	var shown: Array = sh._sprites.keys()
	check(shown.size() == 41, "alle 41 Stücke stehen im Bild (%d)" % shown.size())
	var named := true
	for id in ["w05_12_01", "w05_12_02", "w05_12_03", "w05_12_04", "w05_12_05", "w05_13_01", "w05_13_02", "w05_13_03"]:
		named = named and sh._sprites.has(id)
	check(named, "Vögel, Wolke und Sonne (Level 12 und 13) sind dabei")
	var sun_sp: Sprite2D = sh._sprites["w05_12_05"]
	var sun_world: Vector2 = sun_sp.position + Vector2(MP.SUN_SHEET - PS.piece_rect("w05_12_05").position)
	check(sun_world.distance_to(MP.SUN_SHEET * Vector2(1.0, 1.0) + sh.offsets["w05_12_05"]) < 0.5, "Sonnenstück um den Versatz verschoben")
	check(sh._lights.is_empty(), "keine Lichter auf der Karte")
	var mats_gone := true
	for sp in sh._sprites.values():
		mats_gone = mats_gone and (sp as Sprite2D).material == null
	check(mats_gone, "fertig eingemalt: kein Shader auf den Stücken")

	print("== Maske des Freien an Punkten ==")
	var pts: Dictionary = MT.NODES
	var node_ok := true
	var star_ok := true
	for id: String in pts:
		var p: Vector2 = pts[id]
		if MP.free_at(p) < 0.99:
			node_ok = false
			print("      Knoten nicht frei: ", id, " ", MP.free_at(p))
		# Sterne unter dem Klecks (bis 100 Bildpunkte darunter) und seitlich
		for q in [Vector2(0, 40), Vector2(0, 80), Vector2(-40, 70), Vector2(40, 70), Vector2(-60, 0), Vector2(60, 0), Vector2(0, -60)]:
			if MP.free_at(p + q) < 0.99:
				star_ok = false
				print("      Umfeld nicht frei: ", id, " ", q, " ", MP.free_at(p + q))
	check(node_ok, "alle 13 Kleckse liegen im Freien (Maske = 1)")
	check(star_ok, "Sterne, Zahl und Inky um jeden Klecks liegen im Freien")
	var path_ok := true
	var route: PackedStringArray = lc.path_ids(5)
	var worst := 1.0
	for i in range(1, route.size()):
		var a: Vector2 = pts[route[i - 1]]
		var b: Vector2 = pts[route[i]]
		for s in 21:
			var p := a.lerp(b, float(s) / 20.0)
			worst = minf(worst, MP.free_at(p))
			if MP.free_at(p) < 0.99:
				path_ok = false
	check(path_ok, "der Weg zwischen allen Kleckse ist frei (kleinster Wert %.2f, 12 Strecken x 21 Punkte)" % worst)
	# Bonusweg
	var bonus: String = lc.bonus_of(5)
	var from: String = MP.bonus_from
	check(from != "" and bonus != "", "Bonusweg: Ausgang %s -> %s bekannt" % [from, bonus])
	var bonus_ok := true
	for s in 21:
		bonus_ok = bonus_ok and MP.free_at((pts[from] as Vector2).lerp(pts[bonus], float(s) / 20.0)) >= 0.99
	check(bonus_ok, "auch der Weg zum Bonuslevel ist frei")
	# Frosch: Körper (MF.HIT) und Blatt
	var frog_ok := true
	var fa: Vector2 = MT.FROG_AT
	for x in range(int(fa.x + MF.HIT.position.x), int(fa.x + MF.HIT.end.x) + 1, 10):
		for y in range(int(fa.y + MF.HIT.position.y), int(fa.y + MF.HIT.end.y) + 1, 10):
			if MP.free_at(Vector2(x, y)) < 0.99:
				frog_ok = false
	check(frog_ok, "der Frosch (Tippfläche) liegt im Freien")
	check(MP.free_at(fa) >= 0.99 and MP.free_at(fa + Vector2(150, 30)) >= 0.99 and MP.free_at(fa + Vector2(-150, 30)) >= 0.99, "das Seerosenblatt unter dem Frosch ist frei")
	# weit weg von allem decken die Stücke
	var far := 0
	var far_ok := 0
	for y in range(100, 3800, 100):
		for x in range(40, 1080, 80):
			var p := Vector2(x, y)
			var near := false
			for id: String in pts:
				if p.distance_to(pts[id]) < 330.0:
					near = true
			for i in range(1, route.size()):
				var a2: Vector2 = pts[route[i - 1]]
				var ab: Vector2 = pts[route[i]] - a2
				var t := clampf((p - a2).dot(ab) / maxf(ab.length_squared(), 1.0), 0.0, 1.0)
				if p.distance_to(a2 + ab * t) < 250.0:
					near = true
			if p.distance_to(fa) < 450.0:
				near = true
			if not near:
				far += 1
				if MP.free_at(p) < 0.01:
					far_ok += 1
	check(far > 20 and far_ok == far, "weit weg von Weg, Klecksen und Frosch zeigt die Maske die Stücke (%d von %d Punkten)" % [far_ok, far])

	print("== Einmalen ==")
	gs.wipe()
	gs.mark_piece("w05_01_01")
	gs.mark_painted(PackedStringArray(["w05_01_01"]))
	gs.mark_piece("w05_01_02")
	gs.mark_piece("w05_01_03")
	gs.complete_level("w05_01", true, true)
	WM.pending_result = {"id": "w05_01", "before": [false, false, false], "secret_new": false}
	gs.map_pos = {"world": 5, "level": "w05_01"}
	unlock5()
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.1).timeout
	scene = current_scene
	var canvas = scene.canvas
	check(canvas.sheet != null and not canvas.sheet._sprites.has("w05_01_02"), "neue Stücke warten auf das Einmalen")
	check(canvas.sheet._sprites.has("w05_01_01") or canvas.sheet._tex.has("w05_01_01") or canvas.sheet._pending.has("w05_01_01"), "das schon eingemalte Stück steht da")
	var started := false
	var frames := 0
	for i in 600:
		await process_frame
		if canvas.sheet.painting:
			started = true
			frames += 1
		if started and not canvas.sheet.painting:
			break
	var secs := float(frames) / 60.0
	check(started, "das Einmalen läuft")
	check(gs.unpainted_pieces().is_empty(), "Merker „eingemalt“ gesetzt: nichts bleibt zum Einmalen übrig")
	check(canvas.sheet._sprites.has("w05_01_02") and canvas.sheet._sprites.has("w05_01_03"), "neue Stücke stehen im Bild")
	check(canvas.sheet._lights.is_empty(), "keine Lichter auf der Karte")
	print("      Dauer Einmalen: %.2f s" % secs)
	check(secs > 0.9 and secs < 1.6, "Einmalen dauert etwa 1,2 s (gemessen %.2f)" % secs)
	var mats_ok := true
	for sp in canvas.sheet._sprites.values():
		mats_ok = mats_ok and (sp as Sprite2D).material == null
	check(mats_ok, "nach dem Einmalen kein Shader mehr auf den Stücken")
	for i in 120:
		await process_frame
		if not scene._busy_intro:
			break

	# Öffnen mit neuen Stücken (Level verlassen): alle zusammen eingemalt
	gs.wipe()
	for id in ["w05_02_01", "w05_02_02", "w05_02_03", "w05_03_01", "w05_03_02"]:
		gs.mark_piece(id)
	await open_map("w05_02")
	for i in 600:
		await process_frame
		if gs.unpainted_pieces().is_empty() and not scene.canvas.sheet.painting and scene.canvas.sheet._sprites.size() == 5:
			break
	check(scene.canvas.sheet._sprites.size() == 5 and gs.unpainted_pieces().is_empty(), "Öffnen mit fünf neuen Stücken: alle zusammen eingemalt")
	# nur geschaffte Räume
	var ids5: Array = scene.canvas.sheet._sprites.keys()
	ids5.sort()
	check(ids5 == ["w05_02_01", "w05_02_02", "w05_02_03", "w05_03_01", "w05_03_02"], "genau die geschafften Räume stehen im Bild")

	# Neustart zwischendrin
	gs.wipe()
	gs.mark_piece("w05_01_01")
	await open_map("w05_01")
	await create_timer(0.5).timeout
	check(gs.unpainted_pieces().is_empty(), "Merker steht, wenn das Einmalen läuft (App-Neustart verliert nichts)")
	gs._load()
	check(gs.has_piece("w05_01_01") and gs.unpainted_pieces().is_empty(), "nach Neustart: Stück da, nicht nochmal einmalen")
	await open_map("w05_01")
	check(not scene.canvas.sheet.painting, "zweites Öffnen malt nichts")

	print("== Bewegung reduzieren ==")
	gs.wipe()
	gs.settings["reduce_motion"] = true
	gs.mark_piece("w05_04_01")
	gs.mark_piece("w05_04_02")
	gs.mark_piece("w05_04_03")
	gs.complete_level("w05_04", true, true)
	WM.pending_result = {"id": "w05_04", "before": [false, false, false], "secret_new": false}
	gs.map_pos = {"world": 5, "level": "w05_04"}
	unlock5()
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.1).timeout
	scene = current_scene
	for i in 120:
		await process_frame
		if gs.unpainted_pieces().is_empty():
			break
	check(gs.unpainted_pieces().is_empty() and not scene.canvas.sheet.painting, "reduziert: kein Einmalen, nichts läuft")
	check(scene.canvas.sheet._sprites.has("w05_04_01") and scene.canvas.sheet._sprites.has("w05_04_03"), "reduziert: Stücke stehen sofort da")
	var no_tw := true
	for sp in scene.canvas.sheet._sprites.values():
		no_tw = no_tw and (sp as Sprite2D).material == null
	check(no_tw, "reduziert: kein Wisch-Shader")
	gs.settings["reduce_motion"] = false

	print("== Bildpunkte (nur mit Fenster) ==")
	if DisplayServer.get_name() == "headless":
		print("  (kein Fenster: übersprungen)")
	else:
		await _pixel_check(all_ids)

	gs.wipe()
	print("%d Prüfungen, %d Fehler, %.1f s" % [checks, failures, float(Time.get_ticks_msec() - t0) / 1000.0])
	quit(1 if failures > 0 else 0)

## Die Karte ohne Stücke und mit allen Stücken zeichnen und an Punkten vergleichen: Klecks, Weg und Frosch
## sehen gleich aus, anderswo hat sich das Bild geändert.
func _pixel_check(all_ids: PackedStringArray) -> void:
	root.borderless = true
	root.size = Vector2i(720, 1280)
	var shots: Array[Image] = []
	for full in [false, true]:
		gs.wipe()
		gs.settings["reduce_motion"] = true
		if full:
			for id in all_ids:
				gs.mark_piece(id)
			gs.mark_painted(all_ids)
		await open_map("w05_01")
		await create_timer(1.0).timeout
		var sc = scene.scroll
		# so scrollen, dass der Frosch und die unteren Knoten zu sehen sind
		var fy: float = scene.canvas.tusche.frog.position.y
		sc.scroll_vertical = clampf(fy - sc.size.y * 0.55, 0.0, sc.limit())
		sc.halt()
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	var a := shots[0]
	var b := shots[1]
	var canvas = scene.canvas
	var sc = scene.scroll
	var off: float = sc.scroll_vertical
	var origin: Vector2 = canvas.get_global_transform_with_canvas().origin
	var dsum := func(p: Vector2, r: int) -> float:
		var d := 0.0
		var n := 0
		for dy in range(-r, r + 1, 3):
			for dx in range(-r, r + 1, 3):
				var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
				if q.x < 0 or q.y < 0 or q.x >= a.get_width() or q.y >= a.get_height():
					continue
				var ca := a.get_pixelv(q)
				var cb := b.get_pixelv(q)
				d += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
				n += 1
		return d / float(maxi(n, 1))
	var tu = canvas.tusche
	var changed_far := 0.0
	# Punkte in Bildschirmkoordinaten: Inhalt -> Schirm
	var to_screen := func(c: Vector2) -> Vector2:
		return c + origin
	var node_diff := 0.0
	var visible_nodes := 0
	for id: String in MT.NODES:
		if id == "w05_01":
			continue   # dort steht Inky (Bild bewegt sich von selbst)
		var p: Vector2 = to_screen.call(tu.to_content(MT.NODES[id]))
		if p.y > 100 and p.y < a.get_height() - 160:
			visible_nodes += 1
			var nd: float = dsum.call(p, 12)
			print("      ", id, " Schirm ", p, " Abweichung ", nd)
			node_diff = maxf(node_diff, nd)
	check(visible_nodes >= 2, "mindestens zwei Kleckse im Bild (%d)" % visible_nodes)
	check(node_diff < 0.03, "Kleckse: Bild gleich mit und ohne Stücke (größte Abweichung %.3f)" % node_diff)
	var fp: Vector2 = to_screen.call(tu.frog.position)
	var frog_diff: float = dsum.call(fp + Vector2(0, -40 * tu.k), 24)
	check(frog_diff < 0.03, "Frosch: Bild gleich mit und ohne Stücke (Abweichung %.3f)" % frog_diff)
	# ein Punkt auf dem Weg (Mitte zwischen Level 2 und 3)
	var wp: Vector2 = to_screen.call(tu.to_content((MT.NODES["w05_02"] as Vector2).lerp(MT.NODES["w05_03"], 0.5)))
	var path_diff: float = dsum.call(wp, 8)
	check(path_diff < 0.03, "Weg: Bild gleich mit und ohne Stücke (Abweichung %.3f)" % path_diff)
	# weit weg haben die Stücke das Bild verändert
	var far_p: Vector2 = to_screen.call(tu.to_content(Vector2(980, 3000)))
	changed_far = dsum.call(far_p, 20)
	check(changed_far > 0.08, "weit weg vom Weg haben die Stücke das Bild verändert (Abweichung %.3f)" % changed_far)
	a.save_png(ProjectSettings.globalize_path("res://../build/n6/e/pixel_ohne.png"))
	b.save_png(ProjectSettings.globalize_path("res://../build/n6/e/pixel_mit.png"))
