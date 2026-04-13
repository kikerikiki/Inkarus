extends CanvasLayer

@onready var ink_bar: TextureProgressBar = $MarginContainer/InkBarFrame/MarginContainer/InkBar
@onready var echo_label: Label = $MarginContainer/InkBarFrame/EchoLabel
var value_tween: Tween
var _tween_target: float = -1.0

@onready var ach_popup: AchievementPopup = $MarginContainer/AchievementPopup

@onready var mobile_overlay: Control        = $MobileOverlay
@onready var joystick_holder: Control       = $MobileOverlay/JoystickHolder
@onready var virtual_joystick: Control      = $MobileOverlay/JoystickHolder/VirtualJoystick
@onready var spawn_holder: Control          = $MobileOverlay/SpawnHolder
@onready var spawn_button: TouchScreenButton = $MobileOverlay/SpawnHolder/SpawnButton
@onready var restart_btn: Button            = $MobileOverlay/RestartButton

func _ready() -> void:
	_setup_mobile_controls()
	mobile_overlay.visible = OS.has_feature("mobile")

	Achievements.achievement_unlocked.connect(_on_ach_unlocked)
	if ink_bar == null:
		push_warning("InkBar node not found in HUD!")
		return

	ink_bar.min_value = 0
	ink_bar.max_value = 100
	ink_bar.value = ink_bar.max_value

func _setup_mobile_controls() -> void:
	# Restart symbol drawn via Label overlay since Button text clips oddly at small sizes
	var lbl := Label.new()
	lbl.text = "\u21BA"
	lbl.add_theme_font_size_override("font_size", 40)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0, 1))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restart_btn.add_child(lbl)

	restart_btn.pressed.connect(_on_restart_pressed)

	apply_mobile_positions()

func apply_mobile_positions() -> void:
	var positions := MobileLayout.load_positions()
	var scales   := MobileLayout.load_scales()
	var screen   := get_viewport().get_visible_rect().size

	# Joystick — resize holder AND the joystick scene inside it
	var js: Vector2 = MobileLayout.BASE_SIZES["joystick"] * float(scales["joystick"])
	joystick_holder.custom_minimum_size = js
	joystick_holder.size = js
	virtual_joystick.position = Vector2.ZERO
	virtual_joystick.size = js
	joystick_holder.position = screen * Vector2(positions["joystick"]) - js * 0.5

	# Spawn button — resize holder and scale the TouchScreenButton proportionally
	var ss: Vector2 = MobileLayout.BASE_SIZES["spawn"] * float(scales["spawn"])
	spawn_holder.custom_minimum_size = ss
	spawn_holder.size = ss
	var spawn_scale: float = float(scales["spawn"])
	spawn_button.scale = Vector2(spawn_scale, spawn_scale)
	spawn_holder.position = screen * Vector2(positions["spawn"]) - ss * 0.5

	# Restart button — Button auto-sizes to custom_minimum_size, also set size directly
	var rs: Vector2 = MobileLayout.BASE_SIZES["restart"] * float(scales["restart"])
	restart_btn.custom_minimum_size = rs
	restart_btn.size = rs
	restart_btn.position = screen * Vector2(positions["restart"]) - rs * 0.5

func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()

func set_ink(value: float, maxv: float, duration := 0.35) -> void:
	if ink_bar == null:
		push_warning("InkBar node not found in HUD!")
		return
	ink_bar.max_value = maxv
	set_bar_value_smooth(value, duration)
	if echo_label and Ink.ink_per_echo > 0.0:
		echo_label.text = str(int(value / Ink.ink_per_echo))

func set_bar_value_smooth(target: float, duration := 0.35) -> void:
	if ink_bar == null:
		return
	target = clamp(target, ink_bar.min_value, ink_bar.max_value)
	if abs(target - _tween_target) < 0.5 and value_tween != null and value_tween.is_running():
		return
	_tween_target = target
	if value_tween != null and value_tween.is_running():
		value_tween.kill()
	value_tween = create_tween()
	value_tween.tween_property(ink_bar, "value", target, duration) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_OUT)

func _on_ach_unlocked(id: String) -> void:
	var d := Achievements.get_def(id)
	if d.is_empty():
		return
	ach_popup.show_achievement(d["title"], d["desc"], d["icon_path"])
