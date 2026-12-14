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

## Füße (Lauf T7, B2): Das Laufbild hängt am Weg. Gemessen wird am laufenden Sprite,
## wie weit Inky zwischen zwei Durchläufen des Streifens (Bild 9 -> 0) kommt, im
## Verhältnis zur Schrittlänge des Streifens (84 px im Streifen, tools/dev/t7_fuesse.py).
## 1,0 wäre kein Rutschen; vor T7 lag es bei 9,6 (Schrittzeit 0,09 s) bis 14,8 (0,058 s).
func _feet(tempo: float) -> void:
	if tempo <= 0.0:
		return
	await load_room("fuesse", FLAT)
	var spr: AnimatedSprite2D = scene.player_sprite
	var stride_px := 84.0 * absf(spr.scale.x)
	var steps: Array = []
	for i in 6:
		steps.append({"t": "step", "from": v(1 + i, 2), "to": v(2 + i, 2)})
	scene.anim.play(steps)
	var wraps: Array = []
	var last := -1
	var seen := 0
	var frames_seen := {}
	for i in 240:
		await tick()
		spr = scene.player_sprite
		if spr.animation == &"run":
			seen += 1
			frames_seen[spr.frame] = true
			if last > spr.frame + 3:
				wraps.append(scene.player_node.position.x)
			last = spr.frame
		if i > 40:
			break
	var ratios: Array = []
	for k in range(1, wraps.size()):
		ratios.append((wraps[k] - wraps[k - 1]) / stride_px)
	var avg := 0.0
	for r: float in ratios:
		avg += r / ratios.size()
	print("  FUESSE nachher: %d Durchläufe, Weg je Zyklus im Mittel %.2f der Streifen-Schrittlänge (%.1f px)" % [wraps.size(), avg, stride_px])
	check(seen > 10, "Lauf: die Animation `run` spielt während der Schritte (%d Bilder gesehen)" % seen)
	# Lauf T8, B1: fest 2,0 Zellen je Zyklus (ruhigere Schrittfolge), Füße dürfen etwas rutschen.
	var anim_cls: GDScript = load("res://scripts/puzzle/level_animator.gd")
	var want: float = 2.0 * CS / stride_px
	check(is_equal_approx(float(anim_cls.foot_cells), 2.0), "Füße: LevelAnimator.foot_cells ist fest 2,0 (ist %.2f)" % float(anim_cls.foot_cells))
	check(ratios.size() >= 1 and absf(avg - want) < 0.2 * want, "Lauf: Weg je Zyklus %.2f mal die Schrittlänge des Streifens, erwartet %.2f (2 Zellen, 20 %% wegen Bildraster beim Zählen der Durchläufe; vorher 9,6 bis 14,8)" % [avg, want])
