class_name RaceManager
extends Node

## Main Manager for the RACE system.
## Add this as Autoload "Race" in Project Settings.

# Cache: "table_name" -> RaceTable
var _tables:Dictionary = {}

# Signal for async loading
signal table_loaded(table_name:String, success:bool)

func _ready() -> void:
	randomize() # Ensure randomness

## Synchronous check if a table exists
func has_table(name:String) -> bool:
	return _tables.has(name)

## Get a table object directly (mostly internal use)
func get_table(name:String) -> RaceTable:
	if _tables.has(name):
		return _tables[name]
	push_warning("RACE: Table not found: " + name)
	return null

## The main entry point to get loot
func query_table(table_name:String) -> Array[Dictionary]:
	var tbl := get_table(table_name)
	if tbl == null: return []
	return tbl.query(self)

## Clear cache
func clear() -> void:
	_tables.clear()

#region Loading System

## Loads a race table JSON file asynchronously.
## Returns awaitable.
func load_table_async(filename:String) -> bool:
	var path := RaceConfig.RACE_ROOT_FOLDER + filename
	if not filename.ends_with(".json"):
		path += ".json"
		
	# Use the provided FileAsync class
	var data = await FileAsync.read_json(path)
	
	if data == null:
		push_error("RACE: Failed to load or parse: " + path)
		table_loaded.emit(filename, false)
		return false
	
	if not data is Dictionary:
		push_error("RACE: Root format invalid (must be dict): " + path)
		table_loaded.emit(filename, false)
		return false
		
	_parse_and_cache_table(filename.get_basename(), data)
	table_loaded.emit(filename, true)
	return true

## Parses the JSON dictionary into RaceTable/RaceItem objects
func _parse_and_cache_table(tbl_name:String, data:Dictionary) -> void:
	var table := RaceTable.new(tbl_name)
	
	# Table properties
	if data.has(RaceConfig.KEY_ENABLED):
		table.enabled = data[RaceConfig.KEY_ENABLED]
		
	# Items parsing
	if data.has(RaceConfig.KEY_ITEMS) and data[RaceConfig.KEY_ITEMS] is Array:
		var items_arr:Array = data[RaceConfig.KEY_ITEMS]
		for item_data in items_arr:
			if item_data is Dictionary:
				var item := RaceItem.new(item_data)
				
				# Handle Inline Subtables (nested definitions in JSON)
				if item_data.has(RaceConfig.KEY_SUBTABLE):
					var sub_ref = item_data[RaceConfig.KEY_SUBTABLE]
					if sub_ref is Dictionary:
						# It's a nested table definition, not a string reference
						# We need to parse this recursive anonymously
						var anon_name := tbl_name + "_sub_" + item.name
						item.subtable_ref = _create_anonymous_table(anon_name, sub_ref)
					# If it's a String, RaceItem constructor already handled it
				
				table.add_item(item)
	
	_tables[tbl_name] = table

# Helper for recursive JSON structures where subtable is defined inline
func _create_anonymous_table(name:String, data:Dictionary) -> RaceTable:
	var table := RaceTable.new(name)
	# ... logic similar to _parse_and_cache_table but returning object ...
	# Simplified for inline: usually inline tables just have items list
	if data.has(RaceConfig.KEY_ITEMS) and data[RaceConfig.KEY_ITEMS] is Array:
		for item_data in data[RaceConfig.KEY_ITEMS]:
			if item_data is Dictionary:
				var item := RaceItem.new(item_data)
				# Recursive nesting could go deeper here theoretically
				table.add_item(item)
	return table

#endregion
