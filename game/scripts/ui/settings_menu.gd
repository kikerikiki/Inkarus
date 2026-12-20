class_name SettingsMenu
extends Control

## Einstellungen: Vibration an/aus, Bewegung reduzieren, Lautstärke der Effekte und der Musik, Fortschritt löschen (mit
## Bestätigung) und zurück. Werte liegen in GameState.settings.

const COLOR_PAPER := Color(0.965, 0.945, 0.905)
const COLOR_INK := Color(0.10, 0.09, 0.08)
## Lauf N14: Aufblenden aus Schwarz nach dem Wiederansehen des Abspanns.
const REVEAL_BLACK := 0.8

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
## Lauf N13: „Abspann ansehen“, nur wenn er einmal ganz gesehen ist (sonst null).
var credits_btn: Button
var credits_film: AbspannFilm
## Lauf N14: kleine Zeile „Lizenzen“ und das Textblatt dazu.
var licenses_btn: Button
var license_sheet: LicenseSheet
## Lauf N3: Beschriftungen, die beim Sprachwechsel neu gesetzt werden, und die beiden Knöpfe DE / EN.
var title_label: Label
var effects_label: Label
var music_label: Label
var language_label: Label
var back_btn: Button
var lang_btns: Dictionary = {}
## Lauf Playtest: nur im Debug-Build (TestMode.available), sonst null.
var test_btn: Button

func _refresh_volume() -> void:
	volume_icon.texture = UiKit.icon("ton_an" if volume_slider.value > 0.0 else "ton_aus", false)
	if music_slider != null:
		music_icon.texture = UiKit.icon("ton_an" if music_slider.value > 0.0 else "ton_aus", false)

## Zeile über einem Regler: Lautsprecher und Name.
func _slider_label(text: String, effects: bool) -> HBoxContainer:
	var label := Label.new()
	label.text = Lang.t(text)
	if effects:
		effects_label = label
	else:
		music_label = label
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
	slider.custom_minimum_size = Vector2(360, 40)
	slider.focus_mode = Control.FOCUS_NONE
	return slider

func _refresh_haptics() -> void:
	haptics_btn.text = Lang.t("SET_HAPTICS_ON") if bool(GameState.setting("haptics")) else Lang.t("SET_HAPTICS_OFF")

func _refresh_motion() -> void:
	motion_btn.text = Lang.t("SET_MOTION_ON") if bool(GameState.setting("reduce_motion")) else Lang.t("SET_MOTION_OFF")

## Lauf N3: DE / EN. Die gewählte Sprache ist die gefüllte Pille.
func _refresh_language() -> void:
	var cur := Lang.current()
	for code: String in lang_btns:
		UiKit.set_filled(lang_btns[code], code == cur)
	language_label.text = Lang.t("SET_LANGUAGE")

func _choose_language(code: String) -> void:
	if code == Lang.current():
		return
	Lang.set_language(code)       # speichert und setzt die Sprache in Godot
	_retranslate()
	SoundBank.play("ui_tap")

## Alle Texte dieser Seite in der gewählten Sprache; sofort, ohne die Seite neu zu bauen.
func _retranslate() -> void:
	title_label.text = Lang.t("SET_TITLE")
	effects_label.text = Lang.t("SET_EFFECTS")
	music_label.text = Lang.t("SET_MUSIC")
	back_btn.text = Lang.t("BTN_BACK")
	_refresh_language()
	_refresh_haptics()
	_refresh_motion()
	_refresh_stars()
	if test_btn != null:
		_refresh_test()
	if credits_btn != null:
		credits_btn.text = Lang.t("SET_WATCH_CREDITS")
	licenses_btn.text = Lang.t("SET_LICENSES")
	wipe_btn.text = Lang.t("SET_WIPE_CONFIRM") if _confirm_armed else Lang.t("BTN_WIPE")
	if wipe_btn.disabled:
		wipe_btn.text = Lang.t("SET_WIPE_DONE")
	for b: Button in [haptics_btn, motion_btn, credits_btn, licenses_btn, wipe_btn, back_btn, test_btn]:
		if b != null:
			var pill := b.get_node_or_null("Pill") as Control
			if pill != null:
				pill.call("refresh")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UiKit.menu_background())
	Music.play_menu()

	var title := Label.new()
	title.text = Lang.t("SET_TITLE")
	title_label = title
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", COLOR_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 110
	add_child(title)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)   # Luft für die Rinner
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.0     # Lauf N3: oben fest, damit die Sprachzeile unten nichts abschneidet
	box.anchor_bottom = 0.0
	box.offset_left = -180
	box.offset_right = 180
	box.offset_top = 190
	box.offset_bottom = 190
	add_child(box)

	var stars := Label.new()
	stars.add_theme_font_size_override("font_size", 24)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.star_before(stars)
	box.add_child(stars)
	stars_label = stars
	_refresh_stars()

	haptics_btn = UiKit.button("", Vector2(364, 84), 28, false, "PILL_VIBRATION")
	haptics_btn.pressed.connect(func() -> void:
		GameState.set_setting("haptics", not bool(GameState.setting("haptics")))
		_refresh_haptics()
		SoundBank.play("star"))  # kurzer Probe-Puls, wenn eingeschaltet
	box.add_child(haptics_btn)
	_refresh_haptics()

	# Weniger Bewegung: auf dem Titel kein Kamerastoß, keine Parallaxe, das
	# Leuchten des Schriftzugs steht still.
	motion_btn = UiKit.button("", Vector2(364, 84), 28, false, "PILL_MOTION")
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
	box.add_child(_slider_label("SET_EFFECTS", true))
	volume_slider = _slider("Volume", float(GameState.setting("volume")))
	volume_slider.value_changed.connect(func(_v: float) -> void: _refresh_volume())
	_refresh_volume()
	# Erst beim Loslassen speichern und einen Probeton spielen
	volume_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_setting("volume", volume_slider.value)
		SoundBank.play("ui_tap"))
	box.add_child(volume_slider)

	box.add_child(_slider_label("SET_MUSIC", false))
	music_slider = _slider("Music", float(GameState.setting("music_volume")))
	music_slider.value_changed.connect(func(v: float) -> void:
		Music.preview_volume(v)
		_refresh_volume())
	music_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_setting("music_volume", music_slider.value))
	box.add_child(music_slider)
	_refresh_volume()

	# Lauf N3: Sprache DE / EN, im Spielstand gespeichert, wirkt sofort.
	language_label = Label.new()
	language_label.add_theme_font_size_override("font_size", 24)
	language_label.add_theme_color_override("font_color", COLOR_INK)
	language_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(language_label)
	var lang_row := HBoxContainer.new()
	lang_row.name = "LanguageRow"
	lang_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_row.add_theme_constant_override("separation", 12)
	box.add_child(lang_row)
	for code: String in Lang.CODES:
		var lb := UiKit.button(code.to_upper(), Vector2(176, 76), 30, code == Lang.current(), "PILL_LANG_" + code.to_upper())
		lb.name = "Lang_" + code
		lb.pressed.connect(_choose_language.bind(code))
		lang_row.add_child(lb)
		lang_btns[code] = lb
	_refresh_language()

	# Lauf N13: Der Abspann ist ein Film; wer ihn einmal ganz gesehen hat, kann ihn hier wieder ansehen.
	if GameState.note_seen(AbspannFilm.SEEN_NOTE):
		credits_btn = UiKit.button("SET_WATCH_CREDITS", Vector2(364, 72), 26, false, "PILL_CREDITS")
		credits_btn.name = "WatchCredits"
		credits_btn.pressed.connect(_on_watch_credits)
		box.add_child(credits_btn)

	wipe_btn = UiKit.button("BTN_WIPE", Vector2(364, 84), 28)
	wipe_btn.pressed.connect(_on_wipe)
	box.add_child(wipe_btn)

	# Lauf Playtest: Test-Modus, nur im Debug-Build. Eigener Spielstand, alle
	# Welten und Level frei; `progress.save` bleibt unberührt.
	if TestMode.available():
		box.add_theme_constant_override("separation", 12)
		test_btn = UiKit.button("", Vector2(364, 84), 28, false, "Testmodus")
		test_btn.name = "TestMode"
		test_btn.pressed.connect(_on_test_mode)
		box.add_child(test_btn)
		_refresh_test()

	# Lauf N14: Lizenzen (Schrift des Abspanns), kleine Zeile, schlichtes Textblatt.
	licenses_btn = UiKit.button("SET_LICENSES", Vector2(200, 52), 22, false, "PILL_LICENSES")
	licenses_btn.name = "Licenses"
	licenses_btn.pressed.connect(_on_licenses)
	box.add_child(licenses_btn)

	var back := UiKit.button("BTN_BACK", Vector2(360, 84), 30, true)
	back_btn = back
	back.pressed.connect(func() -> void:
		SceneFade.change_scene(return_scene))
	box.add_child(back)
	SafeArea.watch(self, func() -> void:
		SafeArea.fit([title, box], SafeArea.push(SafeArea.view_of(self), Vector4(120, 120, 60, 60))))

func _on_licenses() -> void:
	if license_sheet != null and is_instance_valid(license_sheet):
		return
	SoundBank.play("ui_tap")
	license_sheet = LicenseSheet.new()
	add_child(license_sheet)
	license_sheet.closed.connect(func() -> void: license_sheet = null)

## Wiederansehen: Die Zurück-Taste verlässt den Abspann (`back_allowed`). Ist er zu Ende, steht der
## Schirm schwarz; die Einstellungen blenden in 0,8 s auf (wie die Weltkarte nach dem Spiel).
func _on_watch_credits() -> void:
	if credits_film != null and is_instance_valid(credits_film):
		return
	SoundBank.play("ui_tap")
	credits_film = AbspannFilm.play(self, get_viewport_rect().size, true)
	credits_film.finished.connect(func(ok: bool) -> void:
		credits_film.queue_free()
		credits_film = null
		if ok:
			_reveal_from_black())

func _reveal_from_black() -> void:
	var layer := CanvasLayer.new()
	layer.name = "AufblendenSchwarz"
	layer.layer = 41
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(rect, "modulate:a", 0.0, REVEAL_BLACK)
	tw.tween_callback(layer.queue_free)

func _on_wipe() -> void:
	if not _confirm_armed:
		_confirm_armed = true
		wipe_btn.text = Lang.t("SET_WIPE_CONFIRM")
		return
	GameState.wipe()
	_confirm_armed = false
	wipe_btn.text = Lang.t("SET_WIPE_DONE")
	wipe_btn.disabled = true

func _refresh_stars() -> void:
	stars_label.text = Lang.t("SET_STARS") % GameState.total_stars()

func _refresh_test() -> void:
	var on := GameState.test_active()
	test_btn.text = Lang.t("SET_TEST_ON") if on else Lang.t("SET_TEST_OFF")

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
	wipe_btn.text = Lang.t("BTN_WIPE")
	wipe_btn.disabled = false

func _on_test_mode() -> void:
	GameState.set_test_mode(not GameState.test_active())
	WorldMap.reset_after_switch()
	_refresh_all()
	SoundBank.play("ui_tap")
