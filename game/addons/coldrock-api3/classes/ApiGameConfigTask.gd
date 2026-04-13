## Automatically updates the game configuration from the cloud
## based on the project settings (Default = 300 secs = 5 Minutes).[br]
class_name ApiGameConfigTask
extends ApiTask

var stay_alive := true
var first_run  := true

func _init(interval:float, cycling:bool) -> void:
	super._init(
		"gameconfig/get", 
		{}, 
		_process_config, 
		-1 if cycling else 1, 
		interval
	)
	stay_alive = cycling


func resume(fire_immediately:bool = false) -> void:
	if !Api.configuration.load_cloud_configuration:
		pause()
		return
	super.resume(fire_immediately)


func _cancel_now() -> void:
	if stay_alive:
		_cancel_requested = false
	else:
		super._cancel_now()


func _process_config(res:ApiResult) -> void:
	if Api.game_config == null:
		Api.game_config = ApiGameConfig.new()
	if res.success:
		var global  = res.json.get("global", {})
		var channel = res.json.get("channel", {})
		if global == null or global is Array: global = {}
		if channel == null or channel is Array: channel = {}
		var changed := Api.game_config.refresh(global, channel)
		if changed or first_run:
			first_run = false
			Api.game_configuration_changed.emit.call_deferred(Api.game_config)
	else:
		Api.write_err("Failed to update game configuration.")

