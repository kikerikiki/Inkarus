class_name RaceTable
extends RefCounted

## A container for RaceItems with weighted random logic.

var name:String
var items:Array[RaceItem] = []
var enabled:bool = true
var loot_count:int = 1

func _init(_name:String) -> void:
	name = _name

func add_item(item:RaceItem) -> void:
	items.append(item)

## Main logic to retrieve loot from this table.
## Returns an Array of Dictionaries (The Loot).
func query(recursive_manager:Object) -> Array[Dictionary]:
	if not enabled or items.is_empty():
		return []

	var result:Array[Dictionary] = []
	
	# 1. Separation: Filter enabled items
	var pool:Array[RaceItem] = []
	var always_items:Array[RaceItem] = []
	var total_weight:float = 0.0
	
	for item in items:
		if not item.enabled: continue
		
		if item.always:
			always_items.append(item)
		else:
			pool.append(item)
			total_weight += item.probability

	# 2. Process "Always" items
	for item in always_items:
		_add_loot_to_result(item, result, recursive_manager)

	# 3. Process Weighted Random items
	# If we have no weight, we can't roll.
	if total_weight <= 0.0:
		return result

	var loops := loot_count
	var current_pool := pool.duplicate() # Shallow copy for manipulation if unique
	var current_weight := total_weight

	while loops > 0 and not current_pool.is_empty():
		loops -= 1
		
		var roll := randf_range(0.0, current_weight)
		var running_val:float = 0.0
		var selected_item:RaceItem = null
		var selected_index:int = -1
		
		# Roulette selection
		for i in current_pool.size():
			var itm:RaceItem = current_pool[i]
			running_val += itm.probability
			if roll <= running_val:
				selected_item = itm
				selected_index = i
				break
		
		# Fallback (rounding errors)
		if selected_item == null:
			selected_item = current_pool.back()
			selected_index = current_pool.size() - 1

		if selected_item != null:
			_add_loot_to_result(selected_item, result, recursive_manager)
			
			# Handle Unique: Remove from pool and reduce weight
			if selected_item.unique:
				current_weight -= selected_item.probability
				current_pool.remove_at(selected_index)
	
	return result

func _add_loot_to_result(item:RaceItem, result_array:Array[Dictionary], manager:Object) -> void:
	# Get the base payload
	var loot_data := item.get_payload()
	
	# Add metadata useful for debugging
	loot_data["_race_source"] = name
	loot_data["_race_item"] = item.name
	
	# Recursion: Check for subtable
	if item.subtable_ref != null:
		var sub_loot:Array[Dictionary] = []
		
		if item.subtable_ref is String:
			# String Reference -> Call back to Manager to find table
			if manager.has_method("query_table"):
				sub_loot = manager.query_table(item.subtable_ref)
		elif item.subtable_ref is RaceTable:
			# Direct Object Reference
			sub_loot = item.subtable_ref.query(manager)
			
		# Merge subtable loot into this item's payload
		# GML behavior: "subtable_result": [ ... ]
		if not sub_loot.is_empty():
			loot_data["subtable_result"] = sub_loot
			
	result_array.append(loot_data)

func set_all_enabled(is_enabled:bool) -> void:
	for item in items:
		item.enabled = is_enabled
