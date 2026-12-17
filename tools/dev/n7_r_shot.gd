extends SceneTree

## Lauf N7, Strang R: Belegbilder der Raumebenen (nur mit Fenster):
##   export APPDATA="C:\dev\Inkarus\build\n7\r\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n7_r_shot.gd -- <Ausgabeordner> <Seitenverhältnis> <raum> [<raum> ...]
## <Seitenverhältnis>: 9x16 (1080x1920), 9x195 (9:19,5), 3x4. <raum>: z. B. w02_05_01 (Level und Raumnummer).
## Optional `look=N` / `skin` werden vom Raum selbst bestimmt. Jedes Bild: Raum im Startzustand, Tipp ausgeblendet.
const SIZES := {"9x16": Vector2i(1080, 1920), "9x195": Vector2i(1080, 2340), "3x4": Vector2i(1440, 1920)}

var gs: Node

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path(args[0])
	if not out.ends_with("/"):
		out += "/"
	DirAccess.make_dir_recursive_absolute(out)
	var size: Vector2i = SIZES[args[1]]
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n7-r-shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = true
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var cat: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	root.size = size
	for i in range(2, args.size()):
		var room_id: String = args[i]
		var parts := room_id.split("_")
		var lid := "%s_%s" % [parts[0], parts[1]]
		var idx := int(parts[2]) - 1
		cls.next_level_path = cat.path_for(lid)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await process_frame
		await wait(1.6)
		var sc = current_scene
		if idx > 0 and idx < sc.rooms.size():
			sc._enter_room(idx)
			sc.apply_camera(idx)
			sc.backdrop.jump()
			sc.player_node.position = sc.player_node.position   # Startzelle des Raums
			await wait(0.6)
		sc.hud.hide_notes()
		sc.hud.set_tip("")
		await wait(0.4)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(out + room_id + "_" + args[1] + ".png")
		print("Bild: ", room_id, " ", img.get_size())
	quit()
