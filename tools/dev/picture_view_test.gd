extends SceneTree
## Lauf R1, Teil C: das feste Bild von Welt 5 „Neuer Morgen“ (41 Stücke, Lichter).
##   export APPDATA="C:\dev\Inkarus\build\r1b\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/picture_view_test.gd
## Geprüft: Daten (Stücke, Größen, Reihenfolge, Lichtpunkte), Knoten gegen die
## Stück-Alpha (verdeckt keiner etwas), Stücke folgen dem Spielstand (nur geschaffte
## Räume im Speicher), Siegesszene (einmal, nochmal spielen ändert nichts, verlassenes
## Level), Einmalen (normal und „Bewegung reduzieren“, Licht, Neustart-Merker), Ende.
## Exit-Code 0 = alles grün.

const SOLUTIONS := "res://../tools/dev/solutions.json"
const SAVE := "res://../build/r1b/picture_test.save"

var failures := 0
var gs: Node
var cls: GDScript
var scene: Node
var PS: GDScript
var WM: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func idle_scene() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy and not scene._transitioning:
			break
	await create_timer(0.05).timeout

func do_action(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"c": scene.act_walk([["c", int(a[1])]])
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await process_frame
	await idle_scene()

func open_level(level_id: String, room: int) -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs.save_run(level_id, room, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = catalog.path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(0.8).timeout
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await create_timer(0.2).timeout

## Welt 5 öffnet nach den Abschlusslevels von Welt 1 bis 4 (nur im Spielstand gesetzt).
func unlock5() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

func open_map(world: int, level: String) -> void:
	if world == 5:
		unlock5()
	gs.map_pos = {"world": world, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.9).timeout
	scene = current_scene

## Anteil der Fläche `shape` (Schirmpixel-Maße, Mitte `c`), die auf Stück-Alpha liegt.
## `only_objects`: nur Stücke, die keine großflächige Tönung sind (Gegenstände, Linien).
func footprint_cover(level: String, c: Vector2, imgs: Dictionary, only_objects: bool) -> float:
	var k := 720.0 / 1290.0
	var px := 60.0
	var n := int(level.substr(4))
	if n == 12:
		px = 76.0
	elif n == 13:
		px = 62.0
	var r := (px * 0.5 + 2.0) / k
	var sx0 := -(22.0 + 12.0) / k
	var sx1 := (22.0 + 12.0) / k
	var sy0 := (px * 0.5 + 8.0) / k
	var sy1 := (px * 0.5 + 8.0 + 24.0) / k
	var total := 0
	var covered := 0
	var y0 := int(c.y - r)
	var y1 := int(c.y + sy1)
	var x0 := int(c.x - maxf(r, sx1))
	var x1 := int(c.x + maxf(r, sx1))
	for y in range(y0, y1 + 1, 2):
		for x in range(x0, x1 + 1, 2):
			var dx := float(x) - c.x
			var dy := float(y) - c.y
			var inside := dx * dx + dy * dy <= r * r or (dx >= sx0 and dx <= sx1 and dy >= sy0 and dy <= sy1)
			if not inside:
				continue
			total += 1
			for id: String in imgs:
				var rect: Rect2 = PS.piece_rect(id)
				if only_objects and rect.size.x * rect.size.y >= 0.35 * 1290.0 * 900.0:
					continue
				var lx := x - int(rect.position.x)
				var ly := y - int(rect.position.y)
				var im: Image = imgs[id]
				if lx < 0 or ly < 0 or lx >= im.get_width() or ly >= im.get_height():
					continue
				if im.get_pixel(lx, ly).a > 0.35:
					covered += 1
					break
	return float(covered) / float(maxi(total, 1))

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/r1b"))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	WM = load("res://scripts/ui/world_map.gd")
	root.size = Vector2i(540, 960)
	var solutions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))

	print("== Daten ==")
	var order: PackedStringArray = PS.piece_order()
	check(order.size() == 41, "41 Stücke in der Reihenfolge (%d)" % order.size())
	check(PS.sheet_size() == Vector2(1290, 4400), "Blatt 1290 x 4400")
	var rooms_dir := DirAccess.open("res://levels/rooms")
	var room_files := PackedStringArray()
	for f in rooms_dir.get_files():
		if f.begins_with("w05_") and f.ends_with(".txt"):
			room_files.append(f.get_basename())
	room_files.sort()
	var sorted_order := order.duplicate()
	sorted_order.sort()
	check(room_files == sorted_order, "Stücke und Räume von Welt 5 sind dieselben 41 IDs (Stück hängt nur an der Raum-ID)")
	var imgs: Dictionary = {}
	var sizes_ok := true
	var inside_ok := true
	for id in order:
		var im := Image.load_from_file(ProjectSettings.globalize_path(PS.piece_path(id)))
		if im == null or im.is_empty():
			sizes_ok = false
			continue
		imgs[id] = im
		var rc: Rect2 = PS.piece_rect(id)
		sizes_ok = sizes_ok and int(rc.size.x) == im.get_width() and int(rc.size.y) == im.get_height()
		inside_ok = inside_ok and rc.position.x >= 0 and rc.position.y >= 0 and rc.end.x <= 1290.5 and rc.end.y <= 4400.5
	check(sizes_ok, "jedes Stück liegt als PNG da, Größe = Rechteck der JSON")
	check(inside_ok, "jedes Stück liegt im Blatt")
	var vz := Image.load_from_file(ProjectSettings.globalize_path(PS.PAPER_TEX))
	check(vz.get_size() == Vector2i(1290, 4400), "Vorzeichnung 1290 x 4400")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var lv_ids: PackedStringArray = catalog.ids_for_world(5)
	var lights_ok := lv_ids.size() == 13
	for lv in lv_ids:
		lights_ok = lights_ok and PS.light_point(lv).x >= 0.0
	check(lights_ok, "jedes der 13 Level hat einen Lichtpunkt")
	check(ResourceLoader.exists(PS.LIGHT_TEX), "bild_licht liegt da (vorhandene Grafik)")
	var layers_ok := true
	for lv in lv_ids:
		layers_ok = layers_ok and PS.room_ids_of(lv).size() == (5 if lv == "w05_12" else 3)
	check(layers_ok, "Stücke je Level: 3, Level 12: 5")

	print("== Knoten verdecken nichts ==")
	await open_map(5, "w05_01")
	var canvas = scene.canvas
	check(canvas.is_picture() and canvas.sheet != null, "Levelauswahl Welt 5 zeigt das Blatt")
	var vw: float = scene.get_viewport_rect().size.x
	var top: float = canvas.sheet.position.y
	var k: float = vw / 1290.0
	check(absf(canvas.sheet.width - vw) < 0.5, "Blatt in voller Breite (%.0f)" % vw)
	var worst := 0.0
	var worst_all := 0.0
	var sep_ok := true
	var edge_ok := true
	var pts: Array = []
	for lv in lv_ids:
		var p: Vector2 = canvas.points[lv]
		var c := Vector2(p.x / k, (p.y - top) / k)   # Blatteinheiten
		pts.append(p)
		var obj := footprint_cover(lv, c, imgs, true)
		var all_cov := footprint_cover(lv, c, imgs, false)
		worst = maxf(worst, obj)
		worst_all = maxf(worst_all, all_cov)
		if obj > 0.03:
			print("      verdeckt: ", lv, " Gegenstände ", obj)
		edge_ok = edge_ok and p.x >= 60.0 and p.x <= vw - 60.0
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			if (pts[i] as Vector2).distance_to(pts[j]) < 76.0:
				sep_ok = false
	print("      höchste Überdeckung durch Gegenstände: %.3f, durch alle Stücke: %.3f" % [worst, worst_all])
	check(worst <= 0.03, "kein Knoten (samt Sternen) liegt zu mehr als 3 %% auf einem Gegenstand-Stück (%.3f)" % worst)
	check(sep_ok, "kein Knoten berührt einen anderen")
	check(edge_ok, "jeder Knoten hält 60 px zum Schirmrand")
	# Level 1 unten
	var lowest := ""
	var low_y := -1.0
	for lv in lv_ids:
		if lv != "w05_13" and (canvas.points[lv] as Vector2).y > low_y and lv < "w05_04":
			low_y = (canvas.points[lv] as Vector2).y
			lowest = lv
	check((canvas.points["w05_01"] as Vector2).y > (canvas.points["w05_12"] as Vector2).y, "Level 1 unten, Level 12 oben")
	check(scene.scroll.scroll_vertical > 0, "Levelauswahl startet unten bei Level 1 (scroll %d)" % scene.scroll.scroll_vertical)

	print("== Bonusknoten (geheimer Ausgang) und Testmodus ==")
	gs.wipe()
	await open_map(5, "w05_01")
	canvas = scene.canvas
	check(canvas.points.has("w05_13") and not canvas.bonus_visible() and canvas.node_at(canvas.points["w05_13"]) == "",
		"ohne Fund: Bonusknoten nicht sichtbar und nicht antippbar")
	gs.mark_secret(5)
	await open_map(5, "w05_01")
	canvas = scene.canvas
	check(canvas.bonus_visible() and canvas.node_at(canvas.points["w05_13"]) == "w05_13",
		"mit geheimem Ausgang: Bonusknoten da und antippbar")
	var b13: Vector2 = canvas.points["w05_13"]
	check(b13.x > 60.0 and b13.x < vw - 60.0, "Bonusknoten hält Abstand zum Rand")
	gs.secrets.clear()
	gs.test_mode = true
	await open_map(5, "w05_01")
	check(not gs.test_active() or scene.canvas.bonus_visible(), "Testmodus: Bonusknoten ist da")
	gs.test_mode = false
	gs.wipe()

	print("== Stücke folgen dem Spielstand ==")
	gs.wipe()
	await open_map(5, "w05_01")
	canvas = scene.canvas
	check(canvas.sheet._sprites.is_empty() and canvas.sheet.piece_set().is_empty(), "leerer Stand: nur Papier und Vorzeichnung, kein Stück")
	check(canvas.sheet._tex.is_empty(), "leerer Stand: keine Stück-Textur im Speicher")
	for id in ["w05_01_01", "w05_01_03", "w05_05_02"]:
		gs.mark_piece(id)
	gs.mark_painted(PackedStringArray(["w05_01_01", "w05_01_03", "w05_05_02"]))
	await open_map(5, "w05_01")
	canvas = scene.canvas
	for i in 200:
		await process_frame
		if canvas.sheet.ready_for_shot():
			break
	var shown: Array = canvas.sheet._sprites.keys()
	shown.sort()
	check(shown == ["w05_01_01", "w05_01_03", "w05_05_02"], "genau die geschafften Räume stehen im Bild: %s" % str(shown))
	check(canvas.sheet._tex.size() == 3, "nur drei Texturen geladen, nicht 41")
	var kids: Array = []
	for ch in canvas.sheet._layer.get_children():
		kids.append(order.find(String(ch.name)))
	var sorted_kids := kids.duplicate()
	sorted_kids.sort()
	check(kids == sorted_kids, "Ebenen-Reihenfolge wie in der JSON")
	check(canvas.sheet._lights.is_empty(), "keine Träne: kein Licht")

	print("== Siegesszene ==")
	gs.wipe()
	await open_level("w05_01", 0)
	check(scene.data.id == "w05_01_01", "Szene zeigt w05_01_01")
	check(not gs.has_piece("w05_01_01"), "vor dem Sieg: kein Stück")
	var acts: Array = solutions["w05_01_01"]["actions"]
	for a: Array in acts:
		await do_action(a)
	await create_timer(1.2).timeout
	check(gs.has_piece("w05_01_01") and gs.unpainted_pieces() == PackedStringArray(["w05_01_01"]),
		"Raum geschafft: das Stück ist da, noch nicht eingemalt")
	check(gs.get_run("w05_01")["room"] == 1 and not gs.has_piece("w05_01_02"),
		"Level verlassen mittendrin: Checkpoint Raum 2, die geschafften Stücke bleiben")
	gs.mark_painted(PackedStringArray(["w05_01_01"]))
	# nochmal spielen ändert nichts
	var before_pieces: Dictionary = gs.pieces.duplicate()
	await open_level("w05_01", 0)
	for a: Array in acts:
		await do_action(a)
	await create_timer(1.2).timeout
	check(gs.pieces == before_pieces, "nochmal gespielt: Stücke und Merker unverändert (nicht wieder neu)")

	print("== Einmalen ==")
	gs.wipe()
	gs.mark_piece("w05_01_01")
	gs.mark_painted(PackedStringArray(["w05_01_01"]))
	gs.mark_piece("w05_01_02")
	gs.mark_piece("w05_01_03")
	gs.complete_level("w05_01", true, true)
	gs.settings["reduce_motion"] = false
	WM.pending_result = {"id": "w05_01", "before": [false, false, false], "secret_new": false}
	gs.map_pos = {"world": 5, "level": "w05_01"}
	unlock5()
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.1).timeout
	scene = current_scene
	canvas = scene.canvas
	check(canvas.sheet._lights.is_empty(), "neue Träne: Licht wartet auf das Einmalen")
	check(not canvas.sheet._sprites.has("w05_01_02"), "neue Stücke warten auf das Einmalen")
	var started := false
	var frames := 0
	for i in 600:
		await process_frame
		if canvas.sheet.painting:
			started = true
			frames += 1
		if started and not canvas.sheet.painting:
			break
	var max_t := float(frames) / 60.0   # feste Bildrate 60: Frames zählen, nicht die Uhr
	check(started, "das Einmalen läuft")
	check(gs.unpainted_pieces().is_empty(), "Merker gesetzt: nichts bleibt zum Einmalen übrig")
	check(canvas.sheet._sprites.has("w05_01_02") and canvas.sheet._sprites.has("w05_01_03"), "neue Stücke stehen im Bild")
	check(canvas.sheet._lights.has("w05_01"), "Licht der Träne leuchtet am Lichtpunkt")
	if canvas.sheet._lights.has("w05_01"):
		var lp: Vector2 = PS.light_point("w05_01")
		check((canvas.sheet._lights["w05_01"] as Node2D).position.is_equal_approx(lp), "Licht sitzt am Lichtpunkt des Levels")
		check(absf((canvas.sheet._lights["w05_01"] as Sprite2D).modulate.a - 1.0) < 0.01, "Licht ist voll da")
	print("      Dauer Einmalen samt Licht: %.2f s (60 Bilder/s)" % max_t)
	check(max_t > 1.5 and max_t < 2.0, "Einmalen: 1,2 s Stücke + 0,5 s Licht = 1,7 s (gemessen %.2f)" % max_t)
	var mats_gone := true
	for sp in canvas.sheet._sprites.values():
		mats_gone = mats_gone and (sp as Sprite2D).material == null
	check(mats_gone, "nach dem Einmalen kein Shader mehr auf den Stücken")

	# Mehrere neue Stücke aus mehreren Leveln zusammen
	gs.wipe()
	for id in ["w05_02_01", "w05_02_02", "w05_02_03", "w05_03_01", "w05_03_02"]:
		gs.mark_piece(id)
	await open_map(5, "w05_02")
	var stamp := Time.get_ticks_msec()
	for i in 600:
		await process_frame
		if gs.unpainted_pieces().is_empty() and not scene.canvas.sheet.painting and scene.canvas.sheet._sprites.size() == 5:
			break
	check(scene.canvas.sheet._sprites.size() == 5 and gs.unpainted_pieces().is_empty(),
		"Öffnen mit fünf neuen Stücken (verlassenes Level): alle zusammen eingemalt (%.1f s)" % (float(Time.get_ticks_msec() - stamp) / 1000.0))

	# Neustart zwischendrin: Merker bleibt, nichts doppelt
	gs.wipe()
	gs.mark_piece("w05_01_01")
	await open_map(5, "w05_01")
	await create_timer(0.5).timeout
	check(gs.unpainted_pieces().is_empty(), "Der Merker steht schon, wenn das Einmalen läuft (App-Neustart verliert nichts)")
	gs._load()
	check(gs.has_piece("w05_01_01") and gs.unpainted_pieces().is_empty(), "nach Neustart: Stück da, nicht nochmal einmalen")
	await open_map(5, "w05_01")
	check(not scene.canvas.sheet.painting, "zweites Öffnen malt nichts")

	print("== Bewegung reduzieren ==")
	gs.wipe()
	gs.settings["reduce_motion"] = true
	gs.mark_piece("w05_04_01")
	gs.mark_piece("w05_04_02")
	gs.mark_piece("w05_04_03")   # die Träne gibt es nur mit dem ganzen Level (Lauf S2, B1)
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
	check(scene.canvas.sheet._sprites.has("w05_04_01") and scene.canvas.sheet._lights.has("w05_04"),
		"reduziert: Stücke und Licht stehen sofort da")
	var no_tw := true
	for sp in scene.canvas.sheet._sprites.values():
		no_tw = no_tw and (sp as Sprite2D).material == null
	check(no_tw, "reduziert: kein Wisch-Shader")
	gs.settings["reduce_motion"] = false

	print("== Ende zeigt das Bild, wie es gemalt ist (Lauf S2, B1) ==")
	gs.wipe()
	gs.complete_level("w05_01", true, true)
	gs.complete_level("w05_02", true, false)
	for rid in ["w05_01_01", "w05_01_02", "w05_01_03", "w05_02_01", "w05_02_02", "w05_02_03"]:
		gs.mark_piece(rid)
	var ES: GDScript = load("res://scripts/ui/end_scroll.gd")
	var holder := Node.new()
	root.add_child(holder)
	var e = ES.new()
	holder.add_child(e)
	e.start(root.get_visible_rect().size)
	check(e.sheet._sprites.size() == 6, "Ende: nur die sechs geschafften Stücke stehen im Bild (%d)" % e.sheet._sprites.size())
	check(e.sheet._lights.size() == 1 and e.sheet._lights.has("w05_01"), "Ende: nur das Licht der eingesammelten Träne")
	check(not e.sheet.piece_set().is_empty() and e.sheet.base_alpha == 1.0, "Ende: Vorzeichnung voll, Bild fertig von Anfang an")
	holder.queue_free()
	await process_frame

	cls.theme_override_world = 0
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
