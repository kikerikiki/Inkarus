extends SceneTree

## Lauf S1, Strang 4: Bilder des Skin-Wechsels (nur mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\s1\appdata_strang4"
##   godot --path game --script res://../tools/dev/skin_change_shot.gd -- <Modus> [Argumente]
## Modi:
##   steps <von> <nach> [<Name>]   fünf Schritte nebeneinander -> docs/screenshots/s1/wechsel/<Name>.png
##   frames <von> <nach> <Ordner>  Bildreihe (12 B/s) für ein GIF -> <Ordner>/NNN.png
##   select                        Skin-Auswahl vor, während, nach dem Wechsel
##   win                           Siegbildschirm mit neuem Skin (null, ein, zwei)
##   frog                          Wechsel in den Frosch (sobald es den Froschkopf gibt)
##   wingif <n> <Ordner>           Siegbildschirm mit n neuen Skins als Bildreihe (12 B/s, Ausschnitt
##                                 der Karte) -> <Ordner>/NNN.png; GIF daraus: tools/dev/frames_to_gif.py
## `--out=res://../docs/screenshots/s2/a2/` setzt den Ordner der Bilder (Standard: s1/wechsel/).
## Der Skin gilt ohne Sterne als frei (Skins.all_free); Kikis Spielstand wird nicht angefasst
## (eigener save_path, eigenes APPDATA).

const OUT_DEFAULT := "res://../docs/screenshots/s1/wechsel/"
var OUT := OUT_DEFAULT      # `--out=<Ordner>` (res://-Pfad) ändert das Ziel (Lauf S2: s2/a2/)
const BG := Color(0.965, 0.945, 0.898)
const H := 260.0

var gs: Node
var stage: Control

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://skinchange_shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			OUT = a.substr(6)
		else:
			args.append(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var mode: String = args[0] if args.size() > 0 else "steps"
	var skins_cls: GDScript = load("res://scripts/universally/skins.gd")
	skins_cls.set("all_free", true)
	match mode:
		"steps":
			await shoot_steps(args[1], args[2], args[3] if args.size() > 3 else "schritte_%s_%s" % [args[1], args[2]])
		"frames":
			await shoot_frames(args[1], args[2], args[3])
		"select":
			skins_cls.set("all_free", false)
			await shoot_select()
		"win":
			skins_cls.set("all_free", false)
			await shoot_win(int(args[1]) if args.size() > 1 else 1)
		"wingif":
			skins_cls.set("all_free", false)
			await shoot_win_gif(int(args[1]), args[2])
		"frog":
			await shoot_steps("schwarz", "frosch", "frosch")
	quit(0)

## Bühne mit Papier und einem SkinChange (feste Uhr), `from` wird gehalten.
func make_stage(from: String) -> Node2D:
	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(stage)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(bg)
	var c: Node2D = load("res://scripts/ui/skin_change.gd").new()
	c.height = H
	c.manual = true
	c.position = Vector2(360.0, 900.0)
	stage.add_child(c)
	c.hold(from)
	await create_timer(1.2).timeout
	return c

func grab(rect: Rect2i) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image().get_region(rect)
	img.convert(Image.FORMAT_RGBA8)
	return img

## Startet den Wechsel und wartet, bis er läuft; Rückgabe: Dauer der Vorbereitung (ms).
func start(c: Node2D, to: String) -> float:
	var t0 := Time.get_ticks_msec()
	c.change_to(to)
	while not c.running and c.preparing:
		await process_frame
	return float(Time.get_ticks_msec() - t0)

func shoot_steps(from: String, to: String, out_name: String) -> void:
	var c: Node2D = await make_stage(from)
	var ms := await start(c, to)
	print("Vorbereitung ", ms, " ms, Kontur ", c.stat_points, " Punkte, Rechnen ",
		c.stat_compute_usec / 1000.0, " ms, größte Scheibe ", c.stat_slice_max_usec / 1000.0, " ms")
	# acht Zeitpunkte wie auf dem Kontaktbogen der Regie: 4 Radieren/Leer, 4 Umriss/Füllen/Fertig
	var times := [0.0, 0.3, 0.55, 0.85, 1.35, 1.8, 2.15, 2.75]
	var rect := Rect2i(360 - 250, 900 - int(H * 1.5), 500, int(H * 1.7))
	var tiles: Array[Image] = []
	for t: float in times:
		c.seek(t)
		tiles.append(await grab(rect))
	var sheet := Image.create(rect.size.x * 4, rect.size.y * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(BG)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(Vector2i.ZERO, rect.size), Vector2i((i % 4) * rect.size.x, (i / 4) * rect.size.y))
	sheet.save_png(ProjectSettings.globalize_path(OUT + out_name + ".png"))
	print("Bild: ", out_name)

func shoot_frames(from: String, to: String, folder: String) -> void:
	var c: Node2D = await make_stage(from)
	await start(c, to)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var rect := Rect2i(360 - 250, 900 - int(H * 1.5), 500, int(H * 1.7))
	var n := 0
	var t := 0.0
	while t <= 3.0 + 0.45:
		if c.running:
			c.seek(minf(t, 3.0 - 0.001))
		var img := await grab(rect)
		img.save_png(ProjectSettings.globalize_path(folder + "/%03d.png" % n))
		n += 1
		t += 1.0 / 12.0
	print("Bilder: ", n)

const ROOM := "# name: S1\n# par: 1\n# ink: 3\n##########\n#........#\n#........#\n#S......E#\n##########\n"

func stars(n: int) -> void:
	gs.progress = {}
	for i in n / 3:
		gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
	gs.skins_shown = {}

func save_full(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))

func combine(names: Array, out_name: String) -> void:
	var imgs: Array[Image] = []
	for n: String in names:
		var im := Image.load_from_file(ProjectSettings.globalize_path(OUT + n + ".png"))
		im.convert(Image.FORMAT_RGBA8)
		im.resize(int(im.get_width() * 0.6), int(im.get_height() * 0.6), Image.INTERPOLATE_LANCZOS)
		imgs.append(im)
	var w := imgs[0].get_width()
	var sheet := Image.create(w * imgs.size() + 8 * (imgs.size() - 1), imgs[0].get_height(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.3, 0.3, 0.3))
	for i in imgs.size():
		sheet.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, imgs[i].get_size()), Vector2i(i * (w + 8), 0))
	sheet.save_png(ProjectSettings.globalize_path(OUT + out_name + ".png"))
	for n: String in names:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + n + ".png"))

## Skin-Auswahl: vor dem Wechsel, im Radieren, im Umriss, im Füllen, danach.
func shoot_select() -> void:
	stars(120)
	gs.settings["skin"] = "schwarz"
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await create_timer(2.0).timeout
	await save_full("_a")
	var scene: Node = current_scene
	scene._on_chosen("regen")
	await create_timer(0.55).timeout
	await save_full("_b")
	await create_timer(0.95).timeout
	await save_full("_c")
	await create_timer(0.85).timeout
	await save_full("_d")
	await create_timer(1.9).timeout
	await save_full("_e")
	print("gespeichert: ", gs.settings["skin"])
	combine(["_a", "_b", "_c", "_d", "_e"], "auswahl_wechsel")

## Siegbildschirm mit `count` neuen Skins.
func shoot_win(count: int) -> void:
	stars(15 * count if count > 0 else 0)
	gs.settings["skin"] = "schwarz"
	var path := ProjectSettings.globalize_path("user://skinchange_room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var scene: Node = current_scene
	scene.hud.show_level_end("Fetzen", [true, false, true] as Array[bool], [true, false, true] as Array[bool], true, false, "", false)
	var names := []
	for i in 6:
		await create_timer(0.55 if i < 5 else 1.0).timeout
		var n := "_w%d" % i
		await save_full(n)
		names.append(n)
	print("Bilder: Siegbildschirm mit ", count, " neuem Skin")
	combine(names, "sieg_%d" % count)

## Siegbildschirm mit `count` neuen Skins als Bildreihe: der Ausschnitt um die Karte,
## bis alle Wechsel durch sind. Die Uhr läuft echt (die Wechsel laufen von selbst).
func shoot_win_gif(count: int, folder: String) -> void:
	stars(15 * count)
	gs.settings["skin"] = "schwarz"
	var path := ProjectSettings.globalize_path("user://skinchange_room.txt")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(ROOM)
	f.close()
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 1)
	cls.set("next_level_path", path)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.0).timeout
	var scene: Node = current_scene
	scene.hud.show_level_end("Fetzen", [true, false, true] as Array[bool], [true, false, true] as Array[bool], true, false, "", false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await process_frame
	await process_frame
	var card: Control = scene.hud.win_overlay.find_child("EndCard", true, false)
	var r := card.get_global_rect().grow(30.0)
	var rect := Rect2i(Vector2i(maxi(0, int(r.position.x)), maxi(0, int(r.position.y))), Vector2i(mini(720, int(r.size.x)), mini(1280, int(r.size.y))))
	var rv: Node = scene.hud.win_overlay.find_child("SkinReveal", true, false)
	var done := [false]
	if rv != null:
		rv.finished.connect(func() -> void: done[0] = true)
	var n := 0
	var tail := 0
	var t0 := Time.get_ticks_msec()
	while tail < 10 and n < 400:
		var img: Image = await grab(rect)
		img.save_png(ProjectSettings.globalize_path(folder + "/%03d.png" % n))
		n += 1
		if done[0]:
			tail += 1
		# 12 Bilder je Sekunde der echten Uhr
		var due := t0 + int(float(n) * 1000.0 / 12.0)
		while Time.get_ticks_msec() < due:
			await process_frame
	print("Bilder: ", n, ", Skin getragen: ", gs.settings["skin"])
