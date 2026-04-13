## Automatically displays the state of the api connection.[br]
## Listens to Api's [param connect_changed] event and adapts its state automatically.[br]
## It also acts as a signal broker for the signals of the [Api3] autoload.[br]
## You can use it also as invisible item if you only want to connect to the api signals.
@tool
@icon("res://addons/coldrock-api3/icons/sprApiStateNodeIcon.png")
class_name ApiStateNode
extends TextureRect

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance


#region signals
## Emitted when a login happened that caused a new account to be created
## and [member show_account_info] was set to [code]true[/code].
signal account_info_opened
## Emitted when the automatically shown account info window has been closed.
signal account_info_closed

# These signals here are forwards from Api3
## Forward of [signal Api3.login_completed].
signal login_completed(server_address:String, new_account:bool)
## Forward of [signal Api3.logout_completed].
signal logout_completed
## Forward of [signal Api3.game_configuration_changed].
signal game_configuration_changed(new_config:ApiGameConfig)
## Forward of [signal Api3.connected_changed].
signal connected_changed(connected:bool)
## Forward of [signal Api3.busy_changed].
signal busy_changed(busy:bool)
## Forward of [signal Api3.network_error].
signal network_error(result:HTTPRequest.Result)
## Forward of [signal Api3.request_error].
signal request_error(httpresult:HTTPClient.ResponseCode, servermessage:String)
#endregion


## If [code]true[/code], the connected server address will be shown as [member Control.tooltip_text].
@export var address_as_tooltip:bool = false
## If [code]true[/code], the [method ApiAccount.show_account_info_window] is displayed automatically
## after a login, if the [param new_account] argument is [code]true[/code] in the signal.
@export var show_account_info:bool = true

@export_group("Graphics")
## The StateAtlas needs 3 frames, equally sized, aligned in one row: [code][0][1][2][/code].[br]
## The order of the frames is: [code][offline][online][busy][/code].[br]
## It is assumed that the three frame are aligned alongside each other without
## any margin in between them.[br][br]
## [color=lightblue][b]How to set up your own altas texture:[/b][/color][br]
## Set the region of the Atlas to cover the first frame.
## Those dimensions will then be used at runtime to find the other frames.[br][br]
## [color=lightblue][b]Example:[/b][/color][br]
## Say, your status icons are 16x16px. Set the Texture Region to 0/0/16/16.
@export var state_atlas:AtlasTexture = preload("res://addons/coldrock-api3/nodes/ApiStateNode.tres")

## Set the (horizontal) size of a frame of the state atlas.
var frame_size := 20

func _ready() -> void:
	await get_tree().process_frame
	texture = state_atlas
	frame_size = texture.region.size.x
	set_frame(0)
	_connect_api_signals()
	_on_connected_changed(Api.state.connected)


func _exit_tree() -> void:
	_disconnect_api_signals()


#region api signals
func _connect_api_signals() -> void:
	# locally handled signals (handled + forward)
	if not Api.login_completed.is_connected(_on_login_completed):
		Api.login_completed.connect(_on_login_completed)
	if not Api.connected_changed.is_connected(_on_connected_changed):
		Api.connected_changed.connect(_on_connected_changed)
	if not Api.busy_changed.is_connected(_on_busy_changed):
		Api.busy_changed.connect(_on_busy_changed)
	# forward-only signals
	if not Api.logout_completed.is_connected(logout_completed.emit):
		Api.logout_completed.connect(logout_completed.emit)
	if not Api.game_configuration_changed.is_connected(game_configuration_changed.emit):
		Api.game_configuration_changed.connect(game_configuration_changed.emit)
	if not Api.network_error.is_connected(network_error.emit):
		Api.network_error.connect(network_error.emit)
	if not Api.request_error.is_connected(request_error.emit):
		Api.request_error.connect(request_error.emit)


func _disconnect_api_signals() -> void:
	# locally handled signals (handled + forward)
	if Api.login_completed.is_connected(_on_login_completed):
		Api.login_completed.disconnect(_on_login_completed)
	if Api.connected_changed.is_connected(_on_connected_changed):
		Api.connected_changed.disconnect(_on_connected_changed)
	if Api.busy_changed.is_connected(_on_busy_changed):
		Api.busy_changed.disconnect(_on_busy_changed)
	# forward-only signals
	if Api.logout_completed.is_connected(logout_completed.emit):
		Api.logout_completed.disconnect(logout_completed.emit)
	if Api.game_configuration_changed.is_connected(game_configuration_changed.emit):
		Api.game_configuration_changed.disconnect(game_configuration_changed.emit)
	if Api.network_error.is_connected(network_error.emit):
		Api.network_error.disconnect(network_error.emit)
	if Api.request_error.is_connected(request_error.emit):
		Api.request_error.disconnect(request_error.emit)


func _on_login_completed(server_address:String, new_account:bool) -> void:
	if new_account:
		if show_account_info:
			_show_account_window.call_deferred()
		else:
			await Api.save_account_text_file()
	if address_as_tooltip:
		tooltip_text = server_address
	login_completed.emit(server_address, new_account)


func _show_account_window() -> void:
	account_info_opened.emit()
	await Api.account.show_account_info_window()
	account_info_closed.emit.call_deferred()


func _on_connected_changed(connected:bool) -> void:
	set_frame(1 if connected else 0)
	connected_changed.emit(connected)


func _on_busy_changed(busy:bool) -> void:
	if Api.state.connected:
		set_frame(2 if busy else 1)
	else:
		set_frame(0)
	busy_changed.emit(busy)
#endregion


## Activate any frame on the atlas.
## The frame indices are: [color=lightblue]0=offline, 1=online, 2=busy[/color]
func set_frame(frame:int) -> void:
	texture.region = Rect2i(frame_size * frame, 0, frame_size, frame_size)
