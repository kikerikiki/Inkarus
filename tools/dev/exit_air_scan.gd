extends SceneTree
## Lauf T4 B3: Welche Räume brauchen „Der Ausgang zählt auch ohne Boden“ (A2.3)?
##   godot --headless --path game --script res://../tools/dev/exit_air_scan.gd
## Spielt jede Lösung aus tools/dev/solutions.json (Hauptlösung, Tropfen, geheim)
## und meldet, wo Inky im Ausgang endet, ohne dass darunter etwas Festes steht
## (Zustand am Ende der Lösung). Dazu je Raum, ob PuzzleLevelScene.exit_floorless
## (die Bedingung des Tipps im Spiel) zutrifft. Nur eine Auskunft, kein Test.

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

func _init() -> void:
	_run()

func _play(data: PuzzleLevelData, actions: Array) -> PuzzleState:
	var s := Rules.initial_state(data)
	for action: Array in actions:
		var ev: Array = []
		match action[0]:
			"m": ev = Rules.apply_move(data, s, int(action[1]))
			"c": ev = Rules.apply_climb(data, s, int(action[1]))
			"t": ev = Rules.apply_throw(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
			"s": ev = Rules.apply_suck(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
		if ev.is_empty() or s.dead:
			return null
	return s

func _run() -> void:
	await process_frame
	var solutions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../tools/dev/solutions.json"))
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var scene_script: GDScript = load("res://scripts/puzzle/puzzle_level.gd")
	var needs := 0
	var shown := 0
	var missed: Array = []
	var extra: Array = []
	for id: String in catalog.all_ids():
		var m = manifest_script.load_from_file(catalog.path_for(id))
		for i in m.room_ids.size():
			var rid: String = m.room_ids[i]
			var data := LevelData.load_from_file(m.room_paths[i])
			if data.error != "" or not solutions.has(rid):
				continue
			var entry: Dictionary = solutions[rid]
			var relies: Array = []
			for key: String in ["actions", "drop_actions", "secret_actions"]:
				if not entry.has(key):
					continue
				var s := _play(data, entry[key])
				if s == null or not s.won:
					continue
				var goal: Vector2i = data.secret_cell if key == "secret_actions" else data.exit_cell
				if s.player == goal and goal.x >= 0 \
						and not Rules.is_solid(data, s, goal + Vector2i.DOWN):
					relies.append(key)
			var tip: bool = scene_script.exit_floorless(data)
			if not relies.is_empty():
				needs += 1
				print("braucht: %s  %s  Tipp %s" % [rid, relies, tip])
				if not tip:
					missed.append(rid)
			if tip:
				shown += 1
				if relies.is_empty():
					extra.append(rid)
	print("== %d Räume brauchen die Regel, der Tipp erscheint in %d; ohne Tipp: %s; Tipp ohne Bedarf: %s ==" % [needs, shown, missed, extra])
	quit(0)
