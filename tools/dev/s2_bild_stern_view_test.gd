extends SceneTree
## Lauf S2, Strang C: B1 (das Bild am Ende zeigt nur geschaffte Stücke, Lichter nur über
## Farbe) und B2 (das offene Blatt w05_12 hat keinen Stern „sparsam“).
##   export APPDATA="C:\dev\Inkarus\build\s2\appdata_c"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/s2_bild_stern_view_test.gd
## B1: Pflichträume aus LevelCatalog; Stand mit allen Räumen, mit etwa der Hälfte (samt
##   begonnenem Level) und nur mit den Pflichträumen; dieselbe Regel in `piece_set` und
##   `light_set` (Ende und Levelauswahl); `mark_painted` am Ende nur für gezeigte Stücke.
## B2: Höchstzahlen an einer Stelle (194), „Ziel: N“ in w05_12 in allen fünf Räumen weg,
##   Titel rückt, Level-Ende mit zwei Plätzen, zwei Sterne mittig unter dem Knoten,
##   Zähler, Abspann-Summe.
## Exit-Code 0 = alles grün.

const SAVE := "res://../build/s2/c_test.save"

var failures := 0
var gs: Node
var cls: GDScript
var scene: Node
var PS: GDScript
var catalog: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

## Alle Räume (Stück-IDs) der Level des Hauptpfads von Welt 5, ohne Bonuslevel.
func mandatory_pieces() -> PackedStringArray:
	var out := PackedStringArray()
	var manifest: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	for id in catalog.path_ids(5):
		out.append_array(manifest.load_from_file(catalog.path_for(id)).room_ids)
	return out

func unlock5() -> void:
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

## Spielstand mit diesen Stücken (alle schon eingemalt) und diesen Tränen (Level mit Träne).
func make_state(pieces: PackedStringArray, tears: PackedStringArray, done_levels: PackedStringArray) -> void:
	gs.wipe()
	for id in pieces:
		gs.mark_piece(id)
	gs.mark_painted(pieces)
	for lv in done_levels:
		gs.complete_level(lv, true, tears.has(lv))

func levels_of(pieces: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for id in pieces:
		var lv: String = PS.level_of(id)
		if not out.has(lv):
			out.append(lv)
	out.sort()
	return out

## Das Ende mit dem jetzigen Stand; gibt (Stücke, Lichter) im Bild zurück.
func run_end() -> Array:
	var ES: GDScript = load("res://scripts/ui/end_scroll.gd")
	var holder := Node.new()
	root.add_child(holder)
	var e = ES.new()
	holder.add_child(e)
	e.start(root.get_visible_rect().size)
	var res := [e.sheet._sprites.keys(), e.sheet._lights.keys(), e.sheet.piece_set(), e.sheet.light_set()]
	holder.queue_free()
	await process_frame
	return res

func open_level(level_id: String, room: int) -> void:
	gs.save_run(level_id, room, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = catalog.path_for(level_id)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(0.8).timeout
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	await create_timer(0.1).timeout

func slots_of(overlay: Node) -> int:
	var n := 0
	for i in 3:
		if overlay.find_child("Slot%d" % i, true, false) != null:
			n += 1
	return n

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/s2"))
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = true
	create_timer(500).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	catalog = load("res://scripts/puzzle/level_catalog.gd")

	print("== B1: Pflichträume ==")
	var must: PackedStringArray = mandatory_pieces()
	var all: PackedStringArray = PS.piece_order()
	var bonus: PackedStringArray = PS.room_ids_of("w05_13")
	check(catalog.bonus_of(5) == "w05_13" and bonus.size() == 3, "Das Bonuslevel von Welt 5 ist w05_13 (drei Bildstücke; die Räume 4 und 5 aus N14 haben keines)")
	check(must.size() == 38 and all.size() == 41, "Pflicht: %d Stücke von %d (Hauptpfad w05_01 bis w05_12)" % [must.size(), all.size()])
	var overlap := false
	for id in bonus:
		overlap = overlap or must.has(id)
	check(not overlap, "kein Pflichtraum liegt im Bonuslevel")
	# Hauptpfad linear: Wer ein Level nicht geschafft hat, kommt nicht ins nächste; das Bonuslevel braucht den Fund.
	gs.wipe()
	var worlds_ok := true
	for w in range(1, 5):
		worlds_ok = worlds_ok and catalog.world_blocks(w) and catalog.boss_of(w) != ""
	check(worlds_ok, "Welt 1 bis 4 sperren Welt 5 bis zum Abschlusslevel")
	unlock5()
	var ids5: PackedStringArray = catalog.path_ids(5)
	var linear: bool = catalog.is_unlocked(ids5[0])
	for i in range(1, ids5.size()):
		linear = linear and not catalog.is_unlocked(ids5[i])
	check(linear, "Welt 5: jedes Level öffnet erst nach dem vorigen (Pflicht = alle Level des Hauptpfads)")
	check(catalog.is_finale("w05_12") and ids5[ids5.size() - 1] == "w05_12" and not catalog.is_unlocked("w05_13"),
		"Das Ende (Finale) ist das letzte Level des Hauptpfads, das Bonuslevel nicht nötig")

	print("== B1: Ende mit allen Räumen ==")
	var all_levels: PackedStringArray = levels_of(all)
	make_state(all, all_levels, all_levels)
	var r: Array = await run_end()
	check((r[0] as Array).size() == 41 and r[2].size() == 41, "alle: 41 Stücke im Bild (%d)" % (r[0] as Array).size())
	check((r[1] as Array).size() == 13 and r[3].size() == 13, "alle: 13 Lichter, jede Träne leuchtet (%d)" % (r[1] as Array).size())

	print("== B1: Ende mit etwa der Hälfte ==")
	var half := PackedStringArray()
	for id in all:
		if id < "w05_07_01":
			half.append(id)       # Level 1 bis 6
	half.append("w05_07_01")      # Level 7 ist begonnen: zwei von drei Räumen
	half.append("w05_07_02")
	var half_done := PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_04", "w05_05", "w05_06"])
	make_state(half, PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_05"]), half_done)
	gs.save_run("w05_07", 2, true, false)
	check(half.size() == 20, "Hälfte: 20 von 41 Räumen (%d), davon zwei in einem begonnenen Level" % half.size())
	r = await run_end()
	var shown: PackedStringArray = PackedStringArray(r[0])
	var same := shown.size() == half.size()
	for id in half:
		same = same and shown.has(id)
	check(same, "Hälfte: genau die geschafften Stücke stehen im Bild, auch die des begonnenen Levels (%d)" % shown.size())
	check(not shown.has("w05_07_03") and not shown.has("w05_08_01") and not shown.has("w05_12_05"), "Hälfte: ungespielte Räume fehlen (nur Vorzeichnung)")
	var lights: PackedStringArray = PackedStringArray(r[1])
	lights.sort()
	check(lights == PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_05"]),
		"Hälfte: Lichter nur der vier Tränen dieser Level, kein Licht für das halbe Level 7 (%s)" % str(lights))
	check(PackedStringArray(r[2]) == shown and PackedStringArray(r[3]).size() == lights.size(), "Hälfte: piece_set und light_set stimmen mit dem Bild überein")

	print("== B1: Ende nur mit den Pflichträumen ==")
	make_state(must, PackedStringArray(), catalog.path_ids(5))
	r = await run_end()
	shown = PackedStringArray(r[0])
	check(shown.size() == 38 and not shown.has("w05_13_01") and not shown.has("w05_13_02") and not shown.has("w05_13_03"),
		"Pflicht: 38 Stücke, das Bonuslevel bleibt Vorzeichnung (%d)" % shown.size())
	check((r[1] as Array).is_empty(), "Pflicht: ohne Tränen kein Licht")

	print("== B1: Licht nur über Farbe ==")
	# Level 2 mit Träne, aber Raum 1 von Level 6 (liegt unter seinem Licht) fehlt: kein Licht.
	var few := PackedStringArray(["w05_02_01", "w05_02_02", "w05_02_03"])
	make_state(few, PackedStringArray(["w05_02"]), PackedStringArray(["w05_02"]))
	check(PS.light_cover("w05_02").has("w05_06_01") and PS.light_needs("w05_02").has("w05_06_01"), "Licht 2 braucht das Stück w05_06_01 unter seinem Kern")
	r = await run_end()
	check((r[1] as Array).is_empty(), "Träne da, Stück unter dem Licht fehlt: kein Licht")
	gs.mark_piece("w05_06_01")
	r = await run_end()
	check((r[1] as Array) == ["w05_02"], "mit dem Stück w05_06_01 leuchtet es")
	# Träne eingesammelt, aber das Level nur halb da (Stand mit Träne, ein Raum fehlt)
	make_state(PackedStringArray(["w05_01_01", "w05_01_02"]), PackedStringArray(["w05_01"]), PackedStringArray(["w05_01"]))
	r = await run_end()
	check((r[1] as Array).is_empty() and (r[0] as Array).size() == 2, "Träne, aber nicht alle Räume des Levels da: kein Licht")
	# Merker eingemalt: nur gezeigte Stücke
	gs.wipe()
	for id in ["w05_01_01", "w05_01_02", "w05_03_01"]:
		gs.mark_piece(id)
	check(gs.unpainted_pieces().size() == 3, "drei Stücke noch nicht eingemalt")
	r = await run_end()
	check(gs.unpainted_pieces().is_empty() and gs.piece_ids().size() == 3, "Ende: gezeigte Stücke gelten als eingemalt, es kommt kein Stück dazu")
	# Levelauswahl: dieselbe Regel (piece_set und light_set derselben Klasse)
	make_state(half, PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_05"]), half_done)
	var sel: Node2D = PS.new()
	sel.hold_unpainted = true
	check(PackedStringArray(sel.piece_set()).size() == 20 and PackedStringArray(sel.light_set()) == PackedStringArray(r_lights(half_done)),
		"Levelauswahl: dieselbe Menge (20 Stücke, gleiche Lichter wie am Ende)")
	sel.free()

	print("== B2: Höchstzahlen und Zähler ==")
	check(catalog.max_stars_total() == 194 and catalog.max_stars_world(5) == 38 and catalog.max_stars("w05_12") == 2 and catalog.max_stars("w05_11") == 3,
		"194 insgesamt, Welt 5: 38, w05_12: 2")
	check(gs.skin_def("erste_skizze")["stars"] == catalog.max_stars_total(), "Erste Skizze ab der vollen Summe (194)")
	gs.wipe()
	gs.complete_level("w05_12", true, true)
	check(gs.get_stars("w05_12") == 2 and gs.total_stars() == 2, "w05_12 voll durchgespielt: zwei Sterne")
	var WI: GDScript = load("res://scripts/ui/world_info.gd")
	check(WI.stars_of(5) == Vector2i(2, 38), "Zähler Welt 5: 2 von 38")

	print("== B2: HUD in w05_12 ==")
	gs.wipe()
	var title_top := -1.0
	var consistent := true
	var hidden := true
	for room in 5:
		await open_level("w05_12", room)
		hidden = hidden and not scene.hud.budget_label.visible and scene.hud.budget_label.text == ""
		if title_top < 0.0:
			title_top = scene.hud.title.offset_top
		consistent = consistent and is_equal_approx(scene.hud.title.offset_top, title_top)
	check(hidden, "w05_12: „Ziel: N“ in allen fünf Räumen weg")
	check(consistent, "Titel steht in allen Räumen gleich (keine Verschiebung bei jedem Raum)")
	check(not scene.hud.has_thrifty_star, "HUD kennt: kein Stern sparsam")
	scene.hud.show_level_end("Unter der Lampe", [true, false, true] as Array[bool], [false, false, false] as Array[bool], true, false)
	await create_timer(0.3).timeout
	check(scene.win_overlay != null and slots_of(scene.win_overlay) == 2 and scene.win_overlay.find_child("Slot1", true, false) == null,
		"Siegbildschirm w05_12: zwei Plätze")
	await open_level("w01_01", 0)
	check(scene.hud.budget_label.visible and scene.hud.budget_label.text.begins_with("Ziel: "), "w01_01: Ziel steht (%s)" % scene.hud.budget_label.text)
	check(scene.hud.title.offset_top == title_top - scene.hud.TITLE_DROP, "w01_01: Titel an seinem alten Platz (%.0f gegen %.0f)" % [scene.hud.title.offset_top, title_top])
	scene.hud.show_level_end("Erste Schritte", [true, true, false] as Array[bool], [false, false, false] as Array[bool], true, false)
	await create_timer(0.3).timeout
	check(slots_of(scene.win_overlay) == 3, "Siegbildschirm sonst: drei Plätze")

	print("== B2: Karte von Welt 5 ==")
	gs.wipe()
	unlock5()
	gs.progress["w05_12"] = {"done": true, "thrifty": true, "drop": true}   # alter Stand: Stern ist weg
	gs.progress["w05_11"] = {"done": true, "thrifty": true, "drop": false}
	gs.map_pos = {"world": 5, "level": "w05_12"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.9).timeout
	scene = current_scene
	var cv: Node = scene.canvas
	var p12: Vector2 = cv.points["w05_12"]
	var s0: Vector2 = cv.star_point("w05_12", 0)
	var s2: Vector2 = cv.star_point("w05_12", 2)
	check(cv.star_slots("w05_12") == [0, 2] and cv.star_slots("w05_11") == [0, 1, 2], "Plätze: w05_12 zwei, sonst drei")
	check(is_equal_approx(s0.x + s2.x, p12.x * 2.0) and is_equal_approx(s0.y, s2.y) and s2.x - s0.x > 0.0,
		"zwei Sterne mittig unter dem Knoten, auf gleicher Höhe (%.1f / %.1f, Mitte %.1f)" % [s0.x, s2.x, p12.x])
	var p11: Vector2 = cv.points["w05_11"]
	check(is_equal_approx(cv.star_point("w05_11", 1).x, p11.x) and is_equal_approx(cv.star_point("w05_11", 0).x + cv.star_point("w05_11", 2).x, p11.x * 2.0),
		"drei Sterne wie bisher")
	check(scene.star_label.text == "4 von 38 Sternen" and WI.stars_of(5) == Vector2i(4, 38),
		"Zähler Welt 5: %s" % scene.star_label.text)
	scene._show_credits()
	await create_timer(0.8).timeout
	var seen := false
	for l in scene.get_node("Credits").find_children("*", "Label", true, false):
		seen = seen or (l as Label).text.ends_with("von 194 Sternen")
	check(seen, "Abspann: Summe von 194")

	cls.theme_override_world = 0
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)

func r_lights(done: PackedStringArray) -> PackedStringArray:
	return PS.lights_for(gs.piece_ids())
