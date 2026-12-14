extends SceneTree

## Lauf T8: Belegbilder zu B2/B3 (nur mit Fenster, 360 x 800):
##   export APPDATA="C:\dev\Inkarus\build\t8\w\appdata"
##   godot --fixed-fps 60 --path game --script res://../tools/dev/t8_shot.gd -- <name> <raum> "<vorher>" "<aktion>" [alt]
## <vorher>: Aktionen, die ohne Bild vorab laufen ("mR;t4,3"); <aktion>: eine oder mehrere,
## die aufgenommen werden. `alt`: Bahnen wie vor T8 (ShotArc.enabled = false).
## Ausgabe: build/t8/w/frames/<name>[_alt]/NNN.png (jedes zweite Bild) und trace.json
## (Position von Geschoss und Inky je Bild in Bildpixeln des Ausschnitts).

const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")
const OUT := "res://../build/t8/w/frames/"

var cls: GDScript
var scene: Node
var out_dir := ""
var n := 0
var trace: Array = []
var reg := Rect2i()

func _init() -> void:
	_run()

func parse(text: String) -> Array:
	var out: Array = []
	for tok in text.split(";", false):
		var k := tok.substr(0, 1)
		var rest := tok.substr(1)
		match k:
			"m": out.append(["m", 1 if rest == "R" else -1])
			"c": out.append(["c", 1 if rest == "D" else -1])
			"w", "t", "s":
				var xy := rest.split(",")
				out.append([k, [int(xy[0]), int(xy[1])]])
	return out

func apply_rules(data: PuzzleLevelData, s: PuzzleState, a: Array) -> Array:
	match str(a[0]):
		"m": return Rules.apply_move(data, s, int(a[1]))
		"c": return Rules.apply_climb(data, s, int(a[1]))
		"t": return Rules.apply_throw(data, s, Vector2i(int(a[1][0]), int(a[1][1])))
		"w": return []
	return Rules.apply_suck(data, s, Vector2i(int(a[1][0]), int(a[1][1])))

func region() -> Rect2i:
	var tf := root.get_final_transform()
	var a: Vector2 = tf * scene.cell_screen(Vector2i(0, 0))
	var b: Vector2 = tf * scene.cell_screen(Vector2i(scene.data.cols - 1, scene.data.rows - 1))
	var half := (b - a) / Vector2(maxf(scene.data.cols - 1, 1), maxf(scene.data.rows - 1, 1)) * 0.5
	return Rect2i(Vector2i(a - half), Vector2i(b - a + half * 2.0))

func grab_frame() -> void:
	await RenderingServer.frame_post_draw
	n += 1
	var tf := root.get_final_transform()
	var rec := {"n": n, "shots": [], "inky": null}
	for s in scene.anim.shots():
		var sp: Vector2 = tf * s.get_global_transform_with_canvas().origin
		rec["shots"].append([sp.x - reg.position.x, sp.y - reg.position.y])
	var ip: Vector2 = tf * scene.player_node.get_global_transform_with_canvas().origin
	rec["inky"] = [ip.x - reg.position.x, ip.y - reg.position.y]
	trace.append(rec)
	if n % 2 == 0:
		var img := root.get_texture().get_image()
		img = img.get_region(reg.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
		img.save_png("%s/%03d.png" % [out_dir, n / 2])

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var name: String = args[0]
	var alt := args.size() > 4 and args[4] == "alt"
	var sa: GDScript = load("res://scripts/puzzle/shot_arc.gd")
	sa.enabled = not alt
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/t8/w/shot-progress.save"
	gs.progress = {}
	gs.notes = {}
	root.size = Vector2i(360, 800)
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	if args[1] == "fuesse":
		# Sechs Schritte durch eine Reihe (B1): kleine Raumdatei
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build/t8_shot_rooms/"))
		var tf := FileAccess.open("res://../build/t8_shot_rooms/fuesse.txt", FileAccess.WRITE)
		tf.store_string("# name: fuesse\n# par: 1\n# ink: 2\n##########\n#........#\n#S......E#\n##########\n")
		tf.close()
		cls.next_level_path = "res://../build/t8_shot_rooms/fuesse.txt"
		root.size = Vector2i(720, 1600)
	else:
		cls.next_level_path = "res://levels/rooms/%s.txt" % args[1]
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	for i in 40:
		await process_frame
	scene = current_scene
	scene.hud.hide_notes()
	var st: PuzzleState = scene.state.clone()
	for a: Array in parse(args[2]):
		apply_rules(scene.data, st, a)
	scene.anim.cancel()
	scene._busy = false
	scene.state = st
	scene.current_room().sync_objects(scene.state, false)
	scene._place_player()
	scene.sync_board()
	for i in 30:
		await process_frame
	out_dir = ProjectSettings.globalize_path(OUT + name + ("_alt" if alt else ""))
	DirAccess.make_dir_recursive_absolute(out_dir)
	reg = region()
	for i in 10:
		await grab_frame()
	for a: Array in parse(args[3]):
		match str(a[0]):
			"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
			"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
			"m": scene.act_walk([["m", int(a[1])]])
			"c": scene.act_walk([["c", int(a[1])]])
			"w": scene.act_walk(Rules.pathfind(scene.data, scene.state, Vector2i(int(a[1][0]), int(a[1][1]))))
		var quiet := 0
		for i in 900:
			await grab_frame()
			if not scene._busy and not scene.anim.visuals_busy():
				quiet += 1
				if quiet > 30:
					break
			else:
				quiet = 0
	var f := FileAccess.open(out_dir + "/trace.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(trace))
	print("Bilder ", n, " -> ", out_dir)
	quit(0)
