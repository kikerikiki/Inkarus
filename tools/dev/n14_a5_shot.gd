extends SceneTree

## Lauf N14, A5: Belegbilder 9:16 (1080 x 1920), JPG q88, vom Export-Paket.
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABSOLUTER Pfad>/tools/dev/n14_a5_shot.gd -- --out=<Ordner>
## Bilder: weg_halb, siegel_stempel, voegel_k13_2s/5s/8s, voegel_k11 (Vögel bei 2 s und 5 s im Flug).

const SIZE := Vector2i(1080, 1920)
var out := ""
var gs: Node
var scene: Node
var MB: GDScript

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
	MB.set("test_k", k)
	gs.wipe()
	unlock_others()
	gs.map_pos = {"world": 5, "level": "w05_%02d" % clampi(k + 1, 1, 13)}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.8)
	scene = current_scene

func hide_ui(on: bool) -> void:
	for c in scene.get_children():
		if c != scene.scroll and c is CanvasItem and not (c is Node2D and false):
			c.visible = not on

func bird_shot(name: String, t: float, top_px: float) -> void:
	var bd = scene.canvas.berg.birds
	bd.set_process(false)
	bd.clock = t
	bd.queue_redraw()
	scene.scroll.scroll_vertical = top_px
	await wait(0.4)
	save_jpg(await grab(), name)
	hide_ui(true)
	await wait(0.2)
	save_jpg(await grab(), name + "_frei")
	hide_ui(false)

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
	MB = load("res://scripts/ui/map_berg.gd")
	gs = root.get_node("GameState")
	gs.save_path = "user://n14_a5_shot.save"
	gs.settings["reduce_motion"] = false
	root.size = SIZE
	await open_k(13)
	for t in [2.0, 5.0, 8.0]:
		await bird_shot("voegel_k13_%ds" % int(t), t, 0.0)
	await open_k(11)
	await bird_shot("voegel_k11_2s", 2.0, 0.0)
	await bird_shot("voegel_k11_5s", 5.0, 0.0)
	# Weg halb und Siegel: echter Ablauf, dann die Zeit anhalten.
	MB.set("test_k", -1)
	gs.wipe()
	gs.settings["reduce_motion"] = false
	unlock_others()
	for i in 5:
		gs.progress["w05_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": false, "room": 0}
	gs.map_pos = {"world": 5, "level": "w05_05"}
	load("res://scripts/ui/world_map.gd").set("pending_result", {"id": "w05_05", "before": [false, false, false]})
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await process_frame
		var sc := current_scene
		if sc != null and "canvas" in sc and sc.canvas != null and sc.canvas.berg != null and sc.canvas.berg.reveal_running():
			scene = sc
			break
	var bg = scene.canvas.berg
	bg._reveal_tween.kill()
	bg.weg_p = 0.5
	bg.stamp_p = 0.0
	bg._redraw_canvas()
	await wait(0.4)
	save_jpg(await grab(), "weg_halb")
	bg.weg_p = 0.25
	bg._redraw_canvas()
	await wait(0.2)
	save_jpg(await grab(), "weg_viertel")
	bg.weg_p = 1.0
	bg.stamp_p = 0.6
	bg._redraw_canvas()
	await wait(0.4)
	save_jpg(await grab(), "siegel_stempel")
	bg.stamp_p = 1.0
	bg.weg_p = 1.0
	bg._end_reveal()
	await wait(0.6)
	save_jpg(await grab(), "siegel_fertig")
	quit()
