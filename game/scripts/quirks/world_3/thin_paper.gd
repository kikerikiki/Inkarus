extends StaticBody2D

@export var break_force: float = 20.0 
@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var particles = $GPUParticles2D # Zieh die Partikel-Node hier rein

func _ready():
	$Area2D.body_entered.connect(_on_body_entered)
	if particles:
		particles.emitting = false
		particles.one_shot = true # Wichtig: Nur einmal sprühen

func _on_body_entered(body: Node2D):
	# Prüfen, ob es eine Statue ist (hohe Masse)
	if body is RigidBody2D and body.mass >= break_force:
		break_paper()

func break_paper():
	# 1. Partikel zünden (Papierfetzen)
	if particles:
		particles.emitting = true
	
	# 2. Collision sofort weg, damit die Statue weiterfällt
	collision.set_deferred("disabled", true)
	
	# 3. Optischer Effekt: Papier "reißt" (Tween)
	var tw = create_tween()
	# Erst kurz zittern/skalieren für den Impact
	tw.tween_property(sprite, "scale", Vector2(1.2, 0.1), 0.05)
	tw.tween_property(sprite, "modulate:a", 0, 0.1)
	
	# 4. Aufräumen (Warten bis Partikel fertig sind, dann löschen)
	tw.finished.connect(func(): 
		await get_tree().create_timer(1.0).timeout
		queue_free()
	)
