extends Area2D

@export var slow_factor: float = 0.4 # Wie stark Inkarus gebremst wird

func _ready():
	# Signale verbinden
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D):
	# Fall A: Inkarus betritt den Fleck
	if body.has_method("apply_coffee_slowdown"):
		body.apply_coffee_slowdown(slow_factor)
	
	# Fall B: Ein Echo oder eine Statue landet im Kaffee
	if body.is_in_group("echo") or body.is_in_group("statue"):
		if body.has_method("set_sticky"):
			body.set_sticky(true)

func _on_body_exited(body: Node2D):
	# Geschwindigkeit wieder normalisieren
	if body.has_method("apply_coffee_slowdown"):
		body.apply_coffee_slowdown(1.0)
	
	# Wenn das Echo den Fleck verlässt (z.B. weggeschoben wird)
	if body.is_in_group("echo") or body.is_in_group("statue"):
		if body.has_method("set_sticky"):
			body.set_sticky(false)
