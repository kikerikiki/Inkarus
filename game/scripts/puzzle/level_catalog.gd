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

## Nächstes Level in der Gesamtreihenfolge, "" wenn es das letzte war.
static func next_id(id: String) -> String:
	var ids := all_ids()
	var i := ids.find(id)
	if i < 0 or i + 1 >= ids.size():
		return ""
	return ids[i + 1]

## Erstes Level jeder Welt ist frei, danach linear innerhalb der Welt.
static func is_unlocked(id: String) -> bool:
	var in_world := ids_for_world(world_of(id))
	var i := in_world.find(id)
	if i <= 0:
		return i == 0
	return GameState.is_solved(in_world[i - 1])
