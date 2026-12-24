extends "res://../tools/dev/n9_e_base.gd"

## Lauf N10, Strang R: Brandlöcher (Ausdehnung = Loch plus Kohlering, Alpha ab 0,5; Ruß nie über den Papierrand),
## Weichpapier-Kante in `ui_tinte` von Welt 4, Hintergrund der Menüs. Mit Fenster (empfohlen): Pixelproben im Bild.
## Ohne Fenster (--headless) laufen nur die Prüfungen ohne Bildmessung.
##   export APPDATA="C:\dev\Inkarus\build\n10\r\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n10_r_view_test.gd -- [--teil=3|4|5] [--out=<ABSOLUTER Ordner>]
## `--out`: schreibt `brandloecher_ist_soll.md` dorthin. Exit-Code 0 = alles grün.

var failures := 0
var checks := 0
var WP: GDScript
var N7S: GDScript
var PS: GDScript
var CAT: GDScript
var headless := DisplayServer.get_name() == "headless"
var out := ""
var teil := 0
var _pl := PackedFloat32Array()
var _pr := PackedFloat32Array()
var rolle_img: Image

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

func load_paper() -> void:
	rolle_img = (load(N7Stil.ROLLE) as Texture2D).get_image()
	if rolle_img.is_compressed():
		rolle_img.decompress()
	var w := rolle_img.get_width()
	_pl.resize(rolle_img.get_height())
	_pr.resize(rolle_img.get_height())
	for y in rolle_img.get_height():
		var x0 := 0
		while x0 < w / 2 and rolle_img.get_pixel(x0, y).a < 0.5:
			x0 += 1
		var x1 := w - 1
		while x1 > w / 2 and rolle_img.get_pixel(x1, y).a < 0.5:
			x1 -= 1
		_pl[y] = float(x0) + WP.ROLLE_BURN
		_pr[y] = float(x1 + 1) - WP.ROLLE_BURN

## Kleinster Abstand der Brandzone zum verbrannten Seitenrand (Raumpunkte), wie im N9-Test.
func paper_clearance(w, zone: PackedVector2Array, gap: float) -> float:
	var rr: Rect2 = w.rolle_rect()
	var ts := Vector2(1080.0, 1600.0)
	var sx := rr.size.x / ts.x
	var best := INF
	for pt in zone:
		var r0: int = clampi(int(w._rolle_row(pt.y - gap, rr, ts)), 0, 1599)
		var r1: int = clampi(int(w._rolle_row(pt.y + gap, rr, ts)), 0, 1599)
		for row in range(mini(r0, r1), maxi(r0, r1) + 1):
			best = minf(best, pt.x - rr.position.x - _pl[row] * sx)
			best = minf(best, _pr[row] * sx - (pt.x - rr.position.x))
	return best

## Papier-Alpha (Rollenbild) an einem Raumpunkt des Painters.
func paper_alpha(w, p: Vector2) -> float:
	var rr: Rect2 = w.rolle_rect()
	var ts := Vector2(1080.0, 1600.0)
	var row: int = clampi(int(w._rolle_row(p.y, rr, ts)), 0, 1599)
	var col: int = clampi(int((p.x - rr.position.x) / rr.size.x * ts.x), 0, 1079)
	return rolle_img.get_pixel(col, row).a

## Größtes Papier-Alpha in 6 Bildpunkten Umkreis (Filterung am Rand): "sicher außerhalb des Papiers", wenn klein.
func paper_alpha_near(w, p: Vector2) -> float:
	var rr: Rect2 = w.rolle_rect()
	var sx := rr.size.x / 1080.0
	var best := 0.0
	for d: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6), Vector2(4, 4), Vector2(-4, -4), Vector2(4, -4), Vector2(-4, 4)]:
		best = maxf(best, paper_alpha(w, p + d * sx))
	return best

## Halbmesser der Ausdehnung je Form aus dem Bild, unabhängig vom Spielcode: größter Abstand eines Bildpunkts
## mit Alpha >= `thr` (Rand-Bild) von der Mitte, in Anteilen der Bildbreite.
func image_extent(shape: int, thr: float) -> float:
	var img: Image = (load(N7Stil.brandloch_rand(shape)) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var best := 0.0
	for y in img.get_height():
		for x in w:
			if img.get_pixel(x, y).a >= thr:
				best = maxf(best, Vector2(x + 0.5 - w * 0.5, y + 0.5 - img.get_height() * 0.5).length() / float(w))
	return best

func path_of(s) -> String:
	var t: Texture2D = s.n7_tex()
	return t.resource_path if t != null else ""

func want(w: int, name: String) -> String:
	return N7S.call("element_pfad", w, name)

func settle_window() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	for i in 3:
		await process_frame

## Raum öffnen, im Fenster mit Wartezeit.
func open_level_wait(lid: String) -> void:
	await open_level_plain(lid)
	if not headless:
		await wait(2.0)
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		await settle_window()

## Raum öffnen ohne Wartezeit (Strukturprüfungen).
func open_level_plain(lid: String) -> void:
	gs.notes = {}
	cls.set("theme_override_world", 0)
	cls.next_level_path = CAT.path_for(lid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	for i in 4:
		await process_frame

func _run() -> void:
	await process_frame
	create_timer(1500).timeout.connect(func() -> void:
		print("FAIL Zeitlimit")
		quit(1))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--teil="):
			teil = int(a.substr(7))
	prepare("n10_r_test")
	WP = load("res://scripts/puzzle/wall_painter.gd")
	N7S = load("res://scripts/puzzle/n7_stil.gd")
	CAT = load("res://scripts/puzzle/level_catalog.gd")
	PS = load("res://scripts/puzzle/puzzle_state.gd")
	root.size = Vector2i(1080, 1920)
	if teil == 0 or teil == 3:
		await _teil3()
	if teil == 0 or teil == 4:
		await _teil4()
	if teil == 0 or teil == 5:
		await _teil5()
	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures, " (", checks, " Prüfungen)")
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- Teil 3: Brandlöcher

func _teil3() -> void:
	print("== Teil 3: Brandlöcher (Welt 2) ==")
	load_paper()
	var cs := float(PuzzleGrid.CELL_SIZE)
	check(is_equal_approx(WP.HOLE_ALPHA, 0.5), "Ausdehnung zählt ab Alpha 0,5 (HOLE_ALPHA %.2f)" % WP.HOLE_ALPHA)
	# Profil gegen das Bild gemessen (unabhängig): größter Halbmesser je Form
	for k in 3:
		var prof: PackedFloat32Array = WP.call("hole_profile", k, 1)
		var pmax := 0.0
		for v in prof:
			pmax = maxf(pmax, v)
		var imax := image_extent(k, 0.5)
		var i05 := image_extent(k, 0.05)
		check(absf(pmax - imax) < 0.02, "Form %d: Halbmesser der Brandzone %.3f = Bild bei Alpha 0,5 (%.3f); mit Ruß (Alpha 0,05) wären es %.3f" % [k + 1, pmax, imax, i05])
	var ids: PackedStringArray = CAT.path_ids(2)
	var all_ids: Array[String] = []
	for i in ids:
		all_ids.append(i)
	all_ids.append(CAT.bonus_of(2))
	var want_first := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3]
	var counts: Array[int] = []
	var rows: Array[String] = []
	var shortfall: Array[String] = []
	var no_hole: Array[String] = []
	var bad_paper := 0
	var bad_rod := 0
	var bad_open := 0
	var bad_size := 0
	var over_soll := 0
	var stable := true
	var min_paper := INF
	var min_rod := INF
	var min_open := INF
	var n_holes := 0
	var n_rooms := 0
	var n_have := 0
	var sum_ist := 0
	var sum_soll := 0
	for li in all_ids.size():
		var lid: String = all_ids[li]
		await open_level_plain(lid)
		for room in scene.rooms:
			var w = room.wall_painter
			if room.index == 0:
				counts.append(w.hole_count())
			if w.welt != 2:
				continue
			n_rooms += 1
			var soll: int = w.hole_count()
			var ist: int = w.holes.size()
			sum_ist += ist
			sum_soll += soll
			rows.append("| `%s_%02d` | %d | %d | %s |" % [lid, room.index + 1, ist, soll, "" if ist >= soll else "weniger als Soll"])
			if ist > soll:
				over_soll += 1
			if ist < soll:
				shortfall.append("%s_%02d: Ist %d / Soll %d" % [lid, room.index + 1, ist, soll])
			if soll >= 1:
				if ist >= 1:
					n_have += 1
				else:
					no_hole.append("%s_%02d" % [lid, room.index + 1])
			var rr: Rect2 = w.rolle_rect()
			var rod: float = WP.ROLLE_ROD * w.view.x / 1080.0
			var rods: Array[Rect2] = [Rect2(0.0, rr.position.y, w.view.x, rod), Rect2(0.0, rr.end.y - rod, w.view.x, rod)]
			for h: Dictionary in w.holes:
				n_holes += 1
				var sz: float = h["size"]
				if sz < cs * WP.HOLE_MIN - 0.01 or sz > cs * WP.HOLE_MAX + 0.01:
					bad_size += 1
				var zone: PackedVector2Array = WP.call("hole_outline", int(h["shape"]), 1, h["c"], sz, float(h["rot"]))
				var hole: PackedVector2Array = WP.call("hole_outline", int(h["shape"]), 0, h["c"], sz, float(h["rot"]))
				var pc := paper_clearance(w, zone, cs * WP.HOLE_SIDE_GAP)
				min_paper = minf(min_paper, pc)
				if pc < cs * WP.HOLE_SIDE_GAP - 0.01:
					bad_paper += 1
				for rd in rods:
					var d: float = WP.call("outline_rect_dist", zone, h["c"], rd)
					min_rod = minf(min_rod, d)
					if d < cs * WP.HOLE_ROD_GAP - 0.01:
						bad_rod += 1
				for r in room.data.rows:
					for c in room.data.cols:
						if room.data.at(Vector2i(c, r)) == "#":
							continue
						var d2: float = WP.call("outline_rect_dist", hole, h["c"], room.grid.cell_rect(Vector2i(c, r)))
						min_open = minf(min_open, d2)
						if d2 < cs * WP.HOLE_OPEN_GAP - 0.01:
							bad_open += 1
			if w.compute_holes(w.hole_count()) != w.holes:
				stable = false
	print("  Löcher je Level (Raum 1, Soll): ", counts)
	print("  %d Räume mit Rolle, %d Löcher (Soll zusammen %d), Räume mit weniger Löchern als Soll (%d):" % [n_rooms, n_holes, sum_soll, shortfall.size()])
	for l in shortfall:
		print("    ", l)
	print("  kleinster Abstand: Brandzone zum Seitenrand %.1f Punkte (%.2f Zellen), zum Stab %.1f (%.2f), Loch zur offenen Zelle %.1f (%.2f)" % [
		min_paper, min_paper / cs, min_rod, min_rod / cs, min_open, min_open / cs])
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		var f := FileAccess.open(out + "/brandloecher_ist_soll.md", FileAccess.WRITE)
		f.store_string("# Brandlöcher in Welt 2: Ist und Soll je Raum (Lauf N10, Strang R)\n\n")
		f.store_string("Ausdehnung = Loch plus Kohlering (Alpha ab 0,5). Abstände wie N9: 0,2 Zellen zum verbrannten Seitenrand, 0,25 zum Holzstab, Loch 0,5 zur offenen Zelle.\n\n")
		f.store_string("Zusammen: Ist %d, Soll %d, Räume mit Rolle %d, Räume mit Soll >= 1 und mindestens einem Loch: %d, ohne Loch trotz Soll >= 1: %d.\n\n" % [sum_ist, sum_soll, n_rooms, n_have, no_hole.size()])
		f.store_string("| Raum | Ist | Soll | Anmerkung |\n|---|---:|---:|---|\n")
		for r in rows:
			f.store_string(r + "\n")
		f.close()
	check(counts == want_first.slice(0, counts.size()) and counts.size() == 13, "Soll-Anzahl je Level wie N9: %s" % str(counts))
	check(over_soll == 0, "nie mehr Löcher als Soll")
	check(n_holes > 40, "es gibt Löcher (%d)" % n_holes)
	check(bad_size == 0, "Größe 1,3 bis 1,8 Zellen")
	check(bad_paper == 0, "Loch samt Kohlering (Alpha ab 0,5) hält überall mindestens 0,2 Zellen zum verbrannten Seitenrand (%d Räume)" % n_rooms)
	check(bad_rod == 0, "Brandzone hält überall mindestens 0,25 Zellen Abstand zu jedem Holzstab")
	check(bad_open == 0, "Loch hält überall mindestens 0,5 Zellen Abstand zur nächsten offenen Zelle")
	check(stable, "Lage fest: zweimal berechnet identisch")
	# Benannte Ausnahmen (gemessen mit einem 6-Punkte-Raster, kleinste Größe, drei Formen, vier Drehungen): Papier und Stab
	# passen dort, aber kein Punkt hält 0,5 Zellen Abstand von jeder offenen Zelle (größter erreichbarer Abstand:
	# w02_04_03 0,08 Zellen, w02_12_01 0,24, w02_12_04 0,29). Die Abstände werden nicht gelockert.
	var known := ["w02_04_03", "w02_12_01", "w02_12_04"]
	var unknown: Array = []
	for r in no_hole:
		if not known.has(r):
			unknown.append(r)
	check(unknown.is_empty() and no_hole.size() <= known.size(), "jeder Raum mit Soll >= 1 hat mindestens ein Loch, außer den benannten Ausnahmen (ohne Loch: %s)" % str(no_hole))
	for lid in ["w02_09", "w02_11"]:
		await open_level_plain(lid)
		var first_build: Array = scene.rooms[0].wall_painter.holes.duplicate(true)
		await open_level_plain(lid)
		check(first_build.size() > 0 and first_build == scene.rooms[0].wall_painter.holes, "Lage über zwei Aufbauten gleich (%s, %d Löcher)" % [lid, first_build.size()])
	await open_level_plain("w01_08")
	check(scene.rooms[0].wall_painter.holes.is_empty(), "andere Welt: keine Löcher")
	if headless:
		print("  (ohne Fenster: Pixelproben entfallen)")
		return
	await _holes_window(cs)

## Im Fenster: Kohlering dunkel, Mitte frei, Ruß verändert außerhalb des Papiers und über den Stäben kein Pixel.
func _holes_window(cs: float) -> void:
	var bad_ring := 0
	var bad_mid := 0
	var probed := 0
	var outside_total := 0
	var outside_diff := 0
	var rod_total := 0
	var rod_diff := 0
	var diff_worst := 0.0
	for lid in ["w02_12", "w02_03", "w02_09", "w02_11"]:
		await open_level_wait(lid)
		for room in scene.rooms:
			if room != scene.current_room():
				continue
			var w = room.wall_painter
			scene.player_node.visible = false
			if room.sparks != null:
				room.sparks.visible = false   # zufällige Funken würden zwischen den zwei Bildern abweichen
			await settle_window()
			var shot_a := root.get_texture().get_image()
			var rims: Node2D = w._hole_rims
			rims.visible = false
			await settle_window()
			var shot_b := root.get_texture().get_image()
			rims.visible = true
			var k := float(shot_a.get_width()) / root.get_visible_rect().size.x
			var tf: Transform2D = Transform2D().scaled(Vector2.ONE * k) * room.get_global_transform_with_canvas()
			var inv := tf.affine_inverse()
			var rr: Rect2 = w.rolle_rect()
			var rodp: float = WP.ROLLE_ROD * w.view.x / 1080.0
			for hd: Dictionary in w.holes:
				var sz: float = hd["size"]
				var c: Vector2 = hd["c"]
				var prof: PackedFloat32Array = WP.call("hole_profile", int(hd["shape"]), 0)
				var dk := 0
				for i in 24:
					var idx := int(float(i) / 24.0 * prof.size())
					var a := TAU * float(idx) / float(prof.size()) + float(hd["rot"])
					var rad: float = prof[idx] * sz
					var col := shot_a.get_pixelv(Vector2i(tf * (c + Vector2(cos(a), sin(a)) * (rad + 0.04 * sz))))
					if lum(col) < 0.3:
						dk += 1
				probed += 1
				if dk < 18:
					bad_ring += 1
				var mid: Color = shot_a.get_pixelv(Vector2i(tf * c))
				if mid.g > 0.5 or lum(mid) < 0.15:
					bad_mid += 1
				# Pixelprobe im Feld um das Loch (1,6 Bildbreiten): wo kein Papier ist (Alpha der Rolle < 0,05) oder
				# ein Holzstab liegt, darf der Rand-Knoten nichts ändern: Bild mit und ohne Rand gleich.
				var half := sz * 0.8
				var p0 := tf * (c - Vector2(half, half))
				var p1 := tf * (c + Vector2(half, half))
				for py in range(maxi(int(p0.y), 0), mini(int(p1.y), shot_a.get_height())):
					for px in range(maxi(int(p0.x), 0), mini(int(p1.x), shot_a.get_width())):
						var rp: Vector2 = inv * Vector2(px, py)
						var pa := paper_alpha_near(w, rp)
						var on_rod := rp.y < rr.position.y + rodp or rp.y > rr.end.y - rodp
						if pa >= 0.05 and not on_rod:
							continue
						var ca := shot_a.get_pixel(px, py)
						var cb := shot_b.get_pixel(px, py)
						var d := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b)))
						if on_rod:
							rod_total += 1
							rod_diff += 1 if d > 0.02 else 0
						else:
							outside_total += 1
							if d > 0.02:
								outside_diff += 1
						diff_worst = maxf(diff_worst, d)
	check(probed >= 6 and bad_ring == 0, "im Fenster: bei %d Löchern liegt der Kohlering kräftig dunkel um das Loch" % probed)
	check(bad_mid == 0, "im Fenster: die Mitte jedes Lochs zeigt den Hintergrund, nicht das Papier")
	check(outside_diff == 0 and rod_diff == 0, "im Fenster: außerhalb des Papiers (%d Probepunkte) und über den Holzstäben (%d) ändert der Rand-Knoten kein Pixel (Abweichungen: Papierrand %d, Stab %d, größte %.3f)" % [outside_total, rod_total, outside_diff, rod_diff, diff_worst])
	# Gegenprobe: Ein Loch an den Papierrand gesetzt. Ohne Schnitt liegt Ruß auf dem Hintergrund, mit Schnitt nichts.
	await open_level_wait("w02_12")
	var room2 = scene.current_room()
	var w2 = room2.wall_painter
	scene.player_node.visible = false
	if room2.sparks != null:
		room2.sparks.visible = false
	var rr2: Rect2 = w2.rolle_rect()
	var edge_x: float = (_pl[800] - WP.ROLLE_BURN) * rr2.size.x / 1080.0 - 6.0   # Mitte auf der Papierkante
	var cy := rr2.position.y + rr2.size.y * 0.5
	w2.holes = [{"c": Vector2(edge_x, cy), "size": cs * 1.6, "shape": 0, "rot": 0.0}]
	w2._hole_rims.queue_redraw()
	var rim_mat: ShaderMaterial = w2._hole_rims.material
	var res := {}
	for clip in [0.0, 1.0]:
		rim_mat.set_shader_parameter("clip", clip)
		w2._hole_rims.visible = true
		await settle_window()
		var sa := root.get_texture().get_image()
		w2._hole_rims.visible = false
		await settle_window()
		var sb := root.get_texture().get_image()
		w2._hole_rims.visible = true
		var kk := float(sa.get_width()) / root.get_visible_rect().size.x
		var tf2: Transform2D = Transform2D().scaled(Vector2.ONE * kk) * room2.get_global_transform_with_canvas()
		var inv2 := tf2.affine_inverse()
		var n_out := 0
		var n_diff := 0
		var hc: Vector2 = (w2.holes[0] as Dictionary)["c"]
		var half2 := cs * 1.6 * 0.8
		var q0 := tf2 * (hc - Vector2(half2, half2))
		var q1 := tf2 * (hc + Vector2(half2, half2))
		for py in range(maxi(int(q0.y), 0), mini(int(q1.y), sa.get_height())):
			for px in range(maxi(int(q0.x), 0), mini(int(q1.x), sa.get_width())):
				var rp2: Vector2 = inv2 * Vector2(px, py)
				if paper_alpha_near(w2, rp2) >= 0.05:
					continue
				n_out += 1
				var ca2 := sa.get_pixel(px, py)
				var cb2 := sb.get_pixel(px, py)
				if maxf(absf(ca2.r - cb2.r), maxf(absf(ca2.g - cb2.g), absf(ca2.b - cb2.b))) > 0.02:
					n_diff += 1
		res[clip] = [n_out, n_diff]
	print("  Gegenprobe (Loch auf der Papierkante): Schnitt aus %s, Schnitt an %s (Punkte außerhalb des Papiers, davon verändert)" % [str(res[0.0]), str(res[1.0])])
	check(int(res[0.0][1]) > 20 and int(res[1.0][1]) == 0, "Gegenprobe: ohne Schnitt liegt Ruß auf dem Hintergrund (%d Punkte), mit Schnitt nichts (%d)" % [int(res[0.0][1]), int(res[1.0][1])])

# ---------------------------------------------------------------- Teil 4: Weichpapier

func _teil4() -> void:
	print("== Teil 4: Weichpapier mit Kante in ui_tinte (Welt 4) ==")
	var tinte: Color = N7S.call("ui_tinte", 4)
	check(tinte.to_html(false) == "100e1c", "ui_tinte Welt 4 ist #100e1c (%s)" % tinte.to_html(false))
	var rid := "w04_05_01"
	await open_real(rid)
	var cells := find_all("u")
	check(cells.size() == 2, "zwei Weichpapier-Zellen")
	var soft = room().paper_at(cells[0])
	var m: ShaderMaterial = soft.art.material as ShaderMaterial
	check(m != null and m.shader.resource_path.ends_with("n10_kante.gdshader"), "heil: Material mit n10_kante")
	var kc: Color = m.get_shader_parameter("kante_farbe")
	check(kc.to_html(false) == tinte.to_html(false), "Kantenfarbe = ui_tinte Welt 4 (%s)" % kc.to_html(false))
	check(is_equal_approx(float(m.get_shader_parameter("breite")), 2.0), "Erweiterung um 2 Bildpunkte (%.1f)" % float(m.get_shader_parameter("breite")))
	# Breite wie beim Löschblatt: dunkles Band an der Kante, am Bild gemessen
	var lb: Image = (load(N7S.call("element_pfad", 4, "loeschblatt")) as Texture2D).get_image()
	if lb.is_compressed():
		lb.decompress()
	var dark_w := _dark_band(lb)
	print("  Löschblatt: dunkles Band an der Kante im Mittel %.2f Bildpunkte (192er Bild)" % dark_w)
	check(dark_w >= 1.0 and dark_w <= 3.5, "Löschblatt-Kante %.2f Bildpunkte breit: 2 Bildpunkte Erweiterung passen" % dark_w)
	check(path_of(soft.art) == want(4, "weichpapier") and soft.art.n7_name_jetzt() == "weichpapier", "heil: weichpapier.png unverändert")
	var torn_cell := Vector2i(-1, -1)
	var n: int = await play_until(rid, func(s): return has_used(s, "ug"))
	for c: Vector2i in cells:
		if scene.state.used.has(PS.used_key(c, "ug")):
			torn_cell = c
	check(n > 0 and torn_cell.x >= 0, "Lösung reißt Weichpapier (%s)" % torn_cell)
	var t = room().paper_at(torn_cell)
	await wait(0.8)
	check(t.look() == 2 and t.art.n7_name_jetzt() == "weichpapier_gerissen", "gerissen: weichpapier_gerissen.png")
	check(t.art.material == m, "gerissen: dasselbe Kantenmaterial")
	if not headless:
		await _edge_probe(t, "gerissen")
	await undo_steps(played.size())
	await wait(0.8)
	check(t.look() == 0 and t.art.n7_name_jetzt() == "weichpapier" and t.art.material == m, "nach Rückgängig: heil, Kante bleibt")
	if not headless:
		await _edge_probe(t, "heil")
	# belastet: Inky steht auf dem Papier (look 1)
	var found := false
	var actions: Array = solutions[rid]["actions"]
	for i in actions.size() - 1:
		await act(actions[i])
		for c: Vector2i in cells:
			var p = room().paper_at(c)
			if p.look() == 1:
				found = true
				check(p.art.material == m and p.art.n7_name_jetzt() == "weichpapier", "belastet: gleiches Bild, gleiche Kante (Bild %d)" % p.art.frame)
				if not headless:
					await _edge_probe(p, "belastet")
				break
		if found:
			break
	check(found, "ein belasteter Zustand kam in der Lösung vor")
	# andere Optik: Welt 4 in einem Raum mit Optik 1 hat kein gemaltes Weichpapier und keine Kante
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", "res://levels/rooms/%s.txt" % rid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	var wa = room().paper_at(find_all("u")[0])
	check(wa.art.material == null, "Raum mit Optik von Welt 1: keine Kante (Material %s)" % str(wa.art.material))
	cls.set("theme_override_world", 0)

## Mittlere Breite (Bildpunkte) des dunklen Bandes an der Kante eines Bildes: Von jedem Randpunkt (Alpha >= 0,5 mit
## einem Nachbarn darunter) nach innen, solange das Pixel mehr als 25 dunkler ist als der Median im Innern.
func _dark_band(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var inner: Array = []
	for y in range(8, h - 8, 2):
		for x in range(8, w - 8, 2):
			if img.get_pixel(x, y).a < 0.5:
				continue
			var inside := true
			for dy in range(-8, 9, 4):
				for dx in range(-8, 9, 4):
					if img.get_pixel(x + dx, y + dy).a < 0.5:
						inside = false
			if inside:
				inner.append(lum(img.get_pixel(x, y)) * 255.0)
	inner.sort()
	var med: float = inner[inner.size() / 2]
	var total := 0
	var sumw := 0.0
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if img.get_pixel(x, y).a < 0.5:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if img.get_pixel(x + d.x, y + d.y).a < 0.5:
					var k := 0
					# erste Punkte der Kante (Randglättung) überspringen, dann dunkle Punkte zählen
					var start := 0
					while start < 4 and lum(img.get_pixel(x - d.x * start, y - d.y * start)) * 255.0 > med - 25.0:
						start += 1
					while k < 8 and start + k < 12 and lum(img.get_pixel(x - d.x * (start + k), y - d.y * (start + k))) * 255.0 < med - 25.0:
						k += 1
					if start < 4:
						total += 1
						sumw += float(k)
	return sumw / maxf(total, 1)

## Im Fenster: Weichpapier-Zelle abtasten. Außen an den deckenden Bildpunkten liegt eine Kante in ui_tinte.
func _edge_probe(cell, label: String) -> void:
	scene.player_node.visible = false
	await wait(0.3)
	var img := root.get_texture().get_image()
	var k := float(img.get_width()) / root.get_visible_rect().size.x
	var nm: String = cell.art.n7_name_jetzt()
	var tex: Texture2D = N7S.call("element_tex", 4, nm)
	var src: Image = tex.get_image()
	if src.is_compressed():
		src.decompress()
	var tw := float(src.get_width())
	var rect: Rect2 = cell.art.n7_rect()
	var tf: Transform2D = Transform2D().scaled(Vector2.ONE * k) * cell.art.get_global_transform_with_canvas()
	var tinte: Color = N7S.call("ui_tinte", 4)
	var near := 0
	var ink := 0
	# Leere Bildpunkte (Alpha < 0,02) höchstens 2 Bildpunkte neben dem Papier (Punkt mit Alpha ab 0,3): müssen in Tinte gefärbt sein
	for y in range(2, src.get_height() - 2):
		for x in range(2, src.get_width() - 2):
			if src.get_pixel(x, y).a >= 0.02:
				continue
			var touches := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if x + dx >= 0 and y + dy >= 0 and x + dx < src.get_width() and y + dy < src.get_height() and src.get_pixel(x + dx, y + dy).a >= 0.3:
						touches = true
			if not touches:
				continue
			var sp: Vector2 = tf * (rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * rect.size.x / tw)
			var c := img.get_pixelv(Vector2i(sp))
			near += 1
			if absf(c.r - tinte.r) < 0.2 and absf(c.g - tinte.g) < 0.2 and absf(c.b - tinte.b) < 0.2:
				ink += 1
	print("  %s: %d Randpunkte außen, davon in Tinte %d (%.0f %%)" % [label, near, ink, 100.0 * ink / maxf(near, 1)])
	# Ein Bildpunkt (192er Bild) sind etwa 0,8 Bildschirmpunkte im 1080er Fenster: die Kante ist knapp zwei Bildschirmpunkte breit,
	# die äußersten Punkte mischen sich mit dem Boden; darum gilt 65 %.
	check(near > 20 and float(ink) / near > 0.65, "%s: Kante in ui_tinte um das Papier (%.0f %% der Randpunkte)" % [label, 100.0 * ink / maxf(near, 1)])

# ---------------------------------------------------------------- Teil 5: Menü-Hintergrund

func _teil5() -> void:
	print("== Teil 5: Hintergrund der Menüs ==")
	var UI: GDScript = load("res://scripts/ui/ui_kit.gd")
	check(str(UI.get("MENU_BACKGROUND")) == "res://textures/n7/hintergrund/welt1.webp", "UiKit.MENU_BACKGROUND = gemaltes Papier (%s)" % str(UI.get("MENU_BACKGROUND")))
	var bg: TextureRect = UI.call("menu_background")
	check(bg.texture != null and bg.texture.resource_path == "res://textures/n7/hintergrund/welt1.webp", "menu_background() zeigt welt1.webp")
	bg.free()
	var f := FileAccess.get_file_as_string("res://scripts/ui/notes_panel.gd")
	check(f.contains("UiKit.menu_background()"), "Notizen-Bildschirm setzt UiKit.menu_background()")
	var users := 0
	for dir in ["res://scripts", "res://scenes", "res://themes", "res://data"]:
		users += _count_refs(dir, "hintergrund_menue")
	check(users == 0, "nichts im Spiel lädt hintergrund_menue.jpg mehr (%d Verweise)" % users)
	# Notizen-Bildschirm: Reiter 200 x 78 wie vorher
	var NP: GDScript = load("res://scripts/ui/notes_panel.gd")
	var panel: Control = NP.new()
	root.add_child(panel)
	await process_frame
	await process_frame
	await process_frame
	var tabs: Node = panel.get_node("Tabs")
	var ok_tabs := tabs.get_child_count() == 3
	for b in tabs.get_children():
		if (b as Control).size.x < 199.0 or (b as Control).size.x > 201.0 or (b as Control).size.y < 77.0 or (b as Control).size.y > 79.0:
			ok_tabs = false
	check(ok_tabs, "drei Reiter, je 200 x 78")
	panel.queue_free()
	await process_frame

func _count_refs(dir: String, needle: String) -> int:
	var n := 0
	var d := DirAccess.open(dir)
	if d == null:
		return 0
	for fn in d.get_files():
		if fn.ends_with(".gd") or fn.ends_with(".tscn") or fn.ends_with(".tres") or fn.ends_with(".json"):
			if FileAccess.get_file_as_string(dir + "/" + fn).contains(needle):
				n += 1
	for sub in d.get_directories():
		n += _count_refs(dir + "/" + sub, needle)
	return n
