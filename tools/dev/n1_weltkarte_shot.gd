extends SceneTree

## Lauf N1, Strang K: Bild der Weltkarte für einen Fortschritt (Welt N höchste freie Welt).
##   export APPDATA="C:\dev\Inkarus\build\n1\k\appdata"
##   godot --path game --script res://../tools/dev/n1_weltkarte_shot.gd -- <N> <Fenster-Breite>x<Höhe> <Ausgabedatei.png> [unlock]
## Mit „unlock“: Welt N gilt als noch nicht gezeigt, es werden Bilder der Überblendung
## aufgenommen (<Ausgabe>_000.png ...). Nur mit Fenster.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var n := int(a[0])
	var dims := (a[1] as String).split("x")
	var out := a[2] as String
	var unlock := a.size() > 3 and a[3] == "unlock"
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n1_weltkarte_shot.save"
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, n):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	for w in range(1, n + 1):
		if not (unlock and w == n):
			gs.unlocks_seen[str(w)] = true
	gs.map_pos = {"world": maxi(n - 1, 1) if unlock else n, "level": ""}
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	print("Fenster ", root.size, " Bildschirm ", DisplayServer.screen_get_size())
	load("res://scripts/ui/world_map.gd").set("open_overview", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	if unlock:
		await create_timer(0.3).timeout
		for i in 14:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s_%03d.png" % [out, i])
			await create_timer(0.2).timeout
	else:
		await create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out)
	quit(0)
