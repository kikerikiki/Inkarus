@tool
extends EditorPlugin

## The ProjectSettings path to the bool switch defining automatic device scaling.
const SETTING_SCALE_PATH   := "coldrock/toolbox/auto_scale_content"
## The ProjectSettings path to the bool switch allowing the editor preview panel.
const SETTING_PREVIEW_PATH := "coldrock/toolbox/enable_preview_panel"
## The path in the plugin where translations are stored
const TRANSLATION_ROOT     := "res://addons/coldrock-toolbox/translations/"
## The ProjectSettings path to the global version string for all plugins
const SETTING_VERSION_PATH := "coldrock/plugins/version"
## The bool switch that acts like a button to save the changes to the .cfg files
const SETTING_VERSION_SYNC_PATH := "coldrock/plugins/sync_version_now"
## The name of the Godot project that holds the development version of the plugins
const PLUGIN_PROJECT_NAME  := "Coldrocks Godot Plugins"
## The master version file
const PLUGIN_ROOT_VERSION_PATH := "res://addons/coldrock-toolbox/plugin.cfg"
## The ProjectSettings path to the info text panel in the settings
const LOADING_SCREEN_INFO      := "coldrock/toolbox/loading_screen_info"
## Documentation text
const LOADING_SCREEN_DOCS      := ("The loading screen scene gets injected to the current scene " +
	"by the FadeInNode.\nIt offers @export variables to control the loading screen.\n" +
	"Make sure you place the FadeInNode as first item underneath the root node of your scene. " +
	"It does its job automatically when the scene starts. No code required.")

const MENU_NAME_PLUGIN_UPDATER := "Coldrock Plugin Updater"
const MENU_NAME_IDE_SCANNER    := "IDE Scanner"

#region Settings Definition
## The name of the plugin is also the name of the settings section in the ProjectSettings.
const PLUGIN_NAME := "toolbox"
## Combined name of coldrock + plugin name. Resolves to [code]"coldrock/PLUGIN_NAME"[/code].
const CONFIG_BASE := "coldrock/%s/"%PLUGIN_NAME

# Definition of all settings. 
# Key = Relative Path, Value = Property Attributes
# See the examples below on how to add hints and hint_strings.
# Remove all the blueprint settings afterwards, just keep your own in here!
const SETTINGS := {
	"auto_scale_content"  : { "default": true, "type": TYPE_BOOL },
	"enable_preview_panel": { "default": true, "type": TYPE_BOOL, "restart": true },
	"loading_screen_scene": {
		"default": "",
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tscn"
	},
	"loading_screen_info": {
		"default": LOADING_SCREEN_DOCS,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_MULTILINE_TEXT
	},
}

const AUTOLOADS := [
]
#endregion

var preview_panel:Control
var current_plugin_version := ""
var updater_window:PluginUpdaterWindow
var theme_cloner:Node

func _enter_tree():
	TranslationManager.add_translations(TRANSLATION_ROOT)
	_prepare_settings()  
	_prepare_autoloads() 
	_add_plugin_settings()
	_add_preview_panel()
	_add_tools_plugins()
	_add_editor_plugins()
	_check_for_updates()


func _exit_tree():
	_remove_settings_listener()
	_remove_tools_plugins()
	_remove_editor_plugins()


func _disable_plugin() -> void:
	TranslationManager.remove_translations(TRANSLATION_ROOT)
	_remove_preview_panel()
	_remove_plugin_settings()
	_remove_autoloads()
	_remove_settings()


func _handles(object: Object) -> bool:
	if object is Theme:
		return true
	return false


func _edit(object: Object) -> void:
	if object is Theme and is_instance_valid(theme_cloner):
		theme_cloner.inject_into_theme_editor(object)


func _remove_settings_listener() -> void:
	ProjectSettings.settings_changed.disconnect(_on_settings_changed)


func _on_settings_changed() -> void:
	var current_readme = ProjectSettings.get_setting(LOADING_SCREEN_INFO)
	if current_readme != LOADING_SCREEN_INFO:
		ProjectSettings.set_setting(LOADING_SCREEN_INFO, LOADING_SCREEN_DOCS)
	var sync = ProjectSettings.get_setting(SETTING_VERSION_SYNC_PATH, false)
	if sync:
		current_plugin_version = ProjectSettings.get_setting(SETTING_VERSION_PATH, "")
		ProjectSettings.set_setting(SETTING_VERSION_SYNC_PATH, false)
		ProjectSettings.save()
		_process_version_update.call_deferred()

#region editor plugins
func _add_editor_plugins() -> void:
	var cloner_script := preload("res://addons/coldrock-toolbox/editor-extensions/ThemeEditorDuplicate.gd")
	theme_cloner = cloner_script.new()
	add_child(theme_cloner)

func _remove_editor_plugins() -> void:
	if is_instance_valid(theme_cloner):
		theme_cloner.queue_free()
		theme_cloner = null
#endregion

#region plugin updater
func _add_tools_plugins() -> void:
	add_tool_menu_item(MENU_NAME_PLUGIN_UPDATER, _on_open_updater)
	add_tool_menu_item(MENU_NAME_IDE_SCANNER, IDEScanner.scan)

func _remove_tools_plugins() -> void:
	remove_tool_menu_item(MENU_NAME_PLUGIN_UPDATER)
	remove_tool_menu_item(MENU_NAME_IDE_SCANNER)
	if is_instance_valid(updater_window):
		updater_window.queue_free()

const OLD_SETTING_PATH:String = "coldrock/toolbox/plugin_updater/plugin_source"
func _on_open_updater() -> void:
	if ProjectSettings.has_setting(OLD_SETTING_PATH):
		ProjectSettings.set_setting(OLD_SETTING_PATH, null)
		ProjectSettings.save()
	if not is_instance_valid(updater_window):
		updater_window = PluginUpdaterWindow.new()
		EditorInterface.get_base_control().add_child(updater_window)
	await G.wait_for_window(updater_window)
	updater_window.show_dialog()
#endregion

#region plugin updater
func _check_for_updates() -> void:
	await G.delay(3.0)
	if not is_inside_tree():
		return
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(PluginUpdaterWindow.SOURCE_PATH_SETTING):
		return
	var source_path := settings.get_setting(PluginUpdaterWindow.SOURCE_PATH_SETTING) as String
	if source_path.is_empty():
		return
	var base_addon_path := source_path + "/" + PluginUpdaterWindow.ADDONS_DIR + "/" + PluginUpdaterWindow.TOOLBOX_NAME
	var source_cfg_path := base_addon_path + "/plugin.cfg"
	var local_cfg_path := "res://" + PluginUpdaterWindow.ADDONS_DIR + "/" + PluginUpdaterWindow.TOOLBOX_NAME + "/plugin.cfg"
	var local_version := _get_plugin_version(local_cfg_path)
	var source_version := _get_plugin_version(source_cfg_path)
	if source_version == "" or source_version == local_version:
		return
	var notes_path := base_addon_path + "/patchnotes.ini"
	var patch_text := _get_patch_notes(notes_path, source_version)
	_show_update_prompt(source_version, local_version, patch_text)


func _get_plugin_version(cfg_path:String) -> String:
	if not FileAccess.file_exists(cfg_path):
		return ""
	var cfg := ConfigFile.new()
	if cfg.load(cfg_path) == OK:
		return cfg.get_value("plugin", "version", "") as String
	return ""


func _get_patch_notes(notes_path:String, version:String) -> String:
	if not FileAccess.file_exists(notes_path):
		return ""
	var cfg := ConfigFile.new()
	if cfg.load(notes_path) == OK:
		return cfg.get_value(version, "patchnotes", "") as String
	return ""


func _show_update_prompt(source_version:String, local_version:String, patch_text:String) -> void:
	var display_notes := ""
	if not patch_text.is_empty():
		var lines := patch_text.split("\n")
		if lines.size() > 10:
			var truncated := lines.slice(0, 10)
			display_notes = "\n".join(truncated) + "\n... and more!"
		else:
			display_notes = patch_text
		display_notes = "\n\nPatchNotes of " + source_version + ":\n" + display_notes
	var dialog := ConfirmationDialog.new()
	dialog.title = "Plugin Update Available"
	dialog.dialog_text = "An update to the Coldrock Plugin Suite is available.\n\n" + local_version + " -> " + source_version + display_notes + "\n\nRun the update now?"
	dialog.ok_button_text = "Yes"
	dialog.cancel_button_text = "No"
	dialog.min_size = Vector2i(450, 150)
	EditorInterface.get_base_control().add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(func() -> void:
		dialog.queue_free()
		_on_open_updater()
	)
	dialog.popup_centered(dialog.min_size)
#endregion

#region version updater
func _process_version_update() -> void:
	var basepath := "res://addons"
	var dir := DirAccess.open(basepath)
	if dir:
		for dir_name in dir.get_directories():
			var pname = dir_name.rstrip("/").get_file()
			if pname and pname.begins_with("coldrock-"):
				var fullpath := basepath.path_join(pname)
				_set_current_plugin_version(fullpath.path_join("plugin.cfg"), current_plugin_version)


func _is_plugin_project() -> bool:
	return ProjectSettings.get_setting("application/config/name") == PLUGIN_PROJECT_NAME


func _get_current_plugin_version() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(PLUGIN_ROOT_VERSION_PATH) == OK:
		return str(cfg.get_value("plugin", "version", ""))
	return ""


func _set_current_plugin_version(path:String, version:String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cfg.set_value("plugin", "version", version)
		if cfg.save(path) != OK:
			push_error("Failed to update plugin version in %s!"%path)
#endregion

#region preview panel and plugin settings
func _add_preview_panel() -> void:
	var is_panel_enabled: bool = ProjectSettings.get_setting(SETTING_PREVIEW_PATH, true)
	if is_panel_enabled:
		var panel_scene = preload("res://addons/coldrock-toolbox/editor-extensions/EditorPreviewPanel.tscn")
		preview_panel = panel_scene.instantiate()
		add_control_to_bottom_panel(preview_panel, "Translation Preview")
		scene_changed.connect(preview_panel.on_editor_scene_changed)


func _remove_preview_panel() -> void:
	if preview_panel:
		scene_changed.disconnect(preview_panel.on_editor_scene_changed)
		remove_control_from_bottom_panel(preview_panel)
		preview_panel.queue_free()
		preview_panel = null


func _add_plugin_settings() -> void:
	if _is_plugin_project():
		current_plugin_version = _get_current_plugin_version()
		ProjectSettings.set_setting(SETTING_VERSION_PATH, current_plugin_version)
		ProjectSettings.set_initial_value(SETTING_VERSION_PATH, "")
		ProjectSettings.set_as_basic(SETTING_VERSION_PATH, true)
		ProjectSettings.add_property_info({
			"name": SETTING_VERSION_PATH,
			"type": TYPE_STRING,
		})
		ProjectSettings.set_setting(SETTING_VERSION_SYNC_PATH, false)
		ProjectSettings.set_initial_value(SETTING_VERSION_SYNC_PATH, false)
		ProjectSettings.set_restart_if_changed(SETTING_VERSION_SYNC_PATH, true)
		ProjectSettings.set_as_basic(SETTING_VERSION_SYNC_PATH, true)
		ProjectSettings.add_property_info({
			"name": SETTING_VERSION_SYNC_PATH,
			"type": TYPE_BOOL,
		})
	ProjectSettings.settings_changed.connect(_on_settings_changed)


func _remove_plugin_settings() -> void:
	if  ProjectSettings.has_setting(SETTING_VERSION_PATH):
		ProjectSettings.set_setting(SETTING_VERSION_PATH, null)
	if  ProjectSettings.has_setting(SETTING_VERSION_SYNC_PATH):
		ProjectSettings.set_setting(SETTING_VERSION_SYNC_PATH, null)
#endregion

#region --- Generic Settings Management ---
# Runs through the SETTINGS struct and applies all settings and defaults
func _prepare_settings() -> void:
	var changed := false
	for key:String in SETTINGS:
		var def:Dictionary = SETTINGS[key]
		var full_path := CONFIG_BASE + key
		var default_val = def.get("default")
		# Auto-detect type if not explicit
		var type  = def.get("type", typeof(default_val)) 
		var hint  = def.get("hint", PROPERTY_HINT_NONE)
		var basic = def.get("basic", true)
		var restart     = def.get("restart", false)
		var hint_string = def.get("hint_string", "")
		# 1. Create/Set Default if missing
		if not ProjectSettings.has_setting(full_path):
			ProjectSettings.set_setting(full_path, default_val)
			changed = true
		# 2. Register for Editor UI
		ProjectSettings.add_property_info({
			"name": full_path,
			"type": type,
			"hint": hint,
			"hint_string": hint_string
		})
		ProjectSettings.set_initial_value(full_path, default_val)
		ProjectSettings.set_restart_if_changed(full_path, restart)
		ProjectSettings.set_as_basic(full_path, basic)
	if changed:
		ProjectSettings.save()


func _remove_settings() -> void:
	var changed := false
	for key:String in SETTINGS:
		var full_path:String = CONFIG_BASE + key
		if  ProjectSettings.has_setting(full_path):
			ProjectSettings.set_setting(full_path, null)
			changed = true
	if changed:
		ProjectSettings.save()


func _prepare_autoloads() -> void:
	for a:Array in AUTOLOADS:
		_add_autoload(a[0], a[1])


func _remove_autoloads() -> void:
	for a:Array in AUTOLOADS:
		remove_autoload_singleton(a[0])


# Safely add an autoload (avoiding to add it again if it exists)
func _add_autoload(name:String, path:String) -> void:
	var full_key:String = "autoload/" + name
	if ProjectSettings.has_setting(full_key):
		var current_val:String = str(ProjectSettings.get_setting(full_key)).trim_prefix("*")
		var resolved_path:String = current_val
		# Godot 4: Convert uid:// string back to a usable res:// path
		if current_val.begins_with("uid://"):
			var id:int = ResourceUID.text_to_id(current_val)
			if id != ResourceUID.INVALID_ID:
				resolved_path = ResourceUID.get_id_path(id)
		if resolved_path == path:
			return # Exit here if the autoload already exists and is the same path
	add_autoload_singleton(name, path)


# Safely add a project setting and return true if setting has been changed/added
func _set_project_setting(name:String, value:Variant) -> bool:
	if !ProjectSettings.has_setting(name) || ProjectSettings.get_setting(name) != value:
		ProjectSettings.set_setting(name, value)
		return true
	return false
#endregion
