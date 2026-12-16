class_name SolutionPlayer
extends RefCounted

## Lauf N5, Teil 3: Die gespeicherten Lösungen für „Lösung zeigen“.
## `res://data/loesungen.json` entsteht aus tools/dev/solutions.json
## (python tools/dev/export_game_solutions.py): je Raum nur die Züge der Hauptlösung, im Format
## von replay_all.gd: ["m", dx], ["c", dy], ["t", [x, y]], ["s", [x, y]].

const PATH := "res://data/loesungen.json"

static var _all: Dictionary = {}
static var _loaded := false

static func all() -> Dictionary:
	if not _loaded:
		_loaded = true
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_all = parsed
	return _all

static func has(room_id: String) -> bool:
	return not actions(room_id).is_empty()

static func actions(room_id: String) -> Array:
	var v: Variant = all().get(room_id, [])
	return v if v is Array else []
