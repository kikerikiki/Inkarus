## Holds the result of an Api request.[br][br]
## This is a simple data holder containing only
## some fields to describe what happened and
## also holds the json response from the server.
class_name ApiResult
extends RefCounted

## This flag holds the sum of all things that can happen
## during a request (network errors, http errors, invalid json,...).[br][br]
## You can rely on this without looking into more details for a quick check,
## and create your request code like this:
## [codeblock]
## var res := await Api.run(....)
## if res.success:
##     # Do the positive stuff and continue.
##     do_something(res.json.some_value) 
## else:
##     # Print an error or do some retry.
##     # You may also want to look into
##     # network_result and/or http_result.
## [/codeblock]
var success:bool
## The json object received from the server.[br]
## If [member success]==[code]true[/code],
## this always contains a value.
var json:Dictionary
## Contains the [color=lightblue]response[/color] code
## of the server response. This is mainly internal data
## for this plugin, but feel free to take a look.[br][br]
## It also contains a server timestamp, the php success state and
## some other information normally not important for your running
## game.
var api_response:Dictionary
## The first level of errors that can occur.[br][br]
## If the http request could not even start due to a local
## problem (like OUT_OF_MEMORY), this member holds the result.[br][br]
## The success state is [member Error.OK].
var request_result:Error = Error.OK
## The network result. [member HTTPRequest.RESULT_SUCCESS] means "all good".
var network_result:HTTPRequest.Result
## The http response code. [color=lightblue]200[/color] means OK.
var http_result:int
## Holds the original unparsed text received in the body with all
## information 1:1 as it has been received from the server.
var body_text:String

func _init(network_result:HTTPRequest.Result, respcode:int, body:PackedByteArray) -> void:
	network_result = network_result
	http_result = respcode
	if body: 
		body_text = body.get_string_from_utf8()
		if body_text == "": json = {}
		else: json = JSON.parse_string(body_text) as Dictionary
	else:
		json = {}
	if json.get("response"):
		api_response = json.response as Dictionary
		if json.get("challenge"):
			api_response.challenge = json.challenge
			json.erase("challenge")
		json.erase("response")
		if json.data is Array:
			var njson = {}
			var i := 0
			for record in json.data:
				njson.set(str(i), json.data[i] as Dictionary)
				i += 1
			json = njson
		else:
			json = ({} if json.data.is_empty() else json.data as Dictionary)
	success = (
		#!json.is_empty() &&   # empty json can be returned by lobby query
		http_result == 200 && 
		request_result == Error.OK &&
		network_result == HTTPRequest.RESULT_SUCCESS
	)
	if success && json.has("success"):
		success = success && json.success


## Special factory method to create an error result
## based on a "Level 1" error, where the request could
## not even start.
static func from_error(err:Error) -> ApiResult:
	var rv = ApiResult.new(
		HTTPRequest.RESULT_CANT_CONNECT,
		0,
		[]
	)
	rv.success = false
	rv.request_result = err
	return rv
