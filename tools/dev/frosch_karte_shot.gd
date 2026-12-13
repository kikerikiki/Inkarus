extends SceneTree

## Lauf S2, A2: Bild der Frosch-Karte (Weltkarte nach der Bildfolge welt3), nur mit Fenster.
##   godot --path game --script res://../tools/dev/frosch_karte_shot.gd
## Eigener save_path; mit eigenem APPDATA aufrufen.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://frosch_karte_shot.save"
	gs.progress = {}
	gs.notes = {"seq:welt3": true}
	gs.skins_shown = {}
	gs.settings["skin"] = "schwarz"
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await create_timer(1.0).timeout
	var SR: GDScript = load("res://scripts/ui/skin_reveal.gd")
	SR.show_pending(current_scene, "welt3")
	var out := ProjectSettings.globalize_path("res://../docs/screenshots/s2/a2/")
	for t: Array in [["frosch_karte_1", 1.0], ["frosch_karte_2", 3.5]]:
		await create_timer(float(t[1])).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + str(t[0]) + ".png")
	print("Bild: Frosch-Karte, getragen: ", gs.settings["skin"])
	quit(0)
