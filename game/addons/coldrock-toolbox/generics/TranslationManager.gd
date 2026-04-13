## Allows you to add any [code]*.translation[/code] files to the ProjectSettings.[br]
## Mostly used in Plugins to add their local translation files but it can be used
## in the game code too.
class_name TranslationManager
extends Object

## Location of the localizations in the project settings
const PROJECT_LOCALES := "internationalization/locale/translations"
## Controls may store their text keys in a meta key. The preview panel picks them up.
const META_TRANS_KEY  := "_translation_text_key"


# Static array is shared across all calls, so we must filter by path!
static var _translations:Dictionary = {}
# Holds all known locales
static var _locales:Array[String] = []


## Get the array of known locales.
static func get_locales() -> Array[String]:
	return _locales


## Translate the specified string through the local cached translations.[br]
## This function is mostly used in plugins as the [code]tr()[/code] method does
## not work for [code]@tool[/code] scripts while running in the IDE.
static func translate(key:String, locale:String = "en") -> String:
	if !G.is_editor_context:
		return key
	var rv := ""
	var to_search := _translations.get(locale, []) as Array
	for t:Translation in to_search:
		rv = t.get_message(key)
		if not rv.is_empty():
			break
	return rv if not rv.is_empty() else key


## Recursively add all [code]*.translation[/code] files in the given path
## to the Localization tab of the project settings.
static func add_translations(path:String) -> void:
	remove_translations(path, false)
	var current_translations:Array = ProjectSettings.get_setting(PROJECT_LOCALES, [])
	var changed := _scan_translations_recursive(path, current_translations)
	if changed:
		ProjectSettings.set_setting(PROJECT_LOCALES, current_translations)
		if G.is_editor_context:
			ProjectSettings.save()
	_update_translation_server()


## Recursively remove all [code]*.translation[/code] files in the given path
## from the Localization tab of the project settings.
static func remove_translations(path:String, save_settings:bool = true) -> void:
	for key:String in _translations.keys():
		var arr:Array = _translations.get(key, [])
		for i in range(arr.size() - 1, -1, -1):
			var tran:Translation = arr[i]
			if tran.resource_path.begins_with(path):
				TranslationServer.remove_translation(tran)
				arr.remove_at(i)
		if arr.is_empty():
			_translations.erase(key)
		else:
			_translations[key] = arr
	var settings_changed := false
	var current_translations:Array = ProjectSettings.get_setting(PROJECT_LOCALES, [])
	for i in range(current_translations.size() - 1, -1, -1):
		if current_translations[i].begins_with(path):
			current_translations.remove_at(i)
			settings_changed = true
	if settings_changed:
		ProjectSettings.set_setting(PROJECT_LOCALES, current_translations)
		if save_settings and G.is_editor_context:
			ProjectSettings.save()
		_update_translation_server()


static func _scan_translations_recursive(path:String, settings:Array) -> bool:
	var rv := false
	var dir := DirAccess.open(path)
	if dir:
		for file_name in dir.get_files():
			if file_name.ends_with(".translation"):
				var full_name = path.path_join(file_name)
				var locale := file_name.get_basename().get_extension()
				if not locale.is_empty():
					_preload_translation(locale, full_name)
					if not locale in _locales:
						_locales.append(locale)
				if not full_name in settings:
					rv = true
					settings.append(full_name)
		for dir_name in dir.get_directories():
			rv = rv or _scan_translations_recursive(path.path_join(dir_name), settings)
	return rv


static func _update_translation_server() -> void:
	TranslationServer.set_locale(TranslationServer.get_locale())
	TranslationServer.emit_signal("translation_changed")


static func _preload_translation(locale:String, full_name:String) -> void:
	var tran := ResourceLoader.load(
		full_name, "Translation", 
		ResourceLoader.CACHE_MODE_IGNORE
	) as Translation
	if tran:
		TranslationServer.add_translation(tran)
		var arr:Array = _translations.get(locale, [])
		arr.append(tran)
		_translations[locale] = arr
