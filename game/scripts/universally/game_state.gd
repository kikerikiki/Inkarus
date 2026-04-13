extends Node

const SAVE_PATH := "user://progress.save"

var selected_world_id: int = 1
var selected_level: int = 1

# progress["1"]["1"] = {"unlocked": true, "trophies": 2, "best_time": 31.2}
var progress: Dictionary = {}

func _ready() -> void:
	load_progress()
	ensure_level_unlocked(1, 1) # Level 1 immer frei

func _wkey(world_id: int) -> String:
	return str(world_id)

func _lkey(level_id: int) -> String:
	return str(level_id)

func ensure_level_unlocked(world_id: int, level_id: int) -> void:
	var wk := _wkey(world_id)
	var lk := _lkey(level_id)

	if not progress.has(wk):
		progress[wk] = {}

	var world: Dictionary = progress[wk] as Dictionary

	if not world.has(lk):
		world[lk] = {"unlocked": true, "trophies": 0, "best_time": -1.0}
	else:
		var entry: Dictionary = world[lk] as Dictionary
		entry["unlocked"] = true

func is_unlocked(world_id: int, level_id: int) -> bool:
	if level_id == 1:
		return true
	var wk := _wkey(world_id)
	var lk := _lkey(level_id)

	if not progress.has(wk):
		return false
	var world: Dictionary = progress[wk] as Dictionary
	if not world.has(lk):
		return false
	var entry: Dictionary = world[lk] as Dictionary
	return bool(entry.get("unlocked", false))

func get_trophies(world_id: int, level_id: int) -> int:
	var wk := _wkey(world_id)
	var lk := _lkey(level_id)

	if not progress.has(wk):
		return 0
	var world: Dictionary = progress[wk] as Dictionary
	if not world.has(lk):
		return 0
	var entry: Dictionary = world[lk] as Dictionary
	return int(entry.get("trophies", 0))

func get_best_time(world_id: int, level_id: int) -> float:
	var wk := _wkey(world_id)
	var lk := _lkey(level_id)

	if not progress.has(wk):
		return -1.0
	var world: Dictionary = progress[wk] as Dictionary
	if not world.has(lk):
		return -1.0
	var entry: Dictionary = world[lk] as Dictionary
	return float(entry.get("best_time", -1.0))

func complete_level(world_id: int, level_id: int, trophies: int, time_sec: float) -> void:
	ensure_level_unlocked(world_id, level_id)

	var wk := _wkey(world_id)
	var lk := _lkey(level_id)

	var world: Dictionary = progress[wk] as Dictionary
	var entry: Dictionary = world[lk] as Dictionary

	# best trophies
	var old_t: int = int(entry.get("trophies", 0))
	if trophies > old_t:
		entry["trophies"] = trophies

	# best time
	var old_time: float = float(entry.get("best_time", -1.0))
	if old_time < 0.0 or time_sec < old_time:
		entry["best_time"] = time_sec

	# nächstes level freischalten
	ensure_level_unlocked(world_id, level_id + 1)

	save_progress()
	Stats.set_stat("trophies_total", get_total_trophies())

func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Could not open save file for writing: " + SAVE_PATH)
		return
	f.store_string(JSON.stringify(progress))

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		progress = {}
		return

	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		progress = {}
		return

	var txt := f.get_as_text()
	var parsed: Variant = JSON.parse_string(txt)

	if typeof(parsed) == TYPE_DICTIONARY:
		progress = parsed as Dictionary
	else:
		progress = {}
		
func get_total_trophies() -> int:
	var total := 0
	for wk in progress.keys():
		var world: Dictionary = progress[wk]
		for lk in world.keys():
			var entry: Dictionary = world[lk]
			total += int(entry.get("trophies", 0))
	return total
