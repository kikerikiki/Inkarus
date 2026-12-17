extends "res://../tools/dev/n9_e_base.gd"

## Lauf N10, Strang R: Belegbilder, 9:16 (1080 x 1920), ganze Bildschirme als JPG (Qualität 0,88), Ausschnitte als PNG.
##   export APPDATA="C:\dev\Inkarus\build\n10\r\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n10_r_shot.gd -- --out=<ABSOLUTER Ordner>
## Bilder: Welt 2 (`w02_12_01`, `w02_12_02`, `w02_03_03` ganz, dazu ein Ausschnitt in 2-facher Größe um ein Loch),
## Welt 4 Weichpapier heil und gerissen (ganzer Raum und 2-fach vergrößerter Ausschnitt), Menüs (Einstellungen, Skins,
## Abspann, Notizen mit den drei Reitern).

const SIZE := Vector2i(1080, 1920)
var out := ""

func _init() -> void:
	_run()

func save_jpg(img: Image, name: String) -> void:
	var rgb := img.duplicate()
	rgb.convert(Image.FORMAT_RGB8)
	rgb.save_jpg("%s/%s.jpg" % [out, name], 0.88)

func shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	save_jpg(img, name)
	print("Bild ", name, " ", img.get_size())
	return img

func crop_2x(img: Image, center_room: Vector2, cells: Vector2, name: String) -> void:
	var rm: Node2D = room()
	var k := float(SIZE.x) / 720.0
	var c: Vector2 = rm.get_global_transform() * center_room * k
	var half := cells * 0.5 * CS * k
	var r := Rect2(c - half, half * 2.0)
	r.position.x = clampf(r.position.x, 0.0, float(SIZE.x) - r.size.x)
	r.position.y = clampf(r.position.y, 0.0, float(SIZE.y) - r.size.y)
	var cr := img.get_region(Rect2i(r))
	cr.resize(cr.get_width() * 2, cr.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	cr.convert(Image.FORMAT_RGBA8)
	cr.save_png("%s/%s.png" % [out, name])

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if out == "":
		printerr("--out=<absoluter Pfad> fehlt")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	prepare("n10_r_shot")
	root.size = SIZE
	# Welt 2
	for rid in ["w02_12_01", "w02_12_02", "w02_03_03"]:
		await open_real(rid)
		scene.player_node.visible = true
		await wait(1.5)
		var img := await shot(rid)
		var w = room().wall_painter
		if rid == "w02_12_02" and not w.holes.is_empty():
			var h: Dictionary = w.holes[0]
			crop_2x(img, h["c"], Vector2(4.0, 3.0), "w02_12_02_loch_2x")
	# Welt 4 Weichpapier
	var rid := "w04_05_01"
	await open_real(rid)
	var cells := find_all("u")
	var img := await shot("w04_weichpapier_ganz_" + rid)
	crop_2x(img, room().grid.cell_center(cells[0]), Vector2(3.0, 2.0), "w04_weichpapier_ganz_2x")
	await play_until(rid, func(s): return has_used(s, "ug"))
	var torn := Vector2i(-1, -1)
	for c: Vector2i in cells:
		if scene.state.used.has(load("res://scripts/puzzle/puzzle_state.gd").used_key(c, "ug")):
			torn = c
	var actions: Array = solutions[rid]["actions"]
	while scene.state.player == torn and played.size() < actions.size() - 1:
		await act(actions[played.size()])
	await wait(0.9)
	img = await shot("w04_weichpapier_gerissen_" + rid)
	crop_2x(img, room().grid.cell_center(torn), Vector2(3.0, 2.0), "w04_weichpapier_gerissen_2x")
	# Menüs
	var gs := root.get_node("GameState")
	gs.notes = {}
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	for id in notes.call("ids"):
		gs.notes[id] = true
	for i in 12:
		gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": i < 10, "drop": i < 8}
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await wait(1.0)
	await shot("menue_einstellungen")
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await wait(1.0)
	await shot("menue_skins")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.2)
	current_scene._show_credits()
	await wait(1.2)
	await shot("menue_abspann")
	current_scene.get_node("Credits").queue_free()
	await process_frame
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	panel.z_index = 20
	current_scene.add_child(panel)
	await wait(0.8)
	for tab in ["karten", "geschichte", "heftseiten"]:
		panel.show_tab(tab)
		await wait(0.8)
		await shot("menue_notizen_" + tab)
	quit()
