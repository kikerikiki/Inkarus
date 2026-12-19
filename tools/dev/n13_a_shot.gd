extends SceneTree

## Lauf N13 A: Bilder vom letzten Bild der Schluss-Bildfolge (Anfang, Mitte, Ende des Films), 1080×1920.
##   export APPDATA="C:\dev\Inkarus\build\n13\a\appdata" INKARUS_LANG=de
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/tools/dev/n13_a_shot.gd -- <Ausgabeordner>
func _init() -> void:
	_run()

func snap(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("  Bild ", name, " ", img.get_size())
	img.save_jpg(out.path_join(name + ".jpg"), 0.92)

func _run() -> void:
	await process_frame
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var gs := root.get_node("GameState")
	gs.save_path = "user://n13-a-shot.save"
	gs.progress = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(1080, 1920)
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var seq = (load("res://scripts/ui/story_sequence.gd") as GDScript).play_frame(host, "finale", 4)
	var s = null
	var t0 := Time.get_ticks_msec()
	while (s == null or not s.has_video()) and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
		s = seq.current_slot()
	# 0,6 s Filmzeit
	while s.has_video() and s._player.stream_position < 0.6:
		await process_frame
	await snap(out, "bildfolge_20_anfang")
	while s.has_video() and s._player.stream_position < 6.0:
		await process_frame
	await snap(out, "bildfolge_20_mitte")
	var u0 := Time.get_ticks_msec()
	while not s.held and Time.get_ticks_msec() - u0 < 12000:
		await process_frame
	await create_timer(1.0).timeout
	print("  gehalten: ", s.held)
	await snap(out, "bildfolge_20_ende")
	gs.wipe()
	quit(0)
