extends SceneTree

## Lauf N6, Strang K: Bilder von Neun Leben aus der echten Level-Szene (braucht ein Fenster).
##   export APPDATA="C:\dev\Inkarus\build\n6\k\appdata"
##   godot --path game --script res://../tools/dev/n6_k_shot.gd -- --modus=raum --skin=katze --out=ORDNER
## --modus=raum    Stehen, Laufen, Springen, Fallen: jedes Bild der Szene als NNN.png (danach frames_to_gif.py)
## --modus=echo    Echo frisch (Lache, Wachsen, nass) und eingetrocknet, Bild
## --modus=tinte   volle und fast leere Tinte (Verblassen), Bild
## --skin=ID  --welt=N  --zoom=F  --weg=ZEILEN (Tests der Raumform)

const ROOM := "# name: N6K\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S...#...#\n#####....#\n#.......E#\n##########\n"
var gs: Node
var cls: GDScript
var skin := "katze"
var modus := "raum"
var world := 1
var zoom := 2.0
var out_dir := ""
var scene: Node
var shot_no := 0

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	load("res://scripts/universally/skins.gd").set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): skin = a.substr(7)
		elif a.begins_with("--modus="): modus = a.substr(8)
		elif a.begins_with("--welt="): world = int(a.substr(7))
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
		elif a.begins_with("--out="): out_dir = a.substr(6)
		elif a == "--gesperrt": load("res://scripts/universally/skins.gd").set("all_free", false)
	gs.settings["skin"] = skin
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	if modus in ["karten", "auswahl", "reveal", "rand"]:
		await _menues()
		quit(0)
		return
	var path := "C:/dev/Inkarus/build/n6/k/raum.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	scene = current_scene
	scene.hud.visible = false
	match modus:
		"raum":
			await _raum()
		"echo":
			await _echo()
		"tinte":
			await _tinte()
	quit(0)

const FOOT := Vector2(200, 760)

## Ein Bild um die Figur (360 x 300), in den Ordner der Pose (stehen, laufen, springen, fallen), 12 Bilder je Sekunde.
func _snap_pose(pose: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var c: Vector2 = scene.player_sprite.global_position
	var r := Rect2i(int(c.x) - 180, int(c.y) - 190, 360, 300)
	r.position = r.position.clamp(Vector2i.ZERO, Vector2i(720 - 360, 1280 - 300))
	var dir := out_dir + "/gif_raum/" + pose
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	img.get_region(r).save_png(ProjectSettings.globalize_path("%s/%03d.png" % [dir, shot_no]))
	shot_no += 1

func _raum() -> void:
	scene.world.scale = Vector2(zoom, zoom)
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.position += FOOT - spr.to_global(Vector2(0, 48))
	for i in 110:
		await process_frame
		if i % 4 == 0:
			await _snap_pose("stehen")
	for step in [1, 1, 1, 1, 1, 1, 1]:
		scene.act_step(step)
		var guard := 0
		var n := 0
		while scene.is_busy() and guard < 300:
			await process_frame
			guard += 1
			n += 1
			var pose := "laufen"
			match str(spr.animation):
				"jump", "land":
					pose = "springen"
				"fall":
					pose = "fallen"
			if pose != "laufen" or n % 2 == 0:
				await _snap_pose(pose)

func _save(name: String, r := Rect2i(0, 0, 0, 0)) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if r.size.x > 0:
		img = img.get_region(r)
	img.save_png(ProjectSettings.globalize_path(out_dir + "/" + name))

func _setup_view(zoom_: float, foot := Vector2(360, 700)) -> void:
	scene.world.scale = Vector2(zoom_, zoom_)
	scene.world.position += foot - scene.player_sprite.to_global(Vector2(0, 48))

func _echo() -> void:
	_setup_view(1.1, Vector2(90, 700))
	var room: Node2D = scene.current_room()
	var ES: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	var cells := [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(6, 3), Vector2i(7, 3), Vector2i(8, 3)]
	var specs := [["spawn", 0], ["spawn", 2], ["spawn", 3], ["wet", 0], ["drying", 2], ["dry", 0]]
	for i in 6:
		var e = ES.make(1)
		e.position = room.grid.cell_center(cells[i])
		room._objects.add_child(e)
		e.settle(false)
		match specs[i][0]:
			"wet":
				e.settle(true)
				e.set_drops(2)
			"spawn":
				e.fig.animation = ES.A_SPAWN
				e.fig.stop()
				e.fig.frame = int(specs[i][1])
				e.fig.material = null
				e._apply_tint()
			"drying":
				e.fig.animation = ES.A_DRYING
				e.fig.stop()
				e.fig.frame = int(specs[i][1])
				e._apply_tint()
	await create_timer(0.5).timeout
	await _save("echo_" + skin + ".png", Rect2i(0, 560, 720, 200))

func _tinte() -> void:
	_setup_view(2.4, Vector2(200, 700))
	var ink: Node = root.get_node("Ink")
	ink.budget = 4
	var n := 0
	for spent in [0, 2, 3, 4]:
		ink.report(spent)
		await create_timer(0.5).timeout
		await _save("tinte_%d_%s.png" % [spent, skin], Rect2i(60, 480, 300, 260))
		n += 1

func _menues() -> void:
	var SKm: GDScript = load("res://scripts/universally/skins.gd")
	gs.progress = {}
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs.unlocks_seen = {}
	gs.notes = {"seq:welt3": true}
	gs.skins_shown = {}
	root.borderless = true
	DisplayServer.window_set_position(Vector2i(10, 10))
	root.size = Vector2i(720, 1280)
	if modus == "karten":
		for w in range(1, 3):
			gs.unlocks_seen[str(w)] = true
			var ids: Array = LC.ids_for_world(w)
			for k in ids.size():
				if w == 1 or k < 3:
					gs.progress[ids[k]] = {"done": true, "thrifty": k % 2 == 0, "drop": k % 3 == 0}
		gs.map_pos = {"world": 1, "level": "w01_04"}
		var WMc: GDScript = load("res://scripts/ui/world_map.gd")
		WMc.set("open_overview", true)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await create_timer(1.6).timeout
		await _save("karte_welten_" + skin + ".png")
		WMc.set("open_overview", false)
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await create_timer(1.6).timeout
		await _save("karte_welt1_" + skin + ".png")
	elif modus == "auswahl":
		var mode2 := out_dir.get_file()
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await create_timer(2.0).timeout
		var sc := current_scene
		var list: ScrollContainer = sc.get("list")
		if list != null:
			list.scroll_vertical = 100000
		await create_timer(1.2).timeout
		await _save("skinauswahl_" + ("frei" if SKm.get("all_free") else "gesperrt") + ".png")
	elif modus == "reveal":
		var SRc: GDScript = load("res://scripts/ui/skin_reveal.gd")
		var holder := Control.new()
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(holder)
		var bg := ColorRect.new()
		bg.color = Color(0.93, 0.9, 0.84)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(bg)
		var box := VBoxContainer.new()
		box.position = Vector2(110, 300)
		box.custom_minimum_size = Vector2(500, 500)
		holder.add_child(box)
		var rv = SRc.new()
		rv.hero_height = 190.0
		var ids2: Array[String] = ["katze"]
		rv.setup(ids2, "schwarz")
		box.add_child(rv)
		rv.run(0.2)
		for t in [0.9, 2.2, 4.0]:
			await create_timer(float(t)).timeout
			await _save("karte_neuer_skin_%.1f.png" % float(t), Rect2i(60, 250, 600, 700))
	elif modus == "rand":
		# Eigene Tinte auf der Karte: Rand mit Blatt, daneben der alte Rand (ohne Blatt)
		var ISPc: GDScript = load("res://scripts/ui/inky_sprite.gd")
		var WMr: GDScript = load("res://scripts/ui/world_map.gd")
		var bg2 := ColorRect.new()
		bg2.color = Color(0.45, 0.4, 0.34)
		bg2.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(bg2)
		var x := 130.0
		for old in [true, false]:
			var spr: AnimatedSprite2D = ISPc.call("build", 300.0, "tusche")
			WMr.call("_outline", spr)
			spr.position = Vector2(x, 520)
			root.add_child(spr)
			x += 290.0
			await create_timer(0.4).timeout
			if old:
				var rim := spr.get_node("Rim")
				rim.set_process(false)
				((rim.get_node("Koerper") as AnimatedSprite2D).material as ShaderMaterial).set_shader_parameter("tip", SKm.get("NO_TIP"))
				await create_timer(0.2).timeout
		await _save("rand_tinte_vorher_nachher.png", Rect2i(0, 200, 720, 400))
