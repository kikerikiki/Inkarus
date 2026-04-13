## Controls lobby display.[br]
## This node renders a lobby view live in the editor 
## using the Transient UI Pattern.
@tool
@icon("res://addons/coldrock-api3/icons/sprApiLobbyNode.png")
class_name ApiLobbyNode
extends VBoxContainer

## Plugin internal static bridge
static var Api:Api3:
	get: return Api3.instance


#region signals
## Emitted when the user pressed the "Details" button in a lobby row.[br]
## The argument contains the entire data row from the Api (see Obsidian docs)[br]
## for the selected element.[br]
## It's up to you what you do with the data:[br]
## - present details in some side panel[br]
## - open a popup window (not recommended, that's 90's style)[br]
## - maybe even switch to a completely different scene showing tons of details,
## if you stored that many for each session.[br]
## [b]Remember:[/b] If you do not want any "Details" functionality for this lobby,
## you always have the option to set the "Details" column's visibility through the inspector
## and hide it entirely.
signal on_details_requested(lobby_row:Dictionary)
## Emitted [b]only[/b] when the "Join" button gets pressed and [member auto_join]
## is set to [code]false[/code].[br]
## [b]EventArgs contents:[/b][br]
## - [param session]: Contains the Api row of the game session the player wants to join.[br]
## - [param cancel]: Set to [code]true[/code] to cancel the join request.[br]
signal on_join_requested(e:EventArgs)
## Emitted when the "Join" button gets pressed and the game requires a password.[br]
## [b]EventArgs contents:[/b][br]
## - [param session]: Contains the Api row of the game session the player wants to join.[br]
## - [param cancel]: Set to [code]true[/code] to cancel the join request.[br]
## - [param password]: Set to the password to use to join the session.[br]
## [b][color=orange]NOTE:[/color] Here's your recipe for async operations in this signal receiver:[/b][br]
## If you need to open a Password Dialog or any other async operation, you should:[br]
## - 1) Set [code]e.cancel = true[/code] to tell the lobby to abort the immediate join.[br]
## - 2) Open your dialog and [code]await[/code] its end.[br]
## - 3) Set [code]e.password[/code] to the entered password from the player.[br]
## - 4) Call [code]e.join.call()[/code] which will continue the join process with the password.
signal on_join_password_required(e:EventArgs)
## Emitted when the join into a game session has completed.[br]
## (This is no guarantee that it was succesful! You must examine [code]success[/code]
## of the [EventArgs] to find out).[br]
## You should consume this signal and switch to the game view if the join was successful.[br]
## [b]EventArgs contents:[/b][br]
## - [param session]: Contains the Api row of the game session the player has joined.[br]
## - [param success]: Bool value telling you whether the join succeeded.
signal on_join_completed(e:EventArgs)
## Emitted for each child row when these conditions are met:[br]
## - The "result" column is visible[br]
## - The data row has content in the result (i.e. [code]not null[/code] and not [code]""[/code])[br]
## [b]EventArgs contents:[/b][br]
## - [param session]: Contains the Api row of the game session.[br]
## - [param result]: Set this to a [String] that shall be displayed in the column.[br]
## - [param color]: You may also specify an override [Color] for the text to allow a better visual UX.[br]
## [color=orange]NOTE:[/color] As this signal is emitted for all games in the lobby view,
## there is no way to provide detailled player results here as this would spam the Api server
## massively. That's what the [signal on_details_requested] is for. This signal shall
## only format the [i]session results[/i].
signal on_format_result(e:EventArgs)
#endregion

#region exports
## Header definition. Align and arrange the columns you want to see in the lobby.
@export  var header:LobbyHeader:
	set(v):
		if header and header.changed.is_connected(_on_header_changed):
			header.changed.disconnect(_on_header_changed)
		header = v
		if header:
			if not header.changed.is_connected(_on_header_changed):
				header.changed.connect(_on_header_changed)
			if is_node_ready():
				_rebuild_ui.call_deferred()
		update_configuration_warnings()

## Choose the time format to use.
@export_enum("24 hours", "am/pm") var time_format:int = 0:
	set(v): time_format = v; _rebuild_ui()

## Joining a running game is allowed?
@export var can_join_running:bool = false:
	set(v): can_join_running = v; _rebuild_ui.call_deferred()

## Set to [code]false[/code] to receive the [signal on_join_requested] signal
## before a player can join a game. This signal allows you to cancel the join.
@export var auto_join:bool = true
	
## You may set the path to any scene here that shall be opened, when the
## "Join" Button for a game is pressed.[br]
## [color=orange]NOTE:[/color] This only takes effect, when [member auto_join]
## is set to [code]true[/code]!
## The scene transition is only initiated after the Api call to join the session
## returned with a success state.[br]
## The [signal on_join_completed] is still emitted before the scene changes as well
## as the password workflow happens before the transition.[br][br]
@export_file("*.tscn") var join_game_scene:String = ""

@export_group("Api")
## Poll interval for the Api Lobby.[br]
## See [method ApiGameSession.lobby_poller_start].
@export_range(2.0,60.0,0.1) var poll_interval_secs:float = 5.0:
	set(v): poll_interval_secs = v; refresh_lobby()
## If set to [code]false[/code], the lobby will not refresh.[br]
## You need to invoke [method refresh_lobby] to get an update.
@export var auto_refresh:bool = true:
	set(v): auto_refresh = v; refresh_lobby()
## [code]True[/code] to find [i]also[/i] persistent games,
## [code]false[/code] to find non-persistent games only.[br]
## See [method ApiGameSession.lobby_poller_start].
@export var find_persistent:bool = true:
	set(v): find_persistent = v; refresh_lobby()
## Game states to find.[br]
## See [method ApiGameSession.lobby_poller_start].
@export_flags("Expired","Waiting","Running","Completed") var find_states = 6:
	set(v): find_states = v; refresh_lobby()
## Creator name wildcard to find.[br]
## See [method ApiGameSession.lobby_poller_start].
@export var find_creator:String = "":
	set(v): 
		find_creator = v; 
		if !G.is_editor_context && is_node_ready():
			Api.game_session._lobby_poller_args["creatorname"] = v
## Game name wildcard to find.[br]
## See [method ApiGameSession.lobby_poller_start].
@export var find_game_name:String = "":
	set(v): 
		find_game_name = v; 
		if !G.is_editor_context && is_node_ready():
			Api.game_session._lobby_poller_args["sessionname"] = v
## The page to fetch if you implemented paging logic in your game.[br]
## See [method ApiGameSession.lobby_poller_start].
@export var fetch_page:int = 1:
	set(v): 
		print("Lobby fetching page %d"%v)
		fetch_page = v; refresh_lobby()
## Number of items per page. Must be 50 or less.[br]
## [color=orange]NOTE:[/color] The database stored procedure behind the
## lobby query will hard-reset the page size if it is not between 1 and 50.
## See [method ApiGameSession.lobby_poller_start].
@export_range(1, 50, 1, "prefer_slider") var page_size:int = 25:
	set(v): page_size = v; refresh_lobby()

@export_group("Layout")
## Height of the header bar.
@export var header_height:int = 48:
	set(v): header_height = v; _rebuild_ui.call_deferred()
## Height of one single game item in the lobby view.[br]
## Set to zero (0) to make it auto-sizing based on the font size.
@export var item_height:int = 32:
	set(v): item_height = v; _rebuild_ui.call_deferred()
## Distance between list rows (vertical).
@export var item_separation:int = 2:
	set(v):
		item_separation = v
		if _list_container:
			_list_container.add_theme_constant_override("separation", item_separation)
## Left/Right margin (inset) of item rows to have a bit optical distance
## to the scrollbar.
@export var item_margin:int = 8:
	set(v): item_margin = v; _rebuild_ui.call_deferred()
## Distance between two columns of the list.
@export var column_separation:int = 8:
	set(v): column_separation = v; _rebuild_ui.call_deferred()

@export_group("Colors")
const DEFAULT_HEADER_BACKGROUND_COLOR := Color("20202080")
const DEFAULT_ITEM_BACKGROUND_COLOR   := Color("36363680")
const DEFAULT_ITEM_HOVER_COLOR        := Color("d6ad5c40")
## Foreground (text) color of the header items
@export var header_foreground:Color = Color.WHITE:
	set(v): header_foreground = v; _rebuild_ui()
## Background color of the header bar
@export var header_background:Color = DEFAULT_HEADER_BACKGROUND_COLOR:
	set(v): header_background = v; _rebuild_ui()
## Foreground (text) color of the list items
@export var item_foreground:Color = Color.WHITE:
	set(v): item_foreground = v; _rebuild_ui()
## Background color of the item row
@export var item_background:Color = DEFAULT_ITEM_BACKGROUND_COLOR:
	set(v): item_background = v; _rebuild_ui()
## Background color of the item row when mouse is over
@export var item_hover:Color = DEFAULT_ITEM_HOVER_COLOR:
	set(v): item_hover = v; _rebuild_ui()
## If true, rows will change background color on mouse over.[br]
## Requires the row panel to have a StyleBoxFlat.
@export var hover_animated:bool = true
@export_range(0.01, 0.5, 0.01,"prefer_slider") var enter_anim_time := 0.2
@export_range(0.01, 0.5, 0.01,"prefer_slider") var exit_anim_time := 0.2

@export_group("")
#endregion

var _header_panel:Container
var _header_container:HBoxContainer
var _scroll_view:ScrollContainer
var _list_container:VBoxContainer


func _init() -> void:
	# we expand by default!
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if header == null:
		header = LobbyHeader.new()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if header == null:
		header = LobbyHeader.new()
	header.resource_local_to_scene = true
	_setup_internal_containers()
	update_configuration_warnings()
	if G.is_editor_context:
		_rebuild_ui.call_deferred()
	else:
		await get_tree().process_frame
		if !is_inside_tree(): return
		_connect_api_lobby(true)
		_rebuild_ui()


func _exit_tree() -> void:
	Api.game_lobby.lobby_poller_stop(true)


func _on_header_changed() -> void:
	_rebuild_ui.call_deferred()


func _setup_internal_containers() -> void:
	G.clear_children(self)
	if has_warnings:
		Api.write_err("You have configuration warnings. Solve them first.")
		return
	_header_panel = header.header_panel.instantiate()
	_header_panel.name = "HeaderPanel"
	_header_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	add_child(_header_panel)
	_header_container = HBoxContainer.new()
	_header_container.name = "HeaderHBox"
	_header_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_header_panel.add_child(_header_container)
	# Scroll Container
	_scroll_view = ScrollContainer.new()
	_scroll_view.name = "SessionScrollArea"
	_scroll_view.size_flags_vertical = Control.SIZE_EXPAND_FILL 
	_scroll_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll_view)
	# List Content
	_list_container = VBoxContainer.new()
	_list_container.name = "SessionList"
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", item_separation)
	_scroll_view.add_child(_list_container)


# Retrieve a new, exclusive flatbox instance with every call
func _create_container_stylebox(row:Container) -> StyleBoxFlat:
	var box:StyleBoxFlat = null
	var is_new := false
	if row && row.has_theme_stylebox_override("panel"):
		box = row.get_theme_stylebox("panel") as StyleBoxFlat
		if box && !box.has_meta(ApiConst.API_META_LOBBY_CLONE_NAME):
			box = box.duplicate()
			is_new = true
	if not box: 
		box = StyleBoxFlat.new()
		is_new = true
	if is_new:
		if row:
			row.add_theme_stylebox_override("panel", box)
		box.set_meta(ApiConst.API_META_LOBBY_CLONE_NAME, true)
		box.draw_center = true
		box.content_margin_left = item_margin
		box.content_margin_top = 0
		box.content_margin_right = item_margin
		box.content_margin_bottom = 0
	return box

func _rebuild_ui() -> void:
	if !is_inside_tree() || get_tree() == null:
		return
	if !_header_container || !_list_container:
		return
	_rebuild_header()
	if G.is_editor_context:
		_rebuild_dummy_items()
		_set_ui_language()
		_align_column_widths.call_deferred()
	else:
		_rebuild_children(Api.game_lobby.current.lobby_records)
		_align_column_widths()


#region toolbar interaction
## Gets or sets the connected toolbar.[br]
## [color=orange]ATTENTION![/color]: This member is auto-assigned by a
## [ApiLobbyToolbarNode] when one gets connected in the scene.[br]
## You do not need to set this up manually.
var toolbar:ApiLobbyToolbarNode = null
var toolbar_page:int = 1
var toolbar_name_filter:String = ""
var toolbar_creator_filter:String = ""
#endregion

#region lobby live data
var _lobby_refresh_running := false
var _lobby_poll_buffered := false

## Update lobby data instantly.
func refresh_lobby() -> void:
	if G.is_editor_context:
		return
	if _lobby_refresh_running:
		_lobby_poll_buffered = true
		return
	_lobby_refresh_running = true
	Api.game_lobby.lobby_poller_stop()
	_connect_api_lobby()


func _connect_api_lobby(connect_event:bool = false) -> void:
	if connect_event:
		Api.game_lobby.on_lobby_changed.connect(_lobby_count_changed)
		Api.game_lobby.on_lobby_poll_completed.connect(_lobby_poll_completed)
	Api.game_lobby.lobby_poller_start(
		poll_interval_secs,
		find_persistent,
		_get_poller_state_array(),
		find_creator if find_creator != "" else null,
		find_game_name if find_game_name != "" else null,
		fetch_page,
		page_size
	)


func _lobby_poll_completed(_success:bool) -> void:
	_lobby_refresh_running = false
	if !auto_refresh:
		_lobby_poll_buffered = false
		Api.game_lobby.lobby_poller_stop()
		return
	if _lobby_poll_buffered:
		_lobby_poll_buffered = false
		refresh_lobby()


func _lobby_count_changed() -> void:
	var list := await Api.game_lobby.get_lobby(
		find_persistent,
		_get_poller_state_array(),
		find_creator if find_creator != "" else null,
		find_game_name if find_game_name != "" else null,
		fetch_page,
		page_size
	)
	if (list.success):
		_rebuild_children(Api.game_lobby.current.lobby_records)


func _rebuild_children(rows:Dictionary) -> void:
	# 1. get the current ids in an array to find rows to delete later on
	var to_delete:Array[int] = []
	for c in _list_container.get_children():
		var id = c.get_meta("game_sessionid", -1)
		if id > 0: to_delete.append(id)
	# 2. build the delta of new/updated rows
	var any_change:bool = false
	for key:String in rows.keys():
		var row:Dictionary = rows[key]
		var id = row.get("game_sessionid", -1)
		var c = _find_item_row(id)
		if c != null:
			to_delete.erase(id)
			for child in c.get_children():
				if child.has_method("update_data"):
					if child.update_data(row):
						any_change = true
				elif "text" in child:
					var val = row.get(child.get_meta(ApiConst.API_META_FIELD_NAME, key), "")
					if val is float: val = int(val)
					if child.text != str(val):
						child.text = str(val)
						any_change = true
			_color_item_row(c)
		else:
			_create_item_row(row)
			any_change = true
	# 3. anything left to delete?
	if !any_change: any_change = to_delete.size() > 0
	for i in to_delete:
		var c = _find_item_row(i, true)
		for sub in c.get_children():
			sub.set_meta(ApiConst.API_META_LOBBY_NAME, null)
		_list_container.remove_child(c)
		c.queue_free()
	if any_change:
		_align_column_widths()
		_recolor_item_list()
		if header.default_sort != ApiConst.NO_SORTING:
			_sort_by_column.call_deferred(_find_header_button(header.default_sort), false)

func _get_poller_state_array() -> Array[int]:
	var rv:Array[int] = []
	if find_states & 1: rv.append(-1)
	if find_states & 2: rv.append(0)
	if find_states & 4: rv.append(1)
	if find_states & 8: rv.append(2)
	return rv
#endregion

#region header rendering
var _header_stylebox:StyleBoxFlat = null

func _rebuild_header() -> void:
	if not _header_stylebox:
		_header_stylebox = _create_container_stylebox(null)
		_header_stylebox.content_margin_left  = item_margin
		# Initial guess, will be corrected in _align_column_widths immediately
		_header_stylebox.content_margin_right = item_margin 
		_header_panel.add_theme_stylebox_override("panel", _header_stylebox)
	_header_stylebox.bg_color = header_background
	G.clear_children(_header_container)
	if !header || !header.header_panel || !header.header_button: 
		update_configuration_warnings()
		return
	_header_container.custom_minimum_size.y = header_height
	_header_container.add_theme_constant_override("separation", column_separation)
	for col:LobbyHeaderColumn in header.columns:
		if !col.visible: 
			continue
		var btn := header.header_button.instantiate() as Button
		btn.alignment = col.alignment
		btn.add_theme_color_override("font_color", header_foreground)
		btn.add_theme_color_override("font_focus_color", header_foreground)
		btn.add_theme_color_override("font_pressed_color", header_foreground)
		btn.add_theme_color_override("font_hover_color", header_foreground)
		btn.add_theme_color_override("font_hover_pressed_color", header_foreground)
		btn.text = col.text
		btn.set_meta(TranslationManager.META_TRANS_KEY, col.text)
		btn.set_meta(ApiConst.API_META_COLUMN_NAME, col.name)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.x = col.min_width 
		btn.custom_minimum_size.y = header_height
		if col.sort_on_click:
			btn.pressed.connect(_sort_by_column.bind(btn))
		else:
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
			btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		_header_container.add_child(btn)
	update_configuration_warnings()


# scan the header and all item rows and align their width
# so it actually looks like a table
func _align_column_widths() -> void:
	if !is_inside_tree() || get_tree() == null:
		return
	if !(_header_container && _list_container && _scroll_view):
		return
	var rows_to_process:Array[HBoxContainer] = []
	rows_to_process.append(_header_container)
	for row_panel in _list_container.get_children():
		if row_panel.get_child_count() > 0:
			var hbox = row_panel.get_child(0) as HBoxContainer
			if hbox: rows_to_process.append(hbox)
	if rows_to_process.is_empty(): 
		return
	var v_scroll := _scroll_view.get_v_scroll_bar()
	var scroll_w := v_scroll.size.x if v_scroll.visible else 0.0
	# Safety buffer to prevent rounding jitters
	var safety_buffer := 4.0 
	if _header_stylebox:
		_header_stylebox.content_margin_right = item_margin + scroll_w + safety_buffer + v_scroll.size.x
	var available_w := _scroll_view.size.x - scroll_w - (item_margin * 2) - safety_buffer
	var visible_col_count := 0
	var total_weight := 0.0
	for col in header.columns:
		if col.visible:
			visible_col_count += 1
			total_weight += col.min_width
	if total_weight <= 0: return
	var total_gap_space = (visible_col_count - 1) * column_separation
	available_w -= total_gap_space
	var col_target_widths:Dictionary = {}
	var idx := 0
	for col in header.columns:
		if !col.visible: continue
		var weight_ratio := col.min_width / total_weight
		col_target_widths[idx] = floor(available_w * weight_ratio)
		idx += 1
	for hbox in rows_to_process:
		hbox.add_theme_constant_override("separation", column_separation)
		var child_idx := 0
		for cell in hbox.get_children():
			if !col_target_widths.has(child_idx): continue
			var target_w:float = col_target_widths[child_idx]
			cell.custom_minimum_size.x = target_w
			if cell is Label:
				_apply_label_clipping(cell)
			elif cell is Button:
				cell.clip_text = true 
				cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			elif cell.get_child_count() > 0:
				var child = cell.get_child(0)
				if child is Label: _apply_label_clipping(child)
			child_idx += 1


func _apply_label_clipping(lbl:Label) -> void:
	if lbl.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.clip_text = true


func _find_header_button(name:String) -> Button:
	for c in _header_container.get_children():
		var cname = c.get_meta(ApiConst.API_META_COLUMN_NAME, "")
		if cname == name:
			return c
	return null


func _find_header_button_index(button:Button) -> int:
	var i := 0
	for c in _header_container.get_children():
		var cname = c.get_meta(ApiConst.API_META_COLUMN_NAME, "")
		if c == button:
			return i
		i += 1
	return -1
#endregion

#region item rendering
func _rebuild_dummy_items() -> void:
	G.clear_children(_list_container)
	if !G.is_editor_context:
		return
	# we build 4 dummy items, one for each possible state
	var _dummy = {
		"game_sessionid": 1.0,
		"accountid": 1.0,
		"players": 1.0,
		"has_pwd": 0.0,
		"creator": "cool guy",
		"min_players": -1,
		"max_players": -1,
		"public": 1.0,
		"persistent": 0.0,
		"timeout_mins": 2880.0,
		"opens": "2026-01-31 14:30:00",
		"closes": "2026-01-31 15:30:00",
		"result": {},
		"last_activity": "2026-01-01 00:00:00",
		"created": "2026-01-01 00:00:00",
	}
	var rowdummy = _dummy.duplicate()
	rowdummy["name"] = "-expired-game-"
	rowdummy["state"] = -1
	_create_item_row(rowdummy)
	rowdummy = _dummy.duplicate()
	rowdummy["name"] = "-selected-game-"
	rowdummy["state"] = 0
	rowdummy["has_pwd"] = 1
	var container := _create_item_row(rowdummy) as Container
	var box = container.get_theme_stylebox("panel") as StyleBoxFlat
	box.bg_color = item_hover
	rowdummy = _dummy.duplicate()
	rowdummy["name"] = "-waiting-game-"
	rowdummy["state"] = 0
	rowdummy["has_pwd"] = 1
	_create_item_row(rowdummy)
	rowdummy = _dummy.duplicate()
	rowdummy["name"] = "-running-game-"
	rowdummy["state"] = 1
	_create_item_row(rowdummy)
	rowdummy = _dummy.duplicate()
	rowdummy["name"] = "-completed-game-"
	rowdummy["state"] = 2
	_create_item_row(rowdummy)


# Factory method to create a single styled cell control.
func _create_item_control(lobby_row:Dictionary, key:String) -> Control:
	var scn:PackedScene = null
	var col:LobbyHeaderColumn = null
	for item in header.columns:
		if item.name == key:
			col = item
			scn = item.item_control
			break
	if scn == null || col == null:
		return null
	var ctl := scn.instantiate()
	ctl.set_meta(ApiConst.API_META_LOBBY_NAME, self)
	ctl.set_meta(ApiConst.API_META_FIELD_NAME, key)
	# --- Data Setup ---
	if ctl is Button:
		ctl.set_meta(TranslationManager.META_TRANS_KEY, col.text)
	if ctl.has_method("set_data"):
		ctl.set_data(lobby_row, key, col)
	elif ctl.has_meta(TranslationManager.META_TRANS_KEY):
		ctl.text = tr(ctl.get_meta(TranslationManager.META_TRANS_KEY))
	elif "text" in ctl:
		var val = lobby_row.get(key, key if ctl is Button else "")
		if val is float: val = int(val)
		ctl.text = str(val)
	ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ctl is Label:
		ctl.horizontal_alignment = col.alignment
		ctl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if ctl is Button:
		ctl.mouse_filter = Control.MOUSE_FILTER_PASS
		ctl.pressed.connect(_item_button_clicked.bind(ctl))
	ctl.custom_minimum_size.x = col.min_width
	# VISUAL TRICK: Item Height - 4px (2px top, 2px bottom)
	# Since flags are set to SHRINK_CENTER, this creates the gap.
	ctl.custom_minimum_size.y = item_height - 4
	return ctl


func _recolor_item_list() -> void:
	if G.is_editor_context:
		return
	for c in _list_container.get_children():
		_color_item_row(c)


func _color_item_row(row:Container) -> void:
	_create_container_stylebox(row)
	var stylebox := row.get_theme_stylebox("panel") as StyleBoxFlat
	if stylebox:
		
		stylebox.bg_color = item_background
		var hbox = row.get_child(0) as HBoxContainer
		if hbox:
			for c:Control in hbox.get_children():
				if "ignore_parent_coloring" in c and c.ignore_parent_coloring:
					continue
				if c is Label or c is RichTextLabel:
					c.add_theme_color_override("font_color", item_foreground)
	else:
		if hover_animated:
			push_warning("Your custom Lobby ListItem container does not have a StyleBoxFlat attached, so no animation colors can be drawn!")

# Factory method to create a full row based on a list of string values.
# The order of values must match the header columns.
func _create_item_row(lobby_row:Dictionary) -> PanelContainer:
	var row := header.item_panel.instantiate() as Container
	row.set_meta("game_sessionid", lobby_row.get("game_sessionid", -1))
	row.custom_minimum_size.y = item_height
	if hover_animated:
		row.mouse_entered.connect(_on_mouse_entered.bind(row))
		row.mouse_exited.connect(_on_mouse_exited.bind(row))
	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", column_separation) # Sync with header
	row.mouse_filter = Control.MOUSE_FILTER_PASS 
	row.add_child(hbox)
	for key in header.columns:
		if !key.visible:
			continue
		var ctl := _create_item_control(lobby_row, key.name)
		if ctl != null:
			hbox.add_child(ctl)
	_list_container.add_child(row)
	_color_item_row(row)
	return row as PanelContainer


func _find_item_row(game_sessionid:int, receive_parent:bool = false) -> HBoxContainer:
	for c in _list_container.get_children():
		if c.get_meta("game_sessionid", -1) == game_sessionid:
			return c if receive_parent else c.get_child(0)
	return null


func _item_button_clicked(button:Button) -> void:
	match button.get_meta(TranslationManager.META_TRANS_KEY):
		"API_SESSION_FIELD_JOIN": _process_join_button(button)
		"API_SESSION_FIELD_INFO": _process_info_button(button)
		_: push_error("Unknown button click received: ", button)

func _process_join_button(button:Button) -> void:
	if !button.has_method("get_data"):
		push_error("Invalid button assignment for 'Join'. No 'get_data' method found.")
		return
	var row := button.get_data() as Dictionary
	var e := EventArgs.new()
	e.session = row
	e.cancel = false
	if !auto_join:
		on_join_requested.emit(e)
	if !e.get_value("cancel", false):
		if row:
			var ep := EventArgs.new()
			ep.session = row
			ep.cancel = false
			var wait_for_pw := false
			if row.get("has_pwd", false):
				wait_for_pw = true
				ep.password = ""
				ep.lobby_node = self
				ep.join = (func(e:EventArgs): _join_game(e)).bind(ep)
				on_join_password_required.emit(ep)
			if !ep.get_value("cancel", false):
				var success := await _join_game(e)
				if success && !wait_for_pw:
					_start_auto_join_scene()
					return
	Api.write_log("Join aborted.")


func _join_game(e:EventArgs) -> bool:
	var row = e.get_value("session")
	Api.write_log("Joining game %d...", row.game_sessionid)
	var res := await Api.game_session.join(row.game_sessionid, e.get_value("password", ""))
	var je := EventArgs.new()
	je.session = row
	je.success = res
	on_join_completed.emit(je)
	return res

func _start_auto_join_scene() -> void:
	if join_game_scene.is_empty() || !auto_join:
		return
	get_tree().change_scene_to_file.call_deferred(join_game_scene)

func _process_info_button(button:Button) -> void:
	if !button.has_method("get_data"):
		push_error("Invalid button assignment for 'Details'. No 'get_data' method found.")
		return
	on_details_requested.emit(button.get_data())
#endregion

#region mouse animation
var _is_hovered:bool = false

func _on_mouse_entered(row:Container) -> void:
	_is_hovered = true
	_animate_item_to(row, item_hover, enter_anim_time)
	queue_redraw()

func _on_mouse_exited(row:Container) -> void:
	_is_hovered = false
	_animate_item_to(row, item_background, exit_anim_time)
	queue_redraw()

func _animate_item_to(row:Container, target_color:Color, time:float) -> void:
	var _tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(row.get_theme_stylebox("panel"), "bg_color", target_color, time)

#endregion

#region sorting
var _current_sort_column    := -1
var _current_sort_ascending := true

func _sort_by_column(button:Button, from_click:bool = true) -> void:
	if not button:
		return
	var column_index := _find_header_button_index(button)
	var ascending := _current_sort_ascending
	if from_click || _current_sort_column == -1:
		ascending = (
			!_current_sort_ascending if column_index == _current_sort_column 
			else header.columns[column_index].ascending)
	_current_sort_column = column_index
	_current_sort_ascending = ascending
	var rows = _list_container.get_children()
	rows.sort_custom(func(a, b):
		var val_a = _get_sort_value(a, column_index)
		var val_b = _get_sort_value(b, column_index)
		if ((val_a is String and !(val_b is String)) ||
			(val_b is String and !(val_a is String))):
			val_a = str(val_a)
			val_b = str(val_b)
		if val_a == val_b:
			return false 
		if ascending:
			return val_a < val_b
		else:
			return val_a > val_b
	)
	for i in rows.size():
		_list_container.move_child(rows[i], i)

func _get_sort_value(row:Node, col_idx:int):
	var control = row.get_child(0).get_child(col_idx)
	if control is Button:
		return 0 if control.disabled else 1
	elif control is Label:
		var text = control.get("sort_value")
		if not text: text = control.text
		if text is String:
			if text.is_valid_float():
				return text.to_float()
			return text.to_lower()
		else:
			return text
	return 0
#endregion

#region configuration warnings
## [code]True[/code] if there are currently any configuration warnings shown.
var has_warnings:bool: 
	get: return _get_configuration_warnings().size() > 0


func _get_configuration_warnings() -> PackedStringArray:
	var rv = []
	if header == null:
		rv.append("No header set. Check the Inspector.")
	if header.header_button == null:
		rv.append("No header_button set in header. Check the Inspector.")
	if header.header_panel == null:
		rv.append("No header_panel set in header. Check the Inspector.")
	if header.item_panel == null:
		rv.append("No item_panel set in header. Check the Inspector.")
	return rv
#endregion

#region live ui translation
func preview_translation(locale:String) -> void:
	preview_locale = locale
	await get_tree().process_frame

var preview_locale:String = "en" : set = _set_ui_language

# only runs in the editor as preview
func _set_ui_language(value:String = ""):
	if !G.is_editor_context || !is_node_ready():
		return
	var locale_before := preview_locale
	preview_locale = value if value != "" else preview_locale
	if preview_locale and preview_locale != "":
		Api.write_log("Preview locale changed to %s (%s)"%[preview_locale,value])
		_rescan_editor_ui(self)


func _rescan_editor_ui(node:Node):
	if !G.is_editor_context || !is_node_ready():
		return
	_apply_translation_to_node(node)
	for child in node.get_children():
		_rescan_editor_ui(child)


func _apply_translation_to_node(node:Node):
	if !G.is_editor_context || !is_node_ready():
		return
	if node.has_method("update_data"):
		node.update_data()
	if "text" in node:
		if node.has_meta(TranslationManager.META_TRANS_KEY):
			var key = node.get_meta(TranslationManager.META_TRANS_KEY)
			node.text = TranslationManager.translate(key, preview_locale)
		else:
			node.text = TranslationManager.translate(node.text, preview_locale)

#endregion
