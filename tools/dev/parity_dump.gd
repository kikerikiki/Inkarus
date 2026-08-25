extends SceneTree

## Regel-Paritäts-Dump: spielt auf jedem Testlevel eine deterministische
## Aktionsfolge (LCG-gesteuert) über PuzzleRules und schreibt die
## Zustands-Keys nach tools/dev/parity_trace.json.
## tools/solver/parity_check.py spielt exakt dieselbe Folge über den
## Python-Solver und vergleicht. Ungleich = Regeldrift = Solver lügt.
##
##   godot --headless --path game --script res://../tools/dev/parity_dump.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

const LEVELS := [
	"res://levels/test_basic.txt",
	"res://../tools/solver/negative/neg1_walled_exit.txt",
	"res://../tools/solver/negative/neg2_tower_budget.txt",
	"res://../tools/solver/negative/neg3_door_no_plate.txt",
	"res://../tools/solver/negative/neg4_double_puddle.txt",
	"res://../tools/solver/negative/neg5_useless_points.txt",
]
const STEPS := 80

func _init() -> void:
	var traces := {}
	for path: String in LEVELS:
		var data := LevelData.load_from_file(path)
		if data.error != "":
			push_error(path + ": " + data.error)
			quit(1)
			return
		traces[path.get_file().get_basename()] = _trace(data)
	var f := FileAccess.open("res://../tools/dev/parity_trace.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(traces, "  "))
	print("trace geschrieben: ", traces.size(), " Level")
	quit(0)

func _trace(data: PuzzleLevelData) -> Array:
	var s := Rules.initial_state(data)
	var settle_ev: Array = []
	Rules.settle(data, s, settle_ev)
	var keys: Array = [s.key()]
	var lcg := 42
	for step in STEPS:
		if s.dead or s.won:
			break
		var actions := _enumerate(data, s)
		if actions.is_empty():
			break
		lcg = int((lcg * 1103515245 + 12345) % 2147483648)
		var pick: Array = actions[lcg % actions.size()]
		match pick[0]:
			"m": Rules.apply_move(data, s, pick[1])
			"t": Rules.apply_throw(data, s, pick[1])
			"s": Rules.apply_suck(data, s, pick[1])
		keys.append(s.key())
	return keys

## Gültige Aktionen in fester Reihenfolge: Züge, Würfe (zeilenweise),
## Saugen (zeilenweise). Aktionen, die töten, zählen nicht (wie im Solver).
func _enumerate(data: PuzzleLevelData, s: PuzzleState) -> Array:
	var out: Array = []
	for dx in [-1, 1]:
		var probe := s.clone()
		var ev := Rules.apply_move(data, probe, dx)
		if not ev.is_empty() and not probe.dead:
			out.append(["m", dx])
	if s.spent < data.ink:
		for r in data.rows:
			for c in data.cols:
				var t := Vector2i(c, r)
				if Rules.throw_outcome(data, s, t).is_empty():
					continue
				var probe2 := s.clone()
				Rules.apply_throw(data, probe2, t)
				if not probe2.dead:
					out.append(["t", t])
	var statue_cells: Array = s.statues.keys()
	statue_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	for t: Vector2i in statue_cells:
		if not Rules.can_suck(data, s, t):
			continue
		var probe3 := s.clone()
		Rules.apply_suck(data, probe3, t)
		if not probe3.dead:
			out.append(["s", t])
	return out
