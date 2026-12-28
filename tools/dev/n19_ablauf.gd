extends SceneTree

## Lauf N19: eine Folge an ihrem echten Ort bis zum Ende, danach: wo ist das Spiel, was steht im Spielstand. Läuft auf dem Paket vor
## und nach dem Umbau (`AUTO` fehlt davor: dann tippt das Skript am Ende jedes Films weiter und zählt die nötigen Tipps).
##   godot --path <leer> --main-pack <pck> --resolution 360x640 --script <ABS>/n19_ablauf.gd -- <folge> <ziel.json>
## intro: vom Titel aus; welt1 bis welt4: Karte nach dem gelösten Abschlusslevel; finale: letzter Raum von Welt 5.
var out := {"starts": [], "tipps": 0}

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var folge := a[0]
	var gs := root.get_node("GameState")
	gs.save_path = "user://n19_ablauf_%s.save" % folge
	gs.wipe()
	var ids: Array = []
	for w in range(1, 6):
		for n in range(1, 13):
			ids.append("w%02d_%02d" % [w, n])
	var skript: GDScript = load("res://scripts/ui/story_sequence.gd")
	var auto: bool = skript.get_script_constant_map().has("AUTO")
	var boss := {"welt1": 11, "welt2": 23, "welt3": 35, "welt4": 47, "finale": 59}
	if boss.has(folge):
		for i in int(boss[folge]) + 1:
			gs.complete_level(ids[i], true, true)
		for w in range(1, 6):
			gs.mark_unlock_seen(w)
	var wurzel := ""
	if folge == "intro":
		skript.set("pending", "intro")
		skript.set("next_scene", "res://scenes/ui/world_map.tscn")
		change_scene_to_file("res://scenes/ui/story_sequence.tscn")
	elif folge == "finale":
		load("res://scripts/puzzle/puzzle_level.gd").set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for("w05_12"))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	else:
		var id: String = ids[int(boss[folge])]
		gs.set_map_pos(int(folge.right(1)), id)
		load("res://scripts/ui/world_map.gd").set("pending_result", {"id": id, "before": [false, false, false], "secret_new": false})
		change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	if folge == "finale":
		for i in 60:
			await process_frame
		current_scene.set("_stars_before", [false, false, false])
		current_scene._play_end()
	var seq: Control = null
	var t0 := Time.get_ticks_msec()
	while seq == null and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		seq = _finde(root, skript)
	if seq == null:
		print("KEINE FOLGE ", folge)
		quit(1)
		return
	wurzel = str(seq.get_parent().name)
	var film := -1
	var vor := -1.0
	var ende := {"da": false}
	var t_start := 0
	seq.finished.connect(func() -> void: ende.da = true)
	while not ende.da and is_instance_valid(seq):
		await process_frame
		if ende.da or not is_instance_valid(seq) or seq._cur == null:
			continue
		var s: Control = seq._cur
		if s.seq_index != film:
			film = s.seq_index
			vor = -1.0
			if t_start == 0:
				t_start = Time.get_ticks_usec()
			var m: Node = root.get_node("Music")
			out.starts.append([film + 1, snappedf((Time.get_ticks_usec() - t_start) / 1e6, 0.01), snappedf(m.story_time(), 0.01)])
		if not auto and not seq._busy and not seq._finishing:
			var p: float = s.video_position()
			var am_ende: bool = s.held if s.is_einmal() else p < vor - 1.0
			vor = p
			if am_ende:
				out.tipps += 1
				seq.advance()
	out["dauer"] = snappedf((Time.get_ticks_usec() - t_start) / 1e6, 0.1)
	# danach: Skin-Frage beantworten, Abspann abkürzen, warten bis alles steht
	var karten: Array = []
	var ruhig := 0
	t0 = Time.get_ticks_msec()
	while ruhig < 150 and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		ruhig += 1
		var lage := _lage()
		if karten.is_empty() or karten[-1] != lage:
			karten.append(lage)
			ruhig = 0
		var film_knoten := root.find_child("AbspannFilm", true, false)
		if film_knoten != null:
			ruhig = 0
			if film_knoten.video_ok and not film_knoten.done and film_knoten.film_time() > 1.0 and film_knoten.film_time() < 80.0 and not film_knoten.has_meta("gesprungen"):
				film_knoten.set_meta("gesprungen", true)
				film_knoten.jump_to(87.0)
		var frage := root.find_child("SkinReveal", true, false)
		if frage != null:
			ruhig = 0
			for name: String in ["Keep", "Continue"]:
				var b: Button = frage.find_child(name, true, false)
				if b != null and b.is_visible_in_tree() and not b.disabled:
					b.pressed.emit()
	out["ort"] = wurzel
	out["danach"] = karten
	gs._save()
	out["spielstand"] = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	if out.spielstand == null:
		out.spielstand = FileAccess.get_file_as_string(gs.save_path)
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", true))
	f.close()
	print("FERTIG ", folge, " Tipps ", out.tipps, " Starts ", out.starts, " danach ", karten)
	quit()

func _lage() -> String:
	var s := current_scene.scene_file_path.get_file() if current_scene != null else "-"
	for n: String in ["AbspannFilm", "SkinReveal", "Credits"]:
		if root.find_child(n, true, false) != null:
			s += "+" + n
	if current_scene != null and "world_canvas" in current_scene and current_scene.world_canvas != null and is_instance_valid(current_scene.world_canvas):
		s += "+Weltenuebersicht"
	return s

func _finde(n: Node, skript: GDScript) -> Control:
	for c in n.get_children():
		if c.get_script() == skript:
			return c
		var r := _finde(c, skript)
		if r != null:
			return r
	return null
