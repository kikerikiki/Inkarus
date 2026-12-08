class_name Story
extends RefCounted

## Die Geschichte (Runde 5): Fetzen der herausgerissenen Seite und die
## Bildfolgen. Welt 4 (Regen) hat seit Lauf T2 ihre Plätze, aber noch keinen
## Inhalt: sechs leere Fetzen (Level 1, 3, 5, 7, 9, 12; in den anderen Leveln
## liegt keiner, `order` nennt dort 0) und die leere Folge `welt4`. Ein leerer
## Platz zählt nicht und zeigt nichts: Die Welt hat im Reiter keine Seite,
## nach ihrem Abschlusslevel spielt nichts, bis Texte und Bilder da sind. Alle Texte liegen in `res://data/story.json`, nicht im Code.
## Ein Fetzen gehört zu genau einem Level: Er ist gefunden, sobald der dritte
## Stern (Tropfen) des Levels verdient ist. Gesehene Bildfolgen merkt sich
## GameState unter den Notizen (Schlüssel `seq:<name>`).

const PATH := "res://data/story.json"
const SEQUENCES := ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]
const SEQUENCE_TITLES := {
	"intro": "Der Klecks", "welt1": "Über den Rand",
	"welt2": "Der Erste", "welt3": "Der Kranich", "finale": "Die letzte Seite",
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

## Hat die Welt dieses Levels schon Fetzen-Texte? Eine Welt im Bau hat noch
## keine: Ihre Level haben den Tropfen (dritter Stern), aber keinen Fetzen,
## und zählen in keiner Fetzen-Summe mit.
static func has_scrap(level_id: String) -> bool:
	return scrap_text(level_id) != ""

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
		if has_scrap(id):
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
			if has_scrap(id) and scrap_found(id):
				n += 1
	return n

static func total_count() -> int:
	var n := 0
	for w in range(1, LevelCatalog.WORLD_COUNT + 1):
		for id in LevelCatalog.ids_for_world(w):
			if has_scrap(id):
				n += 1
	return n

static func frames(sequence: String) -> Array:
	_load()
	return ((_data.get("sequences", {}) as Dictionary).get(sequence, {}) as Dictionary).get("frames", [])

static func seen(sequence: String) -> bool:
	return GameState.note_seen("seq:" + sequence)

static func mark_seen(sequence: String) -> void:
	GameState.mark_note("seq:" + sequence)

## Bildfolge, die nach dem ersten Abschluss dieses Abschlusslevels kommt:
## `welt<N>` nach Welt N, `finale` nach dem Abschlusslevel der LETZTEN Welt.
## Gibt es die Folge (noch) nicht, kommt nichts.
static func sequence_after(level_id: String) -> String:
	if LevelCatalog.type_of(level_id) != "boss":
		return ""
	var name := "welt%d" % LevelCatalog.world_of(level_id)
	if LevelCatalog.is_finale(level_id):
		name = "finale"
	return name if SEQUENCES.has(name) and not frames(name).is_empty() else ""
