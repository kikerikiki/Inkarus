extends SceneTree

## Lauf N8, Strang R: Bildzeit eines großen Raums mit gebackenem Rand und mit laufendem Rand-Shader (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n8\r\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n8_r_perf.gd -- <Ausgabedatei.txt> <raum> [<raum> ...]
## Je Raum zwei Läufe (gebacken, live), je 300 Bilder nach 1,5 s Einschwingen, VSync aus. Gemessen werden die
## GPU-Zeit des Hauptfensters (RenderingServer.viewport_get_measured_render_time_gpu), die CPU-Zeit
## (…_cpu) und die Wanduhr je Bild. <raum>: z. B. w02_12_01.
const FRAMES := 300

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_path := ProjectSettings.globalize_path(args[0])
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n8-r-perf.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var WP: GDScript = load("res://scripts/puzzle/wall_painter.gd")
	root.size = Vector2i(1080, 1920)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var lines: Array[String] = []
	lines.append("Bildzeit am PC (%s), Fenster %s, VSync aus, je %d Bilder" % [RenderingServer.get_video_adapter_name(), str(root.size), FRAMES])
	for i in range(1, args.size()):
		var room_id: String = args[i]
		var parts := room_id.split("_")
		var lid := "%s_%s" % [parts[0], parts[1]]
		for mode in ["gebacken", "live"]:
			WP.set("rim_live", mode == "live")
			cls.next_level_path = cat.path_for(lid)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await process_frame
			await wait(1.5)
			var sc = current_scene
			var room = sc.current_room()
			var gpu := 0.0
			var cpu := 0.0
			var t0 := Time.get_ticks_usec()
			for f in FRAMES:
				await process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			var wall := float(Time.get_ticks_usec() - t0) / 1000.0 / FRAMES
			var cells: int = room.data.cols * room.data.rows
			lines.append("%s (%dx%d Zellen, Zoom %.2f, Backtextur %s): %s: GPU %.3f ms, CPU %.3f ms, Wanduhr %.3f ms je Bild (%.0f Bilder/s)" % [
				room_id, room.data.cols, room.data.rows, room.zoom, str(room.wall_painter._rim_vp.size), mode,
				gpu / FRAMES, cpu / FRAMES, wall, 1000.0 / wall])
	WP.set("rim_live", false)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	for l in lines:
		print(l)
		f.store_line(l)
	f.close()
	quit()
