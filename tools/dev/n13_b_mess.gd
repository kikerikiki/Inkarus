extends SceneTree

## Lauf N13, Strang B: misst, wie weit Film und Musik nach 85 s echter Laufzeit auseinanderliegen. Echtzeit, nicht
## headless, kein --fixed-fps; auf dem Export-Paket:
##   godot --resolution 1080x1920 --main-pack <pck> --script <ABS>/n13_b_mess.gd [-- --ohne-nachfuehren]
## Gemessen wird `VideoStreamPlayer.stream_position` gegen die Abspielzeit der Musik
## (`Music.story_time()` = get_playback_position() + get_time_since_last_mix() - Ausgabelatenz) und gegen die rohe
## `get_playback_position()` des Players. Alle 5 s eine Zeile, bei 85 s echter Laufzeit die Messung.
const SAVE := "user://n13-b-mess.save"
const AT := 85.0

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var music: Node = root.get_node("Music")
	gs.save_path = SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	gs._load(false)
	gs.wipe()
	var AF: GDScript = load("res://scripts/ui/abspann_film.gd")
	var holder := Node.new()
	root.add_child(holder)
	var film = AF.play(holder, root.get_visible_rect().size)
	film.track_enabled = not OS.get_cmdline_user_args().has("--ohne-nachfuehren")
	while not film.music_started:
		await process_frame
	var t0 := Time.get_ticks_msec()
	print("Nachführen: %s, Auflösung %s, Ausgabelatenz %.3f s" % [str(film.track_enabled), str(root.get_visible_rect().size), AudioServer.get_output_latency()])
	var next := 5.0
	var sp: AudioStreamPlayer = music.story_player()
	while true:
		await process_frame
		var el := float(Time.get_ticks_msec() - t0) / 1000.0
		if el >= next or el >= AT:
			var v: float = film.video_time()
			var m: float = music.story_time()
			print("  echt %.2f s | Film %.3f | Musik %.3f (roh %.3f) | Film-Musik %+.3f" % [el, v, m, sp.get_playback_position(), v - m])
			next += 5.0
			if el >= AT:
				var v2: float = film.video_time()
				var m2: float = music.story_time()
				print("MESSUNG 85 s: Film %.3f s, Musik %.3f s, Abstand %+.3f s, größter Abstand %.3f s, Nachführungen %d" % [v2, m2, v2 - m2, film.max_drift, film.reseeks])
				break
	film.done = true
	music.story_end(film, 0.05)
	quit(0)
