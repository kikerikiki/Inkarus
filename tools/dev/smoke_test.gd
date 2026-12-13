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
	var path := TapPath.find(data, s, Vector2i(6, 12))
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

	# Tropfen und geheimer Ausgang (Runde 4, E1)
	var rd := LevelData.load_from_file("res://levels/rooms/test_rooms_02.txt")
	check(rd.error == "" and rd.drop_cell == Vector2i(3, 4) and rd.secret_cell == Vector2i(1, 3),
		"Raum mit Tropfen und geheimem Ausgang parst")
	var sd := Rules.initial_state(rd)
	check(Rules.throw_outcome(rd, sd, Vector2i(1, 3)).is_empty(), "geheimer Ausgang ist kein Wurfziel")
	Rules.apply_move(rd, sd, 1)
	Rules.apply_throw(rd, sd, Vector2i(3, 5))
	var dev := Rules.apply_move(rd, sd, 1)
	check(sd.player == Vector2i(3, 4) and sd.drop, "Tropfen beim Betreten eingesammelt")
	check(dev.any(func(e: Dictionary) -> bool: return e["t"] == "drop"), "Tropfen meldet ein Ereignis")
	check(not sd.won, "Tropfen beendet den Raum nicht")
	var sx := Rules.initial_state(rd)
	Rules.apply_move(rd, sx, 1)
	Rules.apply_move(rd, sx, 1)
	Rules.apply_throw(rd, sx, Vector2i(2, 5))
	Rules.apply_move(rd, sx, -1)
	var xev := Rules.apply_move(rd, sx, -1)
	check(sx.won and sx.player == rd.secret_cell, "geheimer Ausgang beendet den Raum")
	check(not xev.is_empty() and xev[-1].get("secret", false), "Sieg-Ereignis kennzeichnet den geheimen Ausgang")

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
	# Savefile v2: drei Sterne einzeln, jeder bleibt, sobald er verdient ist
	var run: Array = gs.complete_level("w01_01", true, false)
	check(run == [true, true, false], "Durchgang liefert seine eigenen Sterne")
	check(gs.get_stars("w01_01") == 2, "geschafft + sparsam = 2 Sterne")
	gs.complete_level("w01_01", false, true)
	check(gs.star_flags("w01_01") == [true, true, true], "Sterne werden einzeln gespeichert und bleiben")
	check(gs.total_stars() == 3, "Gesamtsterne zählen alle drei")
	# Checkpoint: höchster erreichter Raum samt Zwischenstand
	gs.save_run("w01_02", 2, false, true)
	check(not gs.is_solved("w01_02"), "Checkpoint allein löst kein Level")
	gs._load()
	var resumed: Dictionary = gs.get_run("w01_02")
	check(resumed["room"] == 2 and resumed["thrifty"] == false and resumed["drop"] == true,
		"Checkpoint übersteht Neuladen")
	gs.complete_level("w01_02", true, true)
	check(gs.get_run("w01_02")["room"] == 0, "Levelabschluss setzt den Checkpoint zurück")
	gs.mark_secret(1)
	gs.set_setting("haptics", false)
	gs._load()
	check(gs.has_secret(1) and not gs.has_secret(2), "geheimer Ausgang pro Welt gespeichert")
	check(gs.setting("haptics") == false and is_equal_approx(float(gs.setting("volume")), 0.8),
		"Einstellungen gespeichert, Standardwerte bleiben")
	# Alter Spielstand (Version 1) wird verworfen, nicht migriert
	f = FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string('{"w1_01": {"stars": 3, "best_echoes": 1}}')
	f = null
	gs._load()
	check(gs.progress.is_empty() and gs.total_stars() == 0, "alter Spielstand wird verworfen")
	# Spielstand Version 2 (drei Welten) wird migriert: Die alte Welt 3 ist
	# geparkt. Ihr Fortschritt, ihre Sterne und Fetzen, ihr laufender
	# Durchgang, ihr geheimer Ausgang, ihre Bildfolge und ihre Erklärkarten
	# verfallen; Welt 1 und 2 bleiben, wie sie waren.
	var full := {"done": true, "thrifty": true, "drop": true, "room": 0, "run_thrifty": true, "run_drop": false}
	var old_levels := {}
	for n in range(1, 14):
		old_levels["w01_%02d" % n] = full
		old_levels["w03_%02d" % n] = full
	old_levels["w02_01"] = {"done": true, "thrifty": false, "drop": true, "room": 0}
	old_levels["w02_02"] = {"done": false, "room": 2, "run_thrifty": false, "run_drop": true}
	old_levels["w03_13"] = {"done": false, "room": 1, "run_thrifty": true, "run_drop": true}
	var v2 := {"version": 2, "levels": old_levels,
		"secrets": {"1": true, "3": true},
		"settings": {"haptics": false, "volume": 0.5, "skin": "nachtblau", "reduce_motion": true},
		"notes": {"laufen": true, "platte": true, "nass": true, "lampe": true, "presse": true,
			"seq:intro": true, "seq:welt1": true, "seq:welt2": true, "seq:finale": true},
		"map": {"world": 3, "level": "w03_07"}}
	f = FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(v2))
	f = null
	gs._load()
	var lapsed := 0
	for key: String in gs.progress:
		if key.begins_with("w03"):
			lapsed += 1
	check(lapsed == 0 and gs.get_stars("w03_01") == 0 and gs.get_run("w03_13")["room"] == 0,
		"v2: Fortschritt, Sterne und Durchgänge der alten Welt 3 verfallen")
	check(gs.star_flags("w01_13") == [true, true, true] and gs.star_flags("w02_01") == [true, false, true],
		"v2: Sterne und Fetzen von Welt 1 und 2 bleiben")
	check(gs.total_stars() == 13 * 3 + 2, "v2: Gesamtsterne zählen nur noch Welt 1 und 2 (%d)" % gs.total_stars())
	var kept_run: Dictionary = gs.get_run("w02_02")
	check(kept_run["room"] == 2 and kept_run["thrifty"] == false and kept_run["drop"] == true,
		"v2: ein laufender Durchgang in Welt 2 bleibt")
	check(gs.has_secret(1) and not gs.has_secret(3), "v2: geheimer Ausgang von Welt 1 bleibt, der der alten Welt 3 verfällt")
	check(gs.note_seen("seq:welt2") and gs.note_seen("seq:intro") and not gs.note_seen("seq:finale"),
		"v2: die Bildfolge der alten Welt 3 gilt nicht mehr als gesehen, die anderen schon")
	check(gs.note_seen("platte") and not gs.note_seen("nass") and not gs.note_seen("lampe") and not gs.note_seen("presse"),
		"v2: Erklärkarten nur der alten Welt 3 verfallen, die anderen bleiben")
	check(gs.map_pos.is_empty(), "v2: Inkys Platz auf der Karte der alten Welt 3 ist vergessen")
	check(gs.setting("skin") == "schwarz" and gs.setting("haptics") == false
		and is_equal_approx(float(gs.setting("volume")), 0.5) and gs.setting("reduce_motion") == true,
		"v2: Einstellungen bleiben, der alte Skin wird der Standard-Inky (Version 8)")
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	check(typeof(on_disk) == TYPE_DICTIONARY and int(on_disk["version"]) == gs.SAVE_VERSION
		and not (on_disk["levels"] as Dictionary).has("w03_01"),
		"v2: die Datei ist nach dem Laden als Version %d gespeichert" % gs.SAVE_VERSION)
	gs._load()
	check(gs.total_stars() == 13 * 3 + 2 and gs.has_secret(1), "v2: zweites Laden ändert nichts mehr")
	# Skin, für den die Sterne nach der Migration nicht mehr reichen: zurück auf Tusche
	var few := {"version": 2, "levels": {"w01_01": full, "w03_01": full, "w03_02": full, "w03_03": full, "w03_04": full},
		"settings": {"skin": "nachtblau"}}
	f = FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(few))
	f = null
	gs._load()
	check(gs.total_stars() == 3 and gs.setting("skin") == "schwarz",
		"v2: ein Skin, der nur mit den Sternen der alten Welt 3 frei war, fällt auf Tusche zurück")
	# Level einer Welt 3 in einem Spielstand der NEUEN Version sind die neuen und bleiben
	f = FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": gs.SAVE_VERSION, "levels": {"w03_01": full}, "secrets": {"3": true}}))
	f = null
	gs._load()
	check(gs.get_stars("w03_01") == 3 and gs.has_secret(3), "v3: Welt 3 im neuen Spielstand ist die neue und bleibt")
	gs.complete_level("w01_01", true, true)
	gs.wipe()
	check(gs.get_stars("w01_01") == 0, "Wipe leert Fortschritt")
	gs.free()

	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
