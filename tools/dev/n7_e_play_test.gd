extends SceneTree

## Lauf N7, Strang E: Elementreiche Räume mit den gemalten Bildern durchspielen (kein voller Solver-Lauf):
## Die Lösung des Raums wird in der echten Szene vorgespielt ("Lösung zeigen", wie loesung_view_test Teil B).
## Geprüft je Raum: Vorspielen endet, Raum steht wieder am Anfang, keine Skriptfehler, gemalte Bilder im Raum.
##   export APPDATA="C:\dev\Inkarus\build\n7\e\appdata" INKARUS_LANG=de
##   godot --headless --path game --script res://../tools/dev/n7_e_play_test.gd

## [Level, Raum-Index (0-basiert), erwarteter Raum, was drin ist]
const ROOMS := [
	["w03_12", 4, "w03_12_05", "Tuer, Schere, Seidenpapier, Schiffchen, leere Stelle, Wasser"],
	["w03_11", 1, "w03_11_02", "Tropfen, Platten P/Q, Faltboeden U/W, Schiffchen, Wasser"],
	["w03_10", 1, "w03_10_02", "Tropfen, Leiter, Platte, Faltboden, Schiffchen"],
	["w02_10", 2, "w02_10_03", "Tropfen, Waage, Stacheln, Wasser"],
	["w04_06", 2, "w04_06_03", "Tropfen, Block, Tuer, Haken, Platte"],
	["w05_07", 1, "w05_07_02", "Tropfen, Stacheln, Koi, Wasser"],
	# Lauf N8, Strang E: Räume mit den neuen Elementbildern, je Welt mindestens zwei
	["w01_13", 2, "w01_13_03", "Tuer D/F, Radiergummi"],
	["w01_12", 0, "w01_12_01", "Leiter, Rift"],
	["w01_11", 1, "w01_11_02", "Tuer, Tintenfresser"],
	["w01_09", 1, "w01_09_02", "Tuer, Platzierungspunkt"],
	["w02_11", 1, "w02_11_02", "Tuer D/F, Brocken"],
	["w02_12", 1, "w02_12_02", "Brocken, Sand, Glut"],
	["w02_10", 1, "w02_10_02", "rissige Wand, Tuer, Brocken"],
	["w03_11", 0, "w03_11_01", "Seidenpapier, Schere"],
	["w03_09", 1, "w03_09_02", "Seidenpapier, Schere"],
	["w04_10", 2, "w04_10_03", "Wolke, Weichpapier, Tuer"],
	["w04_08", 2, "w04_08_03", "Tuer, Loeschblatt"],
	["w04_10", 0, "w04_10_01", "Wolke, Stopper"],
	["w05_12", 1, "w05_12_02", "Tuer, Leiter, Lampe, Pinselpunkt"],
	["w05_12", 4, "w05_12_05", "Pinselpunkte e/w/n"],
	["w05_12", 0, "w05_12_01", "Bambus, Presse"],
]

var failures := 0
var checks := 0
var gs: Node

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	checks += 1
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()

func count_n7(n: Node) -> int:
	var c := 0
	if n.has_method("n7_tex") and n.n7_tex() != null:
		c += 1
	for ch in n.get_children():
		c += count_n7(ch)
	return c

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n7/e/play.save"
	gs.progress = {}
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	for r: Array in ROOMS:
		gs.progress = {}
		gs.save_run(r[0], r[1], true, false)
		cls.set("theme_override_world", 0)
		cls.set("next_level_path", catalog.path_for(r[0]))
		change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
		await process_frame
		await process_frame
		var sc := current_scene
		sc.hud.hide_notes()
		await create_timer(0.4).timeout
		check(sc.data.id == r[2], "%s offen (%s)" % [r[2], r[3]])
		var n := count_n7(sc.current_room())
		check(n >= 3, "%s: %d gemalte Bilder im Raum" % [r[2], n])
		var start_key: String = sc.state.key()
		sc.show_solution()
		var started: bool = sc.demo_active
		var done := await until(func() -> bool: return not sc.demo_active, 120.0)
		check(started and done, "%s: Loesung vorgespielt" % r[2])
		await process_frame
		check(sc.state.key() == start_key, "%s: Raum steht wieder am Anfang" % r[2])
		check(not sc.level_done, "%s: nichts abgeschlossen oder gespeichert" % r[2])
	print("n7_e_play_test: %d Pruefungen, %d Fehler" % [checks, failures])
	quit(1 if failures > 0 else 0)
