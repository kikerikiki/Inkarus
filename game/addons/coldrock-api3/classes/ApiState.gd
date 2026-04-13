## Data holder describing the current Api state.
class_name ApiState
extends RefCounted

## Emitted when the [color=lightblue]busy[/color] state changed.
signal busy_changed(busy:bool)
## Emitted when the [color=lightblue]connected[/color] state changed.
signal connected_changed(connected:bool)

## This variable is counting up forever and contains the 
## [color=lightblue]unique id[/color]
## of the last request run.[br]
## It can also be used to get the information,
## how many requests have been made since the game started.
var requestid		:= 0
## In case, a random challenge has been sent by the server,
## this variable contains the challenge answer to be injected with
## the next request.
var answer			:= ""

## The server session cookie.
var session_cookie	:= ""
## Server secret session information.
var cssterm			:= ""
## Client token assigned to us from the server.
var clienttoken		 = null
## This flag is set when connecting to the Api.[br]
## If the [color=lightblue]channel == "DEV"[/color], this is [code]true[/code],
## in all other cases it is [code]false[/code].
var dev_mode := false

## Gets or sets the busy state of the Api interface.
var busy := false:
	get: return busy
	set(value):
		if (value != busy):
			busy = value
			busy_changed.emit(busy)


## Gets or sets the connected state with the Api interface.
var connected 		:= false:
	get: return connected
	set(value):
		if (value != connected):
			connected = value
			if (!connected): 
				session_cookie = ""
				server_address = ""
			else:
				ever_connected = true
			connected_changed.emit(connected)

## If the Api has ever been connected in this session, this turns true.
var ever_connected := false

## Gets or sets the server address (IP Address or host name).
var server_address	:= "":
	get: return server_address
	set(value):
		if (value.contains("://")):
			server_address = value.split("://")[1].split("/")[0]
		else:
			server_address = value


## Invoked from the Api interface, when a request has been started.
## Increases the requestid and sets [color=lightblue]busy=true[/color].
func request_started() -> void:
	requestid += 1
	busy = true


## Invoked from the Api interface, when a request completed.
## Sets [color=lightblue]busy=false[/color].
func request_done() -> void:
	busy = false


## Invoked on error during a request execution.
## Sets [color=lightblue]busy=false[/color] and [color=lightblue]connected=false[/color].
func request_failed() -> void:
	busy = false
	connected = false
