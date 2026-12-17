extends SceneTree
## Lauf N8, Strang R: Rand als eine Linie, großer Tintenfresser, Brandlöcher, Welt 4 (Dunkelheit, Regen).
## Mit Fenster (empfohlen): Der Rand wird in SubViewports gebacken und aus der Textur gemessen. Ohne Fenster
## (--headless, wie `run_all_tests.sh`) laufen nur die Prüfungen ohne Bildmessung:
##   export APPDATA="C:\dev\Inkarus\build\n8\r\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n8_r_view_test.gd
## Exit-Code 0 = alles grün.

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var WP: GDScript
var headless := DisplayServer.get_name() == "headless"

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func settle() -> void:
	for i in 4:
		await process_frame
	if not headless:
		await RenderingServer.frame_post_draw
	await process_frame
	if not headless:
		for i in 3:
			await process_frame

func open_level(lid: String) -> void:
	cls.next_level_path = "res://levels/%s.level" % lid
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await settle()

static func alpha_at(img: Image, px: Vector2) -> float:
	var x := int(px.x)
	var y := int(px.y)
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return 0.0
	return img.get_pixel(x, y).a

## Messung der Rand-Dicke an einer geraden Kante: ab `from` (Raumpunkt) in Richtung `dir` über Alpha 0 bis zur
## ersten Deckung >= 0,5, dann die Länge dieser Deckung in Raumpunkten. -1, wenn keine gefunden.
func run_len(wp, img: Image, from: Vector2, dir: Vector2) -> float:
	var step := 0.25
	var pos := 0.0
	var started := false
	var start := 0.0
	while pos < 40.0:
		var a := alpha_at(img, wp.rim_px(from + dir * pos))
		if not started and a >= 0.5:
			started = true
			start = pos
		elif started and a < 0.5:
			return pos - start
		pos += step
	return -1.0

func check_rim_room(room, label: String, thick_acc: Dictionary) -> void:
	var wp = room.wall_painter
	if headless:
		check(wp._rim_vp != null and wp.get_node_or_null("Rand") is Sprite2D and wp._rim_vp.size.x > 100, "%s: Rand-Aufbau da (ohne Fenster keine Bildmessung)" % label)
		return
	var img: Image = wp.rim_image()
	check(img != null and not img.is_empty() and img.get_size() == Vector2i(wp._rim_vp.size), "%s: Backtextur da (%s)" % [label, str(img.get_size()) if img != null else "-"])
	if img == null or img.is_empty():
		return
	# 1. geschlossen: an jedem Punkt der Kontur, 3 Raumpunkte nach außen, liegt Rand
	var total := 0
	var weak := 0
	var min_a := 1.0
	for pts: PackedVector2Array in wp.contour():
		var n := pts.size()
		var closed := pts[0].is_equal_approx(pts[n - 1]) and n > 2
		var cnt := n - 1 if closed else n
		for i in cnt:
			var pi := (i - 1 + cnt) % cnt if closed else maxi(i - 1, 0)
			var ni := (i + 1) % cnt if closed else mini(i + 1, n - 1)
			var d1: Vector2 = pts[i] - pts[pi]
			var d2: Vector2 = pts[ni] - pts[i]
			var n1 := Vector2(d1.y, -d1.x).normalized() if d1.length() > 0.001 else Vector2.ZERO
			var n2 := Vector2(d2.y, -d2.x).normalized() if d2.length() > 0.001 else Vector2.ZERO
			var nv := (n1 + n2).normalized()
			if nv == Vector2.ZERO:
				continue
			var qp: Vector2 = pts[i] + nv * 3.0
			var gp: Vector2 = (qp - wp.grid_rect().position) / float(PuzzleGrid.CELL_SIZE)
			if wp.is_floor(Vector2i(floori(gp.x), floori(gp.y))):
				continue   # Spitze, an der zwei Böden einander diagonal berühren: die Probe landet im anderen Boden
			var a := alpha_at(img, wp.rim_px(qp))
			total += 1
			min_a = minf(min_a, a)
			if a < 0.9:
				weak += 1
				print("    schwach: Raum ", room.data.id, " Punkt ", pts[i], " n ", nv, " d1 ", d1, " d2 ", d2, " alpha ", a)
	check(total > 20 and min_a >= 0.5 and weak <= maxi(1, total / 100),
		"%s: Rand geschlossen um die ganze Kontur (%d Punkte, schwächster %.2f, unter 0,9: %d)" % [label, total, min_a, weak])
	# 2. Farbe = dunkel der Welt
	var col: Color = N7Stil.dunkel(wp.welt)
	var any := false
	var col_ok := true
	for pts: PackedVector2Array in wp.contour():
		for i in range(0, pts.size(), 7):
			var d1: Vector2 = pts[mini(i + 1, pts.size() - 1)] - pts[i]
			if d1.length() < 0.01:
				continue
			var c := img.get_pixelv(Vector2i(wp.rim_px(pts[i] + Vector2(d1.y, -d1.x).normalized() * 3.0)))
			if c.a > 0.95:
				any = true
				if absf(c.r - col.r) > 0.03 or absf(c.g - col.g) > 0.03 or absf(c.b - col.b) > 0.03:
					col_ok = false
	check(any and col_ok, "%s: Farbe des Rands = dunkel der Welt %d (%s)" % [label, wp.welt, col.to_html(false)])
	# 3. Dicke an geraden Kanten: unten (Standfläche) und seitlich
	var cs := float(PuzzleGrid.CELL_SIZE)
	for r in room.data.rows:
		for c in room.data.cols:
			var cell := Vector2i(c, r)
			if not wp.is_floor(cell):
				continue
			var rect: Rect2 = room.grid.cell_rect(cell)
			if wp.is_wall_drawn(cell + Vector2i.DOWN) and wp.data.in_bounds(cell + Vector2i.DOWN) and wp.is_floor(cell + Vector2i.LEFT) and wp.is_floor(cell + Vector2i.RIGHT):
				var l := run_len(wp, img, Vector2(rect.get_center().x, rect.end.y - 5.0), Vector2.DOWN)
				if l > 0.0:
					(thick_acc["unten"] as Array).append(l / cs)
			if wp.is_wall_drawn(cell + Vector2i.RIGHT) and wp.data.in_bounds(cell + Vector2i.RIGHT) and wp.is_floor(cell + Vector2i.UP) and wp.is_floor(cell + Vector2i.DOWN):
				var l2 := run_len(wp, img, Vector2(rect.end.x - 5.0, rect.get_center().y), Vector2.RIGHT)
				if l2 > 0.0:
					(thick_acc["seite"] as Array).append(l2 / cs)

func mean(a: Array) -> float:
	var s := 0.0
	for v in a:
		s += float(v)
	return s / maxf(a.size(), 1)

func _run() -> void:
	await process_frame
	create_timer(900).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n8-r-view-test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	WP = load("res://scripts/puzzle/wall_painter.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	root.size = Vector2i(1080, 1920)

	print("== Teil 1: Rand als eine Linie ==")
	var thick := {"unten": [], "seite": []}
	for lid in ["w03_11", "w02_12", "w04_13", "w05_06", "w01_08", "w01_12"]:
		await open_level(lid)
		check(scene.current_room().wall_painter.get_node_or_null("Rand") is Sprite2D
			and scene.current_room().wall_painter.get_node_or_null("Standflaeche") == null, "%s: ein Rand-Sprite, keine Strich-Standfläche" % lid)
		for room in scene.rooms:
			check_rim_room(room, "%s Raum %d" % [lid, room.index + 1], thick)
	if headless:
		print("  (ohne Fenster: Messung von Dicke und Wandwechsel im Bild entfällt)")
	var t_u := mean(thick["unten"])
	var t_s := mean(thick["seite"])
	print("  Dicke gemessen: unten %.3f Zellen (%d Messungen), seitlich %.3f Zellen (%d Messungen)" % [t_u, thick["unten"].size(), t_s, thick["seite"].size()])
	if not headless:
		check(thick["unten"].size() >= 5 and absf(t_u - WP.STAND_HEIGHT) < 0.025, "unten (Standfläche) etwa 18 %% einer Zelle (gemessen %.1f %%)" % (t_u * 100.0))
		check(thick["seite"].size() >= 5 and absf(t_s - WP.RIM_WIDTH) < 0.02, "seitlich etwa 10 %% einer Zelle (gemessen %.1f %%)" % (t_s * 100.0))
		check(t_u > t_s * 1.4, "unten deutlich dicker als seitlich (%.2f gegen %.2f)" % [t_u, t_s])

	print("== Rand neu nach Wandwechsel ==")
	await open_level("w01_08")
	var rm = scene.current_room()
	var wp = rm.wall_painter
	var before_img: Image = wp.rim_image() if not headless else null
	var cell := Vector2i(-1, -1)
	var dir := Vector2i.ZERO
	for r in rm.data.rows:
		for c in rm.data.cols:
			if cell.x >= 0:
				break
			var cc := Vector2i(c, r)
			if wp.is_wall_drawn(cc) and wp.data.in_bounds(cc):
				for dv: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if wp.is_floor(cc + dv):
						cell = cc
						dir = dv
						break
	var rect: Rect2 = rm.grid.cell_rect(cell)
	var probe: Vector2 = rect.get_center() + Vector2(dir) * (rect.size.x * 0.5 - 3.0)   # 3 Punkte tief in der Wand, an der Kante zum Boden
	var a_before := alpha_at(before_img, wp.rim_px(probe)) if not headless else 1.0
	var bakes0: int = wp._rim_bakes
	wp.set_override({cell: false})
	await settle()
	check(wp._rim_bakes == bakes0 + 1, "Wand wird Luft: genau ein neues Backen")
	if not headless:
		var after_img: Image = wp.rim_image()
		var a_after := alpha_at(after_img, wp.rim_px(probe))
		check(a_before >= 0.5 and a_after < 0.05, "Wand wird Luft: an der Kante lag Rand (%.2f), jetzt ist es Boden (%.2f)" % [a_before, a_after])
		check(after_img.get_data() != before_img.get_data(), "Wand wird Luft: Rand-Bild ist ein anderes")
	wp.set_override({cell: false})
	await settle()
	check(wp._rim_bakes == bakes0 + 1, "gleicher Zustand noch einmal gesetzt: kein neues Backen")
	wp.set_override({})
	await settle()
	if not headless:
		check(alpha_at(wp.rim_image(), wp.rim_px(probe)) >= 0.5, "Wand wieder fest: der Rand ist wieder da")

	print("== Speicher und Maske ==")
	var bytes := 0
	for room in scene.rooms:
		bytes += room.wall_painter._rim_vp.size.x * room.wall_painter._rim_vp.size.y * 4
	print("  w01_08: %d Räume, Backtexturen zusammen %.1f MB" % [scene.rooms.size(), bytes / 1048576.0])
	check(headless or wp._mask_vp == null, "die Bodenmaske ist nach dem Backen wieder freigegeben")

	print("== Teil 4: großer Tintenfresser in w01_12 ==")
	await open_level("w01_12")
	var e = scene.backdrop.eater
	check(e != null and e.tex.resource_path.ends_with("hintergrund/tintenfresser_gross.png") and e.tex.get_size() == Vector2(1080, 900),
		"w01_12: tintenfresser_gross.png, 1080 x 900")
	var view := root.get_visible_rect().size
	e.view = view
	check(e != null and e.fit == "breite_oben" and e.factor == 0.0 and absf(e._k() * 1080.0 - view.x) < 0.01,
		"auf voller Bildschirmbreite skaliert (Faktor %.3f, Breite %.1f von %.1f)" % [e._k(), e._k() * 1080.0, view.x])
	var kids: Array = scene.backdrop.get_children()
	check(kids.find(e) > kids.find(scene.backdrop.back), "über dem Hintergrund")
	check(scene.backdrop.layer < 0 and scene.rooms[0].wall_painter != null, "Hintergrund-Ebene liegt unter den Räumen (Tönung und Boden darüber)")
	check(not FileAccess.file_exists("res://textures/n7/hintergrund/welt1_tintenfresser.png"), "das freigestellte alte Bild ist aus dem Projekt")
	for size: Vector2 in [Vector2(720, 1280), Vector2(720, 1760), Vector2(960, 1280)]:
		e.view = size
		check(absf(e._k() * 1080.0 - size.x) < 0.01, "Breite füllt auch bei %s" % str(size))

	print("== Teil 5: Brandlöcher in Welt 2 ==")
	# Formen: Maske und Rand je Form deckungsgleich (Maske weiß -> kein Hof im Loch; Loch liegt in der Brandzone)
	for k in 3:
		var mimg: Image = (load(N7Stil.brandloch_maske(k)) as Texture2D).get_image()
		var rimg: Image = (load(N7Stil.brandloch_rand(k)) as Texture2D).get_image()
		if mimg.is_compressed():
			mimg.decompress()
		if rimg.is_compressed():
			rimg.decompress()
		var inside := 0
		var clear := 0
		var w := mimg.get_width()
		for y in range(0, w, 2):
			for x in range(0, w, 2):
				if mimg.get_pixel(x, y).r > 0.5:
					inside += 1
					if rimg.get_pixel(x, y).a < 0.35:
						clear += 1
		var hp: PackedFloat32Array = WP.call("hole_profile", k, 0)
		var zp: PackedFloat32Array = WP.call("hole_profile", k, 1)
		var nested := true
		for i in hp.size():
			if hp[i] > zp[i] + 0.001:
				nested = false
		check(inside > 1000 and float(clear) / inside > 0.93 and nested,
			"Form %d: Maske liegt im freien Innern des Rand-Bilds (%.1f %% der Maske ohne Hof), Loch innerhalb der Brandzone" % [k + 1, 100.0 * clear / maxf(inside, 1)])
	var ids: PackedStringArray = cat.path_ids(2)
	var all_ids: Array[String] = []
	for i in ids:
		all_ids.append(i)
	all_ids.append(cat.bonus_of(2))
	var want_first := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3]
	var counts: Array[int] = []
	var csz := float(PuzzleGrid.CELL_SIZE)
	var bad_rod := 0
	var bad_open := 0
	var bad_size := 0
	var bad_view := 0
	var over_soll := 0
	var shapes := {}
	var stable := true
	var rows_out: Array[String] = []
	var min_rod := INF
	var min_open := INF
	for li in all_ids.size():
		var lid: String = all_ids[li]
		await open_level(lid)
		for room in scene.rooms:
			var w = room.wall_painter
			if room.index == 0:
				counts.append(w.hole_count())
			if w.welt != 2:
				rows_out.append("%s Raum %d: Optik Welt %d (look/skin), keine Rolle, keine Löcher" % [lid, room.index + 1, w.welt])
				continue
			if w.holes.size() > w.hole_count():
				over_soll += 1
			rows_out.append("%s Raum %d: Soll %d, Ist %d" % [lid, room.index + 1, w.hole_count(), w.holes.size()])
			var rr: Rect2 = w.rolle_rect()
			var rod: float = WP.ROLLE_ROD * w.view.x / 1080.0
			var rods: Array[Rect2] = [Rect2(0.0, rr.position.y, w.view.x, rod), Rect2(0.0, rr.end.y - rod, w.view.x, rod)]
			for h: Dictionary in w.holes:
				var sz: float = h["size"]
				shapes[int(h["shape"])] = true
				if sz < csz * WP.HOLE_MIN - 0.01 or sz > csz * WP.HOLE_MAX + 0.01:
					bad_size += 1
				var zone: PackedVector2Array = WP.call("hole_outline", int(h["shape"]), 1, h["c"], sz, float(h["rot"]))
				var hole: PackedVector2Array = WP.call("hole_outline", int(h["shape"]), 0, h["c"], sz, float(h["rot"]))
				for pt in zone:
					if pt.x < -0.01 or pt.x > w.view.x + 0.01:
						bad_view += 1
						break
				for rd in rods:
					var d: float = WP.call("outline_rect_dist", zone, h["c"], rd)
					min_rod = minf(min_rod, d)
					if d < csz * WP.HOLE_ROD_GAP - 0.01:
						bad_rod += 1
				for r in room.data.rows:
					for c in room.data.cols:
						if room.data.at(Vector2i(c, r)) == "#":
							continue
						var d2: float = WP.call("outline_rect_dist", hole, h["c"], room.grid.cell_rect(Vector2i(c, r)))
						min_open = minf(min_open, d2)
						if d2 < csz * WP.HOLE_OPEN_GAP - 0.01:
							bad_open += 1
			var again: Array = w.compute_holes(w.hole_count())
			if again != w.holes:
				stable = false
				print("    nicht fest: ", room.data.id, " ", again, " gegen ", w.holes)
	print("  Löcher je Level (Raum 1, Soll): ", counts)
	for l in rows_out:
		print("   ", l)
	print("  kleinster Abstand Brandzone zum Stab: %.1f Punkte (%.2f Zellen), Loch zur offenen Zelle: %.1f Punkte (%.2f Zellen)" % [min_rod, min_rod / csz, min_open, min_open / csz])
	check(counts == want_first.slice(0, counts.size()) and counts.size() == 13, "Anzahl im ersten Raum je Level 1 bis 12 und Bonus: %s" % str(counts))
	check(over_soll == 0, "nie mehr Löcher als Soll")
	check(bad_size == 0, "Größe 1,3 bis 1,8 Zellen (Lauf N9, vorher 1,5 bis 2,2)")
	check(bad_view == 0, "Brandzone liegt ganz im Bild (links/rechts)")
	check(bad_rod == 0, "Brandzone hält überall mindestens 0,25 Zellen Abstand zu jedem Holzstab")
	check(bad_open == 0, "Loch hält überall mindestens 0,5 Zellen Abstand zur nächsten offenen Zelle")
	check(shapes.size() == 3, "alle drei Formen kommen vor (%s)" % str(shapes.keys()))
	check(stable, "Lage fest: zweimal berechnet identisch")
	var last_id: String = all_ids[all_ids.size() - 2]
	await open_level(last_id)
	var first_build: Array = scene.rooms[0].wall_painter.holes.duplicate(true)
	await open_level(last_id)
	check(first_build == scene.rooms[0].wall_painter.holes, "Lage über zwei Aufbauten gleich (%s, %d Löcher)" % [last_id, first_build.size()])
	await open_level("w02_09")
	first_build = scene.rooms[0].wall_painter.holes.duplicate(true)
	await open_level("w02_09")
	check(first_build.size() > 0 and first_build == scene.rooms[0].wall_painter.holes, "Lage über zwei Aufbauten gleich (w02_09, %d Löcher)" % first_build.size())
	# Form und Drehung je Loch fest, nicht je Aufbau
	var hh: Dictionary = first_build[0]
	check(hh.has("shape") and hh.has("rot") and int(hh["shape"]) >= 0 and int(hh["shape"]) < 3, "Form und Drehung stehen im Loch (Form %d, Drehung %.2f)" % [int(hh["shape"]), float(hh["rot"])])
	await open_level("w01_08")
	check(scene.rooms[0].wall_painter.holes.is_empty(), "andere Welt: keine Löcher")

	print("== Teil 6: Welt 4, dunkler Rand ==")
	var bd: GDScript = load("res://scripts/puzzle/level_backdrop.gd")
	var want_dark := {"w04_01": 0.0, "w04_06": 0.425, "w04_11": 0.85, "w04_12": 0.85, "w04_13": 0.85}
	for lid: String in want_dark:
		await open_level(lid)
		var dk = scene.backdrop.dark
		check(dk != null and dk.tex.resource_path.ends_with("welt4/dunkel_rand.png") and absf(dk.modulate.a - float(want_dark[lid])) < 0.002,
			"%s: dunkel_rand.png mit Deckkraft %.3f (gemessen %.3f)" % [lid, float(want_dark[lid]), dk.modulate.a if dk != null else -1.0])
		check(dk != null and dk.fit == "cover" and dk.factor == 0.0 and dk.material == null, "%s: bildschirmfüllend, ohne Maske, ohne Parallaxe" % lid)
		var ord: Array = scene.backdrop.get_children()
		check(ord.find(dk) > ord.find(scene.backdrop.back), "%s: über dem Hintergrund" % lid)
	var steps: Array = []
	var even := true
	for l in range(1, 14):
		steps.append(snappedf(bd.dark_opacity(l), 0.001))
		even = even and absf(bd.dark_opacity(l) - minf(float(l - 1) * 0.085, 0.85)) < 0.0005
	check(even, "Deckkraft Level 1 bis 13 gleichmäßig bis 0,85: %s" % str(steps))
	await open_level("w03_11")
	check(scene.backdrop.dark == null, "Welt 3: kein dunkler Rand")

	print("== Teil 6: Regen ==")
	var rain_found := false
	for lid in cat.path_ids(4):
		await open_level(lid)
		var rl = scene.current_room().rain_layer
		if rl != null:
			rain_found = true
			var m: ShaderMaterial = rl.material
			var col: Vector3 = m.get_shader_parameter("rain")
			var want := Color("#b4c6e8")
			check(absf(col.x - want.r) < 0.002 and absf(col.y - want.g) < 0.002 and absf(col.z - want.b) < 0.002, "%s: Regenfarbe #b4c6e8" % lid)
			check(is_equal_approx(float(m.get_shader_parameter("alpha_k")), 1.4), "%s: Deckkraft x 1,4 (gekappt bei 1 im Shader)" % lid)
			var widen: float = float(m.get_shader_parameter("widen"))
			var tex := load("res://textures/objects/regen.png") as Texture2D
			var im := tex.get_image()
			if im.is_compressed():
				im.decompress()
			var fw := im.get_width() / 4
			var runs: Array[int] = []
			var run := 0
			for x in fw:
				var hit := false
				for y in im.get_height():
					if im.get_pixel(x, y).a > 0.16:
						hit = true
						break
				if hit:
					run += 1
				elif run > 0:
					runs.append(run)
					run = 0
			var avg := 0.0
			for rv in runs:
				avg += rv
			avg /= maxf(runs.size(), 1)
			print("  Streifen im Bild: %d Striche, mittlere Breite %.2f Bildpunkte, Shader verbreitert je Seite um %.2f" % [runs.size(), avg, widen])
			check(runs.size() >= 8 and absf((avg + 2.0 * widen) / avg - 1.5) < 0.08, "Strichbreite x 1,5 (%.2f -> %.2f)" % [avg, avg + 2.0 * widen])
			check(rl._back_node.material == rl.material, "Hintergrund-Regen ebenso")
			break
	check(rain_found, "ein Regenraum gefunden")

	print("== Export: nichts lädt die alten Bilder ==")
	var texts := ""
	for dir_path in ["res://scripts", "res://scenes", "res://themes", "res://data", "res://shaders"]:
		texts += _slurp(dir_path)
	for old in ["striche/rand", "standflaeche", "rand_trocken", "brandloch_rand.png", "brandloch_maske.png", "welt1_tintenfresser", "striche_pfad"]:
		check(not texts.contains(old), "kein Code, keine Szene und keine Daten nennen „%s“" % old)
	var cfg := FileAccess.get_file_as_string("res://export_presets.example.cfg")
	for old in ["textures/n7/striche/rand.png", "textures/n7/striche/standflaeche.png", "textures/n7/striche/rand_trocken.png",
			"textures/n7/welt2_rolle/brandloch_rand.png", "textures/n7/welt2_rolle/brandloch_maske.png"]:
		check(cfg.count(old) == 2, "exclude_filter (beide Android-Presets) enthält %s" % old)

	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures)
	quit(1 if failures > 0 else 0)

func _slurp(path: String) -> String:
	var out := ""
	var d := DirAccess.open(path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres") or f.ends_with(".json") or f.ends_with(".gdshader"):
			out += FileAccess.get_file_as_string(path + "/" + f)
	for sub in d.get_directories():
		out += _slurp(path + "/" + sub)
	return out
