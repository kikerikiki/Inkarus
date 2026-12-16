extends SceneTree
## Lauf N5, Strang R: Belegbilder der Regenwelt. Braucht ein Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n5\r\appdata"
##   godot --path game --script res://../tools/dev/n5_r_shot.gd -- --room=w04_07_01 --out=DIR/name [--wait=1.0] [--moves=1,0,-1] [--first]
## --first: Bild gleich nach dem Laden (2 Bilder), danach nach --wait s; --moves: je Zug ein Bild (dx).
var gs: Node

func _init() -> void:
	_run()

func shot(path: String) -> void:
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	img.save_png(ProjectSettings.globalize_path(path))

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n5-r-progress.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	var room := "w04_01_01"
	var out := "res://../build/n5/r/shot"
	var wait := 1.0
	var moves: Array = []
	var world := 4
	var throw_at := Vector2i(-1, -1)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--room="): room = a.substr(7)
		elif a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--wait="): wait = float(a.substr(7))
		elif a.begins_with("--world="): world = int(a.substr(8))
		elif a.begins_with("--throw="):
			var t := a.substr(8).split(",")
			throw_at = Vector2i(int(t[0]), int(t[1]))
		elif a.begins_with("--moves="):
			for m in a.substr(8).split(","):
				moves.append(int(m))
	root.size = Vector2i(720, 1280)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", world)
	cls.set("next_level_path", "res://levels/rooms/%s.txt" % room if not room.begins_with("res:") else room)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	shot(out + "_erstes_bild.png")
	await create_timer(wait).timeout
	shot(out + "_spaeter.png")
	var scene: Node = current_scene
	if throw_at.x >= 0:
		scene.act_throw(throw_at)
		for k in 600:
			await process_frame
			if not scene._busy: break
		await create_timer(0.8).timeout
		shot(out + "_wurf.png")
	var i := 0
	for dx: int in moves:
		i += 1
		scene.act_walk([["m", dx]])
		for k in 600:
			await process_frame
			if not scene._busy: break
		await create_timer(0.6).timeout
		shot(out + "_zug%d.png" % i)
	quit(0)
