class_name SilenceSpots
extends RefCounted

## Lauf T6, B8: die Stille an fünf Stellen. Eine Funktion (`Music.silence`):
## Die Musik blendet in 0,5 s aus und nach dem Ereignis in 0,5 s wieder ein.
## Hier steht nur, WANN es still ist. Die Level-Szene fragt nach jeder
## Zustandsänderung (`sync_board`), beim Verlassen der Szene kommt die Musik
## zurück. Alles hängt am Zustand des Rätsels, nicht an einer Animation: Ein
## Zug zurück oder ein Neustart, der das Ereignis zurücknimmt, nimmt auch die
## Stille zurück.
##
##   Welt 1  im letzten Raum des Abschlusses (die leere Seite), bis er
##           geschafft ist
##   Welt 2  im letzten Raum des Abschlusses, sobald dort Boden weggebrannt
##           ist, bis zum Ausgang (Raum geschafft)
##   Welt 3  sobald der Frosch mit `frog_uses` abgetaucht ist, und in jedem
##           Raum des Abschlusses danach, bis zum Ende der Welt (die Szene
##           endet nach dem Abschluss)
##   Welt 4  im letzten Raum (`end: dark`), wie seit Lauf T2 die Effekte
##           (`SoundBank.hush`)
##   Welt 5  im letzten Raum, bis der erste Strich liegt

## Ist es in diesem Augenblick still?
static func wanted(scene: PuzzleLevelScene) -> bool:
	if scene == null or scene.manifest == null or scene.data == null or scene.state == null:
		return false
	var s := scene.state
	if scene.data.end_dark:
		return true
	if scene.manifest.type != "boss" or not scene.manifest.id.begins_with("w"):
		return false
	var last := scene.room_index == scene.rooms.size() - 1
	match LevelCatalog.world_of(scene.manifest.id):
		1:
			return last and not s.won
		2:
			return last and not s.won and burnt(s)
		3:
			return frog_left_behind(scene)
		5:
			return last and s.strokes.is_empty()
	return false

## Welt 2: Ist in diesem Raum schon Boden weggebrannt?
static func burnt(s: PuzzleState) -> bool:
	for key: String in s.used:
		if key.ends_with("|gb"):
			return true
	return false

## Welt 3: Der Frosch ist weg. Im Raum mit `frog_uses`, sobald er abgetaucht
## ist; in jedem Raum des Abschlusses nach diesem Raum immer.
static func frog_left_behind(scene: PuzzleLevelScene) -> bool:
	var frog_room := -1
	for i in scene.rooms.size():
		if scene.rooms[i].data.frog_uses > 0:
			frog_room = i
	if frog_room < 0:
		return false
	if scene.room_index > frog_room:
		return true
	if scene.room_index < frog_room:
		return false
	for y in scene.data.rows:
		for x in scene.data.cols:
			var c := Vector2i(x, y)
			if PuzzleRules.frog_dir(scene.data.at(c)) != 0 \
					and PuzzleRules.frog_gone(scene.data, scene.state, c):
				return true
	return false

## Von der Level-Szene nach jeder Zustandsänderung gerufen.
static func update(scene: PuzzleLevelScene) -> void:
	Music.silence(wanted(scene))
