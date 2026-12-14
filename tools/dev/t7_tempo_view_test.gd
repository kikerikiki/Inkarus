extends SceneTree

## Lauf T7, B2: Inkys Tempo. Misst die Dauer jeder Bewegung Inkys an der echten
## Szene (Uhrzeit von der Aktion bis `_busy` aus) und vergleicht sie mit der
## Dauer vor T7 (VORHER) mal LevelAnimator.INKY_TEMPO:
##   godot --headless --fixed-fps 60 --path game --script res://../tools/dev/t7_tempo_view_test.gd
## Dazu die Füße: Weg je Laufzyklus gegen die Schrittlänge im Streifen `run`.
## Ohne Argument wird nur gemessen und eine Tabelle gedruckt; ist `INKY_TEMPO`
## da, wird auch geprüft. Exit-Code 0 = alles grün.

const DIR := "res://../build/t7_tempo_rooms/"
const CS := 72.0

const FLAT := "##########\n#........#\n#S......E#\n##########"
const STEPUP := "#####\n#..E#\n#S#.#\n#####"
const LADDER := "#####\n#H.E#\n#H..#\n#S..#\n#####"
const SHAFT3 := "#####\n#S.E#\n##..#\n##..#\n##..#\n#####"
const SHAFT1 := "#####\n#S.E#\n##..#\n#####"
const SHAFT5 := "#####\n#S.E#\n##..#\n##..#\n##..#\n##..#\n##..#\n#####"
const SHIP := "##########\n#........#\n#S......E#\n##b~~~~###\n##########"
const KOI := "##########\n#........#\n#S......E#\n##C~~~~###\n##########"
const FROG := "##########\n#........#\n#........#\n#S......E#\n##)#######\n##########"
const BOULDER := "#######\n#....E#\n#SO...#\n#######"

## Dauer in Sekunden vor T7 (gemessen am Stand ee9e2c3 bei 60 Bildern je Sekunde, Bildraster 0,017 s).
const VORHER := {
	"gehen_1": 0.100, "gehen_6": 0.483, "stufe": 0.233, "leiter": 0.117,
	"fall_1": 0.067, "fall_3": 0.167, "fall_5": 0.283,
	"schiff_4": 0.417, "koi_1": 0.267, "frosch": 0.333, "rutschen": 0.350,
}

var failures := 0
var scene: Node
var cls: GDScript
var results: Dictionary = {}

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("  OK   " if ok else "  FAIL ", message)
	if not ok:
		failures += 1

func v(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)

func load_room(name: String, text: String, extra := "", world := 0) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + name + ".txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("# name: %s\n# par: 0\n# ink: 2\n%s%s\n" % [name, extra, text])
	f.close()
	cls.theme_override_world = world
	cls.next_level_path = path
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await process_frame
	await process_frame
	scene = current_scene
	scene.hud.hide_notes()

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

## Die Zeit zählt in Bildern bei `--fixed-fps 60` (ein Bild = 1/60 s), nicht an
## der Uhr: So ist sie unabhängig von der Last des Rechners.
const FPS := 60.0
var _frame := 0

func tick() -> void:
	await process_frame
	_frame += 1

## Zeit (Sekunden) von jetzt bis die Aktion fertig ist.
func busy_time() -> float:
	var f0 := _frame
	var still := 0
	var last: Vector2 = scene.player_node.position
	for i in 4000:
		await tick()
		var now: Vector2 = scene.player_node.position
		still = still + 1 if (now - last).length() < 0.01 and not scene._busy else 0
		last = now
		if still >= 4:
			break
	return float(_frame - f0 - 4) / FPS

## Spielt eine fertige Ereignisliste und misst sie (die Tweens laufen mit).
func play_time(events: Array) -> float:
	var f0 := _frame
	var done := [false]
	var run := func() -> void:
		await scene.anim.play(events)
		done[0] = true
	run.call()
	for i in 4000:
		if done[0]:
			break
		await tick()
	return float(_frame - f0) / FPS

func record(key: String, seconds: float) -> void:
	results[key] = seconds
	print("  MESS %-10s %.3f s" % [key, seconds])

func _run() -> void:
	await process_frame
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	var tempo := _tempo()
	print("INKY_TEMPO = %.2f" % tempo)

	await load_room("gehen", FLAT)
	var steps: Array = []
	for i in 1:
		steps.append({"t": "step", "from": v(1 + i, 2), "to": v(2 + i, 2)})
	record("gehen_1", await play_time(steps))
	await load_room("gehen6", FLAT)
	steps = []
	for i in 6:
		steps.append({"t": "step", "from": v(1 + i, 2), "to": v(2 + i, 2)})
	record("gehen_6", await play_time(steps))

	await load_room("stufe", STEPUP)
	record("stufe", await play_time([{"t": "step_up", "from": v(1, 2), "to": v(2, 1)}]))
	await load_room("leiter", LADDER)
	record("leiter", await play_time([{"t": "climb", "from": v(1, 3), "to": v(1, 2)}]))

	await load_room("fall1", SHAFT1)
	scene.player_node.position = scene.cell_pos(v(2, 1))
	record("fall_1", await play_time([{"t": "fall", "from": v(2, 1), "to": v(2, 2)}]))
	await load_room("fall3", SHAFT3)
	scene.player_node.position = scene.cell_pos(v(2, 1))
	record("fall_3", await play_time([{"t": "fall", "from": v(2, 1), "to": v(2, 4)}]))
	await load_room("fall5", SHAFT5)
	scene.player_node.position = scene.cell_pos(v(2, 1))
	record("fall_5", await play_time([{"t": "fall", "from": v(2, 1), "to": v(2, 6)}]))

	await load_room("schiff", SHIP)
	await tap(v(2, 2))
	record("schiff_4", await busy_time())
	await load_room("koi", KOI, "", 5)
	await tap(v(2, 2))
	record("koi_1", await busy_time())
	await load_room("frosch", FROG)
	await tap(v(2, 3))
	record("frosch", await busy_time())

	await load_room("rutschen", BOULDER)
	scene.anim.slip(1)
	var f0 := _frame
	for i in 4000:
		if not scene.anim.is_slipping():
			break
		await tick()
	record("rutschen", float(_frame - f0) / FPS)

	await _feet(tempo)

	if tempo > 0.0 and float(VORHER["gehen_1"]) > 0.0:
		print("Vergleich mit VORHER x INKY_TEMPO")
		for key: String in VORHER:
			var want := float(VORHER[key]) * tempo
			var got: float = results[key]
			# Bildraster und Eingabe dürfen 0,06 s dazukommen.
			check(absf(got - want) < maxf(0.06, want * 0.08),
				"%s: %.3f s (soll %.3f = %.3f x %.2f)" % [key, got, want, VORHER[key], tempo])
	print("Fehler: %d" % failures)
	quit(1 if failures > 0 else 0)

func _tempo() -> float:
	var anim_cls: GDScript = load("res://scripts/puzzle/level_animator.gd")
	var consts := anim_cls.get_script_constant_map()
	return float(consts.get("INKY_TEMPO", 0.0))

## Füße: Der Streifen `run` (10 Bilder, 14 fps) zeigt je Zyklus (zwei Schritte)
## rund 60 px Weg (tools/dev/t7_fuesse.py). Verglichen wird der Weg, den Inky in
## der Zeit eines Zyklus zurücklegt, vorher (Bildtempo fest, Schrittzeit 0,09 bis
## 0,058 s) und nachher (gelesen am laufenden Sprite): Je kleiner das Verhältnis,
## desto weniger rutschen die Füße; 1,0 wäre kein Rutschen.
func _feet(tempo: float) -> void:
	var anim_cls: GDScript = load("res://scripts/puzzle/level_animator.gd")
	var c := anim_cls.get_script_constant_map()
	var spr: AnimatedSprite2D = scene.player_sprite
	var frames: SpriteFrames = spr.sprite_frames
	var cycle := float(frames.get_frame_count("run")) / frames.get_animation_speed("run")
	var stride_px := 84.0 * absf(spr.scale.x) * 0.0 + 84.0 * 72.0 * 0.8 / 81.0   # Streifen-Pixel in Szene
	print("  FUESSE Streifen: Zyklus %.3f s, Weg je Zyklus %.1f px" % [cycle, stride_px])
	var before := [0.09, 0.058]
	for d: float in before:
		var path := CS / d * cycle
		print("  FUESSE vorher: Schrittzeit %.3f s, Bildtempo 1,00: Weg je Zyklus %.0f px = %.1f Zellen, Verhältnis %.1f"
			% [d, path, path / CS, path / stride_px])
	if tempo <= 0.0:
		return
	await load_room("fuesse", FLAT)
	var steps: Array = []
	for i in 6:
		steps.append({"t": "step", "from": v(1 + i, 2), "to": v(2 + i, 2)})
	var seen: Array = []
	var run := func() -> void:
		await scene.anim.play(steps)
	run.call()
	for i in 200:
		await tick()
		if spr.animation == &"run":
			seen.append([spr.speed_scale, scene.anim._streak])
		if not scene._busy and i > 5 and scene.anim._streak == 0:
			pass
	var ratios: Array = []
	for d: float in [float(c["STEP_TIME"]), float(c["STEP_TIME_MIN"])]:
		var k := cycle / (float(c["RUN_CELLS"]) * d)
		var path2 := CS / d * (cycle / k)
		print("  FUESSE nachher: Schrittzeit %.3f s, Bildtempo %.2f (%.0f fps): Weg je Zyklus %.0f px = %.1f Zellen, Verhältnis %.1f"
			% [d, k, k * frames.get_animation_speed("run"), path2, path2 / CS, path2 / stride_px])
		ratios.append(path2 / stride_px)
	check(seen.size() > 10, "Lauf: die Animation `run` spielt während der Schritte (%d Bilder gesehen)" % seen.size())
	var max_scale := 0.0
	var min_scale := 99.0
	for sv: Array in seen:
		max_scale = maxf(max_scale, sv[0])
		min_scale = minf(min_scale, sv[0])
	check(min_scale > 1.0, "Lauf: die Bilder laufen schneller als im Streifen, damit der Fuß weniger rutscht (kleinstes Tempo %.2f)" % min_scale)
	check(ratios[0] < 6.0 and ratios[1] < 6.0, "Lauf: Weg je Zyklus höchstens das Sechsfache der Schrittlänge (%.1f und %.1f; vorher 9,6 und 14,8)" % ratios)
