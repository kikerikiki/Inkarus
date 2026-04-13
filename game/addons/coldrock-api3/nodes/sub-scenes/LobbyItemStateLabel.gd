@tool
class_name LobbyItemStateLabel
extends Label

## Session state values.
@export var state_values:Array[int] = [ -1, 0, 1, 2 ]

## String keys for translation.
@export var state_keys:Array[String] = [ 
	"API_GAME_EXPIRED", 
	"API_GAME_WAITING", 
	"API_GAME_RUNNING", 
	"API_GAME_COMPLETED" 
]

## Colors for the states
@export var state_colors:Array[Color] = [
	Color.DIM_GRAY,     
	Color.CADET_BLUE,   
	Color.SEA_GREEN,    
	Color.YELLOW_GREEN  
]

## Fallback translate key
@export var default_text_key:String = "API_STATUS_UNKNOWN"
## Fallback color
@export var default_text_color:Color = Color.DIM_GRAY

## Self responsible for coloring the text
var ignore_parent_coloring:bool = true

## used by the column sort algorithm
var sort_value:int:
	get: return _session_row.get("state", -1)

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
	var item_text:String = default_text_key
	var item_col:Color   = default_text_color
	_session_row = game_session_row
	_session_field = session_field
	_header_col = header_column
	if game_session_row.has(session_field):
		var item_state := game_session_row.get(session_field, -1) as int
		var index := state_values.find(item_state)
		if index >= 0 and index < state_keys.size():
			item_text = state_keys[index]
			if index < state_colors.size():
				item_col = state_colors[index]
			else:
				item_col = default_text_color
		else:
			item_text = default_text_key
			item_col = default_text_color
	set_meta(TranslationManager.META_TRANS_KEY, item_text)
	var newtext = tr(item_text)
	var rv = newtext != text
	text = newtext
	modulate = item_col
	return rv
