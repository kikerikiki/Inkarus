extends Node

## Autoload "GameState": Fortschritt pro Level, Einstellungen, Funde.
## Keine Zeiten, nirgends.
##
## Savefile Version 5 (Lauf T5: das Bild aus den Strichen von Welt 5). Ältere
## Stände werden beim Laden umgestellt, einer nach dem anderen:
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
const SAVE_VERSION := 5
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
## Das Bild aus den Strichen (Lauf T5, 4.1), je Raum von Welt 5:
## "w05_03_02" -> {"strokes": [{"start": [x, y], "dir": [dx, dy], "len": n,
## "kind": "waagerecht"|"leiter"}], "drop": true}. Jeder Sieg in einem Raum
## überschreibt dessen Striche (auch mit weniger); der Tropfen bleibt, einmal
## eingesammelt, wie sein Stern.
var picture: Dictionary = {}
## Lauf T6, B7: stumme Szenen, die dieser Spielstand schon gesehen hat
## ("w1_anfang" -> true). Neuer Schlüssel ohne Versionssprung: Ein Stand ohne
## ihn hat noch keine gesehen.
var scenes: Dictionary = {}

func _ready() -> void:
	_load()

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

## Merkt sich die Striche, die beim Schaffen des Raums `room_id` liegen
## (`PuzzleRules.strokes`: start, dir, len, kind), und ob der Tropfen des Raums
## schon einmal eingesammelt wurde. Überschreibt die Striche dieses Raums.
func save_picture(room_id: String, strokes: Array, drop: bool) -> void:
	var list: Array = []
	for s: Dictionary in strokes:
		var st: Vector2i = s["start"]
		var dr: Vector2i = s["dir"]
		list.append({"start": [st.x, st.y], "dir": [dr.x, dr.y], "len": int(s["len"]),
			"kind": str(s["kind"])})
	var was := bool((picture.get(room_id, {}) as Dictionary).get("drop", false))
	picture[room_id] = {"strokes": list, "drop": drop or was}
	_save()
	changed.emit()

## Gespeichertes Bild eines Raums, {} wenn er noch nie geschafft wurde.
## Ganzzahlen und Vektoren sind schon zurückgewandelt:
## {"strokes": [{"start": Vector2i, "dir": Vector2i, "len": int, "kind": String}], "drop": bool}.
func picture_of(room_id: String) -> Dictionary:
	var e: Variant = picture.get(room_id)
	if typeof(e) != TYPE_DICTIONARY:
		return {}
	var strokes: Array = []
	for s: Variant in (e as Dictionary).get("strokes", []):
		if typeof(s) != TYPE_DICTIONARY:
			continue
		var st: Variant = (s as Dictionary).get("start")
		var dr: Variant = (s as Dictionary).get("dir")
		if typeof(st) != TYPE_ARRAY or typeof(dr) != TYPE_ARRAY or (st as Array).size() < 2 				or (dr as Array).size() < 2:
			continue
		strokes.append({"start": Vector2i(int(st[0]), int(st[1])), "dir": Vector2i(int(dr[0]), int(dr[1])),
			"len": int((s as Dictionary).get("len", 0)), "kind": str((s as Dictionary).get("kind", "waagerecht"))})
	return {"strokes": strokes, "drop": bool((e as Dictionary).get("drop", false))}

## Hat der Spieler schon irgendeinen Strich im Bild (oder einen Raum geschafft)?
func picture_rooms() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in picture:
		out.append(k)
	out.sort()
	return out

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
	picture = {}
	scenes = {}
	_save()
	changed.emit()

func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Savefile nicht schreibbar: " + save_path)
		return
	f.store_string(JSON.stringify({
		"version": SAVE_VERSION, "levels": progress, "secrets": secrets,
		"settings": settings, "notes": notes, "map": map_pos,
		"owned_skins": owned_skins, "picture": picture,
		"scenes": scenes,
	}))

func _load() -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
	owned_skins = {}
	picture = {}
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
	if version != SAVE_VERSION and version != 4 and version != 3 and version != 2:
		return  # noch älterer Spielstand: verwerfen
	if version == 3:
		root = migrate_v3(root)
	if version == 3 or version == 4:
		root = migrate_v4(root)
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
	var pic: Variant = root.get("picture")
	if typeof(pic) == TYPE_DICTIONARY:
		for key: Variant in (pic as Dictionary).keys():
			if typeof((pic as Dictionary)[key]) == TYPE_DICTIONARY:
				picture[str(key)] = (pic as Dictionary)[key]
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
	if version != SAVE_VERSION or skin_before != str(settings["skin"]):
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
