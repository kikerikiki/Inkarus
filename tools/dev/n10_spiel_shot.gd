extends "res://../tools/dev/n10_r_shot.gd"

## Lauf N10: Welt-2-Räume so, wie das Spiel sie zeigt (ganzes Level geöffnet, Raum im Level betreten).
## Über eine einzelne Raumdatei geöffnet zählt die Lochzahl anders, darum dieses Werkzeug.
##   godot --resolution 1080x1920 --path game --script res://../tools/dev/n10_spiel_shot.gd -- --out=<ABSOLUTER Ordner>


func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	prepare("n10_spiel_shot")
	root.size = SIZE
	for e: Array in [["w02_12", 0], ["w02_12", 1], ["w02_03", 2]]:
		gs.notes = {}
		cls.set("theme_override_world", 0)
		cls.next_level_path = load("res://scripts/puzzle/level_catalog.gd").path_for(e[0])
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await wait(1.0)
		scene = current_scene
		scene.hud.hide_notes()
		scene.hud.set_tip("")
		if int(e[1]) > 0:
			scene._enter_room(int(e[1]))
			scene.apply_camera(int(e[1]))
			scene.backdrop.jump()
			scene._place_player()
		await wait(2.5)
		scene.hud.hide_notes()
		await wait(0.3)
		var rid := "%s_%02d" % [e[0], int(e[1]) + 1]
		var w = room().wall_painter
		print("LOCH ", rid, " soll=", w.hole_count(), " ist=", w.holes.size())
		var img := await shot(rid)
		if rid == "w02_12_02" and not w.holes.is_empty():
			crop_2x(img, w.holes[0]["c"], Vector2(4.0, 3.0), "w02_12_02_loch_2x")
	quit()
