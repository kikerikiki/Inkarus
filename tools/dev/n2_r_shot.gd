extends SceneTree

## Lauf N2, Strang R: Belegbilder für Seite 13 (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n2\r\appdata"
##   godot --path game --script res://../tools/dev/n2_r_shot.gd -- <karte|zettel> [Ausgabeordner]
## karte: Levelkarte Welt 1 ganz unten mit sichtbarem Bonus (Seite 13 mit der "3.") auf 9:16 und 3:4.
## zettel: Raum von Level 13 mit Zettel und mit großer Seite (9:16, 9:22, 3:4).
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
	quit(0)
