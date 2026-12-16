extends SceneTree

## Lauf N5, Strang M, Teil 5.1: Die Schriftrolle von Welt 2 brennt.
##   export APPDATA="C:\dev\Inkarus\build\n5\m\appdata"
##   godot --headless --path game --script res://../tools/dev/n5_brand_view_test.gd
## Geprüft: Anteil = geschaffte Level / 13; bei 0 brennt nichts dazu, bei 13 große Teile; fest je
## Anteil (gleiches Feld bei jedem Bau, jeder Anteil enthält den davor); nie verbrannt: 60 px um
## jeden Weg und jeden Klecks (auf 9:16, 9:22 und 3:4, bei vollem Anteil); weiche Überblendung
## (Tween), bei „Bewegung reduzieren“ sofort; Zählung (frisch geschafftes Level zählt erst nach
## dem Nachrücken); Brand nur in Welt 2; Brandlöcher-Maske passt zum Weltbild; liegt über dem
## Untergrund und unter dem Gezeichneten.

const ASPECTS := [["9:16", Vector2i(720, 1280)], ["9:22", Vector2i(720, 1760)], ["3:4", Vector2i(960, 1280)]]
const BY := Vector4(52, 54, 14, 14)

var failures := 0
var checks := 0
var WM: GDScript
var MB: GDScript
var MG: GDScript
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
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var t0 := Time.get_ticks_msec()
	WM = load("res://scripts/ui/world_map.gd")
	MB = load("res://scripts/ui/map_burn.gd")
	MG = load("res://scripts/ui/map_ground.gd")
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n5-brand-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false

	print("== Anteil ==")
	check(MB.TOTAL == 13, "Teiler 13")
	check(is_equal_approx(MB.share(0), 0.0) and is_equal_approx(MB.share(4), 4.0 / 13.0)
		and is_equal_approx(MB.share(13), 1.0) and is_equal_approx(MB.share(20), 1.0),
		"Anteil = geschaffte / 13, nie über 1")
	var lc: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var ids: PackedStringArray = lc.ids_for_world(2)
	check(ids.size() == 13, "Welt 2 hat 13 Level (%d)" % ids.size())

	print("== Zählung ==")
	check(WM.burn_count(2, {}) == 0, "nichts geschafft: 0")
	for i in 4:
		gs.progress[ids[i]] = {"done": true}
	check(WM.burn_count(2, {}) == 4, "vier geschafft: 4")
	check(WM.burn_count(1, {}) == 0, "andere Welt zählt nicht")
	var res := {"id": ids[3], "before": [false, false, false]}
	check(WM.burn_count(2, res) == 3, "gerade zum ersten Mal geschafftes Level zählt noch nicht (3)")
	res = {"id": ids[3], "before": [true, false, false]}
	check(WM.burn_count(2, res) == 4, "schon früher geschafftes Level zählt")
	gs.progress = {}

	print("== Brandlöcher-Maske ==")
	var holes := (load(MB.HOLES) as Texture2D).get_image()
	check(holes.get_size() == Vector2i(161, 350), "Maske 161 x 350 (%s)" % holes.get_size())
	var hinten := load("res://textures/worlds/w2_1_hinten.jpg") as Texture2D
	var hs := hinten.get_size()
	var himg := hinten.get_image()
	var bad := 0
	var n_h := 0
	for j in range(2, holes.get_height() - 2, 9):
		for i in range(2, holes.get_width() - 2, 7):
			var dark := himg.get_pixel(int((float(i) + 0.5) / 161.0 * hs.x), int((float(j) + 0.5) / 350.0 * hs.y)).get_luminance() < 0.29
			var hole := holes.get_pixel(i, j).r > 0.5
			n_h += 1
			if dark != hole:
				bad += 1
	check(float(bad) / float(n_h) < 0.06, "Maske passt zu den dunklen Stellen des Weltbilds (%d von %d weichen ab)" % [bad, n_h])
	himg = null

	print("== Weltbild-Zeile (gespiegelt gestapelt) ==")
	var v0: float = MG.back_v(2.0, 2.0)       # ganz unten
	var v1: float = MG.back_v(2.0, 0.0)       # ganz oben
	check(absf(v0 - 1.0) < 0.001, "ganz unten: Bildzeile 1 (%.3f)" % v0)
	check(v1 >= 0.0 and v1 <= 1.0, "ganz oben liegt im Bild (%.3f)" % v1)
	var cont := true
	var prev: float = MG.back_v(2.37, 0.0)
	for k in range(1, 400):
		var cur: float = MG.back_v(2.37, 2.37 * float(k) / 399.0)
		if absf(cur - prev) > 0.02:
			cont = false
		prev = cur
	check(cont, "ohne Sprung: Bildzeile ändert sich entlang der Karte stetig (Spiegelstellen kehren um)")

	print("== Karte auf drei Seitenverhältnissen ==")
	var first_field: PackedByteArray
	for asp: Array in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		var t1 := Time.get_ticks_msec()
		var canvas = WM.MapCanvas.new()
		root.add_child(canvas)
		canvas.setup(2, view, BY)
		var ms := Time.get_ticks_msec() - t1
		check(canvas.burn != null and canvas.burn.field != null, "%s: Brandfeld gebaut (%d ms)" % [asp[0], ms])
		var burn = canvas.burn
		var area: Vector2 = burn.area
		var field: Image = burn.field
		check(field.get_width() * 8 >= int(area.x) - 8 and field.get_height() * 8 >= int(area.y) - 8,
			"%s: Feld %s deckt die Fläche %s (Zelle 8 px)" % [asp[0], field.get_size(), area])
		check(burn.show_behind_parent and burn.get_index() > canvas.ground.get_index() and burn.get_parent() == canvas,
			"%s: Brand über dem Untergrund, hinter Weg und Klecksen" % asp[0])
		# Anteil -> Muster
		var frac: Array[float] = []
		var sets: Array = []
		for n in range(0, 14):
			var lvl: float = MB.share(n)
			var cnt := 0
			var tot := 0
			var burned_pts := PackedByteArray()
			var y := 4.0
			while y < area.y:
				var x := 4.0
				while x < area.x:
					var b: bool = MB.burned(field, area, Vector2(x, y), lvl)
					burned_pts.append(1 if b else 0)
					cnt += 1 if b else 0
					tot += 1
					x += 12.0
				y += 12.0
			frac.append(float(cnt) / float(tot))
			sets.append(burned_pts)
		var mono := true
		var nested := true
		for n in range(1, 14):
			if frac[n] < frac[n - 1]:
				mono = false
			var a: PackedByteArray = sets[n - 1]
			var b: PackedByteArray = sets[n]
			for q in a.size():
				if a[q] == 1 and b[q] == 0:
					nested = false
		check(frac[0] == 0.0, "%s: bei 0 von 13 brennt nichts dazu" % asp[0])
		check(mono and nested, "%s: jeder Anteil enthält den davor (wächst nur)" % asp[0])
		check(frac[13] >= 0.25 and frac[13] <= 0.70, "%s: bei 13 von 13 sind große Teile verbrannt (%.0f %% der Fläche)" % [asp[0], frac[13] * 100.0])
		check(frac[4] > 0.02 and frac[4] < frac[8] and frac[8] < frac[13],
			"%s: 4, 8, 13 sichtbar verschieden (%.0f, %.0f, %.0f %%)" % [asp[0], frac[4] * 100.0, frac[8] * 100.0, frac[13] * 100.0])
		print("    verbrannt je Anteil: ", frac.map(func(f: float) -> String: return "%.0f" % (f * 100.0)))
		# 60 px Schutz um Weg und Klecks
		var shape: Dictionary = canvas.burn_shape()
		var prot_pts := 0
		var prot_bad := 0
		var first_bad := ""
		for line: PackedVector2Array in shape["lines"]:
			for q in range(0, line.size()):
				for r in [0.0, 30.0, 60.0]:
					for k in (1 if r == 0.0 else 12):
						var pt: Vector2 = line[q] + Vector2.from_angle(TAU * float(k) / 12.0) * r
						if pt.x < 0 or pt.y < 0 or pt.x > area.x or pt.y > area.y:
							continue
						prot_pts += 1
						if MB.burned(field, area, pt, 1.0):
							prot_bad += 1
							first_bad = "Weg %s" % pt
		for rc: Rect2 in shape["rects"]:
			for g in 40:
				var f := float(g) / 40.0
				# Rand des auf 60 px vergrößerten Rechtecks (Ecken rund) und Punkte innen
				var edges := [Vector2(rc.position.x + rc.size.x * f, rc.position.y - 60.0),
					Vector2(rc.position.x + rc.size.x * f, rc.end.y + 60.0),
					Vector2(rc.position.x - 60.0, rc.position.y + rc.size.y * f),
					Vector2(rc.end.x + 60.0, rc.position.y + rc.size.y * f),
					rc.position + rc.size * Vector2(f, 1.0 - f),
					rc.position + Vector2(-42.4, -42.4), rc.end + Vector2(42.4, 42.4),
					Vector2(rc.end.x + 42.4, rc.position.y - 42.4), Vector2(rc.position.x - 42.4, rc.end.y + 42.4)]
				for pt: Vector2 in edges:
					if pt.x < 0 or pt.y < 0 or pt.x > area.x or pt.y > area.y:
						continue
					prot_pts += 1
					if MB.burned(field, area, pt, 1.0):
						prot_bad += 1
						first_bad = "Klecks %s" % pt
		check(prot_bad == 0 and prot_pts > 2000,
			"%s: 60 px um jeden Weg und Klecks nie verbrannt (%d Punkte geprüft, %d verbrannt %s)" % [asp[0], prot_pts, prot_bad, first_bad])
		# Gegenprobe: Ohne Schutz würde dort gebrannt (das Feld ist nicht überall 1)
		var any_burn := false
		for q in (sets[13] as PackedByteArray).size():
			if (sets[13] as PackedByteArray)[q] == 1:
				any_burn = true
				break
		check(any_burn, "%s: Gegenprobe: es brennt an anderen Stellen" % asp[0])
		# fest: noch einmal bauen gibt dasselbe Feld
		MB._cache.clear()           # ohne den Zwischenspeicher neu rechnen
		var t2 := Time.get_ticks_msec()
		var c2 = WM.MapCanvas.new()
		root.add_child(c2)
		c2.setup(2, view, BY)
		var ms2 := Time.get_ticks_msec() - t2
		check(c2.burn.field != field and c2.burn.field.get_data() == field.get_data(),
			"%s: gleiches Muster bei jedem Bau (neu gerechnet in %d ms)" % [asp[0], ms2])
		var t3 := Time.get_ticks_msec()
		var c4 = WM.MapCanvas.new()
		root.add_child(c4)
		c4.setup(2, view, BY)
		check(c4.burn.field == c2.burn.field, "%s: zweiter Bau holt das Feld aus dem Zwischenspeicher (%d ms)" % [asp[0], Time.get_ticks_msec() - t3])
		c4.queue_free()
		c2.queue_free()
		if asp[0] == "9:16":
			first_field = field.get_data()
		canvas.queue_free()
		await process_frame

	print("== Überblendung ==")
	root.size = Vector2i(720, 1280)
	await process_frame
	await process_frame
	var cv = WM.MapCanvas.new()
	root.add_child(cv)
	cv.setup(2, root.get_visible_rect().size, BY)
	var bn = cv.burn
	check(is_zero_approx(bn.level), "Start bei 0 von 13 (kein Fortschritt)")
	bn.show_level(MB.share(1), 0.6)
	check(bn.is_fading(), "neues Level geschafft: weiche Überblendung läuft")
	await create_timer(0.3).timeout
	check(bn.level > 0.0 and bn.level < MB.share(1) - 0.001, "mittendrin zwischen alt und neu (%.3f)" % bn.level)
	await create_timer(0.6).timeout
	check(is_equal_approx(bn.level, MB.share(1)) and not bn.is_fading(), "danach steht der neue Anteil (%.3f)" % bn.level)
	gs.settings["reduce_motion"] = true
	bn.show_level(MB.share(5), 0.6)
	check(is_equal_approx(bn.level, MB.share(5)) and not bn.is_fading(), "Bewegung reduzieren: sofort, ohne Überblendung")
	gs.settings["reduce_motion"] = false
	gs.settings["reduce_motion"] = true
	var cr = WM.MapCanvas.new()
	root.add_child(cr)
	cr.setup(2, root.get_visible_rect().size, BY)
	check(is_zero_approx(float(cr.burn.material.get_shader_parameter("flicker"))), "Bewegung reduzieren: Glut flackert nicht")
	cr.queue_free()
	gs.settings["reduce_motion"] = false
	cv.queue_free()
	await process_frame

	print("== Nur Welt 2 ==")
	for w in [1, 3, 4, 5]:
		if lc.ids_for_world(w).is_empty():
			continue
		var co = WM.MapCanvas.new()
		root.add_child(co)
		co.setup(w, root.get_visible_rect().size, BY)
		check(co.burn == null, "Welt %d: kein Brand" % w)
		co.queue_free()
		await process_frame

	if DisplayServer.get_name() != "headless":
		print("== Bild (nur mit Fenster) ==")
		var c3 = WM.MapCanvas.new()
		root.add_child(c3)
		c3.setup(2, root.get_visible_rect().size, BY)
		c3.burn.level = 1.0
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var dark := 0
		var raw_mask := 0
		for yy in range(0, img.get_height(), 8):
			for xx in range(0, img.get_width(), 8):
				var c := img.get_pixel(xx, yy)
				if c.get_luminance() < 0.12:
					dark += 1
				if c.r > 0.9 and c.g < 0.1 and c.b < 0.1:
					raw_mask += 1
		check(raw_mask == 0, "Shader übersetzt (keine rohe Maske auf dem Bild)")
		check(dark > 40, "verbrannte Stellen sind dunkel (%d Probepunkte)" % dark)
		c3.queue_free()

	print("Dauer ", (Time.get_ticks_msec() - t0), " ms")
	print("Ergebnis: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
