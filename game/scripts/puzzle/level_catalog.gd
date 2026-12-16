class_name LevelCatalog
extends RefCounted

## Liste und Reihenfolge aller Level. Ein Level ist ein Manifest
## `w<Welt>_<Nr>.level` (Räume: siehe LevelManifest). Welt und Nummer sind
## zweistellig, damit die String-Sortierung die Spielreihenfolge ist.
## Pro Welt: Level 01 bis 11 normal, 12 Abschlusslevel, 13 Bonuslevel.
## Fünf Welten: 65 Level, 205 Räume, 194 Sterne, wenn alles gebaut ist
## (Masterplan „Trauer“, T1.0: Regen ist Welt 4, Tuschebild Welt 5). Ein Level
## hat drei Sterne, außer dem Level mit dem offenen Blatt (Lauf S2, B2): Es hat
## keinen Stern „sparsam“ (siehe `has_thrifty`), also zwei.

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
## gesperrt). Reihenfolge = Spielreihenfolge. Gespiegelt in
## tools/solver/levels.py (WORLD_COUNT).
##
## Eine Welt darf unvollständig sein, solange sie im Bau ist: Lücken in den
## Levelnummern, noch kein Abschlusslevel, gar kein Level. Alles hier rechnet
## deshalb mit den Leveln, die es GIBT (path_ids), nie mit festen Nummern.
const WORLD_COUNT := 5
const BOSS_NUMBER := 12
const BONUS_NUMBER := 13

static var _meta: Dictionary = {}  # id -> {"name", "type"}

static func _meta_of(id: String) -> Dictionary:
	if not _meta.has(id):
		var m := LevelManifest.load_from_file(path_for(id))
		_meta[id] = {"name": m.display_name, "type": m.type}
	return _meta[id]

## Der Name in der gewählten Sprache: Schlüssel LEVEL_<ID> (Lauf N3); ein Level ohne
## Schlüssel (Testlevel) zeigt den Namen aus seiner Datei.
static func name_of(id: String) -> String:
	return Lang.t_or("LEVEL_" + id.to_upper(), str(_meta_of(id)["name"]))

## Der Name, wie ihn die Datei schreibt (deutsch).
static func file_name_of(id: String) -> String:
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

## Die letzte Welt: Ihr Abschlusslevel ist das Finale des Spiels.
static func is_finale(id: String) -> bool:
	return world_of(id) == WORLD_COUNT and type_of(id) == "boss"

## Ist die Welt "durch"? Mit Abschlusslevel: wenn es geschafft ist. Eine Welt
## im Bau ohne Abschlusslevel ist durch, wenn jedes Level des Hauptpfads
## geschafft ist, das es gibt (eine Welt ganz ohne Level ist es von Anfang an).
static func world_done(world: int) -> bool:
	var boss := boss_of(world)
	if boss != "":
		return GameState.is_solved(boss)
	for id in path_ids(world):
		if not GameState.is_solved(id):
			return false
	return true

## Hält die Welt die Welten nach ihr zu? Nur eine Welt mit Abschlusslevel,
## solange es nicht geschafft ist. Eine Welt im Bau ohne Abschlusslevel (oder
## ganz ohne Level) hält niemanden auf (T1.0: Welt 4 „Regen“ hat vorerst nur
## Pilot-Level; Welt 5 öffnet wie bisher nach Welt 3). Sobald sie ihr
## Abschlusslevel hat, gilt von selbst wieder die Kette.
static func world_blocks(world: int) -> bool:
	var boss := boss_of(world)
	return boss != "" and not GameState.is_solved(boss)

## Die erste Welt vor `world`, die noch sperrt (0 = keine).
static func blocking_world(world: int) -> int:
	for w in range(1, world):
		if world_blocks(w):
			return w
	return 0

## Ist in der Welt schon ein Level geschafft (Hauptpfad oder Bonus)?
static func world_started(world: int) -> bool:
	for id in ids_for_world(world):
		if GameState.is_solved(id):
			return true
	return false

## Welt 1 ist offen; jede weitere öffnet, wenn sie Level hat und keine Welt
## davor sperrt (siehe world_blocks): nach dem Abschlusslevel der letzten
## Welt davor, die eines hat.
## Lauf T3, A1.1: Eine Welt, in der schon ein Level geschafft ist, bleibt
## offen. Die Kette (3 -> 4 -> 5) gilt nur für Welten ohne geschafftes Level:
## Wer das Tuschebild aus einem alten Spielstand mitbringt, kommt weiter
## hinein, auch wenn der Regen davor noch nicht geschafft ist.
static func world_unlocked(world: int) -> bool:
	# Lauf Playtest: Im Test-Modus ist jede Welt frei, die Level hat.
	if GameState.test_active():
		return world <= 1 or not ids_for_world(world).is_empty()
	if world <= 1:
		return true
	if ids_for_world(world).is_empty():
		return false
	return world_started(world) or blocking_world(world) == 0

# ---------------------------------------------------------------- Sterne

## Sterne eines Levels, wenn er einen Stern „sparsam“ hat. Die einzige Stelle, an
## der „drei“ steht: Höchstzahlen je Level, Welt und gesamt kommen von hier.
const STARS_PER_LEVEL := 3

static var _thrifty_cache: Dictionary = {}

## Hat das Level einen Stern „sparsam“ (und damit ein „Ziel: N“ im Kopf)? Nein,
## wenn einer seiner Räume die Kopfzeile `free: true` trägt (Lauf S2, B2: das
## offene Blatt hat kein Ziel; der Wert `par` bleibt in der Raumdatei, Solver und
## Prüfungen brauchen ihn). Ein unbekanntes Level hat ihn.
static func has_thrifty(id: String) -> bool:
	if not _thrifty_cache.has(id):
		var free := false
		for room_path in LevelManifest.load_from_file(path_for(id)).room_paths:
			if _room_is_free(room_path):
				free = true
				break
		_thrifty_cache[id] = not free
	return _thrifty_cache[id]

## Trägt die Raumdatei `# free: true` in ihrer Kopfzeile (wie PuzzleLevelData)?
static func _room_is_free(room_path: String) -> bool:
	var f := FileAccess.open(room_path, FileAccess.READ)
	if f == null:
		return false
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty():
			continue
		if not line.begins_with("#"):
			break           # die Kopfzeilen sind zu Ende
		var body := line.trim_prefix("#").strip_edges()
		var cut := body.find(":")
		if cut >= 0 and body.substr(0, cut).strip_edges() == "free":
			var value := body.substr(cut + 1).strip_edges()
			return value == "true" or value == ""
	return false

## Höchstzahl Sterne eines Levels (3, oder 2 ohne Stern „sparsam“).
static func max_stars(id: String) -> int:
	return STARS_PER_LEVEL if has_thrifty(id) else STARS_PER_LEVEL - 1

## Höchstzahl Sterne einer Welt: Möglich ist, was es gibt (Welt im Bau).
static func max_stars_world(world: int) -> int:
	var total := 0
	for id in ids_for_world(world):
		total += max_stars(id)
	return total

## Höchstzahl Sterne im ganzen Spiel (alle Level, auch die Bonuslevel).
static func max_stars_total() -> int:
	var total := 0
	for id in all_ids():
		total += max_stars(id)
	return total

## Nächstes Level auf dem Hauptpfad derselben Welt, "" nach dem Abschlusslevel.
static func next_id(id: String) -> String:
	var ids := path_ids(world_of(id))
	var i := ids.find(id)
	if i < 0 or i + 1 >= ids.size():
		return ""
	return ids[i + 1]

## Hauptpfad linear: Das erste Level, das es gibt, ist frei, danach jeweils
## nach dem vorigen vorhandenen (Lücken in den Nummern zählen nicht). Das
## Bonuslevel öffnet der geheime Ausgang der Welt.
static func is_unlocked(id: String) -> bool:
	# Lauf Playtest: Im Test-Modus ist jedes Level frei, auch die Bonuslevel.
	if GameState.test_active():
		return all_ids().has(id)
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

## Zeigt die Karte den Bonusknoten der Welt? Der Fund des geheimen Ausgangs
## (`GameState.has_secret`) bleibt, wie er ist; im Test-Modus ist der Knoten
## trotzdem da.
static func bonus_shown(world: int) -> bool:
	return GameState.test_active() or GameState.has_secret(world)

## Wo Inky auf der Karte stehen soll, wenn nichts gemerkt ist: das erste
## offene, noch nicht geschaffte Level der Welt (sonst das letzte).
static func frontier(world: int) -> String:
	var ids := path_ids(world)
	for id in ids:
		if is_unlocked(id) and not GameState.is_solved(id):
			return id
	return ids[ids.size() - 1] if not ids.is_empty() else ""
