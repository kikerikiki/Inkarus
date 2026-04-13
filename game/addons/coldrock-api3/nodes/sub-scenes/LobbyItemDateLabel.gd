@tool
class_name LobbyItemDateLabel
extends Label

var _header_col:LobbyHeaderColumn = null
var _session_row:Dictionary = {}
var _session_field:String = ""

## used by the column sort algorithm
var sort_value:int = 0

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
	var utc_str = game_session_row.get(session_field, "")
	var newtext = _get_smart_local_datetime(utc_str) if utc_str != null else "-"
	var rv = newtext != text
	text = newtext
	return rv


func _get_smart_local_datetime(utc_string:String) -> String:
	sort_value = Time.get_unix_time_from_datetime_string(utc_string)
	var timezone := Time.get_time_zone_from_system()
	var bias_seconds := int(timezone["bias"]) * 60
	sort_value += bias_seconds # we add our timezone so we get local time
	var target_dt := Time.get_datetime_dict_from_unix_time(sort_value)
	var now_dt := Time.get_datetime_dict_from_system()
	var lobby := get_meta(ApiConst.API_META_LOBBY_NAME, null) as ApiLobbyNode
	if (target_dt.year == now_dt.year && 
		target_dt.month == now_dt.month && 
		target_dt.day == now_dt.day):
		# It's today, so return only Time: "18:15"
		return _get_formatted_time(lobby, target_dt.hour, target_dt.minute)
	else:
		# Return Compact Date + Time: "04.02. 18:15"
		return "%s %s"%[_get_formatted_date(lobby, target_dt.day, target_dt.month), _get_formatted_time(lobby, target_dt.hour, target_dt.minute)]


func _get_formatted_date(lobby:ApiLobbyNode, day, month) -> String:
	return "%02d.%02d."%[day, month] if lobby.time_format == 0 else "%d/%d"%[month, day]


func _get_formatted_time(lobby:ApiLobbyNode, hour, minute) -> String:
	if lobby.time_format == 0:
		return "%02d:%02d"%[hour, minute]
	else:
		var suffix := "AM" if hour < 12 else "PM"
		var hour_12 := (hour as int) % 12
		if hour_12 == 0: hour_12 = 12
		return "%d:%02d %s" % [hour_12, minute, suffix]
