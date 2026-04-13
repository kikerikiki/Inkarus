@tool
@icon("res://addons/lib-shaders/icons/spr2DHighlightShader.png")
class_name HighlightShader
extends ItemShader

## Direction of the highlight. [code]0°[/code] = Right, [code]90°[/code] = Up. 
@export_range(0, 360) var angle: float = 45.0:
	set(v): angle = v; _restart_highlights()
## The width of the highlight beam in pixels.
@export var width: int = 64:
	set(v): width = v; _restart_highlights()
## How fast the highlight travels (1.0 = normal speed).
@export var speed: float = 1.0:
	set(v): speed = v; _restart_highlights()
## The color and transparency of the highlight beam.
@export var highlight_color: Color = Color(1.0, 1.0, 1.0, 0.66):
	set(v): highlight_color = v; _restart_highlights()
## Random range (min/max) for the delay between highlight flashes in seconds.
@export var frequency: Vector2 = Vector2(2.0, 4.0):
	set(v): frequency = v; _restart_highlights()
## If [code]true[/code], all children flash in perfect sync.[br]
## If [code]false[/code], each child has a random rhythm.
@export var synchronize: bool = true:
	set(v): synchronize = v; _restart_highlights()


var _tweens: Dictionary = {} # Hält die Tweens für die einzelnen Kinder
var _master_tween: Tween
var _sync_progress: float = 0.0:
	set(v):
		_sync_progress = v
		if is_instance_valid(_base_material):
			_base_material.set_shader_parameter("progress", v)


func _ready() -> void:
	super._ready()
	if active:
		_restart_highlights()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/2D/glsl/Highlight.gdshader")


func _update_params() -> void:
	if not is_instance_valid(_base_material): return
	var rad = deg_to_rad(angle)
	var dir = Vector2(cos(rad), -sin(rad))
	_apply_to_mat(_base_material, dir)
	if not synchronize:
		for child in get_children():
			if child is CanvasItem and child.material is ShaderMaterial:
				_apply_to_mat(child.material, dir)


func _apply_to_mat(mat: ShaderMaterial, dir: Vector2) -> void:
	mat.set_shader_parameter("width", float(width))
	mat.set_shader_parameter("direction", dir)
	mat.set_shader_parameter("highlight_color", highlight_color)


func _restart_highlights() -> void:
	if _master_tween: 
		_master_tween.kill()
	for id in _tweens:
		if _tweens[id]: _tweens[id].kill()
	_tweens.clear()
	_update_params()
	if not active: 
		return
	for child in get_children():
		if child is CanvasItem:
			_setup_child_material(child)
	if synchronize:
		_start_master_animation()
	else:
		for child in get_children():
			if child is CanvasItem:
				_start_individual_animation(child)


func _setup_child_material(child:CanvasItem) -> void:
	if synchronize:
		child.use_parent_material = true
		child.material = null
	else:
		var current_mat = child.material as ShaderMaterial
		if current_mat and current_mat.shader == _base_material.shader and not child.use_parent_material:
			return
		child.use_parent_material = false
		var ind_mat = _base_material.duplicate()
		child.material = ind_mat


func _start_master_animation() -> void:
	if _master_tween: _master_tween.kill()
	_master_tween = create_tween().set_loops()
	_master_tween.tween_property(self, "_sync_progress", 1.0, 1.0 / max(0.1, speed)).from(0.0)
	_master_tween.tween_interval(randf_range(frequency.x, frequency.y))


func _start_individual_animation(child: CanvasItem) -> void:
	var id = child.get_instance_id()
	if _tweens.has(id) and _tweens[id]: _tweens[id].kill()
	var mat = child.material as ShaderMaterial
	if not mat: return
	var t = create_tween()
	_tweens[id] = t
	t.tween_property(mat, "shader_parameter/progress", 1.0, 1.0 / max(0.1, speed)).from(0.0)
	t.tween_interval(randf_range(frequency.x, frequency.y))
	t.finished.connect(_start_individual_animation.bind(child))


## Trigger the highlight animation once manually.
func trigger() -> void:
	_restart_highlights()


func _on_child_entered_tree(node: Node) -> void:
	super._on_child_entered_tree(node)
	if node is CanvasItem:
		_setup_child_material(node)
		if not synchronize and active:
			_start_individual_animation(node)


func _on_child_exiting_tree(node: Node) -> void:
	var id = node.get_instance_id()
	if _tweens.has(id):
		if _tweens[id]: _tweens[id].kill()
		_tweens.erase(id)
	super._on_child_exiting_tree(node)
