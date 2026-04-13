extends Control
class_name SettingsMenu

const SETTINGS_PATH := "user://input_settings.cfg"

# ── Key Bindings ─────────────────────────────────────────────────────────────

const REBINDABLE_ACTIONS: Array[String] = [
	"jump", "move_left", "move_right", "spawn_echo", "quick_restart"
]

const ACTION_LABELS: Dictionary = {
	"jump":          "Jump",
	"move_left":     "Move Left",
	"move_right":    "Move Right",
	"spawn_echo":    "Spawn Echo",
	"quick_restart": "Quick Restart",
}

var listening_for: String = ""
var rebind_buttons: Dictionary = {}

# ── Mobile Layout ─────────────────────────────────────────────────────────────

const PREVIEW_SIZE := Vector2(538, 302)

# Base chip sizes in the preview at scale 1.0
const CHIP_BASE_SIZES := {
	"joystick": Vector2(70, 70),
	"spawn":    Vector2(56, 56),
	"restart":  Vector2(56, 56),
}

var mobile_positions: Dictionary = {}
var mobile_scales: Dictionary = {}
var mobile_chips: Dictionary = {}
var chip_nubs: Dictionary = {}        # joystick inner nub reference for rescaling
var dragging: Dictionary = {}
var drag_offsets: Dictionary = {}
var scale_pct_labels: Dictionary = {} # the "120%" labels next to sliders

# ── Node refs ─────────────────────────────────────────────────────────────────

@onready var controls_section: VBoxContainer = $Panel/MarginContainer/ScrollContainer/VBoxContainer/ControlsSection
@onready var bindings_container: VBoxContainer = $Panel/MarginContainer/ScrollContainer/VBoxContainer/ControlsSection/BindingsContainer
@onready var back_button: Button = $Panel/MarginContainer/ScrollContainer/VBoxContainer/Footer/BackButton
@onready var preview_container: Control   = $Panel/MarginContainer/ScrollContainer/VBoxContainer/MobileSection/PreviewContainer
@onready var sliders_container: VBoxContainer = $Panel/MarginContainer/ScrollContainer/VBoxContainer/MobileSection/SlidersContainer
@onready var save_button: Button          = $Panel/MarginContainer/ScrollContainer/VBoxContainer/MobileSection/ButtonRow/SaveButton
@onready var reset_button: Button         = $Panel/MarginContainer/ScrollContainer/VBoxContainer/MobileSection/ButtonRow/ResetButton

# ── Ready ─────────────────────────────────────────────────────────────────────

func _ready() -> void:
	var is_desktop := OS.get_name() in ["Windows", "macOS", "Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]
	controls_section.visible = is_desktop

	if is_desktop:
		_build_rebind_rows()
		_refresh_button_labels()

	_build_mobile_section()

	back_button.pressed.connect(_on_back_pressed)
	save_button.pressed.connect(_on_save_layout_pressed)
	reset_button.pressed.connect(_on_reset_layout_pressed)

	modulate.a = 0.0
	var panel := $Panel as Control
	panel.pivot_offset = Vector2(380, 340)
	panel.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ── Key Binding Rows ──────────────────────────────────────────────────────────

func _build_rebind_rows() -> void:
	var row_style_a := StyleBoxFlat.new()
	row_style_a.bg_color = Color(0.14, 0.10, 0.22, 0.55)
	row_style_a.corner_radius_top_left     = 8
	row_style_a.corner_radius_top_right    = 8
	row_style_a.corner_radius_bottom_right = 8
	row_style_a.corner_radius_bottom_left  = 8
	row_style_a.content_margin_left   = 14.0
	row_style_a.content_margin_right  = 14.0
	row_style_a.content_margin_top    = 8.0
	row_style_a.content_margin_bottom = 8.0

	var row_style_b := StyleBoxFlat.new()
	row_style_b.bg_color = Color(0.10, 0.07, 0.18, 0.35)
	row_style_b.corner_radius_top_left     = 8
	row_style_b.corner_radius_top_right    = 8
	row_style_b.corner_radius_bottom_right = 8
	row_style_b.corner_radius_bottom_left  = 8
	row_style_b.content_margin_left   = 14.0
	row_style_b.content_margin_right  = 14.0
	row_style_b.content_margin_top    = 8.0
	row_style_b.content_margin_bottom = 8.0

	var i := 0
	for action in REBINDABLE_ACTIONS:
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", row_style_a if i % 2 == 0 else row_style_b)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)

		var lbl := Label.new()
		lbl.text = ACTION_LABELS.get(action, action)
		lbl.custom_minimum_size = Vector2(190, 0)
		lbl.size_flags_horizontal = Control.SIZE_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(0.90, 0.86, 1, 1))
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(165, 40)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		btn.theme_type_variation = &"InkMenuButton"
		btn.pressed.connect(_start_rebind.bind(action))
		rebind_buttons[action] = btn
		row.add_child(btn)

		row_panel.add_child(row)
		bindings_container.add_child(row_panel)
		i += 1

func _refresh_button_labels() -> void:
	for action in REBINDABLE_ACTIONS:
		if not rebind_buttons.has(action):
			continue
		var btn: Button = rebind_buttons[action]
		if listening_for == action:
			btn.text = "< Press a Key... >"
		elif not InputMap.has_action(action):
			btn.text = "---"
		else:
			var events := InputMap.action_get_events(action)
			if events.size() > 0 and events[0] is InputEventKey:
				btn.text = OS.get_keycode_string((events[0] as InputEventKey).physical_keycode)
			else:
				btn.text = "---"

func _start_rebind(action: String) -> void:
	listening_for = action
	_refresh_button_labels()

func _input(event: InputEvent) -> void:
	if listening_for.is_empty() or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.is_echo():
		return
	if key_event.physical_keycode == KEY_ESCAPE:
		listening_for = ""
		_refresh_button_labels()
		accept_event()
		return
	_apply_rebind(listening_for, key_event)
	listening_for = ""
	_refresh_button_labels()
	save_bindings()
	accept_event()

func _apply_rebind(action: String, event: InputEventKey) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	var new_event := InputEventKey.new()
	new_event.physical_keycode = event.physical_keycode
	InputMap.action_add_event(action, new_event)

func save_bindings() -> void:
	var config := ConfigFile.new()
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var events := InputMap.action_get_events(action)
		if events.size() > 0 and events[0] is InputEventKey:
			config.set_value("bindings", action, (events[0] as InputEventKey).physical_keycode)
	config.save(SETTINGS_PATH)

static func load_saved_bindings() -> void:
	var config := ConfigFile.new()
	if config.load("user://input_settings.cfg") != OK:
		return
	for action in ["jump", "move_left", "move_right", "spawn_echo", "quick_restart"]:
		if not config.has_section_key("bindings", action) or not InputMap.has_action(action):
			continue
		var keycode: int = config.get_value("bindings", action)
		InputMap.action_erase_events(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		InputMap.action_add_event(action, ev)

# ── Mobile Layout Section ─────────────────────────────────────────────────────

func _build_mobile_section() -> void:
	mobile_positions = MobileLayout.load_positions()
	mobile_scales    = MobileLayout.load_scales()

	for key in ["joystick", "spawn", "restart"]:
		var chip := _make_chip(key)
		preview_container.add_child(chip)
		mobile_chips[key] = chip
		dragging[key] = false

	_refresh_chip_positions()
	_build_size_sliders()

# ── Each chip matches the real in-game button appearance ─────────────────────

func _make_chip(key: String) -> Control:
	var chip := Control.new()
	var sz: Vector2 = CHIP_BASE_SIZES[key] * mobile_scales.get(key, 1.0)
	chip.custom_minimum_size = sz
	chip.size = sz                 # must be set explicitly so hit area is non-zero
	chip.mouse_filter = Control.MOUSE_FILTER_STOP

	match key:
		"joystick": _build_joystick_visual(chip)
		"spawn":    _build_spawn_visual(chip)
		"restart":  _build_restart_visual(chip)

	chip.gui_input.connect(_on_chip_input.bind(key, chip))
	return chip

func _build_joystick_visual(chip: Control) -> void:
	# Outer ring
	var outer := Panel.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var outer_style := StyleBoxFlat.new()
	outer_style.bg_color = Color(0.22, 0.22, 0.28, 0.75)
	outer_style.border_width_left   = 3
	outer_style.border_width_top    = 3
	outer_style.border_width_right  = 3
	outer_style.border_width_bottom = 3
	outer_style.border_color = Color(0.65, 0.65, 0.72, 0.6)
	outer_style.corner_radius_top_left     = 40
	outer_style.corner_radius_top_right    = 40
	outer_style.corner_radius_bottom_right = 40
	outer_style.corner_radius_bottom_left  = 40
	outer.add_theme_stylebox_override("panel", outer_style)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(outer)
	# Inner nub
	var nub := Panel.new()
	nub.custom_minimum_size = Vector2(28, 28)
	nub.size = Vector2(28, 28)
	nub.position = (CHIP_BASE_SIZES["joystick"] - Vector2(28, 28)) * 0.5
	var nub_style := StyleBoxFlat.new()
	nub_style.bg_color = Color(0.75, 0.75, 0.82, 0.95)
	nub_style.corner_radius_top_left     = 14
	nub_style.corner_radius_top_right    = 14
	nub_style.corner_radius_bottom_right = 14
	nub_style.corner_radius_bottom_left  = 14
	nub.add_theme_stylebox_override("panel", nub_style)
	nub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(nub)
	chip_nubs["joystick"] = nub

func _build_spawn_visual(chip: Control) -> void:
	# Mirror the EchoSpawnButton texture used in-game
	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.texture = load("res://textures/ui/EchoSpawnButton.png")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(tex)

func _build_restart_visual(chip: Control) -> void:
	# Mirror the HUD restart button: dark circle, purple border, ↺ symbol
	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.14, 0.82)
	style.border_width_left   = 3
	style.border_width_top    = 3
	style.border_width_right  = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.42, 0.32, 0.65, 0.9)
	style.corner_radius_top_left     = 40
	style.corner_radius_top_right    = 40
	style.corner_radius_bottom_right = 40
	style.corner_radius_bottom_left  = 40
	bg.add_theme_stylebox_override("panel", style)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(bg)
	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.text = "\u21BA"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 34)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.75, 1.0, 1))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(lbl)

# ── Size sliders ─────────────────────────────────────────────────────────────

const SLIDER_LABELS := {"joystick": "Joystick", "spawn": "Spawn Echo", "restart": "Restart"}

func _build_size_sliders() -> void:
	# Styled track and fill shared across all sliders
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.12, 0.09, 0.20, 1)
	track_style.corner_radius_top_left     = 5
	track_style.corner_radius_top_right    = 5
	track_style.corner_radius_bottom_right = 5
	track_style.corner_radius_bottom_left  = 5
	track_style.content_margin_top    = 7.0
	track_style.content_margin_bottom = 7.0

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.50, 0.35, 0.85, 1)
	fill_style.corner_radius_top_left     = 5
	fill_style.corner_radius_top_right    = 5
	fill_style.corner_radius_bottom_right = 5
	fill_style.corner_radius_bottom_left  = 5
	fill_style.content_margin_top    = 7.0
	fill_style.content_margin_bottom = 7.0

	for key in ["joystick", "spawn", "restart"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var name_lbl := Label.new()
		name_lbl.text = SLIDER_LABELS[key]
		name_lbl.custom_minimum_size = Vector2(82, 36)
		name_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		name_lbl.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 1, 1))
		row.add_child(name_lbl)

		var slider := HSlider.new()
		slider.min_value = 0.4
		slider.max_value = 2.0
		slider.step = 0.0          # continuous — no snapping
		slider.value = float(mobile_scales.get(key, 1.0))
		slider.size_flags_horizontal = Control.SIZE_FILL | Control.SIZE_EXPAND
		slider.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(260, 24)
		slider.add_theme_stylebox_override("slider",       track_style)
		slider.add_theme_stylebox_override("grabber_area", fill_style)
		slider.add_theme_constant_override("grabber_offset", 0)
		slider.add_theme_constant_override("center_grabber", 1)
		row.add_child(slider)

		var pct_lbl := Label.new()
		pct_lbl.custom_minimum_size = Vector2(44, 0)
		pct_lbl.text = str(int(slider.value * 100)) + "%"
		pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pct_lbl.size_flags_vertical  = Control.SIZE_SHRINK_CENTER
		pct_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		pct_lbl.add_theme_font_size_override("font_size", 14)
		pct_lbl.add_theme_color_override("font_color", Color(0.75, 0.68, 0.95, 1))
		scale_pct_labels[key] = pct_lbl
		row.add_child(pct_lbl)

		# Per-row reset button
		var reset_btn := Button.new()
		reset_btn.text = "\u21BA"
		reset_btn.custom_minimum_size = Vector2(32, 32)
		reset_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		reset_btn.theme_type_variation = &"InkMenuButton"
		reset_btn.tooltip_text = "Reset to 100%"
		reset_btn.pressed.connect(_reset_single_slider.bind(key, slider))
		row.add_child(reset_btn)

		slider.value_changed.connect(_on_scale_changed.bind(key))
		sliders_container.add_child(row)

func _on_scale_changed(value: float, key: String) -> void:
	mobile_scales[key] = value

	if scale_pct_labels.has(key):
		scale_pct_labels[key].text = str(int(value * 100)) + "%"

	var chip: Control = mobile_chips[key]
	var new_size: Vector2 = CHIP_BASE_SIZES[key] * value
	chip.custom_minimum_size = new_size
	chip.size = new_size

	if key == "joystick" and chip_nubs.has("joystick"):
		var nub: Panel = chip_nubs["joystick"]
		var nub_size: Vector2 = Vector2(28, 28) * value
		nub.custom_minimum_size = nub_size
		nub.size = nub_size
		nub.position = (new_size - nub_size) * 0.5

	# Only reposition this one chip — avoids touching the others every tick
	var norm: Vector2 = mobile_positions.get(key, MobileLayout.DEFAULTS[key])
	var pos: Vector2  = PREVIEW_SIZE * norm - chip.size * 0.5
	pos.x = clamp(pos.x, 0.0, PREVIEW_SIZE.x - chip.size.x)
	pos.y = clamp(pos.y, 0.0, PREVIEW_SIZE.y - chip.size.y)
	chip.position = pos

func _reset_single_slider(key: String, slider: HSlider) -> void:
	slider.value = 1.0  # triggers _on_scale_changed automatically

# ── Drag logic ────────────────────────────────────────────────────────────────

func _on_chip_input(event: InputEvent, key: String, chip: Control) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			dragging[key] = true
			drag_offsets[key] = mb.position   # click point local to chip
		else:
			dragging[key] = false
			var center := chip.position + chip.size * 0.5
			mobile_positions[key] = center / PREVIEW_SIZE

	elif event is InputEventMouseMotion and dragging.get(key, false):
		# Absolute position from preview origin minus the click offset — reliable even at speed
		var mouse_local := preview_container.get_local_mouse_position()
		var new_pos: Vector2 = mouse_local - drag_offsets.get(key, chip.size * 0.5)
		new_pos.x = clamp(new_pos.x, 0.0, PREVIEW_SIZE.x - chip.size.x)
		new_pos.y = clamp(new_pos.y, 0.0, PREVIEW_SIZE.y - chip.size.y)
		chip.position = new_pos

func _refresh_chip_positions() -> void:
	for key in mobile_chips.keys():
		var chip: Control = mobile_chips[key]
		var norm: Vector2 = mobile_positions.get(key, MobileLayout.DEFAULTS[key])
		var pos := PREVIEW_SIZE * norm - chip.size * 0.5
		pos.x = clamp(pos.x, 0.0, PREVIEW_SIZE.x - chip.size.x)
		pos.y = clamp(pos.y, 0.0, PREVIEW_SIZE.y - chip.size.y)
		chip.position = pos

func _on_save_layout_pressed() -> void:
	MobileLayout.save_all(mobile_positions, mobile_scales)
	var original_text := save_button.text
	save_button.text = "Saved!  ✓"
	var tw := save_button.create_tween()
	tw.tween_property(save_button, "modulate", Color(0.7, 1.0, 0.75, 1), 0.12)
	tw.tween_property(save_button, "modulate", Color.WHITE, 0.35)
	await get_tree().create_timer(1.4).timeout
	if is_instance_valid(save_button):
		save_button.text = original_text

func _on_reset_layout_pressed() -> void:
	mobile_positions = MobileLayout.DEFAULTS.duplicate()

	# Setting slider.value = 1.0 fires _on_scale_changed which handles chip + label update
	for i in sliders_container.get_child_count():
		var row := sliders_container.get_child(i) as HBoxContainer
		if row == null:
			continue
		for child in row.get_children():
			if child is HSlider:
				(child as HSlider).value = 1.0

	_refresh_chip_positions()

# ── Close ─────────────────────────────────────────────────────────────────────

func _on_back_pressed() -> void:
	listening_for = ""
	var panel := $Panel as Control
	panel.pivot_offset = Vector2(380, 340)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_property(panel, "scale", Vector2(0.92, 0.92), 0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.finished.connect(queue_free)
