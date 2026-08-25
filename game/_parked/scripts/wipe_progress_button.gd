extends Button

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	print("WIPE PROGRESS TEST")

	GameState.progress = {}
	GameState.ensure_level_unlocked(0, 1)
	GameState.save_progress()

	get_tree().reload_current_scene()


func _on_wipe_achievements_pressed() -> void:
	Achievements.reset_all()
	Stats.reset_all()
