extends SceneTree

## Lauf N11: Heftseiten mit FRISCHEM Spielstand, so wie Kiki nach der Neuinstallation spielt.
##   export APPDATA="C:\dev\Inkarus\build\n11\appdata" INKARUS_LANG=de
##   Im Editor-Projekt:  godot --resolution 1080x1920 --path game --script res://../tools/dev/n11_heftseiten_view_test.gd
##   Auf dem Export:     godot --main-pack <pck> --resolution 1080x1920 --script <ABS>/n11_heftseiten_view_test.gd
## (die .pck: `godot --headless --path game --export-pack "Android Release" <pck>` mit den Presets aus dem Repo)
## Die Pruefungen brauchen nichts ausserhalb von `res://` und `user://`: Bilder per `load()`, Spielstand-Datei per
## `user://`. Mit Fenster (kein --headless) kommt zusaetzlich die Pixelmessung (Raum mit und ohne Zeichnung gerendert,
## Anteil der Strichpixel, die man sieht, wie in der N3-Messung); ohne Fenster steht dafuer SKIP.
## Geprueft wird:
##  1. Dateien: alle 13 Heftseiten (voll, klein), 13 Zeichnungen, englische Fassungen von 6 und 12 sind als Ressource da,
##     laden, haben die Groesse 860 x 1100 bzw. 0,7 davon und echte Strichpixel.
##  2. Frischer Spielstand, Raum betreten (ganzes Level wie im Spiel, w01_04, w01_08, w01_12, w01_01, w01_13):
##     Ebene `SheetDrawing` da, sichtbar, 80 %, richtige Zeichnung, auf dem Schirm; Seite VOR dem Betreten nicht gefunden,
##     danach gefunden UND in der Spielstand-Datei; nach dem Neuladen der Datei noch da.
##  3. Notizen -> Heftseiten zeigt genau die gefundenen Seiten.
##  4. Weltkarte Welt 1 hat die 13 Seiten unter den Klecksen (Plaene, Bilder geladen).
##  5. Alter Spielstand (Fortschritt ohne `pages`): Seiten der begonnenen Level gelten als gefunden.
##  6. (mit Fenster) Zeichnung im Raum ist zu sehen: Anteil sichtbarer Strichpixel je Raum.
const SAVE := "user://n11-heftseiten-test.save"
var VIEW := Vector2i(1080, 1920)   # mit `-- --view=1080x2400` ein anderes Format
## Mindestanteil der Strichpixel, die im Raum sichtbar sein muessen (N3: "fast nichts" unter 12 %).
const MIN_SICHTBAR := 0.12
const SCHWELLE := 6

var gs: Node
var failures := 0
var checks := 0
var MP: GDScript
var SD: GDScript
var windowed := false

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _lang() -> String:
	return load("res://scripts/universally/lang.gd").call("current")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func wait(t: float) -> void:
	await create_timer(t).timeout

func write_save(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func saved_pages() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return (d as Dictionary).get("pages", {}) if typeof(d) == TYPE_DICTIONARY else {}

func _run() -> void:
	await process_frame
	create_timer(300).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	windowed = DisplayServer.get_name() != "headless"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var wh := a.substr(7).split("x")
			VIEW = Vector2i(int(wh[0]), int(wh[1]))
	# Im Paket fehlen die Originaldateien (nur .import und .ctex): dort laeuft die Pruefung wie auf dem Handy.
	var has_src := FileAccess.file_exists("res://textures/map/heftseiten/zeichnung/zeichnung_08.webp")
	print("Lauf auf: ", "Projektordner (Originale da)" if has_src else "Export-Paket (nur importierte Bilder)",
		", Anzeige: ", DisplayServer.get_name(), ", Fenster ", VIEW)
	gs = root.get_node("GameState")
	MP = load("res://scripts/ui/map_pages.gd")
	SD = load("res://scripts/puzzle/sheet_drawing.gd")
	gs.save_path = SAVE
	gs.settings["reduce_motion"] = true
	root.size = VIEW
	_dateien()
	await _raeume()
	await _notizen()
	await _karte()
	await _alt()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ------------------------------------------------------------------ 1. Dateien

func _strich_anteil(img: Image) -> float:
	var n := 0
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			if img.get_pixel(x, y).a >= 0.5:
				n += 1
	return float(n) / float((w / 2) * (h / 2))

func _dateien() -> void:
	print("== Dateien (aus dem Paket geladen) ==")
	var bad := PackedStringArray()
	var thin := PackedStringArray()
	for p in 13:
		for lang in ["de", "en"]:
			for kind in ["voll", "klein"]:
				var path: String = MP.tex_path(p, kind, lang)
				if not ResourceLoader.exists(path):
					bad.append("fehlt " + path)
					continue
				var t := load(path) as Texture2D
				if t == null:
					bad.append("lädt nicht " + path)
					continue
				var want := Vector2i(860, 1100) if kind == "voll" else Vector2i(602, 770)
				if t.get_size() != Vector2(want):
					bad.append("Größe %s %s (erwartet %s)" % [path, t.get_size(), want])
			var dpath: String = MP.drawing_path(p, lang)
			if not ResourceLoader.exists(dpath):
				bad.append("fehlt " + dpath)
				continue
			var dt := load(dpath) as Texture2D
			if dt == null or dt.get_size() != Vector2(860, 1100):
				bad.append("Zeichnung lädt nicht oder falsche Größe: " + dpath)
				continue
			var share := _strich_anteil(dt.get_image())
			if share < 0.002:
				thin.append("%s %.2f %%" % [dpath, share * 100.0])
	for b in bad:
		print("     ", b)
	for b in thin:
		print("     kaum Striche: ", b)
	check(bad.is_empty(), "alle Heftseiten (voll, klein), alle Zeichnungen, die englischen Fassungen: da, laden, richtige Größe")
	check(thin.is_empty(), "jede Zeichnung hat Strichpixel (mehr als 0,2 % der Fläche)")

# ------------------------------------------------------------------ 2. Räume mit frischem Spielstand

func _open(id: String) -> Node:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	cls.next_level_path = cat.path_for(id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.2)
	var sc := current_scene
	sc.hud.hide_notes()
	await wait(0.6)
	return sc

func _fresh() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	gs.save_path = SAVE
	gs._load(false)
	gs.wipe()

func _screen_ok(sc: Node) -> bool:
	var d: Node = sc.backdrop.drawing
	var view := Vector2(root.get_visible_rect().size)
	var r: Rect2 = SD.call("n7_rect", view, d.tex.get_size())
	# die Seite (Mitte des Bildes, halbe Breite 330) liegt ganz auf dem Schirm
	var s := r.size.x / 860.0
	var page := Rect2(r.position + Vector2(100, 100) * s, Vector2(660, 880) * s)
	return Rect2(Vector2.ZERO, view).encloses(page)

func _raeume() -> void:
	print("== Frischer Spielstand: Raum betreten ==")
	_fresh()
	check(gs.pages.is_empty() and saved_pages().is_empty(), "frischer Stand: keine Seite")
	for id: String in ["w01_01", "w01_04", "w01_08", "w01_12", "w01_13"]:
		var before: bool = gs.page_found(id)
		var sc := await _open(id)
		var d: Node = sc.backdrop.drawing if sc.backdrop != null else null
		check(not before, "%s: vor dem Betreten nicht gefunden" % id)
		check(d != null and d.visible and d.tex != null and d.tex.resource_path == MP.page_drawing_path(id, _lang()),
			"%s: Ebene SheetDrawing da, sichtbar, richtige Zeichnung (%s)" % [id, d.tex.resource_path if d != null and d.tex != null else "-"])
		check(d != null and absf(d.modulate.a - 0.8) < 0.001 and d.material == null and d.get_parent() == sc.backdrop and d.get_index() > sc.backdrop.back.get_index(),
			"%s: 80 %%, scharf, über dem Grund" % id)
		check(d != null and _screen_ok(sc), "%s: Seite liegt ganz auf dem Schirm" % id)
		check(gs.page_found(id) and saved_pages().has(id), "%s: nach dem Betreten gefunden UND in der Spielstand-Datei" % id)
		if windowed:
			await _messen(sc, id)
	check(saved_pages().size() == 5, "genau die fünf betretenen Seiten stehen im Spielstand (%s)" % str(saved_pages().keys()))
	gs.pages = {}
	gs._load(false)
	check(gs.page_found("w01_08") and gs.page_found("w01_13"), "Datei neu geladen: Seiten noch da")

## Raum mit und ohne Zeichnung rendern; Anteil der Strichpixel, die sich unterscheiden.
func _messen(sc: Node, id: String) -> void:
	var d: Node = sc.backdrop.drawing
	await RenderingServer.frame_post_draw
	var a := root.get_texture().get_image()
	d.visible = false
	await frames(2)
	await RenderingServer.frame_post_draw
	var b := root.get_texture().get_image()
	d.visible = true
	var view := Vector2(root.get_visible_rect().size)
	var r: Rect2 = SD.call("n7_rect", view, d.tex.get_size())
	var timg: Image = d.tex.get_image()
	var k := r.size.x / float(timg.get_width())
	var sx := float(a.get_width()) / view.x
	var strokes := 0
	var seen := 0
	for y in range(0, timg.get_height(), 2):
		for x in range(0, timg.get_width(), 2):
			if timg.get_pixel(x, y).a < 0.5:
				continue
			var px := int((r.position.x + (float(x) + 0.5) * k) * sx)
			var py := int((r.position.y + (float(y) + 0.5) * k) * sx)
			if px < 0 or py < 0 or px >= a.get_width() or py >= a.get_height():
				continue
			strokes += 1
			var ca := a.get_pixel(px, py)
			var cb := b.get_pixel(px, py)
			var diff := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0
			if diff >= SCHWELLE:
				seen += 1
	var share := float(seen) / float(maxi(strokes, 1))
	print("     Messung %s: %d Strichpixel, %.1f %% zu sehen" % [id, strokes, share * 100.0])
	# Seite 12 und 13 haben fast nur Striche unter dem Raum (N3: 4 %); darum dort eine niedrigere Schwelle.
	var floor_share := 0.04 if id == "w01_12" else MIN_SICHTBAR
	check(share >= floor_share, "%s: Zeichnung im Raum zu sehen (%.1f %% der Strichpixel, mindestens %.0f %%)" % [id, share * 100.0, floor_share * 100.0])

# ------------------------------------------------------------------ 3. Notizen

func _notizen() -> void:
	print("== Notizen -> Heftseiten ==")
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.tab = "heftseiten"
	root.add_child(panel)
	await frames(4)
	var grid: Control = panel.find_child("PageGrid", true, false)
	var found: Array[int] = []
	if grid != null:
		for i in grid.get_child_count():
			if grid.get_child(i).found:
				found.append(i + 1)
	check(grid != null and grid.get_child_count() == 13, "13 Plätze")
	check(found == [1, 4, 8, 12, 13], "genau die betretenen Seiten stehen da (%s)" % str(found))
	var tex_ok := true
	if grid != null:
		for i in grid.get_child_count():
			var slot: Node = grid.get_child(i)
			if slot.found and slot._tex == null:
				tex_ok = false
	check(tex_ok, "jede gefundene Seite hat ihr Bild geladen")
	panel.queue_free()
	await frames(2)

# ------------------------------------------------------------------ 4. Weltkarte

func _karte() -> void:
	print("== Weltkarte Welt 1 ==")
	gs.map_pos = {"world": 1, "level": "w01_01"}
	load("res://scripts/ui/world_map.gd").set("open_overview", false)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.5)
	var wm := current_scene
	var pages: Node = wm.canvas.pages if wm.get("canvas") != null else null
	check(pages != null, "Heftseiten-Ebene der Karte da")
	if pages != null:
		check(pages.plans.size() == 13, "13 Seiten unter den Klecksen (%d)" % pages.plans.size())
		var all_tex := true
		for p in 13:
			for kind in ["karte", "klein"]:
				all_tex = all_tex and load(MP.tex_path(p, kind, _lang())) != null
		check(all_tex, "Bilder der Seiten für die Karte laden")
		var unlocked := 0
		for pl: Dictionary in pages.plans:
			if pl.get("unlocked", false):
				unlocked += 1
		check(unlocked >= 1, "frischer Stand: Level 1 ist frei, seine Seite nicht blass (%d frei)" % unlocked)

# ------------------------------------------------------------------ 5. Alter Spielstand

func _alt() -> void:
	print("== Alter Spielstand ==")
	write_save(JSON.stringify({"version": 9, "levels": {
		"w01_03": {"done": true, "thrifty": false, "drop": false, "room": 0},
		"w01_05": {"room": 2, "run_thrifty": true, "run_drop": false}},
		"pages": {}, "secrets": {}, "settings": {}, "notes": {}, "map": {}}))
	gs._load(false)
	check(gs.page_found("w01_03") and gs.page_found("w01_05") and not gs.page_found("w01_04"),
		"alter Stand: Seiten der begonnenen Level gelten als gefunden, andere nicht")
	var sc := await _open("w01_04")
	check(gs.page_found("w01_04") and sc.backdrop.drawing != null, "alter Stand: Level 4 betreten, Seite und Zeichnung da")
