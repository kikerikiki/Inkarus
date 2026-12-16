extends SceneTree

## Lauf N3, Strang B: Heftseiten im Raum (Teil 3) und Notizen (Teil 4).
##   export APPDATA="C:\dev\Inkarus\build\n3\b\appdata"
##   godot --headless --path game --script res://../tools/dev/n3_b_view_test.gd
## Teil 3 (für JEDEN der 41 Räume von Welt 1, Szene wirklich gebaut):
##   - die Ebene `SheetDrawing` im Hintergrund trägt die Zeichnung der Heftseite des Levels (Seite N),
##     liegt über dem Grund und unter der halben Zeichnung, im Hintergrund (Ebene -1, also unter Wänden,
##     Schraffur, Objekten, Echos, Inky; die Räume sind in Ebene 0), Deckkraft 80 % auf dem Blatt und
##     35 % im Feld des Raums (0,8 * 0,4375);
##   - Seite (Mitte, halbe Breite) füllt die Breite des großen Blatts, auf drei Seitenverhältnissen;
##   - Level 13: zusätzlich die Zeichnung im Raum, gleich über dem gerissenen Blatt und unter der Wand, 35 %;
##   - kein Zettel (PageSlip) mehr, Welten 2 bis 5 haben keine Zeichnung;
##   - alle 15 Zeichnungen und die englischen Seiten sind da, 860 x 1100; Pfadfunktion für beide Sprachen.
## Teil 4: Bildfolgen ohne Überschriften; Seite erscheint beim Betreten (ohne Antippen); alte Stände.
const SAVE := "user://n3-b-view.save"
const ASPECTS := [["9:16", Vector2i(360, 640)], ["9:22", Vector2i(360, 880)], ["3:4", Vector2i(480, 640)]]

var gs: Node
var failures := 0
var checks := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func write_save(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run() -> void:
	await process_frame
	create_timer(300).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.settings["reduce_motion"] = true
	await _dateien()
	await _geometrie()
	await _raeume()
	await _notizen()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ------------------------------------------------------------------ Dateien und Pfade

func _dateien() -> void:
	print("== Dateien, Pfade ==")
	var MP: GDScript = load("res://scripts/ui/map_pages.gd")
	var ok_all := true
	for p in 13:
		for lang in ["de", "en"]:
			var path: String = MP.drawing_path(p, lang)
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			var good := img != null and img.get_size() == Vector2i(860, 1100) and ResourceLoader.exists(path)
			if not good:
				print("     fehlt oder falsche Größe: ", path)
			ok_all = ok_all and good
	check(ok_all, "alle 13 Zeichnungen (und die englischen Pfade) da, 860 x 1100, als Ressource")
	check(MP.drawing_path(5, "en").ends_with("zeichnung_06_en.webp") and MP.drawing_path(11, "en").ends_with("zeichnung_12_en.webp"),
		"englische Zeichnung für Seite 6 und 12")
	check(MP.drawing_path(5).ends_with("zeichnung_06.webp") and MP.drawing_path(2, "en") == MP.drawing_path(2, "de"),
		"deutsch ist der Standard; andere Seiten sind in beiden Sprachen gleich")
	check(MP.page_drawing_path("w01_06") == MP.drawing_path(5) and MP.page_drawing_path("w01_12", "en") == MP.drawing_path(11, "en")
		and MP.page_drawing_path("w01_13") == MP.drawing_path(12), "page_drawing_path(level, lang) nach Level")
	check(MP.page_drawing_path("w02_03") == "" and MP.page_drawing_path("w05_01") == "", "keine Zeichnung außerhalb von Welt 1")
	var heft_ok := true
	for p in [5, 11]:
		for kind in ["voll", "klein"]:
			var path: String = MP.tex_path(p, kind, "en")
			heft_ok = heft_ok and ResourceLoader.exists(path) and path.contains("/en/") and path != MP.tex_path(p, kind, "de")
	check(heft_ok, "englische Heftseiten 6 und 12 (voll, klein) da")
	check(MP.tex_path(2, "voll", "en") == MP.tex_path(2, "voll", "de") and MP.tex_path(0, "klein") == MP.tex_path(0, "klein", "de"),
		"andere Seiten: gleiche Datei in beiden Sprachen")
	var SD: GDScript = load("res://scripts/puzzle/sheet_drawing.gd")
	SD.set("lang", "en")
	var t6: Texture2D = SD.call("texture", "w01_06")
	var t3: Texture2D = SD.call("texture", "w01_03")
	SD.set("lang", "de")
	var d6: Texture2D = SD.call("texture", "w01_06")
	check(t6 != null and t6.resource_path.ends_with("zeichnung_06_en.webp") and d6.resource_path.ends_with("zeichnung_06.webp")
		and t3.resource_path.ends_with("zeichnung_03.webp"), "SheetDrawing.lang wählt die Zeichnung (en/de)")

func _geometrie() -> void:
	print("== Lage auf dem Blatt ==")
	var SD: GDScript = load("res://scripts/puzzle/sheet_drawing.gd")
	for view: Vector2 in [Vector2(720, 1280), Vector2(720, 1561), Vector2(720, 1760), Vector2(960, 1280)]:
		for fit in ["cover", "cover_top"]:
			var r: Rect2 = SD.call("screen_rect", view, fit)
			var sheet: Rect2 = SD.call("sheet_on_screen", view, fit)
			# Mitte der Seite im Bild (430, 540) liegt auf der Mitte des Blatts; halbe Breite 330 = halbe Blattbreite
			var s := r.size.x / 860.0
			var page_center := r.position + Vector2(430, 540) * s
			var page_w := 660.0 * s
			var ok: bool = page_center.distance_to(sheet.get_center()) < 0.01 and absf(page_w - sheet.size.x) < 0.01
			var inside: bool = sheet.grow(0.01).encloses(Rect2(r.position + Vector2(100, 100) * s, Vector2(660, 880) * s))
			check(ok and inside, "%s %s: Seite füllt die Blattbreite, Mitte auf der Blattmitte, Seite liegt im Blatt" % [view, fit])

# ------------------------------------------------------------------ Räume

func _room_ids() -> Array:
	var out: Array = []
	for n in range(1, 14):
		var id := "w01_%02d" % n
		var c := 0
		while FileAccess.file_exists("res://levels/rooms/%s_%02d.txt" % [id, c + 1]):
			c += 1
		for r in c:
			out.append([id, r])
	return out

func _open(id: String, room: int) -> Node:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs.save_run(id, room, true, false)
	cls.next_level_path = cat.path_for(id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await frames(4)
	return current_scene

func _raeume() -> void:
	print("== Räume von Welt 1 ==")
	root.size = ASPECTS[0][1]
	var MP: GDScript = load("res://scripts/ui/map_pages.gd")
	var rooms := _room_ids()
	check(rooms.size() == 41, "41 Räume in Welt 1 (%d)" % rooms.size())
	var bad: PackedStringArray = []
	var slip_free := true
	var dim_ok := true
	var order_ok := true
	var tex_ok := true
	var layer_ok := true
	var inline_ok := true
	for rr: Array in rooms:
		gs.progress = {}
		var sc := await _open(rr[0], rr[1])
		var tag := "%s_%02d" % [rr[0], int(rr[1]) + 1]
		var bd: Node = sc.backdrop
		var dr: Node = bd.drawing
		if dr == null:
			bad.append(tag + ": keine Ebene")
			continue
		var page := int(rr[0].substr(4)) - 1
		tex_ok = tex_ok and dr.tex != null and dr.tex.resource_path == MP.drawing_path(page)
		if dr.tex == null or dr.tex.resource_path != MP.drawing_path(page):
			bad.append(tag + ": falsche Zeichnung")
		# Deckkraft: 80 % auf dem Blatt, im Feld 0,8 * inside = 35 %
		var inside: float = (dr.material as ShaderMaterial).get_shader_parameter("inside")
		var a_out: float = dr.modulate.a
		var good_a := absf(a_out - 0.8) < 0.001 and absf(a_out * inside - 0.35) < 0.001
		dim_ok = dim_ok and good_a
		if not good_a:
			bad.append("%s: Deckkraft %.3f / %.3f" % [tag, a_out, a_out * inside])
		# Ebenenreihenfolge im Hintergrund: Grund, Zeichnung, (halbe Zeichnung)
		var good_o: bool = dr.get_parent() == bd and bd.back != null and bd.back.get_index() < dr.get_index() \
			and (bd.pencil == null or dr.get_index() < bd.pencil.get_index()) and dr.visible
		order_ok = order_ok and good_o
		if not good_o:
			bad.append(tag + ": Reihenfolge im Hintergrund")
		# Hintergrund liegt hinter der Welt (Ebene -1), Wände und Räume in Ebene 0
		var room: Node = sc.rooms[sc.room_index]
		var wp: Node = room.wall_painter
		var good_l: bool = (bd as CanvasLayer).layer < 0 and dr.get_canvas_layer_node() == bd and wp.get_canvas_layer_node() == null \
			and room.get_canvas_layer_node() == null
		layer_ok = layer_ok and good_l
		if not good_l:
			bad.append(tag + ": Ebene gegenüber den Wänden")
		var inl: Node = room.get_node_or_null("SheetDrawing")
		if rr[0] == "w01_13":
			var torn: Node = null
			for c in room.get_children():
				if c.get_script() != null and "rect" in c and not c is Label:
					torn = c
			var good_i: bool = inl != null and torn != null and torn.get_index() < inl.get_index() and inl.get_index() < wp.get_index() \
				and absf(inl.modulate.a - 0.35) < 0.001 and inl.tex.resource_path == MP.drawing_path(12)
			inline_ok = inline_ok and good_i
			if not good_i:
				bad.append(tag + ": Zeichnung über dem gerissenen Blatt")
		else:
			inline_ok = inline_ok and inl == null
			if inl != null:
				bad.append(tag + ": Zeichnung im Raum, obwohl das Feld kein deckendes Blatt hat")
		if sc.hud.get("page_slip") != null or sc.hud.get_node_or_null("PageSlip") != null:
			slip_free = false
		if sc.hud.get_node_or_null("PageViewer") != null:
			slip_free = false
	for b in bad:
		print("     ", b)
	check(tex_ok, "jeder Raum: Zeichnung der Heftseite seines Levels")
	check(dim_ok, "jeder Raum: 80 % auf dem Blatt, 35 % auf den Feldern")
	check(order_ok, "jeder Raum: Zeichnung über dem Grund, unter der halben Zeichnung")
	check(layer_ok, "jeder Raum: Zeichnung im Hintergrund (Ebene -1), Räume, Wände, Objekte, Echos, Inky darüber (Ebene 0)")
	check(inline_ok, "Level 13: Zeichnung über dem gerissenen Blatt und unter der Wand (35 %); sonst nirgends im Raum")
	check(slip_free, "kein Zettel und keine Großansicht im Raum")
	check(bad.is_empty(), "keine Auffälligkeit in 41 Räumen")
	# Ebenenreihenfolge im Raum 13: Wand und Objekte liegen nach der Zeichnung
	# Abschluss: Grund oben bündig, Zeichnung gleich
	var s12 := await _open("w01_12", 0)
	check(s12.backdrop.drawing != null and s12.backdrop.drawing.fit == "cover_top" and s12.backdrop.back.fit == "cover_top",
		"Abschluss (w01_12): Zeichnung liegt über dem Tintenfresser-Grund, gleiche Einpassung")
	# Weitere Welten
	for id in ["w02_01", "w03_01", "w04_01", "w05_01"]:
		if not FileAccess.file_exists(load("res://scripts/puzzle/level_catalog.gd").call("path_for", id)):
			continue
		var sc := await _open(id, 0)
		check(sc.backdrop != null and sc.backdrop.drawing == null, "%s: keine Zeichnung" % id)
	# Seitenverhältnisse
	for asp: Array in ASPECTS:
		root.size = asp[1]
		await frames(3)
		for id in ["w01_01", "w01_08", "w01_12", "w01_13"]:
			var sc := await _open(id, 0)
			var view := root.get_visible_rect().size
			var d: Node = sc.backdrop.drawing
			var SD: GDScript = load("res://scripts/puzzle/sheet_drawing.gd")
			check(d != null and d.view == view and (d.fit == "cover_top") == (id == "w01_12"), "%s %s: Ebene an die Größe angepasst" % [asp[0], id])
	root.size = ASPECTS[0][1]
	await frames(2)

# ------------------------------------------------------------------ Notizen

func _notizen() -> void:
	print("== Notizen: Bildfolgen ==")
	root.size = ASPECTS[0][1]
	gs.progress = {}
	gs.notes = {}
	gs.pages = {}
	var Story_: GDScript = load("res://scripts/universally/story.gd")
	for seq in ["welt1", "intro", "finale"]:
		Story_.call("mark_seen", seq)
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.tab = "geschichte"
	root.add_child(panel)
	await frames(4)
	var box: Control = panel.find_child("Story", true, false)
	var seqs := PackedStringArray()
	if box != null:
		for c in box.get_children():
			if str(c.name).begins_with("Seq_"):
				seqs.append(str(c.name))
	check(seqs == PackedStringArray(["Seq_intro", "Seq_welt1", "Seq_finale"]), "nur die gesehenen Bildfolgen, in ihrer Reihenfolge (%s)" % str(seqs))
	# Die Fetzen-Seiten („Welt 1 — Notizbuch“) bleiben; gemeint sind die Bildfolgen darunter.
	var any_label := false
	for c in box.get_children():
		if c is Label:
			any_label = true      # eine Zwischenüberschrift wie „Bildfolgen“
		if str(c.name).begins_with("Seq_"):
			for k in c.get_children():
				any_label = any_label or k is Label
	check(not any_label, "keine Zwischenüberschrift und keine Beschriftung bei den Bildfolgen (kein ‚Bildfolgen‘, ‚Vor Welt 1‘, ‚Ende von Welt N‘)")
	panel.queue_free()
	await frames(2)

	print("== Notizen: Heftseite beim Betreten ==")
	gs.progress = {}
	gs.pages = {}
	gs.notes = {}
	check(not gs.page_found("w01_04"), "vorher keine Seite 4")
	var sc := await _open("w01_04", 0)
	check(gs.page_found("w01_04") and gs.pages.size() == 1, "Level 4 betreten: Seite 4 ist gefunden, ohne Antippen, keine andere")
	var panel2: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel2.tab = "heftseiten"
	root.add_child(panel2)
	await frames(4)
	var grid: Control = panel2.find_child("PageGrid", true, false)
	var n_found := 0
	for slot in grid.get_children():
		n_found += 1 if slot.found else 0
	check(n_found == 1 and grid.get_child(3).found, "Notizen: genau Seite 4 steht da")
	panel2.queue_free()
	await frames(2)
	await _open("w01_13", 1)
	check(gs.page_found("w01_13"), "Bonus betreten (zweiter Raum): Seite 13")
	await _open("w02_01", 0)
	check(not gs.page_found("w02_01") and gs.pages.size() == 2, "andere Welten legen keine Seite an")

	print("== Alte Spielstände ==")
	write_save(JSON.stringify({"version": 9, "levels": {
		"w01_03": {"done": true, "thrifty": false, "drop": false, "room": 0},
		"w01_05": {"room": 2, "run_thrifty": true, "run_drop": false},
		"w01_12": {"done": true},
		"w02_01": {"done": true},
		"w01_07_01": {"done": true}},
		"pages": {"w01_09": true}, "secrets": {}, "settings": {}, "notes": {}, "map": {}}))
	gs._load(false)
	check(gs.page_found("w01_03") and gs.page_found("w01_05") and gs.page_found("w01_12") and gs.page_found("w01_09"),
		"alter Stand (v9): Seiten der geschafften/begonnenen Level und der alte pages-Eintrag gelten als gefunden")
	check(not gs.page_found("w01_04") and not gs.page_found("w02_01") and not gs.page_found("w01_07_01") and gs.pages.size() == 4,
		"andere Level, andere Welten und Raumkennungen bleiben ungefunden (%s)" % str(gs.pages.keys()))
	check(gs.SAVE_VERSION == 9, "Spielstandformat nicht geändert (Version %d)" % gs.SAVE_VERSION)
	# ältere Version (8) ohne pages: gleiche Regel
	write_save(JSON.stringify({"version": 8, "levels": {"w01_02": {"stars": [true, false, false], "solved": true}},
		"secrets": {}, "settings": {}, "notes": {}, "map": {}, "skins_shown": {}, "skins_kept": {}, "pieces": {}, "scenes": {}}))
	gs._load(false)
	check(gs.page_found("w01_02") and gs.pages.size() == 1, "Stand v8: Seite 2 gefunden")
	write_save(JSON.stringify({"version": 9, "levels": {}, "pages": {}}))
	gs._load(false)
	check(gs.pages.is_empty(), "leerer Stand: keine Seite")
