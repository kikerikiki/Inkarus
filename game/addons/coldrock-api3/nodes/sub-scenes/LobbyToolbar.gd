## Toolbar resource controlling the items in the toolbar
@tool
class_name LobbyToolbar
extends Resource

var _items:Array[LobbyToolbarItem] = []
## The items of the toolbar. Feel free to hide and reorder at will!
@export var items:Array[LobbyToolbarItem] = []:
	get: return _items
	set(v): 
		if !_in_constructor:
			_apply_items(v)
			emit_changed()

## If the "New Game" button is set to be visible, you may link a
## [code].tscn[/code] file here. If set, the button will automatically
## launch the scene.[br]
## [color=orange]KEEP IN MIND:[/color] If you set a scene here, the 
## [signal ApiLobbyToolbarNode.on_create_game_pressed]
## is pure informational then.[br]
## It will be emitted before the scene changes.
@export_file("*.tscn") var new_game_scene:String = ""

var _fixed_count := 0
var _in_constructor := true

func _init():
	if _items.is_empty():
		_fill_defaults()
	_fixed_count = _items.size()
	_in_constructor = false


func _fill_defaults() -> void:
	_items.clear()
	_items.append(LobbyToolbarItem.new("newgame"))
	_items.append(LobbyToolbarItem.new("name", 256, LobbyToolbarItem.StretchMode.FLEXIBLE))
	_items.append(LobbyToolbarItem.new("creator", 256, LobbyToolbarItem.StretchMode.FLEXIBLE))
	_items.append(LobbyToolbarItem.new("page", 112))
	_items.append(LobbyToolbarItem.new("refresh"))
	for c in _items:
		c._set_defaults(ApiConst.DEFAULT_TOOLBAR_ITEM_CONTROLS[c.name])
	_connect_items()

func _apply_items(new_val:Array[LobbyToolbarItem]) -> void:
	if new_val.size() == _fixed_count:
		_items = new_val
		_connect_items()
		return
	if new_val.size() > _fixed_count:
		if G.is_editor_context:
			push_error("LobbyToolbar: Adding items is not allowed.")
			notify_property_list_changed() 
		if _items.size() == _fixed_count:
			return
		else:
			new_val.resize(_fixed_count)
			_items = new_val
			_connect_items()
			return
	if new_val.size() < _fixed_count:
		if G.is_editor_context:
			push_error("LobbyToolbar: Deleting items is not allowed.")
			notify_property_list_changed()
		if _items.size() == _fixed_count:
			return 
		_fill_defaults()


func _connect_items() -> void:
	for item in _items:
		if not item: continue
		if !item.changed.is_connected(_on_item_changed):
			item.changed.connect(_on_item_changed)


func _on_item_changed() -> void:
	emit_changed()

