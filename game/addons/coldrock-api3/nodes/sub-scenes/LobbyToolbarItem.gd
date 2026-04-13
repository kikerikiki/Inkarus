@tool
class_name LobbyToolbarItem
extends Resource

static var _allowed_names:Array[String] = [
	"newgame", "name", "creator", "page", "refresh"
]

enum StretchMode {
	FIXED,    ## The item stays exactly at min_width (e.g. Buttons).
	FLEXIBLE  ## The item grows to fill space (e.g. Search Bars).
}

var _in_constructor := true

## The name of this element (read only).[br]
## This is the name of the Api field in a lobby record.
@export  var name := "":
	set(v): 
		name = v if _in_constructor || _allowed_names.has(v) else name
		resource_name = name
		emit_changed()
## The display text of the column. This value is auto-translated.
@export  var text := "":
	set(v): text = v; emit_changed()
## The minimum width of this column.
@export  var min_width := 64:
	set(v): min_width = v; emit_changed()
## Set the autosizing mode of this item.[br]
## [param FIXED]: The item will have at least its min_width as width (absolute).[br]
## [param FLEXIBLE]: The item take up space as much as it can get in relation to 
## all other FLEXIBLE items in the toolbar.
@export var stretch_mode:StretchMode = StretchMode.FIXED
## Show/hide this columns.
@export  var visible := true:
	set(v): visible = v; emit_changed()
## The control [PackedScene] used to render this item in the toolbar.
@export  var item_control:PackedScene

func _init(
	itemname:String = "", 
	minwidth:int = 64, 
	stretchmode:StretchMode = StretchMode.FIXED
) -> void:
	name = itemname
	if text.is_empty():
		text = "API_TOOLBAR_ITEM_" + itemname.to_upper()
	min_width = minwidth
	stretch_mode = stretchmode
	_in_constructor = false

func _set_defaults(default_control:PackedScene) -> void:
	resource_name = name
	resource_local_to_scene = true
	if item_control == null:
		item_control = default_control
	emit_changed()
