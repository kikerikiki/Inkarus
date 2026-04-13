@tool
extends Node

signal stat_changed(stat_name: String, new_value: int)

var stats: Dictionary = {}
const SAVE_PATH := "user://stats.save"

var _dirty: bool = false

func _ready() -> void:
	if not G.is_editor_context:
		_load()

func _process(_delta: float) -> void:
	if _dirty and not G.is_editor_context:
		_save()
		_dirty = false

func get_stat(name: String) -> int:
	return int(stats.get(name, 0))

func add(name: String, amount: int = 1) -> void:
	var v := get_stat(name) + amount
	stats[name] = v
	emit_signal("stat_changed", name, v)
	_dirty = true

func set_stat(name: String, value: int) -> void:
	stats[name] = int(value)
	emit_signal("stat_changed", name, int(value))
	_dirty = true

func reset_all() -> void:
	stats.clear()
	_dirty = false
	_save()

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_var(stats)

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		stats = {}
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		stats = f.get_var()
	if typeof(stats) != TYPE_DICTIONARY:
		stats = {}
