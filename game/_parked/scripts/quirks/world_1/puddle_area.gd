extends Area2D
class_name WaterPuddle

@export var ink_dps := 10.0            # ink damage per second
@export var tick_rate := 0.10          # wie oft ticken
@export var slippery_accel_mult := 0.35
@export var slippery_decel_mult := 0.10

# Wenn true -> Echos/Statuen sofort weg, sonst über Zeit
@export var dissolve_instant := true
@export var dissolve_time := 0.6

var _player_inside := false
var _player: Player = null

# Für dissolve over time
var _dissolve_timers := {}  # Node -> float elapsed

func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	# DOT ticker
	var t := Timer.new()
	t.wait_time = tick_rate
	t.one_shot = false
	t.autostart = true
	add_child(t)
	t.timeout.connect(_tick)
	# Wave Animation abspielen
	var sprite = get_node_or_null("AnimatedSprite2D")
	if sprite:
		sprite.play("wave")

func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player_inside = true
		_player = body
		_player.set_slippery(true, slippery_accel_mult, slippery_decel_mult)

	elif body.is_in_group("ink_objects"):
		if dissolve_instant:
			_dissolve(body)
		else:
			_dissolve_timers[body] = 0.0

func _on_body_exited(body: Node) -> void:
	if body is Player:
		_player_inside = false
		if _player:
			_player.set_slippery(false)
		_player = null

	elif _dissolve_timers.has(body):
		_dissolve_timers.erase(body)

func _tick() -> void:
	# Player ink drain over time
	if _player_inside and is_instance_valid(_player):
		if Ink:
			Ink.damage(ink_dps * tick_rate)

	# Dissolve over time
	if not dissolve_instant and _dissolve_timers.size() > 0:
		var to_remove := []
		for n in _dissolve_timers.keys():
			if not is_instance_valid(n):
				to_remove.append(n)
				continue
			_dissolve_timers[n] += tick_rate
			if _dissolve_timers[n] >= dissolve_time:
				_dissolve(n)
				to_remove.append(n)
		for n in to_remove:
			_dissolve_timers.erase(n)

func _dissolve(n: Node) -> void:
	# Wenn du eine dissolve() Methode hast -> nutz die
	if n.has_method("dissolve"):
		n.call("dissolve")
	else:
		n.queue_free()
