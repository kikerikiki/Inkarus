extends Node

## Autoload "GameState": Fortschritt pro Level, Einstellungen, Funde.
## Keine Zeiten, nirgends.
##
## Savefile Version 7 (Lauf R1, Teil C: das feste Bild „Neuer Morgen“ von Welt 5).
## Das Bild ergibt sich nur aus geschafften Räumen (`pieces`) und den Tränen
## (`drop` je Level). Ältere Stände werden beim Laden umgestellt, einer nach dem anderen:
##   Version 6 (Bild aus Weg, Echos, Strichen): Jeder geschaffte Raum wird ein
##     Stück (siehe migrate_v6); Weg, Echos und Striche verfallen, alles andere
##     (Sterne, Skins, Einstellungen, Geheimnisse, Szenen, Karte) bleibt.
##   Version 5 (Striche von Welt 5): Die Striche werden bleibende Striche des neuen
##     Bildes, Weg und Echos bleiben leer (siehe migrate_v5).
##   Version 4 (fünf Welten): bekommt ein leeres Bild (`picture`), sonst bleibt
##     alles (siehe migrate_v4).
##   Version 2 (Runde 4 bis 6, drei Welten): Die alte Welt 3 (Schreibtisch)
##     ist geparkt. Ihr Fortschritt, ihre Sterne und Fetzen verfallen, Welt 1
##     und 2 bleiben (siehe _migrate_v2).
##   Version 3 (vier Welten): Das Tuschebild war Welt 4 und ist jetzt Welt 5.
##     Alles, was an Welt 4 hing, wandert nach Welt 5; Welt 4 (Regen) ist neu
##     und leer. Nichts verfällt (siehe migrate_v3).
## Noch ältere oder kaputte Dateien werden still verworfen. Pro Level:
##   done / thrifty / drop  — die drei Sterne, einzeln und unabhängig
##   room                   — höchster erreichter Raum des laufenden Durchgangs
##   run_thrifty / run_drop — Zwischenstand dieses Durchgangs (für Wiedereinstieg)

const SAVE_PATH := "user://progress.save"
## Lauf Playtest: Der Test-Modus (nur Debug-Build, siehe TestMode) hat einen
## eigenen Spielstand. `progress.save` wird in ihm weder gelesen noch geschrieben.
const TEST_SAVE_PATH := "user://progress_test.save"
## Diese Einstellungen nimmt der Testspielstand beim ersten Einschalten mit.
const TEST_SEED_SETTINGS := ["haptics", "volume", "music_volume", "reduce_motion"]
const SAVE_VERSION := 7
## Version 3 -> 4: Diese Welt (Tuschebild) rückt um eins nach hinten.
const V3_MOVED_WORLD := 4
## Die Skin-Schwellen der Version 3 (156 Sterne). Seit Version 4 liegen sie im
## Verhältnis zu 195 Sternen höher: Wer einen Skin schon hatte, behält ihn
## (`owned_skins`).
const V3_SKIN_STARS := {"schwarz": 0, "nachtblau": 12, "rot": 25, "gruen": 45,
	"violett": 70, "petrol": 100, "bleistift": 20, "kuli": 35, "aquarell": 55,
	"pixel": 80, "tippex": 105, "stempel": 130, "leuchtstift": 150}
## Was aus einem Spielstand der Version 2 verfällt: alles ab dieser Welt ...
const V2_FIRST_LAPSED_WORLD := 3
## ... die Bildfolge, die zur alten Welt 3 gehörte ...
const V2_LAPSED_SEQUENCES := ["finale"]
## ... und die Erklärkarten, die es nur dort gab. Ihre Mechaniken kommen in
## den neuen Welten wieder und werden dann neu erklärt.
const V2_LAPSED_NOTES := ["nass", "lampe", "papier", "presse", "kaffee",
	"zahnluecke", "dauernass", "nassplatte"]
const DEFAULT_SETTINGS := {"haptics": true, "volume": 0.8, "music_volume": 0.6, "skin": "schwarz",
	"reduce_motion": false}

## Ein anderer Pfad ist ein anderer Spielstand (Tests lenken hierher um und
## setzen die Felder von Hand): Was nur zum alten gehörte und kein Test kennt,
## die mitgebrachten Skins, gilt für ihn nicht.
var save_path: String = SAVE_PATH:
	set(value):
		save_path = value
		owned_skins = {}

signal changed

## Lauf Playtest: Läuft der Test-Modus? (`save_path` ist dann TEST_SAVE_PATH.)
## Wirksam ist er nur im Debug-Build: siehe `test_active`.
var test_mode := false

# "w01_04" -> {"done", "thrifty", "drop", "room", "run_thrifty", "run_drop"}
var progress: Dictionary = {}
# "1" -> true: geheimer Ausgang der Welt gefunden (Bonuslevel sichtbar)
var secrets: Dictionary = {}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
# Wo Inky auf der Karte steht: {"world": int, "level": String}
var map_pos: Dictionary = {}
# "pfuetze" -> true: Erklärkarte schon einmal gesehen (Notizen-Bildschirm)
var notes: Dictionary = {}
# "kuli" -> true: Skin, der unabhängig von der Sternzahl frei bleibt (aus
# einem Spielstand der Version 3 mitgebracht, siehe migrate_v3)
var owned_skins: Dictionary = {}
## Lauf R1, Teil C: Die Stücke des Bildes von Welt 5. "w05_03_02" -> bool: Der
## Raum ist (irgendwann) geschafft, sein Stück ist im Bild und bleibt für immer.
## Der Wert sagt, ob das Stück schon eingemalt wurde (die Levelauswahl hat es
## gezeigt): false = noch einzumalen. Wird beim Einmalen auf true gesetzt, bevor
## es läuft, damit ein App-Neustart mittendrin nichts verliert (das Stück ist
## da) und nichts doppelt malt.
var pieces: Dictionary = {}
## Lauf T6, B7: stumme Szenen, die dieser Spielstand schon gesehen hat
## ("w1_anfang" -> true). Neuer Schlüssel ohne Versionssprung: Ein Stand ohne
## ihn hat noch keine gesehen.
var scenes: Dictionary = {}

func _ready() -> void:
	# Der Merker liegt in einer eigenen Datei; in einem Release-Build ist er wirkungslos.
	if TestMode.available() and TestMode.flag_set():
		test_mode = true
		save_path = TEST_SAVE_PATH
	_load()

## Gilt der Test-Modus gerade (an UND Debug-Build)? Die eine Frage, die
## LevelCatalog und die Karte stellen.
func test_active() -> bool:
	return test_mode and TestMode.available()

## Schaltet den Test-Modus um und lädt den anderen Spielstand. Rückgabe: ob er
## danach so steht, wie verlangt (im Release-Build nie an). Der Testspielstand
## übernimmt beim ersten Einschalten nur die Einstellungen (TEST_SEED_SETTINGS),
## nie den Fortschritt. `progress.save` wird dabei nur gelesen, nie geschrieben.
func set_test_mode(on: bool) -> bool:
	if on and not TestMode.available():
		return false
	if on == test_mode:
		return true
	if on:
		if not FileAccess.file_exists(TEST_SAVE_PATH):
			_write_test_seed()
		test_mode = true
		save_path = TEST_SAVE_PATH
	else:
		test_mode = false
		save_path = SAVE_PATH
	TestMode.write_flag(on)
	_load(false)
	changed.emit()
	return true

func _write_test_seed() -> void:
	var seeded := DEFAULT_SETTINGS.duplicate()
	for key: String in TEST_SEED_SETTINGS:
		seeded[key] = settings.get(key, DEFAULT_SETTINGS[key])
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Testspielstand nicht schreibbar: " + TEST_SAVE_PATH)
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "levels": {}, "secrets": {}, "settings": seeded,
		"notes": {}, "map": {}, "owned_skins": {}, "pieces": {}, "scenes": {},
	}))

# ---------------------------------------------------------------- Sterne

func _entry(level_id: String) -> Dictionary:
	var entry: Variant = progress.get(level_id)
	return entry if typeof(entry) == TYPE_DICTIONARY else {}

## [geschafft, sparsam, Tropfen]
func star_flags(level_id: String) -> Array[bool]:
	var e := _entry(level_id)
	return [bool(e.get("done", false)), bool(e.get("thrifty", false)),
		bool(e.get("drop", false))]

func get_stars(level_id: String) -> int:
	var n := 0
	for flag in star_flags(level_id):
		if flag:
			n += 1
	return n

func is_solved(level_id: String) -> bool:
	return bool(_entry(level_id).get("done", false))

## Trägt einen abgeschlossenen Durchgang ein. Jeder Stern bleibt, sobald er
## einmal verdient wurde. Rückgabe: die Sterne DIESES Durchgangs.
func complete_level(level_id: String, thrifty: bool, drop: bool) -> Array[bool]:
	var e := _entry(level_id)
	e["done"] = true
	e["thrifty"] = bool(e.get("thrifty", false)) or thrifty
	e["drop"] = bool(e.get("drop", false)) or drop
	e["room"] = 0
	e["run_thrifty"] = true
	e["run_drop"] = false
	progress[level_id] = e
	_save()
	changed.emit()
	return [true, thrifty, drop]

func total_stars() -> int:
	var total := 0
	for id: String in progress.keys():
		total += get_stars(id)
	return total

# ---------------------------------------------------------------- Durchgang

## Zwischenstand des laufenden Durchgangs: {"room", "thrifty", "drop"}.
func get_run(level_id: String) -> Dictionary:
	var e := _entry(level_id)
	return {
		"room": maxi(0, int(e.get("room", 0))),
		"thrifty": bool(e.get("run_thrifty", true)),
		"drop": bool(e.get("run_drop", false)),
	}

## Checkpoint: Raum `room` erreicht, mit dem Zwischenstand der Sterne.
func save_run(level_id: String, room: int, thrifty: bool, drop: bool) -> void:
	var e := _entry(level_id)
	e["room"] = room
	e["run_thrifty"] = thrifty
	e["run_drop"] = drop
	progress[level_id] = e
	_save()

func clear_run(level_id: String) -> void:
	if not progress.has(level_id):
		return
	save_run(level_id, 0, true, false)

# ---------------------------------------------------------------- Funde

func mark_secret(world: int) -> void:
	if secrets.has(str(world)):
		return
	secrets[str(world)] = true
	_save()
	changed.emit()

func has_secret(world: int) -> bool:
	return secrets.has(str(world))

# ---------------------------------------------------------------- Bild

## Ein Raum von Welt 5 ist geschafft: sein Stück kommt ins Bild, beim ersten
## Mal (noch nicht eingemalt). Nochmal spielen ändert nichts. Rückgabe: ob es neu ist.
func mark_piece(room_id: String) -> bool:
	if pieces.has(room_id):
		return false
	pieces[room_id] = false
	_save()
	changed.emit()
	return true

func has_piece(room_id: String) -> bool:
	return pieces.has(room_id)

## Alle Stücke im Bild, sortiert.
func piece_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in pieces:
		out.append(k)
	out.sort()
	return out

## Stücke, die noch nicht eingemalt wurden, sortiert.
func unpainted_pieces() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in pieces:
		if not bool(pieces[k]):
			out.append(k)
	out.sort()
	return out

## Die Stücke gelten als eingemalt (vor dem Einmalen aufgerufen, siehe `pieces`).
func mark_painted(ids: PackedStringArray) -> void:
	var any := false
	for id in ids:
		if pieces.has(id) and not bool(pieces[id]):
			pieces[id] = true
			any = true
	if any:
		_save()

## Zelle aus einem Array [x, y] (für die Umstellung von Version 5), sonst (-1, -1).
static func _cell_of(v: Variant) -> Vector2i:
	if typeof(v) == TYPE_ARRAY and (v as Array).size() >= 2:
		return Vector2i(int(v[0]), int(v[1]))
	return Vector2i(-1, -1)

# ---------------------------------------------------------------- Stumme Szenen

func scene_seen(id: String) -> bool:
	return scenes.has(id)

func mark_scene(id: String) -> void:
	if scenes.has(id):
		return
	scenes[id] = true
	_save()

## Skin aus einem älteren Spielstand mitgebracht (frei ohne Sternprüfung)?
func owns_skin(id: String) -> bool:
	return owned_skins.has(id)

# ---------------------------------------------------------------- Karte

func set_map_pos(world: int, level_id: String) -> void:
	map_pos = {"world": world, "level": level_id}
	_save()

# ---------------------------------------------------------------- Notizen

func note_seen(id: String) -> bool:
	return notes.has(id)

func mark_note(id: String) -> void:
	if notes.has(id):
		return
	notes[id] = true
	_save()

# ---------------------------------------------------------------- Einstellungen

func setting(key: String) -> Variant:
	return settings.get(key, DEFAULT_SETTINGS.get(key))

func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	_save()
	changed.emit()

# ---------------------------------------------------------------- Datei

## Löscht den Spielfortschritt samt gesehener Erklärkarten. Einstellungen
## bleiben erhalten.
func wipe() -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
	owned_skins = {}
	pieces = {}
	scenes = {}
	_save()
	changed.emit()

func _save() -> void:
	if test_mode and save_path == SAVE_PATH:
		push_error("Test-Modus darf progress.save nicht schreiben")
		return
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Savefile nicht schreibbar: " + save_path)
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "levels": progress, "secrets": secrets,
		"settings": settings, "notes": notes, "map": map_pos,
		"owned_skins": owned_skins, "pieces": pieces,
		"scenes": scenes,
	}))

## `write_back`: Eine Umstellung alter Stände darf gleich zurückgeschrieben
## werden (beim Start); beim Umschalten des Test-Modus nicht.
func _load(write_back := true) -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
	owned_skins = {}
	pieces = {}
	scenes = {}
	settings = DEFAULT_SETTINGS.duplicate()
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK:
		return
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return  # kaputtes Savefile: leer starten statt crashen
	var root: Dictionary = parsed
	var version := int(root.get("version", 0))
	if version != SAVE_VERSION and version != 6 and version != 5 and version != 4 and version != 3 and version != 2:
		return  # noch älterer Spielstand: verwerfen
	if version == 3:
		root = migrate_v3(root)
	if version == 3 or version == 4:
		root = migrate_v4(root)
	if version >= 3 and version <= 5:
		root = migrate_v5(root)
	if version >= 3 and version <= 6:
		root = migrate_v6(root)
	var levels: Variant = root.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in (levels as Dictionary).keys():
			var value: Variant = (levels as Dictionary)[key]
			if typeof(key) == TYPE_STRING and typeof(value) == TYPE_DICTIONARY:
				progress[key] = value
	var found: Variant = root.get("secrets")
	if typeof(found) == TYPE_DICTIONARY:
		for key: Variant in (found as Dictionary).keys():
			secrets[str(key)] = true
	var pos: Variant = root.get("map")
	if typeof(pos) == TYPE_DICTIONARY and (pos as Dictionary).has("level"):
		map_pos = {"world": int((pos as Dictionary).get("world", 1)),
			"level": str((pos as Dictionary)["level"])}
	var seen: Variant = root.get("notes")
	if typeof(seen) == TYPE_DICTIONARY:
		for key: Variant in (seen as Dictionary).keys():
			notes[str(key)] = true
	var stored: Variant = root.get("settings")
	if typeof(stored) == TYPE_DICTIONARY:
		for key: String in DEFAULT_SETTINGS:
			if (stored as Dictionary).has(key) \
					and typeof((stored as Dictionary)[key]) == typeof(DEFAULT_SETTINGS[key]):
				settings[key] = (stored as Dictionary)[key]
	var pcs: Variant = root.get("pieces")
	if typeof(pcs) == TYPE_DICTIONARY:
		for key: Variant in (pcs as Dictionary).keys():
			pieces[str(key)] = bool((pcs as Dictionary)[key])
	var seen_scenes: Variant = root.get("scenes")
	if typeof(seen_scenes) == TYPE_DICTIONARY:
		for key: Variant in (seen_scenes as Dictionary).keys():
			scenes[str(key)] = true
	var owned: Variant = root.get("owned_skins")
	if typeof(owned) == TYPE_DICTIONARY:
		for key: Variant in (owned as Dictionary).keys():
			owned_skins[str(key)] = true
	if version == 2:
		_migrate_v2()
	var skin_before := str(settings.get("skin", ""))
	_check_skin()
	if write_back and (version != SAVE_VERSION or skin_before != str(settings["skin"])):
		# Lauf R1: Die Datei wird erst überschrieben, wenn sie sicher gelesen ist,
		# und die alte Fassung bleibt einmal als Sicherung liegen.
		if version != SAVE_VERSION:
			var bak := "%s.v%d.bak" % [save_path, version]
			if not FileAccess.file_exists(bak):
				DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(bak))
		_save()

## Welt eines Level-Schlüssels ("w03_04" -> 3), 0 wenn er keiner ist.
static func _world_of_key(key: String) -> int:
	var cut := key.find("_")
	if not key.begins_with("w") or cut < 2:
		return 0
	return int(key.substr(1, cut - 1))

## Level-Schlüssel der Welt `from` auf Welt `to` umgeschrieben ("w04_07" ->
## "w05_07"); jeder andere Text bleibt, wie er ist.
static func _moved_key(key: String, from: int, to: int) -> String:
	if _world_of_key(key) != from:
		return key
	return "w%02d%s" % [to, key.substr(key.find("_"))]

## Version 3 -> 4 (T1.0): Das Tuschebild rückt von Welt 4 auf Welt 5. Nimmt
## den rohen Inhalt der Datei und gibt ihn umgestellt zurück; das Original
## bleibt unberührt. Wandert mit: Fortschritt je Level (Sterne, Fetzen über
## den Tropfen-Stern, laufender Durchgang), der geheime Ausgang, die
## Kartenposition. Notizen (Erklärkarten, gesehene Bildfolgen wie
## `seq:finale`) und Einstellungen hängen an keiner Weltnummer und bleiben.
## Skins, die mit den alten Schwellen schon frei waren, bleiben es
## (`owned_skins`). Ein Stand, der schon Version 4 (oder neuer) ist, kommt
## unverändert zurück: Zweimal umstellen schadet nicht.
static func migrate_v3(root: Dictionary) -> Dictionary:
	if int(root.get("version", 0)) != 3:
		return root
	var out := root.duplicate(true)
	out["version"] = 4
	var to := V3_MOVED_WORLD + 1
	var stars := 0
	var levels: Variant = out.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		var moved := {}
		for key: Variant in (levels as Dictionary).keys():
			var value: Variant = (levels as Dictionary)[key]
			moved[_moved_key(str(key), V3_MOVED_WORLD, to)] = value
			if typeof(value) == TYPE_DICTIONARY:
				for flag: String in ["done", "thrifty", "drop"]:
					if bool((value as Dictionary).get(flag, false)):
						stars += 1
		out["levels"] = moved
	var found: Variant = out.get("secrets")
	if typeof(found) == TYPE_DICTIONARY:
		var moved := {}
		for key: Variant in (found as Dictionary).keys():
			var w := str(key)
			moved[str(to) if w == str(V3_MOVED_WORLD) else w] = (found as Dictionary)[key]
		out["secrets"] = moved
	var pos: Variant = out.get("map")
	if typeof(pos) == TYPE_DICTIONARY:
		var at := (pos as Dictionary).duplicate()
		if at.has("level"):
			at["level"] = _moved_key(str(at["level"]), V3_MOVED_WORLD, to)
		if at.has("world") and int(at["world"]) == V3_MOVED_WORLD:
			at["world"] = to
		out["map"] = at
	var owned := {}
	for id: String in V3_SKIN_STARS:
		if int(V3_SKIN_STARS[id]) > 0 and stars >= int(V3_SKIN_STARS[id]):
			owned[id] = true
	out["owned_skins"] = owned
	return out

## Version 4 -> 5 (T5): Das Bild aus den Strichen ist neu. Ein älterer Stand
## bekommt ein leeres Bild (kein Raum hat gespeicherte Striche, auch nicht die
## schon geschafften); alles andere bleibt. Nimmt den rohen Inhalt und gibt ihn
## umgestellt zurück; das Original bleibt unberührt. Ein Stand, der schon
## Version 5 ist, kommt unverändert zurück.
static func migrate_v4(root: Dictionary) -> Dictionary:
	var v := int(root.get("version", 0))
	if v != 4:
		return root
	var out := root.duplicate(true)
	out["version"] = 5
	out["picture"] = {}
	return out

## Version 5 -> 6 (Lauf T6, C1): Das Bild von Welt 5 besteht jetzt aus Weg, Echos
## und Strichen. Die gespeicherten Striche der Version 5 (start, dir, len) werden
## bleibende Striche (Pinselpunkt = Zelle vor dem Start, dazu alle Zellen), der
## eingesammelte Tropfen wird die Zelle des Tropfens im Raum; Weg und Echos
## bleiben leer. Das Original bleibt unberührt, Version 6 kommt unverändert zurück.
static func migrate_v5(root: Dictionary) -> Dictionary:
	var v := int(root.get("version", 0))
	if v != 5:
		return root
	var out := root.duplicate(true)
	out["version"] = 6
	var pic: Dictionary = {}
	var old: Variant = root.get("picture")
	if typeof(old) == TYPE_DICTIONARY:
		for key: Variant in (old as Dictionary).keys():
			var e: Variant = (old as Dictionary)[key]
			if typeof(e) != TYPE_DICTIONARY:
				continue
			var striche: Array = []
			for sd: Variant in (e as Dictionary).get("strokes", []):
				if typeof(sd) != TYPE_DICTIONARY:
					continue
				var st := _cell_of((sd as Dictionary).get("start"))
				var dr := _cell_of((sd as Dictionary).get("dir"))
				var n := int((sd as Dictionary).get("len", 0))
				if n <= 0 or st.x < 0:
					continue
				var cells: Array = []
				for i in n:
					var c := st + dr * i
					cells.append([c.x, c.y])
				var owner := st - dr
				striche.append({"punkt": [owner.x, owner.y], "zellen": cells, "bleibt": true})
			var tear: Variant = null
			if bool((e as Dictionary).get("drop", false)):
				var dc := PuzzleLevelData.load_from_file("res://levels/rooms/%s.txt" % str(key)).drop_cell
				if dc.x >= 0:
					tear = [dc.x, dc.y]
			pic[str(key)] = {"weg": [], "echos": [], "striche": striche, "tropfen": tear}
	out["picture"] = pic
	return out

## Version 6 -> 7 (Lauf R1, Teil C): Das Bild von Welt 5 ist jetzt ein festes Bild
## aus Stücken, je Raum eines. Geschaffte Räume werden Stücke, und zwar alle, die
## der Stand von Version 6 kennt:
##   - Räume mit einem Eintrag im alten Bild (`picture`),
##   - alle Räume eines Levels von Welt 5 mit `done`,
##   - die Räume vor dem Checkpoint eines angefangenen Levels (`room` = k heißt:
##     Raum 0 bis k-1 sind geschafft; ein verlassenes Level behält sie).
## Alle diese Stücke gelten als schon eingemalt (kein Einmalen beim ersten Start).
## Weg, Echos und Striche verfallen. Alles andere bleibt. Das Original bleibt
## unberührt, Version 7 kommt unverändert zurück.
static func migrate_v6(root: Dictionary) -> Dictionary:
	if int(root.get("version", 0)) != 6:
		return root
	var out := root.duplicate(true)
	out["version"] = 7
	var pcs := {}
	var old: Variant = root.get("picture")
	if typeof(old) == TYPE_DICTIONARY:
		for key: Variant in (old as Dictionary).keys():
			if str(key).begins_with("w05_") and typeof((old as Dictionary)[key]) == TYPE_DICTIONARY:
				pcs[str(key)] = true
	var levels: Variant = root.get("levels")
	if typeof(levels) == TYPE_DICTIONARY:
		for key: Variant in (levels as Dictionary).keys():
			var lv := str(key)
			var e: Variant = (levels as Dictionary)[key]
			if _world_of_key(lv) != 5 or typeof(e) != TYPE_DICTIONARY:
				continue
			var m := LevelManifest.load_from_file("res://levels/%s.level" % lv)
			var upto := m.room_ids.size() if bool((e as Dictionary).get("done", false)) \
				else clampi(int((e as Dictionary).get("room", 0)), 0, m.room_ids.size())
			for i in upto:
				pcs[m.room_ids[i]] = true
	out["pieces"] = pcs
	out.erase("picture")
	return out

## Version 2 -> 3: Die alte Welt 3 verfällt mit allem, was an ihr hing.
func _migrate_v2() -> void:
	for key: String in progress.keys():
		if _world_of_key(key) >= V2_FIRST_LAPSED_WORLD:
			progress.erase(key)     # Sterne, Fetzen und laufender Durchgang
	for key: String in secrets.keys():
		if int(key) >= V2_FIRST_LAPSED_WORLD:
			secrets.erase(key)
	for seq: String in V2_LAPSED_SEQUENCES:
		notes.erase("seq:" + seq)
	for id: String in V2_LAPSED_NOTES:
		notes.erase(id)
	var at_world := int(map_pos.get("world", 1))
	var at_level := _world_of_key(str(map_pos.get("level", "")))
	if at_world >= V2_FIRST_LAPSED_WORLD or at_level >= V2_FIRST_LAPSED_WORLD:
		map_pos = {}

## Der gewählte Skin bleibt, wenn die Sterne noch für ihn reichen; sonst
## zurück auf Tusche. Liest die Schwellen selbst aus skins.json: Die Klasse
## Skins hängt an diesem Autoload und ist hier noch nicht benutzbar.
func _check_skin() -> void:
	var id := str(settings.get("skin", DEFAULT_SETTINGS["skin"]))
	var need := -1
	var f := FileAccess.open("res://data/skins.json", FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	if typeof(parsed) == TYPE_DICTIONARY:
		for entry: Variant in (parsed as Dictionary).get("skins", []):
			if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("id", "")) == id:
				need = int((entry as Dictionary).get("stars", 0))
	if need < 0 or (total_stars() < need and not owned_skins.has(id)):
		settings["skin"] = DEFAULT_SETTINGS["skin"]
