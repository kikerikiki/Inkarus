@tool
extends Node

var clone_btn:Button
var target_hbox:HBoxContainer
var type_dropdown:OptionButton
var current_theme:Theme


func _enter_tree() -> void:
	clone_btn = Button.new()
	#clone_btn.text = "Clone Var"
	clone_btn.tooltip_text = "Clones the currently selected Type/Variation"
	clone_btn.icon = EditorInterface.get_base_control().get_theme_icon("Duplicate", "EditorIcons")
	clone_btn.pressed.connect(_on_clone_pressed)


func _exit_tree() -> void:
	if clone_btn and is_instance_valid(clone_btn):
		clone_btn.queue_free()


func inject_into_theme_editor(theme: Theme) -> void:
	current_theme = theme
	call_deferred("_inject_button")


func _inject_button() -> void:
	var base:Control = EditorInterface.get_base_control()
	var theme_editor:Node = _find_node_by_class(base, "ThemeTypeEditor")
	if not theme_editor:
		return
	# ThemeTypeEditor -> VBoxContainer (Child 0) -> HBoxContainer (Child 0)
	var vbox:Node = theme_editor.get_child(0)
	if vbox and vbox is VBoxContainer:
		target_hbox = vbox.get_child(0) as HBoxContainer
		if target_hbox:
			if clone_btn.get_parent():
				clone_btn.get_parent().remove_child(clone_btn)
			target_hbox.add_child(clone_btn)
			for child:Node in target_hbox.get_children():
				if child is OptionButton:
					type_dropdown = child
					break


func _find_node_by_class(current_node:Node, classname:String) -> Node:
	if current_node.get_class() == classname:
		return current_node
	for i:int in current_node.get_child_count():
		var child:Node = current_node.get_child(i)
		var result:Node = _find_node_by_class(child, classname)
		if result: return result
	return null


func _on_clone_pressed() -> void:
	if not current_theme or not type_dropdown:
		return
	var selected_id:int = type_dropdown.selected
	if selected_id < 0: return
	var source_name:String = type_dropdown.get_item_text(selected_id)
	var res := await (MsgBox.build()
		.set_title("Clone Type")
		.set_minimum_size_xy(400, 96)
		.add_textbox("New Name:", "txtNewName", source_name + "_copy")
		.add_callback("txtNewName", "text_changed", (func(newtext, msg:MsgBox): 
			msg.get_control("ok").disabled = (newtext == source_name))
		)
		.add_button("Clone Now", false, "ok")
		.add_button("Cancel", true)
		.show_async()
	)
	if res.button == "ok":
		var new_name:String = res.inputs.txtNewName
		if new_name.is_empty() or new_name == source_name:
			await MsgBox.build_simple("Invalid Name", "You must enter a new, unique name for the clone!")
			return
		_perform_cloning(source_name, new_name)
		await G.delay(0.5)
		for i:int in type_dropdown.item_count:
			if type_dropdown.get_item_text(i) == new_name:
				type_dropdown.selected = i
				type_dropdown.item_selected.emit(i)
				break
		await MsgBox.build_simple("Type Clone", "Variation [color=ciaccent]" + source_name + "[/color] was successfully cloned to [color=ciaccent]" + new_name + "[/color]!")


func _perform_cloning(source_name:String, new_name:String) -> void:
	if not current_theme:
		return
	var base_type:StringName = current_theme.get_type_variation_base(source_name)
	if base_type != &"":
		current_theme.set_type_variation(new_name, base_type)
	else:
		if current_theme.has_method("add_type"):
			current_theme.add_type(new_name)
	# 2. Clone Colors
	for item:StringName in current_theme.get_color_list(source_name):
		current_theme.set_color(item, new_name, current_theme.get_color(item, source_name))
	# 3. Clone Constants
	for item:StringName in current_theme.get_constant_list(source_name):
		current_theme.set_constant(item, new_name, current_theme.get_constant(item, source_name))
	# 4. Clone Fonts
	for item:StringName in current_theme.get_font_list(source_name):
		current_theme.set_font(item, new_name, current_theme.get_font(item, source_name))
	# 5. Clone Font Sizes
	for item:StringName in current_theme.get_font_size_list(source_name):
		current_theme.set_font_size(item, new_name, current_theme.get_font_size(item, source_name))
	# 6. Clone Icons (Textures)
	for item:StringName in current_theme.get_icon_list(source_name):
		current_theme.set_icon(item, new_name, current_theme.get_icon(item, source_name))
	# 7. Clone StyleBoxes (Requires Deep Copy!)
	for item:StringName in current_theme.get_stylebox_list(source_name):
		var original_sb:StyleBox = current_theme.get_stylebox(item, source_name)
		if original_sb:
			current_theme.set_stylebox(item, new_name, original_sb.duplicate(true))
