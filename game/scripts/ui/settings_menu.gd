class_name SettingsMenu
extends Control

## Einstellungen: Vibration an/aus, Bewegung reduzieren, Lautstärke der Effekte und der Musik, Fortschritt löschen (mit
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
var music_slider: HSlider
var music_icon: TextureRect
var stars_label: Label
## Lauf Playtest: nur im Debug-Build (TestMode.available), sonst null.
var test_btn: Button

func _refresh_volume() -> void:
	volume_icon.texture = UiKit.icon("ton_an" if volume_slider.value > 0.0 else "ton_aus", false)
	if music_slider != null:
		music_icon.texture = UiKit.icon("ton_an" if music_slider.value > 0.0 else "ton_aus", false)

## Zeile über einem Regler: Lautsprecher und Name.
func _slider_label(text: String, effects: bool) -> HBoxContainer:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", COLOR_INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var icon := UiKit.icon_rect("ton_an", false, 44.0)
	if effects:
		volume_icon = icon
	else:
		music_icon = icon
	row.add_child(icon)
	row.add_child(label)
	return row

func _slider(node_name: String, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.name = node_name
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(360, 56)
	slider.focus_mode = Control.FOCUS_NONE
	return slider

func _refresh_haptics() -> void:
	haptics_btn.text = "Vibration: an" if bool(GameState.setting("haptics")) else "Vibration: aus"

func _refresh_motion() -> void:
	motion_btn.text = "Bewegung reduzieren: an" if bool(GameState.setting("reduce_motion")) 		else "Bewegung reduzieren: aus"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.menu_background())
	Music.play_menu()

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
	stars.add_theme_font_size_override("font_size", 24)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.star_before(stars)
	box.add_child(stars)
	stars_label = stars
	_refresh_stars()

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

	# Ton-Auftrag: Der Lautstärkeregler gilt den Effekten, der zweite der
	# Musik (settings.music_volume, Vorgabe 0,6). Sein Probeton ist die Musik,
	# die gerade läuft: Der Regler zieht beim Schieben live am Bus "Musik".
	box.add_child(_slider_label("Effekte", true))
	volume_slider = _slider("Volume", float(GameState.setting("volume")))
	volume_slider.value_changed.connect(func(_v: float) -> void: _refresh_volume())
	_refresh_volume()
	# Erst beim Loslassen speichern und einen Probeton spielen
	volume_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_setting("volume", volume_slider.value)
		SoundBank.play("ui_tap"))
	box.add_child(volume_slider)

	box.add_child(_slider_label("Musik", false))
	music_slider = _slider("Music", float(GameState.setting("music_volume")))
	music_slider.value_changed.connect(func(v: float) -> void:
		Music.preview_volume(v)
		_refresh_volume())
	music_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_setting("music_volume", music_slider.value))
	box.add_child(music_slider)
	_refresh_volume()

	wipe_btn = UiKit.button("Fortschritt löschen", Vector2(364, 96), 28)
	wipe_btn.pressed.connect(_on_wipe)
	box.add_child(wipe_btn)

	# Lauf Playtest: Test-Modus, nur im Debug-Build. Eigener Spielstand, alle
	# Welten und Level frei; `progress.save` bleibt unberührt.
	if TestMode.available():
		box.add_theme_constant_override("separation", 22)
		box.offset_top = -320
		box.offset_bottom = 320
		test_btn = UiKit.button("", Vector2(364, 96), 28, false, "Testmodus")
		test_btn.name = "TestMode"
		test_btn.pressed.connect(_on_test_mode)
		box.add_child(test_btn)
		_refresh_test()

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

func _refresh_stars() -> void:
	stars_label.text = "Gesammelte Sterne: %d" % GameState.total_stars()

func _refresh_test() -> void:
	var on := GameState.test_active()
	test_btn.text = "Testmodus: an" if on else "Testmodus: aus"

## Nach dem Umschalten stimmt alles, was auf der Seite steht, mit dem geladenen
## Stand überein: Regler, Knöpfe, Sterne, Löschen-Knopf. Die Musik folgt dem
## Signal `GameState.changed`.
func _refresh_all() -> void:
	volume_slider.set_value_no_signal(float(GameState.setting("volume")))
	music_slider.set_value_no_signal(float(GameState.setting("music_volume")))
	_refresh_volume()
	_refresh_haptics()
	_refresh_motion()
	_refresh_stars()
	_refresh_test()
	_confirm_armed = false
	wipe_btn.text = "Fortschritt löschen"
	wipe_btn.disabled = false

func _on_test_mode() -> void:
	GameState.set_test_mode(not GameState.test_active())
	WorldMap.reset_after_switch()
	_refresh_all()
	SoundBank.play("ui_tap")
