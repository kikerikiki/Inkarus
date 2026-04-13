## Tool plugin (Project -> Tools) to scan the IDE NodeTree.[br]
## This is mainly used for addon-development.
@tool
class_name IDEScanner
extends Object

## [color=orange]awaitable[/color][br]
## Opens the scan window to enter the search arguments and then launches the scan.
static func scan() -> void:
	var res := await (MsgBox.build()
		.set_title("IDE NodeTree Scanner Utility")
		.set_minimum_size_xy(640, 300)
		.add_text_top("With this tool you can scan the NodeTree of the Godot IDE to find the internal names of the elements.")
		.add_text_top("This helps you find the hook points when writing a plugin that shall tweak the official IDE system in its native dialogs.")
		.add_text("To reduce the output length, enter a string below to search for, like [color=ciaccent]'theme'[/color].")
		.add_textbox("Filter String:", "filter")
		.add_textbox("Output File:", "outfile", "res://ide_tree.txt")
		.add_checkbox("resolve_tree", "Resolve tree on filter hit (Found nodes will expose all children)", true)
		.add_button("Scan Now", true, "ok")
		.add_button("Cancel")
		.show_async())
	if res.button == "ok":
		_execute_scan(res.inputs.filter, res.inputs.outfile, res.inputs.resolve_tree)


static func _execute_scan(filter:String, out_file_name:String, resolve_tree_on_hit:bool) -> void:
	filter = filter.strip_edges().to_lower()
	print("Scanning Godot Editor UI with filter: '", filter, "'... please wait.")
	var base_control:Control = EditorInterface.get_base_control()
	var file:FileAccess = FileAccess.open(out_file_name, FileAccess.WRITE)
	if file:
		file.store_string(">>> GODOT 4.6+ IDE TREE DUMP <<<\n")
		if filter != "":
			file.store_string("Filter active: '" + filter + "' (Resolve Tree: " + str(resolve_tree_on_hit) + ")\n\n")
		# Initialer Aufruf mit dem neuen Parameter
		_dump_ui_tree(base_control, "", file, filter, resolve_tree_on_hit)
		file.close()
		EditorInterface.get_resource_filesystem().scan()
		while EditorInterface.get_resource_filesystem().is_scanning():
			await G.wait_for_scene(base_control)
		await MsgBox.build_simple("Scanner Success", "Scan complete! Dump saved to: [color=orange]" + out_file_name + "[/color]")
	else:
		await MsgBox.build_simple("Scanner Error", "[color=orange]Critical Error:[/color] Could not open file for writing.")


static func _dump_ui_tree(node:Node, indent:String, file:FileAccess, filter:String, resolve_tree:bool, force_include:bool = false) -> void:
	var c_name:String = node.get_class()
	var n_name:String = node.name
	var is_hit:bool = (filter == "" or filter in c_name.to_lower() or filter in n_name.to_lower())
	var should_print:bool = is_hit or force_include
	if should_print:
		var line:String = indent + "- " + c_name + " (" + n_name + ")\n"
		file.store_string(line)
	# Wenn wir einen Hit haben und auflösen sollen, zwingen wir alle Kinder in den Dump
	var pass_force:bool = force_include or (is_hit and resolve_tree)
	var next_indent:String = indent + "  "
	for i:int in node.get_child_count():
		var child:Node = node.get_child(i)
		_dump_ui_tree(child, next_indent, file, filter, resolve_tree, pass_force)
