extends SceneTree

## Lauf N1, Strang H: Belegbilder (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n1\h\appdata"
##   godot --path game --script res://../tools/dev/n1_h_shot.gd -- <karte|raum|notizen|gif> [Ausgabeordner]
## karte: Levelauswahl Welt 1 oben, Mitte, unten (9:16 und 3:4). raum: Raum aus Level 1, 8 und 12 mit
## Zettel (9:16, 9:22, 3:4). notizen: Reiter Heftseiten mit 0 und mit 13 Seiten. gif: Bildreihe „Zettel
## antippen“ nach <Ausgabeordner>/gif/ (dann tools/dev/frames_to_gif.py).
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
	for i in range(1, 9):
		gs.complete_level("w01_%02d" % i, i % 3 != 0, i % 2 == 1)
	gs.set_map_pos(1, "w01_08")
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

## Öffnet die Notizen wie die Karte es tut (eigene Ebene über allem) und zeigt den Reiter Heftseiten.
func open_notes() -> Control:
	current_scene._open_notes()
	var panel: Control = current_scene.get_child(current_scene.get_child_count() - 1)
	panel.show_tab("heftseiten")
	return panel

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	out = ProjectSettings.globalize_path(args[1] if args.size() > 1 else "res://../docs/screenshots/n1/h/")
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n1-h-shot.save"
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	match mode:
		"karte":
			for a: Array in [ASPECTS[0], ASPECTS[2]]:
				progress()
				size_for(a)
				change_scene_to_file("res://scenes/ui/world_map.tscn")
				await wait(1.6)
				var sc = current_scene.scroll
				var lim: float = sc.limit()
				for p: Array in [["unten", lim], ["mitte", lim * 0.5], ["oben", 0.0]]:
					sc.halt()
					sc.scroll_vertical = p[1]
					await wait(0.4)
					await snap("karte_%s_%s" % [a[0], p[0]])
		"raum":
			for a: Array in ASPECTS:
				progress()
				size_for(a)
				for id: String in ["w01_01", "w01_08", cat.boss_of(1)]:
					gs.save_run(id, 0, true, false)
					cls.next_level_path = cat.path_for(id)
					change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
					await wait(1.6)
					current_scene.hud.set_tip("")
					await wait(0.3)
					await snap("raum_%s_%s" % [id, a[0]])
		"notizen":
			size_for(ASPECTS[0])
			for n: int in [0, 13]:
				progress()
				if n == 13:
					for k in range(1, 14):
						gs.mark_page("w01_%02d" % k)
				else:
					# leerer Stand ohne Seiten (progress() hat sie schon geleert)
					pass
				change_scene_to_file("res://scenes/ui/world_map.tscn")
				await wait(1.2)
				var panel := open_notes()
				await wait(0.8)
				await snap("notizen_heftseiten_%d" % n)
				if n == 13:
					var sc5: ScrollContainer = panel.find_child("Scroll", true, false)
					sc5.scroll_vertical = int(sc5.get_v_scroll_bar().max_value)
					await wait(0.4)
					await snap("notizen_heftseiten_13_unten")
				panel.queue_free()
				await process_frame
			# mit drei Seiten, eine groß offen
			progress()
			for k in [3, 6, 13]:
				gs.mark_page("w01_%02d" % k)
			change_scene_to_file("res://scenes/ui/world_map.tscn")
			await wait(1.2)
			var p3 := open_notes()
			await wait(0.8)
			await snap("notizen_heftseiten_3")
			var grid: Control = p3.find_child("PageGrid", true, false)
			var slot: Control = grid.get_child(5)
			await touch(slot.get_global_rect().get_center(), true)
			await touch(slot.get_global_rect().get_center(), false)
			await wait(0.8)
			await snap("notizen_heftseiten_gross")
		"gif":
			progress()
			size_for(ASPECTS[0])
			var id := "w01_08"
			gs.save_run(id, 0, true, false)
			cls.next_level_path = cat.path_for(id)
			change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
			await wait(1.8)
			current_scene.hud.set_tip("")
			await wait(0.4)
			out += "gif/"
			DirAccess.make_dir_recursive_absolute(out)
			var n := 0
			var slip: Control = current_scene.hud.page_slip
			var at: Vector2 = slip.screen_rect().get_center()
			var plan := [["idle", 6], ["tap", 1], ["open", 20], ["hold", 6], ["tap", 1], ["close", 14], ["idle", 5]]
			for step: Array in plan:
				for i in int(step[1]):
					if step[0] == "tap":
						var target: Vector2 = at if n < 20 else root.get_visible_rect().size * 0.5
						await touch(target, true)
						await touch(target, false)
					await wait(0.055)
					await snap("%03d" % n)
					n += 1
	quit(0)
