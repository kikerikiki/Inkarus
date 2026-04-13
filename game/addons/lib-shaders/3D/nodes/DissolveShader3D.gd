## A 3D Shader Node that applies a burning dissolve effect to all its children via material_overlay.
## Perfect for dissolving 3D items, cards, or environmental objects.[br]
## [color=orange]NOTE:[/color] This shader does [b]NOT[/b] manipulate the 3D mesh! It's just an overlay.
@tool
@icon("res://addons/lib-shaders/icons/spr3DDissolveShader.png")
class_name DissolveShader3D
extends Shader3D

signal animation_finished

const _ALPHA_MULTIPLIER:float = 2.00

## The noise texture defining the burn pattern. Generated automatically if left empty.
@export var noise_texture: Texture2D:
	set(v): noise_texture = v; _update_params()
## The width of the burning edge in 3D space.
@export_range(0.0, 1.0) var flame_range: float = 0.25:
	set(v): flame_range = v; _update_params()
## The inner color (the hottest part of the fire, e.g., yellow).
@export var color_1: Color = Color(1.0, 0.8, 0.0, 1.0):
	set(v): color_1 = v; _update_params()
## The middle color (the main flame, e.g., red/orange).
@export var color_2: Color = Color(1.0, 0.0, 0.0, 1.0):
	set(v): color_2 = v; _update_params()
## The outer color (the ash/smoke, e.g., dark gray).
@export var color_3: Color = Color(0.3, 0.3, 0.3, 1.0):
	set(v): color_3 = v; _update_params()
## How many pixels the fire is allowed to bleed organically outside the original sprite bounds.[br]
## Set to [code]0.0[/code] for a strict cut.[br]
## [color=orange]NOTE:[/color] CanvasGroup 'fit_margin' must be larger than this value!
@export_range(0.0, 64.0) var burn_over: float = 0.0:
	set(v): burn_over = v; _update_params()
## The fallback texture to be used if a texture can't be extracted from a child.[br]
@export var fallback_texture: Texture2D:
	set(v): fallback_texture = v; _update_params()

@export_group("Animation")
## [param Despawn] burns the items away. [param Spawn] reveals them from the ashes.
@export_enum("Despawn", "Spawn") var animation_direction: String = "Despawn":
	set(v): animation_direction = v; _update_initial_state()
## Duration of the burn animation in seconds.
@export var animation_time: float = 1.0
## Optional curve to control the easing of the animation.
@export var animation_curve: Curve

@export_group("Editor Debug")
## Trigger this in the editor to test the animation immediately.
@export var animate_now: bool = false:
	set(v):
		if not _is_animating and G.is_editor_context and v:
			trigger()
		animate_now = v

var _is_animating: bool = false
var _tween: Tween


func _ready() -> void:
	if not noise_texture:
		noise_texture = _create_default_noise()
	super._ready()
	_update_initial_state()
	update_configuration_warnings()


func _get_shader() -> Shader:
	return preload("res://addons/lib-shaders/3D/glsl/Dissolve3D.gdshader")


func _update_initial_state() -> void:
	if _is_animating: 
		return
	var start_prog = 0.0 if animation_direction == "Despawn" else 1.0
	if is_instance_valid(_material):
		_material.set_shader_parameter("progress", start_prog)
	var base_alpha = clamp(1.0 - (start_prog * _ALPHA_MULTIPLIER), 0.0, 1.0)
	_update_children_state_recursive(self, start_prog, base_alpha)


func _apply_parameters(mat: ShaderMaterial, node: GeometryInstance3D = null) -> void:
	mat.set_shader_parameter("noise_tex", noise_texture)
	mat.set_shader_parameter("flame_range", flame_range)
	mat.set_shader_parameter("color_1", color_1)
	mat.set_shader_parameter("color_2", color_2)
	mat.set_shader_parameter("color_3", color_3)
	mat.set_shader_parameter("burn_over", burn_over)


func trigger() -> void:
	if _is_animating:
		return
	if _tween:
		_tween.kill()
		
	_is_animating = true
	var start_progress: float = 0.0
	var end_progress: float = 1.0
	
	if animation_direction == "Spawn":
		start_progress = 1.0
		end_progress = 0.0
		
	_tween = create_tween()
	_tween.tween_method(_animate_step, start_progress, end_progress, animation_time)
	_tween.finished.connect(_on_animation_finished)


func _animate_step(progress: float) -> void:
	var curved_progress = progress
	if animation_curve:
		curved_progress = animation_curve.sample(progress)
	if is_instance_valid(_material):
		_material.set_shader_parameter("progress", curved_progress)
	var base_alpha = clamp(1.0 - (curved_progress * _ALPHA_MULTIPLIER), 0.0, 1.0)
	_update_children_state_recursive(self, curved_progress, base_alpha)


func _update_children_state_recursive(node: Node, current_progress: float, current_alpha: float) -> void:
	if node is Sprite3D:
		node.modulate.a = current_alpha
		if node.material_overlay is ShaderMaterial:
			node.material_overlay.set_shader_parameter("progress", current_progress)
	elif node is GeometryInstance3D:
		if node.material_overlay is ShaderMaterial:
			node.material_overlay.set_shader_parameter("progress", current_progress)
		var mat = node.get_active_material(0)
		if mat is StandardMaterial3D or mat is ORMMaterial3D:
			mat.albedo_color.a = current_alpha
	for child in node.get_children():
		_update_children_state_recursive(child, current_progress, current_alpha)


func _on_animation_finished() -> void:
	_is_animating = false
	animate_now = false 
	notify_property_list_changed()
	_update_initial_state()
	animation_finished.emit()


func _create_default_noise() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	return tex


func _on_child_entered(node: Node) -> void:
	super._on_child_entered(node)
	update_configuration_warnings()


func _on_child_exiting(node: Node) -> void:
	super._on_child_exiting(node)
	update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if _has_invalid_meshes(self):
		warnings.append("This shader requires flat geometry (PlaneMesh or QuadMesh).\nUsing other mesh types works, but causes hard cuts at the mesh edges!")
	return warnings


func _has_invalid_meshes(node: Node) -> bool:
	for child in node.get_children():
		if child is MeshInstance3D:
			if child.mesh and not (child.mesh is PlaneMesh or child.mesh is QuadMesh or child.mesh is TextMesh):
				return true
		if _has_invalid_meshes(child):
			return true
	return false


func _apply_overlay_recursive(node: Node) -> void:
	if not active or not is_instance_valid(_material):
		return
	if node is GeometryInstance3D:
		var unique_mat = _material.duplicate()
		var found_texture: Texture2D = null
		if node is Sprite3D:
			found_texture = node.texture
		elif node is MeshInstance3D:
			var base_mat = node.get_active_material(0)
			if base_mat and "albedo_texture" in base_mat:
				found_texture = base_mat.albedo_texture
		if found_texture:
			unique_mat.set_shader_parameter("base_texture", found_texture)
		else:
			unique_mat.set_shader_parameter("base_texture", fallback_texture)
		node.material_overlay = unique_mat
		var current_prog: float = _material.get_shader_parameter("progress")
		var current_alpha: float = 1.0 - current_prog
		if node is Sprite3D:
			node.modulate.a = current_alpha
		elif node is MeshInstance3D:
			var mat = node.get_active_material(0)
			if mat is StandardMaterial3D or mat is ORMMaterial3D:
				mat.albedo_color.a = current_alpha
	for child in node.get_children():
		_apply_overlay_recursive(child)
