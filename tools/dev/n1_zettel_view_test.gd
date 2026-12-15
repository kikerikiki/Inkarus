extends SceneTree

## Lauf N1, Strang H, Teil 1B: der Zettel mit der Heftseite in den Räumen von Welt 1.
##   export APPDATA="C:\dev\Inkarus\build\n1\h\appdata"
##   godot --headless --path game --script res://../tools/dev/n1_zettel_view_test.gd
## (auch im Fenster). Mit N1_ZETTEL_TABLE=<datei> wird die Abstandstabelle als Markdown geschrieben.
## Geprüft:
##   A  für JEDEN Raum jedes Levels von Welt 1 (11 normale, Abschluss, Bonus) auf 9:16 (720 x 1280),
##      9:22 (720 x 1760) und 3:4 (960 x 1280), auch mit simuliertem sicheren Bereich: Zettel ganz im
##      Bild, keine Überlappung mit dem Raum, den Knöpfen unten und der Kopfzeile oben; Breite etwa
##      22 % (nicht kleiner als 62 % davon); Tippfläche mindestens 44 px.
##   B  in der echten Szene (w01_08, drei Seitenverhältnisse): der Zettel liegt, wo `layout` ihn
##      hinrechnet, und überlappt die echten Knöpfe, die Kopfzeile und die echten Zellen des Raums
##      nicht; Deckkraft 70 %; ohne Leuchten.
##   C  Antippen: Seite groß offen, kein Zug (Zustand, Undo-Stapel, Raum, Mitschrift unverändert),
##      Seite als gefunden gespeichert, ein Tipp schließt, der schließende Tipp stößt im Raum nichts an.
##   D  Welten 2 bis 5 haben keinen Zettel.

const ASPECTS := [["9:16", Vector2(720, 1280), Vector2i(360, 640)], ["9:22", Vector2(720, 1760), Vector2i(360, 880)],
	["3:4", Vector2(960, 1280), Vector2i(480, 640)]]

var gs: Node
var PS: GDScript
var MP: GDScript
var PV: GDScript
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

func wait(t: float) -> void:
	await create_timer(t).timeout

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap_at(at: Vector2) -> void:
	await touch(at, true)
	await touch(at, false)

## Abstand zweier Rechtecke (0, wenn sie sich berühren oder überlappen).
static func gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var dy := maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return Vector2(dx, dy).length()

func _run() -> void:
	await process_frame
	create_timer(240).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		quit(1))
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	PS = load("res://scripts/puzzle/page_slip.gd")
	MP = load("res://scripts/ui/map_pages.gd")
	PV = load("res://scripts/ui/page_viewer.gd")
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n1-h-zettel.save"
	gs.progress = {}
	gs.notes = {}
	gs.pages = {}
	gs.settings["reduce_motion"] = false
	var ids: Array = Array(LC.path_ids(1))
	ids.append(LC.bonus_of(1))
	check(ids.size() == 13, "Welt 1 hat 13 Level (11 normale, Abschluss, Bonus)")

	print("== A: jeder Raum, drei Seitenverhältnisse ==")
	var rooms_total := 0
	var worst := {"room": INF, "button": INF, "head": INF, "edge": INF}
	var worst_at := {"room": "", "button": "", "head": "", "edge": ""}
	var min_k := 9.0
	var min_k_at := ""
	var nofit := PackedStringArray()
	for sim in [false, true]:
		if sim:
			SafeArea.simulate(59.0, 34.0, 393.0)
		for asp: Array in ASPECTS:
			if sim and asp[0] == "3:4":
				continue   # Aussparung nur an Handys (9:16, 9:22), nicht am Tablet
			var view: Vector2 = asp[1]
			var push := SafeArea.level_push(view)
			var rows_n := 0
			var all_ok := true
			var asp_worst := {"room": INF, "button": INF, "head": INF}
			for id: String in ids:
				var m := LevelManifest.load_from_file(LC.path_for(id))
				for rp in m.room_paths:
					var d := PuzzleLevelData.load_from_file(rp)
					rows_n += 1
					var room: Rect2 = PS.room_rect(d.cols, d.rows, view)
					var lay: Dictionary = PS.layout(id, view, room, push)
					var bbox: Rect2 = lay["bbox"]
					var inside := bbox.position.x >= 0.0 and bbox.position.y >= 0.0 and bbox.end.x <= view.x and bbox.end.y <= view.y
					var ko: Array = PS.keep_out(view, push)
					var g_room := gap(bbox, room)
					var g_btn := gap(bbox, ko[0])
					var g_head := gap(bbox, ko[1])
					var ok: bool = bool(lay["fits"]) and inside and g_room > 0.0 and g_btn > 0.0 and g_head > 0.0 \
						and bbox.size.x >= 44.0 and bbox.size.y >= 44.0 and float(lay["k"]) >= PS.MIN_K - 0.001
					if not ok:
						all_ok = false
						nofit.append("%s %s %s Raum %s: fits %s inside %s gaps %.1f/%.1f/%.1f k %.2f" % [
							"sim" if sim else "", asp[0], id, rp.get_file(), lay["fits"], inside, g_room, g_btn, g_head, lay["k"]])
					if not sim:
						asp_worst["room"] = minf(asp_worst["room"], g_room)
						asp_worst["button"] = minf(asp_worst["button"], g_btn)
						asp_worst["head"] = minf(asp_worst["head"], g_head)
					for key in ["room", "button", "head"]:
						var gv: float = {"room": g_room, "button": g_btn, "head": g_head}[key]
						if gv < worst[key]:
							worst[key] = gv
							worst_at[key] = "%s%s %s %s" % ["sim " if sim else "", asp[0], id, rp.get_file()]
					var edge := minf(minf(bbox.position.x, view.x - bbox.end.x), view.y - bbox.end.y)
					if edge < worst["edge"]:
						worst["edge"] = edge
						worst_at["edge"] = "%s%s %s" % ["sim " if sim else "", asp[0], id]
					if float(lay["k"]) < min_k:
						min_k = float(lay["k"])
						min_k_at = "%s%s %s %s" % ["sim " if sim else "", asp[0], id, rp.get_file()]
					if not sim:
						var bw := (lay["body"] as Vector2).x
						if MP.page_of(id) != MP.TORN_PAGE:
							check_quiet(absf(bw / view.x - PS.FRACTION * float(lay["k"])) < 0.003, "Breite")
			rooms_total += rows_n
			check(all_ok, "%s%s: alle %d Räume: Zettel ganz im Bild, frei von Raum, Knöpfen und Kopfzeile" % [
				"mit Aussparung, " if sim else "", asp[0], rows_n])
			if not sim:
				table_lines.append("| %s | %.0f | %.0f | %.0f |" % [asp[0], asp_worst["room"], asp_worst["button"], asp_worst["head"]])
		if sim:
			SafeArea.stop_simulation()
	for line in nofit:
		print("    ", line)
	check(rooms_total > 100, "%d Räume geprüft (alle Level von Welt 1, mit und ohne Aussparung)" % rooms_total)
	print("  knappster Abstand: Raum %.1f px (%s), Knopf %.1f px (%s), Kopfzeile %.1f px (%s), Bildrand %.1f px (%s)" % [
		worst["room"], worst_at["room"], worst["button"], worst_at["button"], worst["head"], worst_at["head"], worst["edge"], worst_at["edge"]])
	print("  kleinster Zettel: %.0f %% der 22 %% (%s)" % [min_k * 100.0, min_k_at])
	check(min_k >= PS.MIN_K - 0.001, "Zettel bleibt mindestens bei %.0f %% der Sollbreite (%.2f)" % [PS.MIN_K * 100.0, min_k])

	print("== B: echte Szene ==")
	for asp: Array in ASPECTS:
		root.size = asp[2]
		for i in 3:
			await process_frame
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		cls.set("next_level_path", LC.path_for("w01_08"))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		for i in 14:
			await process_frame
		var scene: Node = current_scene
		var hud = scene.hud
		var view := root.get_visible_rect().size
		check(hud.page_slip != null and hud.page_slip.is_inside_tree(), "%s: Zettel ist da" % asp[0])
		var slip = hud.page_slip
		var d: PuzzleLevelData = scene.data
		var lay: Dictionary = PS.layout("w01_08", view, PS.room_rect(d.cols, d.rows, view), SafeArea.level_push(view))
		check(slip.screen_rect().is_equal_approx(lay["bbox"]), "%s: Zettel liegt, wo layout ihn hinrechnet (%s)" % [asp[0], slip.screen_rect()])
		var r: Rect2 = slip.screen_rect()
		var cells := Rect2(scene.cell_screen(Vector2i(0, 0)) - Vector2.ONE * 36.0 * scene.zoom,
			Vector2(d.cols, d.rows) * 72.0 * scene.zoom)
		check(is_equal_approx(PS.room_rect(d.cols, d.rows, view).position.x, cells.position.x) \
			and absf(PS.room_rect(d.cols, d.rows, view).position.y - cells.position.y) < 1.0,
			"%s: Raumrechteck der Rechnung = echte Zellen (%s zu %s)" % [asp[0], PS.room_rect(d.cols, d.rows, view), cells])
		var undo_r: Rect2 = hud.undo_button.get_global_rect()
		var restart_r: Rect2 = hud.restart_button.get_global_rect()
		var head_r: Rect2 = hud.title.get_global_rect()
		check(not r.intersects(cells) and not r.intersects(undo_r) and not r.intersects(restart_r) and not r.intersects(head_r),
			"%s: keine Überlappung mit Raum, Undo, Neustart, Titel (Raum %.0f, Undo %.0f, Neustart %.0f, Titel %.0f px Abstand)" % [
				asp[0], gap(r, cells), gap(r, undo_r), gap(r, restart_r), gap(r, head_r)])
		check(r.position.x >= 0.0 and r.position.y >= 0.0 and r.end.x <= view.x and r.end.y <= view.y,
			"%s: Zettel ganz im Bild (%s in %s)" % [asp[0], r, view])
		check(absf(slip.modulate.a - 0.7) < 0.001 and slip.material == null, "%s: 70 %% Deckkraft, kein Leuchten (kein Material)" % asp[0])
		check(r.size.x >= 44.0 and r.size.y >= 44.0, "%s: Tippfläche %.0f x %.0f px (mindestens 44)" % [asp[0], r.size.x, r.size.y])
		print("  %s: Zettel %s, Seite %s, Körper %.0f x %.0f px (%.0f %% der Breite), Drehung %.1f Grad, %s" % [asp[0], r,
			slip.page + 1, slip.body_px.x, slip.body_px.y, slip.body_px.x / view.x * 100.0, slip.rot_deg, "links" if slip.side == 0 else "rechts"])

	print("== C: Antippen ==")
	root.size = ASPECTS[0][2]
	for i in 3:
		await process_frame
	var cls2: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls2.set("next_level_path", LC.path_for("w01_08"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	for i in 14:
		await process_frame
	var sc: Node = current_scene
	var slip2 = sc.hud.page_slip
	var key_before: String = sc.state.key()
	var undo_before: int = sc._undo.size()
	var moves_before: int = sc._moves.size()
	var room_before: int = sc.room_index
	check(not gs.page_found("w01_08"), "Seite 8 ist noch nicht gefunden")
	await tap_at(slip2.screen_rect().get_center())
	await wait(0.6)
	var viewer = sc.hud.get_node_or_null("PageViewer")
	check(viewer != null, "Zettel angetippt: Seite ist groß offen")
	check(sc.hud.page_open(), "hud.page_open() meldet es (Raum steht still)")
	check(gs.page_found("w01_08"), "erstes Antippen: Seite als gefunden gespeichert")
	if viewer != null:
		var sheet: Control = viewer.get_node("Sheet")
		var view0 := root.get_visible_rect().size
		var body_center := sheet.position + sheet.pivot_offset
		check(body_center.distance_to(view0 * 0.5) < 2.0 and absf(sheet.rotation) < 0.001,
			"große Seite liegt in der Mitte (%s), gerade" % body_center)
		var big := 656.0 * sheet.scale.x
		check(big >= 0.5 * view0.x and big <= view0.x, "große Seite füllt %.0f %% der Breite" % (big / view0.x * 100.0))
	check(sc.state.key() == key_before and sc._undo.size() == undo_before and sc._moves.size() == moves_before
		and sc.room_index == room_before and not sc.level_done, "Antippen ist kein Zug: Zustand, Undo-Stapel, Mitschrift, Raum unverändert")
	# Der schließende Tipp liegt mitten auf dem Raum: Er darf dort nichts anstoßen.
	var player_cell: Vector2i = sc.state.player
	await tap_at(sc.cell_screen(player_cell + Vector2i(1, 0)))
	await wait(0.7)
	check(sc.hud.get_node_or_null("PageViewer") == null, "ein Tipp schließt die Seite")
	check(sc.state.key() == key_before and sc._undo.size() == undo_before and sc._moves.size() == moves_before,
		"der schließende Tipp auf den Raum stößt nichts an (kein Zug)")
	check(not sc.hud.page_open() or PV.recently_closed(), "Sperre endet kurz nach dem Schließen")
	await wait(0.4)
	check(not sc.hud.page_open(), "danach nimmt der Raum wieder Eingaben an")
	# Kontrolle: derselbe Tipp ohne offene Seite IST ein Zug (sonst sagte der Test oben nichts).
	await tap_at(sc.cell_screen(player_cell + Vector2i(1, 0)))
	await wait(0.8)
	if sc.state.key() == key_before:
		await tap_at(sc.cell_screen(player_cell + Vector2i(-1, 0)))
		await wait(0.8)
	check(sc.state.key() != key_before and sc._undo.size() > undo_before,
		"Kontrolle: derselbe Tipp ohne offene Seite bewegt Inky (der Test oben ist aussagekräftig)")
	# Zweites Antippen: nicht noch einmal „neu“.
	check(not gs.mark_page("w01_08"), "mark_page: ein zweites Mal ist nicht mehr neu")
	# Mit „Bewegung reduzieren“: ohne Gleiten, sofort da, sofort weg.
	gs.settings["reduce_motion"] = true
	await tap_at(slip2.screen_rect().get_center())
	await process_frame
	await process_frame
	var v2 = sc.hud.get_node_or_null("PageViewer")
	key_before = sc.state.key()
	undo_before = sc._undo.size()
	check(v2 != null and (v2.get_node("Sheet") as Control).position.is_equal_approx(v2._target_pos()), "Bewegung reduzieren: die Seite steht sofort in der Mitte")
	await tap_at(root.get_visible_rect().size * 0.5)
	await process_frame
	await process_frame
	check(sc.hud.get_node_or_null("PageViewer") == null, "Bewegung reduzieren: sofort wieder zu")
	check(sc.state.key() == key_before and sc._undo.size() == undo_before, "auch mit reduzierter Bewegung kein Zug")
	gs.settings["reduce_motion"] = false
	await wait(0.4)

	print("== C2: Ton (Lauf N2) ==")
	var sb: Node = root.get_node("SoundBank")
	check(sb.path_for("page", 1).ends_with("audio/sfx/page.ogg") and sb.path_for("page", 2).ends_with("audio/sfx/page.ogg"),
		"Slot page spielt page.ogg (nicht mehr fold)")
	var stream: AudioStream = sb.stream_for("page", 1)
	check(stream != null and absf(stream.get_length() - 0.75) < 0.02, "page.ogg ist 0,75 s lang (%.2f s)" % stream.get_length())
	sb.log_enabled = true
	sb.played.clear()
	var vol_before = gs.settings.get("volume", 1.0)
	gs.settings["volume"] = 1.0
	sb.play("page")
	sb.play("throw")
	await process_frame
	var db_page := -99.0
	var db_throw := -99.0
	for pl: Dictionary in sb.played:
		if pl["slot"] == "page":
			db_page = float(pl["db"])
		elif pl["slot"] == "throw":
			db_throw = float(pl["db"])
	check(absf(db_page - -6.0) < 0.01 and db_page < db_throw, "page spielt mit %.1f dB, leiser als throw (%.1f dB)" % [db_page, db_throw])
	sb.log_enabled = false
	gs.settings["volume"] = vol_before

	print("== D: andere Welten ==")
	check(not PS.applies_to("w02_03") and not PS.applies_to("w05_12") and PS.applies_to("w01_13")
		and PS.applies_to("w01_01"), "nur Welt 1 hat Zettel")
	var cls3: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls3.set("next_level_path", LC.path_for("w02_03"))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	for i in 12:
		await process_frame
	check(current_scene.hud.page_slip == null, "Welt 2: kein Zettel im Raum")

	if OS.get_environment("N1_ZETTEL_TABLE") != "":
		var f := FileAccess.open(OS.get_environment("N1_ZETTEL_TABLE"), FileAccess.WRITE)
		f.store_string("| Format | Raum (px) | Knöpfe (px) | Kopfzeile (px) |\n|---|---|---|---|\n" + "\n".join(table_lines) + "\n")
		f.close()
	print("== %d Prüfungen, %d Fehler ==" % [checks, failures])
	quit(1 if failures > 0 else 0)

func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL ", what)
	checks += 1
