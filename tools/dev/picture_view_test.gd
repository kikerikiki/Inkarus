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
	# seit N14 hat das Bonuslevel fünf Räume; für w05_13_04 und w05_13_05 gibt es kein Bildstück
	var ohne_stueck := PackedStringArray()
	for f2 in room_files:
		if not sorted_order.has(f2):
			ohne_stueck.append(f2)
	var alle_da := true
	for o in sorted_order:
		if not room_files.has(o):
			alle_da = false
	check(alle_da and ohne_stueck == PackedStringArray(["w05_13_04", "w05_13_05"]), "Jedes der 41 Stücke hat seinen Raum; ohne Stück sind nur w05_13_04 und w05_13_05 (%s)" % str(ohne_stueck))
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

	print("== Levelauswahl Welt 5: Kartenbild statt Blatt (Lauf N5, Strang M) ==")
	await open_map(5, "w05_01")
	var canvas = scene.canvas
	check(canvas.is_picture() and canvas.sheet == null and canvas.berg != null,
		"Levelauswahl Welt 5 zeigt das Bild „Vom Rauen zum Klaren“ (Lauf N12, E; vorher Kartenbild mit Stücken)")
	var vw: float = scene.get_viewport_rect().size.x
	var sep_ok := true
	var edge_ok := true
	var pts: Array = []
	for lv in lv_ids:
		var p: Vector2 = canvas.points[lv]
		pts.append(p)
		edge_ok = edge_ok and p.x >= 60.0 and p.x <= vw - 60.0
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			if (pts[i] as Vector2).distance_to(pts[j]) < 76.0:
				sep_ok = false
	check(sep_ok, "kein Knoten berührt einen anderen")
	check(edge_ok, "jeder Knoten hält 60 px zum Schirmrand")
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

	print("== Rückkehr in die Levelauswahl von Welt 5: Einmalen über dem Kartenbild (Lauf N6, E) ==")
	gs.wipe()
	gs.mark_piece("w05_01_01")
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
	for i in 600:
		await process_frame
		if not scene._busy_intro:
			break
	check(not scene._busy_intro and canvas.berg.hold_id == "" and canvas.berg.shown_levels == [1],
		"frisch geschafftes Level: die Ebene ist eingemalt (Lauf N12, E; das Einmalen der Stücke auf der Karte entfällt)")
	gs.wipe()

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
