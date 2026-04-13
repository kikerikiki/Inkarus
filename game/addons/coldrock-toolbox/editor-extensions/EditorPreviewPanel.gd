@tool
extends VBoxContainer


@onready var theme_dropdown: OptionButton = %ThemeDropdown
@onready var locale_dropdown: OptionButton = %LocaleDropdown
@onready var refresh_button: Button = %RefreshButton
@onready var zoom_slider: HSlider = %ZoomSlider
@onready var zoom_reset_button: Button = %ZoomResetButton
@onready var zoom_factor: Label = %ZoomFactor
@onready var self_view_warning: Label = %SelfViewWarning
@onready var view_3d_warning: Label = %View3DWarning
@onready var scroll_container: ScrollContainer = %ScrollContainer
@onready var content_wrapper: Control = %ContentWrapper
@onready var viewport_container: SubViewportContainer = %ViewportContainer
@onready var sandbox: SubViewport = %Sandbox

var _is_panning := false

func _ready() -> void:
	await G.wait_for_scene(self)
	_prepare_language_dropdown()
	_prepare_theme_dropdown()
	_prepare_scroll_view()
	locale_dropdown.item_selected.connect(_on_locale_changed)
	refresh_button.pressed.connect(_on_refresh_pressed)
	scroll_container.resized.connect(func(): _on_zoom_changed(zoom_slider.value))
	zoom_reset_button.pressed.connect(func(): zoom_slider.value = 1.0)


func _exit_tree() -> void:
	if theme_dropdown.item_selected.is_connected(_on_theme_changed):
		theme_dropdown.item_selected.disconnect(_on_theme_changed)


func _prepare_language_dropdown() -> void:
	locale_dropdown.clear()
	var available_locales := TranslationManager.get_locales()
	if available_locales.is_empty():
		available_locales = ["en"]
	var en_index := 0
	for i in range(available_locales.size()):
		var loc = available_locales[i]
		locale_dropdown.add_item(loc)
		if loc == "en":
			en_index = i
	locale_dropdown.select(en_index)
	_on_locale_changed(en_index)


#region theme selection
func _prepare_theme_dropdown() -> void:
	theme_dropdown.clear()
	theme_dropdown.add_item("Godot", 0)
	theme_dropdown.set_item_metadata(0, "")
	var project_theme:String = ProjectSettings.get_setting("gui/theme/custom", "")
	theme_dropdown.add_item("Project", 1)
	theme_dropdown.set_item_metadata(1, project_theme)
	var all_themes:Array[String] = []
	_find_all_themes("res://", all_themes)
	var idx := 2
	for t in all_themes:
		if t == project_theme:
			continue # Skip if it is already handled by Project Default
		var theme_name:String = t.get_file().get_basename()
		theme_dropdown.add_item(theme_name, idx)
		theme_dropdown.set_item_metadata(idx, t)
		idx += 1
	if !project_theme.is_empty():
		theme_dropdown.select(1)
	else:
		theme_dropdown.select(0)
	theme_dropdown.item_selected.connect(_on_theme_changed)
	_on_theme_changed(theme_dropdown.get_item_index(theme_dropdown.get_selected_id()))


func _find_all_themes(path:String, list:Array[String]) -> void:
	var dir := DirAccess.open(path)
	if !dir:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while !file_name.is_empty():
		if dir.current_is_dir():
			if !file_name.begins_with(".") && file_name != ".godot":
				_find_all_themes(path.path_join(file_name), list)
		else:
			if file_name.ends_with(".tres") || file_name.ends_with(".theme"):
				var res_path := path.path_join(file_name)
				var file_type:String = EditorInterface.get_resource_filesystem().get_file_type(res_path)
				if file_type == "Theme":
					list.append(res_path)
		file_name = dir.get_next()


func _on_theme_changed(index:int) -> void:
	refresh_sandbox()


func _apply_selected_theme(node:Node) -> void:
	await G.wait_for_scene(node)
	if !is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var selected_idx := theme_dropdown.selected
	if selected_idx < 0:
		return
	var theme_path = theme_dropdown.get_item_metadata(selected_idx)
	var target_theme:Theme = null
	if theme_path and not theme_path.is_empty():
		target_theme = load(theme_path) as Theme
	_inject_theme_recursive.call_deferred(node, target_theme)


func _inject_theme_recursive(current_node:Node, target_theme:Theme) -> void:
	if current_node is Control:
		current_node.theme = target_theme
		return
	for child in current_node.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion():
			_inject_theme_recursive(child, target_theme)
#endregion


func _prepare_scroll_view() -> void:
	_reset_sandbox()
	zoom_slider.value_changed.connect(_on_zoom_changed)
	scroll_container.gui_input.connect(_on_scroll_gui_input)


func _reset_sandbox() -> void:
	viewport_container.position = Vector2.ZERO
	var w = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h = ProjectSettings.get_setting("display/window/size/viewport_height")
	sandbox.size = Vector2i(w, h)
	_on_zoom_changed(zoom_slider.value)


func _on_scroll_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.ctrl_pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_slider.value += zoom_slider.step
				accept_event()
				return
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_slider.value -= zoom_slider.step
				accept_event()
				return
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = event.pressed
			if _is_panning:
				scroll_container.mouse_default_cursor_shape = Control.CURSOR_DRAG
			else:
				scroll_container.mouse_default_cursor_shape = Control.CURSOR_ARROW
			accept_event()
	if event is InputEventMouseMotion and _is_panning:
		scroll_container.scroll_horizontal -= event.relative.x
		scroll_container.scroll_vertical -= event.relative.y
		accept_event()


func _on_zoom_changed(value: float) -> void:
	if not is_inside_tree(): return
	viewport_container.scale = Vector2(value, value)
	var scaled_size = Vector2(sandbox.size) * value
	var available_width = scroll_container.size.x
	var final_wrapper_width = scaled_size.x
	var offset_x = 0.0
	if scaled_size.x < available_width:
		final_wrapper_width = available_width
		offset_x = (available_width - scaled_size.x) / 2.0
	content_wrapper.custom_minimum_size = Vector2(final_wrapper_width, scaled_size.y)
	viewport_container.position = Vector2(offset_x, 0)
	zoom_factor.text = str(int(value * 100)) + "%"
	zoom_reset_button.modulate.a = (0 if zoom_slider.value == 1.0 else 1)


func _on_refresh_pressed() -> void:
	refresh_button.disabled = true
	await refresh_sandbox()
	await G.delay(0.5)
	refresh_button.disabled = false

func _on_locale_changed(index: int) -> void:
	refresh_sandbox()


func on_editor_scene_changed(root: Node) -> void:
	refresh_sandbox()


func on_editor_resource_saved(resource: Resource) -> void:
	refresh_sandbox()


func refresh_sandbox() -> void:
	if not is_inside_tree(): 
		return
	var editor_interface := EditorInterface
	var edited_root := editor_interface.get_edited_scene_root()
	G.clear_children(sandbox)
	if not edited_root or edited_root.scene_file_path.is_empty():
		return
	if edited_root is Node3D:
		self_view_warning.visible = false
		view_3d_warning.visible = true
		scroll_container.visible = false
		return
	if edited_root.scene_file_path == self.scene_file_path:
		self_view_warning.visible = true
		view_3d_warning.visible = false
		scroll_container.visible = false
		return
	self_view_warning.visible = false
	view_3d_warning.visible = false
	scroll_container.visible = true
	var scene_path := edited_root.scene_file_path
	var packed_scene := load(scene_path) as PackedScene
	if not packed_scene:
		push_warning("Translation Preview: Could not load scene '", scene_path, "'.")
		return
	var preview_instance: Node = packed_scene.instantiate()
	if not preview_instance:
		push_warning("Translation Preview: Could not instantiate scene '", scene_path, "'.")
		return
	sandbox.add_child(preview_instance)
	_apply_selected_theme(preview_instance)
	var selected_locale := locale_dropdown.get_item_text(locale_dropdown.selected)
	_apply_translation_to_sandbox(preview_instance, selected_locale)
	_reset_sandbox()
	await get_tree().process_frame
	await get_tree().process_frame 
	if !is_instance_valid(preview_instance) || preview_instance.is_queued_for_deletion():
		return
	var final_size := _determine_actual_size(preview_instance)
	sandbox.size = Vector2i(final_size)
	content_wrapper.custom_minimum_size = final_size * viewport_container.scale


func _apply_translation_to_sandbox(node: Node, locale: String) -> void:
	if !is_instance_valid(node) || node.is_queued_for_deletion():
		return
	var transtext := ""
	if node.has_meta(TranslationManager.META_TRANS_KEY):
		transtext = TranslationManager.translate(node.get_meta(TranslationManager.META_TRANS_KEY))
	elif node.has_method("preview_translation"):
		await node.preview_translation(locale)
	elif "text" in node:
		node.text = transtext if not transtext.is_empty() else TranslationManager.translate(node.text, locale)
	elif node.has_method("set_text") and node.has_method("get_text"):
		node.set_text(transtext if not transtext.is_empty() else TranslationManager.translate(node.get_text(), locale))
	for child in node.get_children():
		_apply_translation_to_sandbox(child, locale)


func _determine_actual_size(node: Node) -> Vector2:
	var base_w = ProjectSettings.get_setting("display/window/size/viewport_width")
	var base_h = ProjectSettings.get_setting("display/window/size/viewport_height")
	var min_p = Vector2.ZERO
	var max_p = Vector2(base_w, base_h)
	var all_controls = _get_all_controls(node)
	for c in all_controls:
		if c.is_visible_in_tree():
			var rect = c.get_global_rect()
			min_p.x = min(min_p.x, rect.position.x)
			min_p.y = min(min_p.y, rect.position.y)
			max_p.x = max(max_p.x, rect.end.x)
			max_p.y = max(max_p.y, rect.end.y)
	return max_p - min_p


func _get_all_controls(node: Node) -> Array[Control]:
	var list: Array[Control] = []
	if node is Control:
		list.append(node)
	for child in node.get_children():
		list.append_array(_get_all_controls(child))
	return list
