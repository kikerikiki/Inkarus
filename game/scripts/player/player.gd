extends CharacterBody2D
class_name Player

@export var gravity = 400
@export var speed = 125
var speed_mult: float = 1.0
@export var jump_force = 200

@export var max_ink: float = 100.0
@export var ink_per_echo: float = 2.0
@export var max_echos: int = -1
@export var push_strength := 50.0

# === DOUBLE JUMP & LAND ===
@export var double_jump_force: float = 180.0
var has_double_jumped: bool = false
var is_landing: bool = false
var was_in_air: bool = false
var available_anims: Array[String] = []

@onready var hud = $"../CanvasLayer/HUD"
var ink: float
@onready var anim_sprite = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D

var active = false
@onready var vis := $VisibleOnScreenNotifier2D

@export var echo_spawn_distance := 22.0

var facing_sign := 1

@export var climb_speed := 120.0
@export var climb_x_mult := 0.6
var on_ladder := false
var climbing := false

# Rift & Wind
var rift_pull: Vector2 = Vector2.ZERO
var rift_drag: float = 0.0
var current_wind := Vector2.ZERO

# Sand
var is_in_sand := false
var current_sand_y := 0.0
var current_sink_speed := 30.0
var current_jump_damp := 0.6
var current_sand_damage := 0.0

# Coffee Slowdown
var _coffee_slow: float = 1.0

# Grid Snap
var grid_snap_enabled: bool = false
var grid_snap_radius: float = 64.0

# Movement tuning
@export var ground_accel := 1800.0
@export var ground_decel := 2200.0

@export_group("Camera Settings")
@export var camera_start_zoom: Vector2 = Vector2(1.0, 1.0)
@export var camera_target_zoom: Vector2 = Vector2(2.0, 2.0)
@export var camera_zoom_duration: float = 2.5

var slippery := false
var slippery_accel_mult := 0.35
var slippery_decel_mult := 0.10

# TapeStrip – Gravity deaktivieren
var gravity_disabled: bool = false

func _ready() -> void:
	add_to_group("player")
	vis.screen_exited.connect(_on_visible_on_screen_notifier_2d_screen_exited)
	if max_echos > 0:
		ink_per_echo = max_ink / float(max_echos)
	Ink.max_ink = max_ink
	Ink.ink = Ink.max_ink
	Ink.ink_per_echo = ink_per_echo
	Ink.register(hud, self)
	Ink.ink_depleted.connect(_on_death)

	if anim_sprite.sprite_frames:
		for anim in anim_sprite.sprite_frames.get_animation_names():
			available_anims.append(anim)

	if not anim_sprite.animation_finished.is_connected(_on_anim_finished):
		anim_sprite.animation_finished.connect(_on_anim_finished)

	_start_camera_sequence()

func has_anim(anim_name: String) -> bool:
	return anim_name in available_anims

func _start_camera_sequence() -> void:
	camera.zoom = camera_start_zoom
	await get_tree().create_timer(1.0).timeout

	var tween = create_tween()
	tween.tween_property(camera, "zoom", camera_target_zoom, camera_zoom_duration)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)

	tween.finished.connect(func(): active = true)

func apply_rift(pull: Vector2, drag: float) -> void:
	rift_pull = pull
	rift_drag = drag

func apply_wind(force: Vector2) -> void:
	current_wind = force

func set_slippery(on: bool, accel_mult := 0.35, decel_mult := 0.10) -> void:
	slippery = on
	slippery_accel_mult = accel_mult
	slippery_decel_mult = decel_mult

func set_on_ladder(on: bool) -> void:
	on_ladder = on
	if not on:
		climbing = false

func apply_coffee_slowdown(factor: float) -> void:
	speed_mult = factor
	_coffee_slow = factor

func set_in_sand(active_state: bool, surface_y: float = 0.0, s_speed: float = 30.0, j_damp: float = 0.6, area_damage: float = 10.0, area_contact_damage: float = 0.0) -> void:
	if active_state and not is_in_sand and area_contact_damage > 0:
		Ink.damage(area_contact_damage)
		_play_damage_flicker()

	is_in_sand = active_state
	current_sand_y = surface_y
	current_sink_speed = s_speed
	current_jump_damp = j_damp
	current_sand_damage = area_damage
	speed_mult = 0.5 if active_state else 1.0

func _play_damage_flicker() -> void:
	var tween = create_tween()
	anim_sprite.modulate = Color.RED
	tween.tween_property(anim_sprite, "modulate", Color.WHITE, 0.2)

func _play_snap_fail_feedback() -> void:
	var tween = create_tween()
	anim_sprite.modulate = Color(1.0, 0.2, 0.2)
	tween.tween_property(anim_sprite, "modulate", Color.WHITE, 0.25)

func _find_nearest_snap_point() -> GridSnapPoint:
	var best: GridSnapPoint = null
	var best_dist: float = grid_snap_radius
	for point in get_tree().get_nodes_in_group("grid_snap_points"):
		if not (point as GridSnapPoint).is_available():
			continue
		var dist = global_position.distance_to(point.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = point
	return best

func _physics_process(delta: float) -> void:
	var pull := rift_pull
	var drag := rift_drag
	rift_pull = Vector2.ZERO
	rift_drag = 0.0

	var direction := 0.0
	var climb_dir := Input.get_axis("move_up", "move_down")

	if active:
		direction = Input.get_axis("move_left", "move_right")

	if direction != 0:
		facing_sign = -1 if direction < 0 else 1
		anim_sprite.flip_h = (direction == -1)

	if on_ladder and absf(climb_dir) > 0.1:
		climbing = true

	# ---------- LADDER MODE ----------
	if climbing:
		velocity.y = climb_dir * climb_speed
		var target_x = direction * speed * speed_mult * climb_x_mult
		velocity.x = move_toward(velocity.x, target_x, ground_accel * delta)

		if active and Input.is_action_just_pressed("jump"):
			climbing = false
			on_ladder = false
			jump(jump_force)

		velocity += pull * delta
		move_and_slide()
		_push_wet_echoes(delta)
		update_animations(direction)
		return

	# ---------- NORMAL MODE ----------
	if !is_on_floor():
		if gravity_disabled:
			# TapeStrip aktiv – Gravity komplett aus
			velocity.y = 0.0
		elif is_in_sand and global_position.y > current_sand_y:
			velocity.y = move_toward(velocity.y, current_sink_speed, 100 * delta)
			if global_position.y > current_sand_y + 20:
				velocity.y = clamp(velocity.y, -500, 5)
		else:
			velocity.y += gravity * _coffee_slow * delta
			if velocity.y >= 500 * _coffee_slow:
				velocity.y = 500 * _coffee_slow

	# --- Springen ---
	if active and Input.is_action_just_pressed("jump"):
		if is_on_floor():
			jump(jump_force)
			has_double_jumped = false
			is_landing = false
			Stats.add("jumps", 1)
		elif not gravity_disabled:
			velocity.y = -double_jump_force
			Stats.add("jumps", 1)

	if is_on_floor():
		has_double_jumped = false

	var input_strength := lerpf(1.0, 0.15, drag)
	var target_x = direction * speed * input_strength * speed_mult

	var a := ground_accel
	var d := ground_decel
	if slippery:
		a *= slippery_accel_mult
		d *= slippery_decel_mult

	if absf(target_x) > 0.01:
		velocity.x = move_toward(velocity.x, target_x, a * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, d * delta)

	if not is_on_floor():
		velocity += current_wind * delta
	else:
		velocity += (current_wind * 0.75) * delta

	velocity += pull * delta

	move_and_slide()

	if is_in_sand and active and Ink:
		Ink.damage(current_sand_damage * delta)
		if global_position.y > current_sand_y + 15:
			Ink.damage((current_sand_damage * 0.5) * delta)

	_push_wet_echoes(delta)

	if not is_on_floor():
		was_in_air = true

	update_animations(direction)

func _push_wet_echoes(delta: float) -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var b := col.get_collider()
		if b is Echo and (b as Echo).is_wet:
			var echo := b as Echo
			var push_dir := -col.get_normal()
			echo.apply_central_impulse(push_dir * push_strength)

func jump(force):
	var final_force = force
	if is_in_sand:
		final_force *= current_jump_damp
	velocity.y = -final_force

func update_animations(direction):
	if _is_dead:
		return
	
	if climbing:
		if absf(velocity.y) < 1.0:
			if has_anim("climb_idle"):
				anim_sprite.play("climb_idle")
			else:
				anim_sprite.play("idle")
		else:
			if has_anim("climb"):
				anim_sprite.play("climb")
			else:
				anim_sprite.play("run")
		return

	if is_on_floor() and was_in_air:
		was_in_air = false
		if has_anim("land"):
			is_landing = true
			anim_sprite.play("land")
			return

	if is_landing:
		var has_input = absf(Input.get_axis("move_left", "move_right")) > 0.1
		var jump_input = Input.is_action_just_pressed("jump")
		if has_input or jump_input or not anim_sprite.is_playing():
			is_landing = false
		else:
			return

	if not is_on_floor():
		if has_double_jumped:
			if has_anim("flip"):
				if anim_sprite.animation == "flip" and anim_sprite.is_playing():
					return
				if anim_sprite.animation != "flip" and velocity.y < 0:
					anim_sprite.play("flip")
					return
			return

		if velocity.y < 0:
			anim_sprite.play("jump")
		else:
			if has_anim("fall"):
				anim_sprite.play("fall")
			else:
				anim_sprite.play("jump")
		return

	if direction == 0:
		anim_sprite.play("idle")
	else:
		anim_sprite.play("run")

func _on_anim_finished() -> void:
	if anim_sprite.animation == "land":
		is_landing = false
	
	if anim_sprite.animation == "death":
		anim_sprite.stop()
		anim_sprite.frame = anim_sprite.sprite_frames.get_frame_count("death") - 1

# === ECHO SYSTEM ===
@export var echo_scene: PackedScene
@export var echo_offset: Vector2 = Vector2(0, 0)

func _unhandled_input(event: InputEvent) -> void:
	if active and event.is_action_pressed("spawn_echo"):
		spawn_echo()
	if event.is_action_pressed("quick_restart"):
		get_tree().reload_current_scene()

func spawn_echo() -> void:
	if echo_scene == null or Ink == null:
		return

	if not Ink.spend(ink_per_echo):
		return

	var spawn_pos: Vector2
	if grid_snap_enabled:
		var snap_point = _find_nearest_snap_point()
		if snap_point == null:
			_play_snap_fail_feedback()
			Ink.add(ink_per_echo)
			return
		spawn_pos = snap_point.global_position
	else:
		spawn_pos = global_position + Vector2(echo_spawn_distance * facing_sign, 0) + echo_offset

	if not is_on_floor():
		velocity.x *= 0.2
		velocity.y += 50

	var echo := echo_scene.instantiate() as Node2D
	var level_root := get_parent()
	level_root.add_child(echo)
	echo.global_position = spawn_pos

	if echo.has_method("set_facing"):
		echo.set_facing(facing_sign)

	Stats.add("echo_spawned", 1)
	get_tree().call_group("ink_eaters", "on_new_ink_object", echo)

func add_ink(amount: float) -> void:
	if Ink:
		Ink.add(amount)

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	Ink.damage(99999.0)

var _is_dead: bool = false
func _on_death() -> void:
	_is_dead = true
	active = false
	velocity = Vector2.ZERO
	if has_anim("death"):
		anim_sprite.play("death")
