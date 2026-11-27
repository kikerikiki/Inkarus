class_name Story
extends RefCounted

## Die Geschichte (Runde 5): Fetzen der herausgerissenen Seite und die vier
## Bildfolgen. Alle Texte liegen in `res://data/story.json`, nicht im Code.
## Ein Fetzen gehört zu genau einem Level: Er ist gefunden, sobald der dritte
## Stern (Tropfen) des Levels verdient ist. Gesehene Bildfolgen merkt sich
## GameState unter den Notizen (Schlüssel `seq:<name>`).

const PATH := "res://data/story.json"
const SEQUENCES := ["intro", "welt1", "welt2", "finale"]
const SEQUENCE_TITLES := {
	"intro": "Der Klecks", "welt1": "Über den Rand",
	"welt2": "Der Erste", "finale": "Die letzte Seite",
}

static var _data: Dictionary = {}

static func _load() -> void:
	if not _data.is_empty():
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("Geschichte nicht lesbar: " + PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed

## Nummer des Textes (1..13), der in diesem Level liegt.
static func scrap_number(level_id: String) -> int:
	_load()
	var world := LevelCatalog.world_of(level_id)
	var n := LevelCatalog.number_of(level_id)
	var order: Array = (_data.get("order", {}) as Dictionary).get(str(world), [])
	if n >= 1 and n <= order.size():
		return int(order[n - 1])
	return n

static func scrap_text(level_id: String) -> String:
	_load()
	var world := LevelCatalog.world_of(level_id)
	var texts: Array = (_data.get("scraps", {}) as Dictionary).get(str(world), [])
	var k := scrap_number(level_id)
	if k >= 1 and k <= texts.size():
		return str(texts[k - 1])
	return ""

static func scrap_found(level_id: String) -> bool:
	return GameState.star_flags(level_id)[2]

## Level-IDs einer Welt in der Reihenfolge der TEXTE (1..13), für die Seite
## im Reiter „Geschichte“.
static func levels_in_text_order(world: int) -> Array[String]:
	var by_number: Dictionary = {}
	for id in LevelCatalog.ids_for_world(world):
		by_number[scrap_number(id)] = id
	var out: Array[String] = []
	var keys := by_number.keys()
	keys.sort()
	for k: int in keys:
		out.append(str(by_number[k]))
	return out

static func found_count() -> int:
	var n := 0
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		for id in LevelCatalog.ids_for_world(w):
			if scrap_found(id):
				n += 1
	return n

static func total_count() -> int:
	var n := 0
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		n += LevelCatalog.ids_for_world(w).size()
	return n

static func frames(sequence: String) -> Array:
	_load()
	return ((_data.get("sequences", {}) as Dictionary).get(sequence, {}) as Dictionary).get("frames", [])

static func seen(sequence: String) -> bool:
	return GameState.note_seen("seq:" + sequence)

static func mark_seen(sequence: String) -> void:
	GameState.mark_note("seq:" + sequence)

## Bildfolge, die nach dem ersten Abschluss dieses Abschlusslevels kommt.
static func sequence_after(level_id: String) -> String:
	if LevelCatalog.type_of(level_id) != "boss":
		return ""
	match LevelCatalog.world_of(level_id):
		1: return "welt1"
		2: return "welt2"
		3: return "finale"
	return ""
