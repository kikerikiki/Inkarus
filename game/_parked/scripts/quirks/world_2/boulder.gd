extends RigidBody2D

@export var wall_bounce_multiplier: float = 1.25 
@export var kill_speed_threshold: float = 15.0
@export var min_rolling_speed: float = 180.0 
@export var slope_acceleration: float = 600.0 

var frame_velocity := Vector2.ZERO
var pre_impact_velocity := Vector2.ZERO
var has_started := false 

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 10
	
	# INITIALER STOPP
	freeze = true 
	
	linear_damp = 0.0
	angular_damp = 0.0
	gravity_scale = 1.5 
	
	var mat = PhysicsMaterial.new()
	mat.friction = 0.0 
	mat.bounce = 0.0      
	physics_material_override = mat

	if has_node("KillZone"):
		$KillZone.monitoring = true
		$KillZone.collision_mask = 0xFFFFFFFF 

func _physics_process(_delta: float) -> void:
	if freeze:
		if has_started:
			start_rolling()
		return

	pre_impact_velocity = frame_velocity
	frame_velocity = linear_velocity
	
	var current_speed_x = abs(linear_velocity.x)
	var is_deadly = current_speed_x > kill_speed_threshold
	
	if is_deadly:
		if current_speed_x < min_rolling_speed:
			linear_velocity.x = sign(linear_velocity.x) * min_rolling_speed
		apply_central_force(Vector2(sign(linear_velocity.x) * 100, 0))

	if is_on_slope():
		var roll_dir = sign(linear_velocity.x)
		if roll_dir == 0: roll_dir = 1
		apply_central_force(Vector2(roll_dir * slope_acceleration, 0))

	if has_node("KillZone") and is_deadly:
		_check_collisions()

	# Kollision mit Player (Layer 2)
	if is_deadly:
		collision_mask &= ~(1 << 1) 
	else:
		collision_mask |= (1 << 1) 

func start_rolling() -> void:
	freeze = false
	has_started = true
	print("Boulder aufgewacht!")

# --- NEU: EIGENE FUNKTION FÜR DEN START-IMPULS ---
func trigger_push(force: Vector2) -> void:
	if freeze:
		start_rolling()
	
	# Wir warten einen winzigen Moment, bis der Freeze-Status 
	# in der Physik-Engine verarbeitet wurde
	call_deferred("apply_central_impulse", force)

func is_on_slope() -> bool:
	var state = PhysicsServer2D.body_get_direct_state(get_rid())
	for i in range(state.get_contact_count()):
		var normal = state.get_contact_local_normal(i)
		if abs(normal.x) > 0.05 and normal.y < 0:
			return true
	return false

func _check_collisions():
	for body in $KillZone.get_overlapping_bodies():
		if body.is_in_group("player") or body.is_in_group("actors") or "Player" in body.name:
			_kill_target(body)
	for area in $KillZone.get_overlapping_areas():
		if area.collision_layer & (1 << 6) or "Eraser" in area.name:
			area.queue_free()

func _on_body_collision(_body: Node) -> void:
	var state = PhysicsServer2D.body_get_direct_state(get_rid())
	for i in range(state.get_contact_count()):
		var normal = state.get_contact_local_normal(i)
		if abs(normal.x) > 0.5:
			_apply_wall_bounce(normal)
			return
		elif normal.y < -0.7:
			if abs(linear_velocity.x) < min_rolling_speed:
				var push_dir = 1 if pre_impact_velocity.x >= 0 else -1
				linear_velocity.x = push_dir * min_rolling_speed

func _apply_wall_bounce(normal: Vector2) -> void:
	var velocity_to_use = pre_impact_velocity
	var bounce_speed = max(abs(velocity_to_use.x), min_rolling_speed) * wall_bounce_multiplier
	var new_v_x = bounce_speed * (1 if normal.x > 0 else -1)
	linear_velocity = Vector2(new_v_x, -80)
	angular_velocity = new_v_x / 5.0

func _kill_target(target):
	if "Ink" in target or target is Player:
		Ink.damage(99999.0) 
		if target.has_method("_play_damage_flicker"):
			target._play_damage_flicker()
