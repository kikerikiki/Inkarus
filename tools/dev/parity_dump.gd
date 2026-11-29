extends SceneTree

## Regel-Paritäts-Dump (Runde 3: volles Mechanik-Set): spielt auf jedem
## Testlevel eine deterministische Aktionsfolge (LCG-gesteuert) über
## PuzzleRules und schreibt die Zustands-Keys nach tools/dev/parity_trace.json.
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
	"res://../tools/solver/parity/par_wet.txt",
	"res://../tools/solver/parity/par_ladder.txt",
	"res://../tools/solver/parity/par_blocks.txt",
	"res://../tools/solver/parity/par_takt.txt",
	"res://../tools/solver/parity/par_rift_wind.txt",
	"res://../tools/solver/parity/par_belt_magnet.txt",
	"res://../tools/solver/parity/par_sand.txt",
	"res://../tools/solver/parity/par_items.txt",
	"res://../tools/solver/parity/par_eater.txt",
	"res://../tools/solver/parity/par_scale.txt",
	"res://../tools/solver/parity/par_lamp.txt",
	"res://../tools/solver/parity/par_drop.txt",
	"res://../tools/solver/parity/par_wet_forever.txt",
	"res://../tools/solver/parity/par_door_jam.txt",
	"res://../tools/solver/parity/par_door_block.txt",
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
		traces[path.get_file().get_basename() + "#toedlich"] = _trace_all(data)
	var f := FileAccess.open("res://../tools/dev/parity_trace.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(traces, "  "))
	print("trace geschrieben: ", traces.size(), " Level")
	quit(0)

func _trace(data: PuzzleLevelData) -> Array:
	var s := Rules.initial_state(data)  # settelt bereits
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
			"c": Rules.apply_climb(data, s, pick[1])
			"t": Rules.apply_throw(data, s, pick[1])
			"s": Rules.apply_suck(data, s, pick[1])
		keys.append(s.key())
	return keys

## Zweite Spur (Runde 6): ALLE gültigen Aktionen, auch die tödlichen. Stirbt
## Inky, steht der Zustand mit "|tot" in der Spur und es geht vom Start weiter.
func _trace_all(data: PuzzleLevelData) -> Array:
	var s := Rules.initial_state(data)
	var keys: Array = [s.key()]
	var lcg := 4242
	for step in STEPS:
		if s.dead or s.won:
			s = Rules.initial_state(data)
			keys.append(s.key())
		var actions := _enumerate_all(data, s)
		if actions.is_empty():
			break
		lcg = int((lcg * 1103515245 + 12345) % 2147483648)
		var pick: Array = actions[lcg % actions.size()]
		match pick[0]:
			"m": Rules.apply_move(data, s, pick[1])
			"c": Rules.apply_climb(data, s, pick[1])
			"t": Rules.apply_throw(data, s, pick[1])
			"s": Rules.apply_suck(data, s, pick[1])
		keys.append(s.key() + ("|tot" if s.dead else ""))
	return keys

func _enumerate_all(data: PuzzleLevelData, s: PuzzleState) -> Array:
	var out: Array = []
	for dx in [-1, 1]:
		var probe := s.clone()
		if not Rules.apply_move(data, probe, dx).is_empty():
			out.append(["m", dx])
	for dy in [-1, 1]:
		var probe := s.clone()
		if not Rules.apply_climb(data, probe, dy).is_empty():
			out.append(["c", dy])
	for r in data.rows:
		for c in data.cols:
			var t := Vector2i(c, r)
			if not Rules.throw_outcome(data, s, t).is_empty():
				out.append(["t", t])
	var suckable: Array = s.statues.keys()
	var wet_cells: Array = s.wet.keys()
	wet_cells.sort_custom(_cell_less)
	suckable.sort_custom(_cell_less)
	suckable.append_array(wet_cells)
	for t: Vector2i in suckable:
		if Rules.can_suck(data, s, t):
			out.append(["s", t])
	return out

## Gültige Aktionen in fester Reihenfolge: Züge, Klettern, Würfe
## (zeilenweise), Saugen (Statuen dann Nasse, zeilenweise sortiert).
## Aktionen, die töten, zählen nicht (exakt wie im Python-Gegenstück).
func _enumerate(data: PuzzleLevelData, s: PuzzleState) -> Array:
	var out: Array = []
	for dx in [-1, 1]:
		var probe := s.clone()
		var ev := Rules.apply_move(data, probe, dx)
		if not ev.is_empty() and not probe.dead:
			out.append(["m", dx])
	for dy in [-1, 1]:
		var probe := s.clone()
		var ev := Rules.apply_climb(data, probe, dy)
		if not ev.is_empty() and not probe.dead:
			out.append(["c", dy])
	if s.spent < Rules.budget_of(data, s):
		for r in data.rows:
			for c in data.cols:
				var t := Vector2i(c, r)
				if Rules.throw_outcome(data, s, t).is_empty():
					continue
				var probe2 := s.clone()
				Rules.apply_throw(data, probe2, t)
				if not probe2.dead:
					out.append(["t", t])
	var suckable: Array = s.statues.keys()
	var wet_cells: Array = s.wet.keys()
	wet_cells.sort_custom(_cell_less)
	suckable.sort_custom(_cell_less)
	suckable.append_array(wet_cells)
	for t: Vector2i in suckable:
		if not Rules.can_suck(data, s, t):
			continue
		var probe3 := s.clone()
		Rules.apply_suck(data, probe3, t)
		if not probe3.dead:
			out.append(["s", t])
	return out

static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)
