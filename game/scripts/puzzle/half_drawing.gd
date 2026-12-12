class_name HalfDrawing
extends RefCounted

## Lauf T6, A1: Welt 1 „Notizblock“. Der Zeichner ist nie zu sehen, nur seine
## halben Zeichnungen: Bleistift auf durchsichtigem Grund, über dem Papier des
## Raums und unter dem Spielfeld (LevelBackdrop, Ebene `pencil`). Je höher das
## Level, desto mehr Linien brechen ab (vier Stufen). Der letzte Raum des
## Abschlusslevels ist die leere Seite: dort liegt keine Zeichnung.
##
##   Level 1 bis 3 und Bonus   Stufe 1 (fast fertig gezeichnet)
##   Level 4 bis 6             Stufe 2
##   Level 7 bis 9             Stufe 3
##   Level 10 bis 12           Stufe 4 (die meisten Linien brechen ab)

const WORLD := 1
const DIR := "res://textures/worlds/halbe_zeichnung_%d.png"
## Die Zeichnung bewegt sich kaum mit (Tiefe wie das Papier dahinter).
const FACTOR := 0.03

## Stufe 1..4 für ein Level; 0 = keine Zeichnung (andere Welt).
static func stage_of(level_id: String) -> int:
	if not level_id.begins_with("w") or LevelCatalog.world_of(level_id) != WORLD:
		return 0
	var n := LevelCatalog.number_of(level_id)
	if n >= LevelCatalog.BONUS_NUMBER or n <= 3:
		return 1
	if n <= 6:
		return 2
	if n <= 9:
		return 3
	return 4

## Liegt im Raum `room_index` des Levels eine Zeichnung? Nicht im letzten Raum
## des Abschlusslevels (die leere Seite).
static func shown(level_id: String, room_index: int, room_count: int) -> bool:
	if stage_of(level_id) == 0:
		return false
	if LevelCatalog.number_of(level_id) == LevelCatalog.BOSS_NUMBER and room_index == room_count - 1:
		return false
	return true

static func texture(stage: int) -> Texture2D:
	return load(DIR % stage) as Texture2D
