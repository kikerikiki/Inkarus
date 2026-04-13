class_name RaceItem
extends RefCounted

## Represents a single entry in a RaceTable.

var name:String = ""
var probability:float = 1.0
var unique:bool = false
var always:bool = false
var enabled:bool = true

# The flexible payload data (e.g. { "item_id": "sword", "dmg": 50 })
var attributes:Dictionary = {}

# Reference to a subtable. Can be a String (table name) or a RaceTable object.
var subtable_ref:Variant = null 

func _init(data:Dictionary={}) -> void:
	if data.is_empty(): return
	
	name = data.get(RaceConfig.KEY_NAME, "unnamed_item")
	probability = data.get(RaceConfig.KEY_PROBABILITY, 1.0)
	unique = data.get(RaceConfig.KEY_UNIQUE, false)
	always = data.get(RaceConfig.KEY_ALWAYS, false)
	enabled = data.get(RaceConfig.KEY_ENABLED, true)
	
	# Load Payload
	if data.has(RaceConfig.KEY_ATTRIBUTES):
		attributes = data[RaceConfig.KEY_ATTRIBUTES]
	
	# Handle Subtable Reference (can be name string or nested dict definition)
	if data.has(RaceConfig.KEY_SUBTABLE):
		subtable_ref = data[RaceConfig.KEY_SUBTABLE]

func get_payload() -> Dictionary:
	if RaceConfig.RACE_LOOT_DATA_DEEP_COPY:
		return attributes.duplicate(true)
	return attributes
