@tool
@icon("res://addons/coldrock-toolbox/icons/sprFPSLabel.png")
class_name FPSLabel
extends RichTextLabel

## Choose a corner or side to display the FPS.
@export_enum(
	"Top Left", 
	"Top Center", 
	"Top Right", 
	"Left Center", 
	"Right Center", 
	"Bottom Left", 
	"Bottom Center", 
	"Bottom Right") var hud_position:int = 0:
	set(v): hud_position = v; _apply_layout_preset.call_deferred()
## Distance from border in pixels.
@export var margin:Vector2i = Vector2i(16,16):
	set(v): margin = v; _apply_layout_preset.call_deferred()
## Update frequency in seconds.[br]
## [color=orange]NOTE:[/color] While running here in the editor, the frequency
## is capped at minimum of [code]1.0[/code] seconds to show a little love to editor's resources ;-)
@export_range(0.1, 2.0, 0.1, "or_greater") var update_freq:float = 0.5:
	set(v):
		update_freq = v
		# Force minimum of 1 sec update in the editor
		if G.is_editor_context:
			_current_limit = max(1.0, v)
		else:
			_current_limit = v

@export_group("Display Flags")
## Display the capped FPS. The maximum shown value is the monitor refresh rate
## if [code]vsync[/code] is [code]enabled[/code] in the project settings.[br]
## To see the theoretical maximum FPS the computer is capable to render,
## turn off vsync in the project settings.[br]
## [color=orange]WARNING:[/color] This will cause maximum load on your CPU+GPU!
@export var show_fps:bool = true:
	set(v): show_fps = v; _update_hud_editor_fake()
## Display the ms needed to perform all [code]process[/code] events in code (per frame).[br]
## [color=orange]NOTE:[/color] If [code]vsync[/code] is enabled (what it is by default),
## this value will always show[br][code]1000/screen_fps[/code] +/- a little OS-jitter as Godot caps the
## number of calculations to a maximum of the monitor's refresh rate.[br]
## On a 60Hz monitor, this will show roughly 16.67ms.[br]
## On a 120Hz monitor, about 8.33ms.[br]
## On a 144Hz monitor, about 6.97ms.[br]
## On a 200Hz monitor, about 5.0ms[br]
## (as long as your computer is even capable to render that many frames).
@export var show_process_ms:bool = false:
	set(v): show_process_ms = v; _update_hud_editor_fake()
## Display the ms needed to perform all [code]physics_process[/code] events in code (per frame).
@export var show_physics_ms:bool = false:
	set(v): show_physics_ms = v; _update_hud_editor_fake()
## Display the number of draw batches sent to the GPU per frame.
@export var show_draw_calls:bool = false:
	set(v): show_draw_calls = v; _update_hud_editor_fake()
## Display the current vram usage.
@export var show_vram:bool = false:
	set(v): show_vram = v; _update_hud_editor_fake()
## Display the number calculated vertices in the scene per frame.
@export var show_vertices:bool = false:
	set(v): show_vertices = v; _update_hud_editor_fake()
## Display the number of drawn/calculated objects in the scene.
@export var show_objects:bool = false:
	set(v): show_objects = v; _update_hud_editor_fake()

@export_group("Visuals")
## Color to use for "normal range" values.
@export var color_good: Color = Color.WHITE_SMOKE:
	set(v): color_good = v; _set_visuals()
## Color to use for "warning range" values.
@export var color_warn: Color = Color.GOLD:
	set(v): color_warn = v; _set_visuals()
## Color to use for "critical range" values.
@export var color_crit: Color = Color.FIREBRICK:
	set(v): color_crit = v; _set_visuals()
## Draw a semi-transparent darkened background.
@export var draw_background: bool = true:
	set(v): draw_background = v; _set_visuals()

@export_group("Desktop Thresholds")
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var pc_draw_calls:Vector2i = Vector2i(2000, 5000)
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var pc_vram_mb:Vector2i = Vector2i(2000, 4000)

@export_group("Mobile Thresholds")
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var mobile_draw_calls:Vector2i = Vector2i(500, 1000)
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var mobile_vram_mb:Vector2i = Vector2i(800, 1500)

@export_group("Web Thresholds")
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var web_draw_calls:Vector2i = Vector2i(300, 600)
## Numbers for the [color=gold]warning[/color] and [color=firebrick]critical[/color] thresholds.
@export var web_vram_mb:Vector2i = Vector2i(500, 1000)

var _current_limit:float    = 0.5
var _timer:float            = 0.0
var _target_fps:float       = 60.0
var _acc_delta:float        = 0.0
var _frame_counter:int      = 0
var _align_tag_open:String  = ""
var _align_tag_close:String = ""
var _hex_good: String
var _hex_warn: String
var _hex_crit: String
var _active_dc:Vector2i
var _active_vram:Vector2i
var _hud_func:Callable

func _ready() -> void:
	if G.is_editor_context:
		set_process(false)
		_update_hud_editor_fake.call_deferred()
	else:
		set_process(true)
	bbcode_enabled = true
	fit_content    = true
	scroll_active  = false
	autowrap_mode  = TextServer.AUTOWRAP_OFF
	text           = "FPS" # force any content for first layout calc
	_set_platform_thresholds()
	_set_visuals()
	_apply_layout_preset()
	_target_fps = DisplayServer.screen_get_refresh_rate()
	if _target_fps <= 0: _target_fps = 60.0
	self.update_freq = update_freq
	_apply_layout_preset.call_deferred()


func _process(delta:float) -> void:
	_timer += delta
	_acc_delta += delta
	_frame_counter += 1
	if _timer >= _current_limit:
		_timer -= _current_limit
		_update_hud()
		_acc_delta = 0.0
		_frame_counter = 0

#region update_hud
func _update_hud() -> void:
	var lines:PackedStringArray = []
	var avg_delta:float = _acc_delta / float(_frame_counter) if _frame_counter > 0 else 0.0
	var avg_ms:float = avg_delta * 1000.0
	var real_fps:int = int(1.0 / avg_delta) if avg_delta > 0 else 0
	var engine_fps:int = int(Performance.get_monitor(Performance.TIME_FPS))
	if show_fps:
		var fps_text:String = ""
		fps_text = "FPS: %d"%engine_fps
		lines.append(_colorize(fps_text, float(engine_fps), _target_fps * 0.8, _target_fps * 0.5))
	if show_process_ms:
		var budget = 1000.0 / _target_fps
		lines.append(_colorize("Process: %.2f ms"%avg_ms, avg_ms, budget * 1.1, budget * 1.5, true))
	if show_physics_ms:
		var ph_ms:float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		lines.append(_colorize("Physics: %.2f ms"%ph_ms, ph_ms, 10.0, 14.5, true))
	if show_draw_calls:
		var dc:int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		lines.append(_colorize("Draw Calls: %d"%dc, dc, _active_dc.x, _active_dc.y, true))
	if show_vram:
		var vram:float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1024.0 / 1024.0
		lines.append(_colorize("VRAM: %.1f MB"%vram, vram, _active_vram.x, _active_vram.y, true))
	if show_vertices:
		var vert:int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		lines.append("Vertices: %d"%vert)
	if show_objects:
		var obj:int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		lines.append("Objects: %d"%obj)
	var final_text = "\n".join(lines)
	text = "%s[b]%s[/b]%s"%[_align_tag_open, final_text, _align_tag_close]


func _update_hud_editor_fake() -> void:
	if !G.is_editor_context:
		return
	var lines:PackedStringArray = []
	if show_fps:        lines.append("FPS: 60")
	if show_process_ms: lines.append("Process: 1 ms")
	if show_physics_ms: lines.append("Physics: 1 ms")
	if show_draw_calls: lines.append("Draw Calls: 100")
	if show_vram:       lines.append("VRAM: 128 MB")
	if show_vertices:   lines.append("Vertices: 500")
	if show_objects:    lines.append("Objects: 100")
	var final_text = "\n".join(lines)
	text = "%s[b]%s[/b]%s"%[_align_tag_open, final_text, _align_tag_close]
#endregion

#region helpers
func _colorize(text:String, val:float, warn:float, crit:float, reverse:bool = false) -> String:
	var color:String = _hex_good
	if not reverse: # Higher is better (FPS)
		if val < crit: color = _hex_crit
		elif val < warn: color = _hex_warn
	else: # Lower is better (Time, Calls)
		if val > crit: color = _hex_crit
		elif val > warn: color = _hex_warn
	return "[color=%s]%s[/color]" % [color, text]


func _apply_layout_preset() -> void:
	if not is_inside_tree(): 
		return
	size = Vector2.ZERO
	custom_minimum_size = Vector2.ZERO
	match hud_position:
		0: # top left
			anchor_left = 0; anchor_top = 0; anchor_right = 0; anchor_bottom = 0
			grow_horizontal = Control.GROW_DIRECTION_END
			grow_vertical = Control.GROW_DIRECTION_END
			offset_left = margin.x
			offset_top = margin.y
			offset_right = margin.x 
			offset_bottom = margin.y
			_set_alignment_tags()
		1: # Top Center
			anchor_left = 0.5; anchor_top = 0; anchor_right = 0.5; anchor_bottom = 0
			grow_horizontal = Control.GROW_DIRECTION_BOTH
			grow_vertical = Control.GROW_DIRECTION_END
			offset_left = 0
			offset_top = margin.y
			offset_right = 0
			offset_bottom = margin.y
			_set_alignment_tags("center")
		2: # top right
			anchor_left = 1; anchor_top = 0; anchor_right = 1; anchor_bottom = 0
			grow_horizontal = Control.GROW_DIRECTION_BEGIN
			grow_vertical = Control.GROW_DIRECTION_END
			offset_left = -margin.x
			offset_top = margin.y
			offset_right = -margin.x
			offset_bottom = margin.y
			_set_alignment_tags("right")
		3: # Left Center
			anchor_left = 0; anchor_top = 0.5; anchor_right = 0; anchor_bottom = 0.5
			grow_horizontal = Control.GROW_DIRECTION_END
			grow_vertical = Control.GROW_DIRECTION_BOTH
			offset_left = margin.x
			offset_top = 0
			offset_right = margin.x
			offset_bottom = 0
			_set_alignment_tags()
		4: # Right Center
			anchor_left = 1; anchor_top = 0.5; anchor_right = 1; anchor_bottom = 0.5
			grow_horizontal = Control.GROW_DIRECTION_BEGIN
			grow_vertical = Control.GROW_DIRECTION_BOTH
			offset_left = -margin.x
			offset_top = 0
			offset_right = -margin.x
			offset_bottom = 0
			_set_alignment_tags("right")
		5: # bottom left
			anchor_left = 0; anchor_top = 1; anchor_right = 0; anchor_bottom = 1
			grow_horizontal = Control.GROW_DIRECTION_END
			grow_vertical = Control.GROW_DIRECTION_BEGIN
			offset_left = margin.x
			offset_top = -margin.y
			offset_right = margin.x
			offset_bottom = -margin.y
			_set_alignment_tags()
		6: # Bottom Center
			anchor_left = 0.5; anchor_top = 1; anchor_right = 0.5; anchor_bottom = 1
			grow_horizontal = Control.GROW_DIRECTION_BOTH
			grow_vertical = Control.GROW_DIRECTION_BEGIN
			offset_left = 0
			offset_top = -margin.y
			offset_right = 0
			offset_bottom = -margin.y
			_set_alignment_tags("center")
		7: # bottom right
			anchor_left = 1; anchor_top = 1; anchor_right = 1; anchor_bottom = 1
			grow_horizontal = Control.GROW_DIRECTION_BEGIN
			grow_vertical = Control.GROW_DIRECTION_BEGIN
			offset_left = -margin.x
			offset_top = -margin.y
			offset_right = -margin.x
			offset_bottom = -margin.y
			_set_alignment_tags("right")


func _set_alignment_tags(align:String = "") -> void:
	_align_tag_open  = "" if align == "" else "[%s]"%align
	_align_tag_close = "" if align == "" else "[/%s]"%align


func _set_platform_thresholds() -> void:
	if OS.has_feature("web"):
		_active_dc = web_draw_calls
		_active_vram = web_vram_mb
	elif OS.has_feature("mobile"):
		_active_dc = mobile_draw_calls
		_active_vram = mobile_vram_mb
	else:
		_active_dc = pc_draw_calls
		_active_vram = pc_vram_mb


func _set_visuals() -> void:
	_hex_good = color_good.to_html(false)
	_hex_warn = color_warn.to_html(false)
	_hex_crit = color_crit.to_html(false)
	if draw_background and not get("theme_override_styles/normal"):
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.5)
		style.content_margin_left = 8
		style.content_margin_right = 8
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.corner_radius_bottom_right = 5
		style.corner_radius_bottom_left = 5
		add_theme_stylebox_override("normal", style)
	else:
		if has_theme_stylebox_override("normal"):
			remove_theme_stylebox_override("normal")
#endregion
