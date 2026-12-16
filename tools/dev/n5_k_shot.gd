extends SceneTree

## Lauf N5, Strang K: Belegbilder (Teil 1.8 und 1.9). Braucht ein Fenster:
##   export APPDATA="C:\dev\Inkarus\build\n5\k\appdata" INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n5_k_shot.gd -- --out=PFAD [--raum=w05_06_01]
## Bilder: koi_bogen_ungueltig (Ziehen auf ein ungültiges Ziel), koi_bogen_zittern (kurz nach dem Loslassen),
## koi_wasserring (Ziel im Fangbereich), koi_sprung_1..3 (Flug, über dem Fangfeld, Koi schwimmt mit dem Echo).

var scene: Node
var out := ""
var rid := "w05_06_01"

func _init() -> void:
	_run()

func shot(name: String) -> void:
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("Bild ", name)

func cell_of(a: Variant) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))

func send(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func slide(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame

func still() -> void:
	for i in 600:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await create_timer(0.3).timeout

func inky() -> Vector2:
	return scene.to_screen(scene.player_drawn() - scene.current_room().position)

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.save_path = "res://../build/n5/k/shot.save"
	gs.settings["reduce_motion"] = false
	root.size = Vector2i(720, 1280)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--raum="):
			rid = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	var dump: Dictionary = JSON.parse_string(FileAccess.open("res://../tools/dev/koi_solver.json", FileAccess.READ).get_as_text())
	var pick: Dictionary = {}
	var row: Dictionary = {}
	for smp: Dictionary in dump[rid]:
		var ok := true
		for a: Array in smp["path"]:
			ok = ok and (a[0] == "m" or a[0] == "t")
		if not ok:
			continue
		for r: Dictionary in smp["throws"]:
			if r["catch"] != null and r["kind"] == "rest" and not bool(r.get("dead", false)):
				pick = smp
				row = r
				break
		if not pick.is_empty():
			break
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.set("theme_override_world", 5)
	cls.set("next_level_path", "res://levels/rooms/%s.txt" % rid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await create_timer(1.2).timeout
	scene = current_scene
	scene.hud.hide_notes()
	await still()
	for a: Array in pick["path"]:
		if a[0] == "m":
			scene.act_step(int(a[1]))
		else:
			scene.act_throw(cell_of(a[1]))
		await still()
	# 1. ungültiges Ziel: ganz oben rechts (zu weit)
	var far := Vector2i(scene.data.cols - 2, 1)
	await send(inky(), true)
	await slide(scene.cell_screen(far))
	await shot("koi_bogen_ungueltig")
	await send(scene.cell_screen(far), false)
	await create_timer(0.07).timeout
	await shot("koi_bogen_zittern")
	await still()
	# 2. Wasserring: Ziel im Fangbereich
	var target := cell_of(row["t"])
	await send(inky(), true)
	await slide(scene.cell_screen(target))
	await shot("koi_wasserring")
	await send(scene.cell_screen(target), false)
	# 3. Sprung: Flug, über dem Fangfeld, Koi mit Echo
	var kn: Array = scene.current_room().koi_nodes()
	var base: Array = []
	for n in kn:
		base.append(n.position)
	var got1 := false
	var got2 := false
	for i in 400:
		await process_frame
		var t: float = scene.anim.clock
		if not got1 and scene.anim.catch_landed_at < 0.0 and i > 12:
			got1 = true
			await shot("koi_sprung_1_flug")
		if not got2 and scene.anim.catch_landed_at >= 0.0:
			got2 = true
			await shot("koi_sprung_2_ueber_fangfeld")
			for k in 8:
				await process_frame
			await shot("koi_sprung_3_schwimmt")
			break
	await still()
	quit(0)
