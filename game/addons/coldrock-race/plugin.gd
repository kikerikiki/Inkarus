@tool
extends EditorPlugin

#region Settings Definition
## The name of the plugin is also the name of the settings section in the ProjectSettings.
const PLUGIN_NAME := "race"
## Combined name of coldrock + plugin name. Resolves to [code]"coldrock/PLUGIN_NAME"[/code].
const CONFIG_BASE := "coldrock/%s/"%PLUGIN_NAME

# Definition of all settings. 
# Key = Relative Path, Value = Property Attributes
# See the examples below on how to add hints and hint_strings.
# Remove all the blueprint settings afterwards, just keep your own in here!
const SETTINGS := {
	#"path/to/setting/setting_name": {
		#"default": "",
		#"type": TYPE_STRING,  # also TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_DICTIONARY, TYPE_ARRAY
		#"basic": true,        # optional. set to false to make is an "advanced setting"
		#"restart": false,     # optional. set to true to show "restart required" snackbar in settings
	#},
	#"how/to/create/dropdowns": {
		#"default": 0,
		#"type": TYPE_INT,
		#"hint": PROPERTY_HINT_ENUM,
		#"hint_string": "EnumName1, EnumName2, EnumName3" # Equivalent to 0,1,2
	#},
}

# Definition of all autoload singletons.
# Each entry is an array with 2 values: 
# 1. global variable name
# 2. path to the tscn file to set as autoload singleton
const AUTOLOADS := [
	[ "Race", "res://addons/coldrock-race/race/RaceManager.gd" ],
]
#endregion


func _enter_tree() -> void:
	_prepare_settings()  # Setup Project Settings (do not remove this!)
	_prepare_autoloads() # Add all defined autoload singletons (do not remove this!)


func _exit_tree() -> void:
	pass


func _disable_plugin() -> void:
	_remove_settings()
	_remove_autoloads()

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
