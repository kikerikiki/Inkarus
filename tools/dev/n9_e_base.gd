extends SceneTree

## Lauf N9, Strang E: gemeinsame Hilfen für `n9_e_view_test.gd` und `n9_e_shot.gd` (kein eigener Test).
## Echte Räume öffnen, die Lösung des Raums Aktion für Aktion in der echten Szene vorspielen
## (act_step / act_throw / act_suck), bis ein Zustand eintritt, und Rückgängig.

const CS := 72.0

var scene: Node
var gs: Node
var cls: GDScript
var PR: GDScript
var solutions: Dictionary = {}
var played: Array = []   # die bisher vorgespielten Aktionen des geöffneten Raums

func wait(t: float) -> void:
	await create_timer(t).timeout

func prepare(save_name: String) -> void:
	gs = root.get_node("GameState")
	gs.save_path = "res://../build/n9/e/%s.save" % save_name
	gs.wipe()
	gs.notes = {}
	gs.settings["reduce_motion"] = false
	cls = load("res://scripts/puzzle/puzzle_level.gd")
	PR = load("res://scripts/puzzle/puzzle_rules.gd")
	var f := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
	solutions = JSON.parse_string(f.get_as_text())

func settle() -> void:
	for i in 900:
		await process_frame
		if not scene._busy and not scene.anim.visuals_busy():
			break
	await wait(0.25)

## Öffnet den echten Raum `rid` (Welt aus der Raumnummer) ohne Notizkarten.
func open_real(rid: String) -> void:
	gs.notes = {}
	played = []
	var world := int(rid.substr(1, 2))
	cls.set("theme_override_world", world)
	cls.set("next_level_path", "res://levels/rooms/%s.txt" % rid)
	change_scene_to_file("res://scenes/puzzle/puzzle_level.tscn")
	await wait(1.0)
	scene = current_scene
	scene.hud.hide_notes()
	await settle()

func room() -> Node:
	return scene.current_room()

func cell_of(a: Variant) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))

func act(a: Array) -> void:
	match a[0]:
		"m": scene.act_step(int(a[1]))
		"t": scene.act_throw(cell_of(a[1]))
		"s": scene.act_suck(cell_of(a[1]))
		"c": scene.act_walk([["c", int(a[1])]])
	played.append(a)
	await settle()

## Spielt die Lösung von `rid` vor, bis `cond` (Callable auf den PuzzleState) gilt. Gibt die Zahl der
## gespielten Aktionen zurück, -1 wenn die Bedingung nie eintritt (dann ist der Raum am Ende der Lösung).
## `cond` wird zuerst vor jeder Aktion geprüft (0 = schon am Anfang).
func play_until(rid: String, cond: Callable) -> int:
	var actions: Array = solutions[rid]["actions"]
	if cond.call(scene.state):
		return 0
	for i in actions.size():
		await act(actions[i])
		if scene.state.dead:
			return -1
		if cond.call(scene.state):
			return i + 1
		if scene.state.won:
			return -1
	return -1

func undo_steps(n: int) -> void:
	for i in n:
		scene.undo()
		if played.size() > 0:
			played.pop_back()
		await settle()

func find_all(ch: String) -> Array:
	var res: Array = []
	var rv := room()
	for r in rv.data.rows:
		for c in rv.data.cols:
			if rv.data.at(Vector2i(c, r)) == ch:
				res.append(Vector2i(c, r))
	return res

func has_used(s: Object, tag: String) -> bool:
	for k: String in s.used:
		if k.ends_with("|" + tag):
			return true
	return false
