extends AnimatableBody2D

signal soaked

@export_multiline var secret_text: String = "TOP SECRET" # Der Text, den du im Editor eingibst

@onready var black_block = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var label = $Label 

var is_already_soaked: bool = false

func _ready():
	# Material unique machen
	if black_block.material:
		black_block.material = black_block.material.duplicate()
	
	# Text aus der Export-Variable zuweisen
	label.text = secret_text
	label.modulate.a = 0 # Sicherstellen, dass es unsichtbar startet
	
	$Area2D.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	if is_already_soaked: return
	
	if body.is_in_group("echo") or body.is_in_group("statue"):
		var dir = Vector2.ZERO
		if body is RigidBody2D:
			dir = body.linear_velocity.normalized()
		
		if dir.length() < 0.1:
			dir = -(body.global_position - global_position).normalized()

		_soak_with_direction(dir)

func _soak_with_direction(dir: Vector2):
	is_already_soaked = true
	soaked.emit()  
	collision.set_deferred("disabled", true)
	
	var mat = black_block.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("direction", dir)
		
		var tw = create_tween()
		# 1. Den schwarzen Block verwischen und ausfaden
		tw.tween_property(mat, "shader_parameter/blur_strength", 4.0, 0.3).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(mat, "shader_parameter/alpha_mult", 0.0, 0.5)
		
		# 2. Gleichzeitig das Label einblenden
		tw.parallel().tween_property(label, "modulate:a", 1.0, 0.6).set_delay(0.1)
