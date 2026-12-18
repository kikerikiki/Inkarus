extends SceneTree

## Lauf N12, Strang S: Belegbilder mit FRISCHEM Spielstand, 1080 x 1920, JPG q88. Nur mit Fenster.
##   export APPDATA="C:\dev\Inkarus\build\n12\s\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n12_s_shot.gd -- --out=<ABS> [--nur=fetzen,skins,zeile,w5]
## fetzen: Raum mit Fetzen (w01_01, Raum 3), danach Notizen, Reiter Geschichte; skins: Skin-Auswahl (alle frei), Bambus,
## Gefaltete Hoffnung und Alter Gefährte in einem Bild; zeile: Raum nach einem Tipp gegen die Wand und zwei Sekunden Ruhe
## (unten steht nichts); w5: letzter Raum von Welt 5 (w05_12), ohne Karte und ohne Gedanken-Symbol.
const DROP_ACTIONS := [["t", [4, 1]], ["m", 1], ["s", [4, 3]], ["m", 1], ["m", 1], ["m", 1]]
var out := ""
var only: PackedStringArray = PackedStringArray()
var scene: Node
var gs: Node
var sol: Dictionary = {}

func _init() -> void:
	_run()

func wait(t: float) -> void:
	await create_timer(t).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg("%s/%s.jpg" % [out, name], 0.88)
	print("BILD ", name, " ", img.get_size())

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await settle()

func open_level(id: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.5)
	scene = current_scene
	scene.hud.hide_notes()
	await wait(1.5)

func fresh() -> void:
	gs.save_path = "user://n12_s_shot.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://n12_s_shot.save"))
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = "schwarz"

func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--nur="):
			only = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	root.size = Vector2i(1080, 1920)
	sol = JSON.parse_string(FileAccess.get_file_as_string("res://data/loesungen.json"))
	if only.is_empty() or only.has("fetzen"):
		fresh()
		await open_level("w01_01")
		for r in 3:
			var acts: Array = DROP_ACTIONS if r == 2 else sol["w01_01_%02d" % (r + 1)]
			if r == 2:
				scene.hud.hide_notes()
				await wait(0.8)
				await snap("fetzen_im_raum")
			for a in acts:
				await act(a)
			await wait(1.0)
		await wait(1.5)
		print("Fetzen gefunden: ", gs.star_flags("w01_01"))
		change_scene_to_file("res://scenes/ui/world_map.tscn")
		await wait(1.5)
		var panel: Control = load("res://scripts/ui/notes_panel.gd").new()
		panel.z_index = 20
		current_scene.add_child(panel)
		await wait(0.8)
		panel.show_tab("geschichte")
		await wait(0.8)
		await snap("fetzen_notizen")
		panel.queue_free()
	if only.is_empty() or only.has("skins"):
		fresh()
		load("res://scripts/universally/skins.gd").set("all_free", true)
		gs.settings["skin"] = "bambus"
		gs.notes = {"seq:welt3": true}
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(2.0)
		var list: ScrollContainer = current_scene.get("list")
		if list != null:
			list.scroll_vertical = int(list.get_v_scroll_bar().max_value * 0.5)
		await wait(1.2)
		await snap("skin_auswahl_bambus_origami_frosch")
		load("res://scripts/universally/skins.gd").set("all_free", false)
	if only.has("held"):
		# Der getragene Inky groß, je Skin ein Bild (hero_<skin>.png im Ausgabeordner); nebeneinander setzt es ein Skript.
		for sid in ["bambus", "origami", "frosch"]:
			fresh()
			load("res://scripts/universally/skins.gd").set("all_free", true)
			gs.settings["skin"] = sid
			gs.notes = {"seq:welt3": true}
			change_scene_to_file("res://scenes/ui/skin_select.tscn")
			await wait(2.0)
			await snap("hero_" + sid)
		load("res://scripts/universally/skins.gd").set("all_free", false)
	if only.is_empty() or only.has("zeile"):
		fresh()
		await open_level("w01_02")
		scene.act_step(-1)
		await settle()
		scene.undo()
		await settle()
		scene.undo()
		await wait(2.2)
		await snap("raum_ohne_textzeile")
	if only.is_empty() or only.has("w5"):
		fresh()
		gs.save_run("w05_12", 4, true, false)
		await open_level("w05_12")
		print("Raum ", scene.room_index, " Karten ", scene.data.notes, " Hilfe sichtbar ", scene.hud.help_button.visible)
		await snap("w05_12_letzter_raum")
	quit()
