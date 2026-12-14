class_name WorldInk
extends RefCounted

## Lauf T7, B5: Die Farben der Wechsel. Jede Welt hat eine Tintenfarbe (die
## Blende beim Wechsel, nie Schwarz) und ein Papier (der Ladebildschirm). Die
## Menüs (Titel, Einstellungen, Skins, Bildfolgen, Weltkarte) haben das Papier
## des Titels mit dem Tintenrand des Titels. Rot kommt nicht vor (heißt nur
## tödlich), Gelb auch nicht.

## Weltnummer 0 = Menü.
const MENU_BODY := Color(0.957, 0.933, 0.867)
const MENU_RIM := Color(0.215, 0.225, 0.300)
const MENU_PAPER := Color(0.957, 0.933, 0.867)

const INK := {
	1: Color(0.270, 0.300, 0.380),   # Graphitblau auf Papier
	2: Color(0.470, 0.310, 0.170),   # Siena der Schriftrolle
	3: Color(0.400, 0.500, 0.510),   # Blaugrün des gefalteten Papiers
	4: Color(0.300, 0.330, 0.430),   # Regengrau (wie der Regenvorhang)
	5: Color(0.250, 0.235, 0.240),   # Tusche des Pinsels, gebrochen
}
const PAPER := {
	1: Color(0.917, 0.906, 0.879),
	2: Color(0.760, 0.620, 0.440),
	3: Color(0.830, 0.855, 0.850),
	4: Color(0.740, 0.750, 0.760),
	5: Color(0.890, 0.873, 0.831),
}

static func ink(world: int) -> Color:
	return INK.get(world, MENU_BODY)

static func rim(world: int) -> Color:
	return INK[world].darkened(0.38) if INK.has(world) else MENU_RIM

static func paper(world: int) -> Color:
	return PAPER.get(world, MENU_PAPER)

## Die Welt, in die der Wechsel zu `path` führt (0 = Menü).
static func target_world(path: String) -> int:
	if path.ends_with("puzzle_level.tscn"):
		return from_level_path(PuzzleLevelScene.next_level_path)
	if path.ends_with("world_map.tscn"):
		if WorldMap.open_overview:
			return 0
		if not WorldMap.pending_result.is_empty():
			return LevelCatalog.world_of(str(WorldMap.pending_result["id"]))
		return clampi(int(GameState.map_pos.get("world", 1)), 1, LevelCatalog.WORLD_COUNT)
	return 0

## "res://levels/w03_05.level" -> 3, sonst 1.
static func from_level_path(path: String) -> int:
	var file := path.get_file()
	if file.length() > 3 and file.begins_with("w") and file.substr(1, 2).is_valid_int():
		return clampi(int(file.substr(1, 2)), 1, LevelCatalog.WORLD_COUNT)
	return 1
