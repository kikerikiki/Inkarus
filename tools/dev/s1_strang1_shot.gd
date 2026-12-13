extends SceneTree

## Lauf S1, Strang 1: Belegbilder für Bleistift, Radiert, Erste Skizze (nur mit Fenster).
##   godot --path game --script res://../tools/dev/s1_strang1_shot.gd -- [<id> ...] [--zoom1] [--bewegung]
## Je Skin entsteht in docs/screenshots/s1/strang1/:
##   <id>_welten.png   fünf Zeilen (Welt 1 bis 5) x drei Spalten (Deckkraft 1, 0,6, 0,4), Zoom 3
##   <id>_zoom1.png    Spielgröße (Zoom 1, Welt 1 und 4, drei Deckkräfte), 4fach vergrößert (nearest)
##   <id>_tod.png      (mit --tod) Ausblenden: Deckkraft 1, 0,5, 0,35, 0,25, 0,1, 0
##   <id>_bewegung.png (mit --bewegung) Laufen, Springen, Werfen, Saugen, Tod, Geschoss; je gespiegelt
## Kikis Spielstand bleibt unberührt (eigener save_path, eigenes APPDATA beim Aufruf).

const OUT := "res://../docs/screenshots/s1/strang1/"
const ROOM := "# name: S1\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"
const ALPHAS := [1.0, 0.6, 0.4]
const BG := Color(0.96, 0.94, 0.89)

var gs: Node
var cls: GDScript
var zoom := 3.0

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/s1-strang1-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	load("res://scripts/universally/skins.gd").set("all_free", true)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	root.size = Vector2i(720, 1280)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var ids: Array = []
	var z1 := false
	var motion := false
	var death := false
	for a: String in OS.get_cmdline_user_args():
		if a == "--zoom1":
			z1 = true
		elif a == "--bewegung":
			motion = true
		elif a == "--tod":
			death = true
		else:
			ids.append(a)
	if ids.is_empty():
		ids = ["bleistift", "radiert", "erste_skizze"]
	for id: String in ids:
		if z1:
			await sheet_zoom1(id)
		elif motion:
			await sheet_motion(id)
		elif death:
			await sheet_death(id)
		else:
			await sheet_worlds(id)
	quit(0)

func open_level(id: String, world: int, z: float) -> void:
	gs.settings["skin"] = id
	var path := ProjectSettings.globalize_path("res://../build/s1-strang1-room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	cls.set("theme_override_world", world)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var scene: Node = current_scene
	scene.hud.visible = false
	var spr: AnimatedSprite2D = scene.player_sprite
	scene.world.scale = Vector2(z, z)
	var foot: Vector2 = spr.to_global(Vector2(0, 46))
	scene.world.position += Vector2(360, 700) - foot
	await create_timer(1.0).timeout

func grab(w: int, h: int, up := 1) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r := Rect2i(360 - w / 2, 700 - h + 30, w, h)
	var t := img.get_region(r)
	if up > 1:
		t.resize(w * up, h * up, Image.INTERPOLATE_NEAREST)
	return t

func put(sheet: Image, t: Image, col: int, row: int) -> void:
	t.convert(Image.FORMAT_RGBA8)
	sheet.blend_rect(t, Rect2i(0, 0, t.get_width(), t.get_height()), Vector2i(col * t.get_width(), row * t.get_height()))

func set_alpha(a: float) -> void:
	current_scene.player_sprite.modulate.a = a
	await process_frame

func sheet_worlds(id: String) -> void:
	var tw := 220
	var th := 220
	var sheet := Image.create(tw * ALPHAS.size(), th * 5, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	for world in range(1, 6):
		await open_level(id, world, 3.0)
		for i in ALPHAS.size():
			await set_alpha(ALPHAS[i])
			put(sheet, await grab(tw, th), i, world - 1)
	sheet.save_png(ProjectSettings.globalize_path(OUT + id + "_welten.png"))
	print("Bild: ", id, " Welten")

func sheet_zoom1(id: String) -> void:
	var t := 90
	var up := 4
	var sheet := Image.create(t * up * ALPHAS.size(), t * up * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	var row := 0
	for world in [1, 4]:
		await open_level(id, world, 1.0)
		for i in ALPHAS.size():
			await set_alpha(ALPHAS[i])
			put(sheet, await grab(t, t, up), i, row)
		row += 1
	sheet.save_png(ProjectSettings.globalize_path(OUT + id + "_zoom1.png"))
	print("Bild: ", id, " Zoom 1")

func freeze(anim: String, frame: int) -> void:
	var spr: AnimatedSprite2D = current_scene.player_sprite
	current_scene.play_anim(anim)
	spr.set_frame_and_progress(frame, 0.0)
	spr.speed_scale = 0.0

func sheet_motion(id: String) -> void:
	var list := [["run", 2], ["run", 6], ["jump", 3], ["fall", 3], ["throw", 4], ["suck", 3], ["death", 2], ["ink_shot", 1]]
	var tw := 200
	var th := 200
	var sheet := Image.create(tw * list.size(), th * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	await open_level(id, 1, 3.0)
	for dir in [1, -1]:
		load("res://scripts/ui/inky_sprite.gd").call("face", current_scene.player_sprite, dir)
		for i in list.size():
			freeze(list[i][0], list[i][1])
			await create_timer(0.15).timeout
			put(sheet, await grab(tw, th), i, 0 if dir == 1 else 1)
	sheet.save_png(ProjectSettings.globalize_path(OUT + id + "_bewegung.png"))
	print("Bild: ", id, " Bewegung")

func sheet_death(id: String) -> void:
	var list := [1.0, 0.5, 0.35, 0.25, 0.1, 0.0]
	var tw := 200
	var th := 200
	var sheet := Image.create(tw * list.size(), th, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	await open_level(id, 1, 3.0)
	for i in list.size():
		await set_alpha(list[i])
		put(sheet, await grab(tw, th), i, 0)
	sheet.save_png(ProjectSettings.globalize_path(OUT + id + "_tod.png"))
	print("Bild: ", id, " Tod")
