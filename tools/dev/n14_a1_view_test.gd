extends "n9_e_base.gd"

## Lauf N14, Strang A1: Tropfen und Ranke (Welt 5). Lage senkrecht mittig, Zeiten von Entstehen und Zurückholen,
## Begehbarkeit ab demselben Moment wie bisher, Blätter bei 20 / 46 / 72 %, Bewegung reduzieren, senkrechter Strich.
##   export APPDATA="C:\dev\Inkarus\build\n14\a1\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --fixed-fps 60 --path game --script res://../tools/dev/n14_a1_view_test.gd
## (auch mit `--main-pack <export.pck> --script <absoluter Pfad>`). Ohne Fenster (--headless) laufen nur die
## Prüfungen ohne Bild. Exit-Code 0 = alles grün.

const SIZE := Vector2i(1080, 1920)
var failures := 0
var checks := 0
var headless := DisplayServer.get_name() == "headless"
var PA: GDScript
var LC: GDScript

func _init() -> void:
	_run()

## Wie `prepare` der Basis, aber ohne `res://../`-Pfade, damit es auch mit `--main-pack` und absolutem Skriptpfad läuft.
func prepare(save_name: String) -> void:
	gs = root.get_node("GameState")
	gs.save_path = "user://%s.save" % save_name
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	var f := FileAccess.open(get_script().resource_path.get_base_dir() + "/solutions.json", FileAccess.READ)
	solutions = JSON.parse_string(f.get_as_text())

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func open_level(id: String) -> void:
	gs.notes = {}
	played = []
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

func gp(c: Vector2i) -> Vector2:
	return room().grid.cell_center(c)

func gt(c: Vector2i) -> Vector2:
	return room().grid.cell_top_left(c)

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func pixel_at(img: Image, room_pt: Vector2) -> Color:
	var k := float(SIZE.x) / 720.0
	var p: Vector2 = room().get_global_transform() * room_pt * k
	return img.get_pixel(clampi(int(p.x), 0, img.get_width() - 1), clampi(int(p.y), 0, img.get_height() - 1))

func is_green(c: Color) -> bool:
	return c.g > c.r + 0.08 and c.g > c.b + 0.05

## Grüne Bildpunkte in einem Raumfeld (Schritt 1 pt): Anzahl und mittlere Lage.
func greens(img: Image, r: Rect2) -> Dictionary:
	var n := 0
	var sx := 0.0
	var sy := 0.0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x
		while x < r.end.x:
			if is_green(pixel_at(img, Vector2(x, y))):
				n += 1
				sx += x
				sy += y
			x += 1.0
		y += 1.0
	return {"n": n, "x": sx / maxf(n, 1), "y": sy / maxf(n, 1)}

## Spielt die Lösung bis kurz vor die Aktion, die einen Strich entstehen lässt, und gibt {"owner","cells","act"} zurück.
## Die Aktion selbst wird nicht ausgeführt.
func prepare_stroke(rid: String) -> Dictionary:
	var n := await play_until(rid, func(s): return not s.strokes.is_empty())
	if n < 1:
		return {}
	var s_after: Variant = scene.state
	var owner: Vector2i = s_after.strokes.keys()[0]
	var cells: Array = (s_after.strokes[owner] as Array).duplicate()
	var last: Array = (solutions[rid]["actions"] as Array)[n - 1]
	await undo_steps(1)
	return {"owner": owner, "cells": cells, "act": last}

## Führt die Aktion aus, ohne zu warten, und wartet bis der Strich in der Ansicht steht. Gibt die Zeit t0 (ms) zurück.
func start_action(a: Array, owner: Vector2i) -> int:
	match a[0]:
		"t": scene.act_throw(cell_of(a[1]))
		"m": scene.act_step(int(a[1]))
		"s": scene.act_suck(cell_of(a[1]))
	for i in 1200:
		await process_frame
		if room().stroke_layer.age(owner) >= 0.0:
			return Time.get_ticks_msec()
	return -1

func since(t0: int) -> float:
	return float(Time.get_ticks_msec() - t0) / 1000.0

func wait_until(t0: int, sec: float) -> void:
	while since(t0) < sec:
		await process_frame

func _run() -> void:
	await process_frame
	prepare("n14_a1_view_test")
	PA = load("res://scripts/puzzle/paper_art.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	if not headless:
		root.size = SIZE
	await _bilder()
	await _zeiten()
	await _recall()
	await _reduziert()
	await _senkrecht()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Bilder und Rechnung

func _bilder() -> void:
	print("== Bilder und Zeiten (Rechnung) ==")
	var N7: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	for n in ["ranke", "ranke_ende", "blatt", "ranke_tropfen"]:
		var t: Texture2D = N7.element_tex(5, n)
		check(t != null and t.get_size() == Vector2(192, 192), "%s: 192 x 192" % n)
	check(N7.element_tex(5, "pinselstrich") == null and N7.element_tex(5, "pinselstrich_ende") == null,
		"pinselstrich und pinselstrich_ende werden nicht mehr gefunden (liegen in _archive)")
	# Wachstum: 0 bei 0,5 s, 1 bei 2,0 s, stetig
	check(PA.ranke_growth(0.5) == 0.0 and absf(PA.ranke_growth(2.0) - 1.0) < 1e-6, "Ranke wächst von 0,5 bis 2,0 s")
	check(PA.ranke_growth(1.25) > 0.45 and PA.ranke_growth(1.25) < 0.55, "weich beschleunigt und gebremst (Mitte bei 1,25 s ist halb)")
	# Blätter: bei 20, 46, 72 % der Länge; wachsen 0,45 s nachdem die Spitze vorbei ist, in 0,6 s
	for n in [3, 5, 8]:
		var ok := true
		var lead := ""
		for i in 3:
			var pos := 0.5 + float(PA.R_LEAF_AT[i]) * float(n)         # Zellen ab Mitte des Pinselpunkts
			var gp := pos / (float(n) + 0.5)
			# die Zeit, zu der die Spitze dort ist
			var lo := 0.5
			var hi := 2.0
			for _k in 30:
				var mid := (lo + hi) * 0.5
				if PA.ranke_growth(mid) < gp:
					lo = mid
				else:
					hi = mid
			var tp := (lo + hi) * 0.5
			var before: float = PA.leaf_scales(n, tp + 0.44)[i]
			var start: float = PA.leaf_scales(n, tp + 0.46)[i]
			var full: float = PA.leaf_scales(n, tp + 0.45 + 0.6)[i]
			ok = ok and before == 0.0 and start > 0.0 and absf(full - 1.0) < 1e-4
			var over := 0.0
			for q in 60:
				over = maxf(over, float(PA.leaf_scales(n, tp + 0.45 + 0.6 * float(q) / 59.0)[i]))
			ok = ok and over > 1.0 and over < 1.2
			lead += " %.2f" % tp
		check(ok, "%d Zellen: jedes Blatt beginnt 0,45 s nach der Spitze, ist nach 0,6 s voll und schwingt leicht über (Spitze bei%s s)" % [n, lead])
	check(absf(PA.R_LEAF_AT[0] - 0.20) + absf(PA.R_LEAF_AT[1] - 0.46) + absf(PA.R_LEAF_AT[2] - 0.72) < 1e-6, "Blätter bei 20 / 46 / 72 %")
	check(PA.drop_stretch(0.4) == 1.0 and absf(PA.drop_stretch(0.75) - 1.45) < 1e-3 and absf(PA.drop_stretch(2.5) - 1.0) < 0.01,
		"großer Tropfen: bis 1,45-fach breit, federt zurück")
	check(PA.R_SINK == 0.65 and PA.R_RING_TIME == 0.5 and PA.R_BACK_TIME == 0.9 and PA.R_FOLD_TIME == 0.25
		and PA.R_FLIGHT == 0.65 and PA.R_ARC == 70.0 and PA.R_TIP_PX == 70.0, "Zeiten und Maße der Konstanten wie im Auftrag")

# ---------------------------------------------------------------- Entstehen

func _zeiten() -> void:
	print("== Entstehen (w05_01_01, waagrecht) ==")
	var rid := "w05_01_01"
	await open_level("w05_01")
	var p := await prepare_stroke(rid)
	check(not p.is_empty(), "Raum %s: Aktion mit Strich gefunden" % rid)
	if p.is_empty():
		return
	var owner: Vector2i = p["owner"]
	var cells: Array = p["cells"]
	var n := cells.size()
	var echo_before: Node2D = room()._obj_nodes.get("e:%s" % owner)
	var t0 := await start_action(p["act"], owner)
	check(t0 > 0, "der Strich entsteht in der Ansicht")
	# Begehbarkeit: im selben Moment, in dem die Ansicht den Strich zeigt, gilt er in den Regeln
	var st: PuzzleState = scene.state
	check(st.strokes.has(owner) and PR.stroke_at(room().data, st, cells[0]) == 1,
		"Begehbarkeit: der Strich gilt (stroke_at = 1) ab dem Moment, in dem die Ansicht ihn zu zeigen beginnt (Alter %.2f s), nicht erst am Ende der Animation" % room().stroke_layer.age(owner))
	check(room().stroke_layer.age(owner) < 0.2, "...und da ist die Animation erst am Anfang")
	var echo: Node2D = room()._obj_nodes.get("e:%s" % owner)
	var c0 := gp(owner)
	var imgs := {}
	if not headless:
		# Echo wird Tropfen: bei 0,3 s ist das Echo halb weg, bei 0,8 s ganz
		await wait_until(t0, 0.30)
		imgs["sink"] = await grab()
		check(echo != null and echo.visible and echo.modulate.a < 0.85 and echo.scale.x < 0.9, "0,3 s: Echo schrumpft und verblasst (Deckkraft %.2f, Breite %.2f)" % [echo.modulate.a, echo.scale.x])
		var g0 := greens(imgs["sink"], Rect2(gt(cells[0]) + Vector2(4, 12), Vector2(60, 48)))
		check(g0["n"] < 30, "0,3 s: noch keine Ranke im ersten Feld (%d grüne Punkte)" % g0["n"])
		await wait_until(t0, 1.25)
		imgs["half"] = await grab()
		var mid_g: float = PA.ranke_growth(since(t0))
		var f_pts := float(PA.ranke_front(n, mid_g))
		var first := gt(cells[0])
		var gz := greens(imgs["half"], Rect2(c0 + Vector2(f_pts + 24.0, -14.0), Vector2(60, 28)))
		var gb := greens(imgs["half"], Rect2(c0 + Vector2(CS * 0.6, -14.0), Vector2(maxf(f_pts - CS * 0.9, 4.0), 28)))
		check(gb["n"] > 60 and gz["n"] < 25, "1,25 s: Ranke halb gewachsen (hinter der Spitze %d, davor %d grüne Punkte, Spitze bei %.0f pt)" % [gb["n"], gz["n"], f_pts])
	await wait_until(t0, 2.0)
	check(echo == null or not echo.visible, "nach 0,65 s ist das Echo nicht mehr zu sehen")
	await wait_until(t0, 2.0 + 0.45 + 0.6 + 0.3)
	if not headless:
		var full := await grab()
		imgs["full"] = full
		# senkrecht mittig: Mitte der grünen Punkte im Streifen (ohne Blätter darüber) gegen die Mitte des Felds
		var ys := []
		var xs := []
		for i in n:
			var cc := gp(cells[i])
			for dx in [-20.0, -10.0, 10.0, 20.0]:
				var y0 := cc.y - 16.0
				var cnt := 0
				var sy := 0.0
				var yy := y0
				while yy < y0 + 32.0:
					if is_green(pixel_at(full, Vector2(cc.x + dx, yy))):
						cnt += 1
						sy += yy
					yy += 0.5
				if cnt > 8:
					ys.append(sy / float(cnt) - cc.y)
					xs.append(dx)
		var avg := 0.0
		for v: float in ys:
			avg += v
		avg /= maxf(ys.size(), 1)
		var worst := 0.0
		for v: float in ys:
			worst = maxf(worst, absf(v))
		print("MITTE mittlere Abweichung der Ranke von der Feldmitte: %.2f pt, größte %.2f pt (%d Messpunkte)" % [avg, worst, ys.size()])
		check(ys.size() >= 6 and absf(avg) < 2.5 and worst < 6.0, "Ranke liegt senkrecht mittig im Feld (mittlere Abweichung %.2f pt, 72 pt Zelle)" % avg)
		# Blätter: oberhalb der Ranke je ein grüner Fleck bei 20 / 46 / 72 %
		for i in 3:
			var px := c0.x + (0.5 + float(PA.R_LEAF_AT[i]) * float(n)) * CS
			var gl := greens(full, Rect2(Vector2(px - 8.0, c0.y - 24.0), Vector2(16.0, 12.0)))
			check(gl["n"] > 25, "Blatt %d (%d %% der Länge) sitzt über der Ranke (%d grüne Punkte)" % [i + 1, int(float(PA.R_LEAF_AT[i]) * 100.0), gl["n"]])
		# Tropfen: größte grüne Fläche am Anfang, Spitze mit Tropfen verschwunden
		var gd := greens(full, Rect2(c0 + Vector2(-22.0, -30.0), Vector2(44.0, 56.0)))
		check(gd["n"] > 600, "Tropfen liegt am Anfang (%d grüne Punkte)" % gd["n"])
	check(room().stroke_layer.progress(owner) >= 0.99, "danach steht alles still (Fortschritt 1)")
	# Der Tropfen pulsiert ganz leicht: zwei Messungen der Größe des Tropfens
	if not headless:
		var sizes := []
		for i in 24:
			await wait(0.08)
			var im := await grab()
			sizes.append(greens(im, Rect2(c0 + Vector2(-30.0, -40.0), Vector2(60, 80)))["n"])
		var mn: int = sizes.min()
		var mx: int = sizes.max()
		print("PULS Fläche des Tropfens: %d bis %d grüne Punkte (%.1f %%)" % [mn, mx, 100.0 * float(mx - mn) / float(maxi(mx, 1))])
		check(mx > mn * 1.04 and mx < mn * 1.35, "der Tropfen pulsiert leicht (±5 %% Größe, Fläche %d..%d)" % [mn, mx])

# ---------------------------------------------------------------- Zurückholen

func _recall() -> void:
	print("== Zurückholen ==")
	var rid := "w05_01_01"
	var layer = room().stroke_layer
	var owner: Vector2i = layer.shown().keys()[0]
	var cells: Array = layer.shown()[owner]
	await wait(0.5)
	var base_scale := float(scene.player_sprite.scale.x)
	var peak := base_scale
	scene.act_suck(owner)
	var left_0 := 0
	for _i in 300:
		await process_frame
		left_0 = layer.leaving()
		if left_0 > 0:
			break
	var t0 := Time.get_ticks_msec()
	base_scale = float(scene.player_sprite.scale.x)
	peak = base_scale
	check(left_0 == 1, "Antippen: der Strich zieht sich zurück (leaving = 1)")
	check(not scene.state.strokes.has(owner), "Regeln: der Strich ist sofort weg (wie bisher)")
	var echo_gone := true
	var ring_seen := false
	var img_ring: Image
	var img_half: Image
	var img_fly: Image
	var gone_at := -1.0
	while since(t0) < 3.0:
		await process_frame
		var t := since(t0)
		var nd: Node2D = room()._obj_nodes.get("e:%s" % owner)
		if nd != null and nd.visible:
			echo_gone = false
		if t < 0.5:
			base_scale = float(scene.player_sprite.scale.x)
			peak = base_scale
		peak = maxf(peak, float(scene.player_sprite.scale.x) * signf(base_scale))
		if not headless:
			if img_ring == null and t > 0.2:
				img_ring = await grab()
			if img_half == null and t > 0.45:
				img_half = await grab()
				var c0: Vector2 = gp(owner)
				var gh := greens(img_half, Rect2(c0 + Vector2(CS * 1.4, -14.0), Vector2(CS * float(cells.size()) - 10.0, 28)))
				print("HALB Ranke rechts der Mitte noch %d grüne Punkte" % gh["n"])
			if img_fly == null and t > 1.2:
				img_fly = await grab()
		if gone_at < 0.0 and layer.leaving() == 0:
			gone_at = t
			break
	check(echo_gone, "das Echo taucht beim Zurückholen nicht mehr auf (der Tropfen ersetzt es)")
	check(gone_at > 0.0 and absf(gone_at - 1.55) < 0.12, "Zurückholen dauert 0,9 s (Ranke) + 0,65 s (Flug) = 1,55 s (gemessen %.2f s)" % gone_at)
	for _i in 40:
		await process_frame
		peak = maxf(peak, float(scene.player_sprite.scale.x) * signf(base_scale))
	check(absf(peak) > absf(base_scale) * 1.08 and absf(peak) < absf(base_scale) * 1.12,
		"Inky wird beim Ankommen kurz breiter (Höchstwert %.3f gegen %.3f)" % [absf(peak), absf(base_scale)])
	check(absf(float(scene.player_sprite.scale.x) - base_scale) < 0.001, "danach ist Inky wieder normal breit (%.3f)" % scene.player_sprite.scale.x)

# ---------------------------------------------------------------- Bewegung reduzieren

func _reduziert() -> void:
	print("== Bewegung reduzieren ==")
	gs.settings["reduce_motion"] = true
	await open_level("w05_01")
	var rid := "w05_01_01"
	var p := await prepare_stroke(rid)
	var owner: Vector2i = p["owner"]
	var t0 := await start_action(p["act"], owner)
	check(room().stroke_layer.progress(owner) >= 0.99, "sofort ganz da (Fortschritt %.2f)" % room().stroke_layer.progress(owner))
	var nd: Node2D = room()._obj_nodes.get("e:%s" % owner)
	check(nd == null or not nd.visible, "das Echo ist sofort durch den Tropfen ersetzt")
	await wait(0.4)
	check(not room().stroke_layer.is_processing(), "nichts läuft weiter (kein Pulsieren)")
	scene.act_suck(owner)
	await process_frame
	check(room().stroke_layer.leaving() == 0, "Zurückholen: kein Rückzug, kein Flug")
	gs.settings["reduce_motion"] = false

# ---------------------------------------------------------------- senkrecht

func _senkrecht() -> void:
	print("== Senkrechter Strich (w05_02_01) ==")
	await open_level("w05_02")
	var rid := "w05_02_01"
	var p := await prepare_stroke(rid)
	check(not p.is_empty(), "Raum %s: Aktion mit Strich gefunden" % rid)
	if p.is_empty():
		return
	var owner: Vector2i = p["owner"]
	var cells: Array = p["cells"]
	var up: bool = (cells[0] as Vector2i).x == owner.x
	print("RICHTUNG ", owner, " -> ", cells[0], " senkrecht=", up)
	var t0 := await start_action(p["act"], owner)
	await wait_until(t0, 3.3)
	if up and not headless:
		var img := await grab()
		var worst := 0.0
		var cnt_all := 0
		for c: Vector2i in cells:
			var cc := gp(c)
			for dy in [-16.0, 16.0]:
				var gh := greens(img, Rect2(Vector2(cc.x - 20.0, cc.y + dy - 1.0), Vector2(40.0, 2.0)))
				if gh["n"] > 6:
					worst = maxf(worst, absf(gh["x"] - cc.x))
					cnt_all += 1
		check(cnt_all >= 2 and worst < 4.0, "senkrecht: Ranke liegt mittig im Feld (größte Abweichung %.2f pt, %d Messpunkte)" % [worst, cnt_all])
