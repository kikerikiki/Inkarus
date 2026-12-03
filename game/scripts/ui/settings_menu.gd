class_name SettingsMenu
extends Control

## Einstellungen: Vibration an/aus, Bewegung reduzieren, Lautstärke, Fortschritt löschen (mit
## Bestätigung) und zurück. Werte liegen in GameState.settings.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)

## Wohin "Zurück" führt (Titel oder Karte).
static var return_scene := "res://scenes/ui/title_screen.tscn"

var _confirm_armed := false
var wipe_btn: Button
var haptics_btn: Button
var motion_btn: Button
var volume_slider: HSlider
var volume_icon: TextureRect

func _refresh_volume() -> void:
	volume_icon.texture = UiKit.icon("ton_an" if volume_slider.value > 0.0 else "ton_aus", false)

func _refresh_haptics() -> void:
	haptics_btn.text = "Vibration: an" if bool(GameState.setting("haptics")) else "Vibration: aus"

func _refresh_motion() -> void:
	motion_btn.text = "Bewegung reduzieren: an" if bool(GameState.setting("reduce_motion")) 		else "Bewegung reduzieren: aus"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.menu_background())

	var title := Label.new()
	title.text = "Einstellungen"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 200
	add_child(title)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 34)   # Luft für die Rinner
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -180
	box.offset_right = 180
	box.offset_top = -300
	box.offset_bottom = 300
	add_child(box)

	var stars := Label.new()
	stars.text = "Gesammelte Sterne: %d" % GameState.total_stars()
	stars.add_theme_font_size_override("font_size", 24)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.star_before(stars)
	box.add_child(stars)

	haptics_btn = UiKit.button("", Vector2(364, 96), 28, false, "Vibration")
	haptics_btn.pressed.connect(func() -> void:
		GameState.set_setting("haptics", not bool(GameState.setting("haptics")))
		_refresh_haptics()
		SoundBank.play("star"))  # kurzer Probe-Puls, wenn eingeschaltet
	box.add_child(haptics_btn)
	_refresh_haptics()

	# Weniger Bewegung: auf dem Titel kein Kamerastoß, keine Parallaxe, das
	# Leuchten des Schriftzugs steht still.
	motion_btn = UiKit.button("", Vector2(364, 96), 28, false, "Bewegung")
	motion_btn.name = "ReduceMotion"
	motion_btn.pressed.connect(func() -> void:
		GameState.set_setting("reduce_motion", not bool(GameState.setting("reduce_motion")))
		_refresh_motion()
		SoundBank.play("ui_tap"))
	box.add_child(motion_btn)
	_refresh_motion()

	var volume_label := Label.new()
	volume_label.text = "Lautstärke"
	volume_label.add_theme_font_size_override("font_size", 24)
	volume_label.add_theme_color_override("font_color", COLOR_INK)
	volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var volume_row := HBoxContainer.new()
	volume_row.alignment = BoxContainer.ALIGNMENT_CENTER
	volume_row.add_theme_constant_override("separation", 8)
	volume_icon = UiKit.icon_rect("ton_an", false, 52.0)
	volume_row.add_child(volume_icon)
	volume_row.add_child(volume_label)
	box.add_child(volume_row)
	volume_slider = HSlider.new()
	volume_slider.name = "Volume"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = float(GameState.setting("volume"))
	volume_slider.custom_minimum_size = Vector2(360, 64)
	volume_slider.focus_mode = Control.FOCUS_NONE
	volume_slider.value_changed.connect(func(_v: float) -> void: _refresh_volume())
	_refresh_volume()
	# Erst beim Loslassen speichern und einen Probeton spielen
	volume_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_setting("volume", volume_slider.value)
		SoundBank.play("ui_tap"))
	box.add_child(volume_slider)

	wipe_btn = UiKit.button("Fortschritt löschen", Vector2(364, 96), 28)
	wipe_btn.pressed.connect(_on_wipe)
	box.add_child(wipe_btn)

	var back := UiKit.button("Zurück", Vector2(360, 96), 30, true)
	back.pressed.connect(func() -> void:
		SceneFade.change_scene(return_scene))
	box.add_child(back)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([title, box], SafeArea.push(SafeArea.view_of(self), Vector4(120, 120, 60, 60))))

func _on_wipe() -> void:
	if not _confirm_armed:
		_confirm_armed = true
		wipe_btn.text = "Wirklich? Nochmal tippen"
		return
	GameState.wipe()
	_confirm_armed = false
	wipe_btn.text = "Fortschritt gelöscht"
	wipe_btn.disabled = true
