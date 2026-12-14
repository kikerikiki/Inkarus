extends SceneTree

## Lauf T8, Strang M: Messung Bild gegen Musik (Fenster, mit Ton).
##   godot --path game --script res://../tools/dev/t8_musik_messung.gd -- [Läufe] [Ausgabe.json]
## Je Folge `Läufe` Durchläufe (Vorgabe 6): Abstand zwischen dem Frame mit dem ersten
## Videobild und dem Ton, mit der Latenz des AudioServers einzeln ausgewiesen.
##   code_ms     Aufruf von play() minus Erkennung des ersten Bildes (im Code)
##   frame_ms    Ende des Frames, der das erste Videobild zeichnet, minus Erkennung
##   alpha_ms    erster Frame mit sichtbarem Alpha (Blende des Bildes > 0) minus Erkennung
##   mix_ms      Zeit bis zum nächsten Mischen (AudioServer, beim Start)
##   latency_ms  Ausgabelatenz des Treibers (AudioServer, beim Start)
##   ton_minus_bild_ms = (code_ms + mix_ms + latency_ms) - frame_ms
## Zweiter Teil: die Schleife (loop_offset) über AudioEffectCapture mitgeschnitten und
## als f32 nach build/t8/m/seam_<folge>.f32 geschrieben (Auswertung in Python).

const FOLGEN := ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]
var SEQ: GDScript
var music: Node
var gs: Node

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 6
	var out_path := args[1] if args.size() > 1 else "C:/dev/Inkarus/build/t8/m/messung.json"
	gs = root.get_node("GameState")
	music = root.get_node("Music")
	gs.save_path = "user://t8_messung.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	SEQ = load("res://scripts/ui/story_sequence.gd")
	root.size = Vector2i(360, 640)
	var result := {"mix_rate": AudioServer.get_mix_rate(), "driver": AudioServer.get_output_device(), "folgen": {}, "seam": {}}
	music.play_world(2)
	await create_timer(0.5).timeout
	for name in FOLGEN:
		var rows: Array = []
		for r in runs:
			rows.append(await _lauf(name))
			await create_timer(1.8).timeout
		result["folgen"][name] = rows
		print("%s: %s" % [name, rows.map(func(x: Dictionary) -> String: return "%.1f" % x.get("ton_minus_bild_ms", -999))])
	for name in FOLGEN:
		result["seam"][name] = await _seam(name)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	gs.wipe()
	quit(0)

func _lauf(name: String) -> Dictionary:
	var h := Control.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(h)
	var seq = SEQ.play(h, name)
	var t_frame := 0
	var t_alpha := 0
	var slot: Control = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if slot == null and seq._stage != null and seq._stage.get_child_count() > 0:
			slot = seq._stage.get_child(0)
		if not seq.music_log.is_empty():
			if t_frame == 0 and now >= int(seq.music_log["picture_us"]):
				t_frame = now
			if t_alpha == 0 and slot != null and seq.modulate.a * slot.modulate.a > 0.0 and slot.picture_ready:
				t_alpha = now
			if t_frame > 0 and t_alpha > 0:
				break
	var res := {}
	var log: Dictionary = seq.music_log
	var sl: Dictionary = music.story_log
	if not log.is_empty() and t_frame > 0:
		var pic := int(log["picture_us"])
		var code := (int(log["music_us"]) - pic) / 1000.0
		var mix := float(sl.get("next_mix", 0.0)) * 1000.0
		var lat := float(sl.get("latency", 0.0)) * 1000.0
		var frame := (t_frame - pic) / 1000.0
		res = {"code_ms": code, "frame_ms": frame, "alpha_ms": (t_alpha - pic) / 1000.0 if t_alpha > 0 else -1.0,
			"mix_ms": mix, "latency_ms": lat, "video": slot != null and slot.video_ok,
			"video_pos": log.get("video_pos", 0.0), "ton_minus_bild_ms": code + mix + lat - frame}
	seq._skip.pressed.emit()
	await create_timer(0.6).timeout
	h.queue_free()
	return res

## Loop: ab length - 1,0 s vier Sekunden mitschneiden.
func _seam(name: String) -> Dictionary:
	var st := load("res://audio/geschichte/%s.ogg" % name) as AudioStreamOggVorbis
	var bus_name := "Messung"
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectCapture.new())
	var idx := AudioServer.get_bus_index(bus_name)
	var cap := AudioServer.get_bus_effect(idx, 0) as AudioEffectCapture
	cap.clear_buffer()
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.stream = st
	root.add_child(p)
	var start_pos := st.get_length() - 1.0
	var t0 := Time.get_ticks_usec()
	p.play(start_pos)
	var samples := PackedVector2Array()
	while (Time.get_ticks_usec() - t0) < 3500000:
		await process_frame
		var n := cap.get_frames_available()
		if n > 0:
			samples.append_array(cap.get_buffer(n))
	p.stop()
	p.queue_free()
	var bytes := PackedFloat32Array()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes[i * 2] = samples[i].x
		bytes[i * 2 + 1] = samples[i].y
	var f := FileAccess.open("C:/dev/Inkarus/build/t8/m/seam_%s.f32" % name, FileAccess.WRITE)
	f.store_buffer(bytes.to_byte_array())
	f.close()
	return {"frames": samples.size(), "start_pos": start_pos, "loop_offset": st.loop_offset, "loop": st.loop}
