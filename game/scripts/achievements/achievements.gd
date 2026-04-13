extends Node

signal achievement_unlocked(id: String)

const SAVE_PATH := "user://achievements.save"

var unlocked: Dictionary = {}

var defs := [
	{"id":"spawn_1_echoes", "title":"Ink Apprentice", "desc":"Spawn 10 Echos", "stat":"echo_spawned", "need":1, "icon_path": "res://textures/achievements/inkknightAchievementTest5.png" },
	{"id":"spawn_100_echoes", "title":"Ink Conjurer 1", "desc":"Spawn 100 Echos", "stat":"echo_spawned", "need":100, "icon_path": "res://textures/achievements/inkknightAchievementTest4.png" },
	{"id":"spawn_1000_echoes", "title":"Ink Conjurer 2", "desc" :"Spawn 1000 Echos", "stat":"echo_spawned", "need":1000,  "icon_path": "res://textures/achievements/inkknightAchievementTest3.png"},
	{"id":"jump_5", "title":"Boing!", "desc":"Jump 50x", "stat":"jumps", "need":5,  "icon_path": "res://textures/achievements/inkknightAchievementTTest2.png"},
	{"id":"trophies_10", "title":"Collector", "desc":"Have 10 trophies total", "stat":"trophies_total", "need":10, "icon_path": "res://textures/achievements/inkknightAchievementTest.png"},
]

var _defs_by_stat: Dictionary = {}

func _ready() -> void:
	_load()
	for d in defs:
		var s: String = d["stat"]
		if not _defs_by_stat.has(s):
			_defs_by_stat[s] = []
		_defs_by_stat[s].append(d)
	Stats.stat_changed.connect(_on_stat_changed)
	for d in defs:
		_check_def(d)

func is_unlocked(id: String) -> bool:
	return bool(unlocked.get(id, false))

func _on_stat_changed(_name: String, _value: int) -> void:
	for d in _defs_by_stat.get(_name, []):
		_check_def(d)

func _check_def(d: Dictionary) -> void:
	var id = d["id"]
	if is_unlocked(id):
		return

	var stat_name = d["stat"]
	var need := int(d["need"])
	var have := Stats.get_stat(stat_name)

	if have >= need:
		unlocked[id] = true
		_save()
		emit_signal("achievement_unlocked", id)

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_var(unlocked)

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		unlocked = {}
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		unlocked = f.get_var()
	if typeof(unlocked) != TYPE_DICTIONARY:
		unlocked = {}
		
func get_def(id: String) -> Dictionary:
	for d in defs:
		if d.get("id","") == id:
			return d
	return {}

func get_all_defs() -> Array:
	return defs
	
func reset_all() -> void:
	unlocked.clear()
	_save()
	print("All achievements reset")
