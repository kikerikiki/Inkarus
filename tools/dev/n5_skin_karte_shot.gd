extends SceneTree

## Lauf N5, Strang S (Teil 1.6/1.7): Bild von Inky beim Laufen auf Level- oder Weltkarte in einem Skin.
##   export APPDATA="C:\dev\Inkarus\build\n5\s\appdata"
##   godot --path game --script res://../tools/dev/n5_skin_karte_shot.gd -- <skin> <level|welt|stand> <Ausgabe.png> [Welt]
## Nur mit Fenster. Eigener save_path.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var skin := a[0] as String
	var mode := a[1] as String
	var out := a[2] as String
	var w := int(a[3]) if a.size() > 3 else 1
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n5_skin_karte_shot.save"
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.notes = {"seq:welt3": true}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = skin
	load("res://scripts/universally/skins.gd").set("all_free", true)
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for ww in range(1, 6):
		gs.unlocks_seen[str(ww)] = true
	var ids: Array = LC.ids_for_world(w)
	for ww in range(1, 6):
		for id: String in LC.ids_for_world(ww):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	gs.map_pos = {"world": w, "level": ids[0]}
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(720, 1280)
	load("res://scripts/ui/world_map.gd").set("open_overview", mode == "welt")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(2.0).timeout
	var m: Node = current_scene
	if mode == "level":
		m.walk_to(ids[2])
	elif mode == "welt":
		m._on_world_tapped(w + 1 if w < 5 else w - 1)
	if mode != "stand":
		await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit(0)
