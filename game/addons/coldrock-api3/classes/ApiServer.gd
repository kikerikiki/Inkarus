## Data holder to describe an Api server.
class_name ApiServer
extends Resource

## Human readable server name
## (like [color=lightblue]"DEV"[/color] or [color=lightblue]"PROD"[/color]).
@export  var server_name	:= ""
## The URL of the api on that server.[br]
## This is a fully qualified URL, 
## starting with [code]http://[/code] or [code]https://[/code]
## [br]and ending with the api version, [color=lightblue]NOT with "/index.php"[/color].
## [br][br][b][color=lightblue]Example:[/color][/b]
## To reach the api on the localhost's xampp (or similar),[br]
## the URL reads [code]"http://localhost/api/3"[/code][br] 
## and not [code]"http://localhost/api/3/index.php"[/code].
@export  var root_url		:= "http://localhost/api/3"
## Game Channel to use (DEV, BETA or PROD)
@export  var channel		:= ""

## Static factory method to create a server instance.
static func create(name:String, root:String, ch:String) -> ApiServer:
	var s := ApiServer.new()
	s.server_name = name
	s.root_url 	= root + ("" if root.ends_with(".php") else "/api/3/index.php")
	s.channel 	= ch
	s.resource_name = name
	return s
