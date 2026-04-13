## Header resource controlling the [LobbyHeaderColumn]s of the lobby
## (their order, min_width and visibility).
@tool
class_name LobbyHeader
extends Resource

var _columns:Array[LobbyHeaderColumn] = []
## The columns of the lobby. Feel free to hide and reorder at will!
@export var columns:Array[LobbyHeaderColumn] = []:
	get: return _columns
	set(v): 
		if !_in_constructor:
			_apply_columns(v)
			emit_changed()

## The column to sort when the lobby gets opened for the first time in a scene.
@export_enum(
	ApiConst.NO_SORTING,
	"join", 
	"name", 
	"players", 
	"state", 
	"creator", 
	"opens", 
	"closes", 
	"info", 
	"result") var default_sort:String = "join"
## The scene to use as header panel.[br]
## [color=orange]NOTE:[/color] The root element must be a [PanelContainer]!
@export  var header_panel:PackedScene = ApiConst.DEFAULT_LOBBY_HEADER_PANEL
## The scene to use as header button.[br]
## [color=orange]NOTE:[/color] The root element must be a [Button]!
@export  var header_button:PackedScene = ApiConst.DEFAULT_LOBBY_HEADER_BUTTON
## The scene to use as item panel (one data row).[br]
## [color=orange]NOTE:[/color] The root element must be a [PanelContainer]!
@export  var item_panel:PackedScene   = ApiConst.DEFAULT_LOBBY_ITEM_PANEL

var _fixed_count := 0
var _in_constructor := true


func _init():
	if _columns.is_empty():
		_fill_defaults()
	_fixed_count = _columns.size()
	_in_constructor = false


func _fill_defaults() -> void:
	_columns.clear()
	_columns.append(LobbyHeaderColumn.new("join"   , HORIZONTAL_ALIGNMENT_CENTER, true, false))
	_columns.append(LobbyHeaderColumn.new("name"   , HORIZONTAL_ALIGNMENT_LEFT))
	_columns.append(LobbyHeaderColumn.new("players", HORIZONTAL_ALIGNMENT_CENTER, true, false))
	_columns.append(LobbyHeaderColumn.new("state"  , HORIZONTAL_ALIGNMENT_CENTER))
	_columns.append(LobbyHeaderColumn.new("creator", HORIZONTAL_ALIGNMENT_LEFT))
	_columns.append(LobbyHeaderColumn.new("opens"  , HORIZONTAL_ALIGNMENT_CENTER, true, false))
	_columns.append(LobbyHeaderColumn.new("closes" , HORIZONTAL_ALIGNMENT_CENTER, true, false))
	_columns.append(LobbyHeaderColumn.new("info"   , HORIZONTAL_ALIGNMENT_CENTER, false))
	_columns.append(LobbyHeaderColumn.new("result" , HORIZONTAL_ALIGNMENT_CENTER, true, false))
	for c in _columns:
		c._set_defaults(ApiConst.DEFAULT_LOBBY_ITEM_CONTROLS[c.name])
	_connect_columns()

# The core logic to enforce fixed size but allow reordering
func _apply_columns(new_val:Array[LobbyHeaderColumn]) -> void:
	if new_val.size() == _fixed_count:
		_columns = new_val
		_connect_columns()
		return
	if new_val.size() > _fixed_count:
		# We simply ignore the added element and keep the old state
		# Or specifically: we take the first 5 elements if it was a bulk paste
		# But usually for drag-drop reordering, size doesn't change.
		# If user clicked "+", new_val has a null/new item at end. We chop it.
		if G.is_editor_context:
			push_error("LobbyHeader: Adding columns is not allowed.")
			notify_property_list_changed() 
		if _columns.size() == _fixed_count:
			return
		else:
			new_val.resize(_fixed_count)
			_columns = new_val
			_connect_columns()
			return
	# 3. Case: Editor tried to delete something (size < 5)
	if new_val.size() < _fixed_count:
		if G.is_editor_context:
			push_error("LobbyHeader: Deleting columns is not allowed.")
			notify_property_list_changed()
		if _columns.size() == _fixed_count:
			return 
		_fill_defaults()


func _connect_columns() -> void:
	for col in _columns:
		if not col: continue
		if !col.changed.is_connected(_on_column_changed):
			col.changed.connect(_on_column_changed)


func _on_column_changed() -> void:
	emit_changed()

