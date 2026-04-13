## Wrapper class for the game session Api calls.[br]
## This [ApiGameSession] object is available through [member Api3.game_session].
class_name ApiGameSession
extends RefCounted

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## Emitted when a new session has been created or the session
## content has been refreshed from the server.
signal session_refreshed

## Holds the currently active (joined) game session or null
## if not in a session at the moment.
var current:ApiGameSession.Session = null

## [color=orange]awaitable[/color][br]
## Refresh the local [member current] session object
## with data from the server.[br]
## [color=orange]NOTE:[/color] If, for some reason,
## you have been removed from the session or the session no longer
## exists on the server, this method might set [member current] to [code]null[/code],
## even when it returns [code]true[/code] (because [code]true[/code] only tells, that the
## refresh was successful).
func refresh() -> bool:
	var res:ApiResult = await Api.run("gamesession/get_session", {})
	if res.success:
		current = ApiGameSession.Session.new()
		current.game_sessionid	= res.json.game_sessionid
		current.game_session_playerid = res.json.game_session_playerid
		current.session_handler = res.json.session_handler if res.json.session_handler != null else ""
		current.name 			= res.json.name
		current.pwd 			= res.json.pwd if res.json.pwd != null else ""
		current.min_players 	= res.json.min_players if res.json.min_players != null else -1
		current.max_players 	= res.json.max_players if res.json.max_players != null else -1
		current.public 			= res.json.public if res.json.public != null else 1
		current.persistent		= res.json.persistent if res.json.persistent != null else 0
		current.timeout_mins 	= res.json.timeout_mins if res.json.timeout_mins != null else 2880
		current.opens 			= res.json.opens
		current.closes 			= res.json.closes
		current.expires			= res.json.expires
		current.state			= res.json.state
		current.result			= res.json.result if res.json.result != null else ""
		if (res.json.has("game_state") && 
			!res.json.game_state.is_empty() &&
			Api.game == null):
			Api.write_log("Game State found. Restoring ApiGame")
			var gs = res.json.game_state
			ApiGame.create(gs.state, gs.secret, gs.log_seq, res.json.players)
		session_refreshed.emit.call_deferred()
		Api.write_log("Game Session %d refreshed successfully."%current.game_sessionid)
		return true
	else:
		Api.error(res)
		current = null
		Api.game = null
		Api.write_err("Refresh of game session failed:\n%s"%str(res))
		return false


## [color=orange]awaitable[/color][br]
## Create a new game session with a specified name and optional password.[br]
## Returns [code]true[/code] if the session has been created successfully, otherwise [code]false[/code][br][br]
## [color=orange][b]NOTE:[/b][/color]You can always retrieve all data for the
## currently joined game session through [member current].[br]
func create(
	name 		 = null,
	pwd 		 = null,
	min_players  = -1,
	max_players  = -1,
	public 		 = 1,
	timeout_mins = 2880,
	opens 		 = null,
	closes 		 = null,
	expires		 = null,
) -> bool:
	var res:ApiResult = await Api.run("gamesession/create", {
		"name": 		name,
		"pwd":			null if str(pwd).is_empty() else pwd,
		"min_players":	min_players,
		"max_players":	max_players,
		"public":		public,
		"timeout_mins":	timeout_mins,
		"opens": 		opens,
		"closes": 		closes,
		"expires":		expires,
	})
	if res.success:
		current = ApiGameSession.Session.new()
		current.game_sessionid	= res.json.game_sessionid
		current.game_session_playerid = res.json.game_session_playerid
		current.session_handler = res.json.session_handler if res.json.session_handler != null else ""
		current.expires			= res.json.expires
		current.name 			= name
		current.pwd 			= pwd if pwd != null else ""
		current.min_players 	= min_players if min_players != null else -1
		current.max_players 	= max_players if max_players != null else -1
		current.public 			= public if public != null else 1
		current.timeout_mins 	= timeout_mins if timeout_mins != null else 2880
		current.opens 			= opens
		current.closes 			= closes
		current.state			= 0
		ApiGame.create(
			res.json.state,
			res.json.secret,
			res.json.log_seq,
			res.json.players
		)
		session_refreshed.emit.call_deferred()
	else:
		Api.error(res)
		current = null
	return res.success


## [color=orange]awaitable[/color][br]
## Delete a game session.[br]
## [color=orange]NOTE:[/color] You can only delete sessions that you
## have created or when you are the owner of the session![br]
## (You may become owner if the current owner leaves the session and
## the server assigns you the "crown" of 
func delete() -> bool:
	if current == null:
		return false
	var res:ApiResult = await Api.run("gamesession/delete", {})
	if res.success:
		current = null
		return true
	Api.error(res)
	return false


## [color=orange]awaitable[/color][br]
## Pings the session on the server.[br]
## This counts as activity and resets the idle timeout in the database.
func ping() -> bool:
	if current == null:
		return false
	var res:ApiResult = await Api.run("gamesession/ping", {})
	if res.success:
		return true
	Api.error(res)
	current = null
	return false


## [color=orange]awaitable[/color][br]
## Start the game.[br]
## Invokes [code]gamesession/start_game[/code] on the server.
## After this function is completed successfully, Api.game is set to the running
## game instance.
func start_game(initial_state:Dictionary = {}, initial_secrets:Dictionary = {}) -> bool:
	if Api.game != null && Api.game_session.current.is_running:
		Api.write_err("Attempt to start a game when one is already running")
		return false
	var res:ApiResult = await Api.run("gamesession/start_game", {
		"state": initial_state,
		"secrets": initial_secrets
	})
	if res.success:
		Api.write_log("Game started successfully.")
		Api.game_session.current.state = 1 # set running
		ApiGame.create(res.json.state, res.json.secret, -1, res.json.players)
		return true
	Api.error(res)
	Api.game = null
	return false


## [color=orange]awaitable[/color][br]
## Stop (quit, finish) the game.[br]
## Invokes [code]gamesession/end_game[/code] on the server.
## After this function is completed successfully, Api.game is [code]null[/code].
func end_game() -> bool:
	if Api.game == null:
		Api.write_err("Attempt to stop a game when none is running")
		return false
	Api.game.game_scene_closed()
	var res:ApiResult = await Api.run("gamesession/end_game", {})
	if res.success:
		Api.write_log("Game finished successfully.")
		Api.game_session.current = null
		Api.game = null
		return true
	Api.error(res)
	return false


## [color=orange]awaitable[/color][br]
## Join the specified game session.[br]
## [color=orange]NOTE:[/color] Join fails, if one of these conditions is true:[br]
## - The game is full (max players reached)[br]
## - The password does not match (if set)[br]
## - The game has already started and joining a running game is not allowed[br]
## - The game has already finished or expired
func join(game_sessionid:int, pwd:String="") -> bool:
	var res:ApiResult = await Api.run("gamesession/join", {
		"game_sessionid": game_sessionid,
		"pwd": pwd if !pwd.is_empty() else null
	})
	if res.success:
		var rv := await refresh()
		current.game_session_playerid = res.json.game_session_playerid as int
		var j = res.json
		ApiGame.create(j.state, j.secret, j.log_seq, j.players)		
		return rv
	Api.error(res)
	current = null
	Api.game = null
	return false


## [color=orange]awaitable[/color][br]
## Leave the specified game session.[br]
func leave() -> bool:
	if current == null:
		return false
	if Api.game != null:
		Api.game.game_scene_closed() # stop the poller
	var res:ApiResult = await Api.run("gamesession/leave", {})
	if res.success:
		if Api.game != null:
			Api.game._kill_game_due_to_session_leave() # success, kill it
		Api.game = null
		current = null
		return true
	Api.error(res)
	return false


## [color=orange]awaitable[/color][br]
## Get a list of the current member in the game session.
## An [Array] is returned, each element contains a [Dictionary] with the
## details about each member of the game session.
func get_players(
	game_sessionid:int
) -> Array[Dictionary]:
	var res:ApiResult = await Api.run("gamesession/get_players", {
		"game_sessionid": 	game_sessionid
	})
	var rv:Array[Dictionary] = []
	if !res.success:
		Api.error(res)
		return rv
	for val:Dictionary in res.json.values():
		rv.append(val)
	return rv


## [color=orange]awaitable[/color][br]
## Assign another player to be the new owner of the session
## (or the "Party Leader" if you prefer).[br]
## [color=orange]NOTE:[/color] This function only works if both of
## these conditions are [code]true[/code]:[br][br]
## - You are currently the owner of the session.[br]
## - The [param accountid] provided is also a member of the session.[br]
func change_owner(accountid:int) -> bool:
	if current == null:
		return false
	var res:ApiResult = await Api.run("gamesession/change_owner", {
		"accountid": accountid
	})
	if !res.success:
		Api.error(res)
	return res.success


## Holds the key data for the currently active game session.[br]
## You can reach it through [member ApiGameSession.current][br]
## which can be reached through [member Api3.game_session].
class Session:
	var game_session_playerid := -1
	var game_sessionid  := -1
	var session_handler := ""
	var name            := ""
	var pwd             := ""
	var min_players     := -1
	var max_players     := -1
	var public          := 1
	var persistent      := 0
	var timeout_mins    := 2880.0
	var opens            = null
	var closes           = null
	var state           := 0
	var has_game_state  := false
	var expires         := ""
	var result          := ""
	var is_waiting:
		get: return state == 0
	var is_running:
		get: return state == 1
	var is_completed:
		get: return state == 2
