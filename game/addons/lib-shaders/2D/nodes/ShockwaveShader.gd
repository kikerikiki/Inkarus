## A global post-processing shader that manages and dispatches screen-space refraction shockwaves.
@tool
@icon("res://addons/lib-shaders/icons/spr2DShockwaveShader.png")
class_name ShockwaveShader
extends PostProcessingShader

## The hard maximum number of waves the GLSL shader code can manage simultaneously.
const HARD_LIMIT := 16

## The lifetime of a single shockwave in seconds.
@export var duration_secs: float = 0.4
## Max reach of the wave in screen pixels (width and height).
@export var max_size: Vector2 = Vector2(256.0, 256.0)
## The physical distortion power (maximum UV pixel displacement).
@export_range(1.0, 100.0) var force: float = 50.0
## The width of the distorting wave ring in pixels.
@export var thickness: float = 64.0
## Controls the velocity decay curve (0.0 = constant speed, 1.0 = heavy ease-out/braking).
@export_range(0.0, 1.0) var speed_fading: float = 0.1
## The maximum number of waves allowed to be active at the same time.
@export_range(1, HARD_LIMIT) var max_concurrent_waves: int = 8
## Global offset applied to all spawned shockwaves.
@export var spawn_offset: Vector2 = Vector2.ZERO

@export_group("Organic Spawn")
## If active, triggering a wave spawns a clustered burst of multiple waves over a short time window.
@export var organic_spawn: bool = true
## Minimum number of waves to spawn per burst.
@export_range(1, HARD_LIMIT) var min_waves: int = 1
## Maximum number of waves to spawn per burst.
@export_range(1, HARD_LIMIT) var max_waves: int = 3
## The time window (e.g., 0.1 = 10% of total duration) in which the delayed waves are distributed.
@export_range(0.0, 1.0) var spawn_window: float = 0.1

@export_group("Editor Debug")
## The absolute screen position where the debug wave will be spawned.
@export var debug_position: Vector2 = Vector2(512.0, 300.0)
## Click this checkbox in the editor to spawn a test wave at [i]'debug_position'[/i].
@export var trigger_debug_wave: bool = false:
	set(v):
		if v:
			if G.is_editor_context and is_inside_tree():
				trigger_at_position(debug_position + IDE.get_editor_view_offset(self) / IDE.get_editor_view_scale(self))
		trigger_debug_wave = false


var _shader_array: Array[Vector4] = []


func _ready() -> void:
	for i in range(HARD_LIMIT):
		_shader_array.append(Vector4.ZERO)
	super._ready()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Shockwave.gdshader")


#region trigger functions
## [color=orange]awaitable[/color][br]
## Manually triggers a wave at the [member spawn_offset] position.[br]
func trigger() -> void:
	_spawn_organic(spawn_offset)
	await get_tree().process_frame


## Starts a shockwave based on a [Node]'s position.[br]
## By default, the shockwave is started at the center of the node (+ [member spawn_offset]).[br]
## Set [param offset_from_center] to [code]false[/code] to have the offset be calculated from the
## top left edge of the [Node].[br]
## [color=orange]NOTE:[/color] If you specify [code]null[/code] as [param node], the upper left
## corner of the screen (game rectangle) is used and [param offset_from_center] is ignored.
func trigger_at_node(node: CanvasItem, offset_from_center: bool = true) -> void:
	var screen_pos: Vector2 = Vector2.ZERO
	if node != null:
		screen_pos = node.get_global_transform_with_canvas().origin
		if offset_from_center:
			var rect: Rect2 = _get_canvas_item_rect(node)
			var center_offset = rect.get_center() * node.get_global_transform().get_scale()
			screen_pos += center_offset
		screen_pos += spawn_offset 
	_spawn_organic(screen_pos)


## Starts a shockwave at a specified absolute screen position.[br]
## The [member spawn_offset] is taken into account.[br]
## Common use for this is to spawn a shockwave at the mouse position.
func trigger_at_position(absolute_position: Vector2) -> void:
	_spawn_organic(absolute_position + spawn_offset)


## Starts a shockwave at a specified absolute screen position as separate x/y coordinates.[br]
## The [member spawn_offset] is taken into account.
func trigger_at_position_xy(x: float, y: float) -> void:
	_spawn_organic(Vector2(x, y) + spawn_offset)
#endregion

#region spawning
func _spawn_organic(global_pos: Vector2) -> void:
	var count = randi_range(min_waves, max_waves) if organic_spawn else 1
	var total_window = duration_secs * spawn_window
	for i in range(count):
		if i == 0:
			# The first wave always fires instantly
			_spawn_wave(global_pos)
		else:
			# Distribute the remaining waves evenly across the spawn window
			var slot_duration = total_window / float(max(1, count - 1))
			var delay = (i - 1) * slot_duration + (randf() * slot_duration)
			get_tree().create_timer(delay).timeout.connect(_spawn_wave.bind(global_pos))


func _spawn_wave(local_pos: Vector2) -> void:
	if not active or not _base_material:
		return
	var slot: int = _find_free_slot()
	if slot == -1:
		slot = Time.get_ticks_msec() % max_concurrent_waves
	_shader_array[slot] = Vector4(local_pos.x, local_pos.y, 0.0, 1.0)
	var mat: ShaderMaterial = _base_material as ShaderMaterial
	mat.set_shader_parameter("size", max_size)
	mat.set_shader_parameter("force", force)
	mat.set_shader_parameter("thickness", thickness)
	mat.set_shader_parameter("speed_fading", speed_fading)
	var tween := create_tween()
	tween.tween_method(_update_wave_progress.bind(slot), 0.0, 1.0, duration_secs)
	tween.finished.connect(_deactivate_slot.bind(slot))
#endregion

#region helpers
func _get_canvas_item_rect(node: CanvasItem) -> Rect2:
	var rv := Rect2()
	if node is Control:
		rv = node.get_rect()
	elif node is Sprite2D:
		var tex: Texture2D = node.texture
		if tex:
			var size: Vector2 = tex.get_size()
			var offset: Vector2 = -size * 0.5 if node.centered else Vector2.ZERO
			rv = Rect2(offset, size)
	return rv


func _find_free_slot() -> int:
	var rv := -1
	for i in range(max_concurrent_waves):
		if _shader_array[i].w < 0.5:
			rv = i
			break
	return rv


func _deactivate_slot(slot: int) -> void:
	_shader_array[slot].w = 0.0
	_update_shader_full()


func _update_wave_progress(val: float, slot: int) -> void:
	_shader_array[slot].z = val
	_update_shader_full()


func _update_shader_full() -> void:
	var mat: ShaderMaterial = _base_material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("wave_data", _shader_array)
#endregion
