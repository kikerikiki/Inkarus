extends SceneTree

## Lauf T8, B5: Farbsprung zwischen dem letzten Videobild und dem Endbild `NN_ende`.
## Je Einmal-Video (Fenster, echtes Video): das festgehaltene letzte Videobild
## (Tippt der Spieler nicht, bleibt dieses stehen; mit Tipp blendet das Endbild
## darüber) gegen das Endbild als PNG-Quelle und als importiertes WebP.
## Gemeldet: mittlere Verschiebung je Farbkanal (vorzeichenbehaftet, 0..255),
## mittlere und größte Abweichung, PSNR. Ein Farbsprung zeigt sich als
## Verschiebung des Mittelwerts; Rauschen nicht.
##   godot --path game --script res://../tools/dev/t8_ende_messung.gd

const FRAMES := [["intro", 1], ["intro", 2], ["intro", 3], ["welt1", 3], ["welt4", 3], ["finale", 3], ["finale", 4]]

func _init() -> void:
	_run()

func stats(a: Image, b: Image) -> Dictionary:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	if a.get_size() != b.get_size():
		b.resize(a.get_width(), a.get_height(), Image.INTERPOLATE_BILINEAR)
	var da := a.get_data()
	var db := b.get_data()
	var shift := [0.0, 0.0, 0.0]
	var se := 0.0
	var ad := 0.0
	var mx := 0
	var n := da.size() / 3
	for i in n:
		for c in 3:
			var d := int(db[i * 3 + c]) - int(da[i * 3 + c])
			shift[c] += d
			se += d * d
			ad += absi(d)
			mx = maxi(mx, absi(d))
	var mse := se / (n * 3.0)
	return {"shift_rgb": [shift[0] / n, shift[1] / n, shift[2] / n], "mittel_abw": ad / (n * 3.0), "max": mx,
		"psnr": 99.0 if mse == 0.0 else 10.0 * log(255.0 * 255.0 / mse) / log(10.0)}

func _run() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	gs.save_path = "user://t8_ende.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(360, 640)
	var SEQ: GDScript = load("res://scripts/ui/story_sequence.gd")
	var out := []
	for fr: Array in FRAMES:
		var h := Control.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(h)
		var seq = SEQ.play_frame(h, fr[0], fr[1])
		var t0 := Time.get_ticks_msec()
		var slot = null
		while Time.get_ticks_msec() - t0 < 30000:
			await process_frame
			if seq.current_slot() != null:
				slot = seq.current_slot()
				if slot.held and slot._end.visible and slot.video_ok == false:
					break
		var row := {"bild": "%s/%02d" % [fr[0], fr[1]]}
		if slot != null and slot._end.texture != null and slot.held and not slot.failed:
			var last: Image = slot._end.texture.get_image()
			var png := Image.load_from_file(ProjectSettings.globalize_path("res://textures/geschichte/%s/%02d_ende.png" % [fr[0], fr[1]]))
			var webp: Image = (load("res://textures/geschichte/%s/%02d_ende.png" % [fr[0], fr[1]]) as Texture2D).get_image()
			if webp.is_compressed():
				webp.decompress()
			row["video_gegen_png"] = stats(last.duplicate(), png.duplicate())
			row["video_gegen_webp"] = stats(last.duplicate(), webp.duplicate())
			row["png_gegen_webp"] = stats(png.duplicate(), webp.duplicate())
		else:
			row["fehler"] = "kein festgehaltenes Videobild (Video nicht gelaufen?)"
		print(row)
		out.append(row)
		seq._skip.pressed.emit()
		await create_timer(0.7).timeout
		h.queue_free()
	var f := FileAccess.open("C:/dev/Inkarus/build/t8/m/ende_messung.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	gs.wipe()
	quit(0)
