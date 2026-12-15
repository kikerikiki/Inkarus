extends SceneTree

## Lauf N2, Strang R: Belegbilder für Seite 13 (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n2\r\appdata"
##   godot --path game --script res://../tools/dev/n2_r_shot.gd -- <karte|zettel> [Ausgabeordner]
## karte: Levelkarte Welt 1 ganz unten mit sichtbarem Bonus (Seite 13 mit der "3.") auf 9:16 und 3:4.
## zettel: Raum von Level 13 mit Zettel und mit großer Seite (9:16, 9:22, 3:4).
## ende: Intro-Ende (Lauf N2): wann das Video endet, wann die Schleife übernimmt, Bildhelligkeit am Übergang.
const SCALE := 1.2
const ASPECTS := [["9x16", Vector2i(360, 640)], ["9x22", Vector2i(360, 880)], ["3x4", Vector2i(480, 640)]]

var gs: Node
var out := ""

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + name + ".png")
	print("Bild: ", name)

func progress() -> void:
	gs.progress = {}
	gs.notes = {}
	gs.pages = {}
	gs.map_pos = {}
	for i in range(1, 13):
		gs.complete_level("w01_%02d" % i, i % 3 != 0, i % 2 == 1)
	gs.secrets = {}
	gs.mark_secret(1)
	gs.set_map_pos(1, "w01_12")
	gs.settings["reduce_motion"] = false

func size_for(a: Array) -> void:
	root.size = Vector2i(Vector2(a[1]) * SCALE)

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	out = ProjectSettings.globalize_path(args[1] if args.size() > 1 else "res://../docs/screenshots/n2/r/")
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n2-r-shot.save"
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	match mode:
		"karte":
			for a: Array in ASPECTS:
				progress()
				size_for(a)
				change_scene_to_file("res://scenes/ui/world_map.tscn")
				await wait(1.8)
				var sc = current_scene.scroll
				sc.halt()
				sc.scroll_vertical = sc.limit()
				await wait(0.5)
				await snap("seite13_karte_unten_%s" % a[0])
				# der Bonus (Seite 13) liegt neben Level 7 und 8: dorthin scrollen
				var bp: Vector2 = current_scene.canvas.points[cat.bonus_of(1)]
				sc.halt()
				sc.scroll_vertical = int(bp.y - root.get_visible_rect().size.y * 0.5)
				await wait(0.5)
				await snap("seite13_karte_bonus_%s" % a[0])
		"zettel":
			for a: Array in ASPECTS:
				progress()
				size_for(a)
				var id := "w01_13"
				gs.save_run(id, 0, true, false)
				cls.next_level_path = cat.path_for(id)
				change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
				await wait(1.8)
				current_scene.hud.set_tip("")
				await wait(0.3)
				await snap("seite13_raum_%s" % a[0])
				var slip: Control = current_scene.hud.page_slip
				var at: Vector2 = slip.screen_rect().get_center()
				await touch(at, true)
				await touch(at, false)
				await wait(0.8)
				await snap("seite13_gross_%s" % a[0])
		"ende":
			await _ende()
	quit(0)

func _ende() -> void:
	root.size = Vector2i(Vector2(360, 640) * SCALE)
	gs.settings["reduce_motion"] = false
	(load("res://scripts/ui/title_screen.gd") as GDScript).set("intro_played", false)
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	var title: Node = current_scene
	var music: Node = root.get_node("Music")
	var t0 := Time.get_ticks_msec()
	var ended_at := -1.0          # Musikzeit, bei der das Intro-Video nicht mehr läuft
	var switched_at := -1.0       # Musikzeit, bei der die Schleife übernimmt
	var last_vt := 0.0
	var last_playing_mt := 0.0
	var lum: Array = []
	while Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		var mt: float = music.story_time()
		if mt < 0.0:
			continue
		if title.state == 0 and title.intro_player != null:
			var ip: VideoStreamPlayer = title.intro_player
			if ip.is_playing():
				last_vt = ip.stream_position
				last_playing_mt = mt
			elif ended_at < 0.0:
				ended_at = mt
		if mt > 25.6 and mt < 27.0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(36, 64)
			var sum := 0.0
			for y in 64:
				for x in 36:
					sum += img.get_pixel(x, y).get_luminance()
			lum.append([mt, sum / 2304.0, title.state])
		if title.state == 1 and switched_at < 0.0:
			switched_at = mt
		if switched_at >= 0.0 and mt > switched_at + 1.5:
			break
	print("Intro-Ende: Video zuletzt spielend bei Musikzeit %.3f (Videozeit %.3f); nicht mehr spielend ab Musikzeit %.3f; Schleife übernimmt bei Musikzeit %.3f" % [last_playing_mt, last_vt, ended_at, switched_at])
	var lo := 9.0
	var hi := 0.0
	var prev := -1.0
	var maxjump := 0.0
	for e: Array in lum:
		lo = minf(lo, float(e[1]))
		hi = maxf(hi, float(e[1]))
		if prev >= 0.0:
			maxjump = maxf(maxjump, absf(float(e[1]) - prev))
		prev = float(e[1])
	print("Helligkeit 25,6 bis 27,0 s: %d Bilder, kleinste %.4f, größte %.4f, größter Sprung von Bild zu Bild %.4f" % [lum.size(), lo, hi, maxjump])
	for e: Array in lum:
		if absf(float(e[0]) - 26.2) < 0.35:
			print("  mt %.3f lum %.4f Zustand %d" % [e[0], e[1], e[2]])
