extends SceneTree

## Spielstand Version 3 (vier Welten) -> Version 4 (fünf Welten), T1.0 des
## Masterplans „Trauer“: Das Tuschebild war Welt 4 und ist jetzt Welt 5,
## Welt 4 (Regen) ist neu. Nichts darf verloren gehen.
##   - jedes Feld, das an Welt 4 hing, wandert nach Welt 5: Sterne (geschafft,
##     sparsam, Tropfen und damit der Fetzen), laufender Durchgang, geheimer
##     Ausgang, Kartenposition
##   - Welt 1 bis 3, Notizen, gesehene Bildfolgen und Einstellungen bleiben
##   - Welt 4 ist danach leer
##   - Skins, die mit den alten Schwellen frei waren, bleiben frei
##   - die Umstellung läuft genau einmal: Ein Stand der Version 4 bleibt, wie
##     er ist, auch wenn er Level `w04_...` (Regen) enthält
##   - Version 2 läuft weiter über ihre eigene Umstellung
##   godot --headless --path game --script res://../tools/dev/migrate_test.gd

const SAVE := "res://../build/migrate-test.save"
const FULL := {"done": true, "thrifty": true, "drop": true, "room": 0, "run_thrifty": true, "run_drop": false}

var failures := 0
var gs: Node

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		failures += 1
		print("  FAIL ", msg)

func _init() -> void:
	_run()

func write(data: Dictionary) -> void:
	var f := FileAccess.open(gs.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f = null

func on_disk() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

## Ein Spielstand der Version 3: Welt 1 bis 3 ganz, im Tuschebild (damals
## Welt 4) von allem etwas.
func old_save() -> Dictionary:
	var levels := {}
	for w in [1, 2, 3]:
		for n in range(1, 14):
			levels["w%02d_%02d" % [w, n]] = FULL.duplicate()
	levels["w04_01"] = FULL.duplicate()
	levels["w04_02"] = {"done": true, "thrifty": false, "drop": true, "room": 0, "run_thrifty": true, "run_drop": false}
	levels["w04_03"] = {"done": true, "thrifty": true, "drop": false, "room": 0, "run_thrifty": true, "run_drop": false}
	levels["w04_04"] = {"done": false, "room": 2, "run_thrifty": false, "run_drop": true}
	levels["w04_12"] = FULL.duplicate()
	levels["w04_13"] = {"done": true, "thrifty": false, "drop": false, "room": 1, "run_thrifty": true, "run_drop": true}
	return {"version": 3, "levels": levels,
		"secrets": {"1": true, "3": true, "4": true},
		"settings": {"haptics": false, "volume": 0.5, "music_volume": 0.3, "skin": "stempel", "reduce_motion": true},
		"notes": {"laufen": true, "nass": true, "lampe": true, "presse": true, "pinsel": true, "koi": true,
			"seq:intro": true, "seq:welt1": true, "seq:welt2": true, "seq:welt3": true, "seq:finale": true},
		"map": {"world": 4, "level": "w04_04"}}

func _run() -> void:
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = SAVE
	var cls: GDScript = gs.get_script()
	var catalog: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var story: GDScript = load("res://scripts/universally/story.gd")
	var skins: GDScript = load("res://scripts/universally/skins.gd")

	print("== Version 3 -> 4: reine Umstellung (migrate_v3) ==")
	check(gs.SAVE_VERSION == 7, "Spielstand-Version ist 7 (festes Bild aus Stücken, Lauf R1)")
	var v3 := old_save()
	var copy := v3.duplicate(true)
	var v4: Dictionary = cls.migrate_v3(v3)
	check(v3 == copy, "Das Original bleibt unberührt")
	check(int(v4["version"]) == 4, "Ergebnis trägt Version 4")
	var lv: Dictionary = v4["levels"]
	var none_left := true
	for key: String in lv:
		none_left = none_left and not key.begins_with("w04_")
	check(none_left and lv.size() == (v3["levels"] as Dictionary).size(),
		"Kein Level bleibt unter w04, keines geht verloren (%d)" % lv.size())
	var same := true
	for key: String in v3["levels"]:
		var to := key.replace("w04_", "w05_")
		same = same and lv.has(to) and lv[to] == v3["levels"][key]
	check(same, "Jeder Eintrag von w04_NN steht unverändert unter w05_NN, Welt 1 bis 3 unter ihrem alten Schlüssel")
	check(v4["secrets"] == {"1": true, "3": true, "5": true}, "Geheimer Ausgang von Welt 4 gehört jetzt Welt 5: %s" % str(v4["secrets"]))
	check(v4["map"] == {"world": 5, "level": "w05_04"}, "Kartenposition: Welt 5, w05_04 (%s)" % str(v4["map"]))
	check(v4["notes"] == v3["notes"] and v4["settings"] == v3["settings"], "Notizen, Bildfolgen und Einstellungen unverändert")
	var twice: Dictionary = cls.migrate_v3(v4)
	check(twice == v4, "Zweimal umstellen ändert nichts (Version 4 kommt unverändert zurück)")
	var only_map: Dictionary = cls.migrate_v3({"version": 3, "map": {"world": 4}})
	check(only_map["map"] == {"world": 5} and only_map["owned_skins"] == {}, "Stand fast ohne Felder: kein Absturz, Karte wandert")
	var other_pos: Dictionary = cls.migrate_v3({"version": 3, "map": {"world": 2, "level": "w02_07"}, "secrets": {"2": true}})
	check(other_pos["map"] == {"world": 2, "level": "w02_07"} and other_pos["secrets"] == {"2": true},
		"Kartenposition und Fund in Welt 2 bleiben")

	print("== Version 3 laden ==")
	write(v3)
	gs._load()
	var old_total := 39 * 3 + 3 + 2 + 2 + 0 + 3 + 1
	check(gs.total_stars() == old_total, "Gesamtsterne wie vorher: %d (%d)" % [old_total, gs.total_stars()])
	check(gs.star_flags("w05_01") == [true, true, true] and gs.star_flags("w05_02") == [true, false, true]
		and gs.star_flags("w05_03") == [true, true, false] and gs.star_flags("w05_12") == [true, true, true]
		and gs.star_flags("w05_13") == [true, false, false],
		"Sterne des Tuschebilds liegen einzeln in Welt 5 (geschafft, sparsam, Tropfen)")
	check(gs.is_solved("w05_12") and catalog.world_done(5), "Das Abschlusslevel des Tuschebilds bleibt geschafft (jetzt w05_12)")
	var run: Dictionary = gs.get_run("w05_04")
	check(not gs.is_solved("w05_04") and run["room"] == 2 and run["thrifty"] == false and run["drop"] == true,
		"Laufender Durchgang in w05_04: Raum 2, Zwischenstand der Sterne erhalten")
	var run13: Dictionary = gs.get_run("w05_13")
	check(run13["room"] == 1 and run13["drop"] == true, "Laufender Durchgang im Bonuslevel w05_13 erhalten")
	var empty4 := true
	for key: String in gs.progress:
		empty4 = empty4 and not key.begins_with("w04_")
	check(empty4 and gs.get_stars("w04_01") == 0 and not gs.is_solved("w04_12") and gs.get_run("w04_04")["room"] == 0,
		"Welt 4 (Regen) ist neu und leer")
	check(gs.has_secret(1) and gs.has_secret(3) and gs.has_secret(5) and not gs.has_secret(4) and not gs.has_secret(2),
		"Geheime Ausgänge: 1, 3 und 5 (vorher 4); Welt 4 hat keinen")
	# Lauf T2: Mit dem Abschlusslevel von Welt 4 gilt die Kette 3 -> 4 -> 5.
	# Lauf T3, A1.1: Sie gilt nur für Welten ohne geschafftes Level. Ein alter
	# Spielstand mit Fortschritt im Tuschebild kommt weiter hinein.
	var chain: bool = catalog.blocking_world(5) == 4
	check(catalog.is_unlocked("w05_13") and gs.has_secret(5),
		"Das Bonuslevel des Tuschebilds: Zugang verdient und offen (w05_13)")
	check(gs.map_pos == {"world": 5, "level": "w05_04"}, "Inky steht auf der Karte in Welt 5 auf w05_04: %s" % str(gs.map_pos))
	# Lauf T6, B6: Fetzen nur noch in Level 1, 3, 5, 7, 9, 12; gefunden heißt
	# weiter: Tropfen-Stern des Levels. 18 aus Welt 1 bis 3, dazu w05_01 und w05_12.
	check(story.scrap_found("w05_01") and not story.scrap_found("w05_03")
		and story.scrap_found("w05_12") and story.has_scrap("w05_03") and not story.has_scrap("w05_02"),
		"Gefundene Fetzen des Tuschebilds bleiben gefunden")
	check(story.found_count() == 18 + 2, "Fetzen-Zähler: %d (%d)" % [18 + 2, story.found_count()])
	check(story.seen("finale") and story.seen("welt3") and story.seen("intro") and not story.seen("welt4"),
		"Gesehene Bildfolgen bleiben (finale, welt3, intro)")
	check(gs.note_seen("nass") and gs.note_seen("pinsel") and gs.note_seen("koi") and gs.note_seen("laufen"),
		"Gesehene Erklärkarten bleiben")
	check(gs.setting("haptics") == false and is_equal_approx(float(gs.setting("volume")), 0.5)
		and is_equal_approx(float(gs.setting("music_volume")), 0.3) and gs.setting("reduce_motion") == true,
		"Einstellungen bleiben")
	check(catalog.world_started(5) and catalog.world_unlocked(5) and catalog.is_unlocked("w05_02")
		and catalog.is_unlocked("w05_04") and not catalog.is_unlocked("w05_05"),
		"Alter Stand mit Fortschritt im Tuschebild: Welt 5 bleibt offen, die Level öffnen wie vorher (w05_04 offen, w05_05 noch zu)")
	check(chain == (catalog.boss_of(4) != "") and not catalog.world_started(4)
		and (catalog.ids_for_world(4).is_empty() or (catalog.world_unlocked(4) and catalog.is_unlocked(catalog.path_ids(4)[0]))),
		"Welt 4 ist leer und offen wie bisher nach Welt 3; ihr erstes Level ist frei")
	# Derselbe alte Stand, aber Welt 3 nicht abgeschlossen: Welt 5 bleibt offen
	# (dort ist etwas geschafft), Welt 4 wartet wie bisher auf Welt 3.
	var kept: Dictionary = gs.progress.duplicate(true)
	gs.progress.erase("w03_12")
	check(catalog.world_unlocked(5) and catalog.is_unlocked("w05_04")
		and (catalog.ids_for_world(4).is_empty() or (not catalog.world_unlocked(4) and catalog.blocking_world(4) == 3)),
		"Ohne das Abschlusslevel von Welt 3: Welt 5 bleibt offen, Welt 4 wartet auf Welt 3")
	# Frischer Stand (Welt 1 bis 3 geschafft, im Tuschebild nichts): Kette wie bisher.
	gs.progress = {}
	for w in [1, 2, 3]:
		for n in range(1, 14):
			gs.progress["w%02d_%02d" % [w, n]] = {"done": true}
	if chain:
		check(not catalog.world_started(5) and not catalog.world_unlocked(5) and not catalog.is_unlocked("w05_01")
			and catalog.world_unlocked(4) and catalog.blocking_world(5) == 4,
			"Frischer Stand: Kette 3 -> 4 -> 5, Welt 5 wartet auf das Abschlusslevel von Welt 4")
		gs.progress["w04_12"] = {"done": true}
		check(catalog.world_unlocked(5) and catalog.is_unlocked("w05_01") and not catalog.is_unlocked("w05_02"),
			"Frischer Stand: Nach dem Abschlusslevel von Welt 4 öffnet Welt 5 mit ihrem ersten Level")
	else:
		check(catalog.world_unlocked(5) and catalog.is_unlocked("w05_01"),
			"Frischer Stand ohne Abschlusslevel in Welt 4: Welt 5 öffnet nach Welt 3")
	gs.progress = kept
	check(not catalog.ids_for_world(4).is_empty() or not catalog.world_unlocked(4),
		"Welt 4 ohne Level ist „nicht gebaut“; mit Leveln wäre sie offen (Welt 3 ist geschafft)")
	# Skins: 128 Sterne. Stempel (alt 130) war nicht frei, Tipp-Ex (alt 105,
	# neu 130) schon.
	check(old_total == 128, "Der Teststand hat 128 Sterne")
	check(gs.setting("skin") == "schwarz", "Stempel war mit 128 Sternen schon vorher nicht frei: zurück auf Tusche")
	check(skins.is_unlocked("tippex") and gs.owns_skin("tippex") and skins.stars_missing("tippex") == 0
		and int(skins.get_skin("tippex")["stars"]) > old_total,
		"Tipp-Ex war frei (alt 105) und bleibt es, obwohl die neue Schwelle (130) über 128 liegt")
	check(skins.is_unlocked("petrol") and gs.owns_skin("petrol") and skins.is_unlocked("pixel")
		and skins.is_unlocked("nachtblau"), "Petrol (alt 100, neu 125) und alle Skins darunter bleiben frei")
	check(not skins.is_unlocked("stempel") and not skins.is_unlocked("leuchtstift")
		and skins.stars_missing("stempel") == int(skins.get_skin("stempel")["stars"]) - old_total,
		"Stempel und Leuchtstift waren nicht frei und sind es nicht")
	check(skins.select("tippex") and gs.setting("skin") == "tippex", "Ein mitgebrachter Skin lässt sich wählen")
	var disk := on_disk()
	check(int(disk.get("version", 0)) == 7 and (disk["levels"] as Dictionary).has("w05_12")
		and not (disk["levels"] as Dictionary).has("w04_12") and (disk["owned_skins"] as Dictionary).has("tippex"),
		"Die Datei ist als Version 7 gespeichert (w05, mitgebrachte Skins)")

	print("== Zweites Laden: nichts wandert noch einmal ==")
	var before := {"p": gs.progress.duplicate(true), "s": gs.secrets.duplicate(), "m": gs.map_pos.duplicate(),
		"n": gs.notes.duplicate(), "o": gs.owned_skins.duplicate(), "set": gs.settings.duplicate()}
	gs._load()
	check(gs.progress == before["p"] and gs.secrets == before["s"] and gs.map_pos == before["m"]
		and gs.notes == before["n"] and gs.owned_skins == before["o"] and gs.settings == before["set"],
		"Zweites Laden ändert nichts")
	check(gs.setting("skin") == "tippex" and skins.current()["id"] == "tippex",
		"Der gewählte mitgebrachte Skin übersteht das Laden")

	print("== Stand, der schon Version 4 ist ==")
	# Fortschritt in der NEUEN Welt 4 (Regen) und in Welt 5: Beides bleibt, wo es ist.
	var new_save := {"version": 4,
		"levels": {"w01_01": FULL.duplicate(), "w04_01": FULL.duplicate(),
			"w04_05": {"done": false, "room": 1, "run_thrifty": true, "run_drop": false},
			"w05_01": {"done": true, "thrifty": false, "drop": true, "room": 0}},
		"secrets": {"4": true}, "map": {"world": 4, "level": "w04_05"},
		"notes": {"seq:intro": true}, "settings": {"skin": "schwarz"}, "owned_skins": {"kuli": true}}
	write(new_save)
	var raw := FileAccess.get_file_as_string(gs.save_path)
	gs._load()
	check(gs.star_flags("w04_01") == [true, true, true] and gs.get_run("w04_05")["room"] == 1
		and gs.star_flags("w05_01") == [true, false, true] and gs.progress.size() == 4,
		"Version 4: Level von Welt 4 (Regen) und Welt 5 bleiben, wo sie sind")
	check(gs.has_secret(4) and not gs.has_secret(5) and gs.map_pos == {"world": 4, "level": "w04_05"},
		"Version 4: Fund und Kartenposition in Welt 4 bleiben in Welt 4")
	check(gs.owns_skin("kuli") and skins.is_unlocked("kuli") and not skins.is_unlocked("aquarell"),
		"Version 4: mitgebrachte Skins werden gelesen, andere folgen den neuen Schwellen")
	var after: Dictionary = on_disk()
	var orig := JSON.parse_string(raw) as Dictionary
	check(int(after["version"]) == 7 and not after.has("picture")
		and after["pieces"] == {"w05_01_01": true, "w05_01_02": true, "w05_01_03": true} and after["levels"] == orig["levels"]
		and after["secrets"] == orig["secrets"] and after["map"] == orig["map"] and after["owned_skins"] == orig["owned_skins"],
		"Version 4 wird beim Laden auf Version 7 gehoben (Stücke aus dem geschafften Level), Fortschritt, Fund, Karte und Skins bleiben")
	gs._load()
	check(gs.has_secret(4) and gs.get_stars("w04_01") == 3, "Version 4: auch beim zweiten Laden unverändert")

	print("== Version 2 (drei Welten) ==")
	var v2 := {"version": 2, "levels": {"w01_01": FULL.duplicate(), "w02_01": FULL.duplicate(), "w03_01": FULL.duplicate()},
		"secrets": {"1": true, "3": true}, "map": {"world": 3, "level": "w03_01"}}
	write(v2)
	gs._load()
	check(gs.total_stars() == 6 and not gs.progress.has("w03_01") and gs.has_secret(1) and not gs.has_secret(3)
		and gs.map_pos.is_empty() and int(on_disk()["version"]) == 7,
		"Version 2: die alte Welt 3 verfällt wie bisher, gespeichert wird Version 7")
	var none5 := true
	for key: String in gs.progress:
		none5 = none5 and not key.begins_with("w05_") and not key.begins_with("w04_")
	check(none5 and not gs.has_secret(5), "Version 2: nichts landet in Welt 4 oder 5")

	print("== Version 4 -> 5: leeres Bild (Lauf T5) ==")
	var v4save := {"version": 4, "levels": {"w05_01": FULL.duplicate()}, "secrets": {"5": true},
		"map": {"world": 5, "level": "w05_01"}, "notes": {}, "settings": {}}
	var v4copy := v4save.duplicate(true)
	var v5: Dictionary = cls.migrate_v4(v4save)
	check(v4save == v4copy, "Das Original bleibt unberührt")
	check(int(v5["version"]) == 5 and v5["picture"] == {}, "Ergebnis: Version 5 mit leerem Bild")
	check(v5["levels"] == v4save["levels"] and v5["secrets"] == v4save["secrets"] and v5["map"] == v4save["map"],
		"Fortschritt, Fund und Karte unverändert")
	check(cls.migrate_v4(v5) == v5, "Zweimal umstellen ändert nichts")
	write(v4save)
	gs._load()
	check(gs.piece_ids() == PackedStringArray(["w05_01_01", "w05_01_02", "w05_01_03"]),
		"Version 4 laden: das geschaffte Level w05_01 gibt seine drei Stücke, kein Absturz")
	check(gs.progress.has("w05_01") and int(on_disk()["version"]) == 7, "Version 4 laden: Fortschritt bleibt, Datei wird Version 7")

	print("== Version 5 -> 6: Bild aus Weg, Echos, Strichen (Lauf T6) ==")
	var d5: Dictionary = {"version": 5, "levels": {"w05_01": FULL.duplicate()}, "secrets": {"5": true},
		"map": {"world": 5, "level": "w05_01"}, "notes": {}, "settings": {},
		"picture": {
			"w05_01_01": {"strokes": [{"start": [4, 2], "dir": [1, 0], "len": 3, "kind": "waagerecht"},
				{"start": [5, 6], "dir": [0, -1], "len": 2, "kind": "leiter"}], "drop": false},
			"w05_01_03": {"strokes": [], "drop": true}}}
	var d5copy := d5.duplicate(true)
	var d6: Dictionary = cls.migrate_v5(d5)
	check(d5 == d5copy, "Das Original bleibt unberührt")
	check(int(d6["version"]) == 6, "Ergebnis: Version 6")
	var p1: Dictionary = d6["picture"]["w05_01_01"]
	check((p1["striche"] as Array).size() == 2 and p1["weg"] == [] and p1["echos"] == [] and p1["tropfen"] == null,
		"Striche übernommen, Weg und Echos leer")
	var s1: Dictionary = p1["striche"][0]
	check(s1["punkt"] == [3, 2] and s1["zellen"] == [[4, 2], [5, 2], [6, 2]] and s1["bleibt"] == true,
		"Strich: Pinselpunkt vor dem Start, alle Zellen, bleibt")
	var s2: Dictionary = p1["striche"][1]
	check(s2["punkt"] == [5, 7] and s2["zellen"] == [[5, 6], [5, 5]], "Leiter nach oben richtig umgerechnet")
	var t3: Variant = d6["picture"]["w05_01_03"]["tropfen"]
	var dc: Vector2i = load("res://scripts/puzzle/puzzle_level_data.gd").load_from_file("res://levels/rooms/w05_01_03.txt").drop_cell
	check(typeof(t3) == TYPE_ARRAY and dc.x >= 0 and t3 == [dc.x, dc.y], "eingesammelter Tropfen wird seine Zelle im Raum")
	check(d6["levels"] == d5["levels"] and d6["map"] == d5["map"], "Fortschritt und Karte unverändert")
	check(cls.migrate_v5(d6) == d6, "Zweimal umstellen ändert nichts")
	write(d5)
	gs._load()
	check(gs.piece_ids().size() == 3 and bool(gs.pieces["w05_01_01"]),
		"Version 5 laden: über 6 bis auf 7, das geschaffte Level gibt seine Stücke, alle schon eingemalt")
	check(gs.progress.has("w05_01") and int(on_disk()["version"]) == 7, "Version 5 laden: Fortschritt bleibt, Datei wird Version 7")

	print("== Version 6 -> 7: festes Bild aus Stücken (Lauf R1, Teil C) ==")
	var d6s: Dictionary = {"version": 6,
		"levels": {"w01_01": FULL.duplicate(),
			"w05_01": FULL.duplicate(),
			"w05_02": {"done": false, "room": 2, "run_thrifty": true, "run_drop": false},
			"w05_03": {"done": false, "room": 0, "run_thrifty": true, "run_drop": false},
			"w05_04": {"done": true, "thrifty": false, "drop": true, "room": 1, "run_thrifty": true, "run_drop": false}},
		"secrets": {"5": true}, "map": {"world": 5, "level": "w05_02"}, "notes": {"seq:intro": true},
		"scenes": {"w1_anfang": true}, "owned_skins": {"kuli": true},
		"settings": {"haptics": false, "volume": 0.5, "music_volume": 0.3, "skin": "schwarz", "reduce_motion": true},
		"picture": {"w05_03_01": {"weg": [[1, 1]], "echos": [], "striche": [], "tropfen": null},
			"w05_07_02": {"weg": [], "echos": [], "striche": [], "tropfen": [2, 3]}}}
	var d6copy := d6s.duplicate(true)
	var d7: Dictionary = cls.migrate_v6(d6s)
	check(d6s == d6copy, "Das Original bleibt unberührt")
	check(int(d7["version"]) == 7 and not d7.has("picture"), "Ergebnis: Version 7, altes Bild weg")
	var want_pieces := {"w05_01_01": true, "w05_01_02": true, "w05_01_03": true,   # Level ganz geschafft
		"w05_02_01": true, "w05_02_02": true,                                         # verlassenes Level: Räume vor dem Checkpoint
		"w05_03_01": true,                                                            # nur im alten Bild
		"w05_04_01": true, "w05_04_02": true, "w05_04_03": true, "w05_04_04": true,   # done gewinnt gegen room
		"w05_07_02": true}
	var got_pieces: Dictionary = d7["pieces"]
	var ok_pieces := true
	for k: String in got_pieces:
		ok_pieces = ok_pieces and (want_pieces.has(k) or k.begins_with("w05_04_"))
	check(ok_pieces and got_pieces.has("w05_01_03") and got_pieces.has("w05_02_02") and not got_pieces.has("w05_02_03")
		and got_pieces.has("w05_03_01") and not got_pieces.has("w05_03_02") and got_pieces.has("w05_07_02")
		and got_pieces.has("w05_04_03") and not got_pieces.has("w01_01_01"),
		"Stücke: geschaffte Räume (Level fertig, verlassenes Level bis zum Checkpoint, altes Bild), nichts von anderen Welten")
	for k in ["levels", "secrets", "map", "notes", "scenes", "owned_skins", "settings"]:
		check(d7[k] == d6s[k], "unverändert: %s" % k)
	check(cls.migrate_v6(d7) == d7, "Zweimal umstellen ändert nichts")
	write(d6s)
	var raw6 := FileAccess.get_file_as_string(gs.save_path)
	gs._load()
	var disk7 := on_disk()
	check(int(disk7["version"]) == 7 and disk7["pieces"] == d7["pieces"], "Version 6 laden: Datei wird Version 7 mit denselben Stücken")
	var all_painted := true
	for k: String in gs.pieces:
		all_painted = all_painted and bool(gs.pieces[k])
	check(all_painted and gs.unpainted_pieces().is_empty(), "alle umgestellten Stücke gelten als eingemalt (kein Einmalen beim ersten Start)")
	check(gs.star_flags("w05_04") == [true, false, true] and gs.get_run("w05_02")["room"] == 2 and gs.has_secret(5)
		and gs.scene_seen("w1_anfang") and gs.owns_skin("kuli") and gs.setting("reduce_motion") == true
		and gs.map_pos == {"world": 5, "level": "w05_02"}, "Sterne, Durchgang, Fund, Szenen, Skins, Einstellungen, Karte bleiben")
	check(FileAccess.file_exists(gs.save_path + ".v6.bak") and FileAccess.get_file_as_string(gs.save_path + ".v6.bak") == raw6,
		"Die alte Datei bleibt einmal als Sicherung liegen")
	# Der Merker „eingemalt“ überlebt den Neustart
	check(gs.mark_piece("w05_05_01") and not gs.mark_piece("w05_05_01"), "neues Stück: einmal")
	check(gs.unpainted_pieces() == PackedStringArray(["w05_05_01"]), "neues Stück ist noch nicht eingemalt")
	gs._load()
	check(gs.unpainted_pieces() == PackedStringArray(["w05_05_01"]), "Neustart: das Stück ist da und noch nicht eingemalt (nichts verloren)")
	gs.mark_painted(PackedStringArray(["w05_05_01"]))
	gs._load()
	check(gs.has_piece("w05_05_01") and gs.unpainted_pieces().is_empty(), "Neustart nach dem Einmalen: nicht nochmal")
	check(not gs.mark_piece("w05_05_01") and gs.unpainted_pieces().is_empty(), "Nochmal geschafft: ändert nichts")
	write({"version": 7, "levels": {}, "pieces": "kaputt"})
	gs._load()
	check(gs.pieces.is_empty(), "Version 7 mit kaputtem Bild: leer starten, kein Absturz")
	write({"version": 6, "levels": {"w05_99": FULL.duplicate()}, "picture": 5})
	gs._load()
	check(gs.pieces.is_empty(), "Version 6 mit kaputten Feldern: kein Absturz")
	# Test-Modus-Spielstand wird genauso umgestellt
	var tsave := "res://../build/migrate-test-testmodus.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	var keep_path: String = gs.save_path
	gs.save_path = tsave
	write(d6s)
	gs._load()
	check(int(on_disk()["version"]) == 7 and (on_disk()["pieces"] as Dictionary).size() == got_pieces.size(),
		"Testspielstand (progress_test.save) wird genauso umgestellt")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave + ".v6.bak"))
	gs.save_path = keep_path

	print("== Kaputt und zu alt ==")
	write({"version": 1, "levels": {"w04_01": FULL.duplicate()}})
	gs._load()
	check(gs.progress.is_empty(), "Version 1 wird verworfen")
	write({"version": 3, "levels": "kaputt", "secrets": 7, "map": [1, 2]})
	gs._load()
	check(gs.progress.is_empty() and gs.secrets.is_empty() and gs.map_pos.is_empty(),
		"Version 3 mit kaputten Feldern: leer starten, kein Absturz")

	gs.wipe()
	gs.set_setting("skin", "schwarz")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("== %d Fehler ==" % failures)
	quit(1 if failures > 0 else 0)
