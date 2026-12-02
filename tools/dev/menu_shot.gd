extends SceneTree

## Bilder aller Menüs, des HUDs und der Tintenanzeige (Grafikpaket, Phase 1).
## Nur mit Fenster:
##   godot --path game --script res://../tools/dev/menu_shot.gd -- [breite] [höhe]
## Ergebnis: build/menu/<name>.png

const OUT := "res://../build/menu/"

func _init() -> void:
	_run()

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func go(scene: String, pause: float = 0.5) -> void:
	change_scene_to_file(scene)
	await create_timer(pause).timeout

func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(int(args[0]), int(args[1])) if args.size() > 1 else Vector2i(540, 1200)
	var gs := root.get_node("GameState")
	gs.save_path = "res://../build/menu-shot.save"
	gs.progress = {}
	for i in 5:
		gs.progress["w01_%02d" % (i + 1)] = {"done": true, "thrifty": i < 4, "drop": i < 3}
	gs.settings["skin"] = "schwarz"
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	title.set("intro_played", true)
	await go("res://scenes/ui/title_screen.tscn", 1.0)
	await snap("titel")
	current_scene.play_btn.button_pressed = true
	await go("res://scenes/ui/settings_menu.tscn")
	await snap("einstellungen")
	await go("res://scenes/ui/skin_select.tscn")
	await snap("skins")
	current_scene.get_node("List").scroll_vertical = 2000
	await process_frame
	await snap("skins_unten")
	await go("res://scenes/ui/world_map.tscn", 0.8)
	await snap("levelkarte")
	current_scene._open_notes()
	await create_timer(0.3).timeout
	await snap("notizen")
	var map: GDScript = load("res://scripts/ui/world_map.gd")
	map.set("open_overview", true)
	await go("res://scenes/ui/world_map.tscn", 0.6)
	await snap("weltkarte")
	current_scene._show_credits()
	await create_timer(0.8).timeout
	await snap("abspann")
	var seq: GDScript = load("res://scripts/ui/story_sequence.gd")
	seq.set("pending", "intro")
	await go("res://scenes/ui/story_sequence.tscn", 0.8)
	await snap("geschichte")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("next_level_path", "res://levels/w01_04.level")
	await go("res://scenes/puzzle/puzzle_level.tscn", 1.0)
	var lv: Node = current_scene
	lv.hud.hide_notes()
	await snap("hud_voll")
	# Tintenanzeige: gestellte Zustände derselben Reihe
	var states := [[0, 4, 0], [1, 4, 1], [3, 4, 2], [4, 4, 3]]
	for i in states.size():
		var s: Array = states[i]
		lv.hud.set_ink(s[0], s[1], s[2])
		lv._inkbar.update_value(s[0], s[1], s[2])
		if i == 1:
			await create_timer(0.12).timeout
			await snap("tinte_wurf")
		await create_timer(0.5).timeout
		await snap("tinte_%d" % i)
	lv.hud.undo_button.dimmed = false
	lv.hud.open_pause()
	await create_timer(0.3).timeout
	await snap("pause")
	lv.hud.close_pause()
	for stars in [1, 2, 3]:
		var flags: Array[bool] = [true, stars > 1, stars > 2]
		var kept: Array[bool] = [true, false, stars == 2]
		lv.hud.show_level_end("Kurzer Name" if stars == 1 else "Die Stufe", flags, kept, stars > 1, stars == 3,
			"Er sprang, und das Papier gab unter ihm nach wie Schnee im März.", false)
		await create_timer(1.0).timeout
		await snap("levelende_%d" % stars)
		lv.hud.close_win_overlay()
		await process_frame
	lv._open_feedback()
	await create_timer(0.3).timeout
	await snap("feedback")
	quit()
