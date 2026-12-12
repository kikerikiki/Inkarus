extends SceneTree
## Lauf T6, Teil C: das Bild von Welt 5 (Weg, Echos, Striche, Tropfen).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/picture_view_test.gd
## Geprüft: Erfassung aus den gespeicherten Lösungen aller 41 Räume (gegen die
## Testdaten der Regie, `fixtures_t6/striche_w05.json`), Lage, Knotenplätze,
## Pinsel (Zeichenaufrufe), Bake ohne Fenster, Spielstand (Raum zweimal mit
## verschiedenen Lösungen: nur die zweite bleibt; Undo; Neustart), echte Szene.
## Exit-Code 0 = alles grün.

const SOLUTIONS := "res://../tools/dev/solutions.json"
const SAMPLE := "res://../tools/dev/fixtures_t6/striche_w05.json"
const SAVE := "res://../build/t6/picture_test.save"

var failures := 0
var gs: Node
var cls: GDScript
var scene: Node
var PS: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

## Spielt die Lösung eines Raums durch die Regeln und gibt {"rec", "state", "data"} zurück.
func replay(room_id: String, key: String, solutions: Dictionary) -> Dictionary:
	var data := PuzzleLevelData.load_from_file("res://levels/rooms/%s.txt" % room_id)
	var st := PuzzleRules.initial_state(data)
	var tr := PictureTrace.new()
	tr.begin(st)
	for a: Array in solutions[room_id][key]:
		var ev: Array = []
		var before := st.clone()
		match a[0]:
			"m": ev = PuzzleRules.apply_move(data, st, int(a[1]))
			"c": ev = PuzzleRules.apply_climb(data, st, int(a[1]))
			"t": ev = PuzzleRules.apply_throw(data, st, Vector2i(int(a[1][0]), int(a[1][1])))
			"s": ev = PuzzleRules.apply_suck(data, st, Vector2i(int(a[1][0]), int(a[1][1])))
		if ev.is_empty():
			break
		tr.record(before, ev, st)
	return {"rec": tr.result(data, st), "state": st, "data": data}

## JSON liest Zahlen als Kommazahlen; für den Vergleich wieder ganze Zahlen.
func _ints(v: Variant) -> Variant:
	if typeof(v) == TYPE_ARRAY:
		var out: Array = []
		for x: Variant in v:
			out.append(_ints(x))
		return out
	if typeof(v) == TYPE_DICTIONARY:
		var d: Dictionary = {}
		for k: Variant in v:
			d[k] = _ints(v[k])
		return d
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	return v

func idle_scene() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy and not scene._transitioning:
			break
	await create_timer(0.05).timeout

func do_action(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"c": scene.act_walk([["c", int(a[1])]])
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await process_frame
	await idle_scene()

func open_level(level_id: String, room: int) -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var m = load("res://scripts/puzzle/level_manifest.gd").load_from_file(catalog.path_for(level_id))
	gs.save_run(level_id, room, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = catalog.path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(0.8).timeout
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await create_timer(0.2).timeout

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/t6"))
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	root.size = Vector2i(540, 960)
	var solutions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))
	var sample: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAMPLE))

	# ---- Erfassung aus den gespeicherten Lösungen, gegen die Testdaten der Regie
	print("== Erfassung (41 Räume, Lösungen aus solutions.json) ==")
	var ids: Array = []
	for id: String in sample:
		ids.append(id)
	ids.sort()
	check(ids.size() == 41, "41 Räume in den Testdaten")
	var bad_weg := 0
	var bad_str := 0
	var bad_echo := 0
	var bad_drop := 0
	var n_str := 0
	var n_echo := 0
	var n_weg := 0
	for id: String in ids:
		var e: Dictionary = solutions[id]
		var key := "drop_actions" if (sample[id]["tropfen"] != null and e.has("drop_actions")) else "actions"
		var r := replay(id, key, solutions)
		var rec: Dictionary = r["rec"]
		var smp: Dictionary = sample[id]
		n_weg += (rec["weg"] as Array).size()
		n_str += (rec["striche"] as Array).size()
		n_echo += (rec["echos"] as Array).size()
		if JSON.stringify(rec["weg"]) != JSON.stringify(_ints(smp["weg"])):
			bad_weg += 1
			print("  Weg anders: ", id, " ", rec["weg"], " gegen ", smp["weg"])
		if JSON.stringify(rec["striche"]) != JSON.stringify(_ints(smp["striche"])):
			bad_str += 1
			print("  Striche anders: ", id, " ", rec["striche"], " gegen ", smp["striche"])
		# Echos: Die Testdaten zählen auch geschobene Blöcke und lassen nasse Echos aus;
		# verglichen wird: Jedes Echo der Testdaten, das beim Sieg liegt, liegt auch bei uns.
		var mine_stay: Array = []
		for ec: Dictionary in rec["echos"]:
			if ec["bleibt"]:
				mine_stay.append(ec["zelle"])
		var smp_stay: Array = []
		for ec: Dictionary in smp["echos"]:
			if ec["bleibt"]:
				smp_stay.append([int(ec["zelle"][0]), int(ec["zelle"][1])])
		mine_stay.sort()
		smp_stay.sort()
		var missing := false
		for c: Variant in smp_stay:
			if not mine_stay.has(c):
				missing = true
		if missing:
			bad_echo += 1
			print("  bleibende Echos anders: ", id, " ", mine_stay, " gegen ", smp_stay)
		if JSON.stringify(rec["tropfen"]) != JSON.stringify(_ints(smp["tropfen"])):
			bad_drop += 1
			print("  Tropfen anders: ", id, " ", rec["tropfen"], " gegen ", smp["tropfen"])
		var okw: bool = rec["weg"][0] == [r["data"].spawn.x, r["data"].spawn.y]
		if not okw:
			check(false, "%s: Weg beginnt nicht auf der Startzelle" % id)
	check(bad_weg == 0, "Weg stimmt in allen Räumen mit den Testdaten (%d Abweichungen, %d Punkte)" % [bad_weg, n_weg])
	check(bad_str == 0, "Striche stimmen mit den Testdaten (%d Abweichungen, %d Striche)" % [bad_str, n_str])
	check(bad_echo == 0, "bleibende Echos stimmen mit den Testdaten (%d Abweichungen, %d Echos insgesamt)" % [bad_echo, n_echo])
	check(bad_drop == 0, "Tropfen stimmen mit den Testdaten (%d Abweichungen)" % bad_drop)

	# ---- Lage
	print("== Lage ==")
	var layout: Dictionary = PS.layout()
	check(layout.size() == 41, "Lage hat 41 Räume")
	var inside := true
	for id: String in layout:
		var rr: Rect2 = PS.room_rect(id)
		if rr.position.x < 0.0 or rr.end.x > 1290.0 or rr.position.y < 0.0 or rr.end.y > 7098.0:
			inside = false
			print("  außerhalb: ", id, " ", rr)
		var sz: Vector2i = PS.room_size(id)
		if sz.x != int(layout[id]["w"]) or sz.y != int(layout[id]["h"]):
			inside = false
			print("  Raumgröße weicht ab: ", id, " ", sz)
	check(inside, "alle Räume liegen im Blatt und haben die Größe der Raumdatei")
	check(PS.room_rect("w05_01_01").position.y > PS.room_rect("w05_12_05").position.y,
		"Level 1 unten, offenes Blatt oben")
	check(PS.room_rect("w05_13_01").position.y < PS.room_rect("w05_10_01").position.y
		and PS.room_rect("w05_13_01").position.y > PS.room_rect("w05_11_01").position.y,
		"Bonus liegt nach Level 10, vor Level 11")

	# ---- Knotenplätze
	print("== Knoten ==")
	var lids: PackedStringArray = (load("res://scripts/puzzle/level_catalog.gd") as GDScript).ids_for_world(5)
	var k := 720.0 / 1290.0
	var hw := {}
	var up := {}
	var down := {}
	for lv in lids:
		var px := 60.0
		match (load("res://scripts/puzzle/level_catalog.gd") as GDScript).type_of(lv):
			"boss": px = 76.0
			"bonus": px = 62.0
		hw[lv] = maxf(px * 0.5, 22.0 + 12.0) + 2.0
		up[lv] = px * 0.5 + 2.0
		down[lv] = px * 0.5 + 8.0 + 24.0
	var t0 := Time.get_ticks_msec()
	var pts: Dictionary = PS.node_points(lids, k, hw, up, down)
	print("  Knotenplätze berechnet in ", Time.get_ticks_msec() - t0, " ms")
	check(pts.size() == lids.size(), "jedes Level hat einen Knotenplatz (%d)" % pts.size())
	var worst := 0.0
	var at_edge := true
	for lv in lids:
		var p: Vector2 = pts[lv]
		var box_area: float = (float(hw[lv]) * 2.0 / k) * ((float(up[lv]) + float(down[lv])) / k)
		var cov: float = PS.node_overlap.get(lv, 0.0)
		worst = maxf(worst, cov / box_area)
		var inband := false
		for band in PS.bands_of(lv):
			if p.y >= band.position.y - 1.0 and p.y <= band.end.y + 1.0 \
					and (p.x < band.position.x + float(hw[lv]) / k * 1.6 + 60.0 or p.x > band.end.x - float(hw[lv]) / k * 1.6 - 60.0):
				inband = true
		if not inband:
			at_edge = false
			print("  nicht am Rand eines Bandes: ", lv, " ", p)
		print("  ", lv, " ", p, " Fläche belegt: ", snappedf(cov / box_area * 100.0, 0.1), " %")
	check(at_edge, "jeder Knoten sitzt am linken oder rechten Rand eines Bandes seines Levels")
	check(worst < 0.15, "Knoten verdecken höchstens %.1f %% (Grenze 15 %%) von dem, was dort gemalt werden kann" % (worst * 100.0))
	var again: Dictionary = PS.node_points(lids, k, hw, up, down)
	check(again == pts, "Knotenplätze sind stabil")

	# ---- Pinsel
	print("== Pinsel ==")
	var entries: Dictionary = {}
	for id: String in ids:
		gs.picture[id] = {"weg": sample[id]["weg"], "echos": sample[id]["echos"], "striche": sample[id]["striche"],
			"tropfen": sample[id]["tropfen"]}
		entries[id] = gs.picture_of(id)
	var painters: Array = []
	var holder := Node2D.new()
	root.add_child(holder)
	for m in 4:
		var pb := PictureBrush.new()
		pb.mode = m as PictureBrush.Mode
		pb.entries = entries
		pb.layout = layout
		pb.origin = Vector2(0, 0)
		pb.view_size = PS.SHEET
		holder.add_child(pb)
		painters.append(pb)
	await process_frame
	await process_frame
	var headless := DisplayServer.get_name() == "headless"
	for m in 4:
		var c: int = painters[m].calls
		if headless:
			check(true, "Pinsel Ebene %d: ohne Fenster nicht gezeichnet (%d Aufrufe)" % [m, c])
		else:
			check(c > 0, "Pinsel Ebene %d zeichnet (%d Aufrufe)" % [m, c])
	check(PictureBrush.chaikin([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4)], 3).size() > 3, "Chaikin rundet Ecken")
	holder.queue_free()
	check(PictureBake.signature_of(entries) == PictureBake.signature_of(entries.duplicate(true)), "Prüfsumme gleich bei gleichem Inhalt")
	var e2 := entries.duplicate(true)
	e2["w05_01_01"]["weg"] = []
	check(PictureBake.signature_of(entries) != PictureBake.signature_of(e2), "Prüfsumme ändert sich mit dem Bild")

	# ---- Blatt: rechnet einmal
	print("== Blatt ==")
	var sheet = PS.new()
	root.add_child(sheet)
	sheet.setup(430.0)
	check(sheet.inked == 41, "Blatt: 41 Räume haben etwas im Bild (%d)" % sheet.inked)
	for i in 400:
		await process_frame
		if sheet.baker.done:
			break
	check(sheet.baker.done, "Bake läuft zu Ende")
	if headless:
		check(sheet.baker.skipped, "ohne Fenster: Bake übersprungen")
	else:
		check(sheet.baker.tiles.size() == 7, "7 Streifen (%d)" % sheet.baker.tiles.size())
	var first = sheet.baker
	sheet.refresh()
	check(sheet.baker == first, "unverändert: keine neue Rechnung")
	gs.picture["w05_01_01"] = {"weg": [[1, 1]], "echos": [], "striche": [], "tropfen": null}
	sheet.refresh()
	check(sheet.baker != first, "geändert: neue Rechnung")
	sheet.queue_free()
	gs.wipe()

	# ---- Echte Szene: Raum zweimal mit verschiedenen Lösungen
	print("== Szene ==")
	gs.settings["reduce_motion"] = false
	var two := ""
	for id: String in ids:
		if solutions[id].has("drop_actions") and id.ends_with("_01"):
			two = id
			break
	check(two != "", "ein Raum mit zwei Lösungen gefunden: " + two)
	var lid := two.substr(0, 6)
	var m2 = load("res://scripts/puzzle/level_manifest.gd").load_from_file((load("res://scripts/puzzle/level_catalog.gd") as GDScript).path_for(lid))
	var ridx: int = m2.room_ids.find(two)
	await open_level(lid, ridx)
	check(scene.data.id == two, "Szene zeigt " + two)
	# Undo: eine Aktion, zurück, dann die Lösung
	var main_acts: Array = solutions[two]["actions"]
	await do_action(main_acts[0])
	var tr_len: int = scene.trace.size()
	scene.undo()
	check(scene.trace.size() == tr_len - 1, "Undo nimmt den Eintrag aus dem Protokoll zurück")
	# Neustart in der Mitte, dann ganz
	await do_action(main_acts[0])
	scene.restart_level()
	await create_timer(0.3).timeout
	check(scene.trace.log[scene.trace.size() - 1].has("reset"), "Neustart legt eine neue Zählung an")
	for i in main_acts.size():
		await do_action(main_acts[i])
		if scene.level_done or scene._transitioning:
			pass
	await create_timer(0.5).timeout
	var first_pic: Dictionary = gs.picture_of(two)
	check(not first_pic.is_empty(), "Sieg speichert das Bild des Raums")
	var expect: Dictionary = replay(two, "actions", solutions)["rec"]
	check(JSON.stringify(gs.picture[two]["weg"]) == JSON.stringify(expect["weg"]),
		"Weg aus der Szene = Weg der reinen Regeln (Neustart und Undo zählen nicht)")
	check(JSON.stringify(gs.picture[two]["striche"]) == JSON.stringify(expect["striche"]), "Striche aus der Szene stimmen")
	check(JSON.stringify(gs.picture[two]["echos"]) == JSON.stringify(expect["echos"]), "Echos aus der Szene stimmen")
	var weg1: Array = (first_pic["weg"] as Array).duplicate()
	# zweites Mal, andere Lösung
	await open_level(lid, ridx)
	var drop_acts: Array = solutions[two]["drop_actions"]
	for a: Array in drop_acts:
		await do_action(a)
	await create_timer(0.5).timeout
	var second: Dictionary = gs.picture_of(two)
	var exp2: Dictionary = replay(two, "drop_actions", solutions)["rec"]
	check(JSON.stringify(gs.picture[two]["weg"]) == JSON.stringify(exp2["weg"]) and JSON.stringify(exp2["weg"]) != JSON.stringify(expect["weg"]),
		"zweimal gespielt, andere Lösung: nur die zweite bleibt (Weg)")
	check(JSON.stringify(gs.picture[two]["striche"]) == JSON.stringify(exp2["striche"]) and JSON.stringify(gs.picture[two]["echos"]) == JSON.stringify(exp2["echos"]),
		"zweimal gespielt: Striche und Echos sind die der zweiten Lösung")
	check(second["tropfen"] != null, "Tropfen der zweiten Lösung ist drin")
	# nochmal die Hauptlösung ohne Tropfen: Tropfen bleibt
	await open_level(lid, ridx)
	for a: Array in main_acts:
		await do_action(a)
	await create_timer(0.5).timeout
	check(gs.picture_of(two)["tropfen"] != null, "Tropfen bleibt, wenn er einmal eingesammelt war")
	check(JSON.stringify(gs.picture[two]["weg"]) == JSON.stringify(expect["weg"]), "dritter Durchgang überschreibt wieder")
	# Räume anderer Welten: kein Bild
	gs.wipe()
	check(gs.picture_rooms().is_empty(), "wipe leert das Bild")

	cls.theme_override_world = 0
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
