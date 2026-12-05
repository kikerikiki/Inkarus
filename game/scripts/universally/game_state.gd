extends Node

## Autoload "GameState": Fortschritt pro Level, Einstellungen, Funde.
## Keine Zeiten, nirgends.
##
## Savefile Version 3. Version 2 (Runde 4 bis 6, drei Welten) wird migriert:
## Die alte Welt 3 (Schreibtisch) ist geparkt, an ihrer Stelle stehen Origami
## und Tuschebild. Fortschritt, Sterne und Fetzen der alten Welt 3 verfallen,
## Welt 1 und 2 bleiben (siehe _migrate_v2). Noch ältere oder kaputte Dateien
## werden still verworfen. Pro Level:
##   done / thrifty / drop  — die drei Sterne, einzeln und unabhängig
##   room                   — höchster erreichter Raum des laufenden Durchgangs
##   run_thrifty / run_drop — Zwischenstand dieses Durchgangs (für Wiedereinstieg)

const SAVE_PATH := "user://progress.save"
const SAVE_VERSION := 3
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

var save_path: String = SAVE_PATH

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
	}))

func _load() -> void:
	progress = {}
	secrets = {}
	notes = {}
	map_pos = {}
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
	if version != SAVE_VERSION and version != 2:
		return  # noch älterer Spielstand: verwerfen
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
	if need < 0 or total_stars() < need:
		settings["skin"] = DEFAULT_SETTINGS["skin"]
