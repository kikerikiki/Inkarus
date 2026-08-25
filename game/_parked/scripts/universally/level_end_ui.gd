extends Control
class_name LevelEndUI

@export_range(0.3, 0.95, 0.01) var panel_width_percent: float = 0.75
@export_range(0.3, 0.95, 0.01) var panel_height_percent: float = 0.65

@export var next_level_scene: PackedScene
@export var level_select_scene: PackedScene

const FEEDBACK_SCENE_PATH = "res://scenes/ui/feedback_menu.tscn"
#TODO umbauen auf das hier
# get_tree().change_scene_to_file.call_deferred(final_target)
#@export_file("*.tscn") var switch_to:String = "" //

@onready var title_label: Label = $Panel/VBoxContainer/TitleLabel
@onready var time_label: Label = $Panel/VBoxContainer/TimeLabel
@onready var trophy1: CanvasItem = $Panel/VBoxContainer/TrophyRow/Trophy1
@onready var trophy2: CanvasItem = $Panel/VBoxContainer/TrophyRow/Trophy2
@onready var trophy3: CanvasItem = $Panel/VBoxContainer/TrophyRow/Trophy3
@onready var next_btn: Button = $Panel/VBoxContainer/HBoxContainer/NextButton
@onready var select_btn: Button = $Panel/VBoxContainer/HBoxContainer/LevelSelectButton
@onready var feedback_btn: Button = $Panel/VBoxContainer/HBoxContainer/FeedbackButton

@onready var panel: Control = $Panel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	next_btn.pressed.connect(_on_next)
	select_btn.pressed.connect(_on_select)
	
	feedback_btn.pressed.connect(_on_feedback_pressed)
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0

func _apply_mobile_layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size

	# Panel size in %
	var s := Vector2(vp.x * panel_width_percent, vp.y * panel_height_percent)
	panel.size = s

	# Panel exakt zentrieren (anchors center + offsets = +/- half size)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5

	panel.offset_left = -s.x * 0.5
	panel.offset_right = s.x * 0.5
	panel.offset_top = -s.y * 0.5
	panel.offset_bottom = s.y * 0.5

func open(time_sec: float, ink_used: float, echoes: int) -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	move_to_front()
	await get_tree().process_frame
	_apply_mobile_layout()

	time_label.text = "Zeit: " + _format_time(time_sec)

	var trophies := _calc_trophies(time_sec, ink_used, echoes)
	_set_trophies(trophies)

	# ✅ HIER Progress speichern + nächstes Level unlocken
	GameState.complete_level(GameState.selected_world_id, GameState.selected_level, trophies, time_sec)

	title_label.text = ["Gut gemacht!", "Stark!", "Nice one, du bist ein Löwe!"][trophies - 1]
	_pop_trophies(trophies)
	print("FINISH SAVE world=", GameState.selected_world_id, " level=", GameState.selected_level)



func _calc_trophies(time_sec: float, ink_used: float, echoes: int) -> int:
	# MVP: erstmal nur Zeit-based (später erweitern)
	# Beispiel-Schwellen:
	if time_sec <= 20.0:
		return 3
	if time_sec <= 35.0:
		return 2
	return 1

func _set_trophies(count: int) -> void:
	trophy1.visible = count >= 1
	trophy2.visible = count >= 2
	trophy3.visible = count >= 3

func _pop_trophies(count: int) -> void:
	var trophies: Array[CanvasItem] = [trophy1, trophy2, trophy3]

	for i in range(count):
		var node := trophies[i]
		if node is Control:
			var c := node as Control
			c.scale = Vector2(0.2, 0.2)

			var tw := create_tween()
			tw.tween_property(c, "scale", Vector2.ONE, 0.18)\
				.set_trans(Tween.TRANS_BACK)\
				.set_ease(Tween.EASE_OUT)

		# nur kleine "Stagger"-Pause, nicht 3.38s
		await get_tree().create_timer(0.08).timeout

func _on_next() -> void:
	get_tree().paused = false
	if next_level_scene != null:
		get_tree().change_scene_to_packed(next_level_scene)

func _on_select() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_packed(level_select_scene)

func _format_time(t: float) -> String:
	var total := int(t)
	var m := total / 60
	var s := total % 60
	return "%02d:%02d" % [m, s]

func _on_feedback_pressed() -> void:
	print("Feedback Button gedrückt!") 
	var feedback_res = load(FEEDBACK_SCENE_PATH)
	var feedback_instance = feedback_res.instantiate()
	add_child(feedback_instance)
	feedback_btn.disabled = true 
