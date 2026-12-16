extends SceneTree

## Lauf N5, Strang S (Teil 1.7, 4.3, 4.4): Bilder der Skin-Auswahl und der Freischaltung von Erstes Licht. Nur mit Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n5\s\appdata"
##   godot --path game --script res://../tools/dev/n5_s_skinkarte_shot.gd -- <auswahl|gesperrt|freischaltung> <Skin> <Ausgabe.png>
## auswahl: Skin-Auswahl, alles frei, Bildfolge Welt 3 gesehen (der normale Inky hat dort die Traene, die Skins nicht),
##          <Skin> getragen. gesperrt: frischer Stand, Skin-Auswahl scrollt zu Erstes Licht (Bedingung "Ende von Welt 4").
## freischaltung: Weltkarte nach der Bildfolge von Welt 4: Skin-Karte "Neuer Skin", danach getragen.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var mode := a[0] as String
	var skin := a[1] as String
	var out := a[2] as String
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n5_s_skinkarte_shot.save"
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.skins_shown = {}
	gs.skins_kept = {}
	gs.notes = {"seq:welt3": true}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = skin
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(720, 1280)
	if mode == "auswahl":
		load("res://scripts/universally/skins.gd").set("all_free", true)
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await create_timer(2.0).timeout
	elif mode == "gesperrt":
		gs.settings["skin"] = "schwarz"
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await create_timer(1.5).timeout
		var sc := current_scene
		var list: ScrollContainer = sc.get("list")
		if list != null:
			list.scroll_vertical = 100000
		await create_timer(0.8).timeout
	else:
		gs.settings["skin"] = "schwarz"
		gs.notes["seq:welt4"] = true
		var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
		for w in range(1, 5):
			gs.unlocks_seen[str(w)] = true
			for id: String in LC.ids_for_world(w):
				gs.progress[id] = {"done": true, "thrifty": false, "drop": false}
		gs.map_pos = {"world": 4, "level": ""}
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await create_timer(1.0).timeout
		var SR: GDScript = load("res://scripts/ui/skin_reveal.gd")
		SR.show_pending(current_scene, "welt4")
		await create_timer(4.0).timeout
		print("getragen nach der Karte: ", gs.settings["skin"], " gezeigt: ", gs.skins_shown.has("morgenlicht"))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit(0)
