extends SceneTree

## Spielt die vom Python-Solver exportierten Lösungen (tools/dev/solutions.json)
## für JEDEN Raum des Spiels durch die ECHTEN Spielregeln (PuzzleRules):
##   Hauptlösung  — Sieg über 'E' mit peak == par
##   Tropfen      — Sieg über 'E' mit eingesammeltem Tropfen
##   geheim       — Sieg über 'X'
## Damit ist für jeden ausgelieferten Raum belegt: Das Spiel akzeptiert die
## Solver-Lösung 1:1. Exit 0 nur, wenn Katalog und Lösungen deckungsgleich sind.
##   godot --headless --path game --script res://../tools/dev/replay_all.gd

const LevelData := preload("res://scripts/puzzle/puzzle_level_data.gd")
const Rules := preload("res://scripts/puzzle/puzzle_rules.gd")

var failures := 0

## Woher die Lösungen kommen und welche Räume gespielt werden. parked_replay.gd
## erbt von hier und spielt stattdessen die geparkten Welten.
func _solutions_path() -> String:
	return "res://../tools/dev/solutions.json"

## Raum-ID -> Pfad für alle Räume, die gespielt werden.
func _rooms() -> Dictionary:
	var catalog_script: GDScript = load("res://scripts/puzzle/level_catalog.gd")
	var rooms: Dictionary = {}
	for id: String in catalog_script.all_ids():
		_add_level(rooms, catalog_script.path_for(id))
	return rooms

func _add_level(rooms: Dictionary, path: String) -> void:
	var manifest_script: GDScript = load("res://scripts/puzzle/level_manifest.gd")
	var m = manifest_script.load_from_file(path)
	if m.error != "":
		_fail("%s: %s" % [m.id, m.error])
		return
	for i in m.room_ids.size():
		rooms[m.room_ids[i]] = m.room_paths[i]

## Zusätzliche Prüfungen nach dem Nachspielen.
func _extra() -> void:
	pass

func _init() -> void:
	_run()

func _fail(msg: String) -> void:
	print("FAIL ", msg)
	failures += 1

func _play(data: PuzzleLevelData, actions: Array) -> PuzzleState:
	var s := Rules.initial_state(data)
	for action: Array in actions:
		var ev: Array = []
		match action[0]:
			"m": ev = Rules.apply_move(data, s, int(action[1]))
			"c": ev = Rules.apply_climb(data, s, int(action[1]))
			"t": ev = Rules.apply_throw(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
			"s": ev = Rules.apply_suck(data, s, Vector2i(int(action[1][0]), int(action[1][1])))
		if ev.is_empty() or s.dead:
			return null
	return s

func _run() -> void:
	await process_frame  # Autoloads müssen existieren, bevor der Katalog lädt.
	var f := FileAccess.open(_solutions_path(), FileAccess.READ)
	var solutions: Dictionary = JSON.parse_string(f.get_as_text())
	var rooms := _rooms()  # Raum-ID -> Pfad
	for room_id: String in rooms:
		if not solutions.has(room_id):
			_fail("%s: Solver-Lösung fehlt" % room_id)
	var played := 0
	var ids: Array = rooms.keys()
	ids.sort()
	for room_id: String in ids:
		if not solutions.has(room_id):
			continue
		var entry: Dictionary = solutions[room_id]
		var data := LevelData.load_from_file(rooms[room_id])
		if data.error != "":
			_fail("%s: %s" % [room_id, data.error])
			continue
		played += 1
		var s := _play(data, entry["actions"])
		if s == null:
			_fail("%s: Lösung abgelehnt oder tödlich" % room_id)
		elif not s.won or (s.player != data.exit_cell and not data.end_dark):  # end: dark hat keinen Ausgang (Lauf T2)
			_fail("%s: Lösung endet nicht am Ausgang" % room_id)
		elif s.peak != int(entry["par"]) or s.peak != data.par:
			_fail("%s: peak %d != par %d (Header %d)" % [room_id, s.peak, entry["par"], data.par])
		if (data.drop_cell.x >= 0) != entry.has("drop_actions"):
			_fail("%s: Tropfen-Lösung fehlt oder ist überzählig" % room_id)
		elif entry.has("drop_actions"):
			var sd := _play(data, entry["drop_actions"])
			if sd == null or not sd.won or not sd.drop or sd.player != data.exit_cell:
				_fail("%s: Tropfen-Lösung sammelt den Tropfen nicht ein" % room_id)
			elif sd.peak > Rules.budget_of(data, sd):
				_fail("%s: Tropfen-Lösung braucht mehr Tinte als der Raum hat" % room_id)
		if (data.secret_cell.x >= 0) != entry.has("secret_actions"):
			_fail("%s: Lösung für den geheimen Ausgang fehlt oder ist überzählig" % room_id)
		elif entry.has("secret_actions"):
			var sx := _play(data, entry["secret_actions"])
			if sx == null or not sx.won or sx.player != data.secret_cell:
				_fail("%s: Lösung erreicht den geheimen Ausgang nicht" % room_id)
	_extra()
	print("== %d Räume gespielt, %d Fehler ==" % [played, failures])
	quit(1 if failures > 0 or played == 0 else 0)
