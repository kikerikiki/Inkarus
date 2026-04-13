## Wrapper class for the game lobby Api calls.[br]
## This [ApiGameLobby] object is available through [member Api3.game_lobby].
class_name ApiGameLobby
extends RefCounted

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## Emitted through the lobby poll task (see [method lobby_poller_start]) when
## the hash of the lobby changed.[br]
## Connect to this signal and run [method get_lobby] to retrieve the list of games.
signal on_lobby_changed()
## Emitted when the lobby poller task returned from a poll request to the server.[br]
## The argument contains the success state of the request. This signal occurs every X seconds
## when the polling task is active, independent of a count change in the lobby.
signal on_lobby_poll_completed(success:bool)
## Emitted when a [method get_lobby] request returned successfully.[br]
## The data can be retrieved through [param Api.game_lobby.current.lobby_records].
signal on_lobby_data_received()

## Running values of the current lobby view.[br]
## This member is never [code]null[/code].
var current:LobbyData = LobbyData.new()

#region lobby management
var _lobby_poller:ApiTask
var _lobby_poller_args:Dictionary = {}
var _lobby_poller_interval := 5.0

## Start a lobby polling task for a specific interval with specified states.[br]
## If a poller is already running, the new values will be used and the request
## will be fired immediately.[br]
## [color=orange]NOTE:[/color] You must consume the [signal on_lobby_count_changed]
## signal to get informed when the count of sessions changed.[br][br]
## Parameter [param states]: This is an array containing all the (integer) values of session
## states that shall be included in the count.[br]
## Example: states=[0,1] will return all "waiting" and all "running" sessions.[br]
## Valid states are: [param -1]=expired, [param 0]=waiting, [param 1]=running, [param 2]=completed
func lobby_poller_start(
	intervalsecs:float, 
	persistent = null,
	states:Array = [],
	creatorname = null,
	sessionname = null,
	page := 1,
	pagesize := 25
) -> ApiTask:
	_lobby_poller_args["persistent"] 	= persistent
	_lobby_poller_args["states"] 		= states
	_lobby_poller_args["creatorname"] 	= creatorname
	_lobby_poller_args["sessionname"] 	= sessionname
	_lobby_poller_args["page"] 			= page
	_lobby_poller_args["pagesize"] 		= pagesize
	_lobby_poller_interval				= max(2.0, intervalsecs)
	Api.write_log("Lobby Poller Task starting with interval %.1fs"%intervalsecs)
	if _lobby_poller == null:
		_lobby_poller = Api.add_task(ApiTask.new(
			"gamelobby/get_lobby_hash", 
			_lobby_poller_args, 
			_lobby_count_received, 
			-1, 
			_lobby_poller_interval
		), true)
		_lobby_poller.on_tick_completed.connect(on_lobby_poll_completed.emit)
	else:
		_lobby_poller.resume(true)
	return _lobby_poller


## Stops (pauses) the lobby poller task.[br]
## If you set the [param kill] argument to true, the task is cancelled
## entirely and removed from the Api task list.
func lobby_poller_stop(kill:bool = false) -> void:
	if _lobby_poller == null:
		return
	if !_lobby_poller.is_paused():
		Api.write_log("Lobby Poller Task stopped (kill=%s)"%str(kill))
	if kill:
		_lobby_poller.cancel()
		_lobby_poller = null
		current.page_records = -1
		current.lobby_hash = 0
	else:
		_lobby_poller.pause()


## Resume a previously stopped (paused) lobby poller task
## with the same arguments it had when it was last active.
func lobby_poller_resume(interval_secs:float = -1) -> void:
	if interval_secs >= 2.0:
		_lobby_poller_interval = interval_secs
	lobby_poller_start(
		_lobby_poller_interval,
		_lobby_poller_args.persistent,
		_lobby_poller_args.states,
		_lobby_poller_args.creatorname,
		_lobby_poller_args.sessionname,
		_lobby_poller_args.page,
		_lobby_poller_args.pagesize)
	Api.write_log("Lobby Poller Task resumed with interval %.1fs"%_lobby_poller_interval)


func _lobby_count_received(res:ApiResult) -> void:
	if res.success:
		current.total_records = res.json.total_records
		current.total_pages   = res.json.total_pages
		current.page          = res.json.page
		var cnt  = res.json.session_count
		var hash = res.json.lobby_hash as int
		if (cnt  != current.page_records ||
			hash != current.lobby_hash):
			current.page_records = cnt
			current.lobby_hash  = hash
			on_lobby_changed.emit()
	else:
		Api.error(res)
		Api.write_err("Lobby count update failed:%s"%res.api_response.get("message", "- no error message -"))

## [color=orange]awaitable[/color][br]
## Retrieve a game lobby view based on your filter criteria.
func get_lobby(
	persistent = null,
	states:Array = [],
	creatorname = null,
	sessionname = null,
	page := 1,
	pagesize := 25
) -> ApiResult:
	var res:ApiResult = await Api.run("gamelobby/get_lobby", {
		"persistent": 	persistent,
		"states":		states,
		"creatorname":	creatorname,
		"sessionname":	sessionname,
		"page":			page,
		"pagesize":		pagesize
	})
	if !res.success:
		Api.error(res)
	else:
		current.lobby_records = res.json
		on_lobby_data_received.emit()
	return res


## [color=orange]awaitable[/color][br]
## Retrieve the count of sessions based on your filter criteria.[br]
## [color=orange]NOTE:[/color] This is a single call on-demand query of the lobby count.[br]
## To let the Api update the count automatically based on a regular interval, look at
## [method lobby_poller_start]. This task is designed for lobby views that update the
## list of games automatically.[br]
## Parameter [param states]: This is an array containing all the (integer) values of session
## states that shall be included in the count.[br]
## Example: states=[0,1] will return all "waiting" and all "running" sessions.[br]
## Valid states are: [param -1]=expired, [param 0]=waiting, [param 1]=running, [param 2]=completed
func get_lobby_count(
	persistent = null,
	states:Array = [],
	creatorname = null,
	sessionname = null,
	page := 1,
	pagesize := 25
) -> Dictionary:
	var res:ApiResult = await Api.run("gamelobby/get_lobby_hash", {
		"persistent": 	persistent,
		"states":		states,
		"creatorname":	creatorname,
		"sessionname":	sessionname,
		"page":			page,
		"pagesize":		pagesize
	})
	if res.success:
		_lobby_count_received(res)
	else:
		Api.error(res)
	return res.json if res.success else { 
		"session_count": 0, 
		"lobby_hash": 0,
		"page": 1,
		"total_pages": 1,
		"total_records": 0, 
	}
#endregion

## Inner dataholder for running lobby values
class LobbyData:
	## The current page shown in the lobby
	var page := 1
	## Total number of pages with the current filter criteria
	var total_pages := 1
	## The last received hash code of the lobby data
	var lobby_hash := -1
	## The number of records shown in the current page
	var page_records := 0
	## Total number of records with the current filter criteria
	var total_records := 0
	## Holds the latest records received for the lobby.
	var lobby_records:Dictionary = {}
