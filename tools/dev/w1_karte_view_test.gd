extends SceneTree

## Lauf W1, Strang K: Heftseiten der Levelkarte von Welt 1 und neuer Raum-Hintergrund.
## Lauf N1, Strang H: 13 Heftseiten (Level N = Seite N), feste Lage aus MapPagesLage (gerechnet von
## tools/dev/n1_heftseiten_lage.py), gesperrte Level blass.
##   export APPDATA="C:\dev\Inkarus\build\w1\k\appdata"
##   godot --headless --path game --script res://../tools/dev/w1_karte_view_test.gd
## (auch im Fenster, ohne --headless). Mit W1_TABLE=<datei> wird die Randtabelle als
## Markdown dorthin geschrieben.
## Geprüft: für alle Level von Welt 1 (samt Abschluss und Bonus) auf 9:16, 9:22 und 3:4 liegt der
## ganze sichtbare Inhalt in der opaken Fläche seiner Seite, mit mindestens 24 px Rand (bei
## 720 px Breite); Versatz <= 12 %, Drehung <= 8 Grad, Seitenbreite etwa 35 bis 40 %; Level N hat
## Seite N, Lage fest aus der Tabelle; Tabellen gegen die Bilder; Seiten unter allem Gezeichneten;
## gesperrte Level blass; andere Welten ohne Seiten; Raum-Hintergrund ohne Ebenen.

const ASPECTS := [["9:16", Vector2i(360, 640)], ["9:22", Vector2i(360, 880)], ["3:4", Vector2i(480, 640)]]
const BY := Vector4(52, 54, 14, 14)

var MP: GDScript
var WM: GDScript
var LC: GDScript
var failures := 0
var checks := 0
var table_lines: PackedStringArray = []

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	create_timer(180).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	MP = load("res://scripts/ui/map_pages.gd")
	WM = load("res://scripts/ui/world_map.gd")
	LC = load("res://scripts/puzzle/level_catalog.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/w1-karte-view.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}

	print("== Bilder und Tabellen ==")
	_tables_vs_images()
	check(MP.hash32("a") == 0xE40C292C and MP.hash32("") == 2166136261,
		"Kennungs-Hash ist FNV-1a (fest, unabhängig von der Godot-Version)")

	print("== Welt 1: Theme ==")
	var t1 := load("res://themes/world_1.tres") as WorldTheme
	var room_bg := load(N7Stil.hintergrund_pfad(1)) as Texture2D
	check(t1.room_background == null and room_bg != null and room_bg.get_size() == Vector2(1080, 2400),
		"Lauf N7: Raum-Hintergrund ist hintergrund/welt1.webp 1080x2400 (nicht mehr im Thema)")
	check(t1.map_ground != null and t1.map_ground.get_size().x > 0 and t1.map_pages, "Karten-Untergrund und Seiten gesetzt")
	check(t1.layer_middle == null and t1.layer_front == null and t1.boss_layer == "",
		"Ebenen 2, 3 und Boss-Ebene von Welt 1 sind abgeschaltet")
	for w in range(2, 6):
		var tw := load("res://themes/world_%d.tres" % w) as WorldTheme
		check(tw.room_background == null and tw.map_ground == null and not tw.map_pages and tw.background != null
			and tw.layer_middle != null, "Welt %d: Thema unberührt (keine neuen Felder gesetzt)" % w)
	var mem := float(room_bg.get_width() * room_bg.get_height()) * 4.0 \
		+ float(t1.map_ground.get_width() * t1.map_ground.get_height()) * 4.0
	for i in range(MP.COUNT):
		var tp: String = MP.tex_path(i, "karte")
		check(ResourceLoader.exists(tp), "Seite %d ist da (%s)" % [i + 1, tp.get_file()])
		var pt := load(tp) as Texture2D
		mem += float(pt.get_width() * pt.get_height()) * 4.0 * 4.0 / 3.0
	print("  Speicher (RGBA8, Seiten mit Mipmaps): Raum %s, Untergrund %s, Seite %s; zusammen %.1f MB" % [
		room_bg.get_size(), t1.map_ground.get_size(), (load(MP.tex_path(0, "karte")) as Texture2D).get_size(), mem / 1048576.0])

	print("== Wahl und Lage fest an der Kennung ==")
	var path = LC.path_ids(1)
	var bonus = LC.bonus_of(1)
	check(path.size() >= 10 and bonus != "", "Welt 1: %d Level im Pfad, Bonus %s" % [path.size(), bonus])
	check(path.size() == 12 and bonus == "w01_13", "Welt 1: 12 Level im Pfad (11 normale und Abschluss), Bonus w01_13")
	var pages_used := {}
	for id in path:
		pages_used[MP.page_of(id)] = true
	pages_used[MP.page_of(bonus)] = true
	check(pages_used.size() == 13 and MP.page_of("w01_01") == 0 and MP.page_of("w01_08") == 7
		and MP.page_of("w01_12") == 11 and MP.page_of(bonus) == 12, "Level N hat Seite N (13 verschiedene, Abschluss = 12, Bonus = 13)")
	var lage_ok := true
	for id in path + PackedStringArray([bonus]):
		var l: Array = MapPagesLage.LAGE.get(id, [])
		lage_ok = lage_ok and l.size() == 4 and absf(l[0]) <= MP.OFFSET_MAX + 1e-9 and absf(l[1]) <= MP.OFFSET_MAX + 1e-9 \
			and absf(l[2]) <= MP.ROT_MAX + 1e-9 and l[3] >= 0.35 and l[3] <= 0.5
	check(lage_ok, "Feste Lage zu allen 13 Leveln: Versatz <= 12 %, Drehung <= 8 Grad, Breite 35 bis 50 %")
	check(MP.hash32("a") == 0xE40C292C, "Kennungs-Hash bleibt FNV-1a (Ausweichweg)")

	print("== Alle Level, drei Seitenverhältnisse ==")
	var worst := INF
	var worst_where := ""
	var max_fraction := 0.0
	var min_fraction := 1.0
	var max_off := 0.0
	var max_rot := 0.0
	for asp: Array in ASPECTS:
		root.size = asp[1]
		for i in 3:
			await process_frame
		var view := root.get_visible_rect().size
		check(absf(view.x / view.y - float(asp[1].x) / float(asp[1].y)) < 0.01 or view.x >= 720.0,
			"%s: Ansicht %s" % [asp[0], view])
		var canvas = WM.MapCanvas.new()
		canvas.name = "TestCanvas"
		root.add_child(canvas)
		canvas.setup(1, view, BY)
		check(canvas.pages != null, "%s: Seiten gebaut" % asp[0])
		table_lines.append("")
		table_lines.append("### %s (Ansicht %d x %d)" % [asp[0], int(view.x), int(view.y)])
		table_lines.append("")
		table_lines.append("| Level | Seite | größter Versatz (% Seitenbreite) | Drehung (Grad) | Seitenbreite (% Bildschirm) | kleinster Rand (px bei 720) |")
		table_lines.append("|---|---|---|---|---|---|")
		var all_ok := true
		var smallest := INF
		var small_id := ""
		var count := 0
		for plan: Dictionary in canvas.pages.plans:
			count += 1
			var id: String = plan["id"]
			var body_w: float = float(plan["fraction"]) * view.x
			var off_pct := maxf(absf((plan["offset"] as Vector2).x), absf((plan["offset"] as Vector2).y)) / body_w * 100.0
			var off_max_axis := maxf(absf((plan["offset"] as Vector2).x), absf((plan["offset"] as Vector2).y)) / body_w
			# Gegenprobe der Rechnung: Rand neu und unabhängig vom Plan aus den Punkten
			var m = MP.margin_of(canvas.content_points(id), int(plan["page"]), plan["offset"],
				float(plan["rot"]), float(plan["fraction"]), view.x)
			table_lines.append("| %s | %d | %.1f | %.1f | %.1f | %.1f |" % [id, int(plan["page"]) + 1,
				off_pct, float(plan["rot"]), float(plan["fraction"]) * 100.0, m])
			var ok: bool = bool(plan["ok"]) and m >= MP.MARGIN - 0.001 \
				and off_max_axis <= MP.OFFSET_MAX + 0.0001 and absf(float(plan["rot"])) <= MP.ROT_MAX + 0.0001
			if not ok:
				all_ok = false
				print("    %s %s: Rand %.1f, Versatz %.3f, Drehung %.1f, Anteil %.2f" % [asp[0], id, m,
					off_max_axis, float(plan["rot"]), float(plan["fraction"])])
			if m < smallest:
				smallest = m
				small_id = id
			max_fraction = maxf(max_fraction, float(plan["fraction"]))
			min_fraction = minf(min_fraction, float(plan["fraction"]))
			max_off = maxf(max_off, off_max_axis)
			max_rot = maxf(max_rot, absf(float(plan["rot"])))
		check(count == path.size() + 1, "%s: eine Seite je Level samt Bonus (%d)" % [asp[0], count])
		var fixed_all := true
		var pale_ok := true
		for plan: Dictionary in canvas.pages.plans:
			fixed_all = fixed_all and bool(plan.get("fixed", false))
			var want: bool = LC.is_unlocked(str(plan["id"]))
			pale_ok = pale_ok and bool(plan["unlocked"]) == want
		check(fixed_all, "%s: jede Seite liegt in ihrer festen, vorgerechneten Lage (kein Ausweichen)" % asp[0])
		# Lauf N2: die "3." oben links auf Seite 13 bleibt frei (kein Klecks, keine Zahl, kein Stern, kein Inky)
		var p13: Dictionary = canvas.pages.plan_of(bonus)
		var s13: float = MP.scale_for(12, float(p13["fraction"]), view.x)
		var b13: Rect2 = MP.BODY[12]
		var rot13 := deg_to_rad(float(p13["rot"]))
		var hits := 0
		var nearest := INF
		var pad := 6.0
		var n13: Rect2 = MP.NUMBER_13
		var nr: Rect2 = n13.grow(pad)
		for oid: String in path + PackedStringArray([bonus]):
			var quads: PackedVector2Array = canvas.content_points(oid)
			var oc: Vector2 = canvas.points[oid]
			for q in range(0, quads.size(), 4):
				var poly := PackedVector2Array([quads[q] + oc, quads[q + 1] + oc, quads[q + 2] + oc, quads[q + 3] + oc])
				var gy := nr.position.y
				while gy <= nr.end.y:
					var gx := nr.position.x
					while gx <= nr.end.x:
						var pt: Vector2 = (p13["center"] as Vector2) + (Vector2(gx, gy) - (b13.position + b13.size * 0.5)).rotated(rot13) * s13
						if Geometry2D.is_point_in_polygon(pt, poly):
							hits += 1
							if hits == 1:
								print("    Treffer: ", oid, " Viereck ", poly, " Punkt ", pt)
						gx += 3.0
					gy += 3.0
				# kleinster Abstand der Ecken zur Mitte der "3." (Bildschirmpixel)
				var c3: Vector2 = (p13["center"] as Vector2) + (n13.get_center() - (b13.position + b13.size * 0.5)).rotated(rot13) * s13
				for v in poly:
					nearest = minf(nearest, v.distance_to(c3))
		check(hits == 0, "%s: Seite 13: die \"3.\" bleibt frei (Treffer %d; Mitte der \"3.\" zu nächstem Inhaltspunkt %.0f px)" % [asp[0], hits, nearest])
		check(pale_ok, "%s: Seite blass genau bei gesperrten Leveln (Deckkraft %.2f)" % [asp[0], MP.LOCKED_ALPHA])
		check(all_ok, "%s: jeder Klecks liegt mit mindestens 24 px Rand auf seiner Seite (kleinster Rand %.1f px bei %s)"
			% [asp[0], smallest, small_id])
		table_lines.append("")
		table_lines.append("Kleinster Rand: %.1f px (%s)." % [smallest, small_id])
		if smallest < worst:
			worst = smallest
			worst_where = "%s %s" % [asp[0], small_id]
		# Reihenfolge: höheres Level später gezeichnet (oben)
		var nums: Array[int] = []
		for plan: Dictionary in canvas.pages.plans:
			if plan["id"] != bonus:
				nums.append(LC.number_of(str(plan["id"])))
		var sorted_nums := nums.duplicate()
		sorted_nums.sort()
		check(nums == sorted_nums, "%s: höheres Level liegt über dem niedrigeren (Zeichenreihenfolge)" % asp[0])
		# Seiten unter allem Gezeichneten: hinter dem Eltern-Knoten, über dem Untergrund
		check(canvas.pages.show_behind_parent and canvas.ground.show_behind_parent
			and canvas.pages.get_index() > canvas.ground.get_index() and canvas.pages.z_index == 0,
			"%s: Seiten über dem Untergrund, hinter Spur, Klecksen, Zahlen, Sternen (und Inky)" % asp[0])
		# Der Klecks eines Levels liegt nie unter einer fremden Seite: alle Seiten sind in
		# einem Knoten hinter dem Zeichnen der Klecks, also kann keine Seite einen Klecks decken.
		check(canvas.pages.get_parent() == canvas, "%s: Seiten und Kleckse haben denselben Eltern-Knoten" % asp[0])
		canvas.queue_free()
		await process_frame
	check(worst >= MP.MARGIN - 0.001, "Kleinster Rand über alles: %.1f px (%s)" % [worst, worst_where])
	check(min_fraction >= 0.35 and max_fraction <= 0.50 + 0.0001,
		"Seitenbreite %.0f bis %.0f %% der Bildschirmbreite (Auftrag: etwa 35 bis 40 %%, schmale Seite 13 bis 50 %%)" % [min_fraction * 100.0, max_fraction * 100.0])
	check(max_off <= 0.12 + 0.0001 and max_rot <= 8.0 + 0.0001, "Versatz höchstens %.1f %%, Drehung höchstens %.1f Grad" % [max_off * 100.0, max_rot])

	print("== Andere Welten: keine Seiten, kein neuer Untergrund ==")
	root.size = Vector2i(360, 640)
	await process_frame
	await process_frame
	for w in range(2, 6):
		if LC.ids_for_world(w).is_empty():
			continue
		var c2 = WM.MapCanvas.new()
		root.add_child(c2)
		c2.setup(w, root.get_visible_rect().size, BY)
		check(c2.pages == null, "Welt %d: keine Seiten" % w)
		c2.queue_free()
		await process_frame

	print("== Raum-Hintergrund ==")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for asp: Array in ASPECTS:
		root.size = asp[1]
		await process_frame
		cls.set("next_level_path", LC.path_for("w01_06"))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		for i in 12:
			await process_frame
		var scene: Node = current_scene
		var bd = scene.backdrop
		var view := root.get_visible_rect().size
		check(bd != null and bd.back != null and bd.middle == null and bd.front == null and bd.boss == null,
			"%s: nur eine Ebene (hinten), keine Mitte, keine Front, kein Boss" % asp[0])
		var tex: Texture2D = bd.back.tex
		check(tex.resource_path.ends_with("hintergrund/welt1.webp"), "%s: das neue Bild (N7)" % asp[0])
		var k = bd.back._k()
		var size = tex.get_size() * k
		check(size.x >= view.x - 0.01 and size.y >= view.y - 0.01, "%s: deckt den Schirm (%.0f x %.0f für %.0f x %.0f)" % [asp[0], size.x, size.y, view.x, view.y])
		check(is_equal_approx(size.x / size.y, tex.get_size().x / tex.get_size().y) and is_equal_approx(k, maxf(view.x / tex.get_size().x, view.y / tex.get_size().y)),
			"%s: cover, ein gemeinsamer Maßstab (nie verzerrt)" % asp[0])
		check(bd.back.factor == 0.0, "%s: keine Parallaxe" % asp[0])
		bd.back.place(Vector2(500, 500))
		check(bd.back.position == Vector2.ZERO, "%s: Ebene bleibt mittig stehen, auch wenn Inky weit von der Mitte ist" % asp[0])
		check(is_equal_approx(bd.back.position.x, 0.0), "%s: mittig" % asp[0])

	if OS.get_environment("W1_TABLE") != "":
		var f := FileAccess.open(OS.get_environment("W1_TABLE"), FileAccess.WRITE)
		f.store_string("# Welt 1: Rand je Klecks auf seiner Heftseite\n\nGerechnet von `tools/dev/w1_karte_view_test.gd`: sichtbarer Inhalt\n"
			+ "(Klecks in allen drei Zuständen mit voller Drehung, Zahl, drei Sterne, Inky mit Papierrand) gegen die opake Fläche\n"
			+ "der Seite nach Versatz und Drehung. Anforderung: mindestens 24 px bei 720 px Breite.\n"
			+ "\n".join(table_lines) + "\n")
		f.close()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

## Die Tabellen in MapPages und WorldMap gegen die echten Bilder.
func _tables_vs_images() -> void:
	var bad := 0
	for i in MP.COUNT:
		var img := Image.load_from_file(ProjectSettings.globalize_path(MP.tex_path(i, "voll")))
		if img == null:
			bad += 1
			continue
		img.convert(Image.FORMAT_RGBA8)
		var body: Rect2 = MP.BODY[i]
		var full := true
		var step := 2
		var y := int(body.position.y)
		while y < int(body.end.y) and full:
			var x := int(body.position.x)
			while x < int(body.end.x):
				if img.get_pixel(x, y).a8 < 250:
					full = false
					break
				x += step
			y += step
		# eine Reihe weiter in jede Richtung ist nicht mehr durchgehend deckend
		var grown_all_opaque := true
		if i == MP.TORN_PAGE:
			# Seite 13: rechts ist der Riss, an der engsten Stelle (271 Bildpunkte) endet die Fläche
			grown_all_opaque = true
			for yy in range(int(body.position.y), int(body.end.y)):
				if img.get_pixel(int(body.end.x), yy).a8 < 250:
					grown_all_opaque = false
					break
		else:
			for x in range(int(body.position.x), int(body.end.x)):
				if img.get_pixel(x, int(body.position.y) - 1).a8 < 250 or img.get_pixel(x, int(body.end.y)).a8 < 250:
					grown_all_opaque = false
		if not full:
			bad += 1
		check(full and img.get_size() == Vector2i(MP.SIZES[i]), "Seite %d: opake Fläche %s ist ganz deckend (Alpha >= 250), Bild %s" % [i + 1, body, img.get_size()])
		check(not grown_all_opaque, "Seite %d: die Fläche ist am Rand ausgereizt" % [i + 1])
		var small := load(MP.tex_path(i, "klein")) as Texture2D
		var full_size: Vector2 = MP.SIZES[i]
		check(small != null and absf(small.get_width() / full_size.x - 0.7) < 0.01 and absf(small.get_height() / full_size.y - 0.7) < 0.01,
			"Seite %d: kleine Fassung ist 0,7 der großen" % [i + 1])
	for key: String in WM.NODE_BBOX:
		var img := Image.load_from_file(ProjectSettings.globalize_path(WM.MAP_TEX + key + ".png"))
		img.convert(Image.FORMAT_RGBA8)
		var r := Rect2i()
		var first := true
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a8 > 16:
					if first:
						r = Rect2i(x, y, 1, 1)
						first = false
					else:
						r = r.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
		if Rect2(r) != WM.NODE_BBOX[key]:
			bad += 1
			print("    ", key, ": Tabelle ", WM.NODE_BBOX[key], " Bild ", r)
	check(bad == 0, "Tabellen BODY und NODE_BBOX stimmen mit den Bildern überein (%d Abweichungen)" % bad)
