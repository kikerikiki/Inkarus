@tool
class_name LobbyItemButton
extends Button

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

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
	var rv := false
	var textbefore := text
	text = tr(get_meta(TranslationManager.META_TRANS_KEY))
	match session_field:
		"join":
			var id    := _session_row.get("game_sessionid", -1) as int
			var state := _session_row.get("state", -1) as int
			var lobby := get_meta(ApiConst.API_META_LOBBY_NAME) as ApiLobbyNode
			var cur   := Api.game_session.current
			var visbefore = visible
			if lobby != null:
				disabled = !(
					state == 0 || 
					(lobby.can_join_running && state == 1) ||
					(state == 1 && cur != null && cur.game_sessionid == id)
				)
				modulate.a = 0.0 if disabled else 1.0
				mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
			rv = (visbefore != visible)
		"info":
			pass # no special action at the moment
	return (rv || text != textbefore)
