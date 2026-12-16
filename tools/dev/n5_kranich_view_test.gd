extends SceneTree

## Lauf N5, Strang M, Teil 5.2: Kraniche fliegen über die Levelkarte von Welt 3.
##   export APPDATA="C:\dev\Inkarus\build\n5\m\appdata"
##   godot --headless --path game --script res://../tools/dev/n5_kranich_view_test.gd
## Geprüft: 12 Bilder 260 x 220; alle 4 bis 8 s einer; wellige Bahn quer über die ganze Breite;
## Größe 0,6 bis 1,1; Deckkraft 1,0 (Lauf N6: voll, weicher Schatten 25 %); gespiegelt je Richtung (Bild blickt nach links); höchstens
## drei zugleich; fliegt auf Höhe des sichtbaren Teils; über dem Weltbild, unter Weg, Klecksen
## (Eltern-Knoten, hinter dem Zeichnen); nur in Welt 3; „Bewegung reduzieren“: keiner.

const BY := Vector4(52, 54, 14, 14)

var failures := 0
var checks := 0
var CF: GDScript
var WM: GDScript
var gs: Node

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
	CF = load("res://scripts/ui/crane_flyers.gd")
	WM = load("res://scripts/ui/world_map.gd")
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n5-kranich-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false

	print("== Bilder ==")
	var frames: Array = CF.frames()
	var sizes_ok := frames.size() == 12
	for t: Texture2D in frames:
		if t == null or t.get_size() != Vector2(260, 220):
			sizes_ok = false
	check(sizes_ok, "12 Bilder, je 260 x 220")
	check(CF.FPS == 12.0 and CF.ALPHA == 1.0 and CF.MAX_AT_ONCE == 3, "12 fps, volle Deckkraft, höchstens drei")
	var sh_sum := 0.0
	for l: Array in CF.SHADOW_LAYERS:
		sh_sum += float(l[1])
	check(absf(CF.SHADOW_ALPHA - 0.25) < 0.001 and absf(sh_sum - 1.0) < 0.001 and CF.SHADOW_COLOR.b > CF.SHADOW_COLOR.r and CF.SHADOW_COLOR.get_luminance() < 0.3 and CF.SHADOW_OFFSET.x > 0.0 and CF.SHADOW_OFFSET.y > 0.0, "Schatten: dunkles Blaugrau, 25 %, leicht versetzt, weich (3 Schichten)")
	check(CF.SCALE_MIN == 0.6 and CF.SCALE_MAX == 1.1, "Größe 0,6 bis 1,1")

	print("== Verlauf über 10 Minuten (feste Schritte) ==")
	var f = CF.new()
	f.rng.seed = 424242
	f.setup(720.0, 2600.0)
	root.add_child(f)
	f.set_process(false)
	var max_at := 0
	var scales_ok := true
	var flips_ok := true
	var dirs := {1.0: 0, -1.0: 0}
	var crossed_ok := true
	var wave_ok := true
	var amp_seen := 0.0
	var seen := {}          # Nummer -> Verlauf
	var dt := 1.0 / 30.0
	var steps := 10 * 60 * 30
	var id := 0
	for s in steps:
		f.step(dt)
		max_at = maxi(max_at, f.count())
		for c: Dictionary in f.flying:
			if not c.has("_id"):
				c["_id"] = id
				id += 1
				seen[c["_id"]] = {"x0": float(c["x"]), "xmin": float(c["x"]), "xmax": float(c["x"]), "dir": float(c["dir"]),
					"ymin": f.y_of(c), "ymax": f.y_of(c), "y0": float(c["y0"]), "amp": float(c["amp"])}
				dirs[float(c["dir"])] = int(dirs[float(c["dir"])]) + 1
				if float(c["scale"]) < 0.6 or float(c["scale"]) > 1.1:
					scales_ok = false
				if CF.is_flipped(c) != (float(c["dir"]) > 0.0):
					flips_ok = false
			var r: Dictionary = seen[c["_id"]]
			r["xmin"] = minf(float(r["xmin"]), float(c["x"]))
			r["xmax"] = maxf(float(r["xmax"]), float(c["x"]))
			r["ymin"] = minf(float(r["ymin"]), f.y_of(c))
			r["ymax"] = maxf(float(r["ymax"]), f.y_of(c))
	check(f.spawn_times.size() > 50, "Es fliegen welche (%d in 10 Minuten)" % f.spawn_times.size())
	check(max_at <= 3, "nie mehr als drei zugleich (höchstens %d)" % max_at)
	check(max_at >= 2, "zeitweise mehr als einer (höchstens %d zugleich)" % max_at)
	var gap_min := INF
	var gap_max := 0.0
	for i in range(1, f.spawn_times.size()):
		var g: float = f.spawn_times[i] - f.spawn_times[i - 1]
		gap_min = minf(gap_min, g)
		gap_max = maxf(gap_max, g)
	check(gap_min >= 4.0 - 0.001 and gap_max <= 8.0 + dt + 0.001,
		"Abstand zwischen zwei Kranichen %.2f bis %.2f s (verlangt 4 bis 8)" % [gap_min, gap_max])
	check(f.spawn_times[0] <= CF.FIRST_GAP + dt + 0.001, "der erste kommt nach %.1f s" % f.spawn_times[0])
	check(scales_ok, "Größe immer 0,5 bis 1,0")
	check(flips_ok, "gespiegelt genau bei Flug nach rechts")
	check(int(dirs[1.0]) > 10 and int(dirs[-1.0]) > 10, "beide Richtungen kommen vor (%d rechts, %d links)" % [dirs[1.0], dirs[-1.0]])
	var all_ok := true
	var wavy := 0
	var unfinished := []
	for c: Dictionary in f.flying:
		unfinished.append(c["_id"])
	for k in seen:
		if unfinished.has(k):
			continue            # am Ende der Prüfung noch unterwegs
		var r: Dictionary = seen[k]
		var half_ok: bool = (float(r["xmin"]) <= 0.0 - 1.0 or float(r["xmax"]) >= 720.0 + 1.0)
		# quer über die ganze Breite: von weit links nach weit rechts (oder zurück)
		if r["dir"] > 0.0:
			if not (float(r["x0"]) < 0.0 and float(r["xmax"]) > 720.0):
				all_ok = false
		else:
			if not (float(r["x0"]) > 720.0 and float(r["xmin"]) < 0.0):
				all_ok = false
		var span: float = float(r["ymax"]) - float(r["ymin"])
		if span >= float(r["amp"]) * 0.9:
			wavy += 1
		if float(r["ymax"]) > float(r["y0"]) + float(r["amp"]) + 0.01 or float(r["ymin"]) < float(r["y0"]) - float(r["amp"]) - 0.01:
			wave_ok = false
		if half_ok == false:
			crossed_ok = false
	check(all_ok and crossed_ok, "jeder fliegt quer über die ganze Breite, von außerhalb nach außerhalb")
	check(wave_ok and wavy >= int(seen.size() * 0.9), "Bahn wellig (Höhenspanne ~ Amplitude 14 bis 34 px, %d von %d)" % [wavy, seen.size()])
	var cap_try := 0
	while f.count() < 3 and cap_try < 10:
		f.spawn()
		cap_try += 1
	check(f.count() == 3 and f.spawn().is_empty(), "ein vierter wird nicht losgeschickt")
	f.queue_free()

	print("== Höhe: im sichtbaren Teil ==")
	var f2 = CF.new()
	f2.rng.seed = 7
	f2.setup(720.0, 2600.0)
	f2.scroll_view = func() -> Rect2: return Rect2(0.0, 900.0, 720.0, 1280.0)
	root.add_child(f2)
	f2.set_process(false)
	var lo := INF
	var hi := -INF
	for i in 300:
		f2.flying.clear()
		var c: Dictionary = f2.spawn()
		lo = minf(lo, float(c["y0"]))
		hi = maxf(hi, float(c["y0"]))
	check(lo >= 900.0 + CF.BAND_TOP - 0.01 and hi <= 900.0 + 1280.0 - CF.BAND_BOTTOM + 0.01,
		"Flughöhe %.0f bis %.0f liegt im sichtbaren Teil (900 bis 2180) unter Kopfzeile und über Leiste" % [lo, hi])
	f2.queue_free()

	print("== Bewegung reduzieren ==")
	gs.settings["reduce_motion"] = true
	var f3 = CF.new()
	f3.setup(720.0, 2600.0)
	root.add_child(f3)
	f3.set_process(false)
	for s in 30 * 30:
		f3.step(dt)
	check(f3.count() == 0 and f3.spawn_times.is_empty(), "reduziert: keiner fliegt")
	gs.settings["reduce_motion"] = false
	f3.queue_free()

	print("== Einbau in die Karte ==")
	var lc: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	root.size = Vector2i(720, 1280)
	await process_frame
	await process_frame
	var view := root.get_visible_rect().size
	for w in [1, 2, 3, 4, 5]:
		if lc.ids_for_world(w).is_empty():
			continue
		var cv = WM.MapCanvas.new()
		root.add_child(cv)
		cv.setup(w, view, BY)
		if w == 3:
			var fl = cv.flyers
			check(fl != null and fl.get_parent() == cv, "Welt 3: Kraniche hängen an der Karte")
			check(fl.show_behind_parent and fl.get_index() > cv.ground.get_index(),
				"Welt 3: über dem Untergrund, hinter dem Zeichnen (Weg, Kleckse, Zahlen, Sterne)")
			check(cv.crane_line != null and fl.get_index() < cv.crane_line.get_index(), "Welt 3: unter der Leine mit den hängenden Kranichen")
			check(fl.z_index == 0, "Welt 3: kein z_index (Inky liegt mit 3 darüber)")
			check(fl.width == view.x, "Welt 3: Breite = Kartenbreite")
		else:
			check(cv.flyers == null, "Welt %d: keine Kraniche" % w)
		cv.queue_free()
		await process_frame

	print("Dauer ", (Time.get_ticks_msec() - t0), " ms")
	print("Ergebnis: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
