extends SceneTree
## Lauf N18: spielt Filme aus dem Paket (oder von der Platte) wie das Spiel ab und meldet jedes Bild mit grellgrünen
## Flächen (Fehler des Theora-Decoders in dunklen Bildern), dazu das allererste sichtbare Bild und seine Zeit.
##   godot --path <leer> [--main-pack <pck>] --fixed-fps 30 --script <abs>/n18_gruen.gd -- <film> [<film> ...]
func _initialize() -> void:
	await process_frame
	for film in OS.get_cmdline_user_args():
		var st: VideoStream
		if film.begins_with("res://"):
			st = load(film)
		else:
			st = VideoStreamTheora.new()
			st.file = film
		var p := VideoStreamPlayer.new()
		p.stream = st
		root.add_child(p)
		p.play()
		var k := 0
		var treffer: Array = []
		var bilder := 0
		while p.is_playing() and k < 4000:
			await process_frame
			k += 1
			if not p.is_playing():
				break
			var img := p.get_video_texture().get_image()
			if img == null or img.is_empty():
				continue
			bilder += 1
			img.convert(Image.FORMAT_RGB8)
			img.resize(54, 94, Image.INTERPOLATE_NEAREST)
			var d := img.get_data()
			var g := 0
			for i in range(0, d.size(), 3):
				if d[i + 1] > 90 and d[i] < 40 and d[i + 2] < 40:
					g += 1
			if g > 10:
				treffer.append("%.2f:%d%%" % [p.stream_position, roundi(100.0 * g / 5076.0)])
		print("FILM %s bilder=%d gruen=%d %s" % [film.get_slice("textures/", 1), bilder, treffer.size(), " ".join(treffer.slice(0, 14))])
		p.queue_free()
		await process_frame
	quit()
