@tool
class_name PluginUpdaterWindow 
extends ConfirmationDialog

## The EditorSettings path where the window layout is stored locally.
const LAYOUT_SETTING:String      = "coldrock/toolbox/plugin_updater/window_rect"

## The project setting path where the plugin source directory is stored.
const SOURCE_PATH_SETTING:String = "coldrock/toolbox/plugin_updater/plugin_source"

## The exact folder name of the core toolbox plugin.
const TOOLBOX_NAME:String = "coldrock-toolbox"

## The expected name of the addons directory.
const ADDONS_DIR:String = "addons"

const MIN_SIZE := Vector2i(700, 580)

var _path_edit:LineEdit
var _plugin_list:VBoxContainer


func _ready() -> void:
	title = "Coldrock Plugin Updater"
	ok_button_text = "Update"
	min_size = MIN_SIZE
	size = MIN_SIZE
	_build_ui()
	_load_settings()
	_refresh_plugin_list()
	confirmed.connect(_on_update_confirmed)
	visibility_changed.connect(_on_visibility_changed)


#region window and layout management
func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.custom_minimum_size = MIN_SIZE
	add_child(vbox)
	var info_label := Label.new()
	info_label.text = "Select the 'game' folder in the 'god-addons' repository on your local machine here.\n(The folder, where 'project.godot' is located in the repository)"
	vbox.add_child(info_label)
	var hbox := HBoxContainer.new()
	vbox.add_child(hbox)
	var path_label := Label.new()
	path_label.text = "Plugin Source:"
	hbox.add_child(path_label)
	_path_edit = LineEdit.new()
	_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_edit.text_changed.connect(_on_path_changed)
	hbox.add_child(_path_edit)
	var browse_btn := Button.new()
	browse_btn.text = "..."
	browse_btn.pressed.connect(_on_browse_pressed)
	hbox.add_child(browse_btn)
	var sep := HSeparator.new()
	vbox.add_child(sep)
	var top_label := Label.new()
	var project_name:String = ProjectSettings.get_setting("application/config/name", "Current Project")
	top_label.text = "Select the plugins to update. All plugins that are currently installed in '" + project_name + "' have been pre-selected for you.\nTo skip updating a plugin, uncheck it.\n(NOTE: \"coldrock-toolbox\" is a mandatory plugin. It can't be disabled)"
	top_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_label.custom_minimum_size = Vector2(MIN_SIZE.x, 0)
	vbox.add_child(top_label)
	var link_margin := MarginContainer.new()
	link_margin.add_theme_constant_override("margin_bottom", 12)
	link_margin.add_theme_constant_override("margin_left", 12)
	vbox.add_child(link_margin)
	var notes_link := LinkButton.new()
	notes_link.text = "View All Patch Notes"
	notes_link.add_theme_color_override("font_color", CI.COLOR_ACCENT)
	notes_link.add_theme_color_override("font_hover_color", CI.COLOR_ACCENT.lightened(0.2))
	notes_link.pressed.connect(_on_view_patch_notes_pressed)
	link_margin.add_child(notes_link)
	var noncocb = CheckBox.new()
	noncocb.text = "Show third party plugins"
	noncocb.button_pressed = false
	noncocb.toggled.connect(_on_show_third_party)
	vbox.add_child(noncocb)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 40)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	_plugin_list = VBoxContainer.new()
	_plugin_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_plugin_list)
	var bottom_label := Label.new()
	bottom_label.text = "Click the 'Update' Button to start a recursive copy of all selected plugins to the current project. Godot will automatically rescan the project and reimport all changed resources afterwards.\nWhen the update is finished, you will receive the option to reload the entire project to make sure, all caches are also updated (recommended)."
	bottom_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom_label.custom_minimum_size = Vector2(MIN_SIZE.x, 0)
	vbox.add_child(bottom_label)


func show_dialog() -> void:
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(LAYOUT_SETTING):
		_init_default_layout(settings)
	var saved_rect:Rect2i = settings.get_setting(LAYOUT_SETTING)
	if saved_rect.size.x < MIN_SIZE.x or saved_rect.size.y < MIN_SIZE.y:
		_init_default_layout(settings)
		saved_rect = settings.get_setting(LAYOUT_SETTING)
	if saved_rect.size.y > 1024:
		saved_rect.size.y = 1024
	position = saved_rect.position
	size = saved_rect.size
	await G.wait_for_scene(self)
	popup()


func _init_default_layout(settings:EditorSettings) -> void:
	var current_screen := DisplayServer.window_get_current_screen()
	var usable_rect := DisplayServer.screen_get_usable_rect(current_screen)
	var center_x := usable_rect.position.x + (usable_rect.size.x - MIN_SIZE.x) / 2
	var center_y := usable_rect.position.y + (usable_rect.size.y - MIN_SIZE.y) / 2
	var default_rect := Rect2i(Vector2i(center_x, center_y), MIN_SIZE)
	settings.set_setting(LAYOUT_SETTING, default_rect)


func _on_visibility_changed() -> void:
	if not visible:
		var settings := EditorInterface.get_editor_settings()
		settings.set_setting(LAYOUT_SETTING, Rect2i(position, size))


func _on_show_third_party(toggled_on:bool) -> void:
	_refresh_plugin_list(toggled_on)
#endregion

#region settings management
func _load_settings() -> void:
	var path := _get_my_setting()
	if path != "":
		_path_edit.text = path
	else:
		_set_my_setting("")
		_path_edit.text = ""


func _get_my_setting() -> String:
	var settings := EditorInterface.get_editor_settings()
	if settings.has_setting(SOURCE_PATH_SETTING):
		return settings.get_setting(SOURCE_PATH_SETTING) as String
	return ""


func _set_my_setting(to:String) -> void:
	var settings := EditorInterface.get_editor_settings()
	settings.set_setting(SOURCE_PATH_SETTING, to)
#endregion

#region ui callbacks (signals)
func _on_path_changed(new_text:String) -> void:
	_set_my_setting(new_text)
	_refresh_plugin_list()


func _on_browse_pressed() -> void:
	var start_dir := _path_edit.text
	if start_dir.is_empty():
		start_dir = ProjectSettings.globalize_path("res://")
	DisplayServer.file_dialog_show(
		"Select Plugin Source Directory",
		start_dir,
		"",
		false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_DIR,
		[],
		_on_native_dir_selected
	)


func _on_native_dir_selected(status:bool, selected_paths:PackedStringArray, _filter_index:int) -> void:
	if status and selected_paths.size() > 0:
		var dir := selected_paths[0].replace("\\", "/")
		_path_edit.text = dir
		_set_my_setting(dir)
		_refresh_plugin_list()


func _refresh_plugin_list(include_noncr:bool = false) -> void:
	for child in _plugin_list.get_children():
		child.queue_free()
	var source_addons_path := _path_edit.text + "/" + ADDONS_DIR
	var dir := DirAccess.open(source_addons_path)
	if not dir:
		return
	var found_plugins:Array[String] = []
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if (dir.current_is_dir() and not file_name.begins_with(".") and 
			(include_noncr or file_name.begins_with("coldrock-") or file_name.begins_with("lib-"))):
			found_plugins.append(file_name)
		file_name = dir.get_next()
	found_plugins.sort()
	var local_addons_path := "res://" + ADDONS_DIR
	var local_dir := DirAccess.open(local_addons_path)
	var deleted_plugins:Array[String] = []
	if local_dir:
		local_dir.list_dir_begin()
		var local_file := local_dir.get_next()
		while local_file != "":
			if local_dir.current_is_dir() and not local_file.begins_with("."):
				if local_file.begins_with("coldrock-") or local_file.begins_with("lib-"):
					if not found_plugins.has(local_file):
						deleted_plugins.append(local_file)
			local_file = local_dir.get_next()
	deleted_plugins.sort()
	if found_plugins.has(TOOLBOX_NAME):
		_add_plugin_checkbox(TOOLBOX_NAME)
	for plugin_name in found_plugins:
		if plugin_name != TOOLBOX_NAME:
			_add_plugin_checkbox(plugin_name)
	for plugin_name in deleted_plugins:
		_add_plugin_checkbox(plugin_name, true)


func _add_plugin_checkbox(plugin_name:String, is_deleted:bool = false) -> void:
	var cb := CheckBox.new()
	cb.set_meta("plugin_folder", plugin_name)
	cb.name = plugin_name
	if is_deleted:
		cb.text = plugin_name + " (deleted)"
		cb.button_pressed = true
		cb.disabled = true
	else:
		cb.text = plugin_name
		if plugin_name == TOOLBOX_NAME:
			cb.button_pressed = true
			cb.disabled = true
		else:
			var local_path := "res://" + ADDONS_DIR + "/" + plugin_name
			cb.button_pressed = DirAccess.dir_exists_absolute(local_path)
	_plugin_list.add_child(cb)


func _on_update_confirmed() -> void:
	var source_base := _path_edit.text + "/" + ADDONS_DIR
	var target_base := "res://" + ADDONS_DIR
	var updated_any:bool = false
	for child in _plugin_list.get_children():
		if child is CheckBox and child.button_pressed:
			var folder_name := child.get_meta("plugin_folder", "") as String
			if not folder_name.is_empty():
				_sync_plugin(folder_name, source_base, target_base)
				updated_any = true
	if updated_any:
		var restart_dlg := ConfirmationDialog.new()
		restart_dlg.title = "Restart Recommended"
		restart_dlg.dialog_text = "Plugins updated successfully.\nA restart is highly recommended to flush Godots script cache."
		restart_dlg.ok_button_text = "Restart Now"
		restart_dlg.cancel_button_text = "Later"
		restart_dlg.min_size = Vector2i(400, 120)
		EditorInterface.get_base_control().add_child(restart_dlg)
		restart_dlg.canceled.connect(restart_dlg.queue_free)
		restart_dlg.confirmed.connect(func() -> void: EditorInterface.restart_editor(true))
		restart_dlg.popup_centered(restart_dlg.min_size)
	var efs := EditorInterface.get_resource_filesystem()
	efs.scan.call_deferred()


func _sync_plugin(plugin_name:String, source_base:String, target_base:String) -> void:
	var src_dir := source_base + "/" + plugin_name
	var dst_dir := target_base + "/" + plugin_name
	if DirAccess.dir_exists_absolute(dst_dir):
		_remove_recursive(dst_dir)
	if DirAccess.dir_exists_absolute(src_dir):
		_copy_recursive(src_dir, dst_dir)


func _remove_recursive(path:String) -> void:
	var dir := DirAccess.open(path)
	if not dir:
		return
	dir.list_dir_begin()
	var item := dir.get_next()
	while item != "":
		if item == "." or item == "..":
			item = dir.get_next()
			continue
		var full_path := path + "/" + item
		if dir.current_is_dir():
			_remove_recursive(full_path)
		else:
			dir.remove(item)
		item = dir.get_next()
	dir.list_dir_end()
	# The directory must be empty before it can be removed
	DirAccess.remove_absolute(path)


func _copy_recursive(src:String, dst:String) -> void:
	if not DirAccess.dir_exists_absolute(dst):
		DirAccess.make_dir_recursive_absolute(dst)
	var dir := DirAccess.open(src)
	if not dir:
		return
	dir.list_dir_begin()
	var item := dir.get_next()
	while item != "":
		if item == "." or item == "..":
			item = dir.get_next()
			continue
		var src_path := src + "/" + item
		var dst_path := dst + "/" + item
		if dir.current_is_dir():
			_copy_recursive(src_path, dst_path)
		else:
			DirAccess.copy_absolute(src_path, dst_path)
		item = dir.get_next()
	dir.list_dir_end()
#endregion

#region patchnotes parser
func _on_view_patch_notes_pressed() -> void:
	var dlg := AcceptDialog.new()
	dlg.title = "Patch Notes History"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 400)
	var rtl := CIRichTextLabel.new()
	rtl.raw_text = _get_formatted_patch_notes()
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(rtl)
	dlg.add_child(scroll)
	add_child(dlg)
	dlg.canceled.connect(dlg.queue_free)
	dlg.confirmed.connect(dlg.queue_free)
	dlg.popup_centered()


func _get_formatted_patch_notes() -> String:
	var source_path := _path_edit.text
	if source_path.is_empty():
		return "No plugin source path selected."
	var notes_path := source_path + "/" + ADDONS_DIR + "/" + TOOLBOX_NAME + "/patchnotes.ini"
	if not FileAccess.file_exists(notes_path):
		return "File not found: " + notes_path
	var cfg := ConfigFile.new()
	if cfg.load(notes_path) != OK:
		return "Failed to parse patchnotes.ini"
	var rv := ""
	for section in cfg.get_sections():
		rv += "[color=ciaccent][" + section + "][/color]\n"
		var notes := cfg.get_value(section, "patchnotes", "") as String
		rv += notes + "\n\n"
	return rv.strip_edges()
#endregion
