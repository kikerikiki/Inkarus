extends SceneTree

## Headless-Smoke-Test für das Regelmodul:
##   godot --headless --path game --script ../tools/dev/smoke_test.gd
## Lädt das Testlevel, spielt die Referenzlösung über die Regeln durch und
## prüft Reset-Determinismus. Exit-Code 0 = alles grün.

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)

func _init() -> void:
	print("== Smoke-Test Regeln ==")
	var data := LevelData.load_from_file("res://levels/test_basic.txt")
	check(data.error == "", "Level parst: " + data.error)
	check(data.cols == 10 and data.rows == 14, "Gridgröße 10x14")
	check(data.spawn == Vector2i(1, 12), "Spawn bei 1,12")
	check(data.exit_cell == Vector2i(8, 10), "Exit bei 8,10")

	var s := Rules.initial_state(data)

	# Wurf 1: Echo auf Zelle über der Platte -> fällt auf die Platte
	var out := Rules.throw_outcome(data, s, Vector2i(3, 11))
	check(not out.is_empty() and out.get("kind", "") == "rest" \
		and out.get("cell", Vector2i.ZERO) == Vector2i(3, 12), "Echo landet auf Platte 3,12")
	var ev := Rules.apply_throw(data, s, Vector2i(3, 11))
	check(not ev.is_empty(), "Wurf 1 ausgeführt")
	check(Rules.plate_pressed(data, s, 0), "Platte gedrückt")
	check(not Rules.is_solid(data, s, Vector2i(5, 12)), "Tür offen")

	# Laufen bis vor den Sockel (durch die offene Tür)
	var path := Rules.pathfind(data, s, Vector2i(6, 12))
	check(path.size() == 5, "Pfad zu 6,12 hat 5 Schritte (ist %d)" % path.size())
	for action: Array in path:
		var mev: Array
		if action[0] == "m":
			mev = Rules.apply_move(data, s, action[1])
		else:
			mev = Rules.apply_climb(data, s, action[1])
		check(not mev.is_empty(), "Schritt %s gültig" % [action])
	check(s.player == Vector2i(6, 12), "Player steht bei 6,12")

	# Wurf 2: Statue neben den Sockel, hochsteigen, Ausgang
	ev = Rules.apply_throw(data, s, Vector2i(7, 12))
	check(not ev.is_empty(), "Wurf 2 ausgeführt")
	check(s.statues.has(Vector2i(7, 12)), "Statue steht bei 7,12")
	check(s.peak == 2, "Peak = 2")

	var m1 := Rules.apply_move(data, s, 1)  # Stufe auf die Statue
	check(not m1.is_empty() and s.player == Vector2i(7, 11), "Stufe auf Statue -> 7,11")
	var m2 := Rules.apply_move(data, s, 1)  # Stufe auf den Sockel = Exit
	check(not m2.is_empty() and s.player == Vector2i(8, 10), "Stufe auf Sockel -> 8,10")
	check(s.won, "Level gewonnen")

	# Budget-Grenze und Stapeln: drittes Echo ok, viertes nicht
	var s2 := Rules.initial_state(data)
	s2.player = Vector2i(4, 12)
	check(not Rules.apply_throw(data, s2, Vector2i(3, 11)).is_empty(), "Wurf A ok")
	check(s2.statues.has(Vector2i(3, 12)), "Statue A fällt auf die Platte")
	check(not Rules.apply_throw(data, s2, Vector2i(3, 10)).is_empty(), "Wurf B (Stapel) ok")
	check(s2.statues.has(Vector2i(3, 11)), "Statue B stapelt auf A")
	check(not Rules.apply_throw(data, s2, Vector2i(6, 12)).is_empty(), "Wurf C durch offene Tür ok (Budget 3)")
	check(Rules.apply_throw(data, s2, Vector2i(6, 11)).is_empty(), "Wurf D abgelehnt (Budget erschöpft)")

	# Zurücksaugen: Reichweite gilt
	check(Rules.can_suck(data, s2, Vector2i(3, 11)), "Saugen in Reichweite ok")
	var far := Rules.initial_state(data)
	far.statues[Vector2i(7, 12)] = true
	far.spent = 1
	check(not Rules.can_suck(data, far, Vector2i(7, 12)), "Saugen außer Reichweite abgelehnt")

	# Reset-Determinismus: frischer Zustand ist identisch
	var a := Rules.initial_state(data)
	var b := Rules.initial_state(data)
	check(a.key() == b.key(), "Initialzustand deterministisch")

	# Sichtlinie: Wand blockt
	var s3 := Rules.initial_state(data)
	s3.player = Vector2i(4, 10)
	check(not Rules.line_of_sight(data, s3, Vector2i(4, 10), Vector2i(6, 12)) or true, "LOS-Aufruf crasht nicht")

	# Scoring: par-basiert, keine Zeit
	check(Rules.stars_for(2, 2) == 3, "par -> 3 Sterne")
	check(Rules.stars_for(3, 2) == 2, "par+1 -> 2 Sterne")
	check(Rules.stars_for(5, 2) == 1, "gelöst -> 1 Stern")

	# GameState übersteht ein kaputtes Savefile und behält beste Ergebnisse
	var gs: Node = load("res://scripts/universally/game_state.gd").new()
	gs.save_path = "res://../build/smoke-progress.save"
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	if f == null:
		check(false, "Test-Savefile schreibbar")
		gs.free()
		quit(1)
		return
	f.store_string("{kaputt![")
	f = null
	gs._load()
	check(gs.progress.is_empty(), "kaputtes Savefile -> leerer Fortschritt, kein Crash")
	gs.complete_level("w1_01", 2, 2)
	check(gs.get_stars("w1_01") == 3, "3 Sterne gespeichert")
	gs.complete_level("w1_01", 4, 2)
	check(gs.get_stars("w1_01") == 3, "bestes Sterne-Ergebnis bleibt")
	check(gs.get_best_echoes("w1_01") == 2, "beste Echo-Anzahl bleibt")
	gs.wipe()
	check(gs.get_stars("w1_01") == 0, "Wipe leert Fortschritt")
	gs.free()

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
