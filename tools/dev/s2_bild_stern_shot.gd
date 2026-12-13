extends SceneTree
## Belegbilder Lauf S2, Strang C (nur mit Fenster, nie headless).
##   export APPDATA="C:\dev\Inkarus\build\s2\appdata_c"   (immer davor)
##   godot --path game --script res://../tools/dev/s2_bild_stern_shot.gd -- --teil=ende|stern [--pre=vorher_] [--out=res://../docs/screenshots/s2/]
## ende  -> b1/ende_{alle,haelfte,pflicht}.png (ganzes Blatt, so wie das Ende es zeigt) und
##          je ein Bild mit Abspann im Schirm (…_abspann.png)
## stern -> b2/ Weltkarte Welt 5 mit w05_12, HUD in w05_12, Siegbildschirm, Abspann-Summe,
##          Skin-Schwelle (194). Mit --pre=vorher_ dasselbe auf dem Stand vor dem Lauf.
## Läuft auch auf dem alten Stand (nur Aufrufe, die es dort gibt).

var gs: Node
var cls: GDScript
var PS: GDScript
var catalog: GDScript
var out := "res://../docs/screenshots/s2/"
var pre := ""
var s: Node

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func save(img: Image, dir: String, name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out + dir))
	img.save_png(ProjectSettings.globalize_path(out + dir + pre + name + ".png"))
	print("Bild: ", dir, pre, name, " ", img.get_size())

func snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	save(root.get_texture().get_image(), dir, name)

func unlock5() -> void:
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

func make_state(pieces: PackedStringArray, tears: PackedStringArray, done_levels: PackedStringArray) -> void:
	gs.wipe()
	for id in pieces:
		gs.mark_piece(id)
	gs.mark_painted(pieces)
	for lv in done_levels:
		gs.complete_level(lv, true, tears.has(lv))

func path_pieces() -> PackedStringArray:
	var out_ids := PackedStringArray()
	var manifest: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	for id in catalog.path_ids(5):
		out_ids.append_array(manifest.load_from_file(catalog.path_for(id)).room_ids)
	return out_ids

## Das ganze Blatt in der Breite des Schirms, wie das Ende es zeigt (Zustand des Spielstands).
func whole_sheet(name: String) -> void:
	var w := 720.0
	var vp := SubViewport.new()
	vp.size = Vector2i(int(w), int(PS.sheet_size().y * w / PS.sheet_size().x))
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet: Node2D = PS.new()
	vp.add_child(sheet)
	sheet.setup(w)
	sheet.load_all_now()
	await wait(0.8)
	await RenderingServer.frame_post_draw
	save(vp.get_texture().get_image(), "b1/", name)
	vp.queue_free()

## Das Ende im Schirm: der Abspann läuft über dem Bild, eingefroren bei Lage `t`.
func end_in_window(name: String, t: float) -> void:
	var ES: GDScript = load("res://scripts/ui/end_scroll.gd")
	var holder := Node.new()
	root.add_child(holder)
	var e = ES.new()
	holder.add_child(e)
	e.start(root.get_visible_rect().size)
	await wait(1.4)
	e.set_process(false)
	e._set_pan(t)
	e._place_credits(0.45)
	e.veil.modulate.a = 0.0
	await wait(0.5)
	await snap("b1/", name)
	holder.queue_free()
	await process_frame

func teil_ende() -> void:
	var all: PackedStringArray = PS.piece_order()
	var lvls := PackedStringArray()
	for id in PS.level_ids():
		lvls.append(id)
	var half := PackedStringArray()
	for id in all:
		if id < "w05_07_01":
			half.append(id)
	half.append("w05_07_01")
	half.append("w05_07_02")
	var states := {
		"alle": [all, lvls, lvls],
		"haelfte": [half, PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_05"]),
			PackedStringArray(["w05_01", "w05_02", "w05_03", "w05_04", "w05_05", "w05_06"])],
		"pflicht": [path_pieces(), PackedStringArray(), catalog.path_ids(5)],
	}
	for key: String in ["alle", "haelfte", "pflicht"]:
		var st: Array = states[key]
		make_state(st[0], st[1], st[2])
		if key == "haelfte":
			gs.save_run("w05_07", 2, true, false)
		await whole_sheet("ende_" + key)
		make_state(st[0], st[1], st[2])
		await end_in_window("ende_%s_abspann" % key, 0.55)

func hud_shot(room: int, name: String) -> void:
	gs.save_run("w05_12", room, true, false)
	cls.theme_override_world = 0
	cls.next_level_path = catalog.path_for("w05_12")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.2)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await wait(0.5)
	await snap("b2/", name)

func teil_stern() -> void:
	# Weltkarte Welt 5 mit w05_12 (alter Stand: Stern sparsam da, neuer: zwei Sterne)
	gs.wipe()
	unlock5()
	for lv in ["w05_01", "w05_02", "w05_03", "w05_04", "w05_05", "w05_06", "w05_07", "w05_08", "w05_09", "w05_10", "w05_11", "w05_12"]:
		gs.progress[lv] = {"done": true, "thrifty": true, "drop": lv != "w05_11", "room": 0}
	for id in PS.piece_order():
		if not id.begins_with("w05_13"):
			gs.mark_piece(id)
	gs.mark_painted(gs.piece_ids())
	gs.map_pos = {"world": 5, "level": "w05_12"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.4)
	s = current_scene
	s._center_on("w05_12", false)
	await wait(0.8)
	await snap("b2/", "weltkarte_w05_12")
	s._center_on("w05_11", false)
	await wait(0.8)
	await snap("b2/", "weltkarte_w05_11_drei_sterne")
	# Abspann-Summe
	s._show_credits()
	await wait(1.0)
	await snap("b2/", "abspann_summe")
	# HUD in w05_12 (Raum 1 und das offene Blatt) und der Siegbildschirm
	await hud_shot(0, "hud_w05_12_raum1")
	await hud_shot(4, "hud_w05_12_raum5")
	s.hud.show_level_end("Unter der Lampe", [true, true, true] as Array[bool], [false, false, false] as Array[bool], true, false)
	await wait(2.2)
	await snap("b2/", "siegbildschirm_w05_12")
	gs.save_run("w05_11", 0, true, false)
	cls.next_level_path = catalog.path_for("w05_11")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.4)
	s = current_scene
	s.hud.hide_notes()
	s.hud.set_tip("")
	await snap("b2/", "hud_w05_11_zum_vergleich")
	# Skin-Schwelle: 194 Sterne = Erste Skizze frei, 193 = fehlt einer
	for case in [["194", true], ["193", false]]:
		gs.wipe()
		for i in 64:
			gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
		gs.progress["w05_12"] = {"done": true, "thrifty": false, "drop": case[1]}
		gs.progress["w05_11"] = {"done": false}
		if case[0] == "193":
			gs.progress["w05_12"] = {"done": true, "thrifty": false, "drop": false}
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(1.4)
		s = current_scene
		var list = s.list
		list.scroll_vertical = 100000
		await wait(0.6)
		print("Sterne: ", gs.total_stars())
		await snap("b2/", "skin_schwelle_%s_sterne" % case[0])

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PS = load("res://scripts/ui/picture_sheet.gd")
	catalog = load("res://scripts/puzzle/level_catalog.gd")
	gs.save_path = "res://../build/s2/c_shot.save"
	# Fenster in voller Spielgröße (die Vorgabe ist halb so groß): schärfere Belege
	DisplayServer.window_set_size(Vector2i(720, 1280))
	DisplayServer.window_set_position(Vector2i(60, 20))
	await wait(0.5)
	gs.wipe()
	gs.settings["reduce_motion"] = false
	var teil := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--teil="):
			teil = a.substr(7)
		elif a.begins_with("--pre="):
			pre = a.substr(6)
		elif a.begins_with("--out="):
			out = a.substr(6)
	if teil == "ende":
		await teil_ende()
	elif teil == "stern":
		await teil_stern()
	cls.theme_override_world = 0
	gs.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://../build/s2/c_shot.save"))
	quit(0)
