extends SceneTree

## Lauf N5, Strang M, Teil 5.3: Levelkarte von Welt 5 mit neuem Hintergrund und glücklichem Frosch.
##   export APPDATA="C:\dev\Inkarus\build\n5\m\appdata"
##   godot --headless --path game --script res://../tools/dev/n5_frosch_view_test.gd
## Geprüft: Karte 1080 x 3840 auf Schirmbreite eingepasst (unten bündig über der Leiste), bei höherer
## Karte setzt sich der Himmel in seiner Farbe fort (Randfarbe = oberste Zeile des Bildes); keine
## alten Striche, Vögel, Wolke, Sonne (kein Blatt); Frosch bei (260, 3520) in Bildkoordinaten auf dem
## Seerosenblatt (Pixel grün), Fuß-Mitte (150, 264), 12 Bilder 300 x 300 bei 10 fps; Schatten; Tippen =
## extra Hüpfer + Quak-Slot (nicht während eines Hüpfers; reduziert: nur Quak); Knoten innerhalb des
## Bildes, nicht auf dem Frosch, mit Abstand; Tippen auf Knoten startet nicht den Frosch.

const ASPECTS := [["9:16", Vector2i(720, 1280)], ["3:4", Vector2i(960, 1280)], ["9:22", Vector2i(720, 1760)]]
const BY := Vector4(52, 54, 14, 14)

var failures := 0
var checks := 0
var WM: GDScript
var MT: GDScript
var MF: GDScript
var gs: Node
var sb: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	create_timer(120).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var t0 := Time.get_ticks_msec()
	WM = load("res://scripts/ui/world_map.gd")
	MT = load("res://scripts/ui/map_tusche.gd")
	MF = load("res://scripts/ui/map_frog.gd")
	gs = root.get_node("GameState")
	sb = root.get_node("SoundBank")
	gs.save_path = "res://../build/n5-frosch-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	var lc: GDScript = load("res://scripts/puzzle/level_catalog.gd")

	print("== Bilder ==")
	var map_tex: Texture2D = MT.texture()
	check(map_tex != null and map_tex.get_size() == Vector2(1080, 3840), "Karte 1080 x 3840 (%s)" % map_tex.get_size())
	var frames: Array = MF.frames()
	var ok := frames.size() == 12
	for t: Texture2D in frames:
		if t == null or t.get_size() != Vector2(300, 300):
			ok = false
	check(ok, "Frosch: 12 Bilder, je 300 x 300")
	check(MF.FPS == 10.0 and MF.FOOT == Vector2(150, 264), "10 fps, Fuß-Mitte (150, 264)")
	check(MT.FROG_AT == Vector2(260, 3520), "Frosch bei (260, 3520) in Bildkoordinaten")
	var mimg := map_tex.get_image()
	var padc := mimg.get_pixel(260, 3535)
	check(padc.g > padc.r + 0.08 and padc.g > padc.b + 0.05, "dort liegt das große Seerosenblatt (Pixel grün: %s)" % padc)
	# Randfarbe = oberste Zeile (gemittelt über die Breite)
	var top := Color(0, 0, 0)
	for x in range(500, 580, 2):
		for y in 8:
			top += mimg.get_pixel(x, y)
	top = top / 320.0
	var rimg := (MT.rand_texture() as Texture2D).get_image()
	var rc := rimg.get_pixel(32, 0)
	check(absf(rc.r - top.r) < 0.03 and absf(rc.g - top.g) < 0.03 and absf(rc.b - top.b) < 0.03,
		"Himmel setzt sich in der Farbe der obersten Bildzeilen fort (Mitte) (%s ~ %s)" % [rc, top])
	check(rimg.get_pixel(5, 0) == rimg.get_pixel(5, 1) and rimg.get_pixel(5, 2) == rimg.get_pixel(5, 3), "Randbild: Zeilen paarweise gleich")
	mimg = null

	print("== Einpassung auf drei Seitenverhältnissen ==")
	var sound_slot_ok: bool = sb.has_sound("frog_quak") and sb.path_for("frog_quak").ends_with("frog_quak.ogg")
	check(sound_slot_ok, "Quak-Slot hat seine eigene Datei frog_quak.ogg (%s)" % sb.path_for("frog_quak"))
	check(float(sb.SLOT_DB.get("frog_quak", 0.0)) <= -3.0 and sb.ALIASES.is_empty(), "leise: Pegelabzug %.0f dB, keine Ersatzlösung mehr" % float(sb.SLOT_DB.get("frog_quak", 0.0)))
	for asp: Array in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		var cv = WM.MapCanvas.new()
		root.add_child(cv)
		cv.setup(5, view, BY)
		var tu = cv.tusche
		var k: float = view.x / 1080.0
		# Lauf N6, E: Die Stücke von „Neuer Morgen“ liegen wieder über dem Kartenbild (ohne Papier,
		# ohne Vorzeichnung, ohne Lichter); das alte Blatt aus Strichen mit Papier ist weiter weg.
		check(tu != null and cv.sheet != null and not cv.sheet.show_paper and not cv.sheet.show_base and not cv.sheet.show_lights,
			"%s: Stücke über dem Kartenbild, kein Papier, keine Vorzeichnung, keine Lichter" % asp[0])
		check(absf(tu.k - k) < 0.0001 and absf(MT.image_height(view.x) - 3840.0 * k) < 0.01, "%s: Bild auf Breite %.0f eingepasst (Faktor %.3f)" % [asp[0], view.x, k])
		var below: float = WM.MARGIN_BOTTOM + BY.y
		check(absf(tu.image_top + MT.image_height(view.x) + below - cv.size.y) < 0.5,
			"%s: Bild endet über der Leiste (unten %.0f frei), Karte %.0f hoch" % [asp[0], below, cv.size.y])
		check(tu.image_top >= WM.MARGIN_TOP + BY.x - 0.5, "%s: oben Platz für die Kopfzeile (%.0f)" % [asp[0], tu.image_top])
		var fr = tu.frog
		check(fr.position.is_equal_approx(tu.to_content(Vector2(260, 3520))), "%s: Frosch bei Bildpunkt (260, 3520) = Inhaltsort %s" % [asp[0], fr.position])
		check(fr.scale.is_equal_approx(Vector2(k, k)), "%s: Frosch so groß skaliert wie die Karte (%.3f)" % [asp[0], k])
		check(tu.show_behind_parent and tu.get_index() >= 0 and tu.get_parent() == cv, "%s: Karte und Frosch hinter Knoten und Weg" % asp[0])
		# Knoten
		var pts: Dictionary = cv.points
		var ids_w5: PackedStringArray = lc.ids_for_world(5)
		var all_in := true
		var apart := true
		var off_frog := true
		var hit_r: Rect2 = fr.HIT
		var frog_rect := Rect2(fr.position + hit_r.position * k, hit_r.size * k).grow(30.0)
		var img_rect := Rect2(0, tu.image_top, view.x, MT.image_height(view.x))
		for id in ids_w5:
			if not pts.has(id):
				all_in = false
				continue
			var p: Vector2 = pts[id]
			if not img_rect.grow(-30.0).has_point(p):
				all_in = false
			if frog_rect.has_point(p):
				off_frog = false
			for id2 in ids_w5:
				if id2 != id and pts.has(id2) and (pts[id2] as Vector2).distance_to(p) < 110.0:
					apart = false
		check(all_in and pts.size() == ids_w5.size(), "%s: alle %d Knoten liegen im Bild" % [asp[0], ids_w5.size()])
		check(apart, "%s: Knoten mindestens 110 px auseinander" % asp[0])
		check(off_frog, "%s: kein Knoten auf dem Frosch" % asp[0])
		# der Aufbau wächst mit dem Spielstand nicht: Knoten fest
		var again = WM.MapCanvas.new()
		root.add_child(again)
		again.setup(5, view, BY)
		var same := true
		for id in pts:
			if not (again.points[id] as Vector2).is_equal_approx(pts[id]):
				same = false
		check(same, "%s: Knoten fest an ihrem Platz" % asp[0])
		again.queue_free()
		cv.queue_free()
		await process_frame

	print("== Höhere Karte als das Bild: Himmel geht weiter ==")
	root.size = Vector2i(720, 1280)
	await process_frame
	await process_frame
	var tall = WM.MapCanvas.new()
	root.add_child(tall)
	tall.setup(5, Vector2(720, 4200), BY)
	check(tall.size.y == 4200.0 and tall.tusche.image_top > 900.0, "Karte 4200 hoch: Bild steht unten, oben %.0f px Himmel" % tall.tusche.image_top)
	check(absf(tall.tusche.image_top + MT.image_height(720.0) + WM.MARGIN_BOTTOM + BY.y - 4200.0) < 0.5, "Bild bleibt unten bündig")
	tall.queue_free()
	await process_frame

	print("== Frosch: Tippen ==")
	root.size = Vector2i(720, 1280)
	await process_frame
	await process_frame
	var cv2 = WM.MapCanvas.new()
	root.add_child(cv2)
	cv2.setup(5, root.get_visible_rect().size, BY)
	var fg = cv2.tusche.frog
	fg.set_process(false)
	var tapped: Array[String] = []
	cv2.node_tapped.connect(func(id: String) -> void: tapped.append(id))
	sb.log_enabled = true
	sb.hush = true
	sb.asked.clear()
	check(fg.frame_index() == 0 and fg.hops == 0 and fg.hop_t < 0.0, "Start: Frosch sitzt, Bild 0")
	fg.step(0.35)
	check(fg.frame_index() == 3, "Bildfolge läuft mit 10 fps (nach 0,35 s Bild %d)" % fg.frame_index())
	fg.step(1.0 - 0.35)
	check(fg.frame_index() == 10, "Schleife: nach 1,0 s Bild %d" % fg.frame_index())
	cv2.tap(fg.position + Vector2(0.0, -60.0))
	check(fg.hops == 1 and sb.asked.has("frog_quak"), "Tippen auf den Frosch: extra Hüpfer und Quaken (%s)" % [sb.asked])
	check(tapped.is_empty(), "…und kein Knoten wird angetippt")
	fg.step(0.3)
	check(fg.lift() > 30.0, "mitten im Hüpfer ist er oben (%.0f Bildpunkte)" % fg.lift())
	cv2.tap(fg.position + Vector2(0.0, -60.0))
	check(fg.hops == 1, "während des Hüpfers zählt ein weiteres Tippen nicht")
	fg.step(0.5)
	check(fg.lift() == 0.0 and fg.hop_t < 0.0, "danach sitzt er wieder auf dem Blatt")
	cv2.tap(fg.position + Vector2(0.0, -60.0))
	check(fg.hops == 2, "danach hüpft er wieder")
	fg.step(1.0)
	# Knoten tippen
	var first_id: String = lc.ids_for_world(5)[0]
	cv2.tap(cv2.points[first_id])
	check(tapped == [first_id] and fg.hops == 2, "Tippen auf einen Knoten wählt das Level, der Frosch bleibt")
	cv2.tap(fg.position + Vector2(300.0, -200.0))
	check(fg.hops == 2, "Tippen daneben tut dem Frosch nichts")
	# Bewegung reduzieren
	gs.settings["reduce_motion"] = true
	sb.asked.clear()
	cv2.tap(fg.position + Vector2(0.0, -60.0))
	fg.step(0.3)
	check(fg.hops == 3 and sb.asked.has("frog_quak") and fg.lift() == 0.0 and fg.frame_index() == 0,
		"reduziert: nur Quaken, kein Hüpfer, steht still im ersten Bild")
	gs.settings["reduce_motion"] = false
	sb.log_enabled = false
	sb.hush = false
	cv2.queue_free()
	await process_frame

	print("== Andere Welten: kein Kartenbild, kein Frosch ==")
	for w in [1, 2, 3, 4]:
		if lc.ids_for_world(w).is_empty():
			continue
		var co = WM.MapCanvas.new()
		root.add_child(co)
		co.setup(w, root.get_visible_rect().size, BY)
		check(co.tusche == null, "Welt %d: kein Frosch" % w)
		co.queue_free()
		await process_frame

	print("Dauer ", (Time.get_ticks_msec() - t0), " ms")
	print("Ergebnis: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
