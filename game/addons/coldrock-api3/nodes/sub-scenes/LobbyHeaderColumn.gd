## One column header of the [LobbyHeader].
@tool
class_name LobbyHeaderColumn
extends Resource

static var _allowed_names:Array[String] = [
	"name", "players", "creator", "join", "result", 
	"opens", "closes", "info", "state"
]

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
## Text alignment of this column
@export_enum("Left","Center","Right","Fill") var alignment:int = 0:
	set(v): alignment = v; emit_changed()
## The minimum width of this column.
@export  var min_width := 64:
	set(v): min_width = v; emit_changed()
## Show/hide this columns.
@export  var visible := true:
	set(v): visible = v; emit_changed()
## Set to [code]true[/code] to sort the list by this column when clicked.
@export  var sort_on_click := true:
	set(v): sort_on_click = v; emit_changed()
## Default sort order for this column
@export var ascending:bool = true
## The control [PackedScene] to use to render the items of this column.
@export  var item_control:PackedScene

func _init(colname:String = "", align:int = 0, sortable:bool = true, default_ascending:bool = true) -> void:
	name = colname
	if text.is_empty():
		text = "API_SESSION_FIELD_" + colname.to_upper()
	alignment = align
	sort_on_click = sortable
	ascending = default_ascending
	_in_constructor = false

func _set_defaults(default_control:PackedScene) -> void:
	resource_name = name
	resource_local_to_scene = true
	if item_control == null:
		item_control = default_control
	emit_changed()
