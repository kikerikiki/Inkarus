extends SceneTree

## Lauf N10 R: Lage und Größe aller Knöpfe, Karten und Beschriftungen der Menüs (ohne das Hintergrundbild) in eine Datei.
## Zweimal laufen lassen (vorher/nachher) und die Dateien vergleichen:
##   godot --path game --script res://../tools/dev/n10_r_layout_dump.gd -- --out=<ABSOLUTE Datei>
## Bildschirme: Einstellungen, Skins, Notizen (Karten, Geschichte, Heftseiten), Abspann.

var lines: PackedStringArray = []

func _init() -> void:
	_run()

func dump(label: String, n: Node, path := "") -> void:
	var p := path + "/" + str(n.name)
	if n is TextureRect:
		var t: Texture2D = (n as TextureRect).texture
		if t != null and (t.resource_path.contains("welt1.webp") or t.resource_path.contains("hintergrund_menue")):
			return
	if n is Control and (n as Control).is_visible_in_tree():
		var r := (n as Control).get_global_rect()
		lines.append("%s|%s|%s|%d,%d,%d,%d" % [label, p, n.get_class(), roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)])
	for c in n.get_children():
		dump(label, c, p)

func wait(t: float) -> void:
	await create_timer(t).timeout

func _run() -> void:
	await process_frame
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var gs := root.get_node("GameState")
	gs.save_path = "C:/dev/Inkarus/build/n10/r/layout.save"
	gs.wipe()
	gs.settings["reduce_motion"] = true
	var notes: GDScript = load("res://scripts/universally/notes.gd")
	for id in notes.call("ids"):
		gs.notes[id] = true
	for i in 12:
		gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": true, "drop": true}
	root.size = Vector2i(720, 1280)
	change_scene_to_file("res://scenes/ui/settings_menu.tscn")
	await wait(0.8)
	dump("einstellungen", current_scene)
	change_scene_to_file("res://scenes/ui/skin_select.tscn")
	await wait(0.8)
	dump("skins", current_scene)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await wait(1.0)
	current_scene._show_credits()
	await wait(1.0)
	dump("abspann", current_scene.get_node("Credits"))
	current_scene.get_node("Credits").queue_free()
	await process_frame
	var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
	root.add_child(panel)
	await wait(0.6)
	for tab in ["karten", "geschichte", "heftseiten"]:
		panel.show_tab(tab)
		await wait(0.6)
		dump("notizen_" + tab, panel)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("Zeilen: ", lines.size())
	quit()
