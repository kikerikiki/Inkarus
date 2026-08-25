extends RigidBody2D
class_name Echo

@export var gravity_scale_new := 1.0

@export var dry_time: float = 1.0
var dry_mult := 1.0
@export var statue_scene: PackedScene

@export var start_damp: float = 0.2
@export var end_damp: float = 12.0
@export var end_gravity_scale: float = 0.15

@onready var anim = $AnimatedSprite2D as AnimatedSprite2D

var t := 0.0
var is_wet := true
var facing_sign := 1

# Wind-Variable
var current_wind := Vector2.ZERO

# --- SAND VARIABLEN ---
var is_in_sand := false
var current_sand_y := 0.0
var current_sink_speed := 20.0 # Etwas langsamer als der Player

# --- NEU: STICKY VARIABLEN ---
var is_sticky: bool = false
var is_stuck: bool = false
@export var coffee_gravity_factor: float = 0.3 # NEU: Dämpfung der Fallgeschwindigkeit im Kaffee

func set_facing(sign_dir: int) -> void:
	facing_sign = 1 if sign_dir >= 0 else -1
	if anim:
		anim.flip_h = (facing_sign == -1)

func _ready() -> void:
	gravity_scale = gravity_scale_new
	linear_damp = start_damp
	angular_damp = start_damp
	add_to_group("actors")
	add_to_group("ink_objects")
	add_to_group("echo") 

	if anim:
		anim.flip_h = (facing_sign == -1)

# NEU: Wird von der CoffeeStain Area aufgerufen
func set_sticky(state: bool):
	is_sticky = state
	if not state:
		is_stuck = false
		gravity_scale = gravity_scale_new

# Wird von der SandArea aufgerufen
func set_in_sand(active_state: bool, surface_y: float = 0.0, s_speed: float = 20.0, _unused_damp: float = 0.0, _damage: float = 0.0, _contact_damage: float = 0.0) -> void:
	is_in_sand = active_state
	current_sand_y = surface_y
	current_sink_speed = s_speed

func apply_wind(force: Vector2) -> void:
	current_wind = force

func _physics_process(delta: float) -> void:
	t += delta * dry_mult

	var p: float = clampf(t / maxf(0.001, dry_time), 0.0, 1.0)

	# Normales Trocknen
	linear_damp = lerp(start_damp, end_damp, p)
	angular_damp = lerp(start_damp, end_damp, p)
	
	# Physik-Logik (Kleben > Sand > Normales Fallen)
	if is_stuck:
		gravity_scale = 0.0 # Bleibt an der Wand kleben
	elif is_in_sand and global_position.y > current_sand_y:
		gravity_scale = 0.05 
		linear_velocity.y = move_toward(linear_velocity.y, current_sink_speed, 100 * delta)
		
		if global_position.y > current_sand_y + 25:
			linear_velocity.y = clamp(linear_velocity.y, -100, 2)
			linear_velocity.x *= 0.9 
	else:
		# GEÄNDERT: Schwerkraft-Berechnung
		var base_gravity = lerp(gravity_scale_new, end_gravity_scale, p)
		
		# Wenn im Kaffee (sticky), Fallgeschwindigkeit dämpfen
		if is_sticky:
			gravity_scale = base_gravity * coffee_gravity_factor
			# Begrenzt die maximale Fallgeschwindigkeit im Kaffee (Terminale Velocity)
			if linear_velocity.y > 50: 
				linear_velocity.y = move_toward(linear_velocity.y, 50, 200 * delta)
		else:
			gravity_scale = base_gravity

	if t >= dry_time:
		dry()

func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	# Wind anwenden
	if current_wind != Vector2.ZERO:
		state.apply_central_force(current_wind)
	
	# NEU: Prüfen ob wir an einer Oberfläche haften bleiben sollen
	if is_sticky and not is_stuck:
		if state.get_contact_count() > 0:
			is_stuck = true
	
	# Wenn wir kleben: Bewegung komplett stoppen
	if is_stuck:
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0

func dry() -> void:
	if not is_wet: return 
	is_wet = false
	
	if statue_scene == null:
		push_warning("statue_scene not set!")
		queue_free()
		return

	_spawn_statue_deferred.call_deferred()

func _spawn_statue_deferred() -> void:
	var statue = statue_scene.instantiate()
	
	var parent = get_parent()
	if parent:
		parent.add_child(statue)
		statue.global_transform = global_transform

		if statue.has_method("set_facing"):
			statue.set_facing(facing_sign)
		
		# NEU: Sticky-Status an die Statue weitergeben
		if is_stuck and statue.has_method("set_sticky"):
			statue.set_sticky(true)
			if "is_stuck" in statue:
				statue.is_stuck = true
		
		# Sand-Werte übergeben
		if statue.has_method("set_in_sand") and is_in_sand:
			statue.set_in_sand(true, current_sand_y, current_sink_speed)
	
	queue_free()

func dissolve() -> void:
	freeze = true
	is_wet = false
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0

	# Shader auf AnimatedSprite2D setzen
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/echo_dissolve.gdshader")
	anim.material = mat

	# Partikel spawnen (Tinte spritzt raus)
	var splash = get_node_or_null("SplashParticles")
	if splash is CPUParticles2D:
		splash.emitting = true
		# Partikel vom Parent übernehmen damit sie bleiben wenn Echo stirbt
		var p = splash.duplicate() as CPUParticles2D
		get_parent().add_child(p)
		p.global_position = global_position
		p.emitting = true
		get_tree().create_timer(p.lifetime + 0.3).timeout.connect(
			func(): if is_instance_valid(p): p.queue_free()
		)

	# Shader animieren: 0 → 1 über 0.4 sek
	var tween = create_tween()
	tween.tween_method(
		func(v): mat.set_shader_parameter("dissolve_amount", v),
		0.0, 1.0, 0.4
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
