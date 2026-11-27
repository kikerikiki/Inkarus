class_name LevelCatalog
extends RefCounted

## Liste und Reihenfolge aller Level. Ein Level ist ein Manifest
## `w<Welt>_<Nr>.level` (Räume: siehe LevelManifest). Welt und Nummer sind
## zweistellig, damit die String-Sortierung die Spielreihenfolge ist.
## Pro Welt: Level 01 bis 11 normal, 12 Abschlusslevel, 13 Bonuslevel.

const LEVELS_DIR := "res://levels"

static var _cache: PackedStringArray = PackedStringArray()

static func all_ids() -> PackedStringArray:
	if not _cache.is_empty():
		return _cache
	var dir := DirAccess.open(LEVELS_DIR)
	if dir == null:
		return _cache
	for file in dir.get_files():
		# Exportierte Builds listen Textressourcen u. U. mit ".remap"-Suffix
		var name := file.trim_suffix(".remap")
		if name.begins_with("w") and name.ends_with(".level"):
			_cache.append(name.get_basename())
	_cache.sort()
	return _cache

static func path_for(id: String) -> String:
	return LEVELS_DIR + "/" + id + ".level"

static func world_of(id: String) -> int:
	return int(id.substr(1, id.find("_") - 1))

static func number_of(id: String) -> int:
	return int(id.substr(id.find("_") + 1))

static func ids_for_world(world: int) -> PackedStringArray:
	var out := PackedStringArray()
	for id in all_ids():
		if world_of(id) == world:
			out.append(id)
	return out

static func worlds() -> PackedInt32Array:
	var out := PackedInt32Array()
	for id in all_ids():
		var w := world_of(id)
		if not out.has(w):
			out.append(w)
	return out

## Alle Welten des Spiels, auch solche ohne fertige Level (Karte zeigt sie
## gesperrt). Reihenfolge = Spielreihenfolge.
const WORLD_COUNT := 3
const BOSS_NUMBER := 12
const BONUS_NUMBER := 13

static var _meta: Dictionary = {}  # id -> {"name", "type"}

static func _meta_of(id: String) -> Dictionary:
	if not _meta.has(id):
		var m := LevelManifest.load_from_file(path_for(id))
		_meta[id] = {"name": m.display_name, "type": m.type}
	return _meta[id]

static func name_of(id: String) -> String:
	return str(_meta_of(id)["name"])

static func type_of(id: String) -> String:
	return str(_meta_of(id)["type"])

static func boss_of(world: int) -> String:
	for id in ids_for_world(world):
		if type_of(id) == "boss":
			return id
	return ""

static func bonus_of(world: int) -> String:
	for id in ids_for_world(world):
		if type_of(id) == "bonus":
			return id
	return ""

## Level des Hauptpfads einer Welt (ohne Bonuslevel), in Spielreihenfolge.
static func path_ids(world: int) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids_for_world(world):
		if type_of(id) != "bonus":
			out.append(id)
	return out

## Welt 1 ist offen; jede weitere öffnet nach dem Abschlusslevel der vorigen.
static func world_unlocked(world: int) -> bool:
	if world <= 1:
		return true
	var boss := boss_of(world - 1)
	return boss != "" and GameState.is_solved(boss) and not ids_for_world(world).is_empty()

## Nächstes Level auf dem Hauptpfad derselben Welt, "" nach dem Abschlusslevel.
static func next_id(id: String) -> String:
	var ids := path_ids(world_of(id))
	var i := ids.find(id)
	if i < 0 or i + 1 >= ids.size():
		return ""
	return ids[i + 1]

## Hauptpfad linear: Level 1 ist frei, danach jeweils nach dem vorigen. Das
## Bonuslevel öffnet der geheime Ausgang der Welt.
static func is_unlocked(id: String) -> bool:
	var world := world_of(id)
	if not world_unlocked(world):
		return false
	if type_of(id) == "bonus":
		return GameState.has_secret(world)
	var ids := path_ids(world)
	var i := ids.find(id)
	if i <= 0:
		return i == 0
	return GameState.is_solved(ids[i - 1])

## Wo Inky auf der Karte stehen soll, wenn nichts gemerkt ist: das erste
## offene, noch nicht geschaffte Level der Welt (sonst das letzte).
static func frontier(world: int) -> String:
	var ids := path_ids(world)
	for id in ids:
		if is_unlocked(id) and not GameState.is_solved(id):
			return id
	return ids[ids.size() - 1] if not ids.is_empty() else ""
