## Automatically pings the server every 
## [constant SESSION_LIFE_TIME] - 60 seconds.[br]
class_name ApiKeepAliveTask
extends ApiTask

## Mirror value of the server-side session TTL.
const SESSION_LIFE_TIME := 600

var _timearg = { "time": 0 }

func _init() -> void:
	super._init(
		"login/keep_alive", 
		_timearg, 
		Callable(), 
		-1, 
		SESSION_LIFE_TIME - 60
	)
	_ignore_invalid_callback = true


func _cancel_now() -> void:
	_cancel_requested = false


## Report playtime and ping the session
func fire() -> void:
	var curmins := 0
	if Api.account != null:
		curmins = Api.account.playminutes
		_timearg.time = curmins
	else:
		_timearg.time = 0
	await super.fire()
	if last_tick_success:
		Api.account.playminutes -= curmins
		await Api._save_api_config_file()
