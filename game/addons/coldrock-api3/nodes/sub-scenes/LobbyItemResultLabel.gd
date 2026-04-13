@tool
class_name LobbyItemResultLabel
extends Label

## Self responsible for coloring the text
var ignore_parent_coloring:bool = false

var _header_col:LobbyHeaderColumn = null
var _session_row:Dictionary = {}
var _session_field:String = ""


## Update existing data with a new Api row.
func update_data(game_session_row:Dictionary = {}) -> bool:
	var dict = _session_row if game_session_row.is_empty() else game_session_row
	return set_data(dict, _session_field, _header_col)


## Retrieve the stored Api row.
func get_data() -> Dictionary:
	return _session_row


## Assign new data: The Api row, the field and the column resource.
func set_data(
	game_session_row:Dictionary, 
	session_field:String, 
	header_column:LobbyHeaderColumn
) -> bool:
	_session_row = game_session_row
	_session_field = session_field
	_header_col = header_column
	var newtext = _get_formatted_result()
	var rv = newtext != text
	text = newtext
	return rv


func _get_formatted_result() -> String:
	var res = _session_row.result
	if res:
		var e:EventArgs = EventArgs.new()
		e.session = _session_row
		e.result  = ""
		e.color   = Color.WHITE
		var lobby := get_meta(ApiConst.API_META_LOBBY_NAME, null) as ApiLobbyNode
		lobby.on_format_result.emit(e)
		ignore_parent_coloring = false
		if e.color:
			ignore_parent_coloring = (e.color != Color.WHITE)
			add_theme_color_override("font_color", e.color)
		return e.result
	return ""
