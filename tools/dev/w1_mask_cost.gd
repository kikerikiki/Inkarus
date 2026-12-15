extends SceneTree

## Lauf W1, D: Kosten der kalten Maskenbauten (us), je Schritt einzeln.
func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://w1_mask.save"
	gs.progress = {}
	cls.next_level_path = "res://levels/rooms/w03_09_02.txt"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	scene.arcs.clear()   # nichts planen lassen
	scene.set_process(false)
	var AM: GDScript = load("res://scripts/puzzle/arc_mask.gd")
	var SA: GDScript = load("res://scripts/puzzle/shot_arc.gd")
	for k in 6:
		var t := Time.get_ticks_usec()
		AM.shot(Vector2.from_angle(float(k * 3) * PI / 12.0))
		print("shot dir %d: %d us" % [k * 3, Time.get_ticks_usec() - t])
	for strips in [["stacheln"], ["radiergummi", "gefahr_rand"], ["schere"], ["pfuetze_wasser"], ["presse_ruhe", "presse_schlag"]]:
		var t2 := Time.get_ticks_usec()
		AM.strip_in_cell(strips, 0.0)
		print("strip %s: %d us" % [strips, Time.get_ticks_usec() - t2])
	var t3 := Time.get_ticks_usec()
	AM.figure_frames(scene.player_sprite, &"jump", false, SA.jump_pos(scene._sprite_rest))
	print("figure jump: %d us" % (Time.get_ticks_usec() - t3))
	t3 = Time.get_ticks_usec()
	AM.figure_frames(scene.player_sprite, &"jump", true, SA.jump_pos(scene._sprite_rest))
	print("figure jump mirrored: %d us" % (Time.get_ticks_usec() - t3))
	quit(0)
