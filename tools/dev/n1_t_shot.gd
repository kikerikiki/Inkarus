extends SceneTree

## Lauf N1, Strang T: Belege und Messungen für Titel und w01_12 (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n1\t\appdata"
##   godot --path game --script res://../tools/dev/n1_t_shot.gd -- <modus> [Ausgabeordner]
## titel   Schleife mit Text auf 9:16, 9:22, 3:4 (Standbilder)
## gif1    App-Start bis Schleife: Bilder nach <aus>/gif1/ (4 Bilder je Sekunde)
## gif2    Antippen im Intro springt in die Schleife: <aus>/gif2/
## sync    Messung Musikzeit gegen Videobild (Intro 10 s, Schleife Runde 1 und 5), mit und ohne Nachführen
## mess    Speicher und Ladezeit des Titels
## raum    w01_12 und ein anderer Welt-1-Raum auf 9:16, 9:22, 3:4
const SCALE := 1.2
const ASPECTS := [["9x16", Vector2i(360, 640)], ["9x22", Vector2i(360, 880)], ["3x4", Vector2i(480, 640)]]
const TITLE := "res://scenes/ui/title_screen.tscn"

var gs: Node
var out := ""

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String, width := 0) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if width > 0:
		img.resize(width, int(float(img.get_height()) * width / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.save_png(out + name + ".png")

func size_for(a: Array) -> void:
	root.size = Vector2i(Vector2(a[1]) * SCALE)

func open_title(fresh: bool) -> Node:
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", not fresh)
	change_scene_to_file(TITLE)
	await process_frame
	await process_frame
	return current_scene

func touch_at(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	out = ProjectSettings.globalize_path(args[1] if args.size() > 1 else "res://../build/n1/t/shots/")
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n1-t-shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	match mode:
		"titel":
			for a: Array in ASPECTS:
				size_for(a)
				var title := await open_title(false)
				await wait(3.5)
				await snap("titel_schleife_%s" % a[0])
				print("Bild: titel_schleife_", a[0], " Text alpha ", title.label.modulate.a, " Schrift ", title.label.get_theme_font_size("font_size"),
					" Zahnrad ", title.gear.get_global_rect())
		"gif1":
			out += "gif1/"
			DirAccess.make_dir_recursive_absolute(out)
			root.size = Vector2i(Vector2(360, 640) * SCALE)
			var title := await open_title(true)
			var t0 := Time.get_ticks_msec()
			var i := 0
			while is_instance_valid(title) and (title.state == 0 or title.clock - title.loop_started_at < 3.0):
				await snap("%03d" % i, 216)
				i += 1
				await wait(0.25 - 0.0)
				if Time.get_ticks_msec() - t0 > 45000:
					break
			print("gif1 Bilder: ", i, " Szene ", current_scene.name if current_scene else "-", ",", " in ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
		"gif2":
			out += "gif2/"
			DirAccess.make_dir_recursive_absolute(out)
			root.size = Vector2i(Vector2(360, 640) * SCALE)
			var title := await open_title(true)
			var i := 0
			var t0 := Time.get_ticks_msec()
			var tapped := false
			while Time.get_ticks_msec() - t0 < 16000:
				if not tapped and Time.get_ticks_msec() - t0 > 9000:
					tapped = true
					print("Antippen bei ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
					await touch_at(Vector2(180, 300) * SCALE)
				await snap("%03d" % i, 216)
				i += 1
				await wait(0.2)
			print("gif2 Bilder: ", i)
		"sync":
			await _sync(true)
			await _sync(false)
		"mess":
			await _mess()
		"raum":
			var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
			var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
			for a: Array in ASPECTS:
				size_for(a)
				for id: String in ["w01_12", "w01_06"]:
					gs.save_run(id, 0, true, false)
					cls.next_level_path = cat.path_for(id)
					change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
					await wait(1.8)
					current_scene.hud.set_tip("")
					await wait(0.3)
					await snap("raum_%s_%s" % [id, a[0]])
					print("Bild: raum_", id, "_", a[0])
	quit(0)

## Messung. `track`: mit Nachführen (wie im Spiel) oder ohne (natürliche Abweichung).
func _sync(track: bool) -> void:
	root.size = Vector2i(360, 640)
	var title := await open_title(true)
	title.track_enabled = track
	var tag := "mit Nachführen" if track else "ohne Nachführen"
	var res := {"intro 10 s": [], "Schleife Runde 1": [], "Schleife Runde 5": []}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 85000:
		await process_frame
		var mt: float = root.get_node("Music").story_time()
		if mt < 0.0:
			continue
		var vt: float = title.video_time()
		if vt < 0.0:
			continue
		if title.state == 0:
			if mt >= 9.5 and mt <= 10.5:
				res["intro 10 s"].append(vt - mt)
		else:
			var rel: float = title.loop_elapsed_music()
			if rel < 0.0:
				continue
			var expect := fposmod(mt - 26.2, 8.0)
			var d := fposmod(vt - expect + 4.0, 8.0) - 4.0
			var round_no := int(rel / 8.0) + 1
			if round_no == 1:
				res["Schleife Runde 1"].append(d)
			elif round_no == 5:
				res["Schleife Runde 5"].append(d)
		if title.state == 1 and title.loop_elapsed_music() > 8.0 * 5.0 + 4.0:
			break
	print("== Synchronität %s (Videozeit minus Musikzeit, s); Nachführungen: %d" % [tag, title.reseeks])
	for k: String in res:
		var arr: Array = res[k]
		if arr.is_empty():
			print("  %s: keine Messwerte" % k)
			continue
		var mx := 0.0
		var mean := 0.0
		for v: float in arr:
			mx = maxf(mx, absf(v))
			mean += v
		print("  %s: %d Werte, mittlere Abweichung %+.3f, größte |Abweichung| %.3f" % [k, arr.size(), mean / arr.size(), mx])

func _mess() -> void:
	root.size = Vector2i(360, 640)
	await process_frame
	var mem0 := OS.get_static_memory_usage()
	var tex0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var vid0 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", false)
	var t0 := Time.get_ticks_usec()
	change_scene_to_file(TITLE)
	await process_frame
	var title: Node = current_scene
	var t_ready := (Time.get_ticks_usec() - t0) / 1000.0
	var t_pic := -1.0
	while t_pic < 0.0 and (Time.get_ticks_usec() - t0) < 6000000:
		await process_frame
		if title.music_started:
			t_pic = (Time.get_ticks_usec() - t0) / 1000.0
	await wait(2.0)
	var mem1 := OS.get_static_memory_usage()
	var tex1 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var vid1 := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	print("Titel (Intro läuft): Szene bereit nach %.0f ms, erstes Videobild und Musikstart nach %.0f ms" % [t_ready, t_pic])
	print("Speicher statisch: %.1f MB vorher, %.1f MB mit Titel (+%.1f MB)" % [mem0 / 1048576.0, mem1 / 1048576.0, (mem1 - mem0) / 1048576.0])
	print("Texturspeicher: %.1f MB vorher, %.1f MB nachher; Videospeicher %.1f -> %.1f MB" % [tex0 / 1048576.0, tex1 / 1048576.0, vid0 / 1048576.0, vid1 / 1048576.0])
	await wait(26.0)
	var mem2 := OS.get_static_memory_usage()
	print("Speicher statisch in der Schleife (nach ~30 s): %.1f MB (+%.1f MB gegen vorher), Texturspeicher %.1f MB" % [
		mem2 / 1048576.0, (mem2 - mem0) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
