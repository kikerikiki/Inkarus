extends SceneTree

## Lauf W1, Strang K: Belegbilder (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\w1\k\appdata"
##   godot --path game --script res://../tools/dev/w1_shot.gd -- <karte|raum|scroll|andere> [Ausgabeordner]
## karte: Levelauswahl Welt 1 oben/Mitte/unten auf 9:16, 9:22, 3:4. raum: w01_06_01 (und Abschluss,
## Bonus) auf den drei. scroll: Bildfolge durch die ganze Karte nach build/w1/k/frames/scroll.
## andere: Karte und Raum der Welten 2 bis 5 sowie Weltkarte, für den Bildvergleich mit dem Stand davor.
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

func setup_progress() -> void:
	gs.progress = {}
	gs.notes = {}
	for i in range(1, 12):
		gs.complete_level("w01_%02d" % i, i % 3 != 0, i % 2 == 1)
	gs.set_map_pos(1, "w01_08")
	gs.settings["reduce_motion"] = false

func size_for(a: Array) -> void:
	root.size = Vector2i(Vector2(a[1]) * SCALE)

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	out = ProjectSettings.globalize_path(args[1] if args.size() > 1 else "res://../build/w1/k/shots/")
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/w1-k-shot.save"
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	match mode:
		"karte":
			for a: Array in ASPECTS:
				setup_progress()
				size_for(a)
				change_scene_to_file("res://scenes/ui/world_map.tscn")
				await wait(1.5)
				var sc = current_scene.scroll
				var lim: float = sc.limit()
				for p: Array in [["unten", lim], ["mitte", lim * 0.5], ["oben", 0.0]]:
					sc.halt()
					sc.scroll_vertical = p[1]
					await wait(0.4)
					await snap("karte_%s_%s" % [a[0], p[0]])
		"raum":
			for a: Array in ASPECTS:
				setup_progress()
				size_for(a)
				for id: String in ["w01_06", cat.boss_of(1), cat.bonus_of(1)]:
					gs.save_run(id, 0, true, false)
					cls.next_level_path = cat.path_for(id)
					change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
					await wait(1.6)
					current_scene.hud.set_tip("")
					await wait(0.3)
					await snap("raum_%s_%s" % [id, a[0]])
		"scroll":
			setup_progress()
			root.size = Vector2i(Vector2(360, 640) * SCALE)
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.5)
			var sc2 = current_scene.scroll
			sc2.halt()
			var lim2: float = sc2.limit()
			var frames := 120
			out += "scroll/"
			DirAccess.make_dir_recursive_absolute(out)
			for i in frames:
				sc2.scroll_vertical = lerpf(lim2, 0.0, smoothstep(0.0, 1.0, float(i) / float(frames - 1)))
				await process_frame
				await snap("%03d" % i)
		"leistung":
			# Scrollen durch die ganze Karte: Zeit je Bild (Fenster, Vsync an: Obergrenze ist die Bildrate).
			setup_progress()
			root.size = Vector2i(Vector2(360, 640) * SCALE)
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.5)
			var sc4 = current_scene.scroll
			sc4.halt()
			var lim4: float = sc4.limit()
			var times: Array[float] = []
			var t_prev := Time.get_ticks_usec()
			for i in 360:
				sc4.scroll_vertical = lerpf(lim4, 0.0, float(i) / 359.0)
				await process_frame
				var t_now := Time.get_ticks_usec()
				times.append(float(t_now - t_prev) / 1000.0)
				t_prev = t_now
			times.sort()
			var sum := 0.0
			for v in times:
				sum += v
			print("Leistung: Bilder %d, Mittel %.2f ms, Median %.2f ms, 99 %% %.2f ms, längstes %.2f ms" % [times.size(), sum / times.size(), times[times.size() / 2], times[int(times.size() * 0.99)], times[times.size() - 1]])
		"andere":
			setup_progress()
			gs.settings["reduce_motion"] = true     # keine Bewegung: Bilder vergleichbar
			for w in range(1, 6):
				for lid: String in cat.ids_for_world(w):
					gs.complete_level(lid, true, false)
			root.size = Vector2i(360, 640)
			for w in range(2, 6):
				if cat.ids_for_world(w).is_empty():
					continue
				gs.set_map_pos(w, cat.path_ids(w)[0])
				change_scene_to_file("res://scenes/ui/world_map.tscn")
				await wait(1.2)
				var sc3 = current_scene.scroll
				for p: Array in [["unten", sc3.limit()], ["mitte", sc3.limit() * 0.5], ["oben", 0.0]]:
					sc3.halt()
					sc3.scroll_vertical = p[1]
					await wait(0.3)
					await snap("andere_karte_w%d_%s" % [w, p[0]])
				var id: String = cat.path_for(cat.ids_for_world(w)[0])
				gs.save_run(cat.ids_for_world(w)[0], 0, true, false)
				cls.next_level_path = id
				change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
				await wait(1.5)
				await snap("andere_raum_w%d" % w)
			# Weltkarte (die alte Kritzel-Seite bleibt dort, siehe Bericht)
			gs.map_pos = {}
			var map_cls: GDScript = load("res://scripts/ui/world_map.gd")
			map_cls.open_overview = true
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.2)
			await snap("andere_weltkarte")
	quit(0)
