## Wraps the Api game functionalities.[br]
## This includes game_start/end, world_update, action_update as well as
## player join/leave/owner events.[br]
## Zero Configuration: The node automatically connects to [param Api.game] and its signals.[br]
## All you have to do is to add it to your game scene and connect the signals
## you are interested in.[br]
## You may turn off the [member auto_connect] flag in the inspector to remove the requirement, that
## the Api.game has to exist when this scene starts.[br]
## If you do, call [method connect_to_api] when you have set up the Api.game.
## [b][color=orange]NOTE:[/color] The signals provided here are simple pass-through
## signals of [param Api.game]![/b][br]
## This [Node] is merely a wrapper to give you the comfort of being able to use the
## inspector's 'Signals' tab and quickly connect the signals with correct method
## signatures to your code.[br][br]
## What this node does for you, is:[br]
## - call [code]Api.game.game_scene_ready.call_deferred[/code] in its [code]_ready[/code] function.[br]
## - call [code]Api.game.game_scene_closed[/code] in its [code]_exit_tree[/code] function.[br]
## This ensures that the Api is always in sync with your game scene.[br][br]
## If you do not want to analyze the [param actions]-Array by hand ([signal on_actions_updated]), 
## you may connect to the [signal on_next_action] signal. 
## It covers a loop of all actions that arrived and is invoked one-by-one
## with and [code]await[/code] statement in place. So you may use this to trigger (and await!) each
## single action in order without even having to write a loop!
@icon("res://addons/coldrock-api3/icons/sprApiGameNode.png")
class_name ApiGameNode
extends Node

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

#region main signals (state, action, event)
## Emitted when the SNAPSHOT ([param world]) or PLAYER SECRETS ([param secret]) are updated.[br]
## Connect your UI (Board, Stats) to this.
signal on_world_updated(world:Dictionary, secret:Dictionary)
## Emitted when new actions (deltas) are received.[br]
## Connect your Animation-Queue or Action-Handler to this
## (or use [signal on_next_action] instead).
signal on_actions_updated(actions:Array)
## Emitted when an entry that is not a [i]move[/i] arrives in the log.[br]
## This can be player join/leave, game start/end or any custom event type
## you have created for your game.[br]
## [color=orange]NOTE:[/color] Look at the [code]on_game_*[/code] signals
## here as the standard events have specialized signals declared to make
## reacting to those easier.[br]
## In most cases, you [b]not[/b] need to connect to this signal, unless you
## have defined your own custom events in the backend for this game.
signal on_events_updated(events:Array)
#endregion

#region specialized signals (game start/end, session leave/join/owner, system)
## Emitted when we receive a [code]"game.start"[/code] event from the server.
signal on_game_started
## Emitted when we receive a [code]"game.end"[/code] event from the server.
signal on_game_ended
## Emitted when we receive a [code]"session.join"[/code] event from the server.
signal on_game_joined(accountid:int)
## Emitted when we receive a [code]"session.leave"[/code] event from the server.
signal on_game_left(accountid:int)
## Emitted when we receive a [code]"session.owner"[/code] event from the server.
signal on_game_owner_changed(accountid:int)
## Emitted when the Api receives new [ApiGameSession] data and [param Api.game_session.current]
## has been updated
signal on_session_refreshed
## Emitted when we receive a [code]"system.*"[/code] event from the server.[br]
## The [param type] contains [code]"error"[/code] or [code]"warning"[/code]
## and [param data] can be any [Dictionary], specific to the error.
signal on_game_error(type:String, data:Dictionary)
#endregion

## [color=orange]awaiting[/color][br]
## The keyword "awaiting" means, that this signal will await your return of an action
## before emitting again for the next action. So you may freely do your async animations
## step by step and return when you are finished with the action.
## This signal is emitted one-by-one when an action update arrives.[br]
## You may use it to perform the player actions in order without even having to
## write a loop in your code.[br]
## [color=orange]NOTE:[/color] In theory, if you receive a larger amount of actions
## and you process them asynchronously, there could be _another_ action update arriving
## while you're still busy working through the last one.[br]
## The good news is: This is covered for you, because internally, the new actions will
## simply be appended to the current list. You won't even recognize that you process
## multiple server responses.[br]
## The action data can be retrieved through [param e.action] in the consumer method.
signal on_next_action(e:AwaitableEventArgs)

## Disable this, if there is a chance, that no Api game exists when this scene starts.[br]
## In this case (for instance, if this scene has a "New Game" Button and you don't know, [i]when[/i]
## a game will exist) you may call [method connect_to_api] when you created your game.[br]
## [color=orange]NOTE:[/color] You should call [method connect_to_api] [i]after[/i] you created the game
## with [method Api.game_session.create] and [b]before[/b] you call [method Api.game_session.start_game]!
@export var auto_connect:bool = true

@export_group("Game Defaults")
## Default value for the [param min_players] argument when you call [method create_new_game]
@export var min_players_default:int = -1
## Default value for the [param max_players] argument when you call [method create_new_game]
@export var max_players_default:int = -1
## Default value for the [param timeout_mins] argument when you call [method create_new_game]
@export var timeout_mins_default:int = 2880

@export_group("Server Protocol Mapping")
## The key path in the server response/move that holds the ID of the next active player.[br]
## Supports dot-notation for nested dicts (e.g. [code]"data.players.next_player_id"[/code]).
@export var key_active_player: String = "active_accountid"
## The key path in the server response/move that indicates game_over.[br]
## Usually does not exist or is a bool true value if game is over.[br]
## Supports dot-notation for nested dicts (e.g. [code]"gamestate.game_over"[/code]).
@export var key_game_over:String = "game_over"
## If true, the node tries to extract state info from the move/world data automatically.[br]
## (The signals are still emitted but may contain already parsed data in the [EventArgs])
@export var auto_parse_state: bool = true


## This member allows direct access to the Api.game[br]
## (in fact it [i]is[/i] the Api.game returned here.[br]
## Just a convenience getter.
var game:ApiGame:
	get: return Api.game

var _actions:Array[Dictionary] = []
var _processing := false


func _ready() -> void:
	await get_tree().process_frame
	if auto_connect:
		connect_to_api()


func _exit_tree() -> void:
	if Api.game != null:
		Api.game.game_scene_closed()


func connect_to_api() -> void:
	## Connect the main signals. NOTE: Only the actions are a real function!
	Api.game.game_scene_ready.call_deferred(on_world_updated.emit, _on_action_update, on_events_updated.emit)
	## The specialized signals are just a pass-through
	if not Api.game.on_game_started.is_connected(on_game_started.emit): 
		Api.game.on_game_started.connect(on_game_started.emit)
	if not Api.game.on_game_ended.is_connected(on_game_ended.emit): 
		Api.game.on_game_ended.connect(on_game_ended.emit)
	if not Api.game.on_game_joined.is_connected(on_game_joined.emit): 
		Api.game.on_game_joined.connect(on_game_joined.emit)
	if not Api.game.on_game_left.is_connected(on_game_left.emit): 
		Api.game.on_game_left.connect(on_game_left.emit)
	if not Api.game.on_game_owner_changed.is_connected(on_game_owner_changed.emit): 
		Api.game.on_game_owner_changed.connect(on_game_owner_changed.emit)
	if not Api.game.on_game_error.is_connected(on_game_error.emit): 
		Api.game.on_game_error.connect(on_game_error.emit)
	if not Api.game_session.session_refreshed.is_connected(on_session_refreshed.emit):
		Api.game_session.session_refreshed.connect(on_session_refreshed.emit)

#region helper functions (easy start/join/leave)
## [color=orange]awaitable[/color][br]
## Quick Create Helper: Creates a simple session, starts the game and connects this node.[br]
## Only requires the specialized arguments, all others are defaulted.[br]
## Returns true if everything worked.[br]
## [color=orange]NOTE:[/color] Look at the [code]@export[/code] variables for game defaults!
func create_new_game(
	name            = null,
	pwd             = null,
	initial_state   = {},
	initial_secrets = {},
) -> bool:
	# 1. Session erstellen
	var s_res := await Api.game_session.create(name, pwd, min_players_default, max_players_default, 1, timeout_mins_default)
	if not s_res:
		return false
	var g_res := await Api.game_session.start_game(initial_state, initial_secrets)
	if not g_res:
		return false
	connect_to_api()
	return true


## Returns true, if the server has assigned you a previously joined game session.[br]
## Call [method join_last_game] to connect/re-join it.
func can_join_game() -> bool:
	return Api.game_session.current and Api.game_session.current.game_sessionid > 0


## [color=orange]awaitable[/color][br]
## Quick Join Helper: Joins an existing session and connects its events.
func join_last_game() -> bool:
	if not can_join_game():
		return false
	var j_res := await Api.game_session.join(Api.game_session.current.game_sessionid)
	if not j_res:
		return false
	connect_to_api()
	return true


## [color=orange]awaitable[/color][br]
## Leaves the current game session (if possible, if you are in a game).
func leave_game() -> bool:
	if not can_join_game(): # if there's no game_sessionid, then there's nothing to leave
		return false
	return await Api.game_session.leave()
	
#endregion

#region server content parsing
func _get_val_by_path(data: Dictionary, path: String) -> Variant:
	if path.is_empty(): 
		return null
	if not "." in path:
		return data.get(path)
	var parts = path.split(".")
	var current = data
	for part in parts:
		if current is Dictionary and current.has(part):
			current = current[part]
		else:
			return null
	return current


func _try_parse_server_state(data: Dictionary, e: EventArgs) -> void:
	if not auto_parse_state or data.is_empty():
		return
	var next_player = _get_val_by_path(data, key_active_player)
	if next_player != null:
		e["active_accountid"] = int(next_player)
	var game_over = _get_val_by_path(data, key_game_over)
	if game_over != null:
		var w_val = bool(game_over)
		if w_val:
			e.combat_finished = true
			e.turn_finished   = true 
			e.round_finished  = true
#endregion

func _on_action_update(actions:Array) -> void:
	# 1. Forward the signal as a whole
	on_actions_updated.emit(actions)
	# 2. Go into a loop and emit the action-signals one-by-one
	_actions.append_array(actions)
	if !_processing:
		_process_actions()


func _process_actions() -> void:
	_processing = true;
	while _actions.size() > 0:
		var current_action:Dictionary = _actions.pop_front()
		var e = AwaitableEventArgs.new({ "action": current_action })
		await e.emit_and_await(on_next_action)
	_processing = false
