extends StaticBody2D

@onready var main_sprite = $Sprite2D
@onready var col_shape = $CollisionShape2D

func _ready():
	$BreakArea.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	if body is Player: return
	
	if body.is_in_group("echo") or body.is_in_group("statue"):
		_shatter_paper(body.global_position.x)

func _shatter_paper(impact_x: float):
	# 1. Die Hauptzeitung unsichtbar machen und Kollision aus
	main_sprite.visible = false
	col_shape.set_deferred("disabled", true)
	
	# 2. Wir spawnen zwei "Riss-Ränder" (nur grafisch)
	_spawn_edge(impact_x - 20, true)  # Linker Rand
	_spawn_edge(impact_x + 20, false) # Rechter Rand
	
	# 3. Partikel für den "Splat"-Effekt
	_burst_particles(impact_x)
	
	# Optional: Nach 2 Sekunden aufräumen
	get_tree().create_timer(2.0).timeout.connect(queue_free)

func _spawn_edge(pos_x: float, flip: bool):
	# Wir erstellen ein temporäres Sprite für den zerfetzten Rand
	var edge = Sprite2D.new()
	edge.texture = main_sprite.texture
	# Wir nutzen Region-Enabled, um nur den Rand der Zeitung anzuzeigen
	edge.region_enabled = true
	edge.region_rect = Rect2(0, 0, 40, main_sprite.texture.get_height())
	
	get_parent().add_child(edge)
	edge.global_position = Vector2(pos_x, global_position.y)
	edge.flip_h = flip
	
	# Kleiner Drop-Effekt: Die Ränder hängen leicht runter
	var tween = create_tween()
	tween.tween_property(edge, "rotation", deg_to_rad(15 if flip else -15), 0.2)

func _burst_particles(x):
	# Hier feuern wir die Papierschnipsel ab
	pass
