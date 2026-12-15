extends SceneTree

## Lauf N1, Strang K: Speicher der Weltkarte (offen / verlassen) und Ladezeit der Bildfolgen. Mit Fenster.
##   export APPDATA="C:\dev\Inkarus\build\n1\k\appdata"
##   godot --path game --script res://../tools/dev/n1_weltkarte_speicher.gd -- <N> [calm]
## N = höchste freie Welt (5: alle fünf Bildfolgen, 465 Bilder). Misst Video-Speicher
## (TEXTURE_MEM_USED) und Arbeitsspeicher (statisch) vor dem Öffnen, mit fertig geladenen
## Bildfolgen und nach dem Verlassen.

func _init() -> void:
	_run()

func mb(v: int) -> String:
	return "%.1f MB" % (float(v) / 1048576.0)

func snap() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), OS.get_static_memory_usage()]

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 5
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n1_speicher.save"
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.settings["reduce_motion"] = a.size() > 1 and a[1] == "calm"
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in range(1, n):
		for id: String in LC.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	for w in range(1, n + 1):
		gs.unlocks_seen[str(w)] = true
	gs.map_pos = {"world": 1, "level": ""}
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(360, 640)
	load("res://scripts/ui/world_map.gd").set("open_overview", false)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(1.5).timeout
	var before := snap()
	var map: Node = current_scene
	var t0 := Time.get_ticks_usec()
	map._show_overview(true)
	var t_open := float(Time.get_ticks_usec() - t0) / 1000.0
	var wc: Control = map.world_canvas
	var first_frame_ms := t_open
	var done_at := -1.0
	for i in 1200:
		await process_frame
		var all := true
		for w in range(1, n + 1):
			if not wc.icons[w].is_complete() and not bool(gs.settings["reduce_motion"]):
				all = false
		if all:
			done_at = float(Time.get_ticks_usec() - t0) / 1000.0
			break
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var frames := 0
	for w in range(1, 6):
		frames += int(wc.icons[w].loaded)
	var open := snap()
	print("Fortschritt %d, Bewegung reduzieren: %s" % [n, gs.settings["reduce_motion"]])
	print("Öffnen (Aufbau, erstes Bild steht): %.0f ms; alle Bildfolgen fertig nach %.0f ms; Bilder im Speicher: %d" % [first_frame_ms, done_at, frames])
	print("vorher:   Video %s, Arbeit %s" % [mb(before[0]), mb(before[1])])
	print("offen:    Video %s, Arbeit %s" % [mb(open[0]), mb(open[1])])
	map._show_world(1)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var after := snap()
	print("verlassen: Video %s, Arbeit %s" % [mb(after[0]), mb(after[1])])
	print("Differenz offen - vorher: Video %s, Arbeit %s; verlassen - vorher: Video %s, Arbeit %s" % [
		mb(open[0] - before[0]), mb(open[1] - before[1]), mb(after[0] - before[0]), mb(after[1] - before[1])])
	quit(0)
