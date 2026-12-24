extends SceneTree

## Lauf N16, C2: Bild 2 der Folge nach Welt 4 im Export (Anfang, Mitte, Ende), 9:16.
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABSOLUTER Pfad>/tools/dev/n16_film_shot.gd -- --out=<Ordner>

func _init() -> void:
	_run()

func shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg(path, 0.9)

func _run() -> void:
	await process_frame
	root.size = Vector2i(1080, 1920)
	var out := OS.get_cmdline_user_args()[0].substr(6)
	var pl := VideoStreamPlayer.new()
	pl.stream = load("res://textures/geschichte/welt4/02.ogv")
	pl.expand = true
	root.add_child(pl)
	var v := root.get_visible_rect().size
	pl.size = Vector2(v.y * 640.0 / 1110.0, v.y)  # füllt die Höhe, seitlich minimal beschnitten
	pl.position.x = (v.x - pl.size.x) / 2.0
	pl.play()
	for e: Array in [["anfang", 3.0], ["mitte", 10.0], ["ende", 14.7]]:
		while pl.is_playing() and pl.stream_position < float(e[1]):
			await process_frame
		print(e[0], " ", pl.stream_position)
		await shot("%s/welt4_02_%s.jpg" % [out, e[0]])
	quit(0)
