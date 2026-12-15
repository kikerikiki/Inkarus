class_name Story
extends RefCounted

## Die Geschichte: Fetzen der herausgerissenen Seite und die Bildfolgen.
## Seit Lauf T6 (B6, Masterplan 7.6) nur noch die Plätze der neuen Geschichte,
## alles aus `res://data/story.json`, nichts im Code:
##   `fetzen`     30 Fetzen, 6 je Welt, am Ende der Level in `fetzen.level`
##                (1, 3, 5, 7, 9, 12). Kennung welt.nummer; bis Kiki schreibt,
##                steht dort der Platzhalter „[Fetzen 2.3]“. Ein Fetzen gehört zu
##                genau einem Level: Er ist gefunden, sobald der dritte Stern
##                (Tropfen) des Levels verdient ist. Ein leerer Platz zählt nicht.
##   `bildfolgen` sechs Folgen ohne Text; die Zahl der Bilder (`bilder`) und je
##                Bild Art und Dauer (`folge`) stehen dort. Seit T7 Videos:
##                textures/geschichte/<folge>/NN.ogv, Standbild NN.png, bei
##                `einmal` NN_ende.png. Fehlt das Video, zeigt StorySequence das
##                Standbild, fehlt auch das, ein leeres Blatt mit Nummer.
## Die alte Geschichte (`scraps`, `order`, `sequences`) bleibt in der Datei
## stehen, wie sie ist, und wird nicht mehr gelesen. Gesehene Bildfolgen merkt
## sich GameState unter den Notizen (Schlüssel `seq:<name>`).

const PATH := "res://data/story.json"
const SEQUENCES := ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]
## Namen der Folgen im Reiter „Geschichte“: nur wo sie liegen, keine Erzählung.
const SEQUENCE_TITLES := {
	"intro": "Vor Welt 1", "welt1": "Ende von Welt 1", "welt2": "Ende von Welt 2",
	"welt3": "Ende von Welt 3", "welt4": "Ende von Welt 4", "finale": "Ende von Welt 5",
}
const IMAGE_PATH := "res://textures/geschichte/%s/%02d.png"
const VIDEO_PATH := "res://textures/geschichte/%s/%02d.ogv"
const END_PATH := "res://textures/geschichte/%s/%02d_ende.png"
## Bildgröße der Folgen (Platzhalter in diesem Seitenverhältnis).
const IMAGE_SIZE := Vector2(900, 1560)

## Lauf N3: Die englischen Fetzen (wörtlich von der Regie), gleicher Aufbau wie `fetzen`
## in story.json: Welt -> sechs Texte. story.json selbst bleibt, wie sie ist.
const PATH_EN := "res://data/fetzen_en.json"

static var _data: Dictionary = {}
static var _en: Dictionary = {}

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

## Level, an deren Ende ein Fetzen liegt (1, 3, 5, 7, 9, 12).
static func scrap_levels() -> Array:
	_load()
	var out := []
	for n in (_data.get("fetzen", {}) as Dictionary).get("level", []):
		out.append(int(n))
	return out

## Nummer des Fetzens (1..6) in diesem Level, 0 = hier liegt keiner.
static func scrap_number(level_id: String) -> int:
	var n := LevelCatalog.number_of(level_id)
	var at := scrap_levels()
	for i in at.size():
		if int(at[i]) == n:
			return i + 1
	return 0

## Kennung des Fetzens („2.3“), "" ohne Fetzen.
static func scrap_id(level_id: String) -> String:
	var k := scrap_number(level_id)
	return "%d.%d" % [LevelCatalog.world_of(level_id), k] if k > 0 else ""

static func _load_en() -> void:
	if not _en.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH_EN))
	if typeof(parsed) == TYPE_DICTIONARY:
		_en = parsed

static func scrap_text(level_id: String) -> String:
	_load()
	var world := LevelCatalog.world_of(level_id)
	var texts: Array = (_data.get("fetzen", {}) as Dictionary).get(str(world), [])
	if not Lang.is_german():
		_load_en()
		var en_texts: Array = _en.get(str(world), [])
		if not en_texts.is_empty():
			texts = en_texts
	var k := scrap_number(level_id)
	if k >= 1 and k <= texts.size():
		return str(texts[k - 1])
	return ""

## Steht dort noch der Platzhalter?
static func is_placeholder(text: String) -> bool:
	return text.begins_with("[Fetzen ")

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

## Zahl der Bilder einer Folge (aus `bildfolgen`).
static func frame_count(sequence: String) -> int:
	_load()
	var entry: Variant = (_data.get("bildfolgen", {}) as Dictionary).get(sequence, {})
	return int((entry as Dictionary).get("bilder", 0)) if typeof(entry) == TYPE_DICTIONARY else 0

## Die Bilder einer Folge: je {"image": Standbild, "video": Video, "end": echtes
## letztes Bild (nur `einmal`), "number": n, "art": "einmal"/"schleife",
## "dauer": Sekunden}. Art und Dauer stehen in story.json (`folge`).
static func frames(sequence: String) -> Array:
	_load()
	var entry: Variant = (_data.get("bildfolgen", {}) as Dictionary).get(sequence, {})
	var list: Array = (entry as Dictionary).get("folge", []) if typeof(entry) == TYPE_DICTIONARY else []
	var out: Array = []
	for i in frame_count(sequence):
		var info: Dictionary = list[i] if i < list.size() and typeof(list[i]) == TYPE_DICTIONARY else {}
		var art := str(info.get("art", "schleife"))
		out.append({
			"image": IMAGE_PATH % [sequence, i + 1],
			"video": VIDEO_PATH % [sequence, i + 1],
			"end": END_PATH % [sequence, i + 1] if art == "einmal" else "",
			"number": i + 1, "art": art, "dauer": float(info.get("dauer", 8.0)),
		})
	return out

## Sekunden, nach denen das Bild `number` (1-basiert) bei normaler Dauer beginnt
## (Summe der `dauer` davor): dort setzt in der Galerie die Musik der Folge ein.
static func music_offset(sequence: String, number: int) -> float:
	var t := 0.0
	var list := frames(sequence)
	for i in mini(number - 1, list.size()):
		t += float(list[i].get("dauer", 8.0))
	return t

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
