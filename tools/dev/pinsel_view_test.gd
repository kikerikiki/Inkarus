extends SceneTree
## Lauf T5, Teil 4: die Darstellung von Welt 5 „Pinsel“ und das Ende.
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/pinsel_view_test.gd
## Geprüft: altes Echo (Bild, Tipp = Kopfschütteln ohne Zug, HUD-Tinte), Helligkeit
## der Wände in 11 Stufen, Tod und Neuformen, Träne, Striche im Spielstand (speichern,
## überschreiben, alter Stand), Bild und Knotenplätze, Ende (Ablauf, Bewegung
## reduzieren), Ton-Slots, Geschichte. Exit-Code 0 = alles grün.

const FIX := "res://../tools/dev/fixtures_t5/"
const SAVE := "res://../build/t5/pinsel_test.save"

var failures := 0
var scene: Node
var cls: GDScript
var gs: Node
var PA: GDScript
var PS: GDScript
var ES: GDScript
var PR: GDScript
var OA: GDScript

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func settle() -> void:
	for i in 3000:
		await process_frame
		if not scene._busy:
			break
	await create_timer(0.5).timeout

func open_path(path: String, world := 5) -> void:
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	scene.hud.set_tip("")

func room() -> Node:
	return scene.current_room()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	gs.wipe()
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PA = load("res://scripts/puzzle/pinsel_art.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	ES = load("res://scripts/ui/end_scroll.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	OA = load("res://scripts/puzzle/object_art.gd")
	root.size = Vector2i(540, 960)

	# ---- Helligkeit: elf Stufen, steigend, Bonus am dunkelsten
	print("== Helligkeit ==")
	var prev := -1.0
	var rising := true
	for n in range(1, 13):
		var t: Color = PA.fill_tint(PA.step_of("w05_%02d" % n, false))
		if t.g < prev:
			rising = false
		prev = t.g
	check(rising, "Helligkeit steigt von Level 1 bis 12")
	check(PA.step_of("w05_01", false) == 0 and PA.step_of("w05_12", false) == 11, "Stufen 0 bis 11")
	check(PA.step_of("w05_13", false) == 0, "Bonuslevel: dunkelste Stufe")
	check(PA.step_of("w05_03", true) == 11, "offenes Blatt: hellste Stufe")
	var dark: Color = PA.fill_tint(0)
	var light: Color = PA.fill_tint(11)
	check(dark.g < light.g and light.g / dark.g > 3.0, "dunkel zu hell: deutlicher Abstand")
	await open_path("res://levels/w05_01.level", 0)
	check(room().wall_painter.fill_tint.a > 0.0, "Welt 5: Wandfüllung hat einen Ton")
	var t1: Color = room().wall_painter.fill_tint
	await open_path("res://levels/w05_12.level", 0)
	check(room().wall_painter.fill_tint.g > t1.g, "Abschluss heller als Level 1")
	await open_path("res://levels/w03_01.level", 0)
	check(room().wall_painter.fill_tint.a == 0.0, "Welt 3 unberührt")

	# ---- altes Echo
	print("== altes Echo ==")
	await open_path(FIX + "alt_echo.txt")
	var echo: Variant = room().echo_node(v(4, 4))
	check(echo != null and echo.old, "altes Echo hat die Marke")
	check(echo.old_art != null and echo.old_art.visible, "altes Echo: eigenes Bild sichtbar")
	check(not echo.fig.visible, "altes Echo: nicht der Skin-Echo-Körper")
	var undo_before: int = scene._undo.size()
	var no: bool = scene.old_echo_no(v(4, 4))
	check(no, "Tipp auf das alte Echo wird abgewiesen")
	await create_timer(0.8).timeout
	check(scene._undo.size() == undo_before, "kein Undo-Schritt")
	check(scene.state.player == v(1, 4), "kein Zug")
	check(not scene._busy, "kein Takt (nicht beschäftigt)")
	check(not scene.old_echo_no(v(2, 4)), "leere Zelle: kein Kopfschütteln")
	scene.act_step(1)
	await settle()
	scene.act_step(1)
	await settle()
	check(scene.state.player == v(3, 4), "Inky geht bis vors Echo")
	scene.act_step(1)
	await settle()
	check(scene.state.player == v(4, 3), "Schritt auf das Echo steigt hinauf")
	check(scene.bound_ink() == 0, "HUD: gebundene Tinte zählt das alte Echo nicht")

	# ---- Bewegung reduzieren: kein Kopfschütteln, Ton und Meldung bleiben
	gs.settings["reduce_motion"] = true
	await open_path(FIX + "alt_echo.txt")
	var faced: int = scene.facing()
	scene.old_echo_no(v(4, 4))
	await create_timer(0.3).timeout
	check(scene.facing() == faced, "Bewegung reduzieren: Inky dreht sich nicht")
	gs.settings["reduce_motion"] = false

	# ---- Tod und Neuformen
	print("== Tod, Neuformen, Träne ==")
	await open_path(FIX + "tod.txt")
	check(room().drop_node != null and room().drop_node.strip == "traene", "Tropfen in Welt 5 ist die Träne")
	await open_path(FIX + "tod.txt", 3)
	check(room().drop_node.strip == "fetzen", "Welt 3: Tropfen bleibt der Fetzen")
	await open_path(FIX + "tod.txt")
	scene.act_walk([["m", 1], ["m", 1]])
	var dying := false
	for i in 240:
		await process_frame
		for c in room()._objects.get_children():
			if c.has_meta("dissolving"):
				dying = true
		if dying:
			break
	check(dying, "Tod: `tod_tusche` steht im Raum")
	await settle()
	check(scene.state.player == v(1, 4), "nach dem Tod wieder am Start")
	scene.act_walk([["m", 1]])
	await settle()
	scene.restart_level()
	await process_frame
	var reforming: bool = PA.reforming(scene)
	check(reforming, "Neustart: Inky formt sich (tod_tusche rückwärts)")
	scene.act_step(1)
	await create_timer(0.2).timeout
	check(not PA.reforming(scene), "ein neuer Zug beendet das Neuformen sofort")
	await settle()

	# ---- Wurf 15 % langsamer
	check(absf(PA.THROW_PACE - 1.0 / 1.15) < 0.001, "Wurf: 15 % langsamer")

	# ---- Striche im Spielstand
	print("== Striche im Spielstand ==")
	gs.wipe()
	check(gs.picture_rooms().is_empty(), "neuer Stand: leeres Bild")
	var strokes := [{"start": v(2, 5), "dir": v(1, 0), "len": 3, "kind": "waagerecht"}]
	gs.save_picture("w05_02_01", strokes, false)
	var e1: Dictionary = gs.picture_of("w05_02_01")
	check(e1.has("strokes") and (e1["strokes"] as Array).size() == 1, "Strich gespeichert")
	check((e1["strokes"] as Array)[0]["start"] == v(2, 5), "Zelle kommt als Vector2i zurück")
	gs.save_picture("w05_02_01", [], false)
	check((gs.picture_of("w05_02_01")["strokes"] as Array).is_empty(), "nochmal spielen überschreibt (auch mit weniger)")
	gs.save_picture("w05_02_01", strokes, true)
	gs.save_picture("w05_02_01", strokes, false)
	check(bool(gs.picture_of("w05_02_01")["drop"]), "Tropfen bleibt einmal eingesammelt")
	check(gs.picture_of("w05_09_09").is_empty(), "Raum ohne Eintrag: leer")
	gs.save_picture("w05_03_01", strokes, false)
	var gs2 := load("res://scripts/universally/game_state.gd")
	var migrated: Dictionary = gs2.migrate_v4({"version": 4, "levels": {"w01_01": {"stars": 1}}})
	check(int(migrated["version"]) == 5 and (migrated["picture"] as Dictionary).is_empty(), "Version 4 -> 5: leeres Bild")
	check((migrated["levels"] as Dictionary).has("w01_01"), "Version 4 -> 5: Rest bleibt")
	check(gs2.migrate_v4(migrated) == migrated, "Version 5 bleibt, wie sie ist")

	# ---- Bild und Knotenplätze
	print("== Bild ==")
	var fields: Dictionary = PS.fields()
	check(fields.size() >= 41, "Felder: %d (mindestens 41)" % fields.size())
	var sheet = PS.new()
	sheet.setup(430.0)
	check(absf(sheet.height() - 3700.0 * 430.0 / 1290.0) < 0.5, "Blatt 1290 x 3700, maßstäblich")
	var rr: Rect2 = PS.room_rect("w05_01_01")
	check(rr.size.x > 0.0 and rr.size.y > 0.0, "Raumrechteck vorhanden")
	var f0: Rect2 = PS.fields_of("w05_01")[0]
	check(f0.encloses(rr), "Raum liegt in seinem Feld")
	var asp := rr.size.x / rr.size.y
	var rd = load("res://scripts/puzzle/puzzle_level_data.gd").load_from_file("res://levels/rooms/w05_01_01.txt")
	check(absf(asp - float(rd.cols) / float(rd.rows)) < 0.05, "Raum-Seitenverhältnis bleibt")
	var ids: PackedStringArray = (load("res://scripts/puzzle/level_catalog.gd") as GDScript).ids_for_world(5)
	var half := {}
	for id in ids:
		half[id] = 30.0
	var pts: Dictionary = PS.node_points(ids, 1.0, half, {}, {})
	check(pts.size() == ids.size(), "jedes Level hat einen Knotenplatz (%d)" % pts.size())
	var same := true
	var pts2: Dictionary = PS.node_points(ids, 1.0, half, {}, {})
	for id in ids:
		if pts.get(id) != pts2.get(id):
			same = false
	check(same, "Knotenplätze sind stabil")
	sheet.free()

	# ---- Karte von Welt 5 öffnet mit Blatt
	for id in ids:
		if id <= "w05_03":
			gs.complete_level(id, true, false)
	gs.map_pos = {"world": 5, "level": "w05_01"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(1.0).timeout
	var canvas = current_scene.canvas
	check(canvas.is_picture() and canvas.sheet != null, "Levelauswahl Welt 5: Bild als Blatt")
	var sc = current_scene.scroll
	check(sc.scroll_vertical >= sc.limit() - 4.0 or sc.scroll_vertical > 0, "Start unten")
	gs.map_pos = {"world": 1}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(0.8).timeout
	check(not current_scene.canvas.is_picture(), "Welt 1: kein Blatt")

	# ---- Ende
	print("== Ende ==")
	check(FileAccess.file_exists("res://data/credits.txt"), "credits.txt (Platzhalter) liegt da")
	check(FileAccess.file_exists("res://textures/ende/erster_strich.png"), "erster_strich liegt da")
	ES.speed = 40.0
	var holder := Node.new()
	root.add_child(holder)
	var e = ES.new()
	holder.add_child(e)
	var done := [false]
	e.finished.connect(func() -> void: done[0] = true)
	e.start(root.get_visible_rect().size)
	var seen := {}
	for i in 4000:
		await process_frame
		seen[int(e.phase)] = true
		if done[0]:
			break
	check(done[0], "Ende läuft bis zum Schluss durch")
	check(seen.size() >= 4, "Ende durchläuft mehrere Abschnitte (%d)" % seen.size())
	holder.queue_free()
	ES.speed = 1.0
	gs.settings["reduce_motion"] = true
	var holder2 := Node.new()
	root.add_child(holder2)
	var e2 = ES.new()
	holder2.add_child(e2)
	var done2 := [false]
	e2.finished.connect(func() -> void: done2[0] = true)
	e2.start(root.get_visible_rect().size)
	ES.speed = 40.0
	for i in 4000:
		await process_frame
		if done2[0]:
			break
	check(done2[0], "Ende mit Bewegung reduzieren läuft durch (feste Ausschnitte)")
	check(e2.reduced, "Ende merkt sich Bewegung reduzieren")
	holder2.queue_free()
	ES.speed = 1.0
	gs.settings["reduce_motion"] = false
	check(gs.picture_of("w05_03_01").has("strokes"), "Das Bild bleibt nach dem Ende im Spielstand")

	# ---- Ton-Slots und Geschichte
	print("== Slots, Geschichte ==")
	var sb = root.get_node("SoundBank")
	for slot in ["reject", "brush_end", "credits"]:
		check(sb.SLOTS.has(slot), "Slot `%s` ist angelegt" % slot)
	var slots_doc := FileAccess.get_file_as_string("res://../docs/SOUND_SLOTS.md")
	for slot in ["brush_end", "credits"]:
		check(slots_doc.contains("`%s`" % slot), "SOUND_SLOTS.md nennt `%s`" % slot)
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
	check((story["scraps"] as Dictionary).has("5_pinsel") and (story["scraps"]["5_pinsel"] as Array).size() == 6,
		"Story: sechs Plätze für Fetzen in Welt 5")
	check((story["order"]["5_pinsel"] as Array).size() == 13, "Story: Reihenfolge für Welt 5")
	check((story["sequences"] as Dictionary).has("finale_pinsel"), "Story: Platz für die Bildfolge am Ende")
	for t: Variant in story["scraps"]["5_pinsel"]:
		check(str(t) == "", "Fetzen-Platz bleibt leer (Kikis Text)")
		break
	for id in ["altes_echo", "offenes_blatt"]:
		check(FileAccess.file_exists("res://textures/notes/%s.png" % id), "Kartenbild %s" % id)

	cls.theme_override_world = 0
	gs.wipe()
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
