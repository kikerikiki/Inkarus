extends SceneTree

## Lauf N3, Strang C: Zeit pro Bild mit vielen Echos (Fenster nötig).
##   godot --path game --script res://../tools/dev/n3_echo_perf.gd -- --skin=asche --n=30 --modus=gebacken|alt|live
## modus: gebacken = Stand N3 (Echos als gebackene Bilder), alt = Stand davor (Tinten-Material auf den Vorlagen),
##        live = Gegenprobe: der Skin-Shader zeichnet jedes Echo laufend (so wurde es NICHT gebaut).
## Gemessen werden GPU- und CPU-Zeit des Hauptfensters über 240 Bilder (nach 60 Bildern Einlaufen), in Millisekunden.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n3-c-perf.save"
	gs.progress = {}
	var skin := "asche"
	var n := 30
	var modus := "gebacken"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--skin="): skin = a.substr(7)
		elif a.begins_with("--n="): n = int(a.substr(4))
		elif a.begins_with("--modus="): modus = a.substr(8)
	var SK: GDScript = load("res://scripts/universally/skins.gd")
	SK.set("all_free", true)
	gs.settings["skin"] = skin
	var ES: GDScript = load("res://scripts/puzzle/echo_sprite.gd")
	root.size = Vector2i(720, 1280)
	var bg := ColorRect.new()
	bg.color = Color("f0f0ee")
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var holder := Node2D.new()
	root.add_child(holder)
	var cols := 10
	for i in n:
		var e: Node2D = ES.make(1)
		e.position = Vector2(40 + (i % cols) * 66, 120 + (i / cols) * 90)
		holder.add_child(e)
		e.settle(i % 4 == 0)
		if modus == "alt":
			e.fig.sprite_frames = ES.frames()
			e.fig.material = SK.echo_material(skin, 1.0 if i % 4 == 0 else 0.0)
		elif modus == "live":
			e.fig.sprite_frames = ES.frames()
			e.fig.material = SK.body_material(skin)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in 60:
		await process_frame
	var gpu := 0.0
	var cpu := 0.0
	var frames := 240
	var t0 := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	var wall := float(Time.get_ticks_usec() - t0) / 1000.0 / float(frames)
	print("PERF skin=%s modus=%s n=%d  GPU %.3f ms  CPU %.3f ms  Bild %.2f ms" % [skin, modus, n, gpu / frames, cpu / frames, wall])
	quit(0)
