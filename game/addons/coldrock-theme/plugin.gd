@tool
class_name ColdrockThemePlugin
extends EditorPlugin

## The constant path to the theme setting in Godot project settings.
const SETTING_THEME      := "gui/theme/custom"
## The constant path to the font setting in Godot project settings.
const SETTING_FONT       := "gui/theme/custom_font"
## The exact path to the corporate theme resource.
const THEME_PATH         := "res://addons/coldrock-theme/assets/coldrock_theme.tres"
## The exact path to the corporate default font resource.
const FONT_PATH          := "res://addons/coldrock-theme/assets/fonts/clean.ttf"
## The exact path to the custom theme if a user wants an override.
const LOCAL_THEME_PATH   := "res://game_theme.tres"
## The ProjectSettings path to the bool switch defining custom theming.
const SETTING_PATH        = "coldrock/theme/use_coldrock_default_theme"
## Fake Setting to show some documentation in the settings window
const SETTING_INFO       := "coldrock/theme/_INFO_README"
## Documentation text
const SETTINGS_DOCS      := ("Deactivate this to receive a copy of the coldrock default theme in the project " +
	"root folder named 'game_theme.tres'.\n" +
	"You may then freely customize your theme in the private, game-specific copy without modifying " +
	"anything in the plugin source.\n" +
	"Re-enabling this will not cause your custom file to be deleted but the global default-theme " +
	"setting will be reverted to the coldrock default theme.")

var _last_theme_setting_state: bool

func _enter_tree() -> void:
	_add_theme_settings()
	var changed := false
	if ProjectSettings.get_setting(SETTING_PATH, true):
		if (FileAccess.file_exists(THEME_PATH) and 
			ProjectSettings.get_setting(SETTING_THEME) != THEME_PATH):
			ProjectSettings.set_setting(SETTING_THEME, THEME_PATH)
			changed = true
		if (FileAccess.file_exists(FONT_PATH) and 
			ProjectSettings.get_setting(SETTING_FONT) != FONT_PATH):
			ProjectSettings.set_setting(SETTING_FONT, FONT_PATH)
			changed = true
	if changed:
		_save_settings()
	print("Coldrock Theme and Global Font activated.")


func _exit_tree() -> void:
	_remove_settings_listener()


func _disable_plugin() -> void:
	var changed := false
	if ProjectSettings.get_setting(SETTING_THEME) == THEME_PATH:
		ProjectSettings.set_setting(SETTING_THEME, "")
	if ProjectSettings.get_setting(SETTING_FONT) == FONT_PATH:
		ProjectSettings.set_setting(SETTING_FONT, "")
	_remove_theme_settings()
	_save_settings()


func _save_settings() -> void:
	var err = ProjectSettings.save()
	if err != OK:
		push_error("Coldrock Architecture: Failed to save Project Settings!")


func _add_theme_settings() -> void:
	# Documentation
	ProjectSettings.set_setting(SETTING_INFO, SETTINGS_DOCS)
	ProjectSettings.set_initial_value(SETTING_INFO, SETTINGS_DOCS)
	ProjectSettings.add_property_info({
		"name": SETTING_INFO,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_MULTILINE_TEXT
	})
	ProjectSettings.set_as_basic(SETTING_INFO, true)
	# The real setting
	if not ProjectSettings.has_setting(SETTING_PATH):
		ProjectSettings.set_setting(SETTING_PATH, true)
	ProjectSettings.set_initial_value(SETTING_PATH, true)
	ProjectSettings.set_as_basic(SETTING_PATH, true)
	ProjectSettings.add_property_info({
		"name": SETTING_PATH,
		"type": TYPE_BOOL,
	})
	_last_theme_setting_state = ProjectSettings.get_setting(SETTING_PATH) # initial value to detect changes
	_save_settings()
	ProjectSettings.settings_changed.connect(_on_settings_changed)


func _remove_theme_settings() -> void:
	if  ProjectSettings.has_setting(SETTING_PATH):
		ProjectSettings.set_setting(SETTING_PATH, null)
	if  ProjectSettings.has_setting(SETTING_INFO):
		ProjectSettings.set_setting(SETTING_INFO, null)


func _remove_settings_listener() -> void:
	ProjectSettings.settings_changed.disconnect(_on_settings_changed)


func _on_settings_changed() -> void:
	var current_readme = ProjectSettings.get_setting(SETTING_INFO)
	if current_readme != SETTINGS_DOCS:
		ProjectSettings.set_setting(SETTING_INFO, SETTINGS_DOCS)
	_process_settings_update.call_deferred()


func _process_settings_update() -> void:
	var current_state = ProjectSettings.get_setting(SETTING_PATH)
	if current_state != _last_theme_setting_state:
		_last_theme_setting_state = current_state
		if not current_state:
			_handover_theme_to_developer()
		else:
			_restore_default_theme()
		print("Custom theme %s"%("deactivated" if not current_state else "activated"))


func _handover_theme_to_developer() -> void:
	var existed := FileAccess.file_exists(LOCAL_THEME_PATH)
	var original := load(THEME_PATH) as Theme
	if original:
		var duplicate := original.duplicate(true)
		var err = ResourceSaver.save(duplicate, LOCAL_THEME_PATH)
		if err != OK:
			push_error("Error duplicating theme: ", err)
	ProjectSettings.set_setting("gui/theme/custom", LOCAL_THEME_PATH)
	ProjectSettings.save()
	EditorInterface.get_base_control().accept_event()
	if not existed:
		EditorInterface.get_resource_filesystem().scan()
		await EditorInterface.get_resource_filesystem().resources_reimported
		OS.alert("The coldrock default theme has been copied\nto 'res://game_theme.tres' (if it didn't already exist)\nand has been set as project standard.\n\nYou may freely edit it!", "Theme-Handover successful")


func _restore_default_theme() -> void:
	ProjectSettings.set_setting("gui/theme/custom", THEME_PATH)
	ProjectSettings.save()
	OS.alert("The coldrock default theme has been restored.\nYour 'game_theme.tres' has not been deleted in case you change your mind.", "Theme-Restore")
