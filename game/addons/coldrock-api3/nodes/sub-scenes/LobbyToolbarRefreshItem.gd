extends Button


func _on_pressed() -> void:
	var tb := get_meta(ApiConst.API_META_TOOLBAR_NAME) as ApiLobbyToolbarNode
	tb.on_refresh_pressed.emit()
	tb.set_disabled(true)
	tb.lobby_view.refresh_lobby()
	await G.delay(tb.lobby_view.poll_interval_secs)
	tb.set_disabled(false)
