class_name WorldInfo
extends RefCounted

## UI-Registry der Welten: Name, Kartenbild, Fortschritt. Die Spielreihenfolge
## und Unlock-Logik bleiben in LevelCatalog — hier steht nur Darstellung.
##
## Welt 2 hat kein eigenes Kartenbild (steht in docs/ART_INVENTORY.md unter
## "Fehlt") — levelbutton.png ist der dokumentierte Behelf.

# Runde-3-Weltordnung (Lauf C definiert die Stile, Lauf D füllt die Level;
# die heutigen w2-Level tragen bis dahin den Wüsten-Stil).
const NAMES := {1: "Notizbuch", 2: "Wüste", 3: "Schreibtisch", 4: "Maschine", 5: "Leuchtturm"}

const CARDS := {1: "res://textures/other/NotebookTrials.png"}
const FALLBACK_CARD := "res://textures/other_elements/levelbutton.png"

static func name_of(world: int) -> String:
	return NAMES.get(world, "Welt %d" % world)

static func card_of(world: int) -> Texture2D:
	var path: String = CARDS.get(world, FALLBACK_CARD)
	if not ResourceLoader.exists(path):
		path = FALLBACK_CARD
	return load(path) as Texture2D

## Gesammelte Sterne / maximal mögliche Sterne einer Welt.
static func stars_of(world: int) -> Vector2i:
	var got := 0
	var ids := LevelCatalog.ids_for_world(world)
	for id in ids:
		got += GameState.get_stars(id)
	return Vector2i(got, ids.size() * 3)

## Eine Welt gilt als offen, wenn ihr erstes Level spielbar ist.
## (Aktuelle Unlock-Regel: erstes Level jeder Welt ist frei — es gibt also
## noch keine gesperrten Welten. Die Abdunkel-Darstellung existiert trotzdem
## und greift, sobald Lauf B die Regel verschärft.)
static func is_unlocked(world: int) -> bool:
	var ids := LevelCatalog.ids_for_world(world)
	return not ids.is_empty() and LevelCatalog.is_unlocked(ids[0])
