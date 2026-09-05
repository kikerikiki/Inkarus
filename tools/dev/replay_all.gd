extends SceneTree

## Der maschinelle "Durchgang durch alle 40 Level": spielt die vom Python-
## Solver exportierten Lösungen (tools/dev/solutions.json) durch die ECHTEN
## Spielregeln (PuzzleRules) nach und prüft Sieg und peak == par.
## Damit ist für jedes ausgelieferte Level belegt: die Regeln des Spiels
## akzeptieren die Solver-Lösung 1:1.
##   godot --headless --path game --script res://../tools/dev/replay_all.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame  # Autoloads must exist before loading LevelCatalog.
	var f := FileAccess.open("res://../tools/dev/solutions.json", FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(f.get_as_text())
	var failures := 0
	var ids: Array = solutions.keys()
	ids.sort()
	var catalog_script: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var catalog: PackedStringArray = catalog_script.all_ids()
	for id: String in catalog:
		if not solutions.has(id):
			print("FAIL %s: Solver-Lösung fehlt" % id)
			failures += 1
	for id: String in ids:
		if not catalog.has(id):
			print("FAIL %s: Lösung gehört nicht zum aktuellen Katalog" % id)
			failures += 1
	for id: String in ids:
		var entry: Dictionary = solutions[id]
		var data := LevelData.load_from_file("res://levels/%s.txt" % id)
		if data.error != "":
			print("FAIL %s: %s" % [id, data.error])
			failures += 1
			continue
		var s := Rules.initial_state(data)  # settelt bereits
		var ok := true
		for action: Array in entry["actions"]:
			var kind: String = action[0]
			var ev: Array = []
			match kind:
				"m":
					ev = Rules.apply_move(data, s, int(action[1]))
				"c":
					ev = Rules.apply_climb(data, s, int(action[1]))
				"t":
					ev = Rules.apply_throw(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
				"s":
					ev = Rules.apply_suck(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
			if ev.is_empty() or s.dead:
				ok = false
				print("FAIL %s: Aktion %s abgelehnt oder tödlich" % [id, action])
				break
		if not ok:
			failures += 1
			continue
		if not s.won:
			print("FAIL %s: Lösung endet ohne Sieg" % id)
			failures += 1
		elif s.peak != int(entry["par"]) or s.peak != data.par:
			print("FAIL %s: peak %d != par %d" % [id, s.peak, entry["par"]])
			failures += 1
		else:
			print("OK   %s  (par %d, %d Aktionen)" % [id, s.peak, entry["actions"].size()])
	print("== %d/%d Level bestanden ==" % [ids.size() - failures, ids.size()])
	quit(1 if failures > 0 else 0)
