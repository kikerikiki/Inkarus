class_name WorldInfo
extends RefCounted

## UI-Registry der Welten: Name und Sterne-Fortschritt. Spielreihenfolge und
## Unlock-Logik liegen in LevelCatalog — hier steht nur Darstellung.

const NAMES := {1: "Notizbuch", 2: "Wüste", 3: "Origami", 4: "Regen", 5: "Tuschebild"}

static func name_of(world: int) -> String:
	return NAMES.get(world, "Welt %d" % world)

## Gesammelte Sterne / maximal mögliche Sterne einer Welt. Möglich ist, was
## es gibt: In einer Welt im Bau zählen nur die vorhandenen Level.
static func stars_of(world: int) -> Vector2i:
	var got := 0
	for id in LevelCatalog.ids_for_world(world):
		got += GameState.get_stars(id)
	return Vector2i(got, LevelCatalog.max_stars_world(world))
