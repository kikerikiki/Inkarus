extends "res://../tools/dev/n9_e_base.gd"

## Lauf N12 B5: Messung der Waagenbewegung (Dev-Werkzeug, kein Test).
##   godot --path game --script res://../tools/dev/n12_b_waage_probe.gd -- --raum=w02_05_01 --vor=1 [--fps=60]

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var rid := "w02_05_01"
	var pre := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--raum="):
			rid = a.substr(7)
		if a.begins_with("--vor="):
			pre = int(a.substr(6))
	prepare("n12_b_waage_probe")
	await open_real(rid)
	var acts: Array = solutions[rid]["actions"]
	for i in pre:
		await act(acts[i])
	var rm = room()
	var l: Vector2i = rm.data.scale_l
	var r: Vector2i = rm.data.scale_r
	print("Schalen ", l, r, " Aktion ", acts[pre], " statues=", scene.state.statues.keys())
	for c in [Vector2i(4,4),Vector2i(4,5),Vector2i(4,6)]:
		print("  Zelle ", c, " global ", rm.to_global(rm.grid.cell_center(c)))
	var a: Array = acts[pre]
	if a[0] == "t":
		var ev: Array = PR.apply_throw(rm.data, scene.state.clone(), cell_of(a[1]))
		print("EVENTS ", ev)
	if a[0] == "t":
		scene.act_throw(cell_of(a[1]))
	else:
		scene.act_step(int(a[1]))
	var t0 := Time.get_ticks_msec()
	var last := ""
	var frames: Array = []
	var want := [0.1, 0.3, 0.45, 0.52, 0.56, 0.62, 0.7, 0.9]
	for i in 240:
		await process_frame
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		var pl: float = rm.mech_at(l).pan_y()
		var pr: float = rm.mech_at(r).pan_y()
		var shots: int = scene.anim.shots().size()
		var echoes := []
		for e in rm.echo_sprites():
			echoes.append("%s@%.1f,%.1f" % [e.phase, e.global_position.x, e.global_position.y])
		var s := "pl=%.2f pr=%.2f shots=%d %s st=%s" % [pl, pr, shots, echoes, scene.state.statues.keys()]
		while not want.is_empty() and t >= want[0]:
			want.pop_front()
			await RenderingServer.frame_post_draw
			frames.append(root.get_texture().get_image())
		if s != last:
			print("%.3f  %s" % [t, s])
			last = s
	var sheet := Image.create(540 * 4, 800, false, Image.FORMAT_RGB8)
	for i in frames.size():
		var im: Image = frames[i]
		im.convert(Image.FORMAT_RGB8)
		var cr := im.get_region(Rect2i(0, 480, 540, 400))
		sheet.blit_rect(cr, Rect2i(0, 0, 540, 400), Vector2i((i % 4) * 540, (i / 4) * 400))
	sheet.save_png(OS.get_environment("PROBE_OUT"))
	quit()
