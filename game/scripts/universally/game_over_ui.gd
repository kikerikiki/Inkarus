extends Control

@export_group("Content")
@export var motivational_sentences: Array[String] = [
	"Nicht aufgeben! Tinte trocknet, aber dein Wille nicht.",
	"Fast geschafft! Versuch es noch einmal.",
	"Jeder Klecks ist ein Schritt zum Ziel.",
	"Der Radiergummi war diesmal schneller... aber nicht nächstes Mal!",
	"Deine Geschichte ist noch nicht zu Ende geschrieben."
]
@export var level_select_scene: PackedScene 

@onready var panel: PanelContainer = $Panel
@onready var title_label = $Panel/VBoxContainer/TitleLabel
@onready var time_label = $Panel/VBoxContainer/TimeLabel
@onready var retry_button = $Panel/VBoxContainer/HBoxContainer/RetryButton
@onready var menu_button = $Panel/VBoxContainer/HBoxContainer/LevelSelectButton

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	$Panel/VBoxContainer/HBoxContainer.mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

func setup_ui(current_time: float = 0.0) -> void:
	visible = true
	move_to_front()
	await get_tree().process_frame
	
	var own_size := size
	panel.position = (own_size - panel.size) / 2
	panel.pivot_offset = panel.size / 2
	
	if motivational_sentences.size() > 0:
		title_label.text = motivational_sentences[randi() % motivational_sentences.size()]

	var world_id = GameState.selected_world_id
	var level_id = GameState.selected_level
	time_label.text = "Zeit: " + _format_time(current_time)

	panel.scale = Vector2(0.7, 0.7)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.4)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.5)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)

func _format_time(time_sec: float) -> String:
	var minutes = int(time_sec) / 60
	var seconds = int(time_sec) % 60
	return "%02d:%02d" % [minutes, seconds]

func _on_retry_pressed() -> void:
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	if level_select_scene:
		get_tree().change_scene_to_packed(level_select_scene)
	else:
		push_warning("Keine Level-Select Scene zugewiesen!")
