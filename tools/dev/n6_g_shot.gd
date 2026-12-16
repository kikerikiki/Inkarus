extends SceneTree

## Lauf N6, Strang G: Belegbild der Weltkarte (Icons) mit Fenster, für den Vergleich vorher/nachher.
##   export APPDATA="C:\dev\Inkarus\build\n6\g\appdata"
##   godot --path game --script res://../tools/dev/n6_g_shot.gd -- <Ausgabedatei.png> [ruhig]
## Alle fünf Welten frei, Fenster 720 x 1280 (Bildpunkt der Karte x 0,667). "ruhig": Bewegung reduzieren
## (erstes Bild jeder Folge), damit vorher und nachher dasselbe Bild zeigen.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var calm := a.size() > 1 and a[1] == "ruhig"
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n6-g-shot.save"
	var lc: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var wm: GDScript = load("res://scripts/ui/world_map.gd")
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.settings["reduce_motion"] = calm
	for w in range(1, 5):
		for id: String in lc.ids_for_world(w):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	for w in range(1, 6):
		gs.unlocks_seen[str(w)] = true
	gs.map_pos = {"world": 5, "level": ""}
	root.size = Vector2i(720, 1280)
	wm.set("open_overview", true)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(3.0).timeout
	var sc = current_scene.scroll
	var base := ProjectSettings.globalize_path(a[0]).get_basename()
	DirAccess.make_dir_recursive_absolute(base.get_base_dir())
	for p: Array in [["oben", 0.0], ["mitte", 0.5], ["unten", 1.0]]:
		sc.halt()
		sc.scroll_vertical = sc.limit() * p[1]
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%s.png" % [base, p[0]])
		print("Bild: ", p[0])
	gs.wipe()
	quit(0)
