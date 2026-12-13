extends SceneTree

## Lauf S1, Strang 3: Belegbilder der Skins Origami, Brief, Tusche, Morgenlicht (nur mit Fenster).
##   godot --path game --script res://../tools/dev/papier_skins_shot.gd -- <modus> [<skin> ...]
## Modi:
##   --anims   je Skin und Animation eine Reihe mit allen Bildern (idle, run, jump, fall,
##             land, throw, suck, death), rechts gespiegelt (zweite Reihe: Blick nach links)
##             -> docs/screenshots/s1/<skin>/<skin>_alle_bilder.png
##   --welten  je Skin Inky in allen fünf Welten, bei Blässe 1,0 und 0,4, dazu die Merkmale
##             (angesengt, nasser Umhang, Träne) -> docs/screenshots/s1/welten/<skin>_welten.png
## Kikis Spielstand bleibt unberührt (eigener save_path; setze APPDATA wie in s1_shot.gd).

const ROOM := "# name: S1\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const ANIMS := ["idle", "run", "jump", "fall", "land", "throw", "suck", "death"]
const COUNTS := {"idle": 10, "run": 10, "jump": 8, "fall": 8, "land": 6, "throw": 10, "suck": 8, "death": 8}
const TILE := 190

var gs: Node
var skins_cls: GDScript
var cls: GDScript
var zoom := 2.6

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s1-shot-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	skins_cls = load("res://scripts/universally/skins.gd")
	skins_cls.set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	var mode := "--anims"
	var ids: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--"):
			mode = a
		else:
			ids.append(a)
	if ids.is_empty():
		ids = ["origami", "brief", "tusche", "morgenlicht"]
	for id: String in ids:
		if mode == "--anims":
			await shoot_anims(id)
		elif mode == "--welten":
			await shoot_worlds(id)
	quit(0)

func open_level(id: String, world := 1) -> void:
	gs.settings["skin"] = id
	var path := ProjectSettings.globalize_path("res://../build/s1-shot-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var scene: Node = current_scene
	scene.hud.visible = false
	scene.world.scale = Vector2(zoom, zoom)
	var spr: AnimatedSprite2D = scene.player_sprite
	var foot: Vector2 = spr.to_global(Vector2(0, 46))
	scene.world.position += Vector2(360, 700) - foot

func grab() -> Image:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	return img.get_region(Rect2i(360 - TILE / 2, 700 - TILE + 50, TILE, TILE))

func shoot_anims(id: String) -> void:
	await open_level(id)
	await create_timer(0.6).timeout
	var rows := 2
	var cols := 10
	var sheet := Image.create(TILE * cols, TILE * ANIMS.size() * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.96, 0.94, 0.89))
	var spr: AnimatedSprite2D = current_scene.player_sprite
	for row in rows:
		for ai in ANIMS.size():
			var an: String = ANIMS[ai]
			for fr in int(COUNTS[an]):
				if an == "land" and fr == 0:
					continue
				current_scene.play_anim(an)
				spr.scale.x = absf(spr.scale.x) * (1.0 if row == 0 else -1.0)
				spr.set_frame_and_progress(fr, 0.0)
				spr.speed_scale = 0.0
				var t := await grab()
				t.convert(Image.FORMAT_RGBA8)
				sheet.blend_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(fr * TILE, (row * ANIMS.size() + ai) * TILE))
	var dir := ProjectSettings.globalize_path("res://../docs/screenshots/s1/%s/" % id)
	DirAccess.make_dir_recursive_absolute(dir)
	sheet.save_png(dir + id + "_alle_bilder.png")
	print("Bild: ", id, " alle Bilder")

func shoot_worlds(id: String) -> void:
	# Spalten: Welt 1 bis 5; Reihen: Blässe 1,0 und 0,4, je im Stand und im Lauf.
	var pallors := [1.0, 0.4]
	var poses := ["idle", "run"]
	var sheet := Image.create(TILE * 5, TILE * pallors.size() * poses.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.96, 0.94, 0.89))
	for w in 5:
		await open_level(id, w + 1)
		await create_timer(0.8).timeout
		var spr: AnimatedSprite2D = current_scene.player_sprite
		for pi in pallors.size():
			for qi in poses.size():
				current_scene.play_anim(poses[qi])
				spr.set_frame_and_progress(3, 0.0)
				spr.speed_scale = 0.0
				spr.modulate.a = pallors[pi]
				var t := await grab()
				t.convert(Image.FORMAT_RGBA8)
				sheet.blend_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(w * TILE, (pi * poses.size() + qi) * TILE))
	var dir := ProjectSettings.globalize_path("res://../docs/screenshots/s1/welten/")
	DirAccess.make_dir_recursive_absolute(dir)
	sheet.save_png(dir + id + "_welten.png")
	print("Bild: ", id, " Welten")
