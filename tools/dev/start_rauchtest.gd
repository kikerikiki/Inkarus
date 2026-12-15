extends SceneTree

## Start-Rauchtest (Lauf N1, Teststufe 1): Titel -> Weltkarte -> Welt 1 -> ein Raum,
## ohne Fehler im Log. Fehler zählt ein Logger (OS.add_logger): jede Engine-Fehlermeldung
## und jeder SCRIPT ERROR während des Laufs.
##   export APPDATA="C:\dev\Inkarus\build\<lauf>\appdata"
##   godot --headless --path game --script res://../tools/dev/start_rauchtest.gd
## Ausgabe am Ende: "Start-Rauchtest: 0 Fehler" (Exit-Code 0) oder "N Fehler" (Exit-Code 1).
## Mit `-- selftest` löst er absichtlich einen Fehler aus (der Test muss dann rot sein).
## Auch im Fenster lauffähig (dann läuft das Titelvideo wirklich).

class ErrorLog:
	extends Logger
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		errors.append("%s (%s:%d) %s" % [rationale if rationale != "" else code, file, line, function])

var failures := 0
var log := ErrorLog.new()
var gs: Node
var t_start := 0

func _init() -> void:
	OS.add_logger(log)
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func is_scene(script_file: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path.ends_with(script_file)

func until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < limit:
		if cond.call():
			return true
		await process_frame
	return cond.call()

func _run() -> void:
	t_start = Time.get_ticks_msec()
	await process_frame
	create_timer(150.0).timeout.connect(func() -> void:
		print("  FAIL Zeitlimit")
		print("Start-Rauchtest: Zeitlimit")
		quit(1))
	gs = root.get_node("GameState")
	var fade := root.get_node("SceneFade")
	gs.save_path = "res://../build/rauchtest.save"
	gs.progress = {}
	gs.notes = {}
	gs.map_pos = {}
	gs.settings["reduce_motion"] = false
	var title_cls: GDScript = load("res://scripts/ui/title_screen.gd")
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var level_cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var settle := func() -> void:
		for i in 900:
			await process_frame
			if not fade.is_busy():
				break
		for i in 3:
			await process_frame

	# --- 1. Erster Start: Titel mit Intro, Antippen springt in die Schleife, zweites Antippen startet
	print("== Titel (erster Start) ==")
	title_cls.set("intro_played", false)
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	var title: Node = current_scene
	check(is_scene("title_screen.gd"), "Titel lädt")
	await until(func() -> bool: return title.music_started, 6.0)
	check(title.music_started, "Titelmusik läuft an (Bild steht)")
	await create_timer(0.8).timeout
	title.tap()
	check(title.state == 1, "Antippen im Intro springt in die Schleife")
	await create_timer(0.7).timeout
	check(is_scene("title_screen.gd"), "Das erste Antippen startet das Spiel nicht")
	title.tap()
	await settle.call()
	check(is_scene("story_sequence.gd"), "Zweites Antippen: erster Start zeigt die Bildfolge intro")
	(load("res://scripts/universally/story.gd") as GDScript).call("mark_seen", "intro")

	# --- 2. Weiter zur Weltkarte (Bildfolge wie ein Spieler überspringen, sonst direkt)
	print("== Weltkarte ==")
	gs.map_pos = {}
	change_scene_to_file("res://scenes/ui/title_screen.tscn")
	await process_frame
	await process_frame
	title = current_scene
	check(is_scene("title_screen.gd"), "Titel, zweiter Besuch (Schleife sofort)")
	await until(func() -> bool: return title.state == 1 and title.music_started, 6.0)
	await create_timer(0.5).timeout
	title.tap()
	await settle.call()
	await create_timer(0.6).timeout
	check(is_scene("world_map.gd"), "Antippen am Titel führt zur Weltkarte (Bildfolge schon gesehen)")

	# --- 3. Welt 1, ein Raum
	print("== Welt 1, Raum ==")
	gs.set_map_pos(1, "w01_01")
	change_scene_to_file("res://scenes/ui/world_map.tscn")
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	var map: Node = current_scene
	check(is_scene("world_map.gd") and int(map.world) == 1, "Levelkarte von Welt 1 offen")
	level_cls.set("next_level_path", catalog.path_for("w01_01"))
	fade.change_scene("res://scenes/puzzle/puzzle_level.tscn")
	await settle.call()
	await create_timer(1.0).timeout
	check(is_scene("puzzle_level.gd"), "Raum von w01_01 ist offen")
	check(current_scene.get("hud") != null, "Raum hat seine Anzeige")
	await create_timer(0.5).timeout

	if "selftest" in OS.get_cmdline_user_args():
		push_error("selftest: absichtlicher Fehler")   # der Logger muss ihn zählen
	var n := log.errors.size()
	for e in log.errors:
		print("  Fehler im Log: ", e)
	check(n == 0, "keine Fehlermeldung im Log (%d)" % n)
	var secs := float(Time.get_ticks_msec() - t_start) / 1000.0
	print("Start-Rauchtest: %d Fehler (%.1f s)" % [failures, secs])
	quit(1 if failures > 0 else 0)
