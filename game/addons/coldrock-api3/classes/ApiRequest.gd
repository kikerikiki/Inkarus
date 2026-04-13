## Internal utility class for the Api interface.[br][br]
## Contains all buffered data to launch a request to the server.[br]
## This is the class that gets enqueued to the queues.
class_name ApiRequest
extends RefCounted

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## URL path to the api login function
const LOGIN_PATH	:= "login/hello"
## URL path to the api logout function
const LOGOUT_PATH	:= "account/byebye"

## Emitted when this request has been dequeued and completed.
signal finished(result:ApiResult)

## The URL for the request.
var url:String
## The payload (body) data of the request.
var data:Dictionary
## Priority of this request (0=normal, 1=immediate).
var priority:int = 0


func _init(
	target_url:String, 
	params:Dictionary, 
	high_priority:bool = false
) -> void:
	url 		= target_url
	data 		= params
	priority	= 1 if high_priority else 0


## Enqueues the request on the global Api.[br]
## Chooses normal or immediate queue based on the priority
## member variable (0=normal, 1=high/immediate).
func enqueue() -> ApiRequest:
	Api.write_log("Enqueue '%s' to '%s' queue"%[url,"normal" if priority == 0 else "high"])
	if priority == 0: Api.normal_queue.append(self)
	else: Api.immediate_queue.append(self)
	Api._run_next()
	return self


## Raises the [member finished] signal.
func emit_finished(res:ApiResult) -> void:
	finished.emit(res)


## Similar to enqueue but puts the request at first position
## in the queue.[br]
## This function is used, when a request failed to start to
## keep the order of enqueued requests intact.[br]
## This function also checks, whether the request is a login
## or logout request. Those are never enqueued.
func requeue() -> void:
	if (url == LOGIN_PATH || url == LOGOUT_PATH):
		return
	if priority == 0: Api.normal_queue.push_front(self)
	else: Api.immediate_queue.push_front(self)
