@tool
@icon("res://addons/lib-shaders/icons/spr3DHighlightShader.png")
class_name HighlightShader3D
extends Shader3D

## Direction of the highlight. [code]0°[/code] = Right, [code]90°[/code] = Up.[br]
## In 3D, we use this as a rotation around the Y-axis for the base vector.
@export_range(0, 360) var angle: float = 45.0:
	set(v): angle = v; _restart_highlights()
## The width of the highlight beam (in UV space, e.g. 0.2).
@export var width: float = 0.2:
	set(v): width = v; _restart_highlights()
## How fast the highlight travels.
@export var speed: float = 1.0:
	set(v): speed = v; _restart_highlights()
## Color and transparency of the highlight.
@export var highlight_color: Color = Color(1.0, 1.0, 1.0, 0.66):
	set(v): highlight_color = v; _restart_highlights()
## Random range (min/max) for the delay between highlight flashes.
@export var frequency: Vector2 = Vector2(2.0, 4.0):
	set(v): frequency = v; _restart_highlights()
## If true, all children flash in sync.
@export var synchronize: bool = true:
	set(v): synchronize = v; _restart_highlights()


var _tweens: Dictionary = {}
var _master_tween: Tween
var _sync_progress: float = 0.0:
	set(v):
		_sync_progress = v
		if synchronize: _broadcast_progress(v)


func _ready() -> void:
	super._ready()
	if active:
		_restart_highlights()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Highlight3D.gdshader")


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	if not is_instance_valid(mat): return
	var rad = deg_to_rad(angle)
	var dir = Vector2(cos(rad), -sin(rad))
	mat.set_shader_parameter("width", width)
	mat.set_shader_parameter("direction", dir)
	mat.set_shader_parameter("highlight_color", highlight_color)
	if node:
		var tex = get_original_texture(node)
		if tex:
			mat.set_shader_parameter("base_texture", tex)


func _apply_shader_to_node(node: GeometryInstance3D) -> void:
	node.material_override = _material.duplicate()
	var mat = node.material_override
	if mat is ShaderMaterial:
		_apply_parameters(mat, node)
	if synchronize:
		if is_instance_valid(mat): mat.set_shader_parameter("progress", _sync_progress)
	else:
		_evaluate_individual_highlight(node)


func _restart_highlights() -> void:
	if _master_tween: _master_tween.kill()
	for id in _tweens: if _tweens[id]: _tweens[id].kill()
	_tweens.clear()
	_update_params()
	_full_refresh()
	if active and synchronize:
		_start_master_tween()


func _start_master_tween() -> void:
	if _master_tween: _master_tween.kill()
	_master_tween = create_tween().set_loops()
	_master_tween.tween_property(self, "_sync_progress", 1.0, 1.0 / max(0.1, speed)).from(0.0)
	_master_tween.tween_interval(frequency.x)


func _broadcast_progress(val: float) -> void:
	_update_progress_recursive(self, val)


func _update_progress_recursive(node: Node, val: float) -> void:
	if node is Shader3D and node != self: return
	if node is GeometryInstance3D:
		var mat = node.material_override
		if mat is ShaderMaterial and mat.shader == _material.shader:
			mat.set_shader_parameter("progress", val)
	for child in node.get_children():
		_update_progress_recursive(child, val)


func _evaluate_individual_highlight(node: Node) -> void:
	if synchronize or not active or not node is GeometryInstance3D: return
	var id = node.get_instance_id()
	if _tweens.has(id): _tweens[id].kill()
	var mat = node.material_override
	if not mat is ShaderMaterial: return
	var t = create_tween()
	_tweens[id] = t
	t.tween_property(mat, "shader_parameter/progress", 1.0, 1.0 / max(0.1, speed)).from(0.0)
	t.tween_interval(randf_range(frequency.x, frequency.y))
	t.finished.connect(_evaluate_individual_highlight.bind(node))


func _on_child_exiting(node: Node) -> void:
	var id = node.get_instance_id()
	if _tweens.has(id):
		_tweens[id].kill()
		_tweens.erase(id)
	super._on_child_exiting(node)
