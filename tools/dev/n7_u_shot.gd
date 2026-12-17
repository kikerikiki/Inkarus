extends SceneTree

## Lauf N7, Strang U: Belege der Bedienung im Raum (nur mit Fenster).
##   godot --path game --script res://../tools/dev/n7_u_shot.gd -- <Ausgabeordner>
## je Welt ein Raum (9:16), dazu Format 9:19,5 und 3:4 und ein englischer Raum.

var out := ""

func _init() -> void:
	_run()

func shot(id: String, size: Vector2i, name: String, room := 0) -> void:
	var gs := root.get_node("GameState")
	root.size = size
	gs.save_run(id, 0, true, false)
	(load("res://scripts/puzzle/puzzle_level.gd") as GDScript).set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").call("path_for", id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.5).timeout
	if room > 0:
		current_scene._enter_room(room)
		await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(out + name + ".png")
	print("Bild ", name, " ", img.get_size())

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/n7-u-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	var args := OS.get_cmdline_user_args()
	out = ProjectSettings.globalize_path(args[0]) + "/"
	DirAccess.make_dir_recursive_absolute(out)
	var big := Vector2i(1080, 1920)
	if args.size() > 1 and args[1] == "en":
		await shot("w03_04", big, "welt3_en")
		quit()
		return
	await shot("w01_08", big, "welt1_w01_08")
	await shot("w02_05", big, "welt2_w02_05")
	await shot("w03_05", big, "welt3_w03_05")
	await shot("w04_13", big, "welt4_w04_13")
	await shot("w05_06", big, "welt5_w05_06")
	await shot("w05_13", big, "skin_w05_13_raum3_welt4", 2)
	await shot("w02_05", Vector2i(1080, 2340), "format_9x19_5_w02_05")
	await shot("w03_05", Vector2i(1440, 1920), "format_3x4_w03_05")
	quit()
