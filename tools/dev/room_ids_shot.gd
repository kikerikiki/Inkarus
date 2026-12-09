extends SceneTree

## Ein Bild je Raum-ID (nur mit Fenster), für die Prüfung der Regie-Bilder und
## der Räume. Ersetzt room_shot.gd nicht (das zeigt nur erste Räume).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"   (immer davor)
##   godot --path game --script res://../tools/dev/room_ids_shot.gd -- w03_12_01 w03_13_02
##   godot --path game --script res://../tools/dev/room_ids_shot.gd -- @liste.txt   (eine ID je Zeile)
## Optionen: out=<Ordner> (Standard build/room_ids), welt=<n> (sonst aus der ID).
## Ergebnis: <Ordner>/<id>.png

func _init() -> void:
	_run()

func _ids(args: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for a in args:
		if a.begins_with("@"):
			for l in FileAccess.get_file_as_string(a.substr(1)).split("\n", false):
				if l.strip_edges() != "":
					out.append(l.strip_edges())
		elif not a.contains("="):
			out.append(a)
	return out

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var dir := "res://../build/room_ids"
	var world := 0
	for a in args:
		if a.begins_with("out="):
			dir = a.substr(4)
		elif a.begins_with("welt="):
			world = int(a.substr(5))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/room-ids-shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 800)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for id in _ids(args):
		var w := world if world > 0 else int(id.substr(1, 2))
		cls.theme_override_world = w
		cls.next_level_path = "res://levels/rooms/%s.txt" % id
		gs.notes = {}
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await create_timer(1.2).timeout
		current_scene.hud.hide_notes()
		await create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [dir, id])
		print("Bild: ", id)
	cls.theme_override_world = 0
	quit(0)
