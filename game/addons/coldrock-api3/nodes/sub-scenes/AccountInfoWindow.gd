## Information window to be displayed to the user when a new account has
## been created in the backend.
## Accounts are considered temporary as long as the "minplaytime" hasn't been
## reached and will be deleted after 30 days.
class_name AccountInfoWindow
extends CanvasLayer

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance

## Emitted when the close button has been pressed.
signal closed

@onready var close_warning: CIRichTextLabel = %CloseWarning
@onready var popup_frame: PanelContainer = %PopupFrame
@onready var color_rect: ColorRect = $Control/ColorRect


var _close_clicks           := 0
var _important_action_taken := false:
	set(v):
		if v:
			close_warning.modulate.a = 0
		_important_action_taken = v


func _ready() -> void:
	CI.register_scene_colors("AccountInfoPopup", "accinfo", self)
	close_warning.modulate.a = 0
	color_rect.color = CI.get_color("accinfodarken")
	color_rect.self_modulate.a = 0.0 
	popup_frame.modulate.a = 0.0       
	popup_frame.scale = Vector2(0.8, 0.8) 
	%AccountToken.raw_text = "[color=accinfoaccent]%s[/color]"%Api.account.client_token
	%AccountGuid.raw_text  = "[color=accinfoaccent]%s[/color]"%Api.account.guid
	%AccountPin.raw_text   = "[color=accinfoaccent]%s[/color]"%Api.account.pin
	%CloseButton.disabled = !%chkAccepted.button_pressed
	%CloseButton.tooltip_text = "ACCOUNT_INFO_TOS_TOOLTIP"
	%ToSHBox.visible = Api.account.tos_required
	%chkAccepted.button_pressed = !Api.account.tos_required
	popup_frame.resized.connect(func(): popup_frame.pivot_offset = popup_frame.size / 2)
	await get_tree().process_frame # wait one frame to let ui calculate end-size for fade-in
	account_pin.custom_minimum_size.y = account_pin_editor.size.y
	popup_frame.pivot_offset = popup_frame.size / 2
	edit_pin_h_box.custom_minimum_size.y = edit_pin_button.size.y
	_animate_window()
	await Api.save_account_text_file()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _pin_edit_active:
			_on_edit_pin_cancel_button_pressed()
		elif !%CloseButton.disabled:
			_on_close_button_pressed()
		get_viewport().set_input_as_handled()


func _animate_window() -> void:
	popup_frame.scale = Vector2(0.8, 0.8)
	popup_frame.modulate.a = 0.0
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(color_rect , "self_modulate:a", 1.0, 0.4)
	tw.tween_property(popup_frame, "scale", Vector2.ONE, 0.3).set_delay(0.1).set_trans(Tween.TRANS_BACK)
	tw.tween_property(popup_frame, "modulate:a", 1.0, 0.3).set_delay(0.1).set_trans(Tween.TRANS_BACK)


func _on_tos_meta_clicked(meta: Variant) -> void:
	var url := str(meta)
	if url.begins_with("http"):
		OS.shell_open(url)


func _get_screenshot_save_path(filename:String) -> String:
	var rv := ""
	match OS.get_name():
		"Android", "iOS":
			rv = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/" + filename
		"Web", "Windows", "macOS", "Linux":
			rv = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS) + "/" + filename
		_:
			rv = "user://" + filename
	return rv


func _on_screenshot_button_pressed() -> void:
	var image := get_viewport().get_texture().get_image()
	var filename := "%s_account.png"%Api.account.gamename
	var path := _get_screenshot_save_path(filename)
	_important_action_taken = true
	image.save_png(path)


func _on_clipboard_button_pressed() -> void:
	_important_action_taken = true
	DisplayServer.clipboard_set(Api.account_info_text)


func _on_close_button_pressed() -> void:
	if !_important_action_taken:
		close_warning.modulate.a = 1
		_close_clicks += 1
	if _close_clicks > 1 || _important_action_taken:
		closed.emit()
		queue_free()


func _on_chk_accepted_toggled(toggled_on: bool) -> void:
	%CloseButton.disabled = !toggled_on
	%CloseButton.tooltip_text = "" if toggled_on else "ACCOUNT_INFO_TOS_TOOLTIP"


#region pin edit
const COLOR_PIN_INVALID = Color(1.0, 0.4, 0.4)
const COLOR_PIN_VALID   = Color.WHITE

@onready var account_pin: CIRichTextLabel   = %AccountPin
@onready var account_pin_editor: LineEdit   = %AccountPinEditor
@onready var edit_pin_button: Button        = %EditPinButton
@onready var edit_pin_ok_button: Button     = %EditPinOkButton
@onready var edit_pin_cancel_button: Button = %EditPinCancelButton
@onready var loading_spinner: TextureRect   = %LoadingSpinner
@onready var edit_pin_h_box: HBoxContainer  = %EditPinHBox
@onready var screenshot_button: Button = %ScreenshotButton
@onready var clipboard_button: Button = %ClipboardButton

var _pin_edit_active := false


func _is_valid_pin(pin: String) -> bool:
	var p := pin.strip_edges()
	if p.length() != 4:
		return false
	for i in range(4):
		if p[i] < "0" or p[i] > "9":
			return false
	return true


func _set_pin_editor_buttons(_editing:bool, _spinner:bool = false) -> void:
	_pin_edit_active               = _editing # For ESC key
	account_pin.visible            = !_editing
	account_pin_editor.visible     = _editing
	edit_pin_button.visible        = (!_editing && !_spinner)
	edit_pin_ok_button.visible     = (_editing  && !_spinner)
	edit_pin_cancel_button.visible = (_editing  && !_spinner)
	if _editing:
		account_pin_editor.text = account_pin.get_parsed_text()
		account_pin_editor.grab_focus()
		_update_pin_editor_color(account_pin_editor.text)
	screenshot_button.disabled = _spinner
	clipboard_button.disabled  = _spinner
	loading_spinner.visible    = _spinner


func _update_pin_editor_color(input: String) -> void:
	if _is_valid_pin(input):
		account_pin_editor.self_modulate = COLOR_PIN_VALID
	else:
		account_pin_editor.self_modulate = COLOR_PIN_INVALID
	edit_pin_ok_button.disabled = !_is_valid_pin(input)


func _show_status_message(message: String, is_success:bool):
	loading_spinner.visible = false
	var label = Label.new()
	label.text = tr(message)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.LIME_GREEN if is_success else Color.FIREBRICK)
	label.add_theme_font_size_override("font_size", 16)
	label.custom_minimum_size.y = edit_pin_button.size.y
	edit_pin_h_box.add_child(label)
	var tween = create_tween()
	#tween.tween_property(label, "position:y", label.position.y - 24, 0.8).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 1.0, 0.3).set_delay(0)
	tween.tween_property(label, "modulate:a", 0.0, 0.15).set_delay(0.85)
	tween.chain().tween_callback(func():
		edit_pin_h_box.remove_child(label)
		label.queue_free
		_set_pin_editor_buttons(false, false)
	)


func _shake_pin():
	var tween = create_tween()
	var original_pos = account_pin.position
	var shake_dist = 10
	for i in range(4):
		tween.tween_property(account_pin, "position:x", original_pos.x + shake_dist, 0.05)
		tween.tween_property(account_pin, "position:x", original_pos.x - shake_dist, 0.05)
		shake_dist *= 0.7 # Wird jedes Mal schwächer
	tween.tween_property(account_pin, "position:x", original_pos.x, 0.05)


func _on_edit_pin_button_pressed() -> void:
	_set_pin_editor_buttons(true)


func _on_edit_pin_ok_button_pressed() -> void:
	_set_pin_editor_buttons(false, true)
	var res := await Api.account.set_pin(account_pin_editor.text)
	await G.delay(0.5)
	if res.success:
		Api.account.pin = account_pin_editor.text
		account_pin.raw_text = "[color=accinfoaccent]%s[/color]"%Api.account.pin
		_show_status_message("ACCOUNT_INFO_PIN_SAVE_OK", true)
		await Api.save_account_text_file()
		await Api._save_api_config_file()
	else:
		_show_status_message("ACCOUNT_INFO_PIN_SAVE_FAIL", false)
		_shake_pin()


func _on_account_pin_editor_text_changed(new_text: String) -> void:
	_update_pin_editor_color(new_text)


func _on_edit_pin_cancel_button_pressed() -> void:
	_set_pin_editor_buttons(false)


func _on_account_pin_editor_text_submitted(new_text: String) -> void:
	_on_edit_pin_ok_button_pressed()

#endregion
