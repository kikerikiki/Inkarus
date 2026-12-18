extends SceneTree

## Lauf N12, Teil E: Belegbilder der Levelauswahl von Welt 5, 9:16 (1080 x 1920), JPG q88.
##   export APPDATA="C:\dev\Inkarus\build\n12\e\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n12_e_shot.gd -- --out=<ABSOLUTER Ordner>
## Bilder: k = 0, 1, 4, 8, 11, 13 am aktuellen Knoten, k = 13 ganz oben und ganz unten, der Moment (drei Phasen
## nebeneinander, je 1080 x 1920 verkleinert auf zusammen 1620 x 960).

const SIZE := Vector2i(1080, 1920)
var out := ""
var gs: Node
var scene: Node

func _init() -> void:
	_run()

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func save_jpg(img: Image, name: String) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func unlock_others() -> void:
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		var boss: String = catalog.boss_of(w)
		if boss != "" and not gs.progress.has(boss):
			gs.progress[boss] = {"done": true, "thrifty": false, "drop": false, "room": 0}

func open_k(k: int) -> void:
	var mb: GDScript = load("res://scripts/ui/map_berg.gd")
	mb.set("test_k", k)
	gs.wipe()
	unlock_others()
	gs.map_pos = {"world": 5, "level": "w05_%02d" % clampi(k + 1, 1, 13)}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.6)
	scene = current_scene

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = ProjectSettings.globalize_path("res://../build/n12/e/shot.save")
	gs.settings["reduce_motion"] = false
	root.size = SIZE
	for k in [0, 1, 4, 8, 11, 13]:
		await open_k(k)
		await wait(0.5)
		save_jpg(await grab(), "levelauswahl_k%02d" % k)
		print("Bild k=", k, " Rolle ", scene.scroll.scroll_vertical, " / ", scene.scroll.limit())
		if k == 4:
			scene.scroll.scroll_vertical = 0.0
			await wait(0.3)
			save_jpg(await grab(), "levelauswahl_k04_oben")
		if k == 13:
			scene.scroll.scroll_vertical = 0.0
			await wait(0.3)
			save_jpg(await grab(), "levelauswahl_k13_oben")
			scene.scroll.scroll_vertical = scene.scroll.limit()
			await wait(0.3)
			save_jpg(await grab(), "levelauswahl_k13_unten")
	# Der Moment: echter Spielstand (Level 1 bis 5 geschafft, das fünfte eben zum ersten Mal).
	load("res://scripts/ui/map_berg.gd").set("test_k", -1)
	gs.wipe()
	unlock_others()
	for i in 5:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	gs.map_pos = {"world": 5, "level": "w05_05"}
	load("res://scripts/ui/world_map.gd").set("pending_result", {"id": "w05_05", "before": [false, false, false]})
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	var phases: Array[Image] = []
	await wait(0.45)
	phases.append(await grab())
	await wait(0.95)
	phases.append(await grab())
	await wait(1.6)
	phases.append(await grab())
	var sheet := Image.create(1620, 960, false, Image.FORMAT_RGB8)
	for i in 3:
		var im: Image = phases[i]
		im.convert(Image.FORMAT_RGB8)
		im.resize(540, 960, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, 540, 960), Vector2i(540 * i, 0))
	sheet.save_jpg("%s/moment_drei_phasen.jpg" % out, 0.88)
	print("Moment gespielt: ", load("res://scripts/ui/map_berg.gd").get("moments_played"))
	quit()
