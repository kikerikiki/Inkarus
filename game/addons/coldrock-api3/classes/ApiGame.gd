## The controller for a running game.[br]
## You can reach it through [member Api.game].[br][br]
## [color=orange]NOTE:[/color] If there is no running game at any point
## in time, [member Api.game] contains [code]null[/code].
class_name ApiGame
extends RefCounted

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

const EV_SESSION	:= "session"
const EV_GAME		:= "game"
const EV_SYSTEM		:= "system"

#region main signals (state, action, event)
## Emitted when the SNAPSHOT (state) or SECRETS (private) are updated.[br]
## Connect your UI (Board, Stats) to this.
signal on_world_updated(world:Dictionary, secret:Dictionary)
## Emitted when new actions (deltas) are received.[br]
## Connect your Animation-Queue or Action-Handler to this.
signal on_actions_updated(actions:Array)
## Emitted when an entry that is not a [i]move[/i] arrives in the log.[br]
## This can be player join/leave, game start/end or any custom event type
## you have created for your game.[br]
## [color=orange]NOTE:[/color] Look at the [code]on_game_*[/code] signals
## here as the standard events have specialized signals declared to make
## reacting to those easier.
## In most cases, you [b]not[/b] need to connect to this signal, unless you
## have defined your own custom events in the backend for this game.
signal on_events_updated(events:Array)
#endregion

#region specialized signals (game start/end, session leave/join/owner, system)
## Emitted when we receive a [code]"game.start"[/code] event from the server.
signal on_game_started()
## Emitted when we receive a [code]"game.end"[/code] event from the server.
signal on_game_ended()
## Emitted when we receive a [code]"session.join"[/code] event from the server.
signal on_game_joined(accountid:int)
## Emitted when we receive a [code]"session.leave"[/code] event from the server.
signal on_game_left(accountid:int)
## Emitted when we receive a [code]"session.owner"[/code] event from the server.
signal on_game_owner_changed(accountid:int)
## Emitted when we receive a [code]"system.*"[/code] event from the server.[br]
## The [param type] contains [code]"error"[/code] or [code]"warning"[/code]
## and [param data] can be any [Dictionary], specific to the error.
signal on_game_error(type:String, data:Dictionary)
#endregion

## Default polling interval in seconds.[br]
## May be overriden through the constructor and when resuming polling
## through [method set_passive].
const DEFAULT_POLL_INTERVAL:float = 2.0

## The current known world state (Public info).
var world_state:Dictionary  = {}
## My private data (Hand cards, fog of war).
var player_state:Dictionary = {}
## Contains all the players in the game.[br]
## Each entry has this format: [code]{ "accountid", "game_session_playerid" }[/code]
## so you have access to both id's if you need one.
var players:Array[Dictionary] = []
## [color=orange](Getter)[/color] Returns the [param accountid] of the player
## who currently has the "crown" (party leader).
var owner_accountid:int:
	get:
		for p in players:
			if p.owner == 1: return p.accountid
		return -1

var is_owner:bool:
	get:
		return owner_accountid == Api.account.accountid

# The highest log sequence ID we know.[br]
# We send this to the server to request only newer entries (Deltas).
var _poller:ApiTask 			= null
var _poller_args:Dictionary		= { "last_log_seq": -1 }
var _start_pending:bool			= true
var _pending_state:Dictionary
var _pending_secret:Dictionary

# private (debug) getter to retrieve the current last_log_seq
var _log_seq:int:
	get: return _poller_args.last_log_seq

#region static factory
static func create(
	initial_state:Dictionary, 
	initial_secret:Dictionary,
	initial_log_seq:int = -1,
	initial_players:Array = []
) -> void:
	if Api.game != null:
		Api.game._destroy_signals()
	Api.game = ApiGame.new(
		initial_state,
		initial_secret,
		initial_log_seq,
		initial_players)


func _destroy_signals() -> void:
	_poller.cancel()
	for sig_info in get_signal_list():
		var sig = get(sig_info["name"])
		if sig is Signal:
			for conn in sig.get_connections():
				sig.disconnect(conn.callable)
	Api.game = null
#endregion

func _init(
	initial_state:Dictionary, 
	initial_secret:Dictionary,
	initial_log_seq:int = -1,
	initial_players:Array = []
) -> void:
	clear_event_handlers()
	Api.game_session.current.has_game_state = true
	_start_pending  = true
	_pending_state  = initial_state
	_pending_secret = initial_secret
	_create_players_array(initial_players)
	_poller_args.last_log_seq = initial_log_seq
	_poller = ApiTask.new(
		"%s/get_state_update"%Api.game_session.current.session_handler,
		_poller_args, _process_server_response, -1, DEFAULT_POLL_INTERVAL
	)
	Api.add_task(_poller)
	_poller.pause() # always start paused


func _create_players_array(initial_players:Array):
	players.clear()
	for p in initial_players:
		players.append(p)
	if players.is_empty():
		players.append({
			"accountid": Api.account.accountid,
			"game_session_playerid": Api.game_session.current.game_session_playerid
		})


func get_player_name(accountid:int, default_if_empty:String = "Opponent") -> String:
	var name:String = get_player_data(accountid).get("displayname", default_if_empty)
	return default_if_empty if name.is_empty() else name


func get_player_data(accountid:int) -> Dictionary:
	for p in players:
		if p.accountid == accountid:
			return p
	return {}


## [color=orange]awaitable[/color][br]
## Forces a full world state update from the server.[br]
## [color=orange]NOTE:[/color] Use with care! In games with a big world
## state this can have an effect on the bandwith usage of the game.
## Only force when you detect some kind of out-of-sync state![br][br]
## Internally this method is used, when a "game.started" event arrives 
## while the client was only polling in an empty world.[br]
func force_full_update() -> void:
	var data = _poller_args.duplicate()
	data["force"] = true
	var res:ApiResult = await Api.run(
		"%s/get_state_update"%Api.game_session.current.session_handler,
		data
	)
	var resp = res.json
	if resp.has("secret"):
		player_state = _format_response_field(resp, "secret")
	else:
		Api.write_err("Unexpected missing secret in forced update!")
	if resp.has("state"):
		world_state = _format_response_field(resp, "state")
	else:
		Api.write_err("Unexpected missing state in forced update!")


## This function must be called when the game scene is ready.[br]
## It connects the scene with the server-side data workflow of
## world states and player secrets and the action log.[br]
## You supply your signal consumers directly to this method, so
## there's no need to connect them manually.[br][br]
## The callbacks receive these signatures:[br]
## [param world_state_signal_receiver](world:Dictionary, secret:Dictionary)[br]
## [param action_state_signal_receiver](actions:Array)[br]
## [param error_signal_receiver](code:String, message:String)[br]
func game_scene_ready(
	world_state_signal_receiver:Callable,
	action_state_signal_receiver:Callable,
	event_state_signal_receiver:Callable
) -> void:
	if _start_pending:
		_start_pending = false;
		world_state = _pending_state
		player_state = _pending_secret
	if !on_world_updated.is_connected(world_state_signal_receiver):
		on_world_updated.connect(world_state_signal_receiver)
	if !on_actions_updated.is_connected(action_state_signal_receiver):
		on_actions_updated.connect(action_state_signal_receiver)
	if !on_events_updated.is_connected(event_state_signal_receiver):
		on_events_updated.connect(event_state_signal_receiver)
	#on_game_started.emit.call_deferred()
	#on_world_updated.emit.call_deferred(world_state, player_state)
	_poller.resume(true)


## Call this when you leave the game scene.[br]
## This will stop the polling task.[br]
## [color=orange]NOTE:[/color] The Api.game instance stays alive but your
## custom event handlers get cleared![br]
## You can resume this game by calling [method game_scene_ready] anytime
## (which requires you to send your custom event handlers).[br][br]
## To permanently destroy this game, you must call [method Api.game_session.leave],
## this will remove you from the player list on the server and kill both instances,
## the [member Api.game_session.current] and the [member Api.game].
func game_scene_closed() -> void:
	clear_event_handlers()
	_poller.pause()

# Kill the task, game can not be resurrected.
# ONLY THE GAME SESSION MAY CALL THIS WHEN PLAYER LEAVES THE SESSION!
func _kill_game_due_to_session_leave() -> void:
	clear_event_handlers()
	_poller.cancel()

## Sets the game to "Active Player" mode.[br]
## Usually, when it's our turn, we stop polling because WE create the new state.[br]
## [param pause]: If true (default), polling stops to save bandwidth and prevent race conditions.
func set_active(pause_polling: bool = true) -> void:
	if pause_polling:
		_poller.pause()


## Sets the game to "Passive / Spectator" mode.[br]
## We wait for other players to move.[br]
## [param resume]: If true (default), polling restarts immediately.[br]
## [param poll_interval_secs]: Specify a value greater than zero here to
## resume with a different polling interval. This can be useful if during one
## specific phase of a game round a higher frequency might be necessary than
## during some other phase of the round.
func set_passive(resume_polling: bool = true, poll_interval_secs := -1.0) -> void:
	if resume_polling:
		if poll_interval_secs > 0:
			_poller.reschedule(-1, poll_interval_secs)
		else:
			_poller.resume()


## [color=orange]awaitable[/color][br]
## Sends your move to the server.[br]
## You are completely free in how you structure the [param data] of your move.
## The server will receive it and you have to act accordingly in the backend.[br]
## Both ends of the communication are under your control.
func make_move(data: Dictionary) -> void:
	var payload := {
		"move": data
	}
	_enrich_payload(payload) # attach log sequence
	var res:ApiResult = await Api.run(
		"%s/make_move"%Api.game_session.current.session_handler, payload)
	if res.success:
		_process_server_response(res)
	else:
		Api.error(res)
		Api.write_err("make_move failed:\n%s"%str(res.api_response))


# Adds standard meta-data to every request
func _enrich_payload(data: Dictionary) -> Dictionary:
	data["last_log_seq"] = _poller_args.last_log_seq
	return data

#region event handlers
var event_handlers:Dictionary = {}

## Register a custom game event handler with this game.[br]
## The [param type] can be one of the system categories
## ([member ApiGame.EV_SESSION], [member ApiGame.EV_GAME], [member ApiGame.EV_SYSTEM]) 
## but your game may also declare its own categories. It's just a string
## that is matched to the event type sent from the server. So, if your
## game session handler in the backend sends out new event types, you can
## catch them through these handlers.
func register_event_handler(type:String, handler:Callable):
	if !event_handlers.has(type):
		event_handlers[type] = []
	var is_new := true
	for h:Callable in event_handlers[type]:
		if h == handler:
			is_new = false
			break
	if is_new:
		event_handlers[type].append(handler)


## Unregisters all custom added event handlers.[br]
## Automatically called when the game scene closes, but you
## may reset the handlers any time if you need to.
func clear_event_handlers() -> void:
	event_handlers = {}
	register_event_handler(EV_SESSION, _handle_server_session_event)
	register_event_handler(EV_GAME,    _handle_server_game_event)
	register_event_handler(EV_SYSTEM,  _handle_server_system_event)


func _dispatch_event(type:String, event:String, data:Dictionary):
	if !event_handlers.has(type):
		return
	for h:Callable in event_handlers[type]:
		h.call(event, data)

#endregion

#region response management
# Central handler for the standardized PHP response structure
func _process_server_response(res:ApiResult) -> void:
	if !res.success:
		Api.error(res)
		on_game_error.emit("error", { 
			"message": "Server error." if Api.is_prod else res.api_response.get("message", "- no error message -") })
		Api.write_err("_process_server_response received success=false")
		_poller.pause()
		return
	var resp = res.json
	if resp.is_empty():
		Api.write_err("make_move returned empty result.")
		return # Network error or silent fail
	_update_log_seq(resp)
	# 1. Poller shortcut: up-to-date
	if resp.get("up_to_date", false):
		return
	# 2. Filter events from the log
	var moves  := []
	var events := []
	if resp.has("log"):
		var logs:Array = resp["log"]
		if not logs.is_empty():
			_handle_log_entries(logs, moves, events)
	# 3. Server events have priority (like game_start/end)
	if !events.is_empty():
		_dispatch_server_events(events)
	# 4. Secrets (Perma-Sync)
	# Always present to ensure "Fog of War" consistency.
	if resp.has("secret"):
		player_state = _format_response_field(resp, "secret")
	# 5. State Snapshot (The "Truth")
	# Only present if full-sync forced (reconnect/gap).
	if resp.has("state"):
		world_state = _format_response_field(resp, "state")
		on_world_updated.emit(world_state, player_state)
	# 6. Finally run the log delta
	if !moves.is_empty():
		on_actions_updated.emit(moves)


func _format_response_field(resp:Dictionary, field:String) -> Dictionary:
	var raw = resp.get(field)
	return raw if raw is Dictionary else {}


func _update_log_seq(resp: Dictionary) -> void:
	if resp.has("log_seq"):
		var s_seq = int(resp["log_seq"])
		if s_seq > _poller_args.last_log_seq:
			_poller_args.last_log_seq = s_seq


func _handle_log_entries(entries:Array, moves:Array, events:Array) -> void:
	# 1. Lambda sort the log
	entries.sort_custom(func(a, b): return a.get("id", 0) < b.get("id", 0))
	# 2. New highest sequence number
	var last_entry = entries.back()
	var max_id = int(last_entry.get("id", 0))
	if max_id > _poller_args.last_log_seq:
		_poller_args.last_log_seq = max_id
	# 3. Split the entries by type
	for entry in entries:
		var type = entry.get("type", "")
		var data = entry.get("data", {})
		data = data if data is Dictionary else {}
		if (type == ""):
			moves.append(data)
		else:
			Api.write_log("Event received: %s(%s)"%[type,str(data)])
			events.append({
				"type": type,
				"data": data
			})


func _dispatch_server_events(events:Array):
	for e:Dictionary in events:
		var parts = e.type.split(".", true, 1)
		var type = parts[0]
		var action   = parts[1] if parts.size() > 1 else ""
		var data = e.get("data", {})
		if data is Array and data.is_empty():
			data = {}
		_dispatch_event(type, action, data)
	on_events_updated.emit(events)


func _find_player(accountid:int):
	for p:Dictionary in players:
		if p.get("accountid", -1) == accountid:
			return p
	return null


func _handle_server_session_event(event:String, data:Dictionary):
	match event:
		"join": 
			if _find_player(data.accountid) == null:
				players.append(data)
				Api.write_log("Player %d joined."%data.accountid)
			on_game_joined.emit(data.accountid)
		"leave": 
			var p = _find_player(data.accountid)
			if p != null:
				players.erase(p)
				Api.write_log("Player %d left."%data.accountid)
			on_game_left.emit(data.accountid)
		"owner": 
			for p in players: 
				p.owner = (p.accountid == data.accountid)
			Api.write_log("Player %d is now party leader."%data.accountid)
			on_game_owner_changed.emit(data.accountid)
		_:
			Api.write_log("session event:%s"%event)


func _handle_server_game_event(event:String, data:Dictionary):
	match event:
		"start": 
			Api.write_log("Game started.")
			on_game_started.emit()
			await force_full_update()
		"end": 
			Api.write_log("Game ended.")
			on_game_ended.emit()
			_stop_game.call_deferred()
		_:
			Api.write_log("game event:%s"%event)


func _stop_game() -> void:
	Api.game_session.current = null
	_kill_game_due_to_session_leave()
	Api.game._destroy_signals()


func _handle_server_system_event(event:String, data:Dictionary):
	match event:
		"error": push_error("System error: ",str(data))
		"warning": push_warning("System warning: ", str(data))
		_:
			Api.write_log("system event:%s"%event)
	on_game_error.emit(event, data)

#endregion
