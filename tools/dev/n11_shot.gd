extends SceneTree

## Lauf N11: Belegbilder und Messung mit FRISCHEM Spielstand, Räume über das ganze Level geöffnet.
##   export APPDATA="C:\dev\Inkarus\build\n11\appdata" INKARUS_LANG=de
##   Auf dem Export: godot --main-pack <pck> --resolution 1080x1920 --script <ABS>/n11_shot.gd -- ...
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n11_shot.gd -- --out=<ABS> [--ids=w01_04,w01_08] [--save=<name>]
## Je Level: Raum 1 betreten, Bild als JPG q88, Zeichnung-Ebene und Seite im Spielstand ausgeben.

var out := ""
var ids: PackedStringArray = ["w01_04", "w01_08", "w01_12"]

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func _run() -> void:
	await process_frame
	var save := "n11"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--ids="):
			ids = a.substr(6).split(",")
		if a.begins_with("--save="):
			save = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	var gs := root.get_node("GameState")
	gs.save_path = "user://n11_%s.save" % save
	gs.wipe()
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(1080, 1920)
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for id in ids:
		print("VOR ", id, " seite_gefunden=", gs.page_found(id))
		cls.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for(id))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.5)
		var sc := current_scene
		sc.hud.hide_notes()
		await wait(2.0)
		var dr = sc.backdrop.drawing
		print("NACH ", id, " seite_gefunden=", gs.page_found(id), " ebene=", dr != null,
			" tex=", (dr.tex.resource_path if dr != null and dr.tex != null else "-"),
			" a=", (dr.modulate.a if dr != null else -1.0), " sichtbar=", (dr.visible if dr != null else false))
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s/%s_01.jpg" % [out, id], 0.88)
	# Notizen -> Heftseiten und Weltkarte Welt 1, derselbe frische Spielstand
	if "--ohne-menues" in OS.get_cmdline_user_args():
		quit()
		return
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.5)
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.z_index = 20
	current_scene.add_child(panel)
	await wait(0.8)
	panel.show_tab("heftseiten")
	await wait(0.8)
	await RenderingServer.frame_post_draw
	var img2 := root.get_texture().get_image()
	img2.convert(Image.FORMAT_RGB8)
	img2.save_jpg("%s/notizen_heftseiten.jpg" % out, 0.88)
	panel.queue_free()
	load("res://scripts/ui/world_map.gd").set("open_overview", false)
	gs.map_pos = {"world": 1, "level": "w01_08"}
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(2.5)
	await RenderingServer.frame_post_draw
	var img3 := root.get_texture().get_image()
	img3.convert(Image.FORMAT_RGB8)
	img3.save_jpg("%s/weltkarte_welt1.jpg" % out, 0.88)
	print("PAGES ", gs.pages)
	quit()
