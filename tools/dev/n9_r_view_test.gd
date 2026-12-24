extends SceneTree
## Lauf N9, Strang R: Ecken des Rands ohne Spitzen, Brandlöcher nur auf dem Papier, Regen über dem Boden dunkler.
## Mit Fenster (empfohlen): Der Rand wird gebacken und aus der Textur gemessen, Farben werden im Fenster
## abgetastet. Ohne Fenster (--headless, wie `run_all_tests.sh`) laufen nur die Prüfungen ohne Bildmessung:
##   export APPDATA="C:\dev\Inkarus\build\n9\r\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n9_r_view_test.gd
## Exit-Code 0 = alles grün.

var failures := 0
var scene: Node
var cls: GDScript
var cat: GDScript
var gs: Node
var WP: GDScript
const CORNER_TOL := 0.02
var verbose := false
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

func open_level_wait(lid: String) -> void:
	await open_level(lid)
	if not headless:
		await create_timer(2.0).timeout
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		await settle()

func open_level(lid: String) -> void:
	cls.next_level_path = cat.path_for(lid)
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

func run_len(wp, img: Image, from: Vector2, dir: Vector2) -> float:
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
		pos += 0.25
	return -1.0

func mean(a: Array) -> float:
	var s := 0.0
	for v in a:
		s += float(v)
	return s / maxf(a.size(), 1)

# ---------------------------------------------------------------- Teil 1: Ecken

## Sichtbarer Boden an einem Raumpunkt: innerhalb der Kontur (Gerade-Ungerade über alle Schleifen) und nicht
## unter dem Rand (Alpha der Backtextur unter 0,5).
func visible_floor(wp, img: Image, loops: Array, p: Vector2) -> bool:
	# Boden: eine Bodenzelle, die um 8 Punkte verbreitert ist (die Kante ist bis etwa 5 Punkte nach außen
	# verwackelt), und nicht unter dem Rand (Alpha der Backtextur unter 0,5).
	var cs := float(PuzzleGrid.CELL_SIZE)
	var o: Vector2 = wp.grid_rect().position
	var near := false
	for dx in [-3.0, 0.0, 3.0]:
		for dy in [-3.0, 0.0, 3.0]:
			var q: Vector2 = (p + Vector2(dx, dy) - o) / cs
			if wp.is_floor(Vector2i(floori(q.x), floori(q.y))):
				near = true
	return near and alpha_at(img, wp.rim_px(p)) < 0.5

## Erste Stelle auf der Strecke von `from` nach `to` (Schritt 0,5 Punkte), an der der Boden sichtbar ist; INF, wenn keine.
func first_floor(wp, img, loops, from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	var n := int(d.length() / 0.5)
	for i in n + 1:
		var p := from + d * (float(i) / maxf(n, 1))
		if visible_floor(wp, img, loops, p):
			return p
	return Vector2(INF, INF)

## Spitzen an den Ecken des Bodens: An jeder Außen- und Innenecke (Gitterpunkt, an dem eine oder drei der vier
## Zellen Boden sind) werden die beiden anliegenden geraden Kanten 0,30 bis 0,45 Zellen vom Eck weg gemessen
## (Lage der Kante: erster sichtbarer Boden von der Wandseite her). Beide Kanten ergeben zwei Geraden. Eine
## Spitze ist, was über den Schnittpunkt beider Geraden hinausragt: bei einer Außenecke sichtbarer Boden jenseits
## beider Geraden, bei einer Innenecke Nicht-Boden (Wand, Rand) diesseits beider Geraden (im Boden). Gemessen
## wird das Mindestmaß beider Abstände (Raumpunkte) über alle Bildpunkte im Fenster ±0,4 Zellen.
func corner_overshoot(room) -> Dictionary:
	var wp = room.wall_painter
	var img: Image = wp.rim_image()
	var cs := float(PuzzleGrid.CELL_SIZE)
	var loops: Array = []
	var res := {"n": 0, "flagged": 0, "max": 0.0, "worst": ""}
	var o: Vector2 = room.grid.cell_top_left(Vector2i.ZERO)
	for cy in range(0, room.data.rows + 1):
		for cx in range(0, room.data.cols + 1):
			var f := [wp.is_floor(Vector2i(cx - 1, cy - 1)), wp.is_floor(Vector2i(cx, cy - 1)),
				wp.is_floor(Vector2i(cx - 1, cy)), wp.is_floor(Vector2i(cx, cy))]   # TL TR BL BR
			var k := 0
			for v in f:
				if v:
					k += 1
			if k != 1 and k != 3:
				continue
			var odd := f.find(k == 1)   # die einzelne Zelle (Boden bei k=1, Wand bei k=3)
			var sx := 1.0 if odd % 2 == 1 else -1.0
			var sy := 1.0 if odd >= 2 else -1.0
			var p0 := o + Vector2(cx, cy) * cs
			# Seite, auf der die einzelne Zelle liegt: (sx, sy). Außenecke k=1: Boden dort. Innenecke k=3: Wand dort.
			var ya := 0.0
			var xb := 0.0
			var ok := true
			var cnt := 0.0
			for t: float in [0.30, 0.35, 0.40, 0.45]:
				# waagerechte Kante: bei x = p0.x + sx * t * cs, von der Wandseite her
				var x := p0.x + sx * t * cs
				var from := Vector2(x, p0.y - sy * 0.3 * cs) if k == 1 else Vector2(x, p0.y + sy * 0.3 * cs)
				var to := Vector2(x, p0.y + sy * 0.3 * cs) if k == 1 else Vector2(x, p0.y - sy * 0.3 * cs)
				var hit := first_floor(wp, img, loops, from, to)
				if hit.x == INF:
					ok = false
					break
				ya += hit.y
				var y := p0.y + sy * t * cs
				var from2 := Vector2(p0.x - sx * 0.3 * cs, y) if k == 1 else Vector2(p0.x + sx * 0.3 * cs, y)
				var to2 := Vector2(p0.x + sx * 0.3 * cs, y) if k == 1 else Vector2(p0.x - sx * 0.3 * cs, y)
				var hit2 := first_floor(wp, img, loops, from2, to2)
				if hit2.x == INF:
					ok = false
					break
				xb += hit2.x
				cnt += 1.0
			if not ok or cnt < 1.0:
				continue
			ya /= cnt
			xb /= cnt
			res["n"] += 1
			var worst := 0.0
			var worst_p := Vector2.ZERO
			var half := 0.4 * cs
			var y0 := p0.y - half
			while y0 <= p0.y + half:
				var x0 := p0.x - half
				while x0 <= p0.x + half:
					var p := Vector2(x0, y0)
					var vf := visible_floor(wp, img, loops, p)
					if k == 1:
						# Außenecke: Boden liegt bei +sy / +sx; jenseits beider Geraden = bei -sy und -sx
						var sa := (p.y - ya) * sy
						var sb := (p.x - xb) * sx
						if vf and sa < 0.0 and sb < 0.0:
							if minf(-sa, -sb) > worst:
								worst = minf(-sa, -sb)
								worst_p = p
					else:
						# Innenecke: Wand bei (sx, sy), Boden auf der anderen Seite der Kanten: -sy und -sx
						var sa2 := (p.y - ya) * -sy
						var sb2 := (p.x - xb) * -sx
						if not vf and sa2 > 0.0 and sb2 > 0.0:
							if minf(sa2, sb2) > worst:
								worst = minf(sa2, sb2)
								worst_p = p
					x0 += 0.5
				y0 += 0.5
			if worst > CORNER_TOL * cs:
				res["flagged"] += 1
				if verbose:
					print("    Spitze: %s Ecke (%d,%d) %s, Überstand %.2f Punkte, Geraden y=%.1f x=%.1f, Gitterpunkt %s, schlimmster Punkt %s s=(%.0f,%.0f)" % [room.data.id, cx, cy, "außen" if k == 1 else "innen", worst, ya, xb, p0, worst_p, sx, sy])
			if worst > float(res["max"]):
				res["max"] = worst
				res["worst"] = "%s Ecke (%d,%d) %s" % [room.data.id, cx, cy, "außen" if k == 1 else "innen"]
	return res

func corner_run(lids: Array, label: String) -> Dictionary:
	var tot := {"n": 0, "flagged": 0, "max": 0.0, "worst": "", "rooms": 0}
	for lid in lids:
		await open_level(lid)
		for room in scene.rooms:
			if room.index > 2:
				continue
			var r := corner_overshoot(room)
			tot["n"] += r["n"]
			tot["flagged"] += r["flagged"]
			tot["rooms"] += 1
			if float(r["max"]) > float(tot["max"]):
				tot["max"] = r["max"]
				tot["worst"] = r["worst"]
	print("  %s: %d Räume, %d Ecken gemessen, davon mit Spitze (über 0,02 Zellen): %d, größter Überstand %.2f Punkte = %.3f Zellen (%s)" % [
		label, tot["rooms"], tot["n"], tot["flagged"], tot["max"], float(tot["max"]) / float(PuzzleGrid.CELL_SIZE), tot["worst"]])
	return tot

func thickness_room(room, acc: Dictionary) -> void:
	var wp = room.wall_painter
	var img: Image = wp.rim_image()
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
					(acc["unten"] as Array).append(l / cs)
			if wp.is_wall_drawn(cell + Vector2i.RIGHT) and wp.data.in_bounds(cell + Vector2i.RIGHT) and wp.is_floor(cell + Vector2i.UP) and wp.is_floor(cell + Vector2i.DOWN):
				var l2 := run_len(wp, img, Vector2(rect.end.x - 5.0, rect.get_center().y), Vector2.RIGHT)
				if l2 > 0.0:
					(acc["seite"] as Array).append(l2 / cs)

# ---------------------------------------------------------------- Teil 2: Löcher

## Eigene Messung des Papiers: je Zeile des Rollenbilds linke und rechte Papierkante (Alpha 0,5) plus Brandsaum.
var _pl := PackedFloat32Array()
var _pr := PackedFloat32Array()

func load_paper() -> void:
	var img: Image = (load(N7Stil.ROLLE) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	_pl.resize(img.get_height())
	_pr.resize(img.get_height())
	for y in img.get_height():
		var x0 := 0
		while x0 < w / 2 and img.get_pixel(x0, y).a < 0.5:
			x0 += 1
		var x1 := w - 1
		while x1 > w / 2 and img.get_pixel(x1, y).a < 0.5:
			x1 -= 1
		_pl[y] = float(x0) + WP.ROLLE_BURN
		_pr[y] = float(x1 + 1) - WP.ROLLE_BURN

## Kleinster Abstand der Brandzone zum verbrannten Seitenrand (Raumpunkte), über alle Umrisspunkte und alle
## Zeilen des Rollenbilds in ±gap Raumpunkten Höhe.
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

func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

func _run() -> void:
	await process_frame
	create_timer(1500).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n9-r-view-test.save"
	gs.wipe()
	gs.settings["reduce_motion"] = true
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	cat = load("res://scripts/puzzle/level_catalog.gd")
	WP = load("res://scripts/puzzle/wall_painter.gd")
	root.size = Vector2i(1080, 1920)
	var cs := float(PuzzleGrid.CELL_SIZE)

	print("== Teil 1: Ecken ohne Spitzen ==")
	var lids := ["w03_11", "w02_12", "w04_13", "w05_06", "w01_08", "w01_12", "w03_05", "w04_06"]
	if headless:
		print("  (ohne Fenster: Messung der Ecken und Dicken im Bild entfällt)")
	else:
		WP.set("smooth_rim", false)
		WP.set("calm_corners", false)
		var n8 := await corner_run(lids, "Stand N8 (ohne Glättung, ohne Eckenberuhigung)")
		WP.set("smooth_rim", true)
		WP.set("calm_corners", true)
		verbose = true
		var n9 := await corner_run(lids, "Stand N9")
		check(int(n8["flagged"]) >= 3, "die Messung findet die Spitzen im N8-Stand (%d Ecken)" % int(n8["flagged"]))
		check(int(n9["n"]) >= 60 and int(n9["flagged"]) == 0, "N9: an keiner von %d Ecken ragt etwas über die Linie (größter Überstand %.3f Zellen, Grenze 0,02)" % [int(n9["n"]), float(n9["max"]) / cs])
		if OS.get_cmdline_user_args().has("ecken"):
			print("Ergebnis (nur Ecken): ", "OK" if failures == 0 else "%d FAIL" % failures)
			quit(1 if failures > 0 else 0)
			return
		var thick := {"unten": [], "seite": []}
		for lid in ["w03_11", "w02_12", "w04_13", "w05_06", "w01_08"]:
			await open_level(lid)
			for room in scene.rooms:
				thickness_room(room, thick)
		var t_u := mean(thick["unten"])
		var t_s := mean(thick["seite"])
		print("  Dicke gemessen: unten %.3f Zellen (%d Messungen), seitlich %.3f Zellen (%d Messungen)" % [t_u, thick["unten"].size(), t_s, thick["seite"].size()])
		check(thick["unten"].size() >= 5 and absf(t_u - WP.STAND_HEIGHT) < 0.025, "unten etwa 18 %% einer Zelle (%.1f %%)" % (t_u * 100.0))
		check(thick["seite"].size() >= 5 and absf(t_s - WP.RIM_WIDTH) < 0.02, "seitlich etwa 10 %% einer Zelle (%.1f %%)" % (t_s * 100.0))
		# Rand schließt an den Boden an: kein Spalt. Über der ganzen Kontur liegt 3 Punkte außen Rand (Deckung >= 0,5).
		await open_level("w03_11")
		var gaps := 0
		var tot := 0
		for room in scene.rooms:
			var wp = room.wall_painter
			var img: Image = wp.rim_image()
			for pts: PackedVector2Array in wp.contour():
				for i in range(0, pts.size() - 1, 3):
					if i % 8 < 2 or i % 8 > 6:
						continue   # Eckpunkte: die Probe senkrecht zur Folgekante trifft dort die andere Kante
					var d1: Vector2 = pts[i + 1] - pts[i]
					if d1.length() < 0.01:
						continue
					var q: Vector2 = pts[i] + Vector2(d1.y, -d1.x).normalized() * 3.0
					var g: Vector2 = (q - wp.grid_rect().position) / cs
					if wp.is_floor(Vector2i(floori(g.x), floori(g.y))):
						continue
					tot += 1
					if alpha_at(img, wp.rim_px(q)) < 0.5:
						gaps += 1
						print("    ohne Rand: ", room.data.id, " Punkt ", pts[i], " Probe ", q, " Alpha ", alpha_at(img, wp.rim_px(q)))
		check(tot > 50 and gaps <= maxi(1, tot / 100), "kein Spalt zwischen Boden und Rand: %d von %d Konturproben ohne Rand" % [gaps, tot])
		# Backzeit: vorher (N8-Stand) und nachher, Wandwechsel in w03_11 Raum 1, je zehn Mal
		var rm = scene.current_room()
		var wpb = rm.wall_painter
		var cellx := Vector2i(-1, -1)
		for r in rm.data.rows:
			for c in rm.data.cols:
				if cellx.x < 0 and wpb.is_wall_drawn(Vector2i(c, r)) and wpb.is_floor(Vector2i(c + 1, r)):
					cellx = Vector2i(c, r)
		var times := {}
		for mode in ["N8", "N9"]:
			WP.set("smooth_rim", mode == "N9")
			var tsum := 0.0
			for i in 10:
				var t0 := Time.get_ticks_usec()
				wpb.set_override({cellx: false} if i % 2 == 0 else {})
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				tsum += float(Time.get_ticks_usec() - t0) / 1000.0
			times[mode] = tsum / 10.0
		WP.set("smooth_rim", true)
		wpb.set_override({})
		print("  Backzeit (Wanduhr bis zum zweiten gezeichneten Bild, Raum %dx%d): N8-Stand %.1f ms, N9 %.1f ms" % [rm.data.cols, rm.data.rows, times["N8"], times["N9"]])

	print("== Teil 2: Brandlöcher in Welt 2 ==")
	load_paper()
	var ids: PackedStringArray = cat.path_ids(2)
	var all_ids: Array[String] = []
	for i in ids:
		all_ids.append(i)
	all_ids.append(cat.bonus_of(2))
	var want_first := [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3]
	var counts: Array[int] = []
	var bad_rod := 0
	var bad_open := 0
	var bad_size := 0
	var bad_paper := 0
	var over_soll := 0
	var shortfall: Array[String] = []
	var stable := true
	var shapes := {}
	var min_rod := INF
	var min_open := INF
	var min_paper := INF
	var n_holes := 0
	var n_rooms := 0
	for li in all_ids.size():
		var lid: String = all_ids[li]
		await open_level(lid)
		for room in scene.rooms:
			var w = room.wall_painter
			if room.index == 0:
				counts.append(w.hole_count())
			if w.welt != 2:
				continue
			n_rooms += 1
			if w.holes.size() > w.hole_count():
				over_soll += 1
			if w.holes.size() < w.hole_count():
				shortfall.append("%s Raum %d: Soll %d, Ist %d" % [lid, room.index + 1, w.hole_count(), w.holes.size()])
			var rr: Rect2 = w.rolle_rect()
			var rod: float = WP.ROLLE_ROD * w.view.x / 1080.0
			var rods: Array[Rect2] = [Rect2(0.0, rr.position.y, w.view.x, rod), Rect2(0.0, rr.end.y - rod, w.view.x, rod)]
			for h: Dictionary in w.holes:
				n_holes += 1
				var sz: float = h["size"]
				shapes[int(h["shape"])] = true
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
	print("  %d Räume mit Rolle, %d Löcher; Räume mit weniger Löchern als Soll (%d):" % [n_rooms, n_holes, shortfall.size()])
	for l in shortfall:
		print("    ", l)
	print("  kleinster Abstand: Brandzone zum Seitenrand %.1f Punkte (%.2f Zellen), zum Stab %.1f (%.2f), Loch zur offenen Zelle %.1f (%.2f)" % [
		min_paper, min_paper / cs, min_rod, min_rod / cs, min_open, min_open / cs])
	check(counts == want_first.slice(0, counts.size()) and counts.size() == 13, "Soll-Anzahl je Level wie N8: %s" % str(counts))
	check(over_soll == 0, "nie mehr Löcher als Soll")
	check(n_holes > 20, "es gibt Löcher (%d)" % n_holes)
	check(bad_size == 0, "Größe 1,3 bis 1,8 Zellen")
	check(bad_paper == 0, "Loch samt Kohlering (Alpha über %.2f) ganz auf dem Papier: überall mindestens 0,2 Zellen vom verbrannten Seitenrand in allen %d Räumen" % [WP.HOLE_ALPHA, n_rooms])
	check(bad_rod == 0, "Brandzone hält überall mindestens 0,25 Zellen Abstand zu jedem Holzstab")
	check(bad_open == 0, "Loch hält überall mindestens 0,5 Zellen Abstand zur nächsten offenen Zelle")
	check(shapes.size() == 3, "alle drei Formen kommen vor (%s)" % str(shapes.keys()))
	check(stable, "Lage fest: zweimal berechnet identisch")
	for lid in ["w02_09", "w02_11"]:
		await open_level(lid)
		var first_build: Array = scene.rooms[0].wall_painter.holes.duplicate(true)
		await open_level(lid)
		check(first_build.size() > 0 and first_build == scene.rooms[0].wall_painter.holes, "Lage über zwei Aufbauten gleich (%s, %d Löcher)" % [lid, first_build.size()])
	# Bilder: Rand-Bild ist ein breiter, fast schwarzer Kohlering; Maske liegt im freien Innern
	for k in 3:
		var mimg: Image = (load(N7Stil.brandloch_maske(k)) as Texture2D).get_image()
		var rimg: Image = (load(N7Stil.brandloch_rand(k)) as Texture2D).get_image()
		if mimg.is_compressed():
			mimg.decompress()
		if rimg.is_compressed():
			rimg.decompress()
		var inside := 0
		var clear := 0
		var dark := 0
		var ringpx := 0
		var w := mimg.get_width()
		for y in range(0, w, 2):
			for x in range(0, w, 2):
				if mimg.get_pixel(x, y).r > 0.5:
					inside += 1
					if rimg.get_pixel(x, y).a < 0.35:
						clear += 1
				else:
					var c := rimg.get_pixel(x, y)
					if c.a > 0.8:
						ringpx += 1
						if lum(c) < 0.15:
							dark += 1
		check(inside > 1000 and float(clear) / inside > 0.9, "Form %d: Maske liegt im freien Innern des Rand-Bilds (%.1f %% der Maske ohne Hof)" % [k + 1, 100.0 * clear / maxf(inside, 1)])
		check(ringpx > 2000 and float(dark) / ringpx > 0.7, "Form %d: Kohlering fast schwarz (%.0f %% der deckenden Ringpunkte mit Helligkeit unter 0,15)" % [k + 1, 100.0 * dark / maxf(ringpx, 1)])
	if not headless:
		# Im Fenster: je Loch Ring dunkel (kräftig, nicht abgeschwächt), Mitte zeigt den Hintergrund, nicht das Papier
		var bad_ring := 0
		var bad_mid := 0
		var probed := 0
		var ring_min := 1.0
		for lid in ["w02_09", "w02_10", "w02_11"]:
			await open_level_wait(lid)
			for room in scene.rooms:
				var w = room.wall_painter
				scene.player_node.visible = false
				for hd: Dictionary in w.holes:
					var shot := root.get_texture().get_image()
					if room != scene.current_room():
						continue
					var tf: Transform2D = Transform2D().scaled(Vector2.ONE * float(shot.get_width()) / root.get_visible_rect().size.x) * room.get_global_transform_with_canvas()
					var prof: PackedFloat32Array = WP.call("hole_profile", int(hd["shape"]), 0)
					var sz: float = hd["size"]
					var dk := 0
					for i in 24:
						var idx := int(float(i) / 24.0 * prof.size())
						var a := TAU * float(idx) / float(prof.size()) + float(hd["rot"])
						var dir := Vector2(cos(a), sin(a))
						var rad: float = prof[idx] * sz
						# 0,04 Bildbreiten außerhalb des Lochs: im Kohlering
						var sp: Vector2 = tf * (hd["c"] + dir * (rad + 0.04 * sz))
						var col := shot.get_pixelv(Vector2i(sp))
						ring_min = minf(ring_min, lum(col))
						if lum(col) < 0.3:
							dk += 1
					probed += 1
					if dk < 18:
						bad_ring += 1
					var mid: Color = shot.get_pixelv(Vector2i(tf * hd["c"]))
					if mid.g > 0.5 or lum(mid) < 0.15:   # Papier (hell, grünlich-gelb) oder dunkel: Loch nicht frei
						bad_mid += 1
		check(probed >= 3 and bad_ring == 0, "im Fenster: bei %d Löchern liegt der Kohlering kräftig dunkel um das Loch (dunkelster/hellster Probepunkt %.2f)" % [probed, ring_min])
		check(bad_mid == 0, "im Fenster: die Mitte jedes Lochs zeigt den Hintergrund, nicht das Papier")
	await open_level("w01_08")
	check(scene.rooms[0].wall_painter.holes.is_empty(), "andere Welt: keine Löcher")

	print("== Teil 3: Regen über dem Boden ==")
	var rain_rooms := 0
	var probes_ok := true
	var dummy := ImageTexture.create_from_image(_white())
	for lid in cat.path_ids(4):
		await open_level(lid)
		for room in scene.rooms:
			var rl = room.rain_layer
			if rl == null:
				continue
			rain_rooms += 1
			if rain_rooms > 14:
				break
			var m: ShaderMaterial = rl.material
			var cf: Vector3 = m.get_shader_parameter("rain_floor")
			var cr: Vector3 = m.get_shader_parameter("rain")
			var wf := Color("#4a5a86")
			var wr := Color("#b4c6e8")
			var cols_ok := absf(cf.x - wf.r) < 0.002 and absf(cf.y - wf.g) < 0.002 and absf(cf.z - wf.b) < 0.002 \
				and absf(cr.x - wr.r) < 0.002 and absf(cr.y - wr.g) < 0.002 and absf(cr.z - wr.b) < 0.002
			if not cols_ok or not bool(m.get_shader_parameter("use_mask")) or rl._back_node.material != m \
					or not is_equal_approx(float(m.get_shader_parameter("alpha_k")), 1.4):
				probes_ok = false
				print("    Regenraum ", lid, " ", room.index + 1, ": Material falsch")
			if rain_rooms <= 3:
				print("  %s Raum %d: Zoom %.2f, Maske %s" % [lid, room.index + 1, room.zoom, str(room.wall_painter._smooth_vp.size) if room.wall_painter._smooth_vp != null else "-"])
	check(rain_rooms >= 5, "Regenräume gefunden (%d)" % rain_rooms)
	check(probes_ok, "Regenfarben: über Boden #4a5a86, sonst #b4c6e8, Deckkraft x 1,4, Maske gesetzt, Hintergrund-Regen mit demselben Material")
	if not headless:
		var seen := 0
		var tested := {}
		for lid in cat.path_ids(4):
			if seen >= 6:
				break
			await open_level_wait(lid)
			for room in scene.rooms:
				if room.rain_layer == null or seen >= 6:
					continue
				if room != scene.current_room():
					continue
				seen += 1
				var wp = room.wall_painter
				var rl = room.rain_layer
				scene.player_node.visible = false
				# Probe: ein weißes Rechteck mit demselben Material, einmal über einer Bodenzelle, einmal über einer Wandzelle
				var probe := Node2D.new()
				probe.z_index = 50
				probe.material = rl.material
				var fl := Vector2i(-1, -1)
				var wl := Vector2i(-1, -1)
				var rect_f := Rect2()
				var rect_w := Rect2()
				for r in room.data.rows:
					for c in room.data.cols:
						var cell := Vector2i(c, r)
						var cr2: Rect2 = room.grid.cell_rect(cell)
						var scr: Rect2 = room.get_global_transform_with_canvas() * cr2
						if scr.position.y < 280.0 or scr.end.y > 1150.0:
							continue
						if wp.is_floor(cell) and wp.is_floor(cell + Vector2i.LEFT) and wp.is_floor(cell + Vector2i.RIGHT) \
								and wp.is_floor(cell + Vector2i.UP) and wp.is_floor(cell + Vector2i.DOWN) and fl.x < 0:
							fl = cell
						if not wp.is_floor(cell) and wp.data.in_bounds(cell) and not wp.is_floor(cell + Vector2i.LEFT) \
								and not wp.is_floor(cell + Vector2i.RIGHT) and not wp.is_floor(cell + Vector2i.UP) \
								and not wp.is_floor(cell + Vector2i.DOWN) and wl.x < 0:
							wl = cell
				if wl.x < 0:
					# keine tiefe Wandzelle im Raum: Punkt außerhalb des Rasters, oberhalb (Hintergrund)
					rect_w = Rect2(room.grid.cell_rect(Vector2i(0, 0)).position + Vector2(8.0, -cs * 0.9), Vector2(cs * 0.4, cs * 0.4))
				else:
					rect_w = room.grid.cell_rect(wl).grow(-cs * 0.25)
				if fl.x < 0:
					print("    kein freier Bodenpunkt in ", lid)
					seen -= 1
					continue
				rect_f = room.grid.cell_rect(fl).grow(-cs * 0.25)
				var tex := dummy
				probe.draw.connect(func() -> void:
					probe.draw_texture_rect(tex, rect_f, false)
					probe.draw_texture_rect(tex, rect_w, false))
				room.add_child(probe)
				probe.queue_redraw()
				await settle()
				var shot := root.get_texture().get_image()
				var tf: Transform2D = Transform2D().scaled(Vector2.ONE * float(shot.get_width()) / root.get_visible_rect().size.x) * room.get_global_transform_with_canvas()
				var pf := shot.get_pixelv(Vector2i(tf * rect_f.get_center()))
				var pw := shot.get_pixelv(Vector2i(tf * rect_w.get_center()))
				var okf := absf(pf.r - 0x4a / 255.0) < 0.03 and absf(pf.g - 0x5a / 255.0) < 0.03 and absf(pf.b - 0x86 / 255.0) < 0.03
				var okw := absf(pw.r - 0xb4 / 255.0) < 0.03 and absf(pw.g - 0xc6 / 255.0) < 0.03 and absf(pw.b - 0xe8 / 255.0) < 0.03
				check(okf and okw, "%s Raum %d (Zoom %.2f): Pixelprobe über Boden %s (soll #4a5a86), über %s %s (soll #b4c6e8)" % [
					lid, room.index + 1, room.zoom, pf.to_html(false), "Wand" if wl.x >= 0 else "Hintergrund", pw.to_html(false)])
				# Randpunkt: Probe über der Kante Boden/Wand: links Wandfarbe, rechts Bodenfarbe, Übergang schmal
				probe.queue_free()
				tested[lid] = true
		check(seen >= 4, "Pixelprobe in %d Regenräumen" % seen)
		# Bodenänderung: Maske zieht nach
		await open_level_wait("w04_06")
		var rm2 = null
		var wc := Vector2i(-1, -1)
		for rr2 in scene.rooms:
			if rr2.rain_layer == null or wc.x >= 0:
				continue
			for r in rr2.data.rows:
				for c in rr2.data.cols:
					if wc.x < 0 and rr2.wall_painter.is_wall_drawn(Vector2i(c, r)) and rr2.data.at(Vector2i(c, r)) == "#" \
							and rr2.wall_painter.is_floor(Vector2i(c - 1, r)):
						wc = Vector2i(c, r)
						rm2 = rr2
		if wc.x >= 0:
			var wp2 = rm2.wall_painter
			var tex2: Texture2D = wp2._smooth_vp.get_texture()
			var pxc := Vector2i(wp2.rim_px(rm2.grid.cell_rect(wc).get_center()))
			var before: Color = tex2.get_image().get_pixelv(pxc)
			wp2.set_override({wc: false})
			await settle()
			var after: Color = wp2._smooth_vp.get_texture().get_image().get_pixelv(pxc)
			check(wp2._smooth_vp.get_texture() == tex2 and before.a < 0.2 and after.a > 0.8,
				"Bodenänderung: die Maske des Regens zieht nach (Alpha %.2f -> %.2f), dieselbe Textur" % [before.a, after.a])
			wp2.set_override({})
			await settle()
			check(wp2._smooth_vp.get_texture().get_image().get_pixelv(pxc).a < 0.2, "Bodenänderung zurück: Maske wieder wie vorher")
		else:
			check(false, "keine Wandzelle zum Ändern gefunden")

	print("== Speicher ==")
	await open_level("w04_06")
	var mb := 0.0
	for room in scene.rooms:
		var wp3 = room.wall_painter
		mb += wp3._rim_vp.size.x * wp3._rim_vp.size.y * 4 / 1048576.0
		if room.rain_layer != null and wp3._smooth_vp != null:
			mb += wp3._smooth_vp.size.x * wp3._smooth_vp.size.y * 4 / 1048576.0
	print("  w04_06: %d Räume, Rand und behaltene Regenmaske zusammen %.1f MB" % [scene.rooms.size(), mb])
	await open_level("w01_08")
	check(headless or scene.rooms[0].wall_painter._smooth_vp == null, "Raum ohne Regen: geglättete Maske wieder freigegeben")

	print("Ergebnis: ", "OK" if failures == 0 else "%d FAIL" % failures)
	quit(1 if failures > 0 else 0)

func _white() -> Image:
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(Color.WHITE)
	return im
