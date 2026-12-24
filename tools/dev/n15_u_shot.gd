extends SceneTree

## Lauf N15, Strang u: Belegbilder nach docs/screenshots/n15/u/ (Frage nach einer Bildfolge, Lizenzblatt, Ring).
##   godot --resolution 1080x1920 --fixed-fps 60 --main-pack <export.pck> --script <ABS>/tools/dev/n15_u_shot.gd

var gs: Node
var out := ""

func _init() -> void:
	_run()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out + name + ".jpg", 0.88)
	print("Bild ", name)

func _run() -> void:
	out = get_script().resource_path.get_base_dir().get_base_dir().get_base_dir() + "/docs/screenshots/n15/u/"
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	# Das Fenster ist auf dem Bildschirm niedriger als 1920: Größe hier setzen.
	root.size = Vector2i(1080, 1920)
	gs = root.get_node("GameState")
	gs.save_path = "user://n15_u_shot.save"
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
	# Frage nach der Bildfolge, über den echten Weg (Abschlusslevel -> Karte -> Bildfolge -> Karte mit Skin)
	for entry: Array in [[3, "frage_nach_bildfolge_welt3_alter_gefaehrte"], [4, "frage_nach_bildfolge_welt4_erstes_licht"]]:
		gs.wipe()
		gs.settings["skin"] = "schwarz"
		var boss: String = catalog.boss_of(entry[0])
		for w in range(1, int(entry[0]) + 1):
			for id: String in catalog.ids_for_world(w):
				gs.progress[id] = {"done": true}
		gs.skins_shown = {}
		for w in range(1, int(entry[0])):
			gs.mark_note("seq:welt%d" % w)
		for id: String in load("res://scripts/universally/skins.gd").newly_unlocked():
			if not str(gs.skin_def(id).get("bildfolge", "")) == "welt%d" % entry[0]:
				gs.skins_shown[id] = true
		map_cls.set("pending_result", {"id": boss, "before": [false, false, false]})
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		var seq: Node = null
		for i in 900:
			await process_frame
			seq = current_scene.get_node_or_null("WorldDone") if current_scene != null else null
			if seq != null:
				break
		if seq == null:
			print("keine Bildfolge für Welt ", entry[0])
			continue
		await frames(90)
		(seq.find_child("Skip", true, false) as Button).pressed.emit()
		var card: Node = null
		for i in 900:
			await process_frame
			card = current_scene.get_node_or_null("SkinReveal")
			if card != null:
				break
		var rv: Node = card.find_child("Hero", true, false).get_parent()
		for i in 900:
			await process_frame
			if rv.choice_row.visible:
				break
		await frames(60)
		await shot(entry[1])
	# Lizenzblatt oben und unten
	gs.wipe()
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await frames(60)
	var m := current_scene
	var t0 := Time.get_ticks_usec()
	(m.get("licenses_btn") as Button).pressed.emit()
	await RenderingServer.frame_post_draw
	print("Lizenzblatt offen nach %.0f ms (Fenster)" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var sheet: Node = m.get("license_sheet")
	var n := 0
	while not sheet.complete() and n < 3000:
		await process_frame
		n += 1
	print("ganzer Text nach %d weiteren Bildern, %.0f ms" % [n, (Time.get_ticks_usec() - t0) / 1000.0])
	await frames(30)
	await shot("lizenzblatt_oben")
	var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
	var worst := 0
	var sum := 0
	for i in 120:
		var t := Time.get_ticks_usec()
		sheet.scroll.scroll_vertical = int(bar.max_value * float(i) / 119.0)
		await RenderingServer.frame_post_draw
		var dt := Time.get_ticks_usec() - t
		worst = maxi(worst, dt)
		sum += dt
	print("Scrollen: im Mittel %.1f ms je Bild, schlechtestes %.1f ms" % [sum / 120000.0, worst / 1000.0])
	await frames(10)
	await shot("lizenzblatt_unten")
	# Ring auf dem Wurfziel
	for entry: Array in [["w01_01", 1, "loesung_ring_auf_wurfziel_w01_01_02"], ["w05_12", 1, "loesung_ring_auf_wurfziel_w05_12_02"]]:
		gs.wipe()
		gs.notes = {}
		gs.save_run(entry[0], entry[1], true, false)
		var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
		cls.set("theme_override_world", 0)
		cls.set("next_level_path", catalog.path_for(entry[0]))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await frames(90)
		var sc := current_scene
		sc.hud.hide_notes()
		sc.hud.set_tip("")
		await frames(30)
		sc.show_solution()
		for i in 1800:
			await process_frame
			if sc.effects.get_node_or_null("DemoRing") != null:
				break
		await frames(10)
		await shot(entry[2])
		sc.end_solution()
	quit()
