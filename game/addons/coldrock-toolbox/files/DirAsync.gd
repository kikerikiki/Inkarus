## Async directory operation methods.
## [br][br]
## [color=orange]Note: This is a static utility class and should not be instantiated.[/color]
class_name DirAsync
extends Object

#region read_tree
## Holds the filter criteria for [method read_tree].
## Default is [color=lightblue]TreeScope.ALL[/color].
enum TreeScope {
	ALL,
	FOLDERS_ONLY,
	FILES_ONLY,
}

## [color=orange]awaitable[/color][br]
## Read the contents of an entire directory tree.[br]
## Use TreeScope to specify, which items to return.
static func read_tree(
	path:String,
	relative:bool = false,
	scope:TreeScope = TreeScope.ALL
) -> PackedStringArray:
	return await Task.run(func(task, path, relative, scope:TreeScope):
		var result: PackedStringArray = []
		_read_tree_internal(path, path, relative, scope, result)
		return result
	, [path, relative, scope]).finished


static func _read_tree_internal(
	root:String,
	current:String,
	relative:bool,
	scope:TreeScope,
	result:PackedStringArray
) -> void:
	var dir := DirAccess.open(current)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry != "." and entry != "..":
			var full_path := current.path_join(entry)
			var is_dir := dir.current_is_dir()
			var out_path := full_path
			if relative:
				out_path = full_path.replace(root + "/", "")
			if is_dir:
				if scope != TreeScope.FILES_ONLY:
					result.append(out_path)
				_read_tree_internal(root, full_path, relative, scope, result)
			else:
				if scope != TreeScope.FOLDERS_ONLY:
					result.append(out_path)
		entry = dir.get_next()
	dir.list_dir_end()
#endregion

#region create and delete tree
## [color=green]synchronous[/color][br]
## Create an entire tree in one go.[br]
## You send a path with or without a filename at the end (2nd argument),
## and this function will split it and create the entire tree of 
## directories recursively in one go.[br]
## This function is [b]not async[/b] as creating a few folders on todays
## SSD and M.2 drives takes probably less or equal time to spawning a thread
## for a single call.
## This function only works in the [color=lightblue]res://[/color] and 
## [color=lightblue]user://[/color] structures.[br][br]
## [color=orange][b]NOTE:[/b][/color] Keep in mind, that writing
## to the [color=lightblue]res://[/color] structure is only allowed
## in [code]@tool[/code] editor components![br]
## Trying to create trees on a drive ([color=lightblue]C:, D:[/color], etc) is refused.
static func create_tree(
	path:String, 
	path_contains_filename := false
) -> bool:
	var p = path.get_base_dir() if path_contains_filename else path
	var err := DirAccess.make_dir_recursive_absolute(p)
	return (err == Error.OK)


## [color=orange]awaitable[/color][br]
## Removes an entire tree including all files in one go.[br][br]
## [color=red][b]WARNING:[/b][/color] To prevent this function from
## being the seventh gate of hell, this function only works for subfolders
## of [color=lightblue]user://[/color]![br][br]
## - Deleting anything from a drive ([color=lightblue]C:, D:[/color], etc) is refused.[br]
## - Deleting anything from [color=lightblue]res://[/color] is refused.[br]
## - Deleting [color=lightblue]user://[/color] is refused.[br]
static func delete_tree(path:String) -> bool:
	return await Task.run(func(task, path:String):
		return _delete_tree_internal(path)
	,path).finished


static func _delete_tree_internal(path:String) -> bool:
	# Absolute safety gate: ONLY user://
	if !path.begins_with("user://"):
		printerr("remove_tree: Refusing to delete non-user path: " + path)
		return false
	if path == "user://":
		printerr("remove_tree: Refusing to delete user root-folder: " + path)
		return false
	if !DirAccess.dir_exists_absolute(path):
		return true # nothing to do
	var dir := DirAccess.open(path)
	if dir == null:
		return false
	var rv := true
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name == "." or name == "..":
			name = dir.get_next()
			continue
		var full_path := path.path_join(name)
		if dir.current_is_dir():
			# recurse into subdirectory
			rv = rv && _delete_tree_internal(full_path)
		else:
			# delete file
			DirAccess.remove_absolute(full_path)
		name = dir.get_next()
	dir.list_dir_end()
	# directory is now empty → remove it
	DirAccess.remove_absolute(path)
	return rv

#endregion
