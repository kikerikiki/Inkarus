extends SceneTree

## Lauf N19: Rechenzeit des Filmplayers je Filmbild (Dekodieren, Farbumrechnung, Hochladen), gemessen zwischen zwei Knoten, die vor
## und nach dem Player in derselben Runde drankommen. Auf dem Paket, mit Fenster:
##   godot --path <leer> --main-pack <pck> --script <ABS>/n19_dekoder.gd -- <film> [<film> ...]
class Uhr:
	extends Node
	var us := 0
	func _notification(w: int) -> void:
		if w == NOTIFICATION_READY:
			set_process_internal(true)
		elif w == NOTIFICATION_INTERNAL_PROCESS:
			us = Time.get_ticks_usec()

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	for film: String in OS.get_cmdline_user_args():
		var a := Uhr.new()
		var p := VideoStreamPlayer.new()
		var b := Uhr.new()
		p.stream = load(film)
		p.volume_db = -80.0
		for n: Node in [a, p, b]:
			root.add_child(n)
		p.play()
		var neu := [0]
		p.get_video_texture().property_list_changed.connect(func() -> void: neu[0] += 1)
		var zeiten: Array[float] = []
		while p.is_playing() and zeiten.size() < 450:
			await process_frame
			if neu[0] > 0:
				zeiten.append((b.us - a.us) / 1000.0 / neu[0])
				neu[0] = 0
		zeiten.sort()
		var s := 0.0
		for z in zeiten:
			s += z
		print("DEKODER %s Bilder %d Mittel %.2f ms Median %.2f 95%% %.2f längstes %.2f, Größe %s" % [film.get_file().get_basename() + " " + film.get_base_dir().get_file(), zeiten.size(), s / maxi(zeiten.size(), 1), zeiten[zeiten.size() / 2], zeiten[int(zeiten.size() * 0.95)], zeiten[-1], p.get_video_texture().get_size()])
		for n: Node in [a, p, b]:
			n.queue_free()
		await process_frame
	quit()
