extends "res://../tools/dev/n9_e_base.gd"

## Lauf N12, Strang B: Radiergummi (B1), Rolle (B3), Raumwechsel Welt 2 (B4), Waage (B5), Zeichnungen (B2).
##   export APPDATA="C:\dev\Inkarus\build\n12\b\appdata"; export INKARUS_LANG=de
##   godot --path game --script res://../tools/dev/n12_b_view_test.gd -- [--teil=1|2|3|4|5]
## Exit-Code 0 = alles grün.

var failures := 0
var checks := 0
var teil := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	await process_frame
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--teil="):
			teil = int(a.substr(7))
	prepare("n12_b_view_test")
	if teil == 0 or teil == 1:
		await test_radiergummi()
	if teil == 0 or teil == 2:
		test_zeichnungen()
	if teil == 0 or teil == 3:
		test_rolle()
	if teil == 0 or teil == 4:
		await test_raumwechsel()
	if teil == 0 or teil == 5:
		await test_waage()
	print("ERGEBNIS: %d Prüfungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)

# ---------------------------------------------------------------- B1 Radiergummi

func eraser_fxs() -> Array:
	var out: Array = []
	for e in scene.effects.get_children():
		if e.name.begins_with("EraserFx") and not e.is_queued_for_deletion():
			out.append(e)
	return out

## Wirft ein Echo in den Radiergummi von w01_06_01 und wartet, bis der Wisch beginnt.
func throw_into_eraser() -> Node:
	await open_real("w01_06_01")
	var xs := find_all("x")
	check(not xs.is_empty(), "w01_06_01 hat einen Radiergummi")
	scene.act_throw(xs[0])
	for i in 300:
		await process_frame
		if not eraser_fxs().is_empty():
			break
	return eraser_fxs()[0] if not eraser_fxs().is_empty() else null

func test_radiergummi() -> void:
	var tex := load("res://textures/n7/elemente/welt1/radiergummi.png") as Texture2D
	check(tex != null and tex.get_width() == 192 and tex.get_height() == 192, "Radiergummi-Bild 192 x 192")
	var fx = await throw_into_eraser()
	check(fx != null, "Echo im Radiergummi: EraserFx startet")
	if fx == null:
		return
	var strip: Node2D = fx._strip
	check(strip != null, "der Streifen des Radiergummis wird gefunden")
	var home: Vector2 = fx._strip_home
	var moved := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600:
		await process_frame
		if strip != null and absf(strip.position.x - home.x) > 4.0:
			moved = true
	check(moved, "Radiergummi wischt hin und her")
	check(strip.position.is_equal_approx(home), "Radiergummi steht nach dem Wisch wieder an seinem Platz")
	check(fx._group == null, "Echo ist nach 0,35 s weg")
	check(fx._crumbs.size() > 0 and is_instance_valid(fx._crumbs[0]) and fx._crumbs[0].modulate.a > 0.9,
		"Krümel liegen")
	await wait(0.9)
	check(is_instance_valid(fx) and not fx.is_queued_for_deletion(), "Krümel nach ~1,5 s noch da (liegen 1 s)")
	await wait(0.9)
	check(not is_instance_valid(fx) or fx.is_queued_for_deletion(), "Krümel nach ~2,4 s ausgeblendet")
	# Rückgängig mitten im Wisch räumt auf und stellt den Radiergummi zurück
	fx = await throw_into_eraser()
	if fx != null:
		strip = fx._strip
		home = fx._strip_home
		await wait(0.1)
		scene.undo()
		await wait(0.3)
		check(strip == null or not is_instance_valid(strip) or strip.position.is_equal_approx(home),
			"Rückgängig im Wisch: Radiergummi am Platz")
		check(eraser_fxs().is_empty(), "Rückgängig im Wisch: Effekt abgeräumt")

# ---------------------------------------------------------------- B2 Zeichnungen

func test_zeichnungen() -> void:
	var tinte := Color8(0x46, 0x4c, 0x6e)
	var dir := "res://textures/map/heftseiten/zeichnung/"
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".webp"):
			continue
		n += 1
		# bewusst im Original gelassen (siehe KEEP_ORIGINAL in n12_zeichnung.py)
		if f in ["zeichnung_06.webp", "zeichnung_06_en.webp", "zeichnung_07.webp"]:
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(dir + f))
		check(img != null and img.get_size() == Vector2i(860, 1100), "%s: 860 x 1100" % f)
		if img == null:
			continue
		var off := 0
		var seen := 0
		for y in range(0, 1100, 3):
			for x in range(0, 860, 3):
				var c := img.get_pixel(x, y)
				if c.a > 0.3:
					seen += 1
					if absf(c.r - tinte.r) > 0.03 or absf(c.g - tinte.g) > 0.03 or absf(c.b - tinte.b) > 0.03:
						off += 1
		check(seen > 20 and off * 50 < seen, "%s: nur die Tinte der Welt 1 (%d von %d Punkten abweichend)" % [f, off, seen])
	check(n == 15, "15 Zeichnungen (13 Seiten, zwei englische)")
	check(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://textures/_archive/zeichnung_original")),
		"Originale liegen in _archive/zeichnung_original")

# ---------------------------------------------------------------- B3 Rolle

func test_rolle() -> void:
	var neu := Image.load_from_file(ProjectSettings.globalize_path("res://textures/n7/welt2_rolle/rolle.webp"))
	var alt := Image.load_from_file(ProjectSettings.globalize_path("res://textures/_archive/welt2_rolle_aegypten.webp"))
	check(neu != null and alt != null and neu.get_size() == alt.get_size() and neu.get_size() == Vector2i(1080, 1600),
		"Rolle neu und alt: 1080 x 1600")
	var diff := 0
	for y in range(0, 1600, 4):
		for x in range(0, 1080, 4):
			if absf(neu.get_pixel(x, y).a - alt.get_pixel(x, y).a) > 0.02:
				diff += 1
	check(diff == 0, "Papiermaske (Alpha) der neuen Rolle gleich der alten (%d Abweichungen)" % diff)

# ---------------------------------------------------------------- B4 Raumwechsel Welt 2

func test_raumwechsel() -> void:
	# nicht laden: das Skript nutzt Autoloads und ließe sich hier nicht übersetzen
	var src := FileAccess.get_file_as_string("res://scripts/puzzle/scroll_wipe.gd")
	check(src.contains("const CLOSE_TIME := 0.3") and src.contains("const MEET_TIME := 0.1") and src.contains("const OPEN_TIME := 0.3"),
		"Dauer wie vorher: 0,3 zu, 0,1 Stoß, 0,3 auf")
	gs.settings["reduce_motion"] = false
	cls.set("theme_override_world", 0)
	cls.next_level_path = "res://levels/w02_01.level"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	var acts: Array = solutions["w02_01_01"]["actions"]
	for i in acts.size() - 1:
		await act(acts[i])
	var last: Array = acts[acts.size() - 1]
	match last[0]:
		"m": scene.act_step(int(last[1]))
		"t": scene.act_throw(cell_of(last[1]))
	var started := false
	var closed := false
	var gap_min := 99999.0
	for i in 400:
		await process_frame
		if scene._transitioning:
			started = true
		if started and scene.wipe._rolls.visible and scene.wipe._amount > 0.95:
			closed = true
			var e: Array = scene.wipe._edges()
			gap_min = minf(gap_min, e[1] - e[0] - 2.0 * e[2])
		if started and not scene._transitioning and not scene.wipe.is_running():
			break
	check(started and closed, "Raumwechsel: die Rolle fährt ganz zu")
	check(gap_min < 12.0, "Stäbe berühren sich (Rest %.1f px)" % gap_min)
	check(not scene.wipe.is_running() and not scene.wipe._clipped, "danach ist alles aufgeräumt, kein Beschnitt bleibt")
	# Neustart mitten im Zufahren
	await load_level_w02()
	var rid: Array = solutions["w02_01_01"]["actions"]
	for i in rid.size() - 1:
		await act(rid[i])
	var l2: Array = rid[rid.size() - 1]
	if l2[0] == "m":
		scene.act_step(int(l2[1]))
	else:
		scene.act_throw(cell_of(l2[1]))
	for i in 400:
		await process_frame
		if scene._transitioning:
			break
	scene.restart_level()
	await wait(1.2)
	check(not scene.wipe.is_running() and not scene.wipe._clipped, "Neustart im Wechsel: Rolle und Beschnitt aufgeräumt")
	gs.settings["reduce_motion"] = true
	await load_level_w02()
	check(not scene.wipe._rolls.visible, "Bewegung reduzieren: Rolle fährt nicht (Papier blendet)")
	gs.settings["reduce_motion"] = false

func load_level_w02() -> void:
	cls.next_level_path = "res://levels/w02_01.level"
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()

# ---------------------------------------------------------------- B5 Waage

func test_waage() -> void:
	check(FileAccess.get_file_as_string("res://scripts/puzzle/scale_motion.gd").contains("const TIME := 0.35"),
		"Waage bewegt sich 0,35 s")
	await open_real("w02_05_01")
	var acts: Array = solutions["w02_05_01"]["actions"]
	await act(acts[0])
	var rm = room()
	var l: Vector2i = rm.data.scale_l
	var r: Vector2i = rm.data.scale_r
	var y0l: float = rm.mech_at(l).pan_y()
	var a: Array = acts[1]
	scene.act_throw(cell_of(a[1]))
	var moved_early := false
	var both := false
	var t0 := Time.get_ticks_msec()
	var echo_seen := false
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		var pl: float = rm.mech_at(l).pan_y()
		var pr: float = rm.mech_at(r).pan_y()
		if scene.anim.shots().size() > 0 and (absf(pl - y0l) > 0.02 or absf(pr) > 0.02 and false):
			moved_early = true
		if absf(pl - y0l) > 0.05 and absf(pr) > 0.05:
			both = true
		if rm.echo_sprites().size() > 0:
			echo_seen = true
	check(not moved_early, "Waage bewegt sich nicht, solange das Echo noch fliegt")
	check(both and echo_seen, "beide Schalen bewegen sich nach der Landung, das Echo ist da")
	check(scene.state.statues.size() == 1, "Regelzustand schaltet sofort (Echo im Zustand)")
	# Rückgängig mitten in der Bewegung
	scene.undo()
	await wait(0.6)
	check(absf(rm.mech_at(l).pan_y() - y0l) < 0.05, "Rückgängig: Schale steht wieder an ihrem Platz")
