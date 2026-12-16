class_name WorldInfo
extends RefCounted

## UI-Registry der Welten: Name und Sterne-Fortschritt. Spielreihenfolge und
## Unlock-Logik liegen in LevelCatalog — hier steht nur Darstellung.

## Lauf N3: Namen stehen in der Übersetzung (WORLD_1 ... WORLD_5).
const WORLD_KEYS := {1: "WORLD_1", 2: "WORLD_2", 3: "WORLD_3", 4: "WORLD_4", 5: "WORLD_5"}

static func name_of(world: int) -> String:
	if WORLD_KEYS.has(world):
		return Lang.t(WORLD_KEYS[world])
	return Lang.t("WORLD_N") % world

## Gesammelte Sterne / maximal mögliche Sterne einer Welt. Möglich ist, was
## es gibt: In einer Welt im Bau zählen nur die vorhandenen Level.
static func stars_of(world: int) -> Vector2i:
	var got := 0
	for id in LevelCatalog.ids_for_world(world):
		got += GameState.get_stars(id)
	return Vector2i(got, LevelCatalog.max_stars_world(world))
