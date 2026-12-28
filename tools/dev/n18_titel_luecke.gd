extends SceneTree
## Lauf N18: läuft der Titel in Echtzeit ohne Lücke vom Vorspann in die Schleife? Zählt Bilder, in denen in der Mitte
## nur die leere Randfarbe steht. Echter Tontreiber (Ton stumm), weil der Wechsel an der Musikzeit hängt.
func _initialize() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	root.get_node("GameState").save_path = "user://n18_titel.save"
	var t: Control = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(t)
	var leer := 0
	var von := -1.0
	var bis := -1.0
	var bilder := 0
	var t0 := Time.get_ticks_msec()
	var wechsel := -1.0
	while Time.get_ticks_msec() - t0 < 32000:
		await RenderingServer.frame_post_draw
		var s := (Time.get_ticks_msec() - t0) / 1000.0
		if wechsel < 0.0 and t.state == 1:
			wechsel = s
		if s < 0.5 or s > 25.0:
			bilder += 1
			var img := root.get_texture().get_image()
			var rand: Color = t.EDGE
			var gleich := 0
			for q in [Vector2(0.5, 0.3), Vector2(0.4, 0.5), Vector2(0.6, 0.6), Vector2(0.5, 0.9)]:
				var c := img.get_pixelv(Vector2i(Vector2(img.get_size()) * q))
				if absf(c.r - rand.r) + absf(c.g - rand.g) + absf(c.b - rand.b) < 0.02:
					gleich += 1
			if gleich == 4:
				leer += 1
				if von < 0.0:
					von = s
				bis = s
		await process_frame
	print("TITEL bilder=%d leer=%d von=%.3f bis=%.3f wechsel=%.3f abweichung=%s" % [bilder, leer, von, bis, wechsel, t.max_drift])
	quit()
