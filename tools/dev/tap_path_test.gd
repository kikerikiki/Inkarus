extends SceneTree
## Lauf D, Teil 2: Wegsuche für den Tipp (TapPath). Ein Tipp ist ein Auftrag:
## kürzester Weg, kein Warten, auch in den Tod; Frosch, Schiff und Koi
## antippen heißt: auf die Zelle darüber; jede Zelle mit einem Weg ist
## antippbar (w03_13_03 über dem offenen Faltboden).
##   godot --headless --path game --script res://../tools/dev/tap_path_test.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

var failures := 0

func _init() -> void:
	_run()

func check(ok: bool, message: String) -> void:
	print("OK   " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func room(text: String, extra := "") -> PuzzleLevelData:
	var d := LevelData.parse("# par: 0\n# ink: 3\n%s%s\n" % [extra, text], "t")
	if d.error != "":
		check(false, "Raum parst: " + d.error)
	return d

## Führt die Züge aus und liefert den Endzustand.
func walk(d: PuzzleLevelData, s: PuzzleState, moves: Array) -> PuzzleState:
	var e := s.clone()
	for m: Array in moves:
		var ev: Array = Rules.apply_move(d, e, m[1]) if m[0] == "m" else Rules.apply_climb(d, e, m[1])
		if ev.is_empty() or e.dead or e.won:
			break
	return e

func _run() -> void:
	# 2.1/2.2 Schere: im falschen Takt geht Inky trotzdem hinein, kein Warten.
	var d := room("########\n#S..L.E#\n########", "")
	var s := Rules.initial_state(d)
	var way := TapPath.search(d, s, Vector2i(5, 1))
	check(not way.is_empty() and (way["path"] as Array).size() == 4 and int(way["ghost"]) == 2,
		"Schere: Weg hinter die Schere ist 4 Schritte lang, der dritte ist tödlich (%s)" % [way])
	check((way["moves"] as Array).size() == 3 and walk(d, s, way["moves"]).dead,
		"Schere: ausgeführt endet der Weg mit dem Tod in der Schere")
	check(TapPath.find(d, s, Vector2i(4, 1)).size() == 3, "Schere: direkt angetippt, 3 Schritte")
	d = room("#######\n#S.L.E#\n#######")
	s = Rules.initial_state(d)
	way = TapPath.search(d, s, Vector2i(4, 1))
	check(int(way.get("ghost", 9)) == -1 and (way["moves"] as Array).size() == 3,
		"Schere im offenen Takt: gerader Weg ohne Umweg")
	# Kein Hin und Her: Kein Weg ist länger als die Zahl der Zellen.
	check(TapPath.clean(d, s, Vector2i(5, 1)), "Ausgang hinter offener Schere: sauber erreichbar")
	d = room("########\n#S..L.E#\n########")
	s = Rules.initial_state(d)
	check(not TapPath.clean(d, s, Vector2i(6, 1)),
		"Ausgang hinter schnappender Schere: nicht sauber erreichbar (Anzeige)")
	# Pfütze: hinein ist antippbar, dahinter nicht.
	d = room("######\n#S..E#\n###~##\n######")
	s = Rules.initial_state(d)
	check(TapPath.find(d, s, Vector2i(4, 1)).is_empty(), "Pfütze: dahinter kein Weg")
	check(walk(d, s, TapPath.find(d, s, Vector2i(3, 1))).dead, "Pfütze: Luft darüber antippbar, Inky stirbt")
	check(walk(d, s, TapPath.find(d, s, Vector2i(3, 2))).dead, "Pfütze: das Wasser selbst antippbar")
	# Dornen am Boden: hinein und dahinter antippbar, ausgeführt bis zum Tod.
	d = room("#######\n#S.^.E#\n#######")
	s = Rules.initial_state(d)
	way = TapPath.search(d, s, Vector2i(4, 1))
	check(not way.is_empty() and (way["moves"] as Array).size() == 2 and walk(d, s, way["moves"]).dead,
		"Dornen: Tipp dahinter, Inky geht hinein und stirbt")
	# 2.3 Frosch, Schiff, Koi: die Zelle darüber.
	d = room("##########\n#........#\n#S......E#\n##)#######")
	s = Rules.initial_state(d)
	check(TapPath.tap_cell(d, s, Vector2i(2, 3)) == Vector2i(2, 2), "Frosch antippen: Zelle darüber")
	check(TapPath.find(d, s, Vector2i(2, 2)) == [["m", 1]], "Frosch: Zelle darüber, ein Schritt")
	d = room("##########\n#S......E#\n##b~~~~###\n##########")
	s = Rules.initial_state(d)
	check(TapPath.tap_cell(d, s, Vector2i(2, 2)) == Vector2i(2, 1), "Schiff antippen: Zelle darüber")
	check(TapPath.find(d, s, Vector2i(2, 1)) == [["m", 1]], "Schiff: Zelle darüber, ein Schritt")
	d = room("##########\n#S......E#\n##C~~~~###\n##########")
	s = Rules.initial_state(d)
	check(TapPath.tap_cell(d, s, Vector2i(2, 2)) == Vector2i(2, 1), "Koi antippen: Zelle darüber")
	check(TapPath.find(d, s, Vector2i(2, 1)) == [["m", 1]], "Koi: Zelle darüber, ein Schritt")
	# 2.4 w03_13_03 (seit Lauf F, 3.2 liegt die Platte unter der Landung, das
	# untere Echo hält sie): Der Boden vor dem Ausgang ist offen. Ein Tipp
	# dahinter ist ein Auftrag: Inky geht los und fällt durch den Faltboden.
	d = PuzzleLevelData.load_from_file("res://levels/rooms/w03_13_03.txt")
	s = Rules.initial_state(d)
	for a: Array in [["t", Vector2i(1, 2)], ["t", Vector2i(1, 2)], ["m", -1], ["m", 1], ["s", Vector2i(4, 4)]]:
		match a[0]:
			"t": Rules.apply_throw(d, s, a[1])
			"s": Rules.apply_suck(d, s, a[1])
			"m": Rules.apply_move(d, s, a[1])
	check(s.player == Vector2i(5, 2), "w03_13_03: Inky steht vor der Schere")
	var over := TapPath.search(d, s, Vector2i(7, 2))
	check(not over.is_empty() and (over["path"] as Array).size() == 2,
		"w03_13_03: die Zelle über dem offenen Faltboden ist antippbar (%s)" % [over])
	var end := walk(d, s, over.get("moves", []))
	check(end.player == Vector2i(7, 4), "w03_13_03: ausgeführt fällt Inky durch den Faltboden (%s)" % end.player)
	# Jede Zelle des Raums mit einem Weg: Ziel und Ausführung passen zusammen.
	var cells := 0
	for y in d.rows:
		for x in d.cols:
			var c := Vector2i(x, y)
			var w := TapPath.search(d, s, c)
			if w.is_empty():
				continue
			cells += 1
			check((w["moves"] as Array).size() <= (w["path"] as Array).size(), "Teilweg nie länger")
	check(cells >= 8, "w03_13_03: %d Zellen antippbar" % cells)
	print("tap_path_test: %d Fehler" % failures)
	quit(1 if failures > 0 else 0)
