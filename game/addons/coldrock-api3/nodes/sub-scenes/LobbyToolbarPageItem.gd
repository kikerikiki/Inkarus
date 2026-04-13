extends HBoxContainer

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

const PAGING_COOLDOWN := 1.50

var _tb:ApiLobbyToolbarNode
var _last_page := 0
var _in_constructor := true
var _in_cooldown := false

var max_page:int:
	get: return Api.game_lobby.current.total_pages


func _ready() -> void:
	await get_tree().process_frame
	if !_ensure_lobby():
		return
	%Page.text = str(_tb.lobby_view.fetch_page)
	_set_buttons()
	_in_constructor = false


func _ensure_lobby() -> bool:
	if _tb == null:
		_tb = get_meta(ApiConst.API_META_TOOLBAR_NAME) as ApiLobbyToolbarNode
		if _tb == null:
			Api.write_err("Toolbar meta not set in Paging!")
			return false
		else:
			_tb.on_toolbar_enabled.connect(_set_buttons)
			Api.game_lobby.on_lobby_data_received.connect(_set_buttons)
			Api.game_lobby.on_lobby_poll_completed.connect(func(b): _set_buttons())
	return true


func _get_page() -> int:
	var s = %Page.text as String
	return int(s) if s.is_valid_int() else 1


func _set_page(p:int) -> void:
	if p < 1 || p > max_page:
		return
	%Page.text = str(p)
	_apply_text_to_lobby(_get_page())
	_in_cooldown = true
	_set_buttons()
	await G.delay(PAGING_COOLDOWN)
	_in_cooldown = false
	_set_buttons()


func _apply_text_to_lobby(new_page:int) -> void:
	if !_ensure_lobby():
		return
	_set_buttons()
	if _tb.lobby_view.fetch_page != new_page:
		_tb.lobby_view.fetch_page = new_page


func _set_buttons() -> void:
	var p = _get_page()
	var force_disabled = (_in_cooldown || _tb.disabled)
	%First.disabled = (force_disabled || p == 1)
	%Prev.disabled  = (force_disabled || p == 1)
	%Next.disabled  = (force_disabled || p == max_page)
	%Last.disabled  = (force_disabled || p == max_page)
	
	%First.mouse_default_cursor_shape = Control.CURSOR_ARROW if %First.disabled else Control.CURSOR_POINTING_HAND
	%Prev.mouse_default_cursor_shape  = Control.CURSOR_ARROW if %Prev.disabled else Control.CURSOR_POINTING_HAND
	%Next.mouse_default_cursor_shape  = Control.CURSOR_ARROW if %Next.disabled else Control.CURSOR_POINTING_HAND
	%Last.mouse_default_cursor_shape  = Control.CURSOR_ARROW if %Last.disabled else Control.CURSOR_POINTING_HAND

	var tb_enabled = (!force_disabled && max_page > 1)
	%Page.editable = tb_enabled
	%Page.focus_mode = Control.FOCUS_ALL if tb_enabled else Control.FOCUS_NONE


func _on_first_pressed() -> void:
	_set_page(1)


func _on_prev_pressed() -> void:
	_set_page(_get_page() - 1)


func _on_next_pressed() -> void:
	_set_page(_get_page() + 1)


func _on_last_pressed() -> void:
	_set_page(max_page)


func _on_page_text_submitted(new_text: String) -> void:
	if !_ensure_lobby():
		return
	_apply_text_to_lobby(_get_page())
	if _get_page() != _last_page:
		_last_page = _get_page()
		_tb.lobby_view.refresh_lobby()


func _on_page_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			_set_page(1)
			_apply_text_to_lobby(1)
			accept_event()
