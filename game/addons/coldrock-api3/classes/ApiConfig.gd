## Holds all configuration data for the api for this project.[br]
## Hardcoded configurations are set here for prod and beta which
## target the coldrock.games server.
## [color=lightblue]Tipp:[/color] Look for [param ApiDefaultConfig.tres]
## file in the root folder of this plugin and use 
## [color=lightblue]Save as...[/color] to create a copy and your own 
## custom configuration for your game.[br][br]
## You can load any custom configuration in the _ready function through
## [codeblock]
## Api.configuration = load("res://your_config.tres")
## [/codeblock]
@tool
class_name ApiConfig
extends Resource

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## Known servers to the api interface.
@export  var servers: Array[ApiServer]: 
	set(v): servers = v; emit_changed()

@export_group("Runtime")
## Enable to see request details in the console log.[br]
## Automatically disabled when running as export and not against the [param DEV] channel.[br]
## The numbers of the debug log level mean:[br]
## [color=lightblue]0=None, 1=Requests, 2=Full (incl. responses)[/color]
@export_enum("Off", "Activity only", "Full incl. Responses")  var debug_log:int = 0:
	set(v): debug_log = v; emit_changed()
## The GameGUID to connect to on the server.
@export  var game_guid: String = "":
	set(v): game_guid = v; emit_changed()
## Server name to use when exporting the project.
@export  var export_server:String = "PROD":
	set(v): export_server = v; emit_changed()

@export_group("DevServers")
## Server name to use when pressing F5/F6 and your local
## hostname is not in the list of dev_hosts.
@export  var ide_server:String = "LOCAL":
	set(v): ide_server = v; emit_changed()
## A list mapping local computer names to server entries.[br]
## Use the computer name as [param key] and the server as [param value].
@export  var dev_hosts:Dictionary:
	set(v): dev_hosts = v; emit_changed()

@export_group("GameConfig")
## True to use the serverside gameconfig feature
@export  var load_cloud_configuration  := true
## True to update the config at a set interval
@export  var auto_update_configuration := true
## The interval to update the configuration
@export  var update_interval_secs      := 300

@export_group("")
## Enable to allow the Api to connect here in the editor
## and you can see live server data while configuring the UI nodes
## of the Api.
@export  var connect_godot := false:
	set(v): 
		connect_godot = v
		emit_changed()
		if v: 
			Api.login.call_deferred()
		else:
			Api.shutdown.call_deferred()


## Define whether the node shall perform an Api login at 
## game start.[br]
## If this is set to [code]false[/code] you have to perform
## [method Api.login] manually whenever you want to connect to the Api.[br]
## [color=orange]NOTE:[/color] This has no effect on the [member connect_godot]
## flag, as the IDE-connection is a pure manual setting!
@export  var auto_login := true


func _init() -> void:
	if servers.is_empty():
		servers.append(ApiServer.create("PROD", "https://www.coldrock.games", "PROD"))
		servers.append(ApiServer.create("BETA", "https://www.coldrock.games", "BETA"))
		servers.append(ApiServer.create("LOCAL", "http://localhost", "DEV"))
		servers.append(ApiServer.create("MIKE", "http://192.168.0.99", "DEV"))
		ide_server = "LOCAL"
		dev_hosts["KELLERKIND"] = "MIKE"
		dev_hosts["RAPTOR"] = "MIKE"
		export_server = "PROD"


## Find a server by its name
func get_server(name:String) -> ApiServer:
	var active:ApiServer = null
	for srv:ApiServer in servers:
		if srv.server_name == name:
			active = srv
			break
	return active
