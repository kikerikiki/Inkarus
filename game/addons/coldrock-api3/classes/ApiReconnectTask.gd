## Automatically added when the Api is instantiated.[br]
## This task is scheduled for 10.0 seconds.[br]
## If the Api is offline, it will try to reconnect.[br]
## If the Api is online, this task does nothing.[br]
class_name ApiReconnectTask
extends ApiTask

var _timecounter = 0

func _init() -> void:
	super._init("login/keep_alive", {}, Callable(), -1, 10.0)
	_ignore_invalid_callback = true


func _cancel_now() -> void:
	_cancel_requested = false


## Check online state and reconnect if necessary.
func fire() -> void:
	_timeout = max(0.0, _timeout - interval)
	# count up the played minutes
	if Api.account != null:
		_timecounter += 1
		if _timecounter == 6:
			Api.account.playminutes += 1
			_timecounter = 0
			await Api._save_api_config_file()
	if !Api.state.connected && Api.configuration != null && Api.server != null:
		Api.write_log("Reconnecting...")
		await super.fire()
