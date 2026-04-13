## Holds the cloud game configuration.[br]
## It has three parts:[br]
## - The global config (from the cloud)[br]
## - The channel config (from the cloud)[br]
## - The effective config [color=orange](That's the one you should use!)[/color][br]
## You may look up the [member global_config] and [member channel_config] if there is need,
## but you should only use the [member effective] configuration to make decisions.
class_name ApiGameConfig
extends RefCounted

## Plugin internal static bridge.
static var Api:Api3:
	get: return Api3.instance

## The global configuration (1:1 cloud content).
var global:Dictionary

## The channel-specific overrides (1:1 cloud content).
var channel:Dictionary

## The merged configuration to be used for game logic.
var effective:Dictionary


## Called from the [ApiGameConfigTask].[br]
## Receives the config from the backend and merges global and channel data.[br]
## Returns [code]true[/code] if the effective configuration has changed.
func refresh(global_config:Dictionary, channel_config:Dictionary) -> bool:
	var rv:bool = false
	var old_config:Dictionary = effective.duplicate(true)
	global  = global_config
	channel = channel_config
	_match_configurations(global, channel_config)
	if old_config != effective:
		rv = true
	return rv


func _match_configurations(global_config:Dictionary, channel_config:Dictionary) -> void:
	effective = global_config.duplicate(true)
	_deep_merge(effective, channel_config)


func _deep_merge(target:Dictionary, override:Dictionary) -> void:
	for key in override:
		if target.has(key) && typeof(target[key]) == TYPE_DICTIONARY && typeof(override[key]) == TYPE_DICTIONARY:
			_deep_merge(target[key], override[key])
		else:
			target[key] = override[key]
