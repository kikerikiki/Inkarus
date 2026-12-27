extends SceneTree
## Lauf N17: liest Filme mit Godots eigenem Theora-Decoder aus, Bild k zur Zeit (k + 0,5) / fps, und schreibt
## jedes Bild auf ein Sechzehntel gemittelt (RGB) in eine Rohdatei. `n17_filme.py` vergleicht damit alt und neu.
## Grund: ffmpeg liest dunkle Theora-Filme stellenweise falsch (grüne oder braune Streifen), Godot nicht.
## Aufruf: godot --path game --fixed-fps <4 x fps> --script <abs>/n17_film_dump.gd -- <ziel.raw> <film.ogv> <fps> <bilder> [voll]
func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var fps := float(a[2])
	var total := int(a[3])
	var voll := a.size() > 4 and a[4] == "voll"
	var s := VideoStreamTheora.new()
	s.file = a[1]
	var p := VideoStreamPlayer.new()
	p.stream = s
	root.add_child(p)
	p.play()
	var f := FileAccess.open(a[0], FileAccess.WRITE)
	var last := PackedByteArray()
	var k := 0
	var guard := 0
	while k < total and guard < total * 12:
		await process_frame
		guard += 1
		if p.is_playing() and p.stream_position * fps < float(k) + 0.45:
			continue
		var img := p.get_video_texture().get_image()
		if img != null and not img.is_empty():
			img.convert(Image.FORMAT_RGB8)
			if not voll:
				for _i in 4:
					img.shrink_x2()   # genaue Flächenmittelung 16 x 16
			last = img.get_data()
		f.store_buffer(last)
		k += 1
	f.close()
	print("FILM %s bilder=%d" % [a[1].get_file(), k])
	quit()
