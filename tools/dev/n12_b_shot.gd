extends "res://../tools/dev/n12_b_view_test.gd"

## Lauf N12, Strang B: Belegbilder, 9:16 (1080 x 1920) als JPG q88; Animationen als EIN Bild mit drei Phasen
## nebeneinander (je auf 540 x 960 verkleinert, zusammen 1620 x 960).
##   export APPDATA="C:\dev\Inkarus\build\n12\b\appdata"; export INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n12_b_shot.gd -- --out=<ABSOLUTER Ordner> [--teil=1..5]

const SIZE := Vector2i(1080, 1920)
var out := ""

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func save_jpg(img: Image, name: String) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name, " ", img.get_size())

## Drei Phasen nebeneinander auf 1620 x 960.
func triple(a: Image, b: Image, c: Image, name: String) -> void:
	var img := Image.create(1620, 960, false, Image.FORMAT_RGB8)
	var i := 0
	for p: Image in [a, b, c]:
		var q := p.duplicate()
		q.convert(Image.FORMAT_RGB8)
		q.resize(540, 960, Image.INTERPOLATE_LANCZOS)
		img.blit_rect(q, Rect2i(0, 0, 540, 960), Vector2i(i * 540, 0))
		i += 1
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("Bild ", name)

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--teil="):
			teil = int(a.substr(7))
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	prepare("n12_b_shot")
	root.size = SIZE
	if teil == 0 or teil == 1:
		await shot_radiergummi()
	if teil == 0 or teil == 3:
		await shot_rolle()
	if teil == 0 or teil == 2:
		await shot_zeichnungen()
	if teil == 0 or teil == 4:
		await shot_raumwechsel()
	if teil == 0 or teil == 5:
		await shot_waage()
	quit()

func shot_radiergummi() -> void:
	await open_real("w01_06_01")
	scene.hud.hide_notes()
	scene.hud.set_tip("")
	var xs := find_all("x")
	var base := await grab()
	scene.act_throw(xs[0])
	var fx: Node = null
	for i in 400:
		await process_frame
		var l := eraser_fxs()
		if not l.is_empty():
			fx = l[0]
			break
	var ph1 := await grab()
	await wait(0.03)
	var ph2 := await grab()
	await wait(0.55)
	var ph3 := await grab()
	triple(ph1, ph2, ph3, "radiergummi_drei_phasen")
	save_jpg(base, "radiergummi_raum_vorher")

## Raumwechsel Welt 2: Level w02_01 ganz öffnen, die Lösung von Raum 1 vorspielen, bei der letzten Aktion die
## Phasen aufnehmen (zufahren, Stäbe berühren sich, wieder offen mit dem neuen Raum).
func shot_raumwechsel() -> void:
	gs.notes = {}
	cls.set("theme_override_world", 0)
	cls.next_level_path = load("res://scripts/puzzle/level_catalog.gd").path_for("w02_01")
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	await settle()
	var acts: Array = solutions["w02_01_01"]["actions"]
	for i in acts.size() - 1:
		await act(acts[i])
	var last: Array = acts[acts.size() - 1]
	var marks := [0.0, 0.14, 0.3, 0.4, 0.55]
	var imgs: Array = []
	match last[0]:
		"m": scene.act_step(int(last[1]))
		"t": scene.act_throw(cell_of(last[1]))
		"s": scene.act_suck(cell_of(last[1]))
		"c": scene.act_walk([["c", int(last[1])]])
	var t0 := Time.get_ticks_msec()
	var run := 0.0
	var started := false
	for i in 600:
		await process_frame
		if not started and scene._transitioning:
			started = true
			t0 = Time.get_ticks_msec()
			run = 0.0
		if started:
			run += root.get_process_delta_time()
			if not marks.is_empty() and run >= marks[0]:
				marks.pop_front()
				var img := await grab()
				imgs.append(img)
				Engine.time_scale = 0.0
				await process_frame
				Engine.time_scale = 1.0
		if marks.is_empty():
			break
	print("Raumwechsel Bilder: ", imgs.size())
	if imgs.size() >= 3:
		triple(imgs[0], imgs[2], imgs[imgs.size() - 1], "raumwechsel_welt2_drei_phasen")
		for j in imgs.size():
			save_jpg(imgs[j], "raumwechsel_welt2_phase_%d" % j)

func shot_rolle() -> void:
	await open_real("w02_12_01")
	scene.hud.hide_notes()
	await wait(0.5)
	save_jpg(await grab(), "rolle_im_raum")

## Waage: w02_05_01, eine Aktion vorher, dann der Wurf auf die Schale; Phasen: Echo fliegt, Waage kippt, Ruhe.
func shot_waage() -> void:
	await open_real("w02_05_01")
	scene.hud.hide_notes()
	var acts: Array = solutions["w02_05_01"]["actions"]
	await act(acts[0])
	var a: Array = acts[1]
	var t0 := Time.get_ticks_msec()
	scene.act_throw(cell_of(a[1]))
	var imgs: Array = []
	var marks := [0.25, 0.55, 1.3]
	var run := 0.0
	while not marks.is_empty():
		await process_frame
		run = float(Time.get_ticks_msec() - t0) / 1000.0
		if run >= marks[0]:
			marks.pop_front()
			imgs.append(await grab())
	triple(imgs[0], imgs[1], imgs[2], "waage_drei_phasen")

## Fünf Seiten im Raum, vorher (Original aus _archive) und nachher nebeneinander (2160 x 1920).
func shot_zeichnungen() -> void:
	for n: String in ["01", "04", "05", "08", "09"]:
		cls.next_level_path = "res://levels/w01_%s.level" % n
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		scene = current_scene
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		await wait(0.5)
		var dr = scene.backdrop.drawing
		print("Seite ", n, " Zeichnung im Raum: ", dr != null)
		if dr == null:
			continue
		dr.visible = false
		await wait(0.2)
		var none := await grab()
		dr.visible = true
		await wait(0.2)
		var after := await grab()
		var orig := Image.load_from_file(ProjectSettings.globalize_path(
			"res://textures/_archive/zeichnung_original/zeichnung_%s.webp" % n))
		dr.tex = ImageTexture.create_from_image(orig)
		dr.queue_redraw()
		await wait(0.3)
		var before := await grab()
		print("Strichanteil Seite ", n, " im Raum: vorher %.2f %%, nachher %.2f %%" % [_share(none, before), _share(none, after)])
		var pair := Image.create(2160, 1920, false, Image.FORMAT_RGB8)
		before.convert(Image.FORMAT_RGB8)
		after.convert(Image.FORMAT_RGB8)
		pair.blit_rect(before, Rect2i(0, 0, 1080, 1920), Vector2i(0, 0))
		pair.blit_rect(after, Rect2i(0, 0, 1080, 1920), Vector2i(1080, 0))
		save_jpg(pair, "zeichnung_%s_im_raum_vorher_nachher" % n)

## Anteil der Bildpunkte (in Prozent), die sich durch die Zeichnung sichtbar (Unterschied > 10 von 255) ändern.
func _share(a: Image, b: Image) -> float:
	var n := 0
	var tot := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			tot += 1
			var c := a.get_pixel(x, y)
			var d := b.get_pixel(x, y)
			if maxf(absf(c.r - d.r), maxf(absf(c.g - d.g), absf(c.b - d.b))) > 10.0 / 255.0:
				n += 1
	return 100.0 * float(n) / float(tot)
