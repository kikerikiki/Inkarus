extends Area2D
class_name Rift

@export var radius: float = 260.0

# sehr stark, weil wir direkt Acceleration geben
@export var pull_accel: float = 3000.0

# je näher desto stärker (multiplier)
@export var inner_boost: float = 1.5

# ab dieser Distanz wird es richtig brutal
@export var inner_radius: float = 80.0

# optional: Core kill (wenn sehr nah)
@export var kill_radius: float = 18.0

var _targets: Array[Node2D] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	for t in _targets:
		if not is_instance_valid(t):
			continue

		var to_center := global_position - t.global_position
		var dist := to_center.length()

		# außerhalb -> ignorieren (falls Shape größer/kleiner ist)
		if dist > radius:
			continue

		# kill zone
		if dist <= kill_radius:
			if t is Player:
				Ink.damage(999999)
			else:
				t.queue_free()
			continue

		var dir := to_center / dist

		# Stärke: Basis + Boost wenn nah am Zentrum
		var boost := 1.0
		if dist < inner_radius:
			boost = inner_boost

		# Drag-Faktor 0..1 (nah = 1)
		var drag := clampf(1.0 - (dist / radius), 0.0, 1.0)

		if t is Player:
			# Player bekommt Acceleration
			var accel := dir * pull_accel * boost
			(t as Player).apply_rift(accel, drag)

		elif t is RigidBody2D:
			# Echo: direkt Richtung Zentrum ziehen
			var rb := t as RigidBody2D
			rb.sleeping = false
			rb.apply_central_force(dir * pull_accel * rb.mass * boost)
			


func _on_body_entered(body: Node) -> void:
	# Player + Echo/Statue via group
	if body is Player or body.is_in_group("actors"):
		if not _targets.has(body):
			_targets.append(body)

func _on_body_exited(body: Node) -> void:
	_targets.erase(body)
