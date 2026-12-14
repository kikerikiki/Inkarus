extends SceneTree

## Lauf T7, B5: Misst jeden Wechsel des Spiels, Bild für Bild (nur mit Fenster,
## echtes Tempo, kein --fixed-fps).
##
##   export APPDATA="C:\dev\Inkarus\build\t7\u\appdata"
##   godot --path game --script res://../tools/dev/wechsel_mess.gd -- <name> [--reps 4]
##       [--out datei.jsonl] [--frames ordner] [--frames-rep 0] [--tag text]
##
## Je Bild nach dem Zeichnen: mittlere Helligkeit, Anteil (fast) schwarzer
## Fläche, Zeit seit dem letzten Bild. Ein Bild gilt als schwarz, wenn mindestens
## 85 % der Fläche dunkler als 0,14 Helligkeit sind. Je Wechsel kommt eine Zeile:
##   rep 0 = kalt (erster Aufruf nach dem Start des Prozesses, die Vorbereitung
##   davor hat Schrift, Theme usw. schon geladen), rep ab 1 = warm.
## `--list` nennt alle Namen. Die Messung bremst etwas (Auslesen jedes Bildes).

const BLACK_LUM := 0.14
const BLACK_FRAC := 0.85
const SETTLE_FRAMES := 8

const NAMES := [
	"start", "titel_intro", "titel_karte",
	"karte_level_w1", "karte_level_w2", "karte_level_w3", "karte_level_w4", "karte_level_w5",
	"raum_w1", "raum_w2", "raum_w3", "raum_w4", "raum_w5",
	"level_karte_w1", "level_karte_w3", "level_karte_w5",
	"neustart_w1", "neustart_w2", "neustart_w3", "neustart_w4", "neustart_w5",
	"levelende", "bildfolge_ende", "skin_hin", "skin_zurueck", "einst_hin", "einst_zurueck",
	"welt_wechsel", "finale_start", "abspann_start", "abspann_karte", "hintergrund",
]

var gs: Node
var catalog: GDScript
var rules: GDScript
var story_script: GDScript
var solutions: Dictionary
var scene: Node
var out_path := ""
var frames_dir := ""
var frames_rep := 0
var tag := ""
var _frame_no := 0

func _init() -> void:
	_run()

# ---------------------------------------------------------------- Bildaufnahme

class Rec:
	var times := PackedFloat64Array()
	var means := PackedFloat32Array()
	var blacks := PackedFloat32Array()

func _capture(rec: Rec, save_to: String) -> void:
	var img := root.get_texture().get_image()
	if save_to != "":
		var big := img.duplicate()
		big.resize(360, int(360.0 * big.get_height() / big.get_width()), Image.INTERPOLATE_BILINEAR)
		big.save_png("%s/%03d.png" % [save_to, rec.times.size()])
	img.resize(36, 64, Image.INTERPOLATE_NEAREST)
	var sum := 0.0
	var dark := 0
	for y in 64:
		for x in 36:
			var c := img.get_pixel(x, y)
			var l := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			sum += l
			if l < BLACK_LUM:
				dark += 1
	rec.times.append(Time.get_ticks_usec() / 1000.0)
	rec.means.append(sum / 2304.0)
	rec.blacks.append(float(dark) / 2304.0)

func _summary(name: String, rep: int, rec: Rec, t0: float, done_ms: float, ok: bool) -> Dictionary:
	var black_frames := 0
	var run := 0
	var max_run := 0
	var min_mean := 1.0
	var max_dt := 0.0
	var long_n := 0
	var dark_frames := 0
	for i in rec.times.size():
		var is_black := rec.blacks[i] >= BLACK_FRAC
		if is_black:
			black_frames += 1
			run += 1
			max_run = maxi(max_run, run)
		else:
			run = 0
		if rec.means[i] < 0.25:
			dark_frames += 1
		min_mean = minf(min_mean, rec.means[i])
		var prev := t0 if i == 0 else rec.times[i - 1]
		var dt: float = rec.times[i] - prev
		if i > 0:
			max_dt = maxf(max_dt, dt)
			if dt > 40.0:
				long_n += 1
	return {"name": name, "rep": rep, "kalt": rep == 0, "ok": ok, "tag": tag,
		"dauer_ms": snappedf(done_ms, 1.0), "bilder": rec.times.size(),
		"schwarz": black_frames, "schwarz_folge": max_run, "dunkel": dark_frames,
		"min_hell": snappedf(min_mean, 0.001), "max_dt_ms": snappedf(max_dt, 0.1),
		"lang_ueber_40": long_n}

# ---------------------------------------------------------------- Helfer

func frames(n: int) -> void:
	for i in n:
		await process_frame

func fade_busy() -> bool:
	var f := root.get_node_or_null("SceneFade")
	if f == null:
		return false
	if f.has_method("is_busy"):
		return f.is_busy()
	return bool(f.get("_busy"))

func direct(path: String, settle := 12) -> void:
	change_scene_to_file(path)
	await frames(2)
	scene = current_scene
	await frames(settle)

func is_script_scene(script_path: String) -> bool:
	if current_scene == null:
		return false
	var s: Script = current_scene.get_script()
	return s != null and s.resource_path == script_path

func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	e.index = 0
	Input.parse_input_event(e)
	await process_frame

func tap(cell: Vector2i) -> void:
	var at: Vector2 = scene.cell_screen(cell)
	await touch(at, true)
	await touch(at, false)

func drag(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var from: Vector2 = scene.cell_screen(from_cell)
	var to: Vector2 = scene.cell_screen(to_cell)
	await touch(from, true)
	var e := InputEventScreenDrag.new()
	e.position = root.get_final_transform() * to
	e.index = 0
	Input.parse_input_event(e)
	await process_frame
	await touch(to, false)

func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame

func idle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene._transitioning:
			return

func play_action(action: Array) -> void:
	var expected = scene.state.clone()
	var from: Vector2i = scene.state.player
	match action[0]:
		"t":
			var target := Vector2i(int(action[1][0]), int(action[1][1]))
			rules.apply_throw(scene.data, expected, target)
			await drag(from, target)
		"s":
			var source := Vector2i(int(action[1][0]), int(action[1][1]))
			rules.apply_suck(scene.data, expected, source)
			await drag(source, from)
		"m":
			var dx := int(action[1])
			rules.apply_move(scene.data, expected, dx)
			var path: Array = TapPath.find(scene.data, scene.state, expected.player)
			var front := from + Vector2i(dx, 0)
			var front_kind: String = rules.obj_at(scene.state, front)
			if path.size() == 1 and path[0][0] == "m" and int(path[0][1]) == dx:
				await tap(expected.player)
			elif front_kind == "b" or front_kind == "o" or front_kind == "w":
				await tap(front)
			else:
				await key(KEY_A if dx < 0 else KEY_D)
		"c":
			var dy := int(action[1])
			rules.apply_climb(scene.data, expected, dy)
			var cpath: Array = TapPath.find(scene.data, scene.state, expected.player)
			if cpath.size() == 1 and cpath[0][0] == "c" and int(cpath[0][1]) == dy:
				await tap(expected.player)
			else:
				await tap(from + Vector2i(0, dy))

func load_level(id: String) -> void:
	var cls: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	cls.next_level_path = catalog.path_for(id)
	gs.clear_run(id)
	await direct("res://scenes/puzzle/puzzle_level.tscn", 40)
	scene = current_scene
	await idle()
	await create_timer(1.5).timeout   # kalt braucht länger, bis Eingaben ankommen
	await idle()

## Löst `count` Räume vollständig; im nächsten alle Aktionen bis auf die letzte
## (`rest` Aktionen bleiben übrig).
func play_room(index: int, rest: int) -> Array:
	var room_id: String = scene.manifest.room_ids[index]
	var actions: Array = solutions[room_id]["actions"]
	var upto := actions.size() - rest
	for i in upto:
		await play_action(actions[i])
		await idle()
	return actions.slice(upto)

# ---------------------------------------------------------------- Wechsel

func map_path() -> String:
	return "res://scenes/ui/world_map.tscn"

func title_path() -> String:
	return "res://scenes/ui/title_screen.tscn"

func setup(name: String, rep: int) -> void:
	var title: GDScript = load("res://scripts/ui/title_screen.gd")
	var map: GDScript = load("res://scripts/ui/world_map.gd")
	title.set("intro_played", name != "start")
	map.set("open_overview", false)
	map.set("pending_result", {})
	match name:
		"start":
			if rep > 0:
				await direct(map_path())
		"titel_intro":
			gs.notes.erase("seq:intro")
			await direct(title_path())
		"titel_karte":
			gs.mark_note("seq:intro")
			await direct(title_path())
		"karte_level_w1", "karte_level_w2", "karte_level_w3", "karte_level_w4", "karte_level_w5":
			var w := int(name.substr(name.length() - 1))
			gs.set_map_pos(w, "w%02d_01" % w)
			gs.mark_note("seq:intro")
			# Die Welt muss offen sein: Fortschritt in den Welten davor.
			_unlock_until(w)
			await direct(map_path(), 40)
			scene = current_scene
			scene.current_id = "w%02d_01" % w
		"raum_w1", "raum_w2", "raum_w3", "raum_w4", "raum_w5":
			var w := int(name.substr(name.length() - 1))
			await load_level("w%02d_01" % w)
		"level_karte_w1", "level_karte_w3", "level_karte_w5":
			var w := int(name.substr(name.length() - 1))
			_unlock_until(w)
			await load_level("w%02d_01" % w)
		"neustart_w1", "neustart_w2", "neustart_w3", "neustart_w4", "neustart_w5":
			var w := int(name.substr(name.length() - 1))
			await load_level("w%02d_01" % w)
			var first: Array = solutions[scene.manifest.room_ids[0]]["actions"]
			await play_action(first[0])   # ein Zug gespielt: der Raum ist nicht mehr frisch
			await idle()
		"levelende":
			await load_level("w01_01")
			for i in 2:
				await play_room(i, 0)
				await idle()
				await frames(30)
		"bildfolge_ende":
			gs.notes.erase("seq:intro")
			story_script.set("pending", "intro")
			story_script.set("next_scene", map_path())
			await direct("res://scenes/ui/story_sequence.tscn", 40)
		"skin_hin":
			_unlock_until(2)
			await direct(map_path(), 30)
		"skin_zurueck":
			await direct("res://scenes/ui/skin_select.tscn", 30)
		"einst_hin":
			await direct(title_path(), 30)
		"einst_zurueck":
			var sm: GDScript = load("res://scripts/ui/settings_menu.gd")
			sm.set("return_scene", title_path())
			await direct("res://scenes/ui/settings_menu.tscn", 30)
		"welt_wechsel":
			_unlock_until(2)
			map.set("open_overview", true)
			await direct(map_path(), 40)
		"finale_start":
			gs.notes.erase("seq:finale")
			await load_level("w05_12")
		"abspann_start", "abspann_karte":
			gs.mark_note("seq:finale")
			await load_level("w05_12")
		"hintergrund":
			await direct(map_path(), 40)
	scene = current_scene

func _unlock_until(w: int) -> void:
	for ww in range(1, w):
		for id: String in catalog.ids_for_world(ww):
			if not gs.progress.has(id):
				gs.progress[id] = {"done": true, "thrifty": true, "drop": true}

## Löst den Wechsel aus. Darf ein Coroutine sein, wird nicht abgewartet.
func trigger(name: String) -> void:
	match name:
		"start":
			change_scene_to_file(title_path())
		"titel_intro", "titel_karte":
			current_scene._on_play()
		"karte_level_w1", "karte_level_w2", "karte_level_w3", "karte_level_w4", "karte_level_w5":
			current_scene._start_level()
		"raum_w1", "raum_w2", "raum_w3", "raum_w4", "raum_w5":
			var rest := await play_room(0, 1)
			for a: Array in rest:
				await play_action(a)
		"level_karte_w1", "level_karte_w3", "level_karte_w5":
			current_scene._leave_to_map()
		"neustart_w1", "neustart_w2", "neustart_w3", "neustart_w4", "neustart_w5":
			current_scene.restart_level()
		"levelende":
			var rest := await play_room(2, 1)
			for a: Array in rest:
				await play_action(a)
		"bildfolge_ende":
			current_scene._finish()
		"skin_hin":
			current_scene._open_skins()
		"skin_zurueck":
			root.get_node("SceneFade").change_scene(map_path())
		"einst_hin":
			current_scene._on_settings()
		"einst_zurueck":
			root.get_node("SceneFade").change_scene(title_path())
		"welt_wechsel":
			current_scene._enter_world(2)
		"finale_start", "abspann_start":
			current_scene._play_end()
		"abspann_karte":
			current_scene._end_done()
		"hintergrund":
			root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
			await create_timer(0.4).timeout
			root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)

## Ist der Wechsel durch? (Bilder danach nimmt `_run` noch auf.)
func is_done(name: String) -> bool:
	var cs := current_scene
	match name:
		"start":
			return is_script_scene("res://scripts/ui/title_screen.gd") and not fade_busy()
		"titel_intro", "bildfolge_anfang":
			return is_script_scene("res://scripts/ui/story_sequence.gd") and not fade_busy()
		"titel_karte", "bildfolge_ende", "skin_zurueck", "level_karte_w1", "level_karte_w3", \
		"level_karte_w5", "abspann_karte":
			return is_script_scene("res://scripts/ui/world_map.gd") and not fade_busy()
		"karte_level_w1", "karte_level_w2", "karte_level_w3", "karte_level_w4", "karte_level_w5":
			return is_script_scene("res://scripts/puzzle/puzzle_level.gd") and not fade_busy() \
				and cs.get("state") != null
		"raum_w1", "raum_w2", "raum_w3", "raum_w4", "raum_w5":
			return scene != null and scene.room_index == 1 and not scene._transitioning \
				and not scene._busy and not scene.wipe.is_running()
		"neustart_w1", "neustart_w2", "neustart_w3", "neustart_w4", "neustart_w5":
			return not scene._busy and not scene._transitioning and Time.get_ticks_msec() > _t0 + 900
		"levelende":
			return scene.win_overlay != null
		"skin_hin":
			return is_script_scene("res://scripts/ui/skin_select.gd") and not fade_busy()
		"einst_hin":
			return is_script_scene("res://scripts/ui/settings_menu.gd") and not fade_busy()
		"einst_zurueck":
			return is_script_scene("res://scripts/ui/title_screen.gd") and not fade_busy()
		"welt_wechsel":
			return Time.get_ticks_msec() > _t0 + 700
		"finale_start":
			return scene.hud.get_node_or_null("Finale") != null and Time.get_ticks_msec() > _t0 + 900
		"abspann_start":
			return scene.end_scroll != null and Time.get_ticks_msec() > _t0 + 1500
		"hintergrund":
			return Time.get_ticks_msec() > _t0 + 900
	return true

var _t0 := 0

func measure(name: String, rep: int) -> void:
	await setup(name, rep)
	await frames(SETTLE_FRAMES)
	var rec := Rec.new()
	var save_to := ""
	if frames_dir != "" and rep == frames_rep:
		save_to = frames_dir
		DirAccess.make_dir_recursive_absolute(save_to)
	_t0 = Time.get_ticks_msec()
	var mark_from := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_usec() / 1000.0
	if name == "start" and rep == 0:
		# Vor dem ersten Bild der Titelszene: leerer Baum, nur die Löschfarbe.
		for k in 4:
			await RenderingServer.frame_post_draw
			_capture(rec, save_to)
		t0 = Time.get_ticks_usec() / 1000.0
	trigger(name)   # Coroutinen laufen nebenher weiter
	var extra := 0
	var done_ms := -1.0
	var ok := true
	while true:
		await RenderingServer.frame_post_draw
		_capture(rec, save_to)
		var now: float = rec.times[rec.times.size() - 1]
		if done_ms < 0.0 and is_done(name):
			done_ms = now - t0
		if done_ms >= 0.0:
			extra += 1
			if extra >= 10:
				break
		if now - t0 > 60000.0:
			ok = false
			done_ms = now - t0
			break
	print("MARK %s %d %d %d" % [name, rep, mark_from, Engine.get_frames_drawn()])   # für --write-movie
	if save_to != "":
		var tf := FileAccess.open(save_to + "/zeiten.txt", FileAccess.WRITE)
		for tm in rec.times:
			tf.store_line("%.1f" % (tm - rec.times[0]))
		tf.close()
	print(JSON.stringify(_summary(name, rep, rec, t0, done_ms, ok)))
	var line := JSON.stringify(_summary(name, rep, rec, t0, done_ms, ok))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.READ_WRITE) if FileAccess.file_exists(out_path) \
			else FileAccess.open(out_path, FileAccess.WRITE)
		f.seek_end()
		f.store_line(line)
		f.close()

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/t7/u/wechsel-mess.save"
	gs.progress = {}
	gs.secrets = {}
	gs.notes = {}
	gs.map_pos = {}
	catalog = load("res://scripts/puzzle/level_catalog.gd")
	rules = load("res://scripts/puzzle/puzzle_rules.gd")
	story_script = load("res://scripts/ui/story_sequence.gd")
	solutions = JSON.parse_string(FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ).get_as_text())
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] == "--list":
		print(" ".join(NAMES))
		quit(0)
		return
	var name := args[0]
	var reps := 4
	var i := 1
	while i < args.size():
		match args[i]:
			"--reps":
				reps = int(args[i + 1])
			"--out":
				out_path = args[i + 1]
			"--frames":
				frames_dir = args[i + 1]
			"--frames-rep":
				frames_rep = int(args[i + 1])
			"--tag":
				tag = args[i + 1]
			"--delay":
				# Nur mit dem neuen SceneFade: künstlich langes Laden (Ladebildschirm).
				root.get_node("SceneFade").set("test_delay", float(args[i + 1]))
		i += 2
	if out_path != "":
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	for rep in reps:
		await measure(name, rep)
	quit(0)
