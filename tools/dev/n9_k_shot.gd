extends SceneTree

## Lauf N9, Strang K: Belegbilder zu den Erklärkarten (braucht ein Fenster), PNG 1080 x 1920 (9:16):
##   export APPDATA="C:\dev\Inkarus\build\n9\k\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n9_k_shot.gd -- --out=<ABSOLUTER Ordner> [--raum=w02_01_01:sand,w04_01_01:regen]
## Je Eintrag `Raum:Karte` ein Bild "karte_im_raum_<karte>.png" (der Raum mit dem Zettel oben in der Mitte),
## dazu "notizen_bildschirm.png" und "notizen_bildschirm_2.png" (Karten aus allen Welten, gescrollt).
## Ohne --raum: zwei Karten (Welt 2 und Welt 4).

var out := ""
var entries: Array = ["w02_01_01:sand", "w04_01_01:regen"]
var gs: Node

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("Bild ", name, " ", img.get_size())

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--raum="):
			entries = Array(a.substr(7).split(","))
	if out == "":
		printerr("--out=<absoluter Ordner> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n9-k-shot.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(1080, 1920)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for e: String in entries:
		var parts := e.split(":")
		var room := parts[0]
		var id := parts[1]
		gs.notes = {}
		cls.set("theme_override_world", int(room.substr(1, 2)))
		cls.set("next_level_path", "res://levels/rooms/%s.txt" % room)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.2)
		var lv: Node = current_scene
		lv.hud.show_notes(PackedStringArray([id]))
		await wait(1.2)
		await shot("karte_im_raum_" + id)
	# Notizen-Bildschirm: alle Karten gesehen
	var ids: Array = []
	for n: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/notes.json"))["notes"]:
		ids.append(str(n["id"]))
	gs.notes = {}
	for id: String in ids:
		gs.notes[id] = true
	cls.set("theme_override_world", 0)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(0.8)
	current_scene.call("_open_notes")   # wie der Knopf "Notizen" der Weltkarte
	await wait(0.8)
	var panel: Node = null
	for c: Node in current_scene.get_children():
		if "_scroll" in c and "_tab_buttons" in c:
			panel = c
	await shot("notizen_bildschirm")
	var sc: ScrollContainer = panel.get("_scroll")
	sc.scroll_vertical = 1500
	await wait(0.5)
	await shot("notizen_bildschirm_2")
	quit(0)
