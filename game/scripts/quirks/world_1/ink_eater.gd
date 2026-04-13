extends CharacterBody2D
class_name InkEater

enum State { PATROL, CHASE, FEAST }

@export var gravity := 900.0

@export var patrol_speed := 70.0
@export var chase_speed := 110.0

@export var accel_ground := 2200.0
@export var decel_ground := 2600.0

@export var sight_range := 260.0
@export var sight_fov_dot := 0.15

@export var feast_time := 5.0
@export var eat_delay := 3.0

@export var player_ink_damage := 6.0
@export var damage_cooldown := 0.45

@export var push_player_strength := 120.0

# Smooth Turn Cooldown (wichtig!)
@export var turn_cooldown := 0.4
var turn_timer := 0.0

# Nodes
@onready var sprite := $Sprite2D
@onready var ground_ray := $GroundRay
@onready var sight_ray := $SightRay
@onready var bite_area := $BiteArea

# State
var state := State.PATROL
var dir_sign := 1
var target: Node2D = null

var _ink_scan_timer: float = 0.0
const _INK_SCAN_INTERVAL: float = 0.2

# Feast
var feast_timer := 0.0
var eat_timer := 0.0
var eat_target: Node = null

# Player
var player_ref: Player
var dmg_cd := 0.0
var player_in_bite := false
var player_body: Player = null


# =========================================================
# READY
# =========================================================
func _ready() -> void:
	add_to_group("ink_eaters")

	player_ref = get_tree().get_first_node_in_group("player") as Player

	bite_area.body_entered.connect(_on_bite_body_entered)
	bite_area.body_exited.connect(_on_bite_body_exited)


# =========================================================
# MAIN LOOP
# =========================================================
func _physics_process(delta: float) -> void:

	# Cooldowns
	dmg_cd = maxf(0.0, dmg_cd - delta)
	turn_timer = maxf(0.0, turn_timer - delta)

	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	# State Machine
	match state:
		State.PATROL:
			_update_patrol(delta)

		State.CHASE:
			_update_chase(delta)

		State.FEAST:
			_update_feast(delta)

	move_and_slide()


# =========================================================
# PATROL
# =========================================================
func _update_patrol(delta: float) -> void:

	# Ink Object suchen – throttled to avoid scanning the full group every frame
	_ink_scan_timer -= delta
	if _ink_scan_timer <= 0.0:
		_ink_scan_timer = _INK_SCAN_INTERVAL
		var ink_obj := _find_visible_ink_object()
		if ink_obj:
			target = ink_obj
			state = State.CHASE
			return

	# Player sehen?
	if _can_see(player_ref):
		target = player_ref
		state = State.CHASE
		return

	# Turn check nur wenn cooldown vorbei
	if turn_timer <= 0.0:

		# Edge Stop
		if is_on_floor() and not _has_ground_ahead():
			_turn()
			return

		# Wall Stop
		if is_on_wall():
			_turn()
			return

	# Normal laufen
	var target_vx := dir_sign * patrol_speed
	velocity.x = move_toward(velocity.x, target_vx, accel_ground * delta)

	_face()


# =========================================================
# CHASE
# =========================================================
# =========================================================
func _update_chase(delta: float) -> void:

	if target == null or not is_instance_valid(target):
		target = null
		state = State.PATROL
		return

	# Sicht verloren? 
	# (Hinweis: Wenn er auch im Fall weiterjagen soll, ist das hier okay. 
	# Falls er "blind" runterspringt, könnte man hier einen Timer einbauen)
	if not _can_see(target):
		target = null
		state = State.PATROL
		return

	# Richtung setzen
	var dx := target.global_position.x - global_position.x
	dir_sign = sign(dx)
	if dir_sign == 0:
		dir_sign = 1

	# --- ÄNDERUNG HIER: ---
	# Wir entfernen den "Edge Stop" Block. 
	# Der InkEater läuft jetzt einfach über die Kante hinaus.
	# Da CharacterBody2D move_and_slide() nutzt und wir Gravity oben berechnen,
	# fällt er ganz natürlich nach unten.

	# Chase movement
	var target_vx := dir_sign * chase_speed
	velocity.x = move_toward(velocity.x, target_vx, accel_ground * delta)

	_face()

	# Wenn Ink Objekt nahe → Feast
	if target != player_ref and global_position.distance_to(target.global_position) < 28:
		_start_feast(target)


# =========================================================
# FEAST
# =========================================================
func _update_feast(delta: float) -> void:

	velocity.x = move_toward(velocity.x, 0, decel_ground * delta)

	# Player Damage tick
	if target == player_ref and player_in_bite:
		_try_damage_player()

	# Eat countdown nur hier
	if eat_target != null:
		eat_timer -= delta
		if eat_timer <= 0:
			if is_instance_valid(eat_target):
				eat_target.queue_free()
			eat_target = null

	# Feast timer
	feast_timer -= delta
	if feast_timer <= 0:
		target = null
		state = State.PATROL


func _start_feast(obj: Node2D) -> void:
	state = State.FEAST
	target = obj
	feast_timer = feast_time

	# InkObjects werden nach 3 Sekunden gelöscht
	if obj.is_in_group("ink_objects"):
		eat_target = obj
		eat_timer = eat_delay


# =========================================================
# CONTACT
# =========================================================
func _on_bite_body_entered(body: Node) -> void:

	# Echo/Statue sofort feast triggern
	if body.is_in_group("ink_objects"):
		_start_feast(body as Node2D)

	# Player Feast
	if body is Player:
		player_in_bite = true
		player_body = body
		_start_feast(player_ref)
		_try_damage_player()


func _on_bite_body_exited(body: Node) -> void:
	if body is Player:
		player_in_bite = false
		player_body = null


func _try_damage_player() -> void:
	if dmg_cd > 0:
		return

	Ink.damage(player_ink_damage)
	dmg_cd = damage_cooldown


# Push Player away
func _process(delta: float) -> void:
	if player_in_bite and player_body:
		var away = sign(player_body.global_position.x - global_position.x)
		player_body.velocity.x = away * push_player_strength


# =========================================================
# HELPERS
# =========================================================
func _turn() -> void:
	dir_sign *= -1
	turn_timer = turn_cooldown


func _face() -> void:
	sprite.flip_h = dir_sign < 0


func _has_ground_ahead() -> bool:
	ground_ray.target_position.x = abs(ground_ray.target_position.x) * dir_sign
	ground_ray.force_raycast_update()
	return ground_ray.is_colliding()


func _can_see(obj: Node2D) -> bool:
	if obj == null:
		return false

	var to_obj := obj.global_position - global_position
	if to_obj.length() > sight_range:
		return false

	var forward := Vector2(dir_sign, 0)
	if forward.dot(to_obj.normalized()) < sight_fov_dot:
		return false

	return true


func _find_visible_ink_object() -> Node2D:
	for n in get_tree().get_nodes_in_group("ink_objects"):
		if n is Node2D and _can_see(n):
			return n
	return null
