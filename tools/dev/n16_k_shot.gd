extends SceneTree

## Lauf N16, Strang k: Belegbilder 9:16 (1080 x 1920), JPG q88, vom Export-Paket.
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABSOLUTER Pfad>/tools/dev/n16_k_shot.gd -- --out=<Ordner> --tag=nachher
## Läuft auch gegen den Stand davor (--tag=vorher): benutzt nur, was beide haben.

var out := ""
var tag := "nachher"
var gs: Node
var scene: Node

func _init() -> void:
	_run()

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img

func save(img: Image, name: String) -> void:
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func solve(id: String) -> void:
	gs.progress[id] = {"done": true, "thrifty": true, "drop": false, "room": 0}

func open_map(level: String) -> void:
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	while current_scene == null or not ("canvas" in current_scene) or current_scene.canvas == null or current_scene.canvas.berg == null:
		await process_frame
	scene = current_scene
	await wait(0.6)
	while scene._busy_intro or scene.canvas.berg.is_composing() or scene.canvas.berg.reveal_running():
		await wait(0.1)
	await wait(0.5)

func _run() -> void:
	await process_frame
	root.size = Vector2i(1080, 1920)  # auch auf kleinen Monitoren 9:16
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--tag="):
			tag = a.substr(6)
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var LC: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	gs = root.get_node("GameState")
	gs.save_path = "user://n16_k_shot.save"
	gs.wipe()
	gs.settings["reduce_motion"] = false
	for w in [1, 2, 3, 4]:
		solve(LC.boss_of(w))
	var ids: PackedStringArray = LC.ids_for_world(5)
	for id in ids:
		solve(id)
	gs.secrets["5"] = true

	# C1: das fertige Bild, ganz oben, und der Ausschnitt um die Sonne
	await open_map("w05_05")
	scene.scroll.glide_to(0.0, 0.0)
	scene.canvas.berg.birds.visible = false
	scene.start_panel.visible = false
	await wait(0.3)
	var img := await grab()
	save(img, "c1_auswahl_oben_%s" % tag)
	var f: Transform2D = root.get_final_transform()
	var sk: float = scene.canvas.berg.sk
	var c: Vector2 = scene.canvas.global_position + Vector2(250, 700) * sk
	save(img.get_region(Rect2i(Rect2(f * (c - Vector2(230, 230) * sk), f.get_scale() * Vector2(460, 460) * sk))), "c1_sonne_ausschnitt_%s" % tag)

	# C1: die ganze Auswahl (ohne Kopfzeile und Leisten), aus Ausschnitten zusammengesetzt, halbe Größe
	scene.head.visible = false
	scene.bar.visible = false
	scene.inky.visible = false
	scene.current_id = ""        # ohne Inky stehen alle Nummern auf ihren Siegeln
	var full_h: int = int(round(3400.0 * scene.canvas.berg.sk * f.get_scale().y))
	var all := Image.create(1080, full_h, false, Image.FORMAT_RGB8)
	var view_h: float = root.get_visible_rect().size.y
	var y := 0.0
	while true:
		scene.scroll.glide_to(y, 0.0)
		await wait(0.3)
		var part := await grab()
		var at := int(round(scene.scroll.scroll_vertical * f.get_scale().y))
		all.blit_rect(part, Rect2i(0, 0, 1080, mini(part.get_height(), full_h - at)), Vector2i(0, at))
		if y >= scene.scroll.limit():
			break
		y = minf(y + view_h, scene.scroll.limit())
	all.resize(540, full_h / 2, Image.INTERPOLATE_LANCZOS)
	save(all, "c1_auswahl_ganz_%s" % tag)

	# D5: jeder Knoten mit Inky darauf
	var sheet: Image = null
	for n in ids.size():
		await open_map(ids[n])
		scene.canvas.berg.birds.visible = false
		scene.inky.pause()
		scene.inky.frame = 0
		await wait(0.2)
		img = await grab()
		var p: Vector2 = scene.canvas.global_position + scene.canvas.points[ids[n]]
		var crop := img.get_region(Rect2i(Rect2(f * (p - Vector2(65, 110)), f.get_scale() * Vector2(190, 170))))
		if sheet == null:
			sheet = Image.create(crop.get_width() * 5, crop.get_height() * 3, false, Image.FORMAT_RGB8)
			sheet.fill(Color.WHITE)
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(n % 5 * crop.get_width(), n / 5 * crop.get_height()))
		if n + 1 in [1, 5, 12, 13]:
			save(img, "d5_knoten_%02d_%s" % [n + 1, tag])
	save(sheet, "d5_alle_13_knoten_%s" % tag)
	quit(0)
