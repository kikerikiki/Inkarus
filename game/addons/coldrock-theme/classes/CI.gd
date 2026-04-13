## The [color=orange]C[/color]rporate[color=orange]I[/color]dentity class.[br]
## Use the static [code]COLOR_*[/code] and [code]FONT_*[/code] members to access
## coldrock's CI values.[br]
## You may also your custom theme through [method register_theme_colors] 
## and [method register_scene_colors] with [CI]
## which will allow you to use your own named colors in bbcode with the [CIRichTextLabel].
@tool
class_name CI
extends Object

# Internal cache for the theme resource to avoid disk I/O on every property access
static var _theme_cache: Theme
## Holds the ci colors as [Dictionary] for bbcode translation.
static var _color_store: Dictionary[String,Color] = {
	"cimain"  : COLOR_MAIN,
	"cibright": COLOR_BRIGHT,
	"cidark"  : COLOR_DARK,
	"ciaccent": COLOR_ACCENT,
	"ciblack" : COLOR_BLACK,
	"ciwhite" : COLOR_WHITE,
}
static var _prefixes: Array[String] = ["ci"]

# the custom type containing the ci fonts and colors
const _TYPE := "coldrock"

#region manual colors
## Register a [param type_variation]'s colors to the bbcode interpretation system 
## with a custom prefix from a specified [param theme].[br]
## If you do not specify a [param theme], the project's default theme is taken. If none is set, 
## Godot's default theme will be searched for [param type_variation].[br]
## You can access the colors in the theme then through the [code]color[/code] bbcode command
## or though [method CI.get_color].[br][br]
## Example:
## [codeblock]
## # typical usage:
## CI.register_theme_colors("dungeon", "d_")
## # typical usage with a specific theme file:
## CI.register_theme_colors("dungeon", "d_", load("res://path/to/theme.tres")
## # Access the colors:
## # "d_" is your prefix, "monstername" is the name of the color in the theme
## var str = "[color=d_monstername]Ogre[/color]" 
## [/codeblock]
## [color=orange]NOTE:[/color] To access colors by name like shown above, you must use
## the [CIRichTextLabel] control and assign the string to the [member CIRichTextLabel.raw_text] property!
static func register_theme_colors(type_variation:String, prefix:String, theme:Theme = null) -> void:
	if not theme:
		theme = ThemeDB.get_project_theme()
	if not theme:
		theme = ThemeDB.get_default_theme()
	if not theme: 
		return
	var color_names = theme.get_color_list(type_variation)
	for c_name in color_names:
		var full_key = prefix + c_name
		var color_val = theme.get_color(c_name, type_variation)
		_color_store[full_key] = color_val
	if not prefix in _prefixes:
		_prefixes.append(prefix)
		_color_regex = _init_regex() # recompile regex
	_bbcode_cache.clear()
	print("CI registered prefix '%s' with %d colors."%[prefix, color_names.size()])


## Register a [param type_variation]'s colors to the bbcode interpretation system 
## with a custom prefix from the theme of a specified [param node].[br]
## The scene tree is searched recursively upwards until a theme is found.[br]
## If no [Node] in the tree has a theme assigned, the project's default theme is taken.
## If none is set, Godot's default theme will be searched for [param type_variation].[br]
## You can access the colors in the theme then through the [code]color[/code] bbcode command
## or though [method CI.get_color].[br][br]
## Example:
## [codeblock]
## # typical usage:
## CI.register_scene_colors("dungeon", "d_", self)
## # Access the colors:
## # "d_" is your prefix, "monstername" is the name of the color in the theme
## var str = "[color=d_monstername]Ogre[/color]" 
## [/codeblock]
## [color=orange]NOTE:[/color] To access colors by name like shown above, you must use
## the [CIRichTextLabel] control and assign the string to the [member CIRichTextLabel.raw_text] property!
static func register_scene_colors(type_variation:String, prefix:String, node:Node) -> void:
	var current = node
	while current:
		if "theme" in current and current.theme != null:
			current = current.theme
			break
		current = current.get_parent()
	if not current:
		current = ThemeDB.get_project_theme()
	if not current:
		current = ThemeDB.get_default_theme()
	register_theme_colors(type_variation, prefix, current)


## Get a stored theme color by its name (incl. the prefix!)
## or pure [color=magenta]Magenta[/color] if not found.
static func get_color(name:String) -> Color:
	return _color_store.get(name, Color.MAGENTA)


## Get a hex-string for a named color (without the [code]#[/code] prefix).
static func get_color_hex(name:String, with_alpha:bool = true) -> String:
	return _color_store.get(name, Color.MAGENTA).to_html(with_alpha)

#endregion

#region ci-colors
## Get the coldrock main color.
static var COLOR_MAIN: Color:
	get: return _get_color("main")

## Get the coldrock bright color.
static var COLOR_BRIGHT: Color:
	get: return _get_color("bright")

## Get the coldrock dark color.
static var COLOR_DARK: Color:
	get: return _get_color("dark")

## Get the coldrock black color.
static var COLOR_BLACK: Color:
	get: return _get_color("black")

## Get the coldrock white color.
static var COLOR_WHITE: Color:
	get: return _get_color("white")

## Get the coldrock accent color.
static var COLOR_ACCENT: Color:
	get: return _get_color("accent")
#endregion

#region ci-fonts
## Get the coldrock clean font.
static var FONT_CLEAN: Font:
	get: return _get_font("clean")

## Get the coldrock playful font.
static var FONT_PLAYFUL: Font:
	get: return _get_font("playful")

## Get the coldrock headline font.
static var FONT_HEADLINE: Font:
	get: return _get_font("headline")

## Get the coldrock company font.
static var FONT_COMPANY: Font:
	get: return _get_font("company")

## Get the coldrock straight mono font.
static var FONT_MONO: Font:
	get: return _get_font("mono")

## Get the coldrock playful mono font.
static var FONT_MONO_PLAYFUL: Font:
	get: return _get_font("mono_playful")
#endregion

#region _helpers
static func _get_theme() -> Theme:
	if _theme_cache:
		return _theme_cache
	var path: String = ProjectSettings.get_setting("gui/theme/custom")
	if path.is_empty() or path == "res://":
		return null
	_theme_cache = load(path)
	return _theme_cache

static func _get_color(prop_name: String) -> Color:
	var t := _get_theme()
	if t and t.has_color(prop_name, _TYPE):
		return t.get_color(prop_name, _TYPE)
	#push_warning("ColdrockTheme: Color '%s' missing in theme type '%s'"%[prop_name, _TYPE])
	return Color.MAGENTA # Visual debugging: Magenta = Error

static func _get_font(prop_name: String) -> Font:
	var t := _get_theme()
	if t and t.has_font(prop_name, _TYPE):
		return t.get_font(prop_name, _TYPE)
	#push_warning("ColdrockTheme: Font '%s' missing in theme type '%s'"%[prop_name, _TYPE])
	return SystemFont.new()
#endregion

#region bbcode translation
static var _bbcode_cache: Dictionary = {}
const MAX_CACHE_SIZE = 500
static var _color_regex: RegEx = _init_regex()

static func _init_regex() -> RegEx:
	var re = RegEx.new()
	# Pre-compiling happens here only once!
	re.compile("\\[color=(?<name>(?:" + "|".join(_prefixes) + ")\\w+)\\]")
	return re


static func _process_bbcode(input:String) -> String:
	if not "[color=" in input:
		return input
	if _bbcode_cache.has(input):
		return _bbcode_cache[input]
	if _bbcode_cache.size() > MAX_CACHE_SIZE:
		_bbcode_cache.clear()
	var matches := _color_regex.search_all(input)
	if matches.is_empty():
		return input
	var rv := input
	var processed_tags:Dictionary = {}
	for m in matches:
		var tag_str := m.get_string()
		# Only process each exact tag once, replace() handles all occurrences globally
		if not processed_tags.has(tag_str):
			processed_tags[tag_str] = true
			var key := m.get_string("name")
			if _color_store.has(key):
				var hex_replacement := "[color=#" + _color_store[key].to_html(false) + "]"
				rv = rv.replace(tag_str, hex_replacement)
	_bbcode_cache[input] = rv
	return rv

#endregion
