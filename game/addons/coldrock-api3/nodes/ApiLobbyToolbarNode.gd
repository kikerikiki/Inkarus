## Provides a configurable toolbar for a lobby view,
## allowing to create games, apply filters and paging and manual refresh.
@tool
@icon("res://addons/coldrock-api3/icons/sprApiLobbyToolbarNode.png")
class_name ApiLobbyToolbarNode
extends PanelContainer

## Emitted when the "Create Game" button has been clicked in the toolbar.[br]
## [color=orange]NOTE:[/color] If you set a [member LobbyToolbar.new_game_scene]
## scene, this signal is pure informational. You do not need to react as the
## button will launch the set scene right after this signal.
signal on_new_game_pressed
## Emitted when the "Refresh" button has been clicked in the toolbar.[br]
## [b][color=orange]NOTE:[/color] You do NOT have to refresh the lobby through code![/b][br]
## The refresh button causes the refresh on its own. This signal is pure informational
## in case you want to react to a refresh (like disabling some other parts of
## the ui when it gets clicked).
signal on_refresh_pressed
## Emitted when a new page has been selected in the toolbar.
signal on_page_changed(newpage:int)
## Emitted when the toolbar has been disabled.[br]
## This happens for instance, when the "Refresh" button gets clicked. This
## will lock the toolbar for [member ApiLobbyNode.poll_interval_secs] seconds.
signal on_toolbar_disabled
## Emitted when the toolbar has been enabled again.
signal on_toolbar_enabled

## Holds a value wether this toolbar is currently disabled.
var disabled:bool = false

## Connect the toolbar to a lobby view so it can control the lobby.
@export var lobby_view:ApiLobbyNode = null:
	set(v): 
		if lobby_view != null:
			lobby_view.toolbar = null
		lobby_view = v; 
		if is_node_ready():
			_rebuild_ui.call_deferred()
		if lobby_view != null:
			lobby_view.toolbar = self
		update_configuration_warnings()
		

## Header definition. Align and arrange the columns you want to see in the lobby.
@export  var toolbar:LobbyToolbar:
	set(v):
		if toolbar and toolbar.changed.is_connected(_on_items_changed):
			toolbar.changed.disconnect(_on_items_changed)
		toolbar = v
		if toolbar:
			if not toolbar.changed.is_connected(_on_items_changed):
				toolbar.changed.connect(_on_items_changed)
			if is_node_ready():
				_rebuild_ui.call_deferred()
		update_configuration_warnings()

## Height of the toolbar.
@export var toolbar_height:int = 48:
	set(v): toolbar_height = v; _rebuild_ui()
## Left/Right margin (inset) of toolbar items to have a bit optical distance
## to the edges.
@export var margin:int = 12:
	set(v): margin = v; _rebuild_ui()
## Distance between two items of the toolbar.
@export var item_separation:int = 32:
	set(v): item_separation = v; _rebuild_ui()
## Corner radius of the toolbar
@export var corner_radius:int = 4:
	set(v): corner_radius = v; _rebuild_ui()
## Background color of the toolbar
@export var background_color:Color = ApiLobbyNode.DEFAULT_HEADER_BACKGROUND_COLOR:
	set(v): background_color = v; _rebuild_ui()

var filter_criteria:Dictionary = {
	"creatorname": "",
	"sessionname": "",
	"page": 1,
	"pagesize": 25,
}

var _hbox:HBoxContainer
var _toolbar_stylebox:StyleBoxFlat = null

#region configuration warnings
## [code]True[/code] if there are currently any configuration warnings shown.
var has_warnings:bool: 
	get: return _get_configuration_warnings().size() > 0


func _get_configuration_warnings() -> PackedStringArray:
	var rv = []
	if lobby_view == null:
		rv.append("The 'lobby_view' setting must be connected to an ApiLobbyNode.")
	return rv
#endregion


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if toolbar == null:
		toolbar = LobbyToolbar.new()


func _ready() -> void:
	if get_tree() == null || !is_inside_tree():
		return
	await get_tree().process_frame
	if lobby_view == null:
		var lobby_nodes = get_tree().root.find_children("", "ApiLobbyNode", true, false)
		if lobby_nodes.size() > 0:
			lobby_view = lobby_nodes[0] as ApiLobbyNode
	update_configuration_warnings()
	_setup_internal_containers()
	_rebuild_ui()


func _on_items_changed() -> void:
	_rebuild_ui.call_deferred()


func _setup_internal_containers() -> void:
	G.clear_children(self)
	if has_warnings:
		push_error("You have configuration warnings. Solve them first.")
		return
	_update_stylebox()
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_hbox = HBoxContainer.new()
	_hbox.name = "HeaderHBox"
	_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hbox)


func _update_stylebox() -> void:
	if not _toolbar_stylebox:
		_toolbar_stylebox = StyleBoxFlat.new()
		add_theme_stylebox_override("panel", _toolbar_stylebox)
	_toolbar_stylebox.corner_radius_top_left     = corner_radius
	_toolbar_stylebox.corner_radius_top_right    = corner_radius
	_toolbar_stylebox.corner_radius_bottom_left  = corner_radius
	_toolbar_stylebox.corner_radius_bottom_right = corner_radius
	_toolbar_stylebox.content_margin_left  = margin 
	_toolbar_stylebox.content_margin_right = margin 
	_toolbar_stylebox.bg_color = background_color


func _rebuild_ui(locale:String = "") -> void:
	if !is_node_ready() || !is_inside_tree() || lobby_view == null: 
		return
	if G.is_editor_context:
		await get_tree().process_frame
	_rebuild_toolbar()
	if G.is_editor_context:
		lobby_view.preview_translation(locale)
		lobby_view._rescan_editor_ui(self)


func _rebuild_toolbar() -> void:
	if toolbar == null || _hbox == null:
		return
	for child in _hbox.get_children():
		child.set_meta(ApiConst.API_META_TOOLBAR_NAME, null)
		_hbox.remove_child(child)
		child.queue_free()
	_update_stylebox()
	_hbox.custom_minimum_size.y = toolbar_height
	_hbox.add_theme_constant_override("separation", item_separation)
	for item in toolbar.items:
		if !item.visible:
			continue
		var c := item.item_control.instantiate() as Control
		var mode = item.stretch_mode if "stretch_mode" in item else LobbyToolbarItem.StretchMode.FIXED
		c.custom_minimum_size = Vector2.ZERO
		c.set_meta(ApiConst.API_META_TOOLBAR_NAME, self)
		if c is HBoxContainer:
			for subc in c.get_children():
				if subc is Label || (subc is Button && subc.text != ""):
					subc.set_meta(TranslationManager.META_TRANS_KEY, item.text)
					subc.text = item.text
		elif c is Label || (c is Button && c.text != ""):
			c.set_meta(TranslationManager.META_TRANS_KEY, item.text)
			c.text = item.text
		_apply_size_mode(mode, c, item.min_width)
		_hbox.add_child(c)


func _apply_size_mode(
	mode:LobbyToolbarItem.StretchMode, 
	n:Node, 
	min_width:int
) -> void:
	if "text" in n && !(n is LineEdit) && !(n is Button):
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.clip_contents = true
	if mode == LobbyToolbarItem.StretchMode.FIXED:
		n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		n.size_flags_stretch_ratio = 0.0 # No share of the pie
		n.custom_minimum_size.x = min_width # Hard pixel width
	else: # StretchMode.FLEXIBLE
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_stretch_ratio = float(min_width) 
		n.custom_minimum_size.x = 0 


## Set the [param disabled] state recursively on all interactive elements
## of the toolbar (i.e. [Button] and [LineEdit] controls).
func set_disabled(disable:bool) -> void:
	disabled = disable
	for c in _hbox.get_children():
		if c is Container:
			for subc in c.get_children():
				if subc is Button:
					subc.disabled = disabled
				elif  subc is LineEdit:
					subc.editable = !disabled
					subc.focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
		if c is Button:
			c.disabled = disabled
		elif  c is LineEdit:
			c.editable = !disabled
			c.focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	if disabled:
		on_toolbar_disabled.emit()
	else:
		on_toolbar_enabled.emit()


func preview_translation(locale:String) -> void:
	await _rebuild_ui(locale)
	await get_tree().process_frame
