extends SceneTree

## Lauf N6, Strang E: Bild der Levelkarte von Welt 5 mit den eingemalten Stücken von „Neuer Morgen“.
##   export APPDATA="C:\dev\Inkarus\build\n6\e\appdata"
##   godot --path game --script res://../tools/dev/n6_e_karte_shot.gd -- <Welt> <geschaffte Level> <BxH> <Ort> <Datei.png> [Sekunden]
## Ort: top | mid | bottom | frog (Frosch mittig) | fraction 0..1. Welten davor gelten als geschafft, von
## dieser Welt die ersten <geschaffte Level>. Nur mit Fenster. Eigener save_path.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var w := int(a[0])
	var n := int(a[1])
	var dims := (a[2] as String).split("x")
	var where := a[3] as String
	var out := a[4] as String
	var wait := float(a[5]) if a.size() > 5 else 1.5
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n6_e_karte_shot.save"
	gs.progress = {}
	gs.unlocks_seen = {}
	gs.map_pos = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = true
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for v in range(1, w):
		for id: String in LC.ids_for_world(v):
			gs.progress[id] = {"done": true, "thrifty": true, "drop": true}
	var ids: PackedStringArray = LC.path_ids(w)
	var all: PackedStringArray = LC.ids_for_world(w)     # mit Bonuslevel (13. Level)
	var PS: GDScript = load("res://scripts/ui/picture_sheet.gd")
	gs.pieces = {}
	for i in mini(n, all.size()):
		gs.progress[all[i]] = {"done": true, "thrifty": true, "drop": true}
		if w == 5:
			for rid in PS.room_ids_of(all[i]):
				gs.pieces[rid] = true
	for v in range(1, w + 1):
		gs.unlocks_seen[str(v)] = true
	var cur: String = ids[mini(n, ids.size() - 1)]
	if n >= 13:
		gs.secrets[str(w)] = true
	gs.map_pos = {"world": w, "level": cur}
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(int(dims[0]), int(dims[1]))
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(1.0).timeout
	var s: Node = current_scene
	var sc: Control = s.scroll
	var lim: float = sc.limit()
	match where:
		"top": sc.scroll_vertical = 0.0
		"bottom": sc.scroll_vertical = lim
		"mid": sc.scroll_vertical = lim * 0.5
		"frog":
			var fy: float = s.canvas.tusche.frog.position.y
			sc.scroll_vertical = clampf(fy - sc.size.y * 0.5, 0.0, lim)
		_: sc.scroll_vertical = lim * float(where)
	sc.halt()
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	root.get_texture().get_image().save_png(out)
	if s.canvas.get("burn") != null and OS.get_environment("N5_FIELD") != "":
		var fi: Image = s.canvas.burn.field.duplicate()
		fi.save_png(out.get_basename() + "_feld.png")
	print("Bild ", out, " Fenster ", root.size, " Inhalt ", s.canvas.size, " Scroll ", sc.scroll_vertical, "/", lim)
	quit(0)
