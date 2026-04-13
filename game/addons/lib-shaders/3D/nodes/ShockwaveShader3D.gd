## A 3D volumetric shockwave effect that physically refracts the background based on depth buffer data.
## Dynamically scales based on the bounds of the Mesh of this instance.
@tool
@icon("res://addons/lib-shaders/icons/spr3DShockwaveShader.png")
class_name ShockwaveShader3D
extends ShaderMesh3D

## The hard maximum number of waves the GLSL shader code can manage simultaneously.
const HARD_LIMIT := 16

## The lifetime of a single shockwave in seconds.
@export var duration_secs: float = 0.6
## The physical distortion strength of the refraction.
@export_range(0.0, 1.0) var force: float = 0.1 
## The width of the expanding shockwave ring in meters.
@export var thickness: float = 0.5
## Controls the velocity decay curve (0.0 = constant speed, 1.0 = heavy ease-out/braking).
@export_range(0.0, 1.0) var speed_fading: float = 0.1
## The color and transparency of the condensed pressure wave.
@export var wave_color: Color = Color(1.0, 1.0, 1.0, 0.1):
	set(v): wave_color = v; _update_params()
## The maximum number of waves allowed to be active at the same time.
@export_range(1, HARD_LIMIT) var max_concurrent_waves: int = 4
## Global offset applied to all spawned shockwaves.
@export var spawn_offset: Vector3 = Vector3.ZERO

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
## The absolute 3D world position where the debug wave will be spawned.
@export var debug_position: Vector3 = Vector3.ZERO
## Click this checkbox in the editor to spawn a test wave at 'debug_position'.
@export var trigger_debug_wave: bool = false:
	set(v):
		if v and G.is_editor_context and is_inside_tree():
			trigger_at_position(debug_position)
		trigger_debug_wave = false

var _shader_pos_active := PackedVector4Array()
var _shader_progress := PackedFloat32Array()


func _ready() -> void:
	_shader_pos_active.resize(HARD_LIMIT)
	_shader_progress.resize(HARD_LIMIT)
	for i in range(HARD_LIMIT):
		_shader_pos_active[i] = Vector4.ZERO
		_shader_progress[i] = 0.0
	super._ready()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Shockwave3D.gdshader")


func _apply_parameters(mat:ShaderMaterial, node: GeometryInstance3D = null) -> void:
	mat.set_shader_parameter("wave_pos_active", _shader_pos_active)
	mat.set_shader_parameter("wave_progress", _shader_progress)
	mat.set_shader_parameter("force", force)
	mat.set_shader_parameter("thickness", thickness)
	mat.set_shader_parameter("speed_fading", speed_fading)
	mat.set_shader_parameter("wave_color", wave_color)
	mat.set_shader_parameter("max_size", _get_dynamic_max_size())


func _get_dynamic_max_size() -> float:
	if not mesh: 
		return 10.0
	var max_scale = max(global_transform.basis.x.length(), max(global_transform.basis.y.length(), global_transform.basis.z.length()))
	return mesh.get_aabb().get_longest_axis_size() * max_scale


## Triggers a shockwave at the default spawn_offset position.
func trigger() -> void: 
	_spawn_organic(spawn_offset)


## Triggers a shockwave at the global position of a specified Node3D.
func trigger_at_node(node: Node3D) -> void:
	_spawn_organic((node.global_position if node else Vector3.ZERO) + spawn_offset)


## Triggers a shockwave at an absolute Vector3 world position.
func trigger_at_position(absolute_position: Vector3) -> void:
	_spawn_organic(absolute_position + spawn_offset)


## Triggers a shockwave at specified X, Y, Z world coordinates.
func trigger_at_position_xyz(x: float, y: float, z: float) -> void:
	_spawn_organic(Vector3(x, y, z) + spawn_offset)


func _spawn_organic(global_pos: Vector3) -> void:
	var count = randi_range(min_waves, max_waves) if organic_spawn else 1
	var total_window = duration_secs * spawn_window
	for i in range(count):
		if i == 0: 
			_spawn_wave(global_pos)
		else:
			var delay = (i - 1) * (total_window / float(max(1, count - 1))) + (randf() * (total_window / float(max(1, count - 1))))
			get_tree().create_timer(delay).timeout.connect(_spawn_wave.bind(global_pos))


func _spawn_wave(world_pos: Vector3) -> void:
	if not active or not is_instance_valid(_material): 
		return
	var slot := _find_free_slot()
	if slot == -1: 
		slot = Time.get_ticks_msec() % max_concurrent_waves
	_shader_pos_active[slot] = Vector4(world_pos.x, world_pos.y, world_pos.z, 1.0)
	_update_params() 
	var tween := create_tween()
	tween.tween_method(_update_wave_progress.bind(slot), 0.0, 1.0, duration_secs)
	tween.finished.connect(_deactivate_slot.bind(slot))


func _find_free_slot() -> int:
	for i in range(max_concurrent_waves):
		if _shader_pos_active[i].w < 0.5: 
			return i
	return -1


func _deactivate_slot(slot: int) -> void:
	_shader_pos_active[slot].w = 0.0
	_update_params()


func _update_wave_progress(val: float, slot: int) -> void:
	_shader_progress[slot] = val
	_update_params()
