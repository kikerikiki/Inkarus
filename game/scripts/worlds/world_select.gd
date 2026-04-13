extends Control

@export var world_level_select_scenes: Array[PackedScene]

@onready var cards: HBoxContainer = $Cards

func _ready() -> void:
	for c in cards.get_children():
		if c is WorldCard:
			c.world_selected.connect(_on_world_selected)
			c.locked = not _is_world_unlocked(c.world_id)
			c.trophy_count = _get_world_trophies(c.world_id)
			c.refresh()

func _is_world_unlocked(world_id: int) -> bool:
	if world_id == 1:
		return true
	var prev_wk := str(world_id - 1)
	if not GameState.progress.has(prev_wk):
		return false
	var world_data: Dictionary = GameState.progress[prev_wk]
	for lk in world_data.keys():
		var entry: Dictionary = world_data[lk]
		if float(entry.get("best_time", -1.0)) >= 0.0:
			return true
	return false

func _get_world_trophies(world_id: int) -> int:
	var wk := str(world_id)
	if not GameState.progress.has(wk):
		return 0
	var world_data: Dictionary = GameState.progress[wk]
	var total := 0
	for lk in world_data.keys():
		total += int(world_data[lk].get("trophies", 0))
	return total

func _on_world_selected(world_id: int) -> void:
	if world_id < 1 or world_id - 1 >= world_level_select_scenes.size():
		push_warning("No LevelSelect scene for world_id: %d" % world_id)
		return
	var scene := world_level_select_scenes[world_id - 1]
	if scene == null:
		push_warning("LevelSelect scene is null for world_id: %d" % world_id)
		return
	get_tree().change_scene_to_packed(scene)
