extends SceneTree

## Lauf W1, Strang D (Teil C): Naht der Schleife im Spiel mitschneiden (Fenster, mit Ton).
##   godot --path game --script res://../tools/dev/w1_musik_messung.gd -- [Ausgabeordner]
## Je Folge ab `Länge - 1,0 s` dreieinhalb Sekunden über AudioEffectCapture als f32
## nach <Ausgabeordner>/seam_<folge>.f32 (Auswertung: tools/dev/w1_naht_analyse.py).

const FOLGEN := ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir := args[0] if args.size() > 0 else "C:/dev/Inkarus/build/w1/d/naht"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://w1_musik_messung.save"
	gs.progress = {}
	gs.notes = {}
	var result := {"mix_rate": AudioServer.get_mix_rate(), "seam": {}}
	for name in FOLGEN:
		result["seam"][name] = await _seam(name, out_dir)
		print("%s: %s" % [name, result["seam"][name]])
	var f := FileAccess.open(out_dir + "/messung.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	gs.wipe()
	quit(0)

func _seam(name: String, out_dir: String) -> Dictionary:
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
	var f := FileAccess.open("%s/seam_%s.f32" % [out_dir, name], FileAccess.WRITE)
	f.store_buffer(bytes.to_byte_array())
	f.close()
	return {"frames": samples.size(), "start_pos": start_pos, "loop_offset": st.loop_offset, "loop": st.loop, "length": st.get_length()}
