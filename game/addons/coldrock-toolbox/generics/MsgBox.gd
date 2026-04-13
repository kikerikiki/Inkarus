## Universal MessageBox Builder class that can create entire UIs,
## be it popups, wizards or simple error messages.[br]
## Can add controls (textboxes, checkboxes, radio buttons, even images and detail-sections),
## can play audio and is [color=orange]awaitable[/color].[br][br]
## Here is an example for a MsgBox that shows two images and buttons:
## [codeblock]
## var res := await (MsgBox.build()
## 		.add_button(UiButton.ACCEPT, true)
## 		.add_button(UiButton.DECLINE)
## 		.add_text_top("[color=ciaccent]Connect to online services[/color]", true)
## 		.add_text("To continue you need to accept our terms and conditions.")
## 		.add_text("<imagine here are urls to the terms>")
## 		.set_title("Api Connect")
## 		.add_image("res://assets/images/game-banner.png", MsgBox.ImagePlacement.TOP)
## 		.add_image("res://assets/images/icons/question.png", MsgBox.ImagePlacement.LEFT)
## 		.show_async())
## if res.button == UiButton.ACCEPT:
## 		Api.login()
## [/codeblock]
## [br]The return value of the [code].show_async()[/code] method is a [Dictionary] containing this structure:
## [codeblock]
## {
##     "button": "buttontext",
##     "inputs": {
##        ..all the input controls with their id and value...
##     }
## }
## [/codeblock]
class_name MsgBox 
extends RefCounted

enum ImagePlacement { TOP, LEFT }
enum ButtonAlign { BOTTOM_CENTER, BOTTOM_RIGHT, BOTTOM_LEFT, RIGHT_VERTICAL }

## The Canvas Layer to render the MsgBox. [code]100[/code] is the maximum, Godot accepts.
const MSGBOX_LAYER := 100
## The minimum size of a MsgBox
var _custom_min_size: Vector2i = Vector2i.ZERO

var _theme_variation: String = ""
var _title: String = "Message"
var _button_align: ButtonAlign = ButtonAlign.BOTTOM_CENTER

var _images: Dictionary = {}
var _texts: Array[Dictionary] = []
var _inputs: Array[Dictionary] = []
var _buttons: Array[Dictionary] = []
var _details: String = ""

var _open_sound: AudioStream = null
var _button_sound: AudioStream = null
var _control_themes: Dictionary = {}
var _callbacks:Array[Dictionary] = []
var _active_controls:Dictionary = {}

## Creates a new instance of the MsgBox builder. Optionally takes a theme type variation for the window.
static func build(theme_type_variation: String = "") -> MsgBox:
	var msg := MsgBox.new()
	msg._theme_variation = theme_type_variation
	return msg


## [color=orange]awaitable[/color][br]
## Quick-launcher for a simple message box with just a title, text, and an OK button.
static func build_simple(title: String, text: String, theme_type_variation: String = "") -> Dictionary:
	return await (MsgBox.build(theme_type_variation) 
		.set_title(title) 
		.add_text(text, true) 
		.show_async())


## Overrides the default responsive sizing of the dialog.
func set_minimum_size(size: Vector2i) -> MsgBox:
	_custom_min_size = size
	return self


## Overrides the default responsive sizing of the dialog as two separate dimensions.
func set_minimum_size_xy(x:int, y:int) -> MsgBox:
	_custom_min_size = Vector2i(x, y)
	return self


## Sets the window title of the message box.
func set_title(title: String) -> MsgBox:
	_title = title
	return self


## Adds an image to the dialog. Can be called up to two times: once for TOP and once for LEFT.
func add_image(path: String, placement: ImagePlacement) -> MsgBox:
	# Protect against multiple assignments of the same placement
	if _images.has(placement):
		push_error("MsgBox: An image for this placement is already assigned! Skipping '" + path + "'.")
		return self
	_images[placement] = path
	return self


## Assigns an AudioStream to be played immediately when the message box appears.
func set_open_sound(stream: AudioStream) -> MsgBox:
	_open_sound = stream
	return self


## Assigns an AudioStream to be played whenever a user clicks any of the dialog buttons.
func set_button_sound(stream: AudioStream) -> MsgBox:
	_button_sound = stream
	return self


## Applies a specific theme type variation to all controls of a certain class (e.g. "Button", "Label") within the dialog.
func set_control_theme(control_class: String, variation: String) -> MsgBox:
	_control_themes[control_class] = variation
	return self


## Registers a callback for a specific control's signal.
## [color=orange]NOTE:[/color] The MsgBox instance will be passed as the LAST argument to your callback.
func add_callback(id:String, signal_name:String, callback:Callable) -> MsgBox:
	_callbacks.append({"id": id, "signal": signal_name, "cb": callback})
	return self


## Retrieves a control by its ID. Only works inside callbacks (after show_async started).
func get_control(id:String) -> Control:
	return _active_controls.get(id, null)


## Adds text to the top section of the message box. Can optionally be rendered in bold font.
func add_text_top(text: String, centered:bool = false, bold: bool = false) -> MsgBox:
	_texts.append({"zone": "top", "text": text, "center": centered, "bold": bold})
	return self


## Adds standard body text to the middle section of the message box.
func add_text(text: String, centered:bool = false) -> MsgBox:
	_texts.append({"zone": "mid", "text": text, "center": centered, "bold": false})
	return self


## Adds text to the bottom section of the message box, just above the buttons. Can optionally be rendered in bold.
func add_text_bottom(text: String, centered:bool = false, bold: bool = false) -> MsgBox:
	_texts.append({"zone": "bot", "text": text, "center": centered, "bold": bold})
	return self


## Adds a text input field (LineEdit). Requires a unique ID to retrieve the value later.[br]
## You may optionally specify a [param password_char] like [code]"*"[/code] or [code]"•"[/code] to make it a masked input for passwords.
func add_textbox(label:String, id: String, default_text: String = "", password_char: String = "") -> MsgBox:
	_inputs.append({"type": "textbox", "label": label, "id": id, "default": default_text, "password_char": password_char})
	return self


## Adds a checkbox. Requires a unique ID to retrieve its boolean state later.
func add_checkbox(id: String, text: String, checked: bool = false) -> MsgBox:
	_inputs.append({"type": "checkbox", "id": id, "text": text, "checked": checked})
	return self


## Adds a clickable button to the dialog. If result_id is empty, the button's text is used as the ID.
func add_button(text: String, is_default: bool = false, result_id: String = "") -> MsgBox:
	var actual_id := result_id if result_id != "" else text
	_buttons.append({"text": text, "id": actual_id, "default": is_default})
	return self


## Defines how the buttons are aligned (e.g. centered at the bottom, or vertically on the right side).
func set_button_align(align: ButtonAlign) -> MsgBox:
	_button_align = align
	return self


## Adds a hidden multiline text area at the bottom that can be expanded via a "Details >>" button.
func add_details(text: String) -> MsgBox:
	_details = text
	return self


## [color=orange]awaitable[/color][br]
## Generates the UI, pops it up, and waits for user interaction. Returns a dictionary containing the clicked button and all input values.
func show_async() -> Dictionary:
	# Fallback for missing buttons
	if _buttons.is_empty():
		add_button("OK", true)
	# Setup the main window instance
	var window := Window.new()
	window.title = _title
	window.exclusive = G.is_editor_context
	window.maximize_disabled = true
	window.minimize_disabled = true
	window.transient = true
	#window.wrap_controls = true
	if _theme_variation != "":
		window.theme_type_variation = _theme_variation
	# Setup background panel
	var bg_panel := PanelContainer.new()
	bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	if _control_themes.has("PanelContainer"):
		bg_panel.theme_type_variation = _control_themes["PanelContainer"]
	window.add_child(bg_panel)
	# Apply margins
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	bg_panel.add_child(margin)
	# Main layout wrapper determines button placement logic
	var layout_spacing := 32
	var main_layout: BoxContainer
	if _button_align == ButtonAlign.RIGHT_VERTICAL:
		main_layout = HBoxContainer.new()
		main_layout.add_theme_constant_override("separation", layout_spacing)
	else:
		main_layout = VBoxContainer.new()
		main_layout.add_theme_constant_override("separation", layout_spacing)
	margin.add_child(main_layout)
	# Build text and image wrapper for the L-shape logic
	var text_image_vbox := VBoxContainer.new()
	text_image_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_layout.add_child(text_image_vbox)
	# Inject top image
	_build_top_image(text_image_vbox)
	# Setup horizontal container for left image and texts
	var content_hbox := HBoxContainer.new()
	content_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_hbox.add_theme_constant_override("separation", 20)
	text_image_vbox.add_child(content_hbox)
	# Inject left image
	_build_left_image(content_hbox)
	# The master text/input container with 20px paragraph separation
	var content_vbox := VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 20)
	content_hbox.add_child(content_vbox)
	# Build actual texts and inputs
	_build_content(content_vbox)
	_build_details(content_vbox)
	var input_nodes: Dictionary = {}
	_build_inputs(content_vbox, input_nodes)
	# Build the button container based on alignment with 12px separation
	var btn_container: BoxContainer
	if _button_align == ButtonAlign.RIGHT_VERTICAL:
		btn_container = VBoxContainer.new()
	else:
		btn_container = HBoxContainer.new()
		if _button_align == ButtonAlign.BOTTOM_CENTER:
			btn_container.alignment = BoxContainer.ALIGNMENT_CENTER
		elif _button_align == ButtonAlign.BOTTOM_RIGHT:
			btn_container.alignment = BoxContainer.ALIGNMENT_END
	btn_container.add_theme_constant_override("separation", 12)
	main_layout.add_child(btn_container)
	# Setup signal logic and instance buttons
	var result_data := {"button": "", "inputs": {}}
	var instanced_buttons: Array[Button] = []
	for btn_def in _buttons:
		var btn := Button.new()
		btn.text = btn_def["text"]
		if _control_themes.has("Button"):
			btn.theme_type_variation = _control_themes["Button"]
		btn_container.add_child(btn)
		instanced_buttons.append(btn)
		_active_controls[btn_def["id"]] = btn
		if btn_def["default"]:
			btn.grab_focus.call_deferred()
		btn.pressed.connect(func():
			_play_sound(window, _button_sound)
			result_data["button"] = btn_def["id"]
			for key in input_nodes:
				var node = input_nodes[key]
				if node is LineEdit:
					result_data["inputs"][key] = node.text
				elif node is CheckBox:
					result_data["inputs"][key] = node.button_pressed
			window.queue_free()
		)
	window.close_requested.connect(func(): window.queue_free())
	var tree := Engine.get_main_loop() as SceneTree
	var blocker := CanvasLayer.new()
	blocker.layer = MSGBOX_LAYER
	var dim_rect := ColorRect.new()
	dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_rect.color = Color(0, 0, 0, 1)
	dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	dim_rect.visible = false
	blocker.add_child(dim_rect)
	tree.root.add_child(blocker)
	window.tree_exited.connect(blocker.queue_free)
	tree.root.add_child(window)
	tree.root.close_requested.connect(window.queue_free)
	var min_window_width := maxi(400, int(margin.get_combined_minimum_size().x))
	var btn_ratio := 0.20 if _button_align == ButtonAlign.RIGHT_VERTICAL else 0.25
	var btn_width := int(min_window_width * btn_ratio)
	for btn in instanced_buttons:
		btn.custom_minimum_size.x = btn_width
	# Connect the callbacks
	for cb:Dictionary in _callbacks:
		var ctrl:Control = get_control(cb["id"])
		if ctrl:
			if ctrl.has_signal(cb["signal"]):
				# bind(self) injects the MsgBox instance as the LAST argument
				ctrl.connect(cb["signal"], cb["cb"].bind(self))
			else:
				push_warning("MsgBox: Control '" + cb["id"] + "' has no signal '" + cb["signal"] + "'.")
		else:
			push_warning("MsgBox: Could not find control '" + cb["id"] + "' for callback.")
	# Show the window
	window.unresizable = true
	var target_min_size := _custom_min_size
	if target_min_size == Vector2i.ZERO:
		var viewport_size := tree.root.get_visible_rect().size
		# default max-value cap is 50% of the width of a 1080p screen
		var responsive_width := clampi(int(viewport_size.x * 0.3), 350, 960)
		target_min_size = Vector2i(responsive_width, 128)
	window.min_size = target_min_size
	window.popup_centered(target_min_size)
	await G.wait_for_window(window)
	dim_rect.visible = !G.is_editor_context
	target_min_size.y = int(margin.get_combined_minimum_size().y)
	window.popup_centered(target_min_size)
	_play_sound(window, _open_sound)
	_animate_window(dim_rect, 0.0, 0.4)
	await window.tree_exited
	return result_data


func _animate_window(color_rect:ColorRect, from_alpha:float, target_alpha:float) -> void:
	if G.is_editor_context:
		return
	color_rect.self_modulate.a = from_alpha
	var tw = color_rect.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(color_rect , "self_modulate:a", target_alpha, 0.4)


func _build_top_image(parent: Control) -> void:
	# Exit if no top image is defined
	if not _images.has(ImagePlacement.TOP):
		return
	# Attempt to load the texture
	var tex := load(_images[ImagePlacement.TOP]) as Texture2D
	if not tex:
		push_error("MsgBox: Could not load top image from '" + _images[ImagePlacement.TOP] + "'.")
		return
	# Create the texture rect with proportional horizontal expansion
	var tex_rect := TextureRect.new()
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.custom_minimum_size = tex.get_size()
	parent.add_child(tex_rect)


func _build_left_image(parent: Control) -> void:
	# Exit if no left image is defined
	if not _images.has(ImagePlacement.LEFT):
		return
	# Attempt to load the texture
	var tex := load(_images[ImagePlacement.LEFT]) as Texture2D
	if not tex:
		push_error("MsgBox: Could not load left image from '" + _images[ImagePlacement.LEFT] + "'.")
		return
	# Create the texture rect locked to its original size, aligned top-left
	var tex_rect := TextureRect.new()
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tex_rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(tex_rect)


func _build_content(parent: Control) -> void:
	# Create distinct paragraph containers
	var top_vbox := VBoxContainer.new()
	var mid_vbox := VBoxContainer.new()
	var bot_vbox := VBoxContainer.new()
	# Hide them initially to avoid empty spacing artifacts
	top_vbox.hide()
	mid_vbox.hide()
	bot_vbox.hide()
	# Add small 4px inner separation for lines within the same paragraph
	top_vbox.add_theme_constant_override("separation", 4)
	mid_vbox.add_theme_constant_override("separation", 4)
	bot_vbox.add_theme_constant_override("separation", 4)
	# Append paragraph blocks to the master parent
	parent.add_child(top_vbox)
	parent.add_child(mid_vbox)
	parent.add_child(bot_vbox)
	# Distribute the texts into their respective paragraph zones using CIRichTextLabel
	for txt_def in _texts:
		var lbl := CIRichTextLabel.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.fit_content = true
		lbl.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		# Check for control theme mapping, with a fallback for "Label" just in case
		if _control_themes.has("CIRichTextLabel"):
			lbl.theme_type_variation = _control_themes["CIRichTextLabel"]
		elif _control_themes.has("Label"):
			lbl.theme_type_variation = _control_themes["Label"]
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if txt_def["center"]:
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Wrap text in BBCode bold tags if requested
		var final_text: String = txt_def["text"]
		if txt_def["bold"]:
			final_text = "[b]" + final_text + "[/b]"
		lbl.raw_text = final_text
		# Add to the correct paragraph container and reveal it
		if txt_def["zone"] == "top":
			top_vbox.add_child(lbl)
			top_vbox.show()
		elif txt_def["zone"] == "mid":
			mid_vbox.add_child(lbl)
			mid_vbox.show()
		elif txt_def["zone"] == "bot":
			bot_vbox.add_child(lbl)
			bot_vbox.show()


func _build_inputs(parent:Control, dict_ref:Dictionary) -> void:
	var current_grid:GridContainer = null
	for inp:Dictionary in _inputs:
		if inp["type"] == "textbox":
			if current_grid == null:
				current_grid = GridContainer.new()
				current_grid.columns = 2
				current_grid.add_theme_constant_override("h_separation", 16)
				current_grid.add_theme_constant_override("v_separation", 8)
				current_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				current_grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN 
				parent.add_child(current_grid)
			var la := CIRichTextLabel.new()
			la.raw_text = inp["label"]
			la.autowrap_mode = TextServer.AUTOWRAP_OFF
			la.fit_content = true
			la.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			la.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			la.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var le := LineEdit.new()
			le.text = inp["default"]
			le.secret = inp["password_char"] != ""
			le.secret_character = inp["password_char"]
			le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			le.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			current_grid.add_child(la)
			current_grid.add_child(le)
			dict_ref[inp["id"]] = le
			_active_controls[inp["id"]] = le
		elif inp["type"] == "checkbox":
			current_grid = null
			var cb := CheckBox.new()
			cb.text = inp["text"]
			cb.button_pressed = inp["checked"]
			if _control_themes.has("CheckBox"):
				cb.theme_type_variation = _control_themes["CheckBox"]
			parent.add_child(cb)
			dict_ref[inp["id"]] = cb
			_active_controls[inp["id"]] = cb

func _build_details(parent: Control) -> void:
	# Skip if no details text is provided
	if _details == "":
		return
	# Construct the toggle button and the hidden text field
	var btn := Button.new()
	btn.text = "Details >>"
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if _control_themes.has("Button"):
		btn.theme_type_variation = _control_themes["Button"]
	var txt := TextEdit.new()
	txt.text = _details
	txt.editable = false
	# 180 is 1080/6 = 1/6 of a 1080p screen's height
	txt.custom_minimum_size = Vector2(0, 180)
	txt.hide()
	# Wire the toggle interaction
	btn.pressed.connect(func():
		txt.visible = !txt.visible
	)
	parent.add_child(btn)
	parent.add_child(txt)


func _play_sound(node_context: Node, stream: AudioStream) -> void:
	# Prevent null stream execution
	if stream == null:
		return
	# Spawn an independent audio player that frees itself
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	node_context.add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
