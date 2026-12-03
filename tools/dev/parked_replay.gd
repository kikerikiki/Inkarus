extends "res://../tools/dev/replay_all.gd"

## Die geparkten Welten (game/levels/_parked/<name>/) laufen hier weiter,
## damit sie nicht verrotten: Jeder geparkte Raum wird mit seiner gespeicherten
## Solver-Lösung (tools/dev/solutions_parked.json, erzeugt von
## tools/solver/export_solutions.py) durch die ECHTEN Spielregeln gespielt,
## genau wie replay_all.gd es für das Spiel tut. Dazu: Das geparkte Welt-Thema
## und seine Bilder lassen sich noch laden.
## Der Test blockiert nichts; sein Ergebnis gehört in den Bericht.
##   godot --headless --path game --script res://../tools/dev/parked_replay.gd

const PARKED := "res://levels/_parked"

func _solutions_path() -> String:
	return "res://../tools/dev/solutions_parked.json"

func _worlds() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(PARKED)
	if dir != null:
		for name in dir.get_directories():
			out.append(PARKED + "/" + name)
	out.sort()
	return out

func _rooms() -> Dictionary:
	var rooms: Dictionary = {}
	for world_dir in _worlds():
		var files := DirAccess.get_files_at(world_dir)
		files.sort()
		for file in files:
			if file.begins_with("w") and file.ends_with(".level"):
				_add_level(rooms, world_dir + "/" + file)
	return rooms

func _extra() -> void:
	for world_dir in _worlds():
		var theme_dir := world_dir + "/theme"
		for file in DirAccess.get_files_at(theme_dir):
			if not file.ends_with(".tres"):
				continue
			var theme := load(theme_dir + "/" + file) as WorldTheme
			if theme == null or theme.background == null:
				_fail("%s/%s: Thema oder Hintergrund lädt nicht" % [theme_dir, file])
				continue
			if theme.boss_layer != "" and load(theme.boss_layer) == null:
				_fail("%s: Boss-Ebene lädt nicht" % theme.boss_layer)
			print("Thema lädt: %s/%s" % [theme_dir, file])
