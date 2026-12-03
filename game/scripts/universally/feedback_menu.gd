extends Control # Wieder zurück auf Control

# Kontext des gerade gespielten Levels (statt der alten Levelzeit —
# Zeit wird nirgends mehr erfasst).
var level_id: String = "?"
var echoes_used: int = -1
var level_par: int = -1
var tester_name: String = ""
const SETTINGS_PATH = "user://tester_settings.cfg"

func set_context(p_level_id: String, p_echoes: int, p_par: int) -> void:
	level_id = p_level_id
	echoes_used = p_echoes
	level_par = p_par

func _ready():
	# 1. Alles andere verstecken
	_set_game_ui_visible(false)
	
	# 2. Spiel pausieren, damit im Hintergrund nichts passiert
	get_tree().paused = true
	process_mode = PROCESS_MODE_ALWAYS # Damit das Menü trotz Pause klickbar bleibt
	
	# Maus zeigen
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	_load_tester_name()
	_build_look()
	
	if tester_name == "":
		$VBoxContainer/NameInput.visible = true
		$VBoxContainer/NameInput.grab_focus()
	else:
		$VBoxContainer/NameInput.visible = false
		$VBoxContainer/FeedbackInput.grab_focus()
	
	for b: Button in [$VBoxContainer/ButtonGroup/SubmitButton, $VBoxContainer/ButtonGroup/SkipButton]:
		b.text = b.text.strip_edges()
		b.custom_minimum_size = Vector2(250, 88)
		UiKit.dress(b, 26, b.name == "SubmitButton", "", true, "Absenden" if b.name == "SubmitButton" else "Auslassen")
	$VBoxContainer/ButtonGroup/SubmitButton.pressed.connect(_on_submit_pressed)
	$VBoxContainer/ButtonGroup/SkipButton.pressed.connect(_on_skip_pressed)
	
	for child in $VBoxContainer/GridContainer.get_children():
		if child is CheckBox:
			child.toggled.connect(func(_toggled): _update_checkbox_visuals())
	
	_update_checkbox_visuals()

## Papier statt Schwarz, Schrift in Tinte, alles im sicheren Bereich.
func _build_look() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var tex := load(UiKit.MENU_BACKGROUND) as Texture2D
	draw.connect(func() -> void:
		var ts := tex.get_size()
		var k := maxf(size.x / ts.x, size.y / ts.y)
		draw_texture_rect(tex, Rect2((size - ts * k) * 0.5, ts * k), false))
	var box := $VBoxContainer as VBoxContainer
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	$VBoxContainer/GridContainer.add_theme_constant_override("h_separation", 12)
	$VBoxContainer/GridContainer.add_theme_constant_override("v_separation", 10)
	for l: Label in find_children("*", "Label", true, false):
		l.label_settings = null
		l.add_theme_font_size_override("font_size", 38 if l.get_parent() == box and l.text.begins_with("Feedback zum") else 24)
		l.add_theme_color_override("font_color", UiKit.COLOR_INK)
		l.add_theme_constant_override("outline_size", 0)
	for c: CheckBox in find_children("*", "CheckBox", true, false):
		c.custom_minimum_size = Vector2(56, 56)
	$VBoxContainer/ButtonGroup.add_theme_constant_override("separation", 20)
	var entry := $VBoxContainer/NameInput as LineEdit
	entry.custom_minimum_size = Vector2(320, 60)
	for st in ["normal", "focus"]:
		entry.add_theme_stylebox_override(st, $VBoxContainer/FeedbackInput.get_theme_stylebox("normal"))
	entry.add_theme_color_override("font_color", UiKit.COLOR_INK)
	entry.add_theme_color_override("font_placeholder_color", Color(UiKit.COLOR_INK, 0.6))
	for t: TextEdit in [$VBoxContainer/FeedbackInput, $VBoxContainer/BugInput]:
		t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	SafeArea.watch(self, func() -> void:
		var i := SafeArea.insets(SafeArea.view_of(self))
		var sb := StyleBoxEmpty.new()
		sb.content_margin_top = maxf(i.x, 48.0)
		sb.content_margin_bottom = maxf(i.y, 48.0)
		sb.content_margin_left = maxf(i.z, 16.0)
		sb.content_margin_right = maxf(i.w, 16.0)
		add_theme_stylebox_override("panel", sb))

# Findet das HUD und blendet es aus/ein
func _set_game_ui_visible(is_visible: bool):
	# Wir suchen das HUD im aktuellen Scene Tree
	var hud = get_tree().current_scene.find_child("HUD", true, false)
	if hud:
		hud.visible = is_visible
	
	# Falls du noch andere UI-Elemente hast, die nicht im HUD sind:
	# get_tree().call_group("InGameUI", "set_visible", is_visible)

func _close_menu():
	# 1. Alles wieder einblenden
	_set_game_ui_visible(true)
	
	# 2. Pause beenden
	get_tree().paused = false
	
	# 3. Kleiner Fade-out und weg damit
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0, 0.2)
	tw.finished.connect(queue_free)

func _load_tester_name():
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	if err == OK:
		tester_name = config.get_value("Tester", "name", "")

func _save_tester_name(new_name: String):
	var config = ConfigFile.new()
	config.set_value("Tester", "name", new_name)
	config.save(SETTINGS_PATH)
	tester_name = new_name

func _update_checkbox_visuals():
	var grid = $VBoxContainer/GridContainer
	_color_row(grid, 0)  
	_color_row(grid, 6) 
	_color_row(grid, 12) 

func _color_row(grid: GridContainer, start_index: int):
	var selected_index = -1
	for i in range(1, 6):
		var box = grid.get_child(start_index + i) as CheckBox
		if box.button_pressed:
			selected_index = i
			break
	for i in range(1, 6):
		var box = grid.get_child(start_index + i) as CheckBox
		if selected_index != -1 and i <= selected_index:
			box.modulate = Color(1, 0.9, 0.3, 1) 
		else:
			box.modulate = Color(0.4, 0.4, 0.4, 0.6)

func _on_submit_pressed():
	if tester_name == "":
		var input = $VBoxContainer/NameInput.text.strip_edges()
		if input == "":
			$VBoxContainer/NameInput.placeholder_text = "BITTE NAMEN EINGEBEN!"
			return
		_save_tester_name(input)

	var grid = $VBoxContainer/GridContainer
	var fun_val = _get_value_from_row(grid, 0)
	var diff_val = _get_value_from_row(grid, 6)
	var general_val = _get_value_from_row(grid, 12)
	
	var feedback_text = $VBoxContainer/FeedbackInput.text
	var bug_text = $VBoxContainer/BugInput.text
	
	_save_feedback_to_file(general_val, fun_val, diff_val, feedback_text, bug_text)
	_close_menu()

func _save_feedback_to_file(gen: int, fun: int, diff: int, text: String, bugs: String):
	var safe_name = tester_name.validate_filename()
	var file_path = "res://%s_Feedback.txt" % safe_name

	var entry = "====================================================\n"
	entry += "TESTER: %s | LEVEL: %s | ECHOS: %d (Ziel %d)\n" % [tester_name, level_id, echoes_used, level_par]
	entry += "RATINGS -> Allgemein: %d/5 | Spass: %d/5 | Schwierigkeit: %d/5\n" % [gen, fun, diff]
	if text.strip_edges() != "": entry += "FEEDBACK: %s\n" % text
	if bugs.strip_edges() != "": entry += "GEFUNDENE BUGS: %s\n" % bugs
	entry += "====================================================\n\n"

	var file = FileAccess.open(file_path, FileAccess.READ_WRITE)
	if not file: file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		# res:// ist in exportierten Builds nicht beschreibbar -> user://
		file_path = "user://%s_Feedback.txt" % safe_name
		file = FileAccess.open(file_path, FileAccess.READ_WRITE)
		if not file: file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		push_warning("Feedback-Datei nicht schreibbar")
		return
	file.seek_end()
	file.store_string(entry)
	file.close()

func _on_skip_pressed():
	_close_menu()

func _get_value_from_row(grid: GridContainer, label_index: int) -> int:
	for i in range(1, 6):
		var checkbox = grid.get_child(label_index + i)
		if checkbox is CheckBox and checkbox.button_pressed:
			return i
	return 0
