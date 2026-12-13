extends SceneTree

## Lauf Playtest: Bilder von Test-Modus und Notizfeld (PC, mit Fenster).
##   export APPDATA="C:\dev\Inkarus\build\t1\appdata"
##   godot --path game --script res://../tools/dev/playtest_shot.gd
## Ergebnis: docs/screenshots/playtest/pc_*.png. Die Bilder mit echter Tastatur
## und dem Teilen-Dialog stammen vom Emulator (adb screencap).

const OUT := "res://../docs/screenshots/playtest/"

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func go(scene: String, pause: float = 0.6) -> void:
	change_scene_to_file(scene)
	await create_timer(pause).timeout

func _run() -> void:
	await process_frame
	var dir := ProjectSettings.globalize_path("user://")
	if not dir.replace("\\", "/").contains("build/t1/appdata"):
		print("FAIL Benutzerordner ist nicht der umgeleitete: ", dir)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(540, 1200)
	var gs := root.get_node("GameState")
	for f in ["user://progress.save", "user://progress_test.save", "user://test_mode.flag", "user://playtest_notizen.txt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	gs.save_path = "user://progress.save"
	gs.test_mode = false
	gs._load()
	for i in 5:
		gs.complete_level("w01_%02d" % (i + 1), i < 4, i < 3)
	gs.set_map_pos(1, "w01_05")
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	title.set("intro_played", true)

	await go("res://scenes/ui/settings_menu.tscn")
	await snap("pc_einstellungen_aus")
	current_scene.test_btn.pressed.emit()
	await process_frame
	await snap("pc_einstellungen_an")
	gs.set_map_pos(3, "w03_04")
	var map: GDScript = load("res://scripts/ui/world_map.gd")
	map.set("open_overview", true)
	await go("res://scenes/ui/world_map.tscn", 0.9)
	await snap("pc_karte_welten_test")
	await go("res://scenes/ui/world_map.tscn", 0.9)
	await snap("pc_karte_welt3_test")

	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("next_level_path", "res://levels/w01_04.level")
	await go("res://scenes/puzzle/puzzle_level.tscn", 1.0)
	var lv: Node = current_scene
	lv.hud.hide_notes()
	lv.act_walk([["m", 1]])
	await create_timer(0.8).timeout
	lv.hud.open_pause()
	await snap("pc_pause")
	lv.hud.pause_overlay.find_child("NoteButton", true, false).pressed.emit()
	await snap("pc_notizfeld")
	var panel: Node = lv.hud.note_panel
	panel.edit.text = "Hier hakt der Wurf"
	panel.save()
	await snap("pc_notizfeld_gespeichert")
	var pp: GDScript = load("res://scripts/ui/playtest_panel.gd")
	pp.set("keyboard_sim", 560.0)
	panel.edit.text = "Hier hakt der Wurf"
	await snap("pc_notizfeld_tastatur_simuliert")
	pp.set("keyboard_sim", -1.0)
	for f in ["user://progress.save", "user://progress_test.save", "user://test_mode.flag", "user://playtest_notizen.txt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	quit()
