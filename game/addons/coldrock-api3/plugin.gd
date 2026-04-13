@tool
extends EditorPlugin

## The path in the plugin where translations are stored
const TRANSLATION_ROOT := "res://addons/coldrock-api3/translations/"

#region Settings and Autoload Definition
## The name of the plugin is also the name of the settings section in the ProjectSettings.
const PLUGIN_NAME := "api"
## Combined name of coldrock + plugin name. Resolves to [code]"coldrock/PLUGIN_NAME"[/code].
const CONFIG_BASE := "coldrock/%s/"%PLUGIN_NAME

const SETTINGS := {
	# Runtime Group
	"runtime/game_guid": {
		"default": "",
		"type": TYPE_STRING
	},
	"runtime/export_server": {
		"default": "PROD",
		"type": TYPE_STRING
	},
	"runtime/debug_log_level": {
		"default": 0,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": "Off,Activity only,Full incl. Responses"
	},
	"runtime/auto_login": {
		"default": false,
		"type": TYPE_BOOL
	},
	"game_configuration/load_cloud_configuration": {
		"default": true,
		"type": TYPE_BOOL
	},
	"game_configuration/auto_update_configuration": {
		"default": true,
		"type": TYPE_BOOL
	},
	"game_configuration/update_interval_secs": {
		"default": 300,
		"type": TYPE_INT
	},
	# Dev Server Group
	"servers/ide_server": {
		"default": "LOCAL",
		"type": TYPE_STRING
	},
	"servers/server_list": {
		"default": ApiConst.CONFIG_DEFAULT_SERVERS,
		"type": TYPE_DICTIONARY
	},
	"servers/dev_hosts": {
		"default": ApiConst.CONFIG_DEFAULT_DEV_HOSTS,
		"type": TYPE_DICTIONARY
	},
}

const AUTOLOADS := [
	[ "Api", "res://addons/coldrock-api3/nodes/Api3Autoload.tscn" ],
]
#endregion


func _enter_tree():
	TranslationManager.add_translations(TRANSLATION_ROOT)
	_prepare_settings()
	_prepare_autoloads()


func _exit_tree():
	pass


func _disable_plugin() -> void:
	TranslationManager.remove_translations(TRANSLATION_ROOT)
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


# Removes all settings added by this plugin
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
		if current_val.begins_with("uid://"):
			var id:int = ResourceUID.text_to_id(current_val)
			if id != ResourceUID.INVALID_ID:
				resolved_path = ResourceUID.get_id_path(id)
		if resolved_path == path:
			return
		else:
			print("Plugin: Path mismatch for %s. Found: %s, Target: %s" % [name, resolved_path, path])
	add_autoload_singleton(name, path)


# Safely add a project setting and return true if setting has been changed/added
func _set_project_setting(name:String, value:Variant) -> bool:
	if !ProjectSettings.has_setting(name) || ProjectSettings.get_setting(name) != value:
		ProjectSettings.set_setting(name, value)
		return true
	return false
#endregion
