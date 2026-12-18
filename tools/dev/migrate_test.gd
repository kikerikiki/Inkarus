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

## Neu freigeschaltete, noch nicht gezeigte Skins, ohne „Neun Leben“ (Lauf N6): Es hängt an einem Tropfen-Stern in Welt 1,
## den die Testspielstände meist haben; seine Karte soll bei bestehenden Ständen einmal kommen (eigener Test unten).
func fresh() -> Array[String]:
	var out: Array[String] = []
	for id: String in load("res://scripts/universally/skins.gd").newly_unlocked():
		if id != "katze" and id != "bambus":   # neue Skins (N6, N12): Ihre Karte soll einmal kommen
			out.append(id)
	return out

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
	check(gs.SAVE_VERSION == 9, "Spielstand-Version ist 9 (Lauf S2, B2: kein Stern „sparsam“ im offenen Blatt)")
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
	check(only_map["map"] == {"world": 5}, "Stand fast ohne Felder: kein Absturz, Karte wandert")
	var other_pos: Dictionary = cls.migrate_v3({"version": 3, "map": {"world": 2, "level": "w02_07"}, "secrets": {"2": true}})
	check(other_pos["map"] == {"world": 2, "level": "w02_07"} and other_pos["secrets"] == {"2": true},
		"Kartenposition und Fund in Welt 2 bleiben")

	print("== Version 3 laden ==")
	write(v3)
	gs._load()
	# w05_12 (das offene Blatt) verliert den Stern „sparsam“ (Lauf S2, B2): einer weniger
	var old_total := 39 * 3 + 3 + 2 + 2 + 0 + 3 + 1 - 1
	check(gs.total_stars() == old_total, "Gesamtsterne wie vorher: %d (%d)" % [old_total, gs.total_stars()])
	check(gs.star_flags("w05_01") == [true, true, true] and gs.star_flags("w05_02") == [true, false, true]
		and gs.star_flags("w05_03") == [true, true, false] and gs.star_flags("w05_12") == [true, false, true]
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
	# Skins (Lauf S1): 128 Sterne, Bildfolge welt3 gesehen. Der alte Skin (stempel)
	# wird der Standard-Inky; frei sind die Skins bis Regen (110) und der Frosch.
	check(old_total == 127, "Der Teststand hat 127 Sterne")
	check(gs.setting("skin") == "schwarz", "Der alte Skin (Stempel) wird der Standard-Inky")
	check(skins.is_unlocked("regen") and skins.is_unlocked("frosch") and not skins.is_unlocked("tusche")
		and skins.stars_missing("tusche") == 135 - old_total and skins.stars_missing("frosch") == 0,
		"Frei sind die Skins bis Regen (110 Sterne) und der Frosch (Bildfolge welt3); Tusche fehlen %d Sterne" % (135 - old_total))
	var shown_ids := PackedStringArray(["bleistift", "radiert", "asche", "origami", "brief", "regen", "frosch"])
	var shown_ok := true
	for sid: String in shown_ids:
		shown_ok = shown_ok and gs.skin_shown(sid)
	check(shown_ok and not gs.skin_shown("tusche") and not gs.skin_shown("morgenlicht") and fresh().is_empty(),
		"Alle schon freien Skins gelten als gezeigt: keine Reihe von Meldungen")
	check(skins.select("regen") and gs.setting("skin") == "regen", "Ein freier Skin lässt sich wählen")
	var disk := on_disk()
	check(int(disk.get("version", 0)) == 9 and (disk["levels"] as Dictionary).has("w05_12")
		and not (disk["levels"] as Dictionary).has("w04_12") and not disk.has("owned_skins")
		and (disk["skins_shown"] as Dictionary).size() == 7,
		"Die Datei ist als Version 9 gespeichert (w05, skins_shown, keine owned_skins)")

	print("== Zweites Laden: nichts wandert noch einmal ==")
	var before := {"p": gs.progress.duplicate(true), "s": gs.secrets.duplicate(), "m": gs.map_pos.duplicate(),
		"n": gs.notes.duplicate(), "o": gs.skins_shown.duplicate(), "set": gs.settings.duplicate()}
	gs._load()
	check(gs.progress == before["p"] and gs.secrets == before["s"] and gs.map_pos == before["m"]
		and gs.notes == before["n"] and gs.skins_shown == before["o"] and gs.settings == before["set"],
		"Zweites Laden ändert nichts")
	check(gs.setting("skin") == "regen" and skins.current()["id"] == "regen",
		"Der gewählte Skin übersteht das Laden")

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
	check(gs.setting("skin") == "schwarz" and gs.skins_shown.is_empty() and not skins.is_unlocked("bleistift")
		and fresh() == ["regen"],   # N12: der Tropfen-Stern in Welt 4 schaltet Die Wolke frei (Karte kommt einmal)
		"Version 4: owned_skins verfällt, Standard-Inky, bei 8 Sternen kein Sternen-Skin frei (nur Die Wolke über den Tropfen in Welt 4)")
	var after: Dictionary = on_disk()
	var orig := JSON.parse_string(raw) as Dictionary
	check(int(after["version"]) == 9 and not after.has("picture") and not after.has("owned_skins")
		and after["pieces"] == {"w05_01_01": true, "w05_01_02": true, "w05_01_03": true} and after["levels"] == orig["levels"]
		and after["secrets"] == orig["secrets"] and after["map"] == orig["map"] and after["skins_shown"] == {},
		"Version 4 wird beim Laden auf Version 9 gehoben (Stücke aus dem geschafften Level), Fortschritt, Fund und Karte bleiben")
	gs._load()
	check(gs.has_secret(4) and gs.get_stars("w04_01") == 3, "Version 4: auch beim zweiten Laden unverändert")

	print("== Version 2 (drei Welten) ==")
	var v2 := {"version": 2, "levels": {"w01_01": FULL.duplicate(), "w02_01": FULL.duplicate(), "w03_01": FULL.duplicate()},
		"secrets": {"1": true, "3": true}, "map": {"world": 3, "level": "w03_01"}}
	write(v2)
	gs._load()
	check(gs.total_stars() == 6 and not gs.progress.has("w03_01") and gs.has_secret(1) and not gs.has_secret(3)
		and gs.map_pos.is_empty() and int(on_disk()["version"]) == 9,
		"Version 2: die alte Welt 3 verfällt wie bisher, gespeichert wird Version 9")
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
	check(gs.progress.has("w05_01") and int(on_disk()["version"]) == 9, "Version 4 laden: Fortschritt bleibt, Datei wird Version 9")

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
	check(gs.progress.has("w05_01") and int(on_disk()["version"]) == 9, "Version 5 laden: Fortschritt bleibt, Datei wird Version 9")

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
	check(int(disk7["version"]) == 9 and disk7["pieces"] == d7["pieces"], "Version 6 laden: Datei wird Version 9 mit denselben Stücken")
	var all_painted := true
	for k: String in gs.pieces:
		all_painted = all_painted and bool(gs.pieces[k])
	check(all_painted and gs.unpainted_pieces().is_empty(), "alle umgestellten Stücke gelten als eingemalt (kein Einmalen beim ersten Start)")
	check(gs.star_flags("w05_04") == [true, false, true] and gs.get_run("w05_02")["room"] == 2 and gs.has_secret(5)
		and gs.scene_seen("w1_anfang") and not disk7.has("owned_skins") and gs.setting("reduce_motion") == true
		and gs.map_pos == {"world": 5, "level": "w05_02"}, "Sterne, Durchgang, Fund, Szenen, Einstellungen, Karte bleiben; owned_skins verfällt")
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
	write({"version": 8, "levels": {}, "pieces": "kaputt"})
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
	check(int(on_disk()["version"]) == 9 and (on_disk()["pieces"] as Dictionary).size() == got_pieces.size(),
		"Testspielstand (progress_test.save) wird genauso umgestellt")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave + ".v6.bak"))
	gs.save_path = keep_path

	_skins_v8(cls, skins, catalog)
	_stars_v9(cls, skins, catalog)

	_katze(skins)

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

## Lauf N6: Neun Leben (`katze`) hängt am ersten Tropfen-Stern in Welt 1 und kommt ohne Umstellung (aus dem Fortschritt gelesen):
## Bestehende Stände (Version 3 bis 9) mit so einem Stern zeigen die Karte einmal und legen den Skin nicht an.
func _katze(skins: GDScript) -> void:
	print("== Neun Leben in bestehenden Spielständen ==")
	var lv := {}
	for n in range(1, 6):
		lv["w01_%02d" % n] = {"done": true, "thrifty": false, "drop": n == 2, "room": 0, "run_thrifty": true, "run_drop": false}
	for version: int in [7, 8, 9]:
		write({"version": version, "levels": lv, "notes": {}, "settings": {"skin": "schwarz"}, "skins_shown": {"bleistift": true}})
		gs._load()
		check(skins.is_unlocked("katze") and skins.newly_unlocked().has("katze") and not gs.skin_shown("katze") and skins.current_id() == "schwarz",
			"Version %d mit Tropfen-Stern in Welt 1: frei, Karte steht noch aus, nicht angelegt" % version)
		check(int(on_disk()["version"]) == 9, "... Datei danach Version 9 (die Version bleibt 9, kein Sprung für den Skin)")
	gs.mark_skin_shown("katze")
	gs._load()
	check(gs.skin_shown("katze") and not skins.newly_unlocked().has("katze"), "Karte gezeigt: kommt nicht noch einmal (auch nach dem Neustart)")
	var none := {}
	for n in range(1, 6):
		none["w01_%02d" % n] = {"done": true, "thrifty": true, "drop": false, "room": 0, "run_thrifty": true, "run_drop": false}
	none["w02_01"] = {"done": true, "thrifty": true, "drop": true, "room": 0, "run_thrifty": true, "run_drop": false}
	write({"version": 9, "levels": none, "notes": {}, "settings": {"skin": "katze"}, "skins_shown": {}})
	gs._load()
	check(not skins.is_unlocked("katze") and gs.setting("skin") == "schwarz", "ohne Tropfen-Stern in Welt 1 (nur Welt 2): gesperrt, gewählter Skin fällt auf Inky zurück")

## Lauf S1: Version 7 -> 8, die neuen Skins.
func _skins_v8(cls: GDScript, skins: GDScript, catalog: GDScript) -> void:
	print("== Version 7 -> 8: neue Skins (Lauf S1) ==")
	var levels5 := {}
	for i in 6:    # 18 Sterne: Bleistift (15) frei, Radiert (30) nicht
		levels5["w01_%02d" % (i + 1)] = FULL.duplicate()
	var v7s := {"version": 7, "levels": levels5, "secrets": {}, "notes": {"seq:intro": true},
		"map": {}, "owned_skins": {"kuli": true, "tippex": true}, "pieces": {}, "scenes": {},
		"settings": {"haptics": false, "volume": 0.5, "music_volume": 0.3, "skin": "bleistift", "reduce_motion": true}}
	var v7copy := v7s.duplicate(true)
	var v8: Dictionary = cls.migrate_v7(v7s)
	check(v7s == v7copy, "Das Original bleibt unberührt")
	check(int(v8["version"]) == 8 and not v8.has("owned_skins"), "Ergebnis: Version 8, owned_skins weg")
	check((v8["settings"] as Dictionary)["skin"] == "schwarz", "Das ALTE bleistift (15+ Sterne) wird schwarz")
	check((v8["settings"] as Dictionary)["haptics"] == false and (v8["settings"] as Dictionary)["reduce_motion"] == true,
		"Die übrigen Einstellungen bleiben")
	check(v8["skins_shown"] == {"bleistift": true}, "bei 18 Sternen gilt nur Bleistift als gezeigt (%s)" % str(v8["skins_shown"]))
	check(v8["levels"] == v7s["levels"] and v8["notes"] == v7s["notes"], "Fortschritt und Notizen unverändert")
	check(cls.migrate_v7(v8) == v8, "Zweimal umstellen ändert nichts (Version 8 kommt unverändert zurück)")
	write(v7s)
	var raw7 := FileAccess.get_file_as_string(gs.save_path)
	gs._load()
	check(gs.setting("skin") == "schwarz" and skins.current()["id"] == "schwarz", "laden: der alte Skin ist der Standard-Inky")
	check(skins.is_unlocked("bleistift") and gs.skin_shown("bleistift") and fresh().is_empty(),
		"laden: Bleistift ist frei und schon gezeigt, keine Meldung")
	var d8 := on_disk()
	check(int(d8["version"]) == 9 and not d8.has("owned_skins") and d8["skins_shown"] == {"bleistift": true},
		"laden: die Datei ist Version 9")
	check(FileAccess.file_exists(gs.save_path + ".v7.bak") and FileAccess.get_file_as_string(gs.save_path + ".v7.bak") == raw7,
		"Die alte Datei bleibt einmal als Sicherung liegen (.v7.bak)")
	# Schon Version 8 mit dem NEUEN bleistift: bleibt
	write({"version": 8, "levels": levels5, "notes": {}, "settings": {"skin": "bleistift"}, "skins_shown": {}})
	gs._load()
	check(gs.setting("skin") == "bleistift" and skins.current()["id"] == "bleistift",
		"Version 8 mit dem neuen bleistift: bleibt gewählt")
	check(fresh() == ["bleistift"] and not gs.skin_shown("bleistift"),
		"Version 8: ein frischer, nicht gezeigter Skin steht in newly_unlocked")
	gs.mark_skin_shown("bleistift")
	gs._load()
	check(gs.skin_shown("bleistift") and fresh().is_empty(), "gezeigt gilt auch nach dem Neustart")
	# Version 8, aber Sterne reichen nicht: zurück auf schwarz
	write({"version": 8, "levels": {"w01_01": FULL.duplicate()}, "settings": {"skin": "bleistift"}})
	gs._load()
	check(gs.setting("skin") == "schwarz", "Version 8 ohne genug Sterne: der Skin fällt auf den Standard-Inky zurück")
	write({"version": 8, "levels": {}, "settings": {"skin": "gibtsnicht"}})
	gs._load()
	check(gs.setting("skin") == "schwarz", "unbekannter Skin: Standard-Inky")
	# Frosch: keine Sterne, sondern die Bildfolge welt3 (oder das Abschlusslevel von Welt 3)
	write({"version": 8, "levels": {}, "notes": {}, "settings": {"skin": "frosch"}})
	gs._load()
	check(not skins.is_unlocked("frosch") and gs.setting("skin") == "schwarz" and skins.stars_missing("frosch") == 0
		and skins.missing_text("frosch") == "Ende von Welt 3" and skins.condition_text("frosch") == "Ende von Welt 3",
		"Frosch ohne Bildfolge: gesperrt, kein Sternfehlbetrag, Anzeige „Ende von Welt 3“")
	write({"version": 8, "levels": {}, "notes": {"seq:welt3": true}, "settings": {"skin": "frosch"}})
	gs._load()
	check(skins.is_unlocked("frosch") and gs.setting("skin") == "frosch" and fresh() == ["frosch"],
		"Frosch mit gesehener Bildfolge welt3: frei, gewählt, noch zu zeigen")
	var boss3: String = catalog.boss_of(3)
	write({"version": 8, "levels": {boss3: {"done": true}}, "notes": {}, "settings": {"skin": "schwarz"}})
	gs._load()
	check(skins.is_unlocked("frosch"), "Frosch auch, wenn das Abschlusslevel von Welt 3 geschafft ist (Stand aus der Zeit vor der Bildfolge)")
	check(skins.missing_text("frosch") == "", "Frosch frei: nichts fehlt")
	check(skins.missing_text("tusche") == "Noch %d Sterne" % (135 - gs.total_stars()), "Anzeige „was fehlt“ für Sterne: %s" % skins.missing_text("tusche"))
	check(skins.stars_needed("erste_skizze") == 194, "Erste Skizze verlangt 194 Sterne, alle (das offene Blatt hat keinen Stern „sparsam“)")
	# Version 7 mit Frosch-Voraussetzung: gilt als gezeigt, keine Meldung
	write({"version": 7, "levels": {}, "notes": {"seq:welt3": true}, "owned_skins": {}, "settings": {"skin": "frosch"}})
	gs._load()
	check(gs.skin_shown("frosch") and gs.setting("skin") == "schwarz" and fresh().is_empty(),
		"Version 7 mit gesehener Bildfolge welt3: Frosch gilt als gezeigt, Standard-Inky")
	# Jede ältere Version endet bei 8 mit dem Standard-Inky
	for v in [3, 4, 5, 6]:
		write({"version": v, "levels": levels5, "notes": {}, "settings": {"skin": "bleistift"}, "owned_skins": {"kuli": true}})
		gs._load()
		check(gs.setting("skin") == "schwarz" and int(on_disk()["version"]) == 9 and not on_disk().has("owned_skins"),
			"Version %d: Standard-Inky, Datei Version 9" % v)
	write({"version": 2, "levels": levels5, "notes": {}, "settings": {"skin": "bleistift"}})
	gs._load()
	check(gs.setting("skin") == "schwarz" and int(on_disk()["version"]) == 9, "Version 2: Standard-Inky, Datei Version 9")
	# Testmodus-Datei (progress_test.save), Version 7
	var tsave := "res://../build/migrate-test-skins-testmodus.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	var keep_path: String = gs.save_path
	gs.save_path = tsave
	write(v7s)
	gs._load()
	var td := on_disk()
	check(int(td["version"]) == 9 and td["settings"]["skin"] == "schwarz" and td["skins_shown"] == {"bleistift": true}
		and not td.has("owned_skins"), "Testspielstand (progress_test.save) Version 7 wird zu Version 9")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave + ".v7.bak"))
	gs.save_path = keep_path
	# wipe löscht auch die gezeigten Freischaltungen
	write({"version": 8, "levels": levels5, "skins_shown": {"bleistift": true}, "settings": {}})
	gs._load()
	gs.wipe()
	check(gs.skins_shown.is_empty(), "wipe: gezeigte Freischaltungen weg")

## Lauf S2, B2: Version 8 -> 9, das offene Blatt (w05_12) hat keinen Stern „sparsam“.
func _stars_v9(cls: GDScript, skins: GDScript, catalog: GDScript) -> void:
	print("== Version 8 -> 9: kein Stern „sparsam“ im offenen Blatt (Lauf S2, B2) ==")
	check(not catalog.has_thrifty("w05_12") and catalog.max_stars("w05_12") == 2, "w05_12 hat keinen Stern sparsam, zwei Sterne")
	var others := true
	for id: String in catalog.all_ids():
		if id != "w05_12":
			others = others and catalog.has_thrifty(id) and catalog.max_stars(id) == 3
	check(others, "jedes andere Level hat drei Sterne")
	check(catalog.max_stars_total() == 194 and catalog.max_stars_world(5) == 38 and catalog.max_stars_world(1) == 39,
		"Höchstzahlen: gesamt %d, Welt 5 %d, Welt 1 %d" % [catalog.max_stars_total(), catalog.max_stars_world(5), catalog.max_stars_world(1)])
	check(load("res://scripts/ui/world_info.gd").stars_of(5).y == 38, "Welt 5: Sterne-Zähler hat 38 als Höchstzahl")
	check(gs.skin_def("erste_skizze")["stars"] == 194 and skins.stars_needed("erste_skizze") == catalog.max_stars_total(),
		"Erste Skizze: Schwelle ist die volle Summe (194)")
	# 1. Stand mit Stern
	var with_star := {"version": 8, "levels": {"w01_01": FULL.duplicate(), "w05_12": FULL.duplicate(),
		"w05_11": {"done": true, "thrifty": true, "drop": false}}, "settings": {"skin": "schwarz"}}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.save_path + ".v8.bak"))
	write(with_star)
	var raw := FileAccess.get_file_as_string(gs.save_path)
	gs._load()
	check(gs.star_flags("w05_12") == [true, false, true] and gs.star_flags("w05_11") == [true, true, false]
		and gs.total_stars() == 3 + 2 + 2, "Stand mit Stern: w05_12 verliert ihn, andere bleiben (%d Sterne)" % gs.total_stars())
	var d := on_disk()
	check(int(d["version"]) == 9 and not bool(d["levels"]["w05_12"]["thrifty"]) and bool(d["levels"]["w05_11"]["thrifty"]),
		"Datei: Version 9, thrifty in w05_12 gelöscht")
	check(FileAccess.get_file_as_string(gs.save_path + ".v8.bak") == raw, "Sicherung .v8.bak mit dem alten Stand")
	write(d)
	gs._load()
	check(on_disk() == d and gs.total_stars() == 7, "Zweimal laden ändert nichts")
	# 2. Stand ohne Stern
	write({"version": 8, "levels": {"w05_12": {"done": true, "thrifty": false, "drop": true}}, "settings": {"skin": "schwarz"}})
	gs._load()
	check(gs.star_flags("w05_12") == [true, false, true] and gs.total_stars() == 2 and gs.skins_kept.is_empty(),
		"Stand ohne Stern: unverändert, nichts behalten")
	# 3. genau auf einer Schwelle: 165 alt -> 164 neu, Morgenlicht bleibt
	var lv165 := {"w05_12": FULL.duplicate()}
	for i in 54:
		lv165["x%02d" % i] = FULL.duplicate()
	write({"version": 8, "levels": lv165, "settings": {"skin": "morgenlicht"}, "skins_shown": {}})
	gs._load()
	check(gs.total_stars() == 164 and skins.is_unlocked("morgenlicht") and gs.setting("skin") == "morgenlicht"
		and gs.skins_kept == {"morgenlicht": true}, "Genau 165 -> 164: Morgenlicht bleibt frei und getragen (kept %s)" % str(gs.skins_kept))
	check((on_disk()["skins_kept"] as Dictionary) == {"morgenlicht": true}, "behalten steht im Stand")
	gs._load()
	check(skins.is_unlocked("morgenlicht") and gs.setting("skin") == "morgenlicht", "auch nach dem Neustart")
	gs.wipe()
	check(gs.skins_kept.is_empty(), "Spiel von vorn leert die behaltenen Skins")
	# 4. voller Stand 195 -> 194, Erste Skizze frei
	var full := {}
	for id: String in catalog.all_ids():
		full[id] = FULL.duplicate()
	# 4a. ein Tropfen fehlt: 194 alte Sterne, die Erste Skizze (damals 195) war nie frei
	for from_version: int in [7, 8]:
		var short := full.duplicate(true)
		short["w01_01"]["drop"] = false
		write({"version": from_version, "levels": short, "notes": {}, "settings": {"skin": "schwarz"}, "skins_shown": {}})
		gs._load()
		check(gs.total_stars() == 193 and not skins.is_unlocked("erste_skizze") and gs.skins_kept.is_empty()
			and not gs.skin_shown("erste_skizze"),
			"Version %d mit 194 alten Sternen: Erste Skizze bleibt gesperrt (%d Sterne)" % [from_version, gs.total_stars()])
	# 4b. alles geschafft
	write({"version": 8, "levels": full, "settings": {"skin": "erste_skizze"}})
	gs._load()
	check(gs.total_stars() == 194 and skins.is_unlocked("erste_skizze") and gs.setting("skin") == "erste_skizze"
		and gs.skins_kept.is_empty(), "Voller Stand 195 -> 194: Erste Skizze frei (%d Sterne)" % gs.total_stars())
	# 5. alte Versionen
	for v in [3, 4, 5, 6, 7]:
		var key := "w04_12" if v == 3 else "w05_12"
		write({"version": v, "levels": {key: FULL.duplicate()}, "settings": {"skin": "schwarz"}})
		gs._load()
		check(int(on_disk()["version"]) == 9 and gs.star_flags("w05_12") == [true, false, true] and gs.total_stars() == 2,
			"Version %d: Datei Version 9, w05_12 ohne Stern sparsam" % v)
	write({"version": 2, "levels": {"w01_01": FULL.duplicate(), "w05_12": FULL.duplicate()}, "settings": {"skin": "schwarz"}})
	gs._load()
	check(int(on_disk()["version"]) == 9 and gs.total_stars() == 3, "Version 2: Datei Version 9 (alte Welten verfallen wie bisher)")
	check(cls.migrate_v8(cls.migrate_v8(with_star)) == cls.migrate_v8(with_star) and int(cls.migrate_v8({"version": 9, "levels": {}})["version"]) == 9,
		"migrate_v8 zweimal: unverändert; Version 9 kommt unverändert zurück")
	# 6. Testspielstand
	var tsave := "res://../build/migrate-test-stars-testmodus.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	var keep_path: String = gs.save_path
	gs.save_path = tsave
	write(with_star)
	gs._load()
	check(int(on_disk()["version"]) == 9 and gs.star_flags("w05_12")[1] == false and FileAccess.file_exists(tsave + ".v8.bak"),
		"Testspielstand: Version 8 wird zu 9, Sicherung .v8.bak")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tsave + ".v8.bak"))
	gs.save_path = keep_path
	# 7. Durchgang in w05_12 stört nicht
	gs.progress = {"w05_12": {"done": false, "room": 2, "run_thrifty": true, "run_drop": false}}
	var flags: Array = gs.complete_level("w05_12", true, false)
	check(flags == [true, false, false] and gs.star_flags("w05_12") == [true, false, false] and gs.get_stars("w05_12") == 1,
		"complete_level in w05_12: run_thrifty wahr, aber kein Stern sparsam (%s)" % str(flags))
	gs.wipe()
