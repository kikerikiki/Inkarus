extends SceneTree

## Lauf N16, Strang a: dieselben Bildschirme vor und nach dem Entfernen der Addons, für den Pixelvergleich
## (`n16_a_vergleich.py`) und die Belegbilder. Läuft auf einem Export-Paket, alter wie neuer Stand:
##   export APPDATA="C:\dev\Inkarus\build\n16\a\appdata" INKARUS_LANG=de|en
##   godot --resolution 1080x1920 --fixed-fps 60 --main-pack <pck> --script <ABS>/tools/dev/n16_a_shot.gd -- --out=<Ordner> [--only=titel,raum]
## Kein `*_view_test`, läuft nicht in run_all_tests.

var gs: Node
var out := ""
var only := PackedStringArray()

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	_run()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func want(name: String) -> bool:
	return only.is_empty() or name in only

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("Bild ", name)

func reset() -> void:
	seed(12345)
	paused = false
	for c: Node in root.get_children():
		if c.name.begins_with("Shot"):
			c.free()
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	gs.settings["haptics"] = true

func progress_all() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var n := 0
	for w in range(1, 6):
		for id: String in catalog.ids_for_world(w):
			n += 1
			if n % 7 != 0:
				gs.progress[id] = {"done": true, "thrifty": n % 3 != 0, "drop": n % 2 == 0}
	gs.unlocks_seen = {"1": true, "2": true, "3": true, "4": true, "5": true}
	for w in range(1, 6):
		gs.mark_note("seq:welt%d" % w)
	gs.mark_note("seq:intro")
	gs.mark_note("abspann:ganz")

func open(path: String, n := 90) -> Node:
	change_scene_to_file(path)
	await frames(n)
	return current_scene

func open_room(id: String) -> Node:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", catalog.path_for(id))
	var sc := await open("res://scenes/puzzle/puzzle_level.tscn", 120)
	sc.hud.hide_notes()
	sc.hud.set_tip("")
	await frames(60)
	return sc

func _run() -> void:
	await process_frame
	root.size = Vector2i(1080, 1920)
	gs = root.get_node("GameState")
	gs.save_path = "user://n16_a_shot.save"
	DirAccess.make_dir_recursive_absolute(out)
	var lang: String = load("res://scripts/universally/lang.gd").call("current")
	print("Sprache ", lang)
	var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
	var title_cls: GDScript = load("res://scripts/ui/title_screen.gd")

	if want("titel"):
		reset()
		title_cls.set("intro_played", true)
		await open("res://scenes/ui/title_screen.tscn", 150)
		await shot("titel_" + lang)
	if want("weltkarte"):
		reset()
		progress_all()
		map_cls.set("open_overview", true)
		await open("res://scenes/ui/world_map.tscn", 150)
		await shot("weltkarte_" + lang)
	for e: Array in [[1, "w01_03"], [5, "w05_03"]]:
		if want("levelauswahl"):
			reset()
			progress_all()
			gs.set_map_pos(e[0], e[1])
			await open("res://scenes/ui/world_map.tscn", 200)
			await shot("levelauswahl_w%d_%s" % [e[0], lang])
	if want("raum"):
		reset()
		await open_room("w01_03")
		await shot("raum_" + lang)
	if want("pause"):
		reset()
		var sc := await open_room("w01_03")
		sc.hud.open_pause()
		await frames(60)
		await shot("pause_" + lang)
		sc.hud.close_pause()
	if want("levelende"):
		reset()
		var sc := await open_room("w01_03")
		var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		var fl: Array[bool] = [true, true, false]
		var kp: Array[bool] = [true, false, false]
		sc.hud.show_level_end(catalog.name_of("w01_03"), fl, kp, true, true, "", false)
		await frames(180)
		await shot("levelende_" + lang)
	if want("einstellungen"):
		reset()
		gs.mark_note("abspann:ganz")
		await open("res://scenes/ui/settings_menu.tscn")
		await shot("einstellungen_" + lang)
	if want("lizenzen"):
		reset()
		gs.mark_note("abspann:ganz")
		var m := await open("res://scenes/ui/settings_menu.tscn")
		var t0 := Time.get_ticks_usec()
		(m.get("licenses_btn") as Button).pressed.emit()
		await RenderingServer.frame_post_draw
		print("Lizenzblatt offen nach %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		var sheet: Node = m.get("license_sheet")
		var n := 0
		while not sheet.complete() and n < 3000:
			await process_frame
			n += 1
		await frames(20)
		await shot("lizenzen_" + lang)
		if "lizenzblatt_ganz" in only:
			var bar: VScrollBar = sheet.scroll.get_v_scroll_bar()
			var page: float = sheet.scroll.size.y - 40.0
			var y := page
			var i := 2
			# Nur die Schriften (bis zu den Bibliotheken) und das Ende.
			while y < bar.max_value and i <= 40:
				sheet.scroll.scroll_vertical = int(y)
				await frames(4)
				await shot("lizenzen_%s_%02d" % [lang, i])
				y += page
				i += 1
			sheet.scroll.scroll_vertical = int(bar.max_value)
			await frames(4)
			await shot("lizenzen_%s_ende" % lang)
	if want("skins"):
		reset()
		progress_all()
		await open("res://scenes/ui/skin_select.tscn", 120)
		await shot("skins_" + lang)
	if want("notizen"):
		reset()
		progress_all()
		var notes: GDScript = load("res://scripts/universally/notes.gd")
		for id: String in notes.ids():
			gs.notes[id] = true
		var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		for id: String in catalog.ids_for_world(1):
			gs.pages[id] = true
		await open("res://scenes/ui/settings_menu.tscn", 40)
		var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
		panel.name = "ShotNotes"
		root.add_child(panel)
		for tb in ["karten", "geschichte", "heftseiten"]:
			panel.call("show_tab", tb)
			await frames(60)
			await shot("notizen_%s_%s" % [tb, lang])
		panel.free()
	if want("abspann"):
		reset()
		await open("res://scenes/ui/settings_menu.tscn", 40)
		var holder := Node.new()
		holder.name = "ShotAbspann"
		root.add_child(holder)
		var af: GDScript = load("res://scripts/ui/abspann_film.gd")
		var film = af.play(holder, root.get_visible_rect().size)
		var guard := 0
		while not film.music_started and guard < 600:
			await process_frame
			guard += 1
		# Feste Zeit ohne Musikuhr: Film anhalten, Bild und Textblöcke für 17 s setzen.
		await frames(30)
		film.set_process(false)
		root.get_node("Music").story_end(film, 0.05)
		film.player.stop()
		film.player.visible = false
		film._update_blocks(17.0)
		await frames(10)
		await shot("abspann_" + lang)
		film.done = true
		root.get_node("Music").story_end(film, 0.05)
		holder.free()
	if want("bildfolge"):
		reset()
		progress_all()
		await open("res://scenes/ui/settings_menu.tscn", 40)
		var holder := Control.new()
		holder.name = "ShotStory"
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(holder)
		var ss: GDScript = load("res://scripts/ui/story_sequence.gd")
		ss.play_frame(holder, "welt4", 1)
		await frames(240)
		await shot("bildfolge_" + lang)
		holder.free()
	quit()
