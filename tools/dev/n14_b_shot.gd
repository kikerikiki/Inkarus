extends SceneTree

## Lauf N14, Strang B: Belegbilder (nur mit Fenster, am besten vom Export-Paket), 1080 x 1920, JPG q88.
##   export APPDATA="C:\dev\Inkarus\build\n14\b\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack x.pck --script <abs>/tools/dev/n14_b_shot.gd -- --out=<ABS> --skin=origami [--nur=posen,auswahl,ende]
## posen: ganzes Level w01_01 / w01_02 mit dem Skin: Stehen, Laufen (drei Phasen), Werfen (drei Phasen), Echo, Springen, Tod
const DIRS := {}
var out := ""
var skin := "origami"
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
	print("BILD ", name)

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

func fresh() -> void:
	gs.save_path = "user://n14_b_shot.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://n14_b_shot.save"))
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	gs.settings["skin"] = skin

func open_level(id: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 0)
	cls.set("next_level_path", load("res://scripts/puzzle/level_catalog.gd").path_for(id))
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.5)
	scene = current_scene
	scene.hud.hide_notes()
	await wait(1.0)

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(Vector2i(int(a[1][0]), int(a[1][1])))
		"s": scene.act_suck(Vector2i(int(a[1][0]), int(a[1][1])))
	await settle()

func _run() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--skin="):
			skin = a.substr(7)
		if a.begins_with("--nur="):
			only = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	gs = root.get_node("GameState")
	root.size = Vector2i(1080, 1920)
	sol = JSON.parse_string(FileAccess.get_file_as_string("res://data/loesungen.json"))
	var SK: GDScript = load("res://scripts/universally/skins.gd")
	if only.is_empty() or only.has("posen"):
		fresh()
		SK.set("all_free", true)
		await open_level("w01_01")
		await snap(skin + "_stehen")
		# Raum 1: laufen
		scene.act_walk([["m", 1], ["m", 1], ["m", 1], ["m", 1]])
		await wait(0.2)
		for i in 8:
			await snap("%s_laufen_%d" % [skin, i])
			await wait(0.07)
		await settle()
		for a in [["m", 1]]:
			await act(a)
		await wait(1.5)
		# Raum 2: Werfen, Echo, Springen auf das Echo
		await act(["m", 1])
		scene.act_throw(Vector2i(3, 2))
		await wait(0.1)
		await snap(skin + "_werfen_a")
		await wait(0.1)
		await snap(skin + "_werfen_b")
		await wait(0.1)
		await snap(skin + "_werfen_c")
		await wait(0.2)
		await snap(skin + "_echo_landet")
		await settle()
		await snap(skin + "_echo")
		scene.act_step(1)
		await wait(0.35)
		await snap(skin + "_springen")
		await settle()
		await act(["m", 1])
		await wait(2.0)
		Engine.time_scale = 0.2   # Zeitlupe, damit die Phasen (und der Fuß-Knick) auf die Bilder kommen
		scene.act_walk([["m", 1], ["m", 1], ["m", 1], ["m", 1]])
		await wait(0.12)
		for i in 14:
			await snap("%s_gehen_%d" % [skin, i])
			await wait(0.04)
		Engine.time_scale = 1.0
		await settle()
		scene.player_sprite.speed_scale = 1.0
		scene.player_sprite.play("death")
		await wait(0.5)
		await snap(skin + "_tod")
	if only.is_empty() or only.has("auswahl"):
		fresh()
		SK.set("all_free", true)
		gs.notes = {"seq:welt3": true}
		change_scene_to_file("res://scenes/ui/skin_select.tscn")
		await wait(2.0)
		await snap(skin + "_auswahl_oben")
		var list: ScrollContainer = current_scene.get("list")
		if list != null:
			list.scroll_vertical = int(list.get_v_scroll_bar().max_value * 0.5)
		await wait(1.2)
		await snap(skin + "_auswahl_mitte")
		SK.set("all_free", false)
	if only.is_empty() or only.has("ende"):
		fresh()
		SK.set("all_free", false)
		gs.settings["skin"] = "schwarz"
		await open_level("w01_01")
		for i in 24:
			gs.progress["x%02d" % i] = {"done": true, "thrifty": true, "drop": true}
		gs.skins_shown = {"asche": true}
		var fl: Array[bool] = [true, false, true]
		scene.hud.show_level_end("Test", fl, fl, false, false)
		var rv: Node = scene.hud.win_overlay.find_child("SkinReveal", true, false)
		var n := 0
		while not rv.choice_row.visible and n < 2500:
			await process_frame
			if rv._waiting:
				rv._tapped.emit()
			n += 1
		await wait(0.6)
		await snap("ende_frage_1")
		rv.keep_button.emit_signal("pressed")
		n = 0
		while not rv.choice_row.visible and n < 2500:
			await process_frame
			if rv._waiting:
				rv._tapped.emit()
			n += 1
		await wait(0.4)
		rv.keep_button.emit_signal("pressed")
		n = 0
		while not rv.choice_row.visible and n < 2500:
			await process_frame
			if rv._waiting:
				rv._tapped.emit()
			n += 1
		await wait(1.5)
		await snap("ende_frage_origami")
		rv.switch_button.emit_signal("pressed")
		await wait(0.6)
		await snap("ende_nach_wechseln")
	quit()
