extends HBoxContainer

var _tb:ApiLobbyToolbarNode
var _last_text:String = ""


func _text_changed(new_text:String) -> void:
	if !_ensure_lobby():
		return
	_apply_text_to_lobby(new_text)


func _text_submitted(new_text:String) -> void:
	if !_ensure_lobby():
		return
	_apply_text_to_lobby(new_text)
	if new_text != _last_text:
		_last_text = new_text
		_tb.lobby_view.refresh_lobby()


func _ensure_lobby() -> bool:
	if _tb == null:
		_tb = get_meta(ApiConst.API_META_TOOLBAR_NAME) as ApiLobbyToolbarNode
		if _tb == null:
			return false
	return true


func _apply_text_to_lobby(new_text:String) -> void:
	if !_ensure_lobby():
		return
	if _tb.lobby_view.find_game_name != new_text:
		_tb.lobby_view.find_game_name = new_text


func _on_text_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			%Text.text = ""
			_text_submitted("")
			accept_event()
