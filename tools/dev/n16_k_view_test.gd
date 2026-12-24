extends SceneTree

## Lauf N16, Strang k: C1 (Sonne in der Levelauswahl Welt 5), D5 (Nummer des Knotens unter Inky) und D6 (Karte
## während des Übergangs über „Welten“ verlassen).
##   export APPDATA="C:\dev\Inkarus\build\n16\k\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n16_k_view_test.gd   (Echtzeit, mit Fenster)

const SAVE := "user://n16_k_view_test.save"
var failures := 0
var checks := 0
var gs: Node
var MB: GDScript
var WM: GDScript
var LC: GDScript
var SK: GDScript
var scene: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func tap(at: Vector2) -> void:
	var p: Vector2 = root.get_final_transform() * at
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func solve(id: String) -> void:
	gs.progress[id] = {"done": true, "thrifty": true, "drop": true, "room": 0}

func fresh_save(world: int, n: int) -> void:
	gs.wipe()
	gs.settings["reduce_motion"] = false
	for w in range(1, world):
		solve(LC.boss_of(w))
	var ids: PackedStringArray = LC.ids_for_world(world)
	for i in n:
		solve(ids[i])

func open_map(world: int, level: String) -> void:
	gs.map_pos = {"world": world, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	while current_scene == null or not ("canvas" in current_scene) or current_scene.canvas == null:
		await process_frame
	scene = current_scene

func idle(max_s := 8.0) -> void:
	var t0 := Time.get_ticks_msec()
	await wait(0.4)
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		var b = scene.canvas.berg
		if not scene._busy_intro and not scene.is_walking() and (b == null or not b.is_composing() and not b.moment_running and not b.reveal_running()):
			break
		await wait(0.05)
	await wait(0.3)

func grab() -> Image:
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

# ---------------------------------------------------------------- C1

func sun_test() -> void:
	print("== C1: Sonne ==")
	for n in [12, 13]:
		var im: Image = (load(MB.layer_path(n)) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		var worst := 0.0
		for y in range(700 - 150, 700 + 151, 5):
			for x in range(250 - 150, 250 + 151, 5):
				if Vector2(x - 250, y - 700).length() <= 150.0:
					worst = maxf(worst, im.get_pixel(x, y).a)
		check(worst <= 0.02, "ebene_%02d: Kreis um (250, 700) ist frei (größte Deckkraft bis Radius 150: %.2f)" % [n, worst])
	fresh_save(5, 13)
	await open_map(5, "w05_12")
	await idle()
	var berg = scene.canvas.berg
	scene.scroll.glide_to(0.0, 0.0)
	berg.birds.visible = false
	scene.inky.visible = false
	var mat: ShaderMaterial = berg.rect.material
	var full_tex = mat.get_shader_parameter("overlay")
	var shots: Array = []
	for tex in [full_tex, MB.blank_texture()]:
		for sun in [1.0, 0.0]:
			mat.set_shader_parameter("overlay", tex)
			mat.set_shader_parameter("sun_a", sun)
			shots.append(await grab())
	mat.set_shader_parameter("overlay", full_tex)
	mat.set_shader_parameter("sun_a", 1.0)
	# Anteil der Sonne, der im fertigen Bild ankommt, gegen die Sonne ganz ohne Ebenen. Radius 99 = Scheibe.
	var sk: float = berg.sk
	var c: Vector2 = scene.canvas.global_position + Vector2(250, 700) * sk
	var sum := 0.0
	var count := 0
	var hidden := 0
	var f: Transform2D = root.get_final_transform()
	for y in range(-99, 100, 3):
		for x in range(-99, 100, 3):
			if Vector2(x, y).length() > 99.0:
				continue
			var p := Vector2i(f * (c + Vector2(x, y) * sk))
			var want := _diff((shots[2] as Image).get_pixelv(p), (shots[3] as Image).get_pixelv(p))
			if want < 0.04:
				continue
			var share := clampf(_diff((shots[0] as Image).get_pixelv(p), (shots[1] as Image).get_pixelv(p)) / want, 0.0, 1.0)
			sum += share
			count += 1
			if share < 0.8:
				hidden += 1
	check(count > 1000 and sum / maxf(count, 1) > 0.95 and hidden == 0,
		"Sonnenscheibe (Radius 99 Bildpunkte) ganz zu sehen: %.1f %% sichtbar, %d von %d Punkten verdeckt" % [100.0 * sum / maxf(count, 1), hidden, count])

func _diff(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))

# ---------------------------------------------------------------- D5

func number_rect(id: String) -> Rect2:
	var cv = scene.canvas
	var b = cv.berg
	var font := load("res://scripts/ui/ui_kit.gd").get("BUTTON_FONT") as String
	var fnt := load(font) as Font
	var fs := maxi(16, int(round(34.0 * b.sk)))
	var size := fnt.get_string_size(str(LC.number_of(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var at: Vector2 = b.number_point(id, cv.points[id])
	# Ziffernhöhe samt Papierrand (4 px ringsum)
	return Rect2(at - Vector2(size.x * 0.5, fs * 0.36), Vector2(size.x, fs * 0.72)).grow(4.0)

## Überschneidungen der Nummer mit Siegeln, Sternen, Titelfeld, Startfeld.
func clashes(id: String) -> Array:
	var cv = scene.canvas
	var sk: float = cv.berg.sk
	var r := number_rect(id)
	var out: Array = []
	for other: String in cv.points:
		if r.intersects(Rect2(cv.points[other] - Vector2(38, 38) * sk, Vector2(76, 76) * sk)):      # sichtbare Fläche des Siegels (Quadrat)
			out.append("Siegel " + other)
		for s in cv.star_slots(other):
			var sp: Vector2 = cv.star_point(other, s)
			if r.intersects(Rect2(sp - Vector2(18, 18) * sk, Vector2(36, 36) * sk)):
				out.append("Stern " + other)
	var ids: PackedStringArray = LC.ids_for_world(5)
	for i in range(1, ids.size()):
		var p0: Vector2 = cv.points[ids[i - 1]]
		var p1: Vector2 = cv.points[ids[i]]
		for k in 201:
			if r.grow(7.0 * sk).has_point(p0.lerp(p1, k / 200.0)):      # der Weg ist 14 Bildpunkte breit
				out.append("Weg %d-%d" % [i, i + 1])
				break
	var g := Rect2(cv.global_position + r.position, r.size)
	for panel: Control in [scene.head_paper, scene.start_panel]:
		if panel.visible and g.intersects(panel.get_global_rect()):
			out.append(str(panel.name))
	if not Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(g):
		out.append("außerhalb des Schirms")
	return out

## Bildpunkte, die Inky (alle Bilder von `idle`) im Feld der Nummer verändert.
func inky_pixels(id: String) -> int:
	var cv = scene.canvas
	var spr: AnimatedSprite2D = scene.inky
	cv.berg.birds.visible = false
	var f: Transform2D = root.get_final_transform()
	var r := number_rect(id)
	var area := Rect2i(Rect2(f * (cv.global_position + r.position), f.get_scale() * r.size))
	spr.visible = false
	var without := (await grab()).get_region(area)
	spr.visible = true
	var hits := 0
	spr.pause()
	for i in spr.sprite_frames.get_frame_count("idle"):
		spr.frame = i
		var with := (await grab()).get_region(area)
		var n := 0
		for y in area.size.y:
			for x in area.size.x:
				if _diff(with.get_pixel(x, y), without.get_pixel(x, y)) > 0.1:
					n += 1
		hits = maxi(hits, n)
		if i >= 3:
			break
	spr.play("idle")
	return hits

func number_test() -> void:
	print("== D5: Nummer unter Inky ==")
	fresh_save(5, 13)
	gs.secrets["5"] = true
	await open_map(5, "w05_01")
	await idle()
	var ids: PackedStringArray = LC.ids_for_world(5)
	for n in ids.size():
		var id: String = ids[n]
		await open_map(5, id)
		await idle()
		var cv = scene.canvas
		var b = cv.berg
		var others := 0.0
		for o: String in cv.points:
			if o != id:
				others = maxf(others, b.number_shift.get(o, 0.0))
		var shifted: bool = b.standing_id() == id and b.number_shift.get(id, 0.0) == 1.0 and others == 0.0
		var cl := clashes(id)
		var pr := await inky_pixels(id)
		var pl := 0
		load("res://scripts/ui/inky_sprite.gd").face(scene.inky, -load("res://scripts/ui/inky_sprite.gd").facing_of(scene.inky))
		pl = await inky_pixels(id)
		check(shifted and cl.is_empty() and pr == 0 and pl == 0,
			"Knoten %d: nur seine Nummer oben rechts; frei von Siegel/Stern/Titelfeld/Weg %s; Inky im Nummernfeld %d / gespiegelt %d px" % [n + 1, "ja" if cl.is_empty() else str(cl), pr, pl])
	# alle Skins auf einem Knoten, beide Blickrichtungen
	var skin_bad: Array = []
	SK = load("res://scripts/universally/skins.gd")
	var InkyS: GDScript = load("res://scripts/ui/inky_sprite.gd")
	await open_map(5, "w05_12")
	await idle()
	var old: AnimatedSprite2D = scene.inky
	for skin: String in SK.ids():
		var spr: AnimatedSprite2D = InkyS.build(78.0, skin)
		load("res://scripts/ui/inky_rim.gd").attach(spr)
		spr.z_index = 3
		spr.position = old.position
		scene.canvas.add_child(spr)
		old.visible = false
		scene.inky = spr
		await wait(0.1)
		var a := await inky_pixels("w05_12")
		InkyS.face(spr, -1)
		var c := await inky_pixels("w05_12")
		if a > 0 or c > 0:
			skin_bad.append("%s %d/%d" % [skin, a, c])
		scene.inky = old
		spr.queue_free()
	check(skin_bad.is_empty(), "alle %d Skins: Nummer bleibt frei (%s)" % [SK.ids().size(), str(skin_bad)])

	print("== D5: Laufen und Bewegung reduzieren ==")
	await open_map(5, "w05_05")
	await idle()
	var cv2 = scene.canvas
	var b2 = cv2.berg
	await tap(cv2.global_position + cv2.points["w05_07"])
	var mid: Array = []
	var t0 := Time.get_ticks_msec()
	while scene.is_walking() and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
		mid.append(float(b2.number_shift.get("w05_05", 0.0)))
	await wait(0.4)
	check(mid.size() > 5 and mid[0] > 0.0 and mid.min() == 0.0, "beim Loslaufen rückt die Nummer 5 zurück (%d Bilder, von %.2f auf %.2f)" % [mid.size(), mid[0] if not mid.is_empty() else -1.0, mid.min() if not mid.is_empty() else -1.0])
	check(b2.number_shift.get("w05_07", 0.0) == 1.0 and b2.number_shift.get("w05_05", 0.0) == 0.0 and b2.number_shift.get("w05_06", 0.0) == 0.0,
		"angekommen: Nummer 7 oben rechts, 5 und 6 wieder in der Mitte")
	gs.settings["reduce_motion"] = true
	cv2 = scene.canvas
	await tap(cv2.global_position + cv2.points["w05_06"])
	var values := {}
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
		for id in ["w05_06", "w05_07"]:
			values[float(b2.number_shift.get(id, 0.0))] = true
	check(values.keys().size() <= 2 and b2.number_shift.get("w05_06", 0.0) == 1.0, "Bewegung reduzieren: die Nummer springt, ohne Zwischenstände %s" % str(values.keys()))
	gs.settings["reduce_motion"] = false
	# der nächste offene Knoten trägt keine Nummer
	fresh_save(5, 4)
	await open_map(5, "w05_05")
	await idle()
	check(scene.canvas.berg.node_state("w05_05") == "aktuell", "Hinweis: auf dem offenen Knoten steht (wie bisher) keine Nummer")

# ---------------------------------------------------------------- D6

func leave_case(world: int, t: float) -> void:
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await wait(0.2)
	fresh_save(world, 3)
	var ids: PackedStringArray = LC.ids_for_world(world)
	WM.set("pending_result", {"id": ids[2], "before": [false, false, false]})
	await open_map(world, ids[2])
	await wait(t)
	var busy: bool = scene._busy_intro
	await tap(scene.worlds_button.get_global_rect().get_center())
	await wait(0.8)
	var left: bool = scene.overview and not scene._busy_intro
	if scene.world_canvas != null:
		await tap(scene.world_canvas.center_of(world) - Vector2(0, scene.scroll.scroll_vertical) + scene.scroll.global_position)
	await wait(1.0)
	var picked := false
	var started := false
	if not scene.overview and scene.canvas != null:
		scene.scroll.glide_to(scene.canvas.points[ids[0]].y - 640.0, 0.0)
		await wait(0.2)
		await tap(scene.canvas.points[ids[0]] - Vector2(0, scene.scroll.scroll_vertical))
		await wait(1.8)
		picked = scene.current_id == ids[0]
		if scene.start_panel.visible:
			await tap(scene.start_button.get_global_rect().get_center())
		await wait(1.2)
		started = current_scene != null and current_scene.scene_file_path.ends_with("puzzle_level.tscn")
	check(left and picked and started, "Welt %d, „Welten“ nach %.1f s (Übergang lief: %s): Knoten wählbar %s, Start %s" % [world, t, "ja" if busy else "nein", picked, started])

func leave_test() -> void:
	print("== D6: Übergang über „Welten“ verlassen (echte Touch-Eingaben) ==")
	for t in [0.1, 0.6, 1.2, 2.2]:
		await leave_case(5, t)
	for world in [1, 2, 3, 4]:
		for t in [0.1, 1.2]:
			await leave_case(world, t)

func _run() -> void:
	await process_frame
	create_timer(280).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MB = load("res://scripts/ui/map_berg.gd")
	WM = load("res://scripts/ui/world_map.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	if only in ["", "c1"]:
		await sun_test()
	if only in ["", "d5"]:
		await number_test()
	if only in ["", "d6"]:
		await leave_test()
	print("\nGeprüft: %d, Fehler: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
