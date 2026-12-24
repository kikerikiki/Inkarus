extends SceneTree

## Lauf N16, Strang i: der große Koi (E) und der Saum des Rings aus „Lösung zeigen“ (D4).
## Läuft aus dem Projekt und im Export (--main-pack mit absolutem Skriptpfad):
##   export APPDATA="C:\dev\Inkarus\build\n16\i\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --fixed-fps 60 [--path game | --main-pack <pck>] --script <ABS>/tools/dev/n16_i_view_test.gd [-- <Bilderordner>]
## Mit Bilderordner entstehen die Belegbilder (je Raum ein Blatt und Einzelbilder, dazu der Ring).
## Die Stände „Inky auf dem Koi“ und „Echo auf dem Koi“ sucht eine Breitensuche mit den Spielregeln.

const SIZE := Vector2i(1080, 1920)
const CS := 72.0
const ROOMS := ["w05_06_01", "w05_06_02", "w05_06_03", "w05_07_01", "w05_07_02", "w05_07_03", "w05_10_02",
	"w05_12_03", "w05_12_04"]
## So weit sucht die Breitensuche (Stände).
const LIMIT := 6000

var failures := 0
var checks := 0
var out := ""
var gs: Node
var cls: GDScript
var PR: GDScript
var PA: GDScript
var SK: GDScript
var LC: GDScript
var scene: Node
var imgs: Array = []          # die 8 Bilder und das Standbild
var jumps := 0.0              # größter Sprung des Versatzes zwischen zwei Bildern (px)
var jump_where := ""

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func wait(t: float) -> void:
	await create_timer(t).timeout

func room() -> Node:
	return scene.current_room()

func offsets() -> Dictionary:
	var res := {"inky": scene.player_drawn().y - scene.player_node.position.y, "inky_pos": scene.player_node.position}
	var rv = room()
	for key: String in rv._obj_nodes:
		var n: Node = rv._obj_nodes[key]
		res[n.get_instance_id()] = float(n.get_meta("sink", 0.0)) + float(n.get_meta("ride", 0.0))
		res["pos_%d" % n.get_instance_id()] = (n as Node2D).position
	return res

## Wartet, bis die Aktion gespielt ist, und merkt den größten Sprung des Höhenversatzes je Bild.
func settle(label: String = "") -> void:
	var last := offsets()
	for i in 900:
		await process_frame
		var now := offsets()
		if label != "":
			for key: Variant in now:
				if now[key] is Vector2 or not last.has(key):
					continue
				# Geht die Figur dabei selbst (Stufe, Fall), gleitet die Höhe mit dem Schritt; ein Sprung ist, was darüber hinausgeht.
				var pk: String = "inky_pos" if key is String else "pos_%d" % key
				var moved: float = (now[pk] as Vector2).distance_to(last[pk])
				var jump: float = absf(now[key] - last[key]) - moved
				if jump > jumps:
					jumps = jump
					jump_where = "%s %s %.1f->%.1f Schritt %.1f t=%d" % [label, "inky" if key is String else "objekt", last[key], now[key], moved, i]
		last = now
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.6)

func open_room(rid: String) -> void:
	gs.wipe()
	gs.notes = {}
	var lid := rid.substr(0, rid.rfind("_"))
	var idx := int(rid.substr(rid.rfind("_") + 1)) - 1
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", LC.path_for(lid))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	if idx > 0:
		scene._enter_room(idx)
		scene.apply_camera(idx)
		scene.backdrop.jump()
		scene._place_player()
	await wait(1.0)
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

# ---------------------------------------------------------------- Suche

## Steht das, was auf `cell` ist, (über einen Stapel) auf einem Koi?
func on_koi(s, cell: Vector2i) -> bool:
	# Im Pinselpunkt steht eine Figur auf dessen Sockel, nicht auf dem Koi darunter.
	var data = room().data
	if PR.is_brush(data.at(cell)):
		return false
	var below := cell + Vector2i.DOWN
	while PR.obj_at(s, below) != "":
		if PR.is_brush(data.at(below)):
			return false
		below += Vector2i.DOWN
	return PR.koi_at(s, below)

func echo_on_koi(s) -> bool:
	for c: Vector2i in s.statues:
		if on_koi(s, c):
			return true
	for c: Vector2i in s.wet:
		if on_koi(s, c):
			return true
	return false

## Kürzeste Aktionsfolge zu einem Stand, für den `want` gilt ([] und ok = false: keiner gefunden).
func search(want: Callable) -> Dictionary:
	var data = room().data
	var start = PR.initial_state(data)
	if want.call(start):
		return {"ok": true, "path": []}
	var seen := {start.key(): true}
	var queue: Array = [[start, []]]
	var head := 0
	while head < queue.size() and queue.size() < LIMIT:
		var item: Array = queue[head]
		head += 1
		var s = item[0]
		var actions: Array = [["m", -1], ["m", 1], ["c", -1], ["c", 1]]
		for t: Vector2i in PR.valid_throw_targets(data, s):
			actions.append(["t", t])
		for t: Vector2i in s.statues.keys() + s.wet.keys():
			actions.append(["s", t])
		for a: Array in actions:
			var c = s.clone()
			var ev: Array
			match a[0]:
				"m": ev = PR.apply_move(data, c, a[1])
				"c": ev = PR.apply_climb(data, c, a[1])
				"t": ev = PR.apply_throw(data, c, a[1])
				"s": ev = PR.apply_suck(data, c, a[1])
			if ev.is_empty() or c.dead or c.won or seen.has(c.key()):
				continue
			seen[c.key()] = true
			var path: Array = (item[1] as Array) + [a]
			if want.call(c):
				return {"ok": true, "path": path}
			queue.append([c, path])
	return {"ok": false, "path": []}

func act(a: Array, label: String) -> void:
	match a[0]:
		"m": scene.act_step(a[1])
		"c": scene.act_walk([["c", a[1]]])
		"t": scene.act_throw(a[1])
		"s": scene.act_suck(a[1])
	await settle(label)

# ---------------------------------------------------------------- Maße

## Oberste bemalte Zeile der Spalte `x` in Bild `i`.
func top_row(i: int, x: int) -> int:
	var img: Image = imgs[i]
	for y in 192:
		if img.get_pixel(x, y).a > 0.5:
			return y
	return 999

func load_images() -> void:
	var N7: GDScript = load("res://scripts/puzzle/n7_stil.gd")
	var strip: Image = (N7.element_tex(5, "koi_schwimmen") as Texture2D).get_image()
	imgs.append((N7.element_tex(5, "koi") as Texture2D).get_image())
	for f in 8:
		imgs.append(strip.get_region(Rect2i(f * 192, 0, 192, 192)))

func _sizes() -> void:
	print("== Maße ==")
	var x0 := 999
	var x1 := 0
	var y0 := 999
	var y1 := 0
	for img: Image in imgs:
		for y in 192:
			for x in 192:
				if img.get_pixel(x, y).a > 0.05:
					x0 = mini(x0, x)
					x1 = maxi(x1, x + 1)
					y0 = mini(y0, y)
					y1 = maxi(y1, y + 1)
	var k: float = PA.KOI_PX
	var length := (x1 - x0) * k
	check(absf(k / (CS / 128.0 * 0.9) - 1.6) < 0.001, "1,6-mal so groß wie in N15")
	check(length > 1.4 * CS and length < 1.6 * CS, "sichtbarer Umriss %.1f px = %.2f Zellen lang, %.1f px hoch" % [length, length / CS, (y1 - y0) * k])
	# Körper mit Rückenflosse: von der Flossenspitze bis zur Bauchflosse, ohne Schwanz (Spalten 80 bis 150)
	var b0 := 999
	var b1 := 0
	for y in 192:
		for x in range(80, 150):
			if imgs[0].get_pixel(x, y).a > 0.5:
				b0 = mini(b0, y)
				b1 = maxi(b1, y + 1)
	var share: float = (PA.KOI_LINE_ROW - b0) / float(b1 - b0)
	check(share > 0.27 and share < 0.39, "Wasserlinie %.2f der Körperhöhe von oben (Zeilen %d bis %d)" % [share, b0, b1])
	var line: float = PA.WATERLINE_N7
	var deepest: float = line + (y1 - PA.KOI_LINE_ROW) * k + 3.0
	check(deepest <= CS * 0.5, "tiefster Punkt im tiefsten Stand %.1f px über der Feldunterkante" % (CS * 0.5 - deepest))
	var feet: float = PA.koi_drop(5) - CS * 0.5
	check(line - feet >= 5.0, "Füße %.1f px über der Wasserlinie, im tiefsten Stand %.1f px" % [line - feet, line - feet - 3.0])

## Rückenlinie: unter den Füßen ist in jedem Bild Rücken, nicht Schwanz oder Luft.
func _back() -> void:
	var pic_cls: GDScript = PA.get_script_constant_map()["KoiPic"]
	var worst_air := 0.0
	var worst_deep := 0.0
	for x in range(int(pic_cls.FEET_MIN), int(pic_cls.FEET_MAX) + 1, 2):
		var feet: float = pic_cls.back_row(float(x))
		# Fußbreite: etwa 24 Bildpunkte um die Spalte; es zählt der höchste Rückenpunkt darunter
		for i in imgs.size():
			var top := 999
			for dx in range(-12, 13, 4):
				top = mini(top, top_row(i, x + dx))
			worst_air = maxf(worst_air, (top - feet) * PA.KOI_PX)
			worst_deep = maxf(worst_deep, (feet - top) * PA.KOI_PX)
	check(worst_air <= 3.5 and worst_deep <= 10.0,
		"Rücken unter den Füßen (Spalten %d bis %d): höchstens %.1f px Luft, höchstens %.1f px vor der Flosse" % [pic_cls.FEET_MIN, pic_cls.FEET_MAX, worst_air, worst_deep])

## Über alle Lagen, Richtungen und Wendestände eines Beckens: nichts über die Wände, Füße auf dem Rücken.
func sweep(k: Node, label: String) -> Dictionary:
	var pic = k.pic
	var home: Vector2 = k.position
	var home_face: float = pic.scale.x
	var lo: float = k.pool.x + CS * 0.5
	var hi: float = k.pool.y - CS * 0.5
	var res := {"cut": 0.0, "bad": 0, "jump": 0.0, "n": 0}
	for face: float in [1.0, -1.0, 0.6, -0.6, 0.12, -0.12]:
		var x := lo
		var last := 1.0e9
		while x <= hi + 0.01:
			k.position.x = x
			pic.scale.x = face
			var shift: float = pic.shift_now()
			var col: float = pic.feet_column()
			var a: float = face * (pic.LEFT_COL - 96.0) * PA.KOI_PX
			var b: float = face * (pic.RIGHT_COL - 96.0) * PA.KOI_PX
			var left: float = x + shift + minf(a, b)
			var right: float = x + shift + maxf(a, b)
			res["cut"] = maxf(res["cut"], maxf(k.pool.x - left, right - k.pool.y))
			if col < pic.FEET_MIN - 0.01 or col > pic.FEET_MAX + 0.01:
				res["bad"] += 1
			if last < 1.0e8:
				res["jump"] = maxf(res["jump"], absf(shift - last))
			last = shift
			res["n"] += 1
			x += 1.0
	k.position = home
	pic.scale.x = home_face
	pic.refresh()
	return res

# ---------------------------------------------------------------- Bilder

func grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func save(img: Image, name: String) -> void:
	if out != "":
		img.save_jpg("%s/%s.jpg" % [out, name], 0.88)

## Ausschnitt 4 x 3 Zellen um den Koi, 640 x 480.
func crop_koi(img: Image, cell: Vector2i) -> Image:
	var c: Vector2 = root.get_final_transform() * (room().get_global_transform() * room().grid.cell_center(cell))
	var px: float = CS * scene.zoom * root.get_final_transform().get_scale().x
	var r := Rect2(c - Vector2(2.0, 2.0) * px, Vector2(4.0, 3.0) * px)
	r.position.x = clampf(r.position.x, 0.0, float(img.get_width()) - r.size.x)
	var cr := img.get_region(Rect2i(r))
	cr.resize(640, 480, Image.INTERPOLATE_LANCZOS)
	return cr

## Zwei Schwimmphasen (halbe Schwingung auseinander) des Stands, der gerade steht.
func phases(name: String) -> Array:
	var k = room().koi_nodes()[0]
	var a := await grab()
	save(a, name + "_phase1")
	var crop_a := crop_koi(a, k.cell)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		await process_frame
	var b := await grab()
	save(b, name + "_phase2")
	return [crop_a, crop_koi(b, room().koi_nodes()[0].cell)]

func sheet(rows: Array, name: String) -> void:
	if out == "" or rows.is_empty():
		return
	var sh := Image.create(1280, 480 * rows.size(), false, Image.FORMAT_RGB8)
	sh.fill(Color.BLACK)
	for y in rows.size():
		for x in (rows[y] as Array).size():
			sh.blit_rect(rows[y][x], Rect2i(0, 0, 640, 480), Vector2i(x * 640, y * 480))
	save(sh, name)

## Bildprobe: Was der Koi am Bild ändert, liegt zwischen den Beckenwänden.
func probe_walls(k: Node) -> int:
	var pic = k.pic
	var reduce: bool = gs.settings["reduce_motion"]
	gs.settings["reduce_motion"] = true
	scene.player_node.visible = false   # Inky bewegt sich auch bei „Bewegung reduzieren“
	await wait(0.3)
	var with := await grab()
	k.visible = false
	await wait(0.1)
	var without := await grab()
	k.visible = true
	scene.player_node.visible = true
	gs.settings["reduce_motion"] = reduce
	var tf: Transform2D = root.get_final_transform() * room().get_global_transform()
	var left: float = (tf * Vector2(k.pool.x, k.position.y)).x - 1.5
	var right: float = (tf * Vector2(k.pool.y, k.position.y)).x + 1.5
	var mid: float = (tf * k.position).y
	var px: float = CS * tf.get_scale().x
	var bad := 0
	var inside := 0
	for y in range(int(mid - px), int(mid + px * 0.6)):
		for x in range(int(left - px), int(right + px)):
			if x < 0 or x >= with.get_width() or y < 0 or y >= with.get_height():
				continue
			var d := with.get_pixel(x, y)
			var e := without.get_pixel(x, y)
			if absf(d.r - e.r) + absf(d.g - e.g) + absf(d.b - e.b) > 0.12:
				if x < left or x > right:
					if bad == 0:
						print("     ausserhalb bei ", Vector2i(x, y), " Waende ", left, " ", right, " Koi ", tf * k.position)
						save(with, "probe_mit_%d" % checks)
						save(without, "probe_ohne_%d" % checks)
					bad += 1
				else:
					inside += 1
	if inside < 200:
		return -1
	return bad

## Füße (Raumkoordinate y) von Inky bzw. einem Echo gegen den Rücken des Koi darunter.
func feet_error(k: Node, feet_y: float) -> float:
	var pic = k.pic
	var back: float = k.position.y + PA.WATERLINE_N7 + (pic.back_row(pic.feet_column()) - PA.KOI_LINE_ROW) * PA.KOI_PX + pic.bob_now()
	return absf(feet_y - back)

func koi_under(cell: Vector2i) -> Node:
	if PR.is_brush(room().data.at(cell)):
		return null
	var below := cell + Vector2i.DOWN
	while PR.obj_at(scene.state, below) != "":
		if PR.is_brush(room().data.at(below)):
			return null
		below += Vector2i.DOWN
	for k in room().koi_nodes():
		if k.cell == below:
			return k
	return null

## Inky und alle Echos, die (ohne Stapel dazwischen) auf einem Koi stehen: Abweichung der Füße in px.
func figure_errors() -> Array:
	var res: Array = []
	var s = scene.state
	var k := koi_under(s.player)
	if k != null and PR.obj_at(s, s.player + Vector2i.DOWN) == "":
		res.append(["Inky", feet_error(k, scene.player_drawn().y - room().position.y + CS * 0.5)])
	for key: String in room()._obj_nodes:
		var n: Node2D = room()._obj_nodes[key]
		var cell: Vector2i = n.get_meta("cell")
		var u := koi_under(cell)
		if key.begins_with("e:") and u != null and PR.obj_at(s, cell + Vector2i.DOWN) == "":
			res.append(["Echo", feet_error(u, n.position.y + float(n.get_meta("sink", 0.0)) + float(n.get_meta("ride", 0.0)) + CS * 0.5)])
	return res

func run_room(rid: String, stats: Dictionary) -> void:
	print("== ", rid, " ==")
	await open_room(rid)
	var kois: Array = room().koi_nodes()
	check(not kois.is_empty() and kois[0].pic != null, "%s: großer Koi da" % rid)
	var k = kois[0]
	var cells := int(round((k.pool.y - k.pool.x) / CS))
	var sw := sweep(k, rid)
	check(sw["bad"] == 0, "%s: Becken %d Felder, %d Lagen: unter den Füßen immer Rücken" % [rid, cells, sw["n"]])
	check(sw["jump"] <= 2.0, "%s: Versatz ohne Sprung (größter Schritt %.2f px je px Schwimmen); Maske schneidet höchstens %.1f px" % [rid, sw["jump"], maxf(sw["cut"], 0.0)])
	var bad := await probe_walls(k)
	check(bad == 0, "%s: Bildprobe: nichts vom Koi jenseits der Beckenwände (%d Bildpunkte)" % [rid, bad])
	var rows: Array = []
	rows.append(await phases(rid + "_allein"))
	for what: String in ["inky", "echo"]:
		await open_room(rid)
		var want := func(s) -> bool: return on_koi(s, s.player) if what == "inky" else echo_on_koi(s)
		var found := search(want)
		if not found["ok"]:
			print("     %s: kein Stand mit %s auf dem Koi in %d Ständen erreichbar" % [rid, what, LIMIT])
			stats["fehlt"].append("%s %s" % [rid, what])
			continue
		for a: Array in found["path"]:
			await act(a, "%s %s %s" % [rid, what, a])
		var errs := figure_errors()
		var mx := 0.0
		for e: Array in errs:
			mx = maxf(mx, e[1])
		var want_ok: bool = on_koi(scene.state, scene.state.player) if what == "inky" else echo_on_koi(scene.state)
		check(want_ok and mx <= 1.5, "%s: %s auf dem Koi nach %d Aktionen, Füße %.2f px neben dem Rücken (%d Figuren)" % [rid, what, (found["path"] as Array).size(), mx, errs.size()])
		# Mitschwingen: über eine halbe Schwingung
		var follow := 0.0
		for i in 80:
			await process_frame
			for e: Array in figure_errors():
				follow = maxf(follow, e[1])
		check(follow <= 1.5, "%s: %s hebt und senkt sich mit (höchstens %.2f px Abstand)" % [rid, what, follow])
		rows.append(await phases(rid + "_" + what))
		if what == "echo":
			var on_screen: Array = []
			for key: String in room()._obj_nodes:
				if key.begins_with("e:") and koi_under(room()._obj_nodes[key].get_meta("cell")) != null:
					on_screen.append(room()._obj_nodes[key])
			if not on_screen.is_empty():
				var n: Node2D = on_screen[0]
				var f: Vector2 = n.position + Vector2(0, float(n.get_meta("sink", 0.0)) + float(n.get_meta("ride", 0.0)))
				check(scene.figure_at(f).get("kind", "") != "", "%s: Tipp auf das Bild des Echos trifft eine Figur" % rid)
		# Rückgängig bis zum Anfang: ohne Versatzreste
		for i in (found["path"] as Array).size():
			scene.undo()
			await settle()
			for e: Array in figure_errors():
				if e[1] > 1.5:
					check(false, "%s: nach Rückgängig %s %.2f px daneben" % [rid, e[0], e[1]])
					for key: String in room()._obj_nodes:
						var n: Node2D = room()._obj_nodes[key]
						print("     ", key, " pos=", n.position, " sink=", n.get_meta("sink", 0.0), " ride=", n.get_meta("ride", 0.0), " old=", PR.is_old_echo(room().data, scene.state, n.get_meta("cell")))
					for kk in room().koi_nodes():
						print("     koi ", kk.cell, " ", kk.position, " rise=", kk.rise(), " spieler=", scene.state.player)
	sheet(rows, rid + "_blatt")

## Becken mit 1 und 2 Feldern, ein ganzer Stapel und ein nasses Echo auf dem Koi.
func _small_and_stack() -> void:
	print("== Kleine Becken, Stapel, nasses Echo ==")
	await open_room("w05_06_01")
	var k = room().koi_nodes()[0]
	var home: Vector2 = k.pool
	for cells in [1, 2]:
		var left: float = k.position.x - CS * 0.5
		k.pool = Vector2(left, left + CS * cells)
		var sw := sweep(k, "%d Felder" % cells)
		check(sw["bad"] == 0, "Becken mit %d Feld(ern): Füße auf dem Rücken, Maske schneidet %.1f px" % [cells, sw["cut"]])
		k.pic.refresh()
		if out != "":
			var img := await grab()
			save(crop_koi(img, k.cell), "becken_%d_feld" % cells)
	k.pool = home
	var rv = room()
	var s = PR.initial_state(rv.data)
	var above: Vector2i = k.cell + Vector2i.UP
	s.statues[above] = true
	s.wet[above + Vector2i.UP] = 3
	s.player = above + Vector2i.UP * 2
	scene.state = s
	rv._snap = true
	rv.refresh_elements(s)
	rv.sync_objects(s, false)
	scene._place_player()
	await wait(0.5)
	var off := offsets()
	var k_drop: float = PA.koi_drop(5) + k.rise()
	var nodes := 0
	var worst := 0.0
	for key: String in rv._obj_nodes:
		var n: Node2D = rv._obj_nodes[key]
		nodes += 1
		worst = maxf(worst, absf(float(off[n.get_instance_id()]) - (float(n.get_meta("sink", 0.0)) + k.rise())))
	check(nodes == 2 and worst < 0.6, "Stapel aus trockenem und nassem Echo schwingt mit (%.2f px)" % worst)
	check(absf(float(off["inky"]) - (scene.support_drop(above + Vector2i.UP) + k.rise())) < 0.6,
		"Inky oben auf dem Stapel schwingt mit (Versatz %.1f, Koi %.1f)" % [off["inky"], k_drop])
	if out != "":
		var img := await grab()
		save(crop_koi(img, k.cell), "stapel_auf_koi")

## Alle Skins: Inky und ein Echo auf dem Koi, gleiche Höhe.
func _skins() -> void:
	print("== Alle Skins ==")
	SK.all_free = true
	var old_skin = gs.setting("skin")
	var tiles: Array = []
	var worst := 0.0
	var n := 0
	for id: String in SK.ids():
		SK.select(id)
		await open_room("w05_06_01")
		SK.select(id)
		var k = room().koi_nodes()[0]
		var found := search(func(s) -> bool: return on_koi(s, s.player))
		for a: Array in found["path"]:
			await act(a, "skin %s" % id)
		for e: Array in figure_errors():
			worst = maxf(worst, e[1])
		n += 1
		if out != "":
			var img := await grab()
			tiles.append(crop_koi(img, room().koi_nodes()[0].cell))
	check(worst <= 1.5, "%d Skins: Füße auf dem Rücken (%.2f px)" % [n, worst])
	SK.select(str(old_skin) if old_skin != null else "schwarz")
	gs.set_setting("skin", old_skin if old_skin != null else "schwarz")
	var rows: Array = []
	for i in range(0, tiles.size(), 2):
		rows.append(tiles.slice(i, i + 2))
	sheet(rows, "skins_auf_koi")

## D4: Ring aus „Lösung zeigen“ mit dem Saum des Tropfenrings, auf hellem Papier.
func _ring() -> void:
	print("== D4: Ring ==")
	var DR: GDScript = load("res://scripts/puzzle/demo_ring.gd")
	var a: Image = (DR.ring_tex() as Texture2D).get_image()
	var b: Image = (PA.ring_tex() as Texture2D).get_image()
	check(a.get_data() == b.get_data(), "dasselbe Bild wie der Ring am Tropfen")
	var seam := a.get_pixel(64 + int(round(0.915 * 64.0)), 64)
	check(seam.r < 0.3 and seam.b > seam.r and absf(seam.a - 0.5) < 0.08, "Saum dunkel, halbe Deckkraft (%s)" % seam)
	if out == "":
		return
	await open_room("w05_06_01")
	gs.settings["reduce_motion"] = true
	# eine freie Zelle auf hellem Papier: rundum Luft
	var data = room().data
	var cell := Vector2i(-1, -1)
	for y in range(1, data.rows - 1):
		for x in range(1, data.cols - 1):
			var c := Vector2i(x, y)
			if cell.x >= 0:
				break
			if c != scene.state.player and [c, c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP].all(
					func(n: Vector2i) -> bool: return data.at(n) == "." and PR.obj_at(scene.state, n) == "" and n != scene.state.player):
				cell = c
	check(cell.x >= 0, "freie Zelle auf hellem Papier: %s" % cell)
	scene._demo_ring(cell)
	await wait(0.15)
	var img := await grab()
	save(img, "ring_auf_papier")
	var c: Vector2 = root.get_final_transform() * (room().get_global_transform() * room().grid.cell_center(cell))
	var px: float = CS * scene.zoom * root.get_final_transform().get_scale().x
	var cr := img.get_region(Rect2i(Rect2(c - Vector2.ONE * px, Vector2.ONE * px * 2.0)))
	cr.resize(540, 540, Image.INTERPOLATE_LANCZOS)
	save(cr, "ring_auf_papier_nah")
	gs.settings["reduce_motion"] = false

func _run() -> void:
	await process_frame
	create_timer(1500).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "user://n16-i-test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	PA = load("res://scripts/puzzle/paper_art.gd")
	SK = load("res://scripts/universally/skins.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	root.size = SIZE
	load_images()
	_sizes()
	_back()
	var stats := {"fehlt": []}
	for rid: String in ROOMS:
		await run_room(rid, stats)
	await _small_and_stack()
	await _skins()
	await _ring()
	check(jumps <= 4.0, "kein Sprung: größte Änderung des Höhenversatzes je Bild %.2f px (%s)" % [jumps, jump_where])
	print("Nicht erreichbar: ", stats["fehlt"])
	gs.wipe()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)
