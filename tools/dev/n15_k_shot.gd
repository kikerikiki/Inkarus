extends SceneTree

## Lauf N15, Strang k: Belegbilder 9:16 (1080 x 1920), JPG q88, vom Export-Paket.
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABSOLUTER Pfad>/tools/dev/n15_k_shot.gd -- --out=<Ordner>

var out := ""
var gs: Node
var scene: Node
var MB: GDScript
var WM: GDScript

func _init() -> void:
	_run()

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func solve(id: String) -> void:
	gs.progress[id] = {"done": true, "thrifty": true, "drop": false, "room": 0}

func fresh_save(n: int) -> void:
	gs.wipe()
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	for w in [1, 2, 3, 4]:
		solve(catalog.boss_of(w))
	for i in n:
		solve("w05_%02d" % (i + 1))

func open_map(level: String) -> void:
	gs.map_pos = {"world": 5, "level": level}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	while current_scene == null or not ("canvas" in current_scene) or current_scene.canvas == null or current_scene.canvas.berg == null:
		await process_frame
	scene = current_scene

func idle() -> void:
	await wait(0.6)
	while scene._busy_intro or scene.canvas.berg.is_composing() or scene.canvas.berg.reveal_running():
		await wait(0.1)
	await wait(0.4)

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
	WM = load("res://scripts/ui/world_map.gd")
	gs = root.get_node("GameState")
	gs.save_path = "user://n15_k_shot.save"
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(1080, 1920)

	# Vögel mit Titelfeld: 1 s und 3 s nach dem Öffnen (so, wie man es sieht).
	for k in [11, 12]:
		fresh_save(k)
		await open_map("w05_%02d" % (k + 1) if k < 12 else "w05_12")
		var b = scene.canvas.berg
		while b.is_composing():
			await process_frame
		for t: float in [1.0, 3.0]:
			b.birds.set_process(false)
			b.birds.clock = t
			b.birds.queue_redraw()
			await wait(0.4)
			await shot("voegel_k%d_%ds" % [k, int(t)])

	# Nach w05_12: erstes Öffnen nach dem Finale (Übergang), dann fertig.
	fresh_save(12)
	gs.mark_note("berg:offen")
	await open_map("w05_12")
	while not scene.canvas.berg.moment_running:
		await process_frame
	await shot("w0512_uebergang_anfang")
	await wait(0.75)
	await shot("w0512_uebergang_mitte")
	await idle()
	await shot("w0512_danach")

	# Nach w05_13.
	gs.secrets["5"] = true
	solve("w05_13")
	WM.set("pending_result", {"id": "w05_13", "before": [false, false, false]})
	await open_map("w05_13")
	await wait(0.2)
	await shot("w0513_ankommen")
	await idle()
	await shot("w0513_danach")

	# Alter Spielstand (w05_12 geschafft, kein Merker): beim Öffnen.
	fresh_save(12)
	await open_map("w05_12")
	while scene.canvas.berg.is_composing():
		await process_frame
	await wait(0.15)
	await shot("alter_stand_beim_oeffnen")
	quit(0)
