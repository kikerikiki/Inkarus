extends SceneTree

## Lauf N15, Strang R: Raumbilder (JPG q88), über das ganze Level aufgenommen, mit dem Tipp des Raums.
##   export APPDATA="C:\dev\Inkarus\build\n15\r\appdata\shot" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n15_r_shot.gd -- \
##       --out=<Ordner> --zusatz=<_vorher> [--hoch] <level_raum> ...      (--hoch: 1080x2340)

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var out := ""
	var suffix := ""
	var tall := false
	var list: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--zusatz="): suffix = a.substr(9)
		elif a == "--hoch": tall = true
		else: list.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1080, 2340 if tall else 1920)
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://n15-r-shot.save"
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	for id in list:
		var lid := id.substr(0, id.rfind("_"))
		var idx := int(id.substr(id.rfind("_") + 1)) - 1
		gs.wipe()
		gs.notes = {}
		gs.settings["reduce_motion"] = true
		if idx > 0:
			gs.save_run(lid, idx, true, false)
		cls.set("theme_override_world", 0)
		cls.set("next_level_path", "res://levels/%s.level" % lid)
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await create_timer(1.5).timeout
		var scene: Node = current_scene
		scene.hud.hide_notes()
		# Der Tipp, den der Raum beim ersten Betreten zeigt (auch wenn die Karte ihn schon abgehakt hat).
		var ids := PackedStringArray(scene.data.notes)
		ids.append_array(cls.rule_notes(scene.data))
		scene.hud.set_tip("")
		for n in ids:
			if notes.tip(n) != "":
				scene.hud.set_tip(notes.tip(n))
				break
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var name := "%s_%s%s" % [id, "9x195" if tall else "9x16", suffix]
		img.save_jpg("%s/%s.jpg" % [out, name], 0.88)
		print("Bild ", name, " ", img.get_size(), " ", scene.data.id)
	gs.wipe()
	quit(0)
