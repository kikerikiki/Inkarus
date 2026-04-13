extends Node2D

@export var world_id: int = 1
@export var level_id: int = 7

@onready var hud = $CanvasLayer/HUD
@onready var player = $Player
@onready var gameoverui = $CanvasLayer/GameOverUI
# Wie viel Tinte braucht man für 100% der Brücke? (z.B. 10 Einheiten)
@export var ink_for_full_bridge: float = 10.0 

@onready var ink_container = $InkContainer
@onready var bridge = $Bridge 
@onready var bridge_sprite = $Bridge/Sprite2D 
@onready var bridge_collision = $Bridge/CollisionShape2D

func _ready() -> void:
	GameState.selected_world_id = world_id
	GameState.selected_level = level_id
	Ink.register(hud, player, gameoverui)
	
	# DAS HIER HAT GEFEHLT:
	if ink_container:
		ink_container.ink_level_changed.connect(_on_ink_container_changed)
	
	# Initialzustand sicherstellen
	bridge_sprite.modulate.a = 0.0
	bridge_sprite.scale.x = 0.0
	_update_bridge_physics()

func _on_ink_container_changed(current_amount: int) -> void:
	# Berechne das neue Ziel-Verhältnis (0.0 bis 1.0 oder mehr)
	var target_scale = float(current_amount) / ink_for_full_bridge
	
	# Begrenze es nach oben, falls du keine unendlich lange Brücke willst
	target_scale = clamp(target_scale, 0.0, 1.5) 

	# Animation der Brücke
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Das Sprite wächst (Stelle sicher, dass Offset X auf 0 steht!)
	tween.tween_property(bridge_sprite, "scale:x", target_scale, 0.6).set_trans(Tween.TRANS_SINE)
	# Sichtbarkeit nimmt mit der ersten Tinte zu
	tween.tween_property(bridge_sprite, "modulate:a", 1.0 if target_scale > 0 else 0.0, 0.3)
	
	# Wichtig: Die Kollision muss mitwachsen!
	tween.finished.connect(_update_bridge_physics)

func _update_bridge_physics() -> void:
	if bridge_collision.shape is RectangleShape2D:
		# 1. Die volle Breite der Textur (Pixel) holen
		var texture_width = bridge_sprite.texture.get_width()
		
		# 2. Die aktuelle sichtbare Breite berechnen
		var current_width = texture_width * bridge_sprite.scale.x
		
		# 3. Die Größe des Rechtecks setzen
		# Wichtig: Die Breite ist current_width
		bridge_collision.shape.size.x = current_width
		
		# 4. Der Anker-Fix:
		# Da das Sprite bei 0 startet, aber die Collision von ihrer Mitte aus misst,
		# schieben wir die Collision-Node um die halbe Breite nach rechts.
		# So bleibt die linke Kante immer bei 0.
		bridge_collision.position.x = current_width / 2.0
