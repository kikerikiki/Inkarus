## coldrock api3 service connector.[br][br]
## Handles login/logout and all requests to the api.[br]
## Enabling this addon adds an [color=lightblue]autoload singleton[/color] to your project.[br]
## [color=orange]This singleton can be reached through the [param Api] global variable.[/color][br]
## Most methods are [color=orange]awaitable[/color].[br][br]
## To correctly use this async Api, always go with this scheme:
## [codeblock]
## var res := await Api.run("mygame/myaction/myfunc", { "arg": value })
## if res.success:
##     # all is good, go ahead
##     some_function(res.json.some_value)
## [/codeblock]
@tool
class_name Api3
extends Node

## This member is for plugin internal call only. You do not need it.[br]
## It points to the running Api global variable, but inside the plugin,
## upon first integration into a project "Api." is unknown to Godot.
## This member is a static bridge to support the Godot Editor.
static var instance:Api3
func _init() -> void:
	if not G.is_editor_context:
		print("Api activated.")
	instance = self

#region consts
## The configuration folder where account information is stored
const API_CONFIG_FOLDER       := "user://gamedata"
## The configuration file where account information is stored
const API_CR_KEY              := "Äf7Q@üL5G9öP2X#TÜaR4mNß!YHö6D?ZvÄ8%WöÜ3Kä0QF9mR2!NH#T7üPß4YöA5Üq6X9RöA2%äD5W!FZKH7Pß4mQÜTöY0#äG8ÜL%5QWöF6R!N2PD9TßmA#H7KXöÜ4"
## Generates the account file path based on server and channel.[br]
## Uses '.e' suffix for editor builds and no suffix for exports to keep filenames clean.
## "PROD" builds are renamed to "main".
var API_ACCOUNT_FILE:String:
	get:
		var rv := API_CONFIG_FOLDER
		var identifier := ""
		if server != null:
			var s_name := server.server_name.to_lower()
			var s_chan := server.channel.to_lower()
			if s_name == s_chan:
				identifier = s_name
			else:
				identifier = "%s.%s"%[s_name, s_chan]
			# Clean up production naming
			if identifier == "prod":
				identifier = "main"
		else:
			identifier = "sconfig"
		rv += "/%s"%[identifier]
		# Add editor suffix if applicable, otherwise keep it clean
		if OS.has_feature("editor"):
			rv += ".e"
		#print("Generated filename: %s"%rv) # leave it here in case we need to look into it
		return rv + ".bin"
## Holds a text description of the current account
var account_info_text:String:
	get: return "" if account == null else "coldrock.games account information for %s:
	
	Use this information on the contact form when you open a support ticket.
	You will also need this information when you transfer your account to another device.
	
	ACCOUNT-TOKEN: %s
	ACCOUNT-PIN  : %s
	ACCOUNT-UUID : %s
	"%[Api.account.gamename,Api.account.client_token,Api.account.pin,Api.account.guid]
#endregion

#region signals
## Emitted every time when the login method on the server returns 
## a positive response.[br]
## Happens also on reconnect.[br][br]
## [color=orange]NOTE about [param new_account]:[/color] If this flag is true,
## the player starts the game for the first time on this computer or phone![br][br]
## You present a welcome screen with the data of [member account_data] so he can make
## a screenshot. This account information is required for every service request and
## also to reconnect to an existing account after reinstalling the game.
signal login_completed(server_address:String, new_account:bool)
## Emitted when the server responded positive
## to a [color=lightblue]logout[/color] request.
signal logout_completed
## Emitted when a new [ApiGameConfig] arrived from the server or when
## a value in the configuration has changed.[br]
## The argument delivered with this signal is a pointer to [member Api3.game_config].
signal game_configuration_changed(new_config:ApiGameConfig)
## Emitted when [color=lightblue]state.connected[/color] has changed.
signal connected_changed(connected:bool)
## Emitted when [color=lightblue]state.busy[/color] has changed.
signal busy_changed(busy:bool)
## Emitted on network (non-http) errors in communication.
signal network_error(result:HTTPRequest.Result)
## Emitted on http errors in communication.
signal request_error(
	httpresult:HTTPClient.ResponseCode,
	servermessage:String
)
#endregion

#region variables
## The currently active api configuration.
var configuration:ApiConfig

## The request runner. Used internally, don't tinker with this.
@onready var runner: HTTPRequest = %RequestRunner
## The long polling request. Currently not implemented.
@onready var poller: HTTPRequest = %LongPoller

## The data structure holding detail data about the server
## we are connected to.
var server:ApiServer
## If the game requires an account, this member holds the data
## and can execute the account based actions, like[br]
## - change pin or displayname[br]
## - start and commit transfer[br]
## [color=orange]See [ApiAccount] for information how to use this![/color]
var account:ApiAccount = null
## Holds the game configuration from the server.
var game_config:ApiGameConfig = null
## If the game requires an account, this member holds the
## wrapped method to create, delete, join and leave a game session.
var game_session:ApiGameSession = null
## Manages the game lobby.[br]
## Also offers an automated background task to refresh the data at a set interval.
var game_lobby:ApiGameLobby = null
## Holds the currently running game.[br]
## If no game is running, this contains [code]null[/code].
var game:ApiGame = null

var _keep_alive:ApiKeepAliveTask
var _reconnect:ApiReconnectTask
var _config_fetch:ApiGameConfigTask

## The current api state (connected, busy, tokens, etc).
var state:ApiState = null
## This flag tells whether the configuration has been set successfully.
var config_set    := false
## True while a login handshake over multiple requests is in progress.
var login_running := false

## The standard priority request queue.
var normal_queue:Array[ApiRequest] 		= []
## The high priority request queue.
var immediate_queue:Array[ApiRequest] 	= []
## Holds all scheduled tasks.
var tasks:Array[ApiTask]				= []
## The global longpolling request (currently not implemented).
var longpoll:ApiRequest					= null
## Returns true if you run on the production server.
var is_prod:bool:
	get: return server.channel == "PROD"
## Returns true if you run on the beta server.
var is_beta:bool:
	get: return server.channel == "BETA"
## Returns true if you run on the dev server.
var is_dev:bool:
	get: return server.channel == "DEV"

var _active_request:ApiRequest			= null
#endregion

#region config, ready & process
# this runs at a stable frame rate of 60fps
# independant of real frame rate
func _physics_process(delta: float) -> void:
	for t:ApiTask in tasks: t._tick(delta)


func _ready() -> void:
	if G.is_editor_context:
		set_physics_process(false)
	await get_tree().process_frame
	_load_config()
	game_session  = ApiGameSession.new()
	game_lobby    = ApiGameLobby.new()
	state         = ApiState.new()
	_keep_alive   = ApiKeepAliveTask.new()
	_reconnect    = ApiReconnectTask.new()
	if G.is_editor_context:
		return
	if configuration.load_cloud_configuration:
		_config_fetch = ApiGameConfigTask.new(
			configuration.update_interval_secs, 
			configuration.auto_update_configuration
		)
	state.busy_changed.connect(func(busy): 
		busy_changed.emit(busy)
	)
	state.connected_changed.connect(func(connected): 
		connected_changed.emit(connected)
		if (connected && _active_request == null): _run_next()
	)
	add_task(_reconnect).pause()
	add_task(_keep_alive).pause()
	add_task(_config_fetch, 
		!G.is_editor_context && configuration.load_cloud_configuration)
	if !configuration.load_cloud_configuration:
		_config_fetch.pause()
	


func _load_config() -> void:
	var conf := ApiConfig.new()
	var base := "coldrock/api/"
	conf.game_guid     = ProjectSettings.get_setting(base + "runtime/game_guid"      , "")
	conf.auto_login    = ProjectSettings.get_setting(base + "runtime/auto_login"     , false)
	
	if conf.auto_login and (conf.game_guid.is_empty() or conf.game_guid.length() != 36):
		var msg := "FATAL ERROR: Invalid GameGUID with Auto-Login enabled! API cannot start.\nSet a correct game_guid in the project settings/coldrock/api."
		push_error(msg)
		printerr(msg)
		OS.alert(msg, "Coldrock API Configuration Error")
		if not G.is_editor_context:
			get_tree().quit()
			return
	conf.load_cloud_configuration   = ProjectSettings.get_setting(base + "game_configuration/load_cloud_configuration", true)
	conf.auto_update_configuration  = ProjectSettings.get_setting(base + "game_configuration/auto_update_configuration", true)
	conf.update_interval_secs       = ProjectSettings.get_setting(base + "game_configuration/update_interval_secs", 300)
	conf.export_server              = ProjectSettings.get_setting(base + "servers/export_server"  , "PROD")
	conf.ide_server                 = ProjectSettings.get_setting(base + "servers/ide_server"     , "LOCAL")
	conf.debug_log                  = ProjectSettings.get_setting(base + "runtime/debug_log_level", 0)
	var settings_servers:Dictionary = ProjectSettings.get_setting(base + "servers/server_list", ApiConst.CONFIG_DEFAULT_SERVERS)
	var servers:Array[ApiServer] = []
	for key in settings_servers:
		var data = settings_servers[key]
		if data is Dictionary:
			var srv := ApiServer.create(
				key, 
				data.get("root_url", "http://localhost"), 
				data.get("channel", "DEV")
			)
			servers.append(srv)
	conf.servers = servers
	conf.dev_hosts = ProjectSettings.get_setting(base + "servers/dev_hosts", ApiConst.CONFIG_DEFAULT_DEV_HOSTS)
	var target_server_name := ""
	if OS.has_feature("editor"):
		var pcname := G.platform.get_computer_name()
		target_server_name = conf.dev_hosts.get(pcname, conf.ide_server)
	else:
		target_server_name = conf.export_server
	var active_server: ApiServer = conf.get_server(target_server_name)
	if active_server != null:
		if not OS.has_feature("editor") and active_server.channel != "DEV":
			conf.debug_log = 0
		write_log("Api initialized with server '%s'" % active_server.server_name)
		self.server = active_server
		self.configuration = conf
		self.config_set = true
		if conf.auto_login && !G.is_editor_context:
			login.call_deferred()
	else:
		write_err("Api Configuration CRITICAL: Server '%s' not found!" % target_server_name)
		self.config_set = false


## Emits the [signal request_error] signal based on the [param res]
## only if it contains a fail state.
func error(res:ApiResult) -> void:
	if (!res.success):
		request_error.emit(res.http_result, res.api_response.get("message", "no error message"))


## Write something to the log but respect the debug_log 
## configuration setting.
func write_log(message:String, min_level:int = 1) -> void:
	if (!G.is_editor_context &&
		configuration != null && 
		configuration.debug_log >= min_level):
		# strip off the response data if not full log mode
		if message.contains("\n") && configuration.debug_log < 2:
			message = message.split("\n")[0]
		print(message)


## Write something to the log as printerr(..) but respect the debug_log 
## configuration setting.
func write_err(message:String, min_level:int = 1) -> void:
	if (configuration != null && 
		configuration.debug_log >= min_level):
		printerr(message)


## [color=orange]awaitable[/color][br]
## ## Write the current account information to a plain text file at the user's computer.
func save_account_text_file() -> void:
	if account == null:
		return
	var filename := "user://%s_account_info.txt"%Api.account.gamename
	await FileAsync.write_text(filename, account_info_text)

#endregion

#region login / logout
## [color=orange]awaitable[/color][br]
## Performs a login to the api.[br]
## Invoked by the [ApiStateNode] if autologin is set to [code]true[/code].[br][br]
## [color=lightblue][b]NOTE:[/b][/color] you may not call this directly in [param _ready()]![br]
## To perform a login manually, wait for the first process frame, 
## to allow the Api node to be initialized.[br]
## Use [code]await get_tree().process_frame[/code] to do so.
func login() -> bool:
	if (login_running || !config_set): 
		return false
	login_running = true
	await _load_api_config_file()
	write_log("Performing login...")
	if (state.busy): await state.busy_changed
	var res := await _http_post(ApiRequest.new(ApiRequest.LOGIN_PATH, {
		"gg": configuration.game_guid,
		"ct": account.client_token,
		"ag": account.guid,
		"gc": server.channel,
		"time": account.playminutes
	}))
	write_log("Request #%d login server found."%state.requestid)
	if (await _is_final_login_result(res)):
		login_running = false
		return true # We reconnected an existing session
	if (state.busy): await state.busy_changed
	res = await _http_post(ApiRequest.new("login/tom_riddle", {
		"lpid": res.json.lpid,
		"chan": _solve_challenge(int(res.json.chid), res.json.cht),
		"ct": account.client_token,
		"pin": (null if account.pin == "" else account.pin),
		"time": account.playminutes
	}))
	login_running = false
	if !(await _is_final_login_result(res)):
		write_err("Api login failed.")
		return false
	_reconnect.resume()
	_keep_alive.resume()
	_config_fetch.resume()
	return true


## Change connection to another server.[br]
## This function is async and awaits a logout, then awaits the login
## to the new server.[br]
## You can force a reconnect to the current server with the second
## argument when you specify the same name as the current server
## as first argument.
func login_to_server(
	server_name:String, 
	force_same_server:bool = false
) -> bool:
	if configuration == null || configuration.servers.has(server_name):
		write_err("login_to_server failed. '%s' not found."%server_name)
		return false
	
	if force_same_server || server.server_name != server_name:
		await logout()
		server = configuration.get_server(server_name)
		return await login()
	return state.connected


func _is_final_login_result(res:ApiResult) -> bool:
	if res.get("json") == null:
		return false
	if (res.json.has("auth") && res.json.auth):
		state.connected = true
		account.playminutes = 0
		return true
	if (res.json.has("ok") && res.json.ok):
		account.playminutes = 0
		state.connected = true
		state.server_address = server.root_url
		write_log("Request #%d login completed to %s"%[state.requestid,state.server_address])
		var new_account = (res.json.newacc == 1)
		var need_save = (new_account || account.gamename.is_empty())
		account.game_has_account = (new_account || res.json.accountid > 0)
		if new_account:
			write_log("Game requires account! Writing configuration file.")
			account = ApiAccount.new(
				account.guid, 
				account.pin,
				account.client_token,
				res.json.displayname,
				res.json.accountid,
				true,
				0,
				res.json.game_name)
		if need_save:
			if account.gamename.is_empty():
				account.gamename = res.json.game_name
			await _save_api_config_file()
		if res.json.displayname != null:
			account.displayname = res.json.displayname
		state.dev_mode = (server.channel == "DEV")
		if res.json.game_sessionid != null:
			await _restore_game_session()
		else: 
			game_session.current = null
		login_completed.emit(state.server_address, new_account)
		login_running = false
		return true
	return false


func _restore_game_session() -> void:
	write_log("Restoring game session...")
	await game_session.refresh()
	
	
## [color=orange]awaitable[/color][br]
## Performs a logout and kills the server-side session state.[br]
## All local variables are back to default after this method.[br]
## [color=orange]NOTE:[/color] All background tasks stay alive![br]
## There will be an automatic reconnect within 10 seconds.[br]
## To go offline permanently, use [method shutdown].
func logout() -> void:
	write_log("Performing logout...")
	if (state.busy): await state.busy_changed
	var res := await _http_post(ApiRequest.new(ApiRequest.LOGOUT_PATH, {}))
	write_log("Request #%d logout completed."%state.requestid)
	state.connected = false
	state.session_cookie = ""
	logout_completed.emit()


## [color=orange]awaitable[/color][br]
## Disconnects ([method logout]) from the server and disables all background tasks.[br]
## A call to [method login] will revive them.
func shutdown() -> void:
	write_log("Performing shutdown...")
	_reconnect.pause()
	_keep_alive.pause()
	_config_fetch.pause()
	await logout()
	
#endregion

#region request queues
## [color=orange]awaitable[/color][br]
## Enqueues the specified request in the normal queue.[br][br]
## [color=lightblue][b]NOTE:[/b][/color] You should always use this method unless you have good reason
## to fire a request through [param run_immediate(...)] (high priority).
func run(
	path:String, 
	data:Dictionary
) -> ApiResult:
	return await ApiRequest.new(path, data).enqueue().finished


## [color=orange]awaitable[/color][br]
## Enqueues the specified request in the immediate queue, 
## bypassing any queued normal requests.
func run_immediate(
	path:String, 
	data:Dictionary
) -> ApiResult:
	return await ApiRequest.new(path, data, true).enqueue().finished


## Add a new scheduled Task to the task list and returns a reference to it.
func add_task(task:ApiTask, fire_immediately:bool = false) -> ApiTask:
	if !tasks.has(task):
		tasks.append(task)
	if fire_immediately:
		task.fire.call_deferred()
	return task


func _run_next() -> void:
	if (state.busy || _active_request != null): 
		return
	_active_request = null
	var is_high := false
	if (immediate_queue.size() > 0): 
		_active_request = immediate_queue.pop_front()
		is_high = true
	elif (normal_queue.size()  > 0): 
		_active_request = normal_queue.pop_front()
	if (_active_request == null): 
		return
	write_log("Dequeued next request")
	if (state.connected && !state.busy):
		await _http_post(_active_request)
		_active_request = null
		_run_next()
	else:
		_active_request.requeue()
		_active_request = null
		if state.ever_connected || configuration.auto_login:
			write_log("Relog required.")
			await login()
		else:
			write_log("Automatic reconnect is disabled.")

#endregion

#region http requests
# Get not supported. we run all post
#func _http_get(url: String, finished_callback: Callable, headers := []) -> void:
	#var err = request.request(
		#url,
		#headers,
		#HTTPClient.METHOD_GET
	#)
#
	#if err != OK:
		#printerr("HTTP GET failed to start: %s" % err)

func _http_post(request:ApiRequest) -> ApiResult:
	var params := {}
	#params.data = data
	params.data = JSON.stringify(_sanitize_for_json(request.data))
	# add app/module/func from supplied url
	var sa := request.url.split("/", false)
	match sa.size():
		2:
			params.action = sa[0]
			params.func   = sa[1]
			#unique_string = "%s.%s" % [params.action, params.func]
		3:
			params.app    = sa[0]
			params.action = sa[1]
			params.func   = sa[2]
			#unique_string = "%s.%s.%s" % [params.app, params.action, params.func]
	if state.answer != "":
		write_log("Injecting challenge answer")
		params.chan = state.answer
		state.answer = ""
	var json_body := JSON.stringify(_sanitize_for_json(params))
	var final_headers := [
		"Content-Type: application/json",
		"Content-Length: %d" % json_body.length()
	]
	if state.session_cookie != "":
		final_headers.append("Cookie: " + state.session_cookie)
		
	var err = runner.request(
		server.root_url,
		final_headers,
		HTTPClient.METHOD_POST,
		json_body
	)
	if err != OK:
		write_err("HTTP POST failed to start, putting back in queue: %s" % err)
		state.request_failed()
		request.requeue()
		return ApiResult.from_error(err)
	state.request_started()
	write_log("Request #%d started: %s\n%s"%[state.requestid,request.url,json_body.left(1024)])
	# Now we wait directly in this method for the result
	# This is the black magic to make the entire thing awaitable
	@warning_ignore("unsafe_cast")
	var r := await runner.request_completed as Array
	var result:HTTPRequest.Result	= r[0] as HTTPRequest.Result
	var response_code:int 			= r[1] as int
	var headers:PackedStringArray 	= r[2] as PackedStringArray
	var body:PackedByteArray 		= r[3] as PackedByteArray
	var rv := ApiResult.new(result, response_code, body)
	state.request_done()
	if (state.session_cookie == ""):
		for header in headers:
			if header.begins_with("Set-Cookie:"):
				# Wir extrahieren nur den Teil vor dem ersten Semikolon
				var cookie_content = header.replace("Set-Cookie: ", "").split(";")[0]
				state.session_cookie = cookie_content
	# network error (no http result!)
	if rv.network_result != HTTPRequest.RESULT_SUCCESS:
		write_log("Request #%d network error: "%[state.requestid,result])
		network_error.emit(result)
		login_running = false
		return rv
	if rv.json == null:
		write_err("Request #%d invalid json received:\n%s"%[state.requestid,rv.body_text.left(1024)])
		login_running = false
		return rv
	if response_code == 200:
		if rv.api_response.success:
			write_log("Request #%d response:\n%s"%[state.requestid,rv.json], 2)
			if rv.api_response.has("challenge"):
				state.answer = _solve_challenge(
					rv.api_response.challenge.chid, 
					rv.api_response.challenge.cht
				)
			_store_response_data(rv.api_response, rv.json)
			#request.emit_finished(rv)
		else:
			write_err("Server error: %s\n%s"%[rv.api_response.get("message", "- no error message -"),rv.json])
	else:
		if rv.http_result > 0: # 0 is an aborted request that never started
			request_error.emit(rv.http_result, rv.api_response.get("message", "- no error message -"))
		login_running = false
		write_err("Request #%d HTTP error: %s\n%s"%[state.requestid,rv.http_result,rv.body_text.left(1024)])
	request.emit_finished(rv)
	return rv


# Safety check for json-serialization
func _sanitize_for_json(data:Variant) -> Variant:
	if data is Dictionary:
		var rv := {}
		for key in data.keys():
			var new_key = str(key) if key is String || key is StringName else key
			rv[new_key] = _sanitize_for_json(data[key])
		return rv
	if data is Array:
		var rv := []
		for item in data:
			rv.append(_sanitize_for_json(item))
		return rv
	# Convert string names to native strings for json
	if data is StringName:
		return str(data)
		
	return data


func _store_response_data(api:Dictionary, json:Dictionary) -> void:
	# Store the server values for the account
	if (account.guid.is_empty()):
		account.guid = json.ag
		account.client_token = json.ct
	state.cssterm = api.cssterm
	if json.get("newacc", false):
		account.pin = json.newaccpin


func _solve_challenge(id:int, ch:String) -> String:
	write_log("Solving challenge#%d"%id)
	match id:
		1:	
			return ch.reverse()
		2:
			var rv := 0
			for c in ch:
				if c != "-":
					rv += ("0x" + c).hex_to_int()
			return str(rv)
		3:
			var rv := ""
			for i in range(0, ch.length() - 1, 2):
				rv += ch[i]
			return rv
		4:
			return "42" + ch.substr(2, ch.length() - 6) + "1337"
		_:
			write_err("Invalid challenge id received: ", id)
			return ""
#endregion

#region api config file (account file)
## Checks whether there is already a local stored account file.
func account_file_exists() -> bool:
	return FileAccess.file_exists(API_ACCOUNT_FILE)


func _save_api_config_file() -> void:
	DirAccess.make_dir_recursive_absolute(API_CONFIG_FOLDER)
	var cfg = {
		"ag": account.guid,
		"ai": account.accountid,
		"ct": account.client_token,
		"pi": (null if account.pin == "" else account.pin),
		"dn": account.displayname,
		"mi": account.playminutes,
		"gn": account.gamename,
		"iw": account.info_window_ever_shown
		}
	await FileAsync.write_aes_encrypted(API_ACCOUNT_FILE, cfg, API_CR_KEY)
	write_log("Configuration written (%s):\n%s"%[API_ACCOUNT_FILE, cfg])


func _load_api_config_file() -> void:
	if (FileAccess.file_exists(API_ACCOUNT_FILE)):
		var data := await FileAsync.read_aes_encrypted(API_ACCOUNT_FILE, API_CR_KEY) as Dictionary
		if data != null && !data.is_empty():
			account = ApiAccount.new(
				data.get("ag", ""), 
				str(data.get("pi", 1111)), 
				data.get("ct", ""), 
				data.get("dn", ""), 
				data.get("ai", -1), 
				true,
				data.get("mi", 0),
				data.get("gn", "")
			)
			account.info_window_ever_shown = data.get("iw", false)
			write_log("Api Client Config loaded successfully.")
		else:
			write_err("Api Client Config load failed!")
			DirAccess.remove_absolute(API_ACCOUNT_FILE)
			account = ApiAccount.new("","","","",0,false,0,"")
		return
	account = ApiAccount.new("","","","",0,false,0,"")

#endregion
