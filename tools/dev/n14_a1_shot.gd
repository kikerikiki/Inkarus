extends "n9_e_base.gd"

## Lauf N14, Strang A1: Belegbilder Tropfen und Ranke, 9:16 (1080 x 1920), JPG. Ganzes Level öffnen, zum Raum gehen.
##   godot --resolution 1080x1920 --fixed-fps 60 --path game --script res://../tools/dev/n14_a1_shot.gd -- --out=<ABSOLUTER Ordner>
## (auch mit `--main-pack <export.pck> --script <absoluter Pfad>`)

const SIZE := Vector2i(1080, 1920)
var out := ""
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

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name)
	return img

func open_level(id: String, room_index: int = 0) -> void:
	gs.notes = {}
	played = []
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	if room_index > 0:
		scene._enter_room(room_index)
		scene.apply_camera(room_index)
		scene.backdrop.jump()
		scene._place_player()
		await wait(1.0)
		scene.hud.hide_notes()
	await settle()

func gp(c: Vector2i) -> Vector2:
	return room().grid.cell_center(c)

func k() -> float:
	return float(SIZE.x) / 720.0

func px(room_pt: Vector2) -> Vector2:
	var p: Vector2 = room().get_global_transform() * room_pt * k()
	return p

func since(t0: int) -> float:
	return float(Time.get_ticks_msec() - t0) / 1000.0

func wait_until(t0: int, sec: float) -> void:
	while since(t0) < sec:
		await process_frame

## Ausschnitt um einen Raumpunkt (Breite x Höhe in Zellen), 2-fach, mit Hilfslinien, wenn `guides`.
func crop2(img: Image, center: Vector2, cells: Vector2, name: String, guides: Array = []) -> void:
	var c: Vector2 = px(center)
	var half: Vector2 = cells * 0.5 * CS * k()
	var r := Rect2(c - half, half * 2.0)
	var im: Image = img.duplicate()
	for g: Array in guides:   # [Raumpunkt a, Raumpunkt b, Farbe]
		var a := px(g[0])
		var b := px(g[1])
		var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(maxi(n, 1)))
			if i % 6 < 4:
				im.set_pixel(clampi(int(p.x), 0, SIZE.x - 1), clampi(int(p.y), 0, SIZE.y - 1), g[2])
	var cr: Image = im.get_region(Rect2i(r))
	cr.resize(cr.get_width() * 2, cr.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	cr.convert(Image.FORMAT_RGB8)
	cr.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name)

func prepare_stroke(rid: String) -> Dictionary:
	var n := await play_until(rid, func(s): return not s.strokes.is_empty())
	if n < 1:
		return {}
	var owner: Vector2i = scene.state.strokes.keys()[0]
	var cells: Array = (scene.state.strokes[owner] as Array).duplicate()
	var last: Array = (solutions[rid]["actions"] as Array)[n - 1]
	await undo_steps(1)
	return {"owner": owner, "cells": cells, "act": last}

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

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	prepare("n14_a1_shot")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	root.size = SIZE
	var only_links := OS.get_cmdline_user_args().has("--nur-links")
	# --- waagrecht (w05_01, Raum 1)
	if not only_links:
		await _haupt()
	await _links()
	quit()

func _haupt() -> void:
	var p: Dictionary
	var owner: Vector2i
	var cells: Array
	var t0: int
	await open_level("w05_01")
	p = await prepare_stroke("w05_01_01")
	owner = p["owner"]
	cells = p["cells"]
	await shot("a1_00_vor_dem_wurf")
	t0 = await start_action(p["act"], owner)
	await wait_until(t0, 0.25)
	await shot("a1_01_echo_wird_tropfen")
	await wait_until(t0, 0.80)
	await shot("a1_02_tropfen_ranke_beginnt")
	await wait_until(t0, 1.25)
	await shot("a1_03_ranke_halb")
	await wait_until(t0, 3.4)
	var full := await shot("a1_04_fertig_mit_blaettern")
	var c0 := gp(owner)
	var mid := gp(cells[cells.size() / 2])
	var half_h := CS * 0.5
	crop2(full, c0 + Vector2(CS * 1.5, 0.0), Vector2(5.0, 2.0), "a1_05_mittig_im_feld_2x", [
		[Vector2(c0.x - CS * 0.5, c0.y), Vector2(c0.x + CS * (float(cells.size()) + 0.5), c0.y), Color(1.0, 0.0, 1.0)],
		[Vector2(c0.x - CS * 0.5, c0.y - half_h), Vector2(c0.x + CS * (float(cells.size()) + 0.5), c0.y - half_h), Color(0.0, 0.5, 1.0)],
		[Vector2(c0.x - CS * 0.5, c0.y + half_h), Vector2(c0.x + CS * (float(cells.size()) + 0.5), c0.y + half_h), Color(0.0, 0.5, 1.0)]])
	# --- zurückholen
	scene.act_suck(owner)
	for i in 300:
		await process_frame
		if room().stroke_layer.leaving() > 0:
			break
	var r0 := Time.get_ticks_msec()
	await wait_until(r0, 0.20)
	await shot("a1_06_ring_beim_antippen")
	await wait_until(r0, 0.50)
	await shot("a1_07_halb_zurueckgezogen")
	await wait_until(r0, 0.90 + 0.30)
	await shot("a1_08_tropfen_im_flug")
	await wait_until(r0, 2.0)
	await shot("a1_09_nach_dem_zurueckholen")
	# --- senkrecht (w05_02, Raum 1)
	await open_level("w05_02")
	p = await prepare_stroke("w05_02_01")
	owner = p["owner"]
	cells = p["cells"]
	print("senkrecht: ", owner, " -> ", cells[0])
	t0 = await start_action(p["act"], owner)
	await wait_until(t0, 1.25)
	await shot("a1_10_senkrecht_halb")
	await wait_until(t0, 3.4)
	var up := await shot("a1_11_senkrecht_fertig")
	crop2(up, gp(owner) + Vector2(0.0, -CS * 1.5), Vector2(3.0, 5.0), "a1_12_senkrecht_2x", [
		[gp(owner) + Vector2(0.0, CS * 0.5), gp(cells[cells.size() - 1]) + Vector2(0.0, -CS * 0.5), Color(1.0, 0.0, 1.0)]])

func _links() -> void:
	await open_level("w05_07", 2)
	var p := await prepare_stroke("w05_07_03")
	var t0: int
	if not p.is_empty() and not (p["cells"] as Array).is_empty():
		print("links?: ", p["owner"], " -> ", (p["cells"] as Array)[0])
		t0 = await start_action(p["act"], p["owner"])
		await wait_until(t0, 3.4)
		await shot("a1_13_nach_links_fertig")
