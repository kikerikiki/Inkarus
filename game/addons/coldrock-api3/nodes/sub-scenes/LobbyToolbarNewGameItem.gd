extends Button

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

func _on_pressed() -> void:
	var tb := get_meta(ApiConst.API_META_TOOLBAR_NAME) as ApiLobbyToolbarNode
	if tb == null:
		return
	tb.on_new_game_pressed.emit()
	if !tb.toolbar.new_game_scene.is_empty():
		print("Launching game scene: %s"%tb.toolbar.new_game_scene)
		get_tree().change_scene_to_file.call_deferred(tb.toolbar.new_game_scene)
