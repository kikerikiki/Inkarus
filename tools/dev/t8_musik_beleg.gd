extends SceneTree

## Lauf T8, Strang M: Beleg-Video einer Bildfolge MIT Ton (Fenster, `--write-movie`).
##   godot --path game --resolution 360x640 --fixed-fps 30 --write-movie <ordner>/<folge>.avi \
##     --script res://../tools/dev/t8_musik_beleg.gd -- <folge> <Sekunden nach dem ersten Bild>
## Spielt die Folge wie im Spiel (Overlay über der Karte, Musik der Welt davor), tippt
## jedes Bild nach seiner normalen Dauer weiter (Einmal-Videos laufen aus, dann der Tipp)
## und schreibt in <ordner>/<folge>.txt, in welcher Sekunde des Films das erste Bild
## stand (dort schneidet ffmpeg zu) und wann getippt wurde.

var SEQ: GDScript
var movie_fps := 30.0

func _init() -> void:
	_run()

func t() -> float:
	return Engine.get_frames_drawn() / movie_fps

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var name := args[0]
	var length := float(args[1])
	var gs := root.get_node("GameState")
	var music := root.get_node("Music")
	gs.save_path = "user://t8_beleg.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	SEQ = load("res://scripts/ui/story_sequence.gd")
	var world := {"intro": 1, "welt1": 1, "welt2": 2, "welt3": 3, "welt4": 4, "finale": 5}[name] as int
	music.play_world(world if name != "intro" else 1)
	var bg := ColorRect.new()
	bg.color = Color(0.96, 0.94, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	for i in 30:
		await process_frame   # 1 s Weltmusik zu hören, dann die Folge
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var seq = SEQ.play(host, name)
	var log: Array = []
	var t_open := t()
	while seq.music_log.is_empty() and t() - t_open < 10.0:
		await process_frame
	var t_first := t()
	log.append("erstes Bild (Musik startet): Film-Sekunde %.2f, Musik-Offset %.1f, Videoposition %.3f" % [t_first, seq.music_log.get("offset", -1.0), seq.music_log.get("video_pos", -1.0)])
	var story: GDScript = load("res://scripts/universally/story.gd")
	var list: Array = story.frames(name)
	var n := 0
	while t() - t_first < length:
		await process_frame
		if seq._busy or seq._finishing or seq.current_slot() == null:
			continue
		var dauer := float(list[mini(seq.index, list.size() - 1)]["dauer"])
		var shown: float = seq._clock - seq._shown_at
		# Schleifenbild: nach seiner Dauer; Einmal-Video: wenn es zu Ende gelaufen ist.
		var cur = seq.current_slot()
		var reif: bool = cur.held if cur.is_einmal() else shown >= dauer
		if reif and shown >= 1.0 and seq.index + 1 < list.size():
			var from_i: int = seq.index
			seq._last_tap = -100.0
			seq.tap_screen()
			n += 1
			log.append("Tipp %d bei Film-Sekunde %.2f (Bild %d -> %d, Musik-Position %.2f s)" % [n, t(), from_i + 1, seq.index + 1, music.story_player().get_playback_position()])
	log.append("Ende der Aufnahme: Film-Sekunde %.2f, Musik-Position %.2f s" % [t(), music.story_player().get_playback_position()])
	var f := FileAccess.open(OS.get_cmdline_user_args()[2] if args.size() > 2 else "C:/dev/Inkarus/build/t8/m/movie/%s.txt" % name, FileAccess.WRITE)
	f.store_string("\n".join(log) + "\n")
	f.close()
	quit(0)
