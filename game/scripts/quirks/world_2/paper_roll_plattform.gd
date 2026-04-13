extends StaticBody2D

# --- EXPORTS ---
@export var open_texture: Texture2D  # Das flache Papyrus
@export var closed_texture: Texture2D # Die Rolle
@export var collapse_delay: float = 3.0 # Wie lange man drauf stehen kann (Sekunden)

@onready var timer = $Timer
@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D

var triggered = false

func _ready():
	sprite.texture = open_texture
	collision.disabled = false
	
	# Sicherstellen, dass die Signale verbunden sind
	if not $Area2D.body_entered.is_connected(_on_player_stepped_on):
		$Area2D.body_entered.connect(_on_player_stepped_on)
	if not timer.timeout.is_connected(_on_timer_timeout):
		timer.timeout.connect(_on_timer_timeout)

func _on_player_stepped_on(body):
	if body.is_in_group("player") and not triggered:
		triggered = true
		# Hier nutzen wir jetzt die Export-Variable:
		timer.start(collapse_delay)
		_shake_effect()

func _on_timer_timeout():
	sprite.texture = closed_texture
	collision.set_deferred("disabled", true)
	
	# Optional: Nach X Sekunden wieder ausrollen?
	# get_tree().create_timer(2.0).timeout.connect(reset_platform)

func _shake_effect():
	var tween = create_tween()
	var original_x = sprite.position.x 
	
	# Wir berechnen die Anzahl der Loops so, dass sie zur Zeit passt
	# Ein Loop (hin und her) dauert 0.1s
	var loops = int(collapse_delay / 0.1)
	
	tween.tween_property(sprite, "position:x", original_x + 1.0, 0.05)
	tween.tween_property(sprite, "position:x", original_x - 1.0, 0.05)
	tween.set_loops(loops) 
	
	tween.finished.connect(func(): sprite.position.x = original_x)
	
func reset_platform():
	triggered = false
	sprite.texture = open_texture
	collision.set_deferred("disabled", false)
