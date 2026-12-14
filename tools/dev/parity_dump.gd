extends SceneTree

## Regel-Paritäts-Dump (Runde 3: volles Mechanik-Set): spielt auf jedem
## Testlevel eine deterministische Aktionsfolge (LCG-gesteuert) über
## PuzzleRules und schreibt die Zustands-Keys nach tools/dev/parity_trace.json.
## tools/solver/parity_check.py spielt exakt dieselbe Folge über den
## Python-Solver und vergleicht. Ungleich = Regeldrift = Solver lügt.
##
## Lauf A, A2: Für die Räume der neuen Mechaniken (FULL) zusätzlich der GANZE
## Zustandsraum: Breitensuche über alle gültigen Aktionen (auch die tödlichen),
## pro Zustand eine Zeile aus Schlüssel, jeder Aktion mit Folgeschlüssel und,
## bei Würfen, der Wurfvorschau (Endzelle, Froschsprünge, Strich). In der Spur
## stehen je Zeile acht Zeichen ihres MD5; parity_check.py baut dieselben Zeilen.
##
##   godot --headless --path game --script res://../tools/dev/parity_dump.gd
##   ... parity_dump.gd -- <raum> <index>   zeigt die Zeile im Klartext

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
	"res://../tools/solver/parity/par_fold_basic.txt",
	"res://../tools/solver/parity/par_fold_edge.txt",
	"res://../tools/solver/parity/par_fold_inverse.txt",
	"res://../tools/solver/parity/par_ship_basic.txt",
	"res://../tools/solver/parity/par_ship_edge.txt",
	"res://../tools/solver/parity/par_ship_mix.txt",
	"res://../tools/solver/parity/par_frog_basic.txt",
	"res://../tools/solver/parity/par_frog_chain.txt",
	"res://../tools/solver/parity/par_frog_mix.txt",
	"res://../tools/solver/parity/par_brush_basic.txt",
	"res://../tools/solver/parity/par_brush_edge.txt",
	"res://../tools/solver/parity/par_brush_wet.txt",
	"res://../tools/solver/parity/par_koi_basic.txt",
	"res://../tools/solver/parity/par_koi_edge.txt",
	"res://../tools/solver/parity/par_koi_mix.txt",
	"res://../tools/solver/parity/par_bamboo_basic.txt",
	"res://../tools/solver/parity/par_bamboo_edge.txt",
	"res://../tools/solver/parity/par_bamboo_mix.txt",
	"res://../tools/solver/parity/par_mix_ride.txt",
	"res://../tools/solver/parity/par_mix_eater.txt",
	"res://../tools/solver/parity/par_mix_frog_rift.txt",
	"res://../tools/solver/parity/par_mix_koi_rift.txt",
	# Lauf B, Teil 0
	"res://../tools/solver/parity/par_scissor_basic.txt",
	"res://../tools/solver/parity/par_scissor_mix.txt",
	"res://../tools/solver/parity/par_fold_plate.txt",
	"res://../tools/solver/parity/par_fold_plate_wet.txt",
	"res://../tools/solver/parity/par_fold_plate_inv.txt",
	"res://../tools/solver/parity/par_ship_cargo.txt",
	"res://../tools/solver/parity/par_ship_cargo_mix.txt",
	"res://../tools/solver/parity/par_koi_fall.txt",
	"res://../tools/solver/parity/par_koi_stack.txt",
	"res://../tools/solver/parity/par_koi_stack_wet.txt",
	"res://../tools/solver/parity/par_bamboo_sleep.txt",
	"res://../tools/solver/parity/par_bamboo_lift.txt",
	"res://../tools/solver/parity/par_brush_ladder.txt",
	"res://../tools/solver/parity/par_los_corner.txt",
	"res://../tools/solver/parity/par_frog_impact.txt",
	"res://../tools/solver/parity/par_frog_corner.txt",
	"res://../tools/solver/parity/par_rain_roofs.txt",
	"res://../tools/solver/parity/par_rain_objects.txt",
	"res://../tools/solver/parity/par_rain_ship.txt",
	"res://../tools/solver/parity/par_rain_soft.txt",
	"res://../tools/solver/parity/par_rain_blot.txt",
	"res://../tools/solver/parity/par_cloud.txt",
	"res://../tools/solver/parity/par_cloud_wall.txt",
	"res://../tools/solver/parity/par_dark_echo.txt",
	"res://../tools/solver/parity/par_dark_rain.txt",
	"res://../tools/solver/parity/par_hook.txt",
	"res://../tools/solver/parity/par_hook_block.txt",
	"res://../tools/solver/parity/par_rain_one.txt",
	"res://../tools/solver/parity/par_cloud_walk.txt",
	"res://../tools/solver/parity/par_dark_kill.txt",
	"res://../tools/solver/parity/par_dark_wet.txt",
	"res://../tools/solver/parity/par_end_dark.txt",
	# Lauf T3: Glut, rissige Wand
	"res://../tools/solver/parity/par_ember.txt",
	"res://../tools/solver/parity/par_ember_block.txt",
	"res://../tools/solver/parity/par_ember_sand.txt",
	"res://../tools/solver/parity/par_ember_wind.txt",
	"res://../tools/solver/parity/par_ember_exit.txt",
	"res://../tools/solver/parity/par_crack.txt",
	"res://../tools/solver/parity/par_crack_fall.txt",
	"res://../tools/solver/parity/par_ember_crack.txt",
	# Lauf T4, A2: Brocken in der Wand, Rollen durch die Lücke, Ausgang ohne Boden
	"res://../tools/solver/parity/par_crack_lodge.txt",
	"res://../tools/solver/parity/par_crack_roll.txt",
	"res://../tools/solver/parity/par_exit_air.txt",
	# Lauf T4, B: frog_uses (der Frosch taucht ab), leere Stelle
	"res://../tools/solver/parity/par_frog_uses.txt",
	"res://../tools/solver/parity/par_frog_dive.txt",
	# Lauf T5: altes Echo, das offene Blatt (free), Regen im Bonus von Welt 5
	"res://../tools/solver/parity/par_old_echo.txt",
	"res://../tools/solver/parity/par_old_move.txt",
	"res://../tools/solver/parity/par_old_rain.txt",
	"res://../tools/solver/parity/par_free.txt",
	"res://../tools/solver/parity/par_bonus_rain.txt",
	# Lauf R1: Brocken nur auf Boden, Last der Waage, Wind ohne Vorschau
	"res://../tools/solver/parity/par_boulder_ground.txt",
	"res://../tools/solver/parity/par_scale_load.txt",
	"res://../tools/solver/parity/par_wind_calm.txt",
	# Lauf T7: Stufe durch die Zelle über Inky, Brocken fällt durch die rissige Wand
	"res://../tools/solver/parity/par_step_over.txt",
	"res://../tools/solver/parity/par_step_dark.txt",
	"res://../tools/solver/parity/par_step_ride.txt",
	"res://../tools/solver/parity/par_crack_through.txt",
	"res://../tools/solver/parity/par_crack_land.txt",
]
const STEPS := 80
## Räume mit vollständigem Zustandsraum-Vergleich (Spur "<raum>#voll").
const FULL := [
	"par_fold_basic",
	"par_fold_edge",
	"par_fold_inverse",
	"par_ship_basic",
	"par_ship_edge",
	"par_ship_mix",
	"par_frog_basic",
	"par_frog_chain",
	"par_frog_mix",
	"par_brush_basic",
	"par_brush_edge",
	"par_brush_wet",
	"par_koi_basic",
	"par_koi_edge",
	"par_koi_mix",
	"par_bamboo_basic",
	"par_bamboo_edge",
	"par_bamboo_mix",
	"par_mix_ride",
	"par_mix_eater",
	"par_mix_frog_rift",
	"par_mix_koi_rift",
	# Lauf B, Teil 0
	"par_scissor_basic",
	"par_scissor_mix",
	"par_fold_plate",
	"par_fold_plate_wet",
	"par_fold_plate_inv",
	"par_ship_cargo",
	"par_ship_cargo_mix",
	"par_koi_fall",
	"par_koi_stack",
	"par_koi_stack_wet",
	"par_bamboo_sleep",
	"par_bamboo_lift",
	"par_brush_ladder",
	# Lauf D, Teil 1
	"par_los_corner",
	"par_frog_impact",
	"par_frog_corner",
	# Lauf T1: Welt 4 (Regen)
	"par_rain_roofs",
	"par_rain_objects",
	"par_rain_ship",
	"par_rain_soft",
	"par_rain_blot",
	"par_cloud",
	"par_cloud_wall",
	"par_dark_echo",
	"par_dark_rain",
	"par_hook",
	"par_hook_block",
	"par_rain_one",
	"par_cloud_walk",
	"par_dark_kill",
	"par_dark_wet",
	"par_end_dark",
	"par_ember",
	"par_ember_block",
	"par_ember_sand",
	"par_ember_wind",
	"par_ember_exit",
	"par_crack",
	"par_crack_fall",
	"par_ember_crack",
	"par_crack_lodge",
	"par_crack_roll",
	"par_exit_air",
	# Lauf T4, B: frog_uses (der Frosch taucht ab), leere Stelle
	"par_frog_uses",
	"par_frog_dive",
	# Lauf T5: altes Echo, das offene Blatt (free), Regen im Bonus von Welt 5
	"par_old_echo",
	"par_old_move",
	"par_old_rain",
	"par_free",
	"par_bonus_rain",
	# Lauf R1: Brocken nur auf Boden, Last der Waage, Wind ohne Vorschau
	"par_boulder_ground",
	"par_scale",
	"par_scale_load",
	"par_wind_calm",
	# Lauf T7: Stufe durch die Zelle über Inky, Brocken fällt durch die rissige Wand
	"par_step_over",
	"par_step_dark",
	"par_step_ride",
	"par_crack_through",
	"par_crack_land",
]
## Höchstzahl ausgewerteter Zustände je Raum (Breitensuche, feste Reihenfolge).
const FULL_CAP := 6000
## Die Testräume aus tools/solver/test_new_rules.py (dort `--export`): Jeder
## Raum, an dem der Solver eine Regel behauptet, wird hier auch im Spiel
## durchgespielt (Spur "case_NNN#voll", die ersten CASE_CAP Zustände).
const CASES := "res://../tools/solver/parity/new_rule_cases.txt"
const CASE_CAP := 400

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
		if FULL.has(path.get_file().get_basename()):
			var lines := _full(data, FULL_CAP)
			var args := OS.get_cmdline_user_args()
			if args.size() == 2 and args[0] == path.get_file().get_basename():
				print(lines[int(args[1])])
			traces[path.get_file().get_basename() + "#voll"] = _sums(lines)
	var cases := FileAccess.open(CASES, FileAccess.READ)
	if cases == null:
		push_error("fehlt: " + CASES)
		quit(1)
		return
	for block: String in cases.get_as_text().split("=== ", false):
		var cut := block.find("\n")
		var name := block.substr(0, cut).strip_edges()
		var data := LevelData.parse(block.substr(cut + 1), name)
		if data.error != "":
			push_error(name + ": " + data.error)
			quit(1)
			return
		traces[name + "#voll"] = _sums(_full(data, CASE_CAP))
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

## Der ganze Zustandsraum als Zeilen (siehe Kopf). Reihenfolge: Breitensuche
## ab dem Startzustand, Aktionen in der Reihenfolge von _enumerate_all.
func _full(data: PuzzleLevelData, cap: int) -> Array:
	var start := Rules.initial_state(data)
	var order: Array = [start]
	var seen := {start.key(): true}
	var out: Array = []
	var i := 0
	while i < order.size() and i < cap:
		var s: PuzzleState = order[i]
		i += 1
		var line := s.key()
		if s.dead or s.won:
			out.append(line + "|ende")
			continue
		for pick: Array in _enumerate_all(data, s):
			var n := s.clone()
			var word := ""
			match pick[0]:
				"m":
					Rules.apply_move(data, n, pick[1])
					word = "m%d" % pick[1]
				"c":
					Rules.apply_climb(data, n, pick[1])
					word = "c%d" % pick[1]
				"t":
					word = "t%s%s" % [pick[1], _preview(Rules.throw_preview(data, s, pick[1]))]
					Rules.apply_throw(data, n, pick[1])
				"s":
					Rules.apply_suck(data, n, pick[1])
					word = "s%s" % pick[1]
			var k := n.key()
			line += " ;%s=%s%s" % [word, k, "|tot" if n.dead else ("|sieg" if n.won else "")]
			if not n.dead and not n.won and not seen.has(k):
				seen[k] = true
				order.append(n)
		out.append(line)
	return out

## Je Zeile die ersten acht Zeichen ihres MD5, aneinandergehängt (hält die
## Spur klein; parity_check.py rechnet genauso).
func _sums(lines: Array) -> String:
	var out := ""
	for line: String in lines:
		out += line.md5_text().substr(0, 8)
	return out

## Wurfvorschau als Text: {Art,Endzelle,[von>nach, ...],Strich oder -,w?}
func _preview(out: Dictionary) -> String:
	var flings: Array = []
	for e: Dictionary in out.get("flings", []):
		flings.append("%s>%s" % [e["from"], e["to"]])
	var stroke := "-"
	if out.has("stroke"):
		stroke = str(out["stroke"]) + ("w" if out["stroke_wet"] else "")
	return "{%s,%s,[%s],%s}" % [out["kind"], out["cell"], ", ".join(flings), stroke]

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
